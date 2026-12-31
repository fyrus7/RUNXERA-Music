package app.looptone;

import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import org.json.*;

/** A fixed selection of completed downloads. Never resolve paths supplied by the HTTP client. */
final class PlaylistShare {
    final List<File> files = new ArrayList<>();
    final JSONArray songs = new JSONArray();
    private InetAddress owner;
    private int failures;

    PlaylistShare(File dir, String selection) throws Exception {
        if (selection.length() > 100000) throw new IOException();
        JSONArray tracks = new JSONArray(selection);
        Set<String> seen = new HashSet<>();
        File root = dir.getCanonicalFile();
        for (int i=0; i<tracks.length() && files.size()<5; i++) {
            JSONObject track = tracks.getJSONObject(i);
            String id = track.getString("id");
            if (!id.matches("[a-zA-Z0-9_-]{11}") || !seen.add(id)) continue;
            for (String ext : new String[]{"mp3","m4a"}) {
                File file = new File(root,id+"."+ext);
                if (!file.isFile() || !file.getCanonicalFile().equals(file) || file.length()==0) continue;
                String title = track.optString("title","Track");
                int end = title.offsetByCodePoints(0,Math.min(36,title.codePointCount(0,title.length())));
                songs.put(new JSONObject().put("t",title.substring(0,end)).put("f",ext));
                files.add(file);
                break;
            }
        }
    }

    boolean serve(Socket socket, ServerSocket server, String request, String pin, long end) throws IOException {
        String[] parts = request.split(" ");
        String prefix = "/rx/"+pin+"/";
        if (parts.length!=3 || !(parts[0].equals("GET") || parts[0].equals("HEAD")) ||
            !parts[1].startsWith(prefix) || (owner!=null && !owner.equals(socket.getInetAddress()))) {
            socket.getOutputStream().write("HTTP/1.1 404 Not Found\r\nContent-Length: 2\r\nConnection: close\r\n\r\n{}".getBytes(StandardCharsets.US_ASCII));
            if (owner==null && ++failures>=5) server.close();
            return false;
        }
        String path = parts[1].substring(prefix.length()).split("[?]",2)[0];
        boolean listing = path.equals("list");
        File selected = null;
        for (int i=0;i<files.size();i++) {
            File f = files.get(i);
            if (path.equals(i+f.getName().substring(11))) selected=f;
        }
        if (!listing && selected==null) return false;
        owner=socket.getInetAddress();
        byte[] json = listing ? ("{\"songs\":"+songs+"}").getBytes(StandardCharsets.UTF_8) : null;
        String mime = listing ? "application/json" : path.endsWith(".mp3") ? "audio/mpeg" : "audio/mp4";
        try (InputStream in = listing ? new ByteArrayInputStream(json) : new FileInputStream(selected)) {
            long length = listing ? json.length : ((FileInputStream)in).getChannel().size();
            OutputStream out = socket.getOutputStream();
            out.write(("HTTP/1.1 200 OK\r\nContent-Type: "+mime+"\r\nContent-Length: "+length+
                "\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n").getBytes(StandardCharsets.US_ASCII));
            if (parts[0].equals("HEAD")) return false;
            byte[] buffer = new byte[16384];
            while (length>0 && !server.isClosed() && System.nanoTime()<end) {
                int n = in.read(buffer,0,(int)Math.min(buffer.length,length));
                if (n<0) return false;
                out.write(buffer,0,n);
                length-=n;
            }
            out.flush();
            return !listing && length==0;
        }
    }
}
