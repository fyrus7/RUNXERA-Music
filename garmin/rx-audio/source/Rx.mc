import Toybox.System;
import Toybox.Application;
import Toybox.Application.Storage;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Media;

class RxApp extends Application.AudioContentProviderApp {
    function initialize() { AudioContentProviderApp.initialize(); }
    function getContentDelegate(args) {
        var alt = args instanceof Dictionary && args["restart"]==true;
        return new ToneDelegate(alt);
    }
    function getSyncDelegate() { return new RxSync(); }
    function getProviderIconInfo() { return new Media.ProviderIconInfo(Rez.Drawables.Icon,0xff4e6b); }
    function getSyncConfigurationView() { return menu(); }
    function getPlaybackConfigurationView() { return menu(); }
    function menu() {
        var result=Storage.getValue("result");
        var menu = new WatchUi.Menu2({:title=>"RUNXERA Music"});
        var tracks=queue();
        if (tracks.size()>0) {
            menu.addItem(new WatchUi.MenuItem("Play offline",tracks.size().toString()+" tracks",:listen,null));
            var groups=playlists();
            if (groups.size()>0) {
                menu.addItem(new WatchUi.MenuItem("Playlists",groups.size().toString()+" saved",:lists,null));
            }
            menu.addItem(new WatchUi.MenuItem("All tracks",tracks[0][1],:titles,null));
        }
        menu.addItem(new WatchUi.MenuItem("Sync playlist",result instanceof String ? result : "IP + PIN",:sync,null));
        var item=loadSample();
        if (item!=null) {
            menu.addItem(new WatchUi.MenuItem(tracks.size()>0?"Play test":"Play offline","Cached MP3",:sample,null));
            menu.addItem(new WatchUi.MenuItem("Restart at 0","Alternate player",:restart,null));
        }
        menu.addItem(new WatchUi.MenuItem("Download test","Test MP3",:download,null));
        menu.addItem(new WatchUi.MenuItem("Diagnostics","Audio 1.4.2",:info,null));
        return [menu,new ToneMenu()];
    }
}

