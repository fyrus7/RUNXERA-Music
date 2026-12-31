import java.nio.file.*;
import java.security.KeyPairGenerator;
import java.util.*;

class RxBuild {
    static Path compiler(String dir) {
        Path root = Path.of(dir.strip().replace("\uFEFF", "").replace("\"", ""));
        Path jar = root.resolve("bin/monkeybrains.jar");
        return Files.isRegularFile(jar) ? jar : root.resolve("monkeybrains.jar");
    }

    static Path findCompiler(String[] args) throws Exception {
        if (args.length > 0 && !args[0].isBlank()) {
            Path jar = compiler(args[0]);
            if (Files.isRegularFile(jar)) return jar;
            throw new Exception("No monkeybrains.jar in the specified SDK folder.");
        }
        for (String env : List.of("APPDATA","LOCALAPPDATA")) {
            if (System.getenv(env)==null) continue;
            Path cfg = Path.of(System.getenv(env),"Garmin","ConnectIQ","current-sdk.cfg");
            if (Files.isRegularFile(cfg)) {
                String dir = Files.readString(cfg).strip();
                if (!dir.isBlank() && Files.isRegularFile(compiler(dir))) return compiler(dir);
            }
        }
        throw new Exception("Activate the SDK in Garmin SDK Manager or drag its bin folder onto Build-FR265.cmd.");
    }

    public static void main(String[] args) throws Exception {
        if (!Files.isRegularFile(Path.of("monkey.jungle"))) throw new Exception("Put both files beside monkey.jungle in garmin/rx-audio.");
        Path compiler = findCompiler(args);
        System.out.println("Compiler: " + compiler);
        Path key = Path.of(System.getenv("LOCALAPPDATA"), "RunxeraMusic", "rxlink.der");
        if (Files.notExists(key)) {
            Files.createDirectories(key.getParent());
            KeyPairGenerator gen = KeyPairGenerator.getInstance("RSA");
            gen.initialize(4096);
            Files.write(key, gen.generateKeyPair().getPrivate().getEncoded(), StandardOpenOption.CREATE_NEW);
            System.out.println("New private signing key. Keep this file private: " + key);
        }
        Path out = Files.createDirectories(Path.of("bin")).resolve("RXAUDIO.PRG");
        String javaExe = ProcessHandle.current().info().command().orElseThrow();
        int rc = new ProcessBuilder(javaExe, "-Xms256m", "-Dfile.encoding=UTF-8", "-cp",
            compiler.toString(), "com.garmin.monkeybrains.Monkeybrains", "-d", "fr265",
            "-f", "monkey.jungle", "-y", key.toString(), "-l", "1", "-r", "-o", out.toString())
            .inheritIO().start().waitFor();
        if (rc != 0 || !Files.isRegularFile(out) || Files.size(out)==0)
            throw new Exception("Check the compiler messages and confirm Forerunner 265 (fr265) is installed.");
        System.out.println("Copy " + out.toAbsolutePath() + " to GARMIN/APPS on the FR265.");
    }
}
