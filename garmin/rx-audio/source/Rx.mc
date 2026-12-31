import Toybox.Application;
import Toybox.Application.Storage;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Media;

class RxApp extends Application.AudioContentProviderApp {
    function initialize() { AudioContentProviderApp.initialize(); }
    function getContentDelegate(args) { return new ToneDelegate(); }
    function getSyncDelegate() { return new RxSync(); }
    function getProviderIconInfo() { return new Media.ProviderIconInfo(Rez.Drawables.Icon,0xff4e6b); }
    function getSyncConfigurationView() { return menu(); }
    function getPlaybackConfigurationView() { return menu(); }
    function menu() {
        var result=Storage.getValue("result");
        var menu = new WatchUi.Menu2({:title=>"RUNXERA Music"});
        if (Storage.getValue("track")!=null) {
            menu.addItem(new WatchUi.MenuItem("Play offline","8 beeps / 12 sec",:listen,null));
        }
        menu.addItem(new WatchUi.MenuItem("Download test", result instanceof String ? result : "Phone IP",:download,null));
        return [menu,new ToneMenu()];
    }
}

class ToneMenu extends WatchUi.Menu2InputDelegate {
    function initialize() { Menu2InputDelegate.initialize(); }
    function onSelect(item) {
        if (item.getId()==:listen) { Media.startPlayback(null); return; }
        var screen = new RxScreen();
        WatchUi.pushView(screen,new Controls(screen),WatchUi.SLIDE_UP);
    }
}

class RxScreen extends WatchUi.View {
    var digits = [1,9,2,1,6,8,0,0,1,0,0,1];
    var cursor = 12;
    var note = "";
    function initialize() {
        View.initialize();
        var last = Storage.getValue("digits");
        if (last instanceof Array && last.size()==12) { digits=last; }
        else { cursor=0; }
    }
    function part(i) { return digits[i]*100+digits[i+1]*10+digits[i+2]; }
    function address() {
        return Lang.format("$1$.$2$.$3$.$4$",[part(0),part(3),part(6),part(9)]);
    }
    function valid() {
        var a=part(0); var b=part(3);
        return b<=255 && part(6)<=255 && part(9)<=255 &&
          (a==10 || (a==172 && b>=16 && b<=31) || (a==192 && b==168));
    }
    function line(dc,y,s,font,color) {
        dc.setColor(color,Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth()/2,dc.getHeight()*y/100,font,s,Graphics.TEXT_JUSTIFY_CENTER);
    }
    function onUpdate(dc) {
        dc.setColor(Graphics.COLOR_WHITE,Graphics.COLOR_BLACK);
        dc.clear();
        var pink = 0xff4e6b;
        line(dc,12,"RX AUDIO",Graphics.FONT_SMALL,pink);
        if (cursor<12) {
            line(dc,25,"Phone IPv4",Graphics.FONT_XTINY,Graphics.COLOR_LT_GRAY);
            var step=dc.getWidth()/18;
            for (var i=0;i<12;i++) {
                var x=dc.getWidth()/2 + (i+i/3-7)*step;
                dc.setColor(i==cursor?pink:Graphics.COLOR_WHITE,Graphics.COLOR_TRANSPARENT);
                dc.drawText(x,dc.getHeight()*39/100,Graphics.FONT_MEDIUM,digits[i].toString(),Graphics.TEXT_JUSTIFY_CENTER);
                if (i%3==2 && i!=11) {
                    dc.drawText(x+step,dc.getHeight()*39/100,Graphics.FONT_MEDIUM,".",Graphics.TEXT_JUSTIFY_CENTER);
                }
            }
            line(dc,57,"UP / DOWN  digit",Graphics.FONT_XTINY,Graphics.COLOR_LT_GRAY);
            line(dc,68,"START  next",Graphics.FONT_XTINY,Graphics.COLOR_WHITE);
            line(dc,77,"BACK  prev",Graphics.FONT_XTINY,Graphics.COLOR_WHITE);
        } else {
            line(dc,28,address(),Graphics.FONT_SMALL,Graphics.COLOR_WHITE);
            var result=Storage.getValue("result");
            var msg=note.length()>0?note:(result instanceof String?result:"Ready");
            line(dc,44,msg,Graphics.FONT_MEDIUM,pink);
            line(dc,63,"START  sync",Graphics.FONT_XTINY,Graphics.COLOR_WHITE);
            line(dc,73,"UP  edit IP",Graphics.FONT_XTINY,Graphics.COLOR_LT_GRAY);
        }
    }
}
class Controls extends WatchUi.BehaviorDelegate {
    var screen;
    function initialize(s) { BehaviorDelegate.initialize(); screen=s; }
    function change(by) {
        var i=screen.cursor;
        if (i<12) { screen.digits[i]=(screen.digits[i]+by+10)%10; }
        else { screen.cursor=0; screen.note=""; }
        WatchUi.requestUpdate();
        return true;
    }
    function onPreviousPage() { return change(1); }
    function onNextPage() { return change(-1); }
    function onBack() {
        if (screen.cursor==12 || screen.cursor==0) { WatchUi.popView(WatchUi.SLIDE_DOWN); return true; }
        screen.cursor--;
        WatchUi.requestUpdate();
        return true;
    }
    function onSelect() {
        if (screen.cursor<12) {
            screen.cursor++;
            if (screen.cursor==12) {
                Storage.deleteValue("result");
                if (!screen.valid()) { screen.note="Invalid IP"; }
            }
        } else if (!screen.valid()) {
            screen.cursor=0;
            screen.note="";
        } else {
            Storage.setValue("digits",screen.digits);
            Storage.setValue("host",screen.address());
            Storage.setValue("result","Test pending");
            Storage.setValue("until",Toybox.Time.now().value()+120);
            try { Communications.startSync(); }
            catch (e) { Storage.setValue("result","Sync failed"); Storage.deleteValue("until"); }
        }
        WatchUi.requestUpdate();
        return true;
    }
}
class RxSync extends Communications.SyncDelegate {
    function initialize() { SyncDelegate.initialize(); }
    function isSyncNeeded() {
        var end=Storage.getValue("until");
        return end instanceof Number && end>Toybox.Time.now().value();
    }
    var done=false;
    function onStartSync() {
        Storage.deleteValue("until");
        var ip=Storage.getValue("host");
        Storage.setValue("result","Downloading");
        try {
            Communications.notifySyncProgress(1);
            var options = {
                :method=>Communications.HTTP_REQUEST_METHOD_GET,
                :responseType=>Communications.HTTP_RESPONSE_CONTENT_TYPE_AUDIO,
                :mediaEncoding=>Media.ENCODING_MP3
            };
            Communications.makeWebRequest("http://"+ip+":4519/rx/tone.mp3",null,options,method(:reply));
        } catch(e) { finish("Request failed",false); }
    }
    function reply(status as Number,data as Communications.ContentType or Null) as Void {
        handleAudio(status,data);
    }
    function handleAudio(status,data) {
        if (done) { return; }
        if (status!=200) { finish("Status "+status.toString(),false); return; }
        try {
            var ref = data instanceof Media.ContentRef ? data : null;
            if (data instanceof Media.Content) { ref=data.getContentRef(); }
            var old=Storage.getValue("track");
            // Some runtimes expose a completed audio download only through the cache.
            if (ref==null) {
                var list=Media.getContentRefIter({:contentType=>Media.CONTENT_TYPE_AUDIO});
                if (list!=null) {
                    var candidate=list.next();
                    while (candidate!=null) {
                        if (old==null || !candidate.getId().equals(old)) { ref=candidate; break; }
                        candidate=list.next();
                    }
                }
            }
            if (ref==null) { finish("No audio ref",false); return; }
            var id=ref.getId();
            Storage.setValue("track",id);
            if (old!=null && !id.equals(old)) {
                try { Media.deleteCachedItem(new Media.ContentRef(old,Media.CONTENT_TYPE_AUDIO)); }
                catch(e) { System.println("Previous sample unavailable"); }
            }
            finish("Offline ready",true);
        } catch(e) { finish("Cache error",false); }
    }
    function finish(msg,ok) {
        if (done) { return; }
        done=true;
        Storage.setValue("result",msg);
        if (ok) { Communications.notifySyncProgress(100); }
        Communications.notifySyncComplete(ok?null:msg);
    }
    function onStopSync() {
        if (done) { return; }
        done=true;
        Storage.deleteValue("until");
        Communications.cancelAllRequests();
        Storage.setValue("result","Stopped");
        Communications.notifySyncComplete(null);
    }
}

