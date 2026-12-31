package app.looptone;

import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.*;
import java.util.concurrent.TimeUnit;
import org.json.JSONArray;
import org.json.JSONObject;

/** One temporary listener for either public test audio or a PIN-protected selection. */
public final class NetworkProbe {
    private static final int PORT = 4519;
    private static final NetworkProbe INSTANCE = new NetworkProbe();
    private ServerSocket listener;
    private volatile long deadline;
    private Socket client;
    private int count;
    private Thread worker;
    private String preparing, problem;
    private PlaylistShare current;
    static String share(String ip, File dir, String selection, File cacheDir, PlaylistShare.Encoder encoder) {
        return INSTANCE.prepare(ip,dir,selection,new File(cacheDir,"rx-audio-export"),encoder);
    }
    private synchronized String prepare(String ip,File dir,String selection,File cache,PlaylistShare.Encoder encoder) {
        stop();
        preparing="Checking downloaded files…";
        worker=new Thread(() -> {
            PlaylistShare batch=new PlaylistShare();
            boolean published=false;
            try {
                if (!cache.isDirectory() && !cache.mkdirs()) throw new IOException("Cache unavailable");
                File[] stale=cache.listFiles();
                if (stale!=null) for (File f : stale) {
                    if (f.getName().matches("[a-f0-9-]{36}[.](m4a|mp3)") && f.lastModified()<System.currentTimeMillis()-3600000L) f.delete();
                }
                batch.prepare(dir,selection,cache,encoder,message -> {
                    synchronized(this) { if(worker==Thread.currentThread()) preparing=message; }
                });
                synchronized(this) {
                    if (worker!=Thread.currentThread()) return;
                    if (!interfaces().containsKey(ip)) throw new IOException("Network changed. Refresh and select the phone address.");
                    begin(InetAddress.getByName(ip),900,batch);
                    current=batch;
                    published=true;
                    worker=null;
                    preparing=null;
                }
            } catch (Exception ex) {
                synchronized(this) {
                    if (worker==Thread.currentThread()) {
                        problem=ex instanceof IOException && ex.getMessage()!=null ? ex.getMessage() : "Preparation failed. Check downloads and try again.";
                        worker=null;
                        preparing=null;
                    }
                }
            } finally { if (!published) batch.clear(); }
        },"runxera-export");
        worker.start();
        return run("status","");
    }
    private volatile int replies;
    private volatile int transfers;
    private static volatile byte[] audio;
    static void installTone(byte[] data) {
        if (data.length > 0 && data.length < 300000) audio = data;
    }
    private String address, code;

    static Map<String,String> interfaces() throws SocketException {
        Map<String,String> out = new TreeMap<>();
        for (NetworkInterface net : Collections.list(NetworkInterface.getNetworkInterfaces())) {
            String name = net.getName();
            if (net.isLoopback() || !net.isUp() || net.isPointToPoint() ||
                name.matches("(?i)(rmnet|ccmni|pdp|wwan|tun|vpn|v4-|clat|ipsec|wg).*")) continue;
            for (InetAddress ip : Collections.list(net.getInetAddresses())) {
                if (ip instanceof Inet4Address && ip.isSiteLocalAddress()) {
                    out.put(ip.getHostAddress(), name);
                }
            }
        }
        return out;
    }

    public static String command(String action, String ip) {
        return INSTANCE.run(action, ip);
    }

    private String run(String action, String ip) { return run(action,ip,null); }

    private synchronized String run(String action, String ip, PlaylistShare batch) {
        try {
            if ("stop".equals(action)) stop();
            if (current!=null && current.lastContact>0) deadline=current.lastContact+TimeUnit.MINUTES.toNanos(15);
            if (listener != null && (listener.isClosed() || System.nanoTime() >= deadline)) stop();
            Map<String,String> found = interfaces();
            if (listener != null && !found.containsKey(address)) stop();
            if ("start".equals(action)) {
                if (!found.containsKey(ip)) return "{\"error\":\"Refresh addresses and choose an active network.\"}";
                stop();
                begin(InetAddress.getByName(ip), batch==null?300:900,batch);
            }
            JSONArray options = new JSONArray();
            for (Map.Entry<String,String> item : found.entrySet()) {
                options.put(new JSONObject().put("ip", item.getKey()).put("name",item.getValue()));
            }
            JSONObject status = new JSONObject().put("options", options);
            if (preparing!=null) status.put("preparing",preparing);
            if (problem!=null) { status.put("error",problem); problem=null; }
            if (current!=null) status.put("summary",current.summary);
            if (listener != null) {
                status.put("count",count).put("ip",address).put("code",code).put("replies",replies).put("transfers", transfers)
                    .put("seconds",Math.max(0,TimeUnit.NANOSECONDS.toSeconds(deadline-System.nanoTime())));
            }
            return status.toString();
        } catch (Exception e) {
            stop();
            return "{\"error\":\"Network unavailable. Check local network permission and port 4519.\"}";
        }
    }

