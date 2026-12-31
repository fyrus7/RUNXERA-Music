package app.looptone;

import android.content.Context;
import com.yausername.ffmpeg.FFmpeg;
import java.io.*;
import java.util.concurrent.TimeUnit;

/** Normalize only completed, local downloads on NetworkProbe's background worker. */
final class GarminEncoder implements PlaylistShare.Encoder {
    private final Context app;
    private final File libraries;
    GarminEncoder(Context context, File noBackup) {
        app=context.getApplicationContext();
        libraries=new File(noBackup,"youtubedl-android/packages/ffmpeg/usr/lib");
    }

    public void encode(File input, File output) throws Exception {
        FFmpeg.getInstance().init(app);
        File binary=new File(app.getApplicationInfo().nativeLibraryDir,"libffmpeg.so");
        if (!binary.canExecute() || !libraries.isDirectory()) throw new IOException("Encoder unavailable");
        transcode(binary,libraries,input,output);
    }

    static void transcode(File binary, File libraries, File input, File output) throws Exception {
        if (Thread.currentThread().isInterrupted()) throw new InterruptedException();
        // Plain MPEG-1 Layer III, matching the known working watch sample. No artwork or tags.
        ProcessBuilder builder=new ProcessBuilder(binary.getAbsolutePath(),
            "-nostdin","-hide_banner","-loglevel","error","-n",
            "-protocol_whitelist","file","-format_whitelist","matroska,webm,mov,mp4,m4a,3gp,3g2,mj2,ogg,mp3",
            "-i",input.getAbsolutePath(),"-map","0:a:0","-vn","-sn","-dn",
            "-map_metadata","-1","-map_chapters","-1","-c:a","libmp3lame",
            "-ar","44100","-ac","2","-b:a","128k","-write_xing","0",
            "-id3v2_version","0","-write_id3v1","0","-f","mp3",output.getAbsolutePath());
        if (libraries!=null) {
            builder.environment().put("LD_LIBRARY_PATH",libraries.getAbsolutePath());
            builder.environment().put("TMPDIR",output.getParent());
        }
        builder.redirectErrorStream(true);
        Process process=builder.start();
        try {
            process.getOutputStream().close();
            long limit=System.nanoTime()+TimeUnit.MINUTES.toNanos(5);
            try (InputStream log=process.getInputStream()) {
                byte[] buffer=new byte[4096];
                while (true) {
                    if (Thread.currentThread().isInterrupted()) throw new InterruptedException();
                    if (System.nanoTime()>=limit) throw new IOException("Encoder timed out");
                    if (log.available()>0) log.read(buffer);
                    int result;
                    try { result=process.exitValue(); }
                    catch (IllegalThreadStateException busy) { Thread.sleep(60); continue; }
                    if (result!=0) throw new IOException("MP3 encoder exit "+result);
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
