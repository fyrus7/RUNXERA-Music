// Build what the app ships, then run the Tauri CLI.
//
// Desktop: `node scripts/tauri.ts dev|build`. The UI build is rebuilt every time.
//
// Android: `node scripts/tauri.ts android [tauri android build args]`. Builds the UI, puts it
// where the plugin's Android library takes it from (plugin/android/prebuilt), makes
// src-tauri/gen/android and builds an APK for arm64 phones. Needs the Android SDK, NDK and a JDK
// (README.md).
import { execSync, spawnSync } from "node:child_process";
import {
  appendFileSync,
  cpSync,
  existsSync,
  readdirSync,
  readFileSync,
  renameSync,
  rmSync,
} from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const [mode, ...tauriArgs] = process.argv.slice(2);
if (mode !== "dev" && mode !== "build" && mode !== "android") {
  console.error("usage: node scripts/tauri.ts dev|build|android [tauri args]");
  process.exit(1);
}

const appDir = join(import.meta.dirname, "..");
const root = join(appDir, "../..");
// `pnpm tauri` is a .cmd file on Windows, which Node starts only through a shell, and that loses the
// quotes around arguments. So run the CLI's script directly.
const cli = fileURLToPath(import.meta.resolve("@tauri-apps/cli/tauri.js"));

function tauri(...args: string[]): void {
  const { status } = spawnSync(process.execPath, [cli, ...args], { cwd: appDir, stdio: "inherit" });
  if (status !== 0) process.exit(status ?? 1);
}

const buildUi = () => execSync("pnpm --filter @looptone/ui build", { cwd: root, stdio: "inherit" });

function buildDesktop(mode: "dev" | "build"): void {
  buildUi();
  // With the owner's signing key, a build also makes what installed apps update to (README.md).
  const createUpdaterArtifacts = Boolean(process.env.TAURI_SIGNING_PRIVATE_KEY);
  const config = JSON.stringify({ bundle: { createUpdaterArtifacts } });
  tauri(mode, "--config", config, ...tauriArgs);
}

function buildAndroid(): void {
  // On Windows the NDK runs its linker through .cmd wrappers, which break on a path with a space
  // in it, and Rust links in its output folder. So that folder moves out of a project path with a
  // space in it.
  if (process.platform === "win32" && root.includes(" "))
    process.env.CARGO_TARGET_DIR ??= join(homedir(), ".cache", "looptone", "android-target");

  // The UI, as assets that ServerPlugin.kt unpacks on the phone.
  buildUi();
  const assets = join(appDir, "plugin/android/prebuilt/assets/looptone");
  rmSync(assets, { recursive: true, force: true });
  cpSync(join(root, "apps/ui/dist"), join(assets, "ui"), { recursive: true });

  // On a phone the UI ships as those assets, not as the desktop app's resource.
  const android = JSON.parse(
    readFileSync(join(appDir, "src-tauri/tauri.android.conf.json"), "utf8"),
  );
  if (process.env.RX_LINK_TEST === "1") {
    android.identifier = "com.runxera.linktest";
    android.productName = "RX Link Test";
  }
  const config = JSON.stringify({ ...android, bundle: { resources: [] } });
  // Tauri's Android project is made on each machine (it holds this machine's paths). Looptone's
  // Android code is a plugin Tauri adds by itself (plugin/), except one app setting a plugin can't
  // make: youtubedl-android runs Python and QuickJS as programs from the native library folder,
  // so the app's libraries must be unpacked on install.
  const gen = join(appDir, "src-tauri/gen/android");
  if (
    existsSync(join(gen, "app/build.gradle.kts")) &&
    !readFileSync(join(gen, "app/build.gradle.kts"), "utf8").includes(android.identifier)
  ) {
    throw new Error(
      "Old Android project detected. Back up and move apps/native/src-tauri/gen/android before building again.",
    );
  }
  if (!existsSync(gen))
    tauri("android", "init", "--ci", "--skip-targets-install", "--config", config);
  // Looptone's app icon (src-tauri/icons/android) in place of the Tauri icon init puts there.
  cpSync(join(appDir, "src-tauri/icons/android"), join(gen, "app/src/main/res"), {
    recursive: true,
  });
  const gradle = join(gen, "app/build.gradle.kts");
  if (!readFileSync(gradle, "utf8").includes("useLegacyPackaging"))
    appendFileSync(
      gradle,
      "\n// Added by Looptone's scripts/tauri.ts.\nandroid { packaging { jniLibs { useLegacyPackaging = true } } }\n",
    );

  tauri(
    ...["android", "build", "--apk", "--target", "aarch64", "--ci", "--config", config],
    ...tauriArgs,
  );
  nameApk(
    join(
      gen,
      "app/build/outputs/apk/universal",
      tauriArgs.includes("--debug") ? "debug" : "release",
    ),
  );
}

/** Tauri names the APK app-universal-release.apk: call it RUNXERA-Music-<version>.apk instead. */
function nameApk(dir: string): void {
  const prefix = process.env.RX_LINK_TEST === "1" ? "RX-Link-Test" : "RUNXERA-Music";
  const { version } = JSON.parse(
    readFileSync(join(appDir, "src-tauri/tauri.android.conf.json"), "utf8"),
  );
  for (const file of readdirSync(dir)) if (file.startsWith(`${prefix}-`)) rmSync(join(dir, file));
  for (const file of readdirSync(dir)) {
    // Keeps "-unsigned" when a release build had no signing key.
    const name = file
      .replace(/^app-universal-release/, `${prefix}-${version}`)
      .replace(/^app-universal-debug/, `${prefix}-${version}-debug`);
    if (name === file || !file.endsWith(".apk")) continue;
    renameSync(join(dir, file), join(dir, name));
    console.log(`APK: ${join(dir, name)}`);
  }
}

if (mode === "android") buildAndroid();
else buildDesktop(mode);