    synchronized void stop() {
        if (worker!=null) worker.interrupt();
        worker=null;
        preparing=null;
        problem=null;
        if (current!=null) current.clear();
        current=null;
        if (listener != null) try { listener.close(); } catch(IOException ignored) {}
        if (client != null) try { client.close(); } catch(IOException ignored) {}
        client = null;
        listener = null;
    }

    synchronized void begin(InetAddress ip, int seconds) throws IOException {
        begin(ip,seconds,null);
    }

    private synchronized void begin(InetAddress ip, int seconds, PlaylistShare batch) throws IOException {
        count = batch==null?0:batch.files.size();
        int base = batch==null?1000:100000;
        final String challenge = Integer.toString(base + new SecureRandom().nextInt(base*9));
        final ServerSocket server = new ServerSocket();
        try {
            server.setReuseAddress(true);
            for(int attempt=0;;attempt++) {
                try { server.bind(new InetSocketAddress(ip, PORT), 5); break; }
                catch(BindException busy) {
                    if(attempt>=3) throw busy;
                    try { Thread.sleep(80L*(attempt+1)); }
                    catch(InterruptedException e) { Thread.currentThread().interrupt(); throw new IOException("Sharing cancelled"); }
                }
            }
            server.setSoTimeout(500);
        } catch (IOException e) { server.close(); throw e; }
        address = ip.getHostAddress();
        replies = 0;
        transfers = 0;
        code = challenge;
        listener = server;
        final long end = System.nanoTime() + TimeUnit.SECONDS.toNanos(seconds);
        deadline = end;
        final Timer timer = new Timer(true);
        timer.schedule(new TimerTask() {
            public void run() { synchronized(NetworkProbe.this) {
                if (listener!=server) { cancel(); return; }
                if (batch!=null && batch.lastContact>0) deadline=batch.lastContact+TimeUnit.MINUTES.toNanos(15);
                if(System.nanoTime()>=deadline) stop();
            } }
        },seconds*1000L,1000L);
        new Thread(() -> {
            try {
                while (!server.isClosed()) {
                    if(batch!=null && batch.lastContact>0) {
                        synchronized(this) { if(listener==server) deadline=batch.lastContact+TimeUnit.MINUTES.toNanos(15); }
                    }
                    if(System.nanoTime()>=deadline) break;
                    try (Socket peer = server.accept()) {
                        synchronized(this) { if(listener!=server) break; client=peer; }
                        peer.setSoTimeout(5000);
                        if (answer(peer, server, challenge, deadline,batch)) {
                            synchronized (this) { if (listener == server) replies++; }
                        }
                    } catch (IOException ignored) { /* Idle timeout or disconnected client. */ }
                }
            } finally {
                timer.cancel();
                synchronized(this) { if(listener==server) stop(); }
                try { server.close(); } catch(IOException ignored) {}
            }
        }, "runxera-probe").start();
    }

    boolean answer(Socket peer, ServerSocket server, String pin, long end, PlaylistShare batch) throws IOException {
        InputStream in = new BufferedInputStream(peer.getInputStream());
        long limit = Math.min(end,System.nanoTime()+TimeUnit.SECONDS.toNanos(6));
        StringBuilder headers = new StringBuilder();
        while (headers.length() < 8192 && System.nanoTime() < limit) {
            int c = in.read();
            if (c < 0) return false;
            headers.append((char)c);
            int n = headers.length();
            if (n < 4 || c != 10 || !headers.substring(n-4).equals("\r\n\r\n")) continue;
            String request = headers.toString().split("\\r\\n",2)[0];
            if (batch!=null) {
                if (batch.serve(peer,server,request,pin,end)) {
                    synchronized(this) { if(listener==server) transfers++; }
                }
                return false;
            }
            if (request.matches("(GET|HEAD) /rx/tone[.]mp3(\\?[^ ]*)? HTTP/1\\.[01]") && audio!=null) {
                byte[] data = audio;
                String header = "HTTP/1.1 200 OK\r\nContent-Type: audio/mpeg\r\nContent-Length: "
                    + data.length + "\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n";
                OutputStream out = peer.getOutputStream();
                out.write(header.getBytes(StandardCharsets.US_ASCII));
                if (request.startsWith("HEAD ")) return false;
                for (int at=0;at<data.length;at+=8192) {
                    if (server.isClosed() || System.nanoTime()>=end) return false;
                    out.write(data,at,Math.min(8192,data.length-at));
                }
                out.flush();
                synchronized(this) { if (listener==server) transfers++; }
                return false;
            }
            boolean ok = headers.toString().split("\r\n",2)[0].matches("GET /rx/test(\\?[^ ]*)? HTTP/1\\.[01]");
            String body = ok ? "{\"rx\":1,\"code\":\"" + pin + "\"}" : "{}";
            String response = "HTTP/1.1 " + (ok?"200 OK":"404 Not Found") +
                "\r\nContent-Type: application/json\r\nCache-Control: no-store\r\nConnection: close\r\nContent-Length: "
                + body.length()+"\r\n\r\n"+body;
            if (server.isClosed() || System.nanoTime() >= limit) return false;
            peer.getOutputStream().write(response.getBytes(StandardCharsets.US_ASCII));
            return ok;
        }
        return false;
    }
}
