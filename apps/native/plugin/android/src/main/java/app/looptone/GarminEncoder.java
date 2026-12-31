package app.looptone;

import android.content.Context;
import com.yausername.ffmpeg.FFmpeg;
import com.yausername.youtubedl_android.YoutubeDL;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.TimeUnit;

/** Normalize only completed, local downloads on NetworkProbe's background worker. */
final class GarminEncoder implements PlaylistShare.Encoder {
    private final Context app;
    private final File packages;
    GarminEncoder(Context context, File noBackup) {
        app=context.getApplicationContext();
        packages=new File(noBackup,"youtubedl-android/packages");
    }

    public void encode(File input, File output) throws Exception {
        // init unpacks bundled shared objects locally, even if the app is still starting.
        YoutubeDL.getInstance().init(app);
        FFmpeg.getInstance().init(app);
        File binary=new File(app.getApplicationInfo().nativeLibraryDir,"libffmpeg.so");
        if (!binary.canExecute() || !new File(packages,"ffmpeg/usr/lib").isDirectory()) throw new IOException("Encoder unavailable");
        transcode(binary,packages,input,output);
    }

    static String libraryPath(File packages) {
        // The Android FFmpeg binary also links to libraries in the Python package.
        return new File(packages,"python/usr/lib").getAbsolutePath()+File.pathSeparator+
               new File(packages,"ffmpeg/usr/lib").getAbsolutePath();
    }

    static String diagnostic(byte[] bytes, int size, File input, File output) {
        String text=new String(bytes,0,size,StandardCharsets.UTF_8)
            .replace(input.getAbsolutePath(),"<source>").replace(output.getAbsolutePath(),"<output>")
            .replaceAll("/(?:data|storage|sdcard)/\\S+", "<path>")
            .replaceAll("\\s+"," ").trim();
        return text.isEmpty() ? "" : " · "+text.substring(0,Math.min(text.length(),320));
    }

    static void transcode(File binary, File packages, File input, File output) throws Exception {
        if (Thread.currentThread().isInterrupted()) throw new InterruptedException();
        // Plain MPEG-1 Layer III, matching the known working watch sample. No artwork or tags.
        ProcessBuilder builder=new ProcessBuilder(binary.getAbsolutePath(),
            "-nostdin","-hide_banner","-loglevel","error","-n",
            "-protocol_whitelist","file","-format_whitelist","matroska,webm,mov,mp4,m4a,3gp,3g2,mj2,ogg,mp3",
            "-i",input.getAbsolutePath(),"-map","0:a:0","-vn","-sn","-dn",
            "-map_metadata","-1","-map_chapters","-1","-c:a","libmp3lame",
            "-ar","44100","-ac","2","-b:a","128k","-write_xing","0",
            "-id3v2_version","0","-write_id3v1","0","-f","mp3",output.getAbsolutePath());
        if (packages!=null) {
            builder.environment().put("LD_LIBRARY_PATH",libraryPath(packages));
            builder.environment().put("TMPDIR",output.getParent());
        }
        builder.redirectErrorStream(true);
        Process process=builder.start();
        try {
            process.getOutputStream().close();
            long limit=System.nanoTime()+TimeUnit.MINUTES.toNanos(5);
            try (InputStream log=process.getInputStream()) {
                byte[] buffer=new byte[4096];
                byte[] errors=new byte[4096];
                int used=0;
                while (true) {
                    if (Thread.currentThread().isInterrupted()) throw new InterruptedException();
                    if (System.nanoTime()>=limit) throw new IOException("Encoder timed out");
                    if (log.available()>0) {
                        int count=log.read(buffer);
                        if (count>0) {
                            int take=Math.min(count,errors.length-used);
                            System.arraycopy(buffer,0,errors,used,take);
                            used+=take;
                        }
                    }
                    int result;
                    try { result=process.exitValue(); }
                    catch (IllegalThreadStateException busy) { Thread.sleep(60); continue; }
                    if (result!=0) {
                        while (used<errors.length) {
                            int count=log.read(errors,used,errors.length-used);
                            if (count<=0) break;
                            used+=count;
                        }
                        throw new IOException("MP3 encoder exit "+result+diagnostic(errors,used,input,output));
                    }
                    break;
                }
            }
        } finally { process.destroy(); }
        try (DataInputStream stream=new DataInputStream(new FileInputStream(output))) {
            // MPEG-1 Layer III, 128 kbps, 44.1 kHz, stereo or joint stereo.
            int header=stream.readInt();
            if (output.length()<417 || (header & 0xfffefc00)!=0xfffa9000 || (header & 0xc0)==0xc0)
                throw new IOException("Unexpected MP3 header");
        }
    }
}
