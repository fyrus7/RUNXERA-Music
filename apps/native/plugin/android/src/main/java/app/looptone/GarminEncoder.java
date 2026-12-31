package app.looptone;

import android.content.Context;
import android.net.Uri;
import android.os.Handler;
import android.os.Looper;
import androidx.media3.common.MediaItem;
import androidx.media3.common.MimeTypes;
import androidx.media3.common.util.UnstableApi;
import androidx.media3.transformer.*;
import java.io.*;
import java.util.concurrent.*;

@UnstableApi
final class GarminEncoder implements PlaylistShare.Encoder {
    private final Context app;
    GarminEncoder(Context context) { app=context.getApplicationContext(); }

    // Called on the preparation worker. Transformer and all its callbacks use the main looper.
    public void encode(File input, File output) throws Exception {
        Handler main=new Handler(Looper.getMainLooper());
        CountDownLatch finished=new CountDownLatch(1);
        final class Job implements Transformer.Listener {
            Transformer transformer;
            String error;
            void start() {
                try {
                    transformer=new Transformer.Builder(app)
                        .setAudioMimeType(MimeTypes.AUDIO_AAC).addListener(this).build();
                    EditedMediaItem item=new EditedMediaItem.Builder(MediaItem.fromUri(Uri.fromFile(input)))
                        .setRemoveVideo(true).build();
                    transformer.start(item,output.getAbsolutePath());
                } catch (RuntimeException ex) {
                    error=ex.getClass().getSimpleName();
                    finished.countDown();
                }
            }
            @Override public void onCompleted(Composition composition, ExportResult result) {
                finished.countDown();
            }
            @Override public void onError(Composition composition, ExportResult result, ExportException ex) {
                error=ex.getErrorCodeName();
                finished.countDown();
            }
            void cancel() {
                try { if (transformer!=null) transformer.cancel(); }
                catch (RuntimeException ignored) {}
                finally { output.delete(); }
            }
        }
        Job job=new Job();
        main.post(job::start);
        try {
            if (!finished.await(5,TimeUnit.MINUTES)) throw new IOException("Timeout");
        } catch (InterruptedException | IOException ex) {
            main.post(job::cancel);
            throw ex;
        }
        if (job.error!=null) throw new IOException(job.error);
        if (!output.isFile() || output.length()==0) throw new IOException("Empty output");
    }
}
