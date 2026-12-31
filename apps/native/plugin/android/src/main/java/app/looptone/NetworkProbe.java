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
    private long deadline;
    private Socket client;
    private int count;
    static String share(String ip, File dir, String selection) {
        try {
            PlaylistShare batch = new PlaylistShare(dir,selection);
            if (!batch.files.isEmpty()) return INSTANCE.run("start",ip,batch);
        } catch (Exception ignored) {}
        return "{\"error\":\"No compatible files. Select completed MP3 or M4A downloads. WebM is skipped.\"}";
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
            server.bind(new InetSocketAddress(ip, PORT), 5);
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
            public void run() { synchronized(NetworkProbe.this) { if(listener==server) stop(); } }
        },seconds*1000L);
        new Thread(() -> {
            try {
                while (!server.isClosed() && System.nanoTime() < end) {
                    try (Socket peer = server.accept()) {
                        synchronized(this) { if(listener!=server) break; client=peer; }
                        peer.setSoTimeout(1500);
                        if (answer(peer, server, challenge, end,batch)) {
                            synchronized (this) { if (listener == server) replies++; }
                        }
                    } catch (IOException ignored) { /* Idle timeout or disconnected client. */ }
                }
            } finally {
                timer.cancel();
                try { server.close(); } catch(IOException ignored) {}
            }
        }, "runxera-probe").start();
    }

    boolean answer(Socket peer, ServerSocket server, String pin, long end, PlaylistShare batch) throws IOException {
        InputStream in = new BufferedInputStream(peer.getInputStream());
        long limit = Math.min(end,System.nanoTime()+TimeUnit.SECONDS.toNanos(2));
        StringBuilder headers = new StringBuilder();
        while (headers.length() < 4096 && System.nanoTime() < limit) {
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
