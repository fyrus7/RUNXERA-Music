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
    final JSONArray lists = new JSONArray();
    private static String label(String s, int max) {
        return s.substring(0,s.offsetByCodePoints(0,Math.min(max,s.codePointCount(0,s.length()))));
    }
    private InetAddress owner;
    private int failures;

    interface Encoder { void encode(File input,File output) throws Exception; }
    interface Progress { void update(String message); }
    final List<File> temporary=new ArrayList<>();
    private final List<String> extensions=new ArrayList<>();
    String summary;
    void clear() {
        for (File file : temporary) file.delete();
    }
    PlaylistShare(File dir, String selection) throws Exception {
        prepare(dir,selection,null,null,null);
    }
    PlaylistShare() {}

    void prepare(File dir, String selection, File cache, Encoder encoder, Progress progress) throws Exception {
        if (selection.length()>250000) throw new IOException("Selection too large");
        JSONObject payload=selection.startsWith("{")?new JSONObject(selection):null;
        JSONArray tracks=payload==null?new JSONArray(selection):payload.getJSONArray("tracks");
        Map<String,Integer> positions=new HashMap<>();
        Set<String> seen=new HashSet<>();
        File root=dir.getCanonicalFile();
        int converted=0,missing=0,invalid=0;
        for (int i=0; i<tracks.length() && files.size()<5; i++) {
            if (Thread.currentThread().isInterrupted()) throw new InterruptedException();
            JSONObject track=tracks.getJSONObject(i);
            String id=track.getString("id");
            if (!seen.add(id)) continue;
            if (!id.matches("[a-zA-Z0-9_-]{11}")) { invalid++; continue; }
            File source=null;
            String type="";
            for (String ext : new String[]{"mp3","m4a","webm","opus","ogg"}) {
                File candidate=new File(root,id+"."+ext);
                if (!candidate.isFile() || !candidate.getCanonicalFile().equals(candidate) || candidate.length()==0) continue;
                source=candidate;
                type=ext;
                break;
            }
            if (source==null) { missing++; continue; }
            String title=track.optString("title","Track");
            title=label(title,48);
            if (encoder!=null) {
                progress.update("Converting "+type+" to MP3 · "+(files.size()+1)+" of "+Math.min(5,tracks.length())+" · "+title);
                File target=new File(cache,UUID.randomUUID().toString()+".mp3");
                temporary.add(target);
                try { encoder.encode(source,target); }
                catch (InterruptedException e) { throw e; }
                catch (Exception e) {
                    throw new IOException("Cannot convert "+type+" · "+title+" ("+e.getMessage()+").");
                }
                source=target;
                type="mp3";
                converted++;
            } else if (!type.equals("mp3") && !type.equals("m4a")) { continue; }
            positions.put(id,files.size());
            songs.put(new JSONObject().put("t",title).put("f",type)
                .put("a",label(track.optString("artist",""),40))
                .put("b",label(track.optString("album",""),36)));
            extensions.add(type);
            files.add(source);
        }
        JSONArray selected=payload==null?null:payload.optJSONArray("playlists");
        for(int i=0; selected!=null && i<selected.length() && lists.length()<5; i++) {
            JSONObject group=selected.getJSONObject(i);
            JSONArray ids=group.getJSONArray("ids");
            Set<Integer> unique=new LinkedHashSet<>();
            for(int j=0;j<ids.length();j++) {
                Integer index=positions.get(ids.getString(j));
                if(index!=null) unique.add(index);
            }
            if(!unique.isEmpty()) lists.put(new JSONObject()
                .put("n",label(group.optString("name","Playlist"),36))
                .put("i",new JSONArray(unique)));
        }
        summary="Playlists "+lists.length()+" · Ready "+files.size()+" · MP3 128 kbps · Converted "+converted+" · Missing or unsupported "+missing+" · Invalid IDs "+invalid;
        if (files.isEmpty()) throw new IOException("No shareable tracks. "+summary);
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
            if (path.equals(i+"."+extensions.get(i))) selected=f;
        }
        if (!listing && selected==null) return false;
        owner=socket.getInetAddress();
        byte[] json = listing ? ("{\"songs\":"+songs+",\"lists\":"+lists+"}").getBytes(StandardCharsets.UTF_8) : null;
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
