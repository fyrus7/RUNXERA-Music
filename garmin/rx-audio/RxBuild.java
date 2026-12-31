import java.nio.file.*;
import java.util.zip.*;
import java.util.regex.*;
import java.time.*;
import java.time.format.*;
import java.util.*;

class RxBuild {
    static Path compiler(String dir) {
        Path root = Path.of(dir.strip().replace("\uFEFF", "").replace("\"", ""));
        Path jar = root.resolve("bin/monkeybrains.jar");
        return Files.isRegularFile(jar) ? jar : root.resolve("monkeybrains.jar");
    }

    static Path findCompiler(String[] args) throws Exception {
        if (args.length > 0 && !args[0].isBlank()) {
            Path jar = compiler(args[0]);
            if (Files.isRegularFile(jar)) return jar;
            throw new Exception("No monkeybrains.jar in the specified SDK folder.");
        }
        for (String env : List.of("APPDATA","LOCALAPPDATA")) {
            if (System.getenv(env)==null) continue;
            Path cfg = Path.of(System.getenv(env),"Garmin","ConnectIQ","current-sdk.cfg");
            if (Files.isRegularFile(cfg)) {
                String dir = Files.readString(cfg).strip();
                if (!dir.isBlank() && Files.isRegularFile(compiler(dir))) return compiler(dir);
            }
        }
        throw new Exception("Activate the SDK in Garmin SDK Manager or drag its bin folder onto Build-Release.cmd.");
    }

    static boolean installed(String id) {
        for (String env : List.of("APPDATA","LOCALAPPDATA")) {
            String home=System.getenv(env);
            if(home!=null && Files.isRegularFile(Path.of(home,"Garmin","ConnectIQ","Devices",id,"compiler.json"))) return true;
        }
        return false;
    }

    static void build(String id, String version, Path root, Path compiler, Path key, String manifest) throws Exception {
        Path work=Files.createDirectory(root.resolve(id));
        // Only reference the current profile so a partial SDK installation can build.
        Files.writeString(work.resolve("manifest.xml"),manifest.replaceFirst("(?s)<iq:products>.*?</iq:products>",
            "<iq:products><iq:product id=\""+id+"\"/></iq:products>"));
        Files.copy(Path.of("monkey.jungle"),work.resolve("monkey.jungle"));
        for (String folder : List.of("source","resources")) {
            try(var paths=Files.walk(Path.of(folder))) {
                for(Path p:paths.toList()) {
                    if(Files.isDirectory(p)) Files.createDirectories(work.resolve(p));
                    else if(p.toString().matches(".*[.](mc|xml|png)")) Files.copy(p,work.resolve(p));
                }
            }
        }
        String javaExe=ProcessHandle.current().info().command().orElseThrow();
        int rc=new ProcessBuilder(javaExe,"-Xms256m","-Dfile.encoding=UTF-8","-cp",
            compiler.toAbsolutePath().toString(),"com.garmin.monkeybrains.Monkeybrains","-d",id,
            "-f","monkey.jungle","-y",key.toAbsolutePath().toString(),"-l","1","-r","-o","RXAUDIO.PRG")
            .directory(work.toFile()).inheritIO().start().waitFor();
        Path prg=work.resolve("RXAUDIO.PRG");
        if(rc!=0 || !Files.isRegularFile(prg) || Files.size(prg)==0)
            throw new Exception("Compiler failed for "+id);
        Path zip=root.resolve("public/RUNXERA-Music-"+version+"-"+id+".zip");
        Path tmp=work.resolve("package.tmp");
        try(var out=new ZipOutputStream(Files.newOutputStream(tmp))) {
            out.putNextEntry(new ZipEntry("RXAUDIO.PRG"));
            Files.copy(prg,out);
            out.closeEntry();
            out.putNextEntry(new ZipEntry("README.txt"));
            out.write(("RUNXERA Music "+version+" | Garmin profile "+id+" only\r\n"+
                "Check your watch model before copying RXAUDIO.PRG to GARMIN/APPS via USB.\r\n"+
                "Keep the filename unchanged. Safely disconnect and select RUNXERA Music in Music Providers.\r\n"+
                "Android: Settings > Garmin Sync > select downloaded playlists > Share playlist.\r\n"+
                "Watch: Sync playlist > enter phone IP and PIN. Use a trusted Wi-Fi network or hotspot.\r\n"+
                "Connect Bluetooth headphones directly to the watch for offline playback.\r\n").getBytes(java.nio.charset.StandardCharsets.UTF_8));
            out.closeEntry();
        }
        Files.move(tmp,zip);
        System.out.println("Built "+zip);
    }

    public static void main(String[] args) throws Exception {
        Path compiler=findCompiler(args);
        Path key=Path.of(System.getenv("LOCALAPPDATA"),"RunxeraMusic","rxlink.der");
        if(!Files.isRegularFile(key)) throw new Exception("Restore your original signing key at "+key+". No replacement was generated.");
        String manifest=Files.readString(Path.of("manifest.xml"));
        var v=Pattern.compile("<iq:application[^>]* version=\"([0-9.]+)\"").matcher(manifest);
        if(!v.find()) throw new Exception("Missing app version");
        String version=v.group(1);
        String only=args.length>1?args[1].strip():"";
        var products=Pattern.compile("<iq:product id=\"([a-z0-9]+)\"").matcher(manifest);
        List<String> selected=new ArrayList<>(),skipped=new ArrayList<>(),failed=new ArrayList<>();
        while(products.find()) {
            String id=products.group(1);
            if(only.isEmpty()?installed(id):id.equals(only)) selected.add(id);
            else skipped.add(id);
        }
        if(only.isEmpty()) System.out.println("Profiles not installed: "+skipped);
        if(selected.isEmpty()) throw new Exception("Install a listed profile in SDK Manager, or run Build-Release.cmd \"\" DEVICE_ID.");
        Path root=Files.createDirectories(Path.of("bin",version+"-"+LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMdd-HHmmss-SSS"))));
        Files.createDirectory(root.resolve("public"));
        for(String id:selected) {
            try {
                build(id,version,root,compiler,key,manifest);
                if(!only.isEmpty()) Files.copy(root.resolve(id+"/RXAUDIO.PRG"),Path.of("bin/RXAUDIO.PRG"),StandardCopyOption.REPLACE_EXISTING);
            } catch(Exception error) {
                failed.add(id);
                System.err.println(id+": "+error);
            }
        }
        System.out.println("Built "+(selected.size()-failed.size())+" of "+selected.size()+" requested profiles. Packages: "+root.resolve("public").toAbsolutePath());
        if(!failed.isEmpty()) throw new Exception("Failed profiles: "+failed);
    }
}