// Small, bounded diagnostics. A logging failure must not stop playback.
function mark(key,value) {
    try {
        if (Storage.getValue(key)!=value) { Storage.setValue(key,value); }
    } catch(e) { System.println(value); }
}
function statusText(key) {
    var v=Storage.getValue(key);
    return v instanceof String ? v : "-";
}
function fetchRef(ref) {
    try { return Media.getCachedContentObj(ref); }
    catch(e) { return null; }
}
function queue() {
    var q=Storage.getValue("queue");
    if (q instanceof Dictionary) { return q["rows"]; }
    return q instanceof Array ? q : [];
}
function playlists() {
    var q=Storage.getValue("queue");
    return q instanceof Dictionary ? q["lists"] : [];
}
function rowsFor(group) {
    var all=queue();
    if (group==null || group<0) { return all; }
    var groups=playlists();
    if (group>=groups.size()) { return all; }
    var indexes=groups[group]["i"];
    var rows=[];
    for (var j=0;j<indexes.size();j++) { rows.add(all[indexes[j]]); }
    return rows;
}
function startTracks(group,position) {
    Storage.setValue("sample",false);
    Storage.setValue("choice",[group,position]);
    mark("stage","Requested");
    try { Media.startPlayback({"restart"=>false}); }
    catch(e) { mark("stage","Start error"); }
}
function showSongs(group,title) {
    var m=new WatchUi.Menu2({:title=>title});
    var rows=rowsFor(group);
    m.addItem(new WatchUi.MenuItem("Play all",rows.size().toString()+" tracks",:all,null));
    for (var i=0;i<rows.size();i++) {
        var subtitle=rows[i].size()>2 ? rows[i][2] : "";
        if (subtitle.length()==0) { subtitle="Track "+(i+1).toString(); }
        m.addItem(new WatchUi.MenuItem(rows[i][1],subtitle,i,null));
    }
    WatchUi.pushView(m,new SongKeys(group),WatchUi.SLIDE_UP);
}
class SongKeys extends WatchUi.Menu2InputDelegate {
    var group;
    function initialize(index) { Menu2InputDelegate.initialize(); group=index; }
    function onSelect(item) {
        var index=item.getId();
        startTracks(group,index instanceof Number ? index : 0);
    }
    function onBack() { WatchUi.popView(WatchUi.SLIDE_DOWN); }
}
class PlaylistKeys extends WatchUi.Menu2InputDelegate {
    function initialize() { Menu2InputDelegate.initialize(); }
    function onSelect(item) {
        var index=item.getId();
        showSongs(index,playlists()[index]["n"]);
    }
    function onBack() { WatchUi.popView(WatchUi.SLIDE_DOWN); }
}
function removeOld(rows,keep) {
    for (var i=0;i<rows.size();i++) {
        var id=rows[i][0];
        var safe=true;
        for (var j=0;j<keep.size();j++) {
            if (id.equals(keep[j][0])) { safe=false; }
        }
        if (safe && !id.equals(Storage.getValue("track"))) {
            try { Media.deleteCachedItem(new Media.ContentRef(id,Media.CONTENT_TYPE_AUDIO)); }
            catch(e) { mark("lookup","Cleanup skipped"); }
        }
    }
}
function loadSample() {
    var id=Storage.getValue("track");
    if (id!=null) {
        try {
            var saved=fetchRef(new Media.ContentRef(id,Media.CONTENT_TYPE_AUDIO));
            if (saved!=null) { mark("lookup","Cache OK"); return saved; }
        } catch(e) { mark("lookup","ID error"); }
    }
    if (Storage.getValue("multi")!=null) { return null; }
    try {
        var refs=Media.getContentRefIter({:contentType=>Media.CONTENT_TYPE_AUDIO});
        for (var i=0; refs!=null && i<10; ++i) {
            var ref=refs.next();
            if (ref==null) { break; }
            var item=fetchRef(ref);
            if (item!=null) {
                mark("track",ref.getId());
                mark("lookup","Recovered");
                return item;
            }
        }
        mark("lookup",id==null?"Empty":"Missing");
    } catch(e) { mark("lookup","Read error"); }
    return null;
}
class ToneMenu extends WatchUi.Menu2InputDelegate {
    function initialize() { Menu2InputDelegate.initialize(); }
    function onSelect(item) {
        var key=item.getId();
        if (key==:info) {
            var menu=new WatchUi.Menu2({:title=>"Audio 1.4.2"});
            menu.addItem(new WatchUi.ToggleMenuItem("Menu Play/Pause","Next playback",:menuPause,Storage.getValue("menuPause")==true,null));
            menu.addItem(new WatchUi.MenuItem("Cache",statusText("lookup"),:noop,null));
            menu.addItem(new WatchUi.MenuItem("Player",statusText("stage"),:noop,null));
            menu.addItem(new WatchUi.MenuItem("Event",statusText("event"),:noop,null));
            menu.addItem(new WatchUi.MenuItem("Sync",statusText("result"),:noop,null));
            WatchUi.pushView(menu,new InfoKeys(),WatchUi.SLIDE_UP);
            return;
        }
        if (key==:lists) {
            var names=new WatchUi.Menu2({:title=>"Playlists"});
            var groups=playlists();
            for (var i=0;i<groups.size();i++) {
                names.addItem(new WatchUi.MenuItem(groups[i]["n"],groups[i]["i"].size().toString()+" tracks",i,null));
            }
            WatchUi.pushView(names,new PlaylistKeys(),WatchUi.SLIDE_UP);
            return;
        }
        if (key==:titles) { showSongs(-1,"All tracks"); return; }
        if (key==:listen) { startTracks(-1,0); return; }
        if (key==:restart || key==:sample) {
            Storage.setValue("sample",true);
            mark("stage","Requested");
            mark("event","No event");
            try { Media.startPlayback({"restart"=>key==:restart}); }
            catch(e) { mark("stage","Start error"); }
            return;
        }
        var screen = new RxScreen(key==:sync);
        WatchUi.pushView(screen,new Controls(screen),WatchUi.SLIDE_UP);
    }
}

