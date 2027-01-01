# RUNXERA Music for Android and Garmin

Sync downloaded playlists to a Garmin watch for offline listening. Choose Music+ if you also want to save MP3 copies on your phone.

| Android ARM64 | Watch apps | Download |
| --- | --- | --- |
| **RUNXERA Music+** · 1.6.5 · MP3 export | Music and Player | [![Download Music+ APK 1.6.5](docs/download-apk-plus.svg)](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.5/RUNXERA-Music-Plus-1.6.5.apk) |
| **RUNXERA Music** · 1.6.4 | Music and Player | [![Download Music APK 1.6.4](docs/download-apk.svg)](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.4/RUNXERA-Music-1.6.4.apk) |

Both editions use the same app ID and signing key. Installing a newer version updates the app in place. Choose **1.6.5** to keep MP3 export when upgrading from 1.6.1 or 1.6.3. Back up your library before downgrading, as Android may require uninstalling the newer version first.

### Control playback on a non-Music Forerunner

If your watch has Music Controls, pair it with your phone and start playback in either Android edition. On the standard Forerunner 165, press **DOWN** to find the [Music Controls glance](https://www8.garmin.com/manuals/webhelp/GUID-607F08F6-33FC-40BF-9727-84E54043D82D/EN-GB/GUID-D83E3D72-AF28-4388-BECE-AA6E3CB7BE4B.html). Keep the phone connected. No PRG, Player app or PIN is needed for remote control.

### Sync playlists for offline playback on a music-capable watch

On the phone, open **Settings → Garmin Sync → App on your watch**. Match the selection to the music provider you use on the watch.

| App on your watch | PIN | Setup |
| --- | --- | --- |
| **RUNXERA Player** from Connect IQ | 4 digits | Select Player on the phone. Stop any active share in RUNXERA Sync first. No separate PRG is needed. |
| **RUNXERA Music** installed via USB | 6 digits | Default selection. Keep your existing 1.6.0 watch app or [download the PRG for your model](#garmin-prg-downloads). |

Connect both devices to the same trusted Wi-Fi network or your phone’s 2.4 GHz hotspot. Versions 1.6.4 and 1.6.5 select a phone IP automatically. If several addresses appear, check the selected IP. Tap **Refresh** if the network changes.

Select **all playlists you want to keep** and tap **Share playlist**. Open **Sync playlist** on the watch, then enter the IP address and PIN shown on the phone. Successful sync replaces the previous watch selection. Both protocols were checked with simulated transfers. Physical watch tests are pending.

**Export MP3 in Music+** · On Android 10 or later, open **Library → Downloaded → Export MP3**, choose songs you have permission to copy and tap **Save MP3**. Find the copies in `Download/RUNXERA Music`. Originals stay in the app.

### Releases and checksums

| Edition | APK | SHA-256 |
| --- | --- | --- |
| [RUNXERA Music+ 1.6.5](https://github.com/fyrus7/RUNXERA-Music/releases/tag/v1.6.5) | [Download APK](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.5/RUNXERA-Music-Plus-1.6.5.apk) | [Verify](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.5/SHA256SUMS.txt) |
| [RUNXERA Music 1.6.4](https://github.com/fyrus7/RUNXERA-Music/releases/tag/v1.6.4) | [Download APK](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.4/RUNXERA-Music-1.6.4.apk) | [Verify](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.4/SHA256SUMS.txt) |
| [RUNXERA Music+ 1.6.3](https://github.com/fyrus7/RUNXERA-Music/releases/tag/v1.6.3) | [Download APK](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.3/RUNXERA-Music-Plus-1.6.3.apk) | [Verify](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.3/SHA256SUMS.txt) |
| [RUNXERA Music 1.6.2](https://github.com/fyrus7/RUNXERA-Music/releases/tag/v1.6.2) | [Download APK](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.2/RUNXERA-Music-1.6.2.apk) | [Verify](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.2/SHA256SUMS.txt) |
| [RUNXERA Music+ 1.6.1](https://github.com/fyrus7/RUNXERA-Music/releases/tag/v1.6.1) | [Download APK](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.1/RUNXERA-Music-Plus-1.6.1.apk) | [Verify](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.1/SHA256SUMS.txt) |
| [RUNXERA Music 1.6.0](https://github.com/fyrus7/RUNXERA-Music/releases/tag/v1.6.0) | [Download APK](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0.apk) | [Verify](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/SHA256SUMS.txt) |

Versions 1.6.0 and 1.6.1 sync directly with the RUNXERA Music watch app only.

## Garmin PRG downloads

These ZIPs install the **RUNXERA Music** watch app, version 1.6.0. The same PRG works with both phone editions. Choose the ZIP for your exact model and size. Extract `RXAUDIO.PRG`, copy it to `GARMIN/APPS` over USB, then safely disconnect the watch. Select **RUNXERA Music** under **Music Providers**.

Physical testing of the v1.6.0 PRGs is pending. For offline playback on the Forerunner 165 series, choose the **165 Music** model.

### Forerunner

| Watch model | PRG package |
| --- | --- |
| Forerunner 165 Music | [Download fr165m.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fr165m.zip) |
| Forerunner 255 Music | [Download fr255m.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fr255m.zip) |
| Forerunner 255s Music | [Download fr255sm.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fr255sm.zip) |
| Forerunner 265 | [Download fr265.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fr265.zip) |
| Forerunner 265s | [Download fr265s.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fr265s.zip) |
| Forerunner 570 42mm | [Download fr57042mm.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fr57042mm.zip) |
| Forerunner 570 47mm | [Download fr57047mm.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fr57047mm.zip) |
| Forerunner 955 / Solar | [Download fr955.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fr955.zip) |
| Forerunner 965 | [Download fr965.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fr965.zip) |
| Forerunner 970 | [Download fr970.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fr970.zip) |

### fēnix and related models

| Watch model | PRG package |
| --- | --- |
| fēnix 7 / quatix 7 | [Download fenix7.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenix7.zip) |
| fēnix 7 Pro | [Download fenix7pro.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenix7pro.zip) |
| fēnix 7S | [Download fenix7s.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenix7s.zip) |
| fēnix 7S Pro | [Download fenix7spro.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenix7spro.zip) |
| fēnix 7X / tactix 7 / quatix 7X Solar / Enduro 2 | [Download fenix7x.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenix7x.zip) |
| fēnix 7X Pro | [Download fenix7xpro.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenix7xpro.zip) |
| fēnix 8 43mm | [Download fenix843mm.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenix843mm.zip) |
| fēnix 8 47mm / 51mm / tactix 8 47mm / 51mm / quatix 8 47mm / 51mm | [Download fenix847mm.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenix847mm.zip) |
| fēnix 8 Pro 47mm / 51mm / MicroLED / quatix 8 Pro 47mm / 51mm | [Download fenix8pro47mm.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenix8pro47mm.zip) |
| fēnix 8 Solar 47mm | [Download fenix8solar47mm.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenix8solar47mm.zip) |
| fēnix 8 Solar 51mm / tactix 8 Solar 51mm | [Download fenix8solar51mm.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenix8solar51mm.zip) |
| fēnix E | [Download fenixe.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-fenixe.zip) |

### epix, Enduro 3 and related models

| Watch model | PRG package |
| --- | --- |
| Enduro 3 | [Download enduro3.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-enduro3.zip) |
| epix (Gen 2) / quatix 7 Sapphire | [Download epix2.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-epix2.zip) |
| epix Pro (Gen 2) 42mm | [Download epix2pro42mm.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-epix2pro42mm.zip) |
| epix Pro (Gen 2) 47mm / quatix 7 Pro | [Download epix2pro47mm.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-epix2pro47mm.zip) |
| epix Pro (Gen 2) 51mm / D2 Mach 1 Pro / tactix 7 – AMOLED Edition | [Download epix2pro51mm.zip](https://github.com/fyrus7/RUNXERA-Music/releases/download/v1.6.0/RUNXERA-Music-1.6.0-epix2pro51mm.zip) |

[Watch setup and sync](RX-AUDIO.md) · [Build from source](RUNXERA.md)

## Original Looptone documentation

<div align="center">
  <img src="apps/ui/public/favicon.svg" alt="" width="96" height="96" />
  <h1>Looptone</h1>
  <p>
    A self-hosted music player for desktop, Android and the web. Stream any song, save the ones you love
    for offline, and keep your library on your own device.
  </p>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-AGPL--3.0-blue" alt="License: AGPL-3.0" /></a>
</div>

<p align="center">
  <img src="docs/screenshots/home-desktop.png" alt="Looptone's Home on desktop, with the queue open" />
</p>

## Features

- **Search anything**, or paste a playlist link to import it.
- **A Home built from your listening**: what you played lately, your artists, new releases, and
  what's popular in the languages you pick.
- **Likes and playlists stay on your device.** No account, no sign-in.
- **Downloads** for offline listening, with their lyrics, plus your own music folder.
- **Synced lyrics**, with the song's video beside them.
- **Crossfade, an equalizer, volume levelling** and a sleep timer.
- **Karaoke**: turn the singer down, or off, while the song plays, and keep the backing vocals if
  you like. The vocals are removed on your own device, and each song is kept so it plays
  straight away next time. The Android app uses a lighter model, which can leave a faint singer.
- **A mini player** on desktop, and a layout that fits phone-sized screens.
- **Stats**: a heatmap of every day you listened, your streak, top songs and artists, when you
  listen, and liked songs you haven't played in a while.

## Screenshots

<p align="center">
  <img src="docs/screenshots/lyrics-desktop.png" alt="Now Playing on desktop: the cover beside synced lyrics" width="49%" />
  <img src="docs/screenshots/playlist-desktop.png" alt="A playlist on desktop with a song playing" width="49%" />
</p>

<p align="center">
  <img src="docs/screenshots/home-mobile.png" alt="Home on a phone-sized screen" width="23%" />
  &nbsp;
  <img src="docs/screenshots/search-mobile.png" alt="Search results on a phone-sized screen" width="23%" />
  &nbsp;
  <img src="docs/screenshots/lyrics-mobile.png" alt="Synced lyrics on a phone-sized screen" width="23%" />
  &nbsp;
  <img src="docs/screenshots/playlist-mobile.png" alt="A playlist on a phone-sized screen with the mini player" width="23%" />
</p>

## Run it

You need:

- [Node](https://nodejs.org) 22.18 or newer, and [pnpm](https://pnpm.io/installation)
- [Rust](https://www.rust-lang.org/tools/install) 1.89 or newer
- For the browser version: [yt-dlp](https://github.com/yt-dlp/yt-dlp) on your PATH, and
  [Deno](https://deno.com), which yt-dlp uses for YouTube. The desktop app gets its own.
- For karaoke: a recent browser (the desktop app has what it needs). It is quickest with a graphics
  card the browser can use through WebGPU, as Chrome and Edge can, and runs on the processor without
- For the desktop app only: the [Tauri prerequisites](https://v2.tauri.app/start/prerequisites/)

### In the browser

```sh
git clone <this repo>
cd looptone
pnpm install
pnpm -C apps/ui build
pnpm -C apps/native/server start
```

The first start builds the server, which takes a few minutes. Then open <http://127.0.0.1:4517>. The server only listens on your own computer.

### Desktop app (Windows)

```sh
pnpm desktop:build
```

The installer lands in `apps/native/src-tauri/target/release/bundle/nsis/`. The app downloads yt-dlp and Deno
from GitHub soon after its first start, checks them, and keeps yt-dlp up to date.

### Settings

| Variable            | What it does                       | Default                       |
| ------------------- | ---------------------------------- | ----------------------------- |
| `LOOPTONE_PORT`     | The port the server listens on     | `4517`                        |
| `LOOPTONE_DATA_DIR` | Where your library is stored       | See below                     |
| `LOOPTONE_YTDLP`    | The yt-dlp program to run          | `yt-dlp` on the PATH, or the desktop app's own |

Your library lives in `%APPDATA%\Looptone` on Windows, `~/Library/Application Support/Looptone`
on macOS, and `~/.local/share/looptone` on Linux.

## System design

Everything runs on your own device. The only things that leave it are requests to YouTube and
LRCLIB, and downloads: yt-dlp and Deno from GitHub for the desktop app, which keeps yt-dlp up to
date, and, if you set up karaoke, the models that remove the vocals (MDX-Net HQ 4 and KARA 2 from
GitHub, Spleeter from Hugging Face). Once downloaded, the models run on your own device.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/system-design-dark.svg" />
    <img src="docs/system-design-light.svg" alt="On your computer, the UI talks to the server, which keeps your library and song files, and the vocal remover takes out the singer for karaoke using MDX-Net. From the internet, the server gets songs from YouTube and synced lyrics from LRCLIB." />
  </picture>
</p>

The code is in four parts:

- **UI** (`apps/ui`): the whole app, written in React. It gets everything from the server except
  cover pictures, which load straight from YouTube.
- **Server** (`apps/native/server`): written in Rust, so it starts at once and takes little memory.
  It listens on `127.0.0.1` only, so nothing else on your network can reach it. It keeps your
  library in SQLite and serves the UI. The Windows, Mac and Android apps have it built in; for the
  browser version it runs on its own.
- **Apps** (`apps/native`): one Tauri project for the Windows, Mac and Android apps. Each starts the server and opens the UI.
- **Shared logic** (`packages/core`): types, the queue, YouTube links and the vocal remover's audio
  maths, used by the UI and the landing site.

## How it works

### Finding songs

- The server talks to **InnerTube**, the private API YouTube Music's own app uses.
- It covers search, charts, artist and album pages, and what plays next.
- If it fails, the server searches with [yt-dlp](https://github.com/yt-dlp/yt-dlp) instead.

### Playing a song

Looptone streams with **progressive download over HTTP range requests**, like any web audio player.

1. The server asks YouTube for the song's direct audio address, which takes about a tenth of a
   second. If YouTube gives none, [yt-dlp](https://github.com/yt-dlp/yt-dlp) finds one in a few
   seconds.
2. The server keeps that address until just before YouTube expires it.
3. The player asks the server for the audio a piece at a time, and the server passes each request
   on to YouTube.
4. The next songs' addresses are fetched ahead, so they start without a wait.

Downloads use the same address, and are saved exactly as YouTube serves them, with no re-encoding.
They and your own music play from disk and never touch YouTube.

### Karaoke

The page removes the vocals itself; the server never runs the model. This is **in-browser
machine-learning inference**: [ONNX Runtime Web](https://onnxruntime.ai) runs UVR's
**MDX-Net HQ 4**, a music source separation model (or **MDX-Net KARA 2**, which takes out the lead
singer and leaves the backing vocals), on your graphics card through **WebGPU**, or on
the processor through **WebAssembly** where there is no graphics card to use. Slower computers can
pick a light model in Settings, Deezer's **Spleeter**, and the Android app always uses it.

It works live: the song keeps playing, and the singer goes as soon as the part you are at is done.

1. The page fetches the few seconds around where the song is, then the rest of it. For YouTube's
   WebM files it finds that part through the file's index, with an **HTTP range request**.
2. The song is cut into overlapping chunks of about 6 seconds, the size the model takes. The chunk
   you are about to hear goes first, and the order changes when you jump. This runs in a web
   worker, so the app stays smooth.
3. A **short-time Fourier transform (STFT)** turns each chunk into a spectrogram: a picture of how
   loud each pitch is over time.
4. The model reads that picture and draws it again without the singer. This is the heavy part,
   and the only part on the graphics card or on all of the processor's cores.
5. An inverse STFT turns it back into sound, and the chunks are faded into each other.
6. An **AudioWorklet** plays the song minus its singer. The singer is the song minus the
   instrumental, so the slider sets how much of that is taken away.
7. Once every chunk is done, the browser encodes the instrumental as **Opus** and uploads it. The
   server keeps it for next time.

Steps 2 to 5 use the same settings as
[audio-separator](https://github.com/nomadkaraoke/python-audio-separator), a Python tool for the
same models.

- The server downloads each model once, when you ask for it, and checks its SHA-256 before using
  it: 56 MB for all vocals, 53 MB more for the lead singer only, 20 MB for the light one.
- The model holds over 1 GB of memory while it is loaded, so it is let go 5 minutes after its last
  song.
- Songs over 20 minutes long are left as they are.
- A processor may be slower than the song. Then the singer goes at the first spot from which it can
  stay ahead to the end, which the button tells you, and the rest is made after the song ends, so
  that next time it plays without the singer from the start.
- Threads need shared memory, which a browser only gives a **cross-origin isolated** page. The
  server sends the page with the COOP and COEP headers that ask for it.

## Development

The repo is a pnpm workspace: `packages/core` (shared logic), `apps/ui` (React, Vite) and
`apps/native` (Tauri, and the server in Rust).

```sh
pnpm dev            # server and UI together; open http://localhost:5173
pnpm lint
pnpm typecheck
pnpm test
cargo test --manifest-path apps/native/server/Cargo.toml
```

## Contributing

Bug reports, ideas and pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first.

## Status

Early: version 0.4.0. There are apps for Windows, Macs with Apple silicon, and arm64 Android phones.

## Disclaimer

Looptone isn't affiliated with YouTube or Google. It's for personal use: you're responsible for
following YouTube's terms and the laws where you live.

## License

[AGPL-3.0](LICENSE). You can use, change and share Looptone freely. If you share a changed
version, or run one as a service other people use, you must publish your source code under the
same license.
