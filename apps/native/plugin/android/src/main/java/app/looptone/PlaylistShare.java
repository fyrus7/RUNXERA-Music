package app.looptone;

import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import org.json.*;

/** A fixed selection of completed downloads. Never resolve paths supplied by the HTTP client. */
final class PlaylistShare {
    boolean playerTarget;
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
    volatile String summary;
    volatile long lastContact;
    private Encoder encoder;
    private File cache, output;
    private Thread worker;
    private int target=-1;
    private boolean closed;
    private String failure;
    private final List<Long> modified=new ArrayList<>(), lengths=new ArrayList<>();
    private String revision;

    private static String key(byte[] digest) {
        StringBuilder result=new StringBuilder();
        for (int i=0;i<16;i++) {
            result.append(Character.forDigit((digest[i]>>>4)&15,16));
            result.append(Character.forDigit(digest[i]&15,16));
        }
        return result.toString();
    }
    private static String fingerprint(File file,String id) throws Exception {
        java.security.MessageDigest md=java.security.MessageDigest.getInstance("SHA-256");
        md.update(id.getBytes(StandardCharsets.US_ASCII));
        byte[] buf=new byte[65536];
        try(InputStream in=new BufferedInputStream(new FileInputStream(file))) {
            int n;
            while((n=in.read(buf))!=-1) {
                if(Thread.currentThread().isInterrupted()) throw new InterruptedException();
                md.update(buf,0,n);
            }
        }
        return key(md.digest());
    }

    synchronized void clear() {
        closed=true;
        if(worker!=null) worker.interrupt();
        if(output!=null) output.delete();
    }