class InfoKeys extends WatchUi.Menu2InputDelegate {
    function initialize() { Menu2InputDelegate.initialize(); }
    function onSelect(item) {
        if (item instanceof WatchUi.ToggleMenuItem && item.getId()==:menuPause) {
            Storage.setValue("menuPause",item.isEnabled());
        }
    }
    function onBack() { WatchUi.popView(WatchUi.SLIDE_DOWN); }
}
class RxScreen extends WatchUi.View {
    var digits = [1,9,2,1,6,8,0,0,1,0,0,1];
    var cursor = 12;
    var note = "";
    var playlist;
    var pin=[0,0,0,0,0,0];
    function initialize(syncMode) {
        playlist=syncMode;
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
        if (cursor>12) {
            line(dc,27,"Playlist PIN",Graphics.FONT_SMALL,Graphics.COLOR_WHITE);
            for (var k=0;k<6;k++) {
                dc.setColor(cursor==13+k?pink:Graphics.COLOR_WHITE,Graphics.COLOR_TRANSPARENT);
                dc.drawText(dc.getWidth()*(30+8*k)/100,dc.getHeight()*41/100,Graphics.FONT_MEDIUM,pin[k].toString(),Graphics.TEXT_JUSTIFY_CENTER);
            }
            line(dc,60,"UP / DOWN  digit",Graphics.FONT_XTINY,Graphics.COLOR_WHITE);
            line(dc,72,cursor==18?"START  sync":"START  next",Graphics.FONT_XTINY,pink);
        } else if (cursor<12) {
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
            var msg=note.length()>0?note:playlist?"Playlist":(result instanceof String?result:"Ready");
            line(dc,44,msg,Graphics.FONT_MEDIUM,pink);
            line(dc,63,playlist?"START  PIN":"START  sync",Graphics.FONT_XTINY,Graphics.COLOR_WHITE);
            line(dc,73,"UP  edit IP",Graphics.FONT_XTINY,Graphics.COLOR_LT_GRAY);
        }
    }
}
class Controls extends WatchUi.BehaviorDelegate {
    var screen;
    function initialize(s) { BehaviorDelegate.initialize(); screen=s; }
    function change(by) {
        var i=screen.cursor;
        if (i>12) { screen.pin[i-13]=(screen.pin[i-13]+by+10)%10; }
        else if (i<12) { screen.digits[i]=(screen.digits[i]+by+10)%10; }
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
            if (screen.playlist && screen.cursor<18) {
                screen.cursor++;
                WatchUi.requestUpdate();
                return true;
            }
            var code="";
            if (screen.playlist) {
                for (var k=0;k<6;k++) { code+=screen.pin[k].toString(); }
            }
            Storage.setValue("pin",code);
            Storage.setValue("digits",screen.digits);
            Storage.setValue("host",screen.address());
            Storage.setValue("result","Pending");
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
    var base="";
    var songs=[];
    var groups=[];
    var pending=[];
    var before=[];
    var batch=false;
    function onStartSync() {
        Storage.deleteValue("until");
        var code=Storage.getValue("pin");
        Storage.deleteValue("pin");
        base="http://"+Storage.getValue("host")+":4519/rx/";
        batch=code instanceof String && code.length()==6;
        try {
            var leftovers=Storage.getValue("pending");
            if (leftovers instanceof Array) { removeOld(leftovers,queue()); Storage.deleteValue("pending"); }
            Communications.notifySyncProgress(1);
            if (batch) {
                Storage.setValue("multi",true);
                base+=code+"/";
                Communications.makeWebRequest(base+"list",null,{
                    :method=>Communications.HTTP_REQUEST_METHOD_GET,
                    :responseType=>Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
                },method(:manifestReply));
            } else {
                songs=[{"f"=>"mp3","t"=>"Test"}];
                download();
            }
        } catch(e) { finish("Request failed",false); }
    }
    function manifestReply(status as Number,data as Communications.ContentType or Null) as Void {
        if (done) { return; }
        try {
            if (status!=200 || !(data instanceof Dictionary)) { finish("Check IP/PIN",false); return; }
            songs=data["songs"];
            if (!(songs instanceof Array) || songs.size()<1 || songs.size()>5) { finish("Bad list",false); return; }
            for (var i=0;i<songs.size();i++) {
                var row=songs[i];
                if (!(row instanceof Dictionary) || !(row["t"] instanceof String) || row["t"].length()>192 ||
                    !("mp3".equals(row["f"]) || "m4a".equals(row["f"]))) { finish("Bad entry",false); return; }
            }
            var lists=data["lists"];
            if (lists instanceof Array && lists.size()<=5) {
                for (var g=0;g<lists.size();g++) {
                    var entry=lists[g];
                    var idx=entry["i"];
                    var name=entry["n"];
                    if (!(name instanceof String) || name.length()>150 || !(idx instanceof Array) ||
                        idx.size()==0 || idx.size()>songs.size()) { finish("Bad playlist",false); return; }
                    for (var k=0;k<idx.size();k++) {
                        if (!(idx[k] instanceof Number) || idx[k]<0 || idx[k]>=songs.size()) { finish("Bad index",false); return; }
                    }
                    groups.add({"n"=>name,"i"=>idx});
                }
            }
            download();
        } catch(e) { finish("List error",false); }
    }
    function cacheIds() {
        var refs=Media.getContentRefIter({:contentType=>Media.CONTENT_TYPE_AUDIO});
        var ids=[];
        while (refs!=null) {
            var ref=refs.next();
            if (ref==null) { break; }
            ids.add(ref.getId());
        }
        return ids;
    }
    function download() {
        var n=pending.size();
        var ext=songs[n]["f"];
        before=cacheIds();
        Storage.setValue("result","Getting "+(n+1).toString()+"/"+songs.size().toString());
        Communications.makeWebRequest(base+(batch?n.toString():"tone")+"."+ext,null,{
            :method=>Communications.HTTP_REQUEST_METHOD_GET,
            :responseType=>Communications.HTTP_RESPONSE_CONTENT_TYPE_AUDIO,
            :mediaEncoding=>"mp3".equals(ext)?Media.ENCODING_MP3:Media.ENCODING_M4A
        },method(:reply));
    }
    function reply(status as Number,data as Communications.ContentType or Null) as Void {
        handleAudio(status,data);
    }
    function handleAudio(status,data) {
        if (done) { return; }
        if (status!=200) { finish("Status "+status.toString(),false); return; }
        try {
            var ref=data instanceof Media.ContentRef ? data : null;
            if (data instanceof Media.Content) { ref=data.getContentRef(); }
            if (ref==null) {
                var ids=cacheIds();
                for (var i=0;i<ids.size();i++) {
                    if (before.indexOf(ids[i])<0) { ref=new Media.ContentRef(ids[i],Media.CONTENT_TYPE_AUDIO); break; }
                }
            }
            if (ref==null) { finish("No audio ref",false); return; }
            var id=ref.getId();
            var old=Storage.getValue("track");
            if (!batch) {
                Storage.setValue("track",id);
                if (old!=null) { removeOld([[old]],queue()); }
                finish("Offline ready",true);
                return;
            }
            var song=songs[pending.size()];
            var artist=song["a"];
            var album=song["b"];
            pending.add([id,song["t"],artist instanceof String && artist.length()<=160 ? artist : "",
                         album instanceof String && album.length()<=144 ? album : ""]);
            Storage.setValue("pending",pending);
            if (fetchRef(ref)==null) { finish("Cache not ready",false); return; }
            if (pending.size()<songs.size()) {
                Communications.notifySyncProgress(100*pending.size()/songs.size());
                download();
                return;
            }
            var previous=queue();
            Storage.setValue("queue",{"rows"=>pending,"lists"=>groups});
            Storage.setValue("choice",[-1,0]);
            mark("sample",false);
            removeOld(previous,pending);
            finish("Ready "+pending.size().toString(),true);
        } catch(e) { finish("Cache error",false); }
    }
    function cleanup() {
        if (batch) { removeOld(pending,queue()); Storage.deleteValue("pending"); }
    }
    function finish(msg,ok) {
        if (done) { return; }
        done=true;
        cleanup();
        Storage.setValue("result",msg);
        if (ok) { Communications.notifySyncProgress(100); }
        Communications.notifySyncComplete(ok?null:msg);
    }
    function onStopSync() {
        if (done) { return; }
        done=true;
        cleanup();
        Storage.deleteValue("until");
        Communications.cancelAllRequests();
        Storage.setValue("result","Stopped");
        Communications.notifySyncComplete(null);
    }
}

class ToneDelegate extends Media.ContentDelegate {
    var iter;
    var alternate;
    function initialize(alt) {
        ContentDelegate.initialize();
        alternate=alt;
        mark("stage",alt?"Restart":"Native");
        iter=new ToneIterator(alt);
    }
    function getContentIterator() { return iter; }
    function resetContentIterator() {
        iter.rewind();
        return iter;
    }
    function onRepeat() {
        iter.cycleRepeat();
        Media.requestPlaybackProfileUpdate();
    }
    function onShuffle() {
        iter.toggleShuffle();
        Media.requestPlaybackProfileUpdate();
    }
    function onSong(id,event,position) {
        iter.songEvent(id,event);
        var name="Event "+event.toString();
        if (event==Media.SONG_EVENT_START) { name="Start"; }
        else if (event==Media.SONG_EVENT_RESUME) { name="Resume"; }
        else if (event==Media.SONG_EVENT_PAUSE) { name="Pause"; }
        else if (event==Media.SONG_EVENT_PLAYBACK_NOTIFY) { name="Playing"; }
        else if (event==Media.SONG_EVENT_COMPLETE) { name="Complete"; }
        else if (event==Media.SONG_EVENT_STOP) { name="Stop"; }
        mark("event",name+" "+position.toString()+"s");
    }
}
class ToneIterator extends Media.ContentIterator {
    var alternate;
    function initialize(alt) {
        ContentIterator.initialize();
        alternate=alt;
        if (!alt && Storage.getValue("sample")!=true) {
            var choice=Storage.getValue("choice");
            if (choice instanceof Array && choice.size()==2) {
                rows=rowsFor(choice[0]);
                if (choice[1]>=0 && choice[1]<rows.size()) { pos=choice[1]; }
            } else { rows=queue(); }
        }
        if (rows.size()>0) {
            var saved=Storage.getValue("repeatMode");
            if (saved==Media.REPEAT_MODE_ONE || saved==Media.REPEAT_MODE_ALL) { mode=saved; }
            mixed=rows.size()>1 && Storage.getValue("shuffleOn")==true;
            reorder(pos);
        }
    }
    var mode=Media.REPEAT_MODE_OFF;
    var mixed=false;
    var complete=false;
    var order=[];
    function cycleRepeat() {
        if (mode==Media.REPEAT_MODE_OFF) { mode=Media.REPEAT_MODE_ALL; }
        else if (mode==Media.REPEAT_MODE_ALL) { mode=Media.REPEAT_MODE_ONE; }
        else { mode=Media.REPEAT_MODE_OFF; }
        complete=false;
        mark("repeatMode",mode);
    }
    function toggleShuffle() {
        if (order.size()<2) { return; }
        var current=order[pos];
        mixed=!mixed;
        reorder(current);
        mark("shuffleOn",mixed);
    }
    function reorder(current) {
        order=[];
        for (var i=0;i<rows.size();i++) { order.add(i); }
        pos=current;
        if (!mixed) { return; }
        // Keep the currently playing track first, randomize the remaining indexes once.
        order[current]=0;
        order[0]=current;
        pos=0;
        for (var n=order.size()-1;n>1;n--) {
            var j=1+(Toybox.Math.rand()%n);
            var tmp=order[n];
            order[n]=order[j];
            order[j]=tmp;
        }
    }
    function rewind() {
        pos=0;
        complete=false;
    }
    function songEvent(id,event) {
        if (order.size()==0) { return; }
        if (event==Media.SONG_EVENT_START || event==Media.SONG_EVENT_RESUME) { complete=false; }
        if (event==Media.SONG_EVENT_COMPLETE && rows[order[pos]][0].equals(id)) { complete=true; }
    }
    function target(by) {
        var count=order.size();
        if (count==0) { return -1; }
        // Only natural completion repeats one. Manual next and previous still navigate.
        if (mode==Media.REPEAT_MODE_ONE && complete && by==1) { return pos; }
        if (mode==Media.REPEAT_MODE_ALL) { return (pos+by+count)%count; }
        return pos+by;
    }
    var pos=0;
    var rows=[];
    function at(n) {
        if (n<0 || n>=rows.size()) { return null; }
        var row=rows[order[n]];
        var item=fetchRef(new Media.ContentRef(row[0],Media.CONTENT_TYPE_AUDIO));
        if (item==null) { return null; }
        try {
            var meta=item.getMetadata();
            if (meta==null) { meta=new Media.ContentMetadata(); }
            meta.title=row[1];
            if (row.size()>2 && row[2].length()>0) { meta.artist=row[2]; }
            if (row.size()>3 && row[3].length()>0) { meta.album=row[3]; }
            meta.trackNumber=order[n]+1;
            item.setMetadata(meta);
        } catch(e) { mark("stage","Metadata error"); }
        return item;
    }
    function move(by) {
        var index=target(by);
        var item=at(index);
        if (item!=null) { pos=index; complete=false; }
        return item;
    }
    function get() {
        if (rows.size()>0) { return at(pos); }
        var item=loadSample();
        if (item==null) { mark("stage","No track"); return null; }
        if (alternate) {
            try {
                var meta=new Media.ContentMetadata();
                meta.artist="RUNXERA Music";
                meta.title="Offline test";
                meta.album="FR265";
                meta.genre="Test";
                meta.trackNumber=1;
                var active=new Media.ActiveContent(item.getContentRef(),meta,Media.PLAYBACK_POSITION_START);
                mark("stage","At zero");
                return active;
            } catch(e) { mark("stage","Alt failed"); return item; }
        }
        mark("stage","MP3 handed off");
        return item;
    }
    function getPlaybackProfile() {
        var p=new Media.PlaybackProfile();
        // First control is the shortcut on FR265. Leave UP to the native player.
        var controls=[];
        if (rows.size()>1) {
            controls.add(Media.PLAYBACK_CONTROL_NEXT);
        }
        // The native player supplies the provider menu and volume.
        if (rows.size()>0) { controls.add(Media.PLAYBACK_CONTROL_REPEAT); }
        if (rows.size()>1) {
            controls.add(Media.PLAYBACK_CONTROL_SHUFFLE);
            controls.add(Media.PLAYBACK_CONTROL_PREVIOUS);
        }
        if (Storage.getValue("menuPause")==true) {
            controls.add(Media.PLAYBACK_CONTROL_PLAYBACK);
        }
        p.playbackControls=controls;
        p.attemptSkipAfterThumbsDown=false;
        p.requirePlaybackNotification=true;
        p.playbackNotificationThreshold=2;
        p.skipPreviousThreshold=4;
        return p;
    }
    function next() { return move(1); }
    function previous() { return move(-1); }
    function peekNext() { return at(target(1)); }
    function peekPrevious() { return at(target(-1)); }
    function canSkip() { return rows.size()>1; }
    function shuffling() { return mixed; }
    function repeatMode() { return mode; }
}