class ToneDelegate extends Media.ContentDelegate {
    var iter;
    function initialize() { ContentDelegate.initialize(); iter=new ToneIterator(); }
    function getContentIterator() { return iter; }
    function resetContentIterator() { iter=new ToneIterator(); return iter; }
    function onSong(id,event,position) {}
}
class ToneIterator extends Media.ContentIterator {
    var track=null;
    function initialize() {
        ContentIterator.initialize();
        var id=Storage.getValue("track");
        if (id==null) { return; }
        try {
            var ref=new Media.ContentRef(id,Media.CONTENT_TYPE_AUDIO);
            var item=Media.getCachedContentObj(ref);
            if (item!=null) {
                var meta=new Media.ContentMetadata();
                meta.artist="RUNXERA Music";
                meta.title="Offline test";
                meta.album="FR265";
                meta.genre="Test";
                meta.trackNumber=1;
                track=new Media.Content(ref,meta);
            }
        } catch(e) { System.println("Sample not found"); }
    }
    function get() { return track; }
    function getPlaybackProfile() {
        var p=new Media.PlaybackProfile();
        p.playbackControls=[Media.PLAYBACK_CONTROL_PLAYBACK,Media.PLAYBACK_CONTROL_VOLUME,Media.PLAYBACK_CONTROL_LIBRARY,Media.PLAYBACK_CONTROL_SOURCE];
        p.requirePlaybackNotification=false;
        return p;
    }
    function next() { return null; }
    function previous() { return null; }
    function peekNext() { return null; }
    function peekPrevious() { return null; }
    function canSkip() { return false; }
    function shuffling() { return false; }
    function repeatMode() { return Media.REPEAT_MODE_OFF; }
}