    // One on-demand encode at a time. Short polls let Garmin keep reporting progress.
    private synchronized JSONObject ready(int n) throws Exception {
        if(closed) throw new IOException();
        if(target!=n && worker==null) {
            if(output!=null) output.delete();
            target=n;
            failure=null;
            final File source=files.get(n);
            final File temp=new File(cache,UUID.randomUUID()+".mp3");
            output=temp;
            summary="Converting "+(n+1)+"/"+files.size()+" · "+songs.getJSONObject(n).getString("t");
            worker=new Thread(()->{
                String error=null;
                try {
                    if(source.length()!=lengths.get(n) || source.lastModified()!=modified.get(n))
                        throw new IOException("Download changed. Start sharing again.");
                    encoder.encode(source,temp);
                    if(temp.length()<417 || temp.length()>Integer.MAX_VALUE) throw new IOException("Invalid MP3 length");
                } catch(Exception e) { error="Cannot prepare track "+(n+1)+". Check downloads and free space."; }
                synchronized(PlaylistShare.this) {
                    if(closed || error!=null) temp.delete();
                    failure=error;
                    if(error!=null) summary=error;
                    worker=null;
                    PlaylistShare.this.notifyAll();
                }
            },"rx-mp3");
            worker.start();
        }
        if(worker!=null) wait(1200);
        if(target!=n || worker!=null) return new JSONObject().put("bytes",0);
        if(failure!=null) return new JSONObject().put("bytes",-1);
        return new JSONObject().put("bytes",output.length());
    }
    void prepare(File dir, String selection, File cache, Encoder encoder, Progress progress) throws Exception {
        this.cache=cache; this.encoder=encoder;
        if (selection.length()>1200000) throw new IOException("Selection too large");
        JSONObject payload=selection.startsWith("{")?new JSONObject(selection):null;
        playerTarget=payload!=null && "player".equals(payload.optString("watchApp"));
        JSONArray tracks=payload==null?new JSONArray(selection):payload.getJSONArray("tracks");
        Map<String,Integer> positions=new HashMap<>();
        Set<String> seen=new HashSet<>();
        File root=dir.getCanonicalFile();
        int missing=0,invalid=0;
        for (int i=0; i<tracks.length() && files.size()<500; i++) {
            if (Thread.currentThread().isInterrupted()) throw new InterruptedException();
            JSONObject track=tracks.getJSONObject(i);
            String id=track.getString("id");
            if (!seen.add(id)) continue;
            if (!id.matches("[a-zA-Z0-9_-]{11}")) { invalid++; continue; }
            File source=null;

            for (String ext : new String[]{"mp3","m4a","webm","opus","ogg"}) {
                File candidate=new File(root,id+"."+ext);
                if (!candidate.isFile() || !candidate.getCanonicalFile().equals(candidate) || candidate.length()==0) continue;
                source=candidate;
                break;
            }
            if (source==null) { missing++; continue; }
            String title=track.optString("title","Track");
            title=label(title,48);
            progress.update("Checking "+(i+1)+"/"+tracks.length()+" · "+title);
            long stamp=source.lastModified(), length=source.length();
            String token=fingerprint(source,id);
            if(source.lastModified()!=stamp || source.length()!=length) throw new IOException("Download changed. Retry.");
            modified.add(stamp); lengths.add(length);
            positions.put(id,files.size());
            songs.put(new JSONObject().put("t",title).put("k",token)
                .put("a",label(track.optString("artist",""),40))
                .put("b",label(track.optString("album",""),36)));

            files.add(source);
        }
        JSONArray selected=payload==null?null:payload.optJSONArray("playlists");
        for(int i=0; selected!=null && i<selected.length() && lists.length()<20; i++) {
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
        if (files.isEmpty() || lists.length()==0 || invalid+missing>0)
            throw new IOException("Check downloads · Missing or unsupported "+missing+" · Invalid IDs "+invalid);
        revision=key(java.security.MessageDigest.getInstance("SHA-256").digest(
            (songs.toString()+lists.toString()).getBytes(StandardCharsets.UTF_8)));
        summary="Waiting for watch · "+lists.length()+" playlists · "+files.size()+" tracks";
    }

    private static int index(String path, String prefix, int max) {
        if (!path.startsWith(prefix)) return -1;
        String part=path.substring(prefix.length());
        if(!part.matches("[0-9]{1,3}")) return -1;
        int n=Integer.parseInt(part);
        return n<max?n:-1;
    }
    private static boolean reject(Socket socket) throws IOException {
        socket.getOutputStream().write("HTTP/1.1 404 Not Found\r\nContent-Length: 2\r\nConnection: close\r\n\r\n{}".getBytes(StandardCharsets.US_ASCII));
        return false;
    }

    boolean serve(Socket socket, ServerSocket server, String request, String pin, long end) throws IOException {
        String[] parts = request.split(" ");
        String prefix = "/rx/"+pin+"/";
        if (parts.length!=3 || !(parts[0].equals("GET") || parts[0].equals("HEAD")) ||
            !parts[1].startsWith(prefix) || (owner!=null && !owner.equals(socket.getInetAddress()))) {
            if(owner==null) {
                summary="Request rejected · check the PIN on your watch";
                if(++failures>=5) server.close();
            }
            return reject(socket);
        }
        String path=parts[1].substring(prefix.length()).split("[?]",2)[0];
        int page=index(path,"page/",(files.size()+7)/8);
        int group=index(path,"group/",lists.length());
        int prep=index(path,"ready/",files.size());
        int track=path.endsWith(".mp3")?index(path.substring(0,path.length()-4),"audio/",files.size()):-1;
        JSONObject answer=new JSONObject();
        File selected=null;
        try {
            if(path.equals("hello")) {
                answer.put("v",2).put("n",files.size()).put("g",lists.length()).put("r",revision);
                summary="Watch connected · checking library";
            } else if(path.equals("list")) {
                summary=playerTarget ? "Update RUNXERA Player on your watch" : "Update RUNXERA Music on your watch";
                return reject(socket);
            } else if(page>=0) {
                JSONArray rows=new JSONArray();
                for(int i=page*8;i<Math.min(files.size(),page*8+8);i++) rows.put(songs.get(i));
                answer.put("songs",rows);
                summary="Comparing tracks "+(page*8+1)+"–"+Math.min(files.size(),page*8+8);
            } else if(group>=0) {
                answer=lists.getJSONObject(group);
                summary="Updating playlist "+(group+1)+"/"+lists.length();
            } else if(prep>=0) {
                answer=ready(prep);
            } else if(track>=0) {
                synchronized(this) {
                    if(worker!=null || track!=target || failure!=null || output==null || !output.isFile()) return reject(socket);
                    selected=output;
                }
                summary="Sending "+(track+1)+"/"+files.size();
            } else if(path.equals("commit")) {
                answer.put("ok",1);
                summary="Playlists sent · confirm on your watch";
            } else return reject(socket);
        } catch(Exception e) { throw new IOException(e); }
        owner=socket.getInetAddress();
        lastContact=System.nanoTime();
        boolean listing=selected==null;
        byte[] json=listing?answer.toString().getBytes(StandardCharsets.UTF_8):null;
        String mime=listing?"application/json":"audio/mpeg";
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
                lastContact=System.nanoTime();
            }
            out.flush();
            return !listing && length==0;
        }
    }
}
