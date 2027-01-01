package app.looptone;

import android.content.ContentResolver;
import android.content.ContentValues;
import android.content.Context;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.provider.MediaStore;
import java.io.*;
import java.util.UUID;
import org.json.JSONArray;
import org.json.JSONObject;

/** One process-wide job. An empty request reads its status after screen navigation. */
final class Mp3Export {
    private static String status = "";
    private static Thread worker;

    static synchronized String command(Context app, String selection) {
        if (Build.VERSION.SDK_INT < 29) return "MP3 export requires Android 10 or later.";
        if ("cancel".equals(selection) && worker != null) worker.interrupt();
        if (selection.isEmpty() || "cancel".equals(selection) || worker != null) return status;
        if (selection.length() > 1200000) return "Select fewer tracks and try again.";
        status = "Running · Starting…";
        worker = new Thread(() -> run(app, selection), "mp3-export");
        worker.start();
        return status;
    }

    private static void run(Context app, String selection) {
        int saved = 0, failed = 0;
        String lastFailure = "";
        String result = "Finished";
        try {
            JSONArray songs = new JSONArray(selection);
            File root = new File(app.getFilesDir(), "looptone/data/downloads").getCanonicalFile();
            GarminEncoder encoder = new GarminEncoder(app, app.getNoBackupFilesDir());
            for (int i = 0; i < songs.length(); i++) {
                if (Thread.interrupted()) throw new InterruptedException();
                JSONObject song = songs.getJSONObject(i);
                String name = filename(song);
                synchronized (Mp3Export.class) {
                    status = "Running · " + (i + 1) + "/" + songs.length() + " · " + name;
                }
                File temp = new File(app.getCacheDir(), UUID.randomUUID() + ".mp3");
                try {
                    File source = source(root, song.getString("id"));
                    if (!source.getName().endsWith(".mp3")) {
                        encoder.encode(source, temp);
                        source = temp;
                    }
                    publish(app.getContentResolver(), source, name);
                    saved++;
                } catch (InterruptedException e) {
                    throw e;
                } catch (Exception e) {
                    failed++;
                    lastFailure = " · Last failure: " + name + ". Check downloads and free space.";
                } finally {
                    temp.delete();
                }
            }
        } catch (InterruptedException e) {
            result = "Stopped";
        } catch (Exception e) {
            result = "Could not finish export";
        } finally {
            synchronized (Mp3Export.class) {
                status = result + " · " + saved + " saved · " + failed + " failed" + lastFailure;
                worker = null;
            }
        }
    }

    static File source(File root, String id) throws IOException {
        if (!id.matches("[a-zA-Z0-9_-]{11}")) throw new IOException("Invalid ID");
        for (String ext : new String[]{"mp3", "webm", "m4a", "opus", "ogg"}) {
            File file = new File(root, id + "." + ext);
            if (file.isFile() && file.length() > 0 && file.equals(file.getCanonicalFile())) return file;
        }
        throw new IOException("Download unavailable");
    }

    static String filename(JSONObject song) {
        String artist = song.optString("artist").trim();
        String name = ((artist.isEmpty() ? "" : artist + " - ") + song.optString("title"))
            .replaceAll("[\\p{Cntrl}\\\\/:*?\"<>|]", "_").replaceFirst("^[. ]+", "").trim();
        if (name.isEmpty()) name = "Track";
        return name.substring(0, name.offsetByCodePoints(0, Math.min(60, name.codePointCount(0, name.length())))) + ".mp3";
    }

    @android.annotation.TargetApi(29)
    private static void publish(ContentResolver resolver, File file, String name) throws Exception {
        ContentValues values = new ContentValues();
        values.put(MediaStore.MediaColumns.DISPLAY_NAME, name);
        values.put(MediaStore.MediaColumns.MIME_TYPE, "audio/mpeg");
        values.put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS + "/RUNXERA Music/");
        values.put(MediaStore.MediaColumns.IS_PENDING, 1);
        Uri uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values);
        if (uri == null) throw new IOException("Cannot create download");
        boolean complete = false;
        try {
            try (InputStream input = new FileInputStream(file);
                 OutputStream output = resolver.openOutputStream(uri)) {
                if (output == null) throw new IOException("Cannot open download");
                byte[] buffer = new byte[65536];
                int n;
                while ((n = input.read(buffer)) != -1) {
                    if (Thread.interrupted()) throw new InterruptedException();
                    output.write(buffer, 0, n);
                }
            }
            values.clear();
            values.put(MediaStore.MediaColumns.IS_PENDING, 0);
            complete = resolver.update(uri, values, null, null) == 1;
            if (!complete) throw new IOException("Cannot publish download");
        } finally {
            if (!complete) resolver.delete(uri, null, null);
        }
    }
}
