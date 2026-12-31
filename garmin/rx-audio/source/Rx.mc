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
        var delegate=new ToneDelegate(alt);
        if (args instanceof Dictionary && args["seek"] instanceof Number) {
            delegate.iter.restore(args);
        }
        return delegate;
    }
    function getSyncDelegate() { return new RxSync(); }
    function getProviderIconInfo() { return new Media.ProviderIconInfo(Rez.Drawables.Icon,0xff4e6b); }
    function getSyncConfigurationView() { return menu(); }
    function getPlaybackConfigurationView() { return menu(); }
    function menu() {
        var result=Storage.getValue("result");
        var menu = new WatchUi.Menu2({:title=>"RUNXERA Music"});
        var tracks=queue();
        var active=nowSession();
        if (active!=null && tracks.size()>0) {
            menu.addItem(new WatchUi.MenuItem("Now Playing",active[2],:now,null));
        }
        if (tracks.size()>0) {
            menu.addItem(new WatchUi.MenuItem("Play offline",tracks.size().toString()+" tracks",:listen,null));
            var groups=playlists();
            if (groups.size()>0) {
                menu.addItem(new WatchUi.MenuItem("Playlists",groups.size().toString()+" saved",:lists,null));
            }
            menu.addItem(new WatchUi.MenuItem("All tracks",rowAt(tracks[0])[1],:titles,null));
            if (active!=null) {
                menu.addItem(new WatchUi.MenuItem("Restart list","From first track",:fromStart,null));
            }
        }
        menu.addItem(new WatchUi.MenuItem("Sync playlist",result instanceof String ? result : "IP + PIN",:sync,null));
        menu.addItem(new WatchUi.MenuItem("Manage Music",tracks.size().toString()+" tracks",:manage,null));
        var item=loadSample();
        if (item!=null) {
            menu.addItem(new WatchUi.MenuItem(tracks.size()>0?"Play test":"Play offline","Cached MP3",:sample,null));
            menu.addItem(new WatchUi.MenuItem("Restart at 0","Alternate player",:restart,null));
        }
        menu.addItem(new WatchUi.MenuItem("Download test","Test MP3",:download,null));
        menu.addItem(new WatchUi.MenuItem("Diagnostics","Audio 1.5.1",:info,null));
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
// Catalog pages are isolated from the currently playable bank until the final pointer write.
function catalog() { return Storage.getValue("catalog"); }
function pageName(bank,n) { return bank+"p"+n.toString(); }
function listName(bank,n) { return bank+"g"+n.toString(); }
function bankRow(bank,n) {
    var page=Storage.getValue(pageName(bank,n/8));
    return page instanceof Array && page.size()>n%8 ? page[n%8] : null;
}
function rowAt(value) {
    if (value instanceof Array) { return value; }
    return bankRow(catalog()["bank"],value);
}
function legacyRows() {
    var q=Storage.getValue("queue");
    if (q instanceof Dictionary) { return q["rows"]; }
    return q instanceof Array ? q : [];
}
function queue() {
    var cat=catalog();
    if (cat==null) { return legacyRows(); }
    if (cat["live"] instanceof Array) { return cat["live"]; }
    var rows=[];
    for (var i=0;i<cat["n"];i++) { rows.add(i); }
    return rows;
}
function playlists() {
    var cat=catalog();
    if (cat!=null) { return cat["groups"]; }
    var q=Storage.getValue("queue");
    return q instanceof Dictionary ? q["lists"] : [];
}
function rowsFor(group) {
    if (group==null || group<0) { return queue(); }
    var groups=playlists();
    if (group>=groups.size()) { return queue(); }
    var cat=catalog();
    if (cat!=null) { return listIndexes(cat,groups,group); }
    var all=queue();
    var indexes=groups[group]["i"];
    var rows=[];
    for (var j=0;j<indexes.size();j++) { rows.add(all[indexes[j]]); }
    return rows;
}
function freeAudio() {
    try {
        var stats=Media.getCacheStatistics();
        if (stats.capacity>0 && stats.size>=0) { return stats.capacity-stats.size; }
    } catch(e) {}
    return null;
}
// A bookmark is not proof that the player is running.
function nowSession() {
    var active=Storage.getValue("now");
    return active instanceof Array && active.size()>=3 ? active : null;
}
function forgetSession() {
    if (Storage.getValue("now")!=null) { Storage.deleteValue("now"); }
}
function showPlayer() {
    var active=nowSession();
    if (active!=null) {
        var rows=rowsFor(active[1]);
        var first=active.size()>7 ? active[7] : 0;
        for (var i=first;i<rows.size();i++) {
            if (!rowAt(rows[i])[0].equals(active[0])) { continue; }
            var sec=0;
            var savedOrder=null;
            if (active.size()>=7) {
                sec=active[3];
                var age=Toybox.Time.now().value()-active[4];
                if (active[5] && age>0 && age<900) { sec+=age; }
                savedOrder=active[6];
            }
            launch(active[1],i,{"restart"=>false,"seek"=>sec,"id"=>active[0],"order"=>savedOrder});
            return;
        }
    }
    startTracks(-1,0);
}
function startTracks(group,position) {
    launch(group,position,{"restart"=>false});
}
function launch(group,position,args) {
    try {
        Storage.setValue("sample",false);
        Storage.setValue("choice",[group,position]);
        mark("stage","Requested");
        Media.startPlayback(args);
    } catch(e) {
        mark("stage","Start error");
        if (WatchUi has :showToast) { WatchUi.showToast("Playback failed",null); }
    }
}
function showSongs(group,title) { songPage(group,title,0,true); }
function songPage(group,title,start,push) {
    var m=new WatchUi.Menu2({:title=>title});
    var rows=rowsFor(group);
    m.addItem(new WatchUi.MenuItem("Play all",rows.size().toString()+" tracks",:all,null));
    if (start>0) { m.addItem(new WatchUi.MenuItem("Previous page",null,:prevPage,null)); }
    for (var i=start;i<rows.size() && i<start+20;i++) {
        var row=rowAt(rows[i]);
        var subtitle=row.size()>2 ? row[2] : "";
        if (subtitle.length()==0) { subtitle="Track "+(i+1).toString(); }
        m.addItem(new WatchUi.MenuItem(row[1],subtitle,i,null));
    }
    if (start+20<rows.size()) { m.addItem(new WatchUi.MenuItem("Next page",(start+21).toString()+" / "+rows.size().toString(),:nextPage,null)); }
    var keys=new SongKeys(group,title,start);
    if (push) { WatchUi.pushView(m,keys,WatchUi.SLIDE_UP); }
    else { WatchUi.switchToView(m,keys,WatchUi.SLIDE_IMMEDIATE); }
}
class SongKeys extends WatchUi.Menu2InputDelegate {
    var group;
    var title;
    var first;
    function initialize(index,name,page) { Menu2InputDelegate.initialize(); group=index; title=name; first=page; }
    function onSelect(item) {
        var index=item.getId();
        if (index==:prevPage) { songPage(group,title,first-20,false); return; }
        if (index==:nextPage) { songPage(group,title,first+20,false); return; }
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
        if (key==:manage) { manageScreen(); return; }
        if (key==:info) {
            var menu=new WatchUi.Menu2({:title=>"Audio 1.5.1"});
            menu.addItem(new WatchUi.ToggleMenuItem("Menu Play/Pause","Next playback",:menuPause,Storage.getValue("menuPause")==true,null));
            var free=freeAudio();
            menu.addItem(new WatchUi.MenuItem("Audio free",free==null?"Unknown":(free/1048576).toString()+" MiB",:noop,null));
            menu.addItem(new WatchUi.MenuItem("Smart Sync",statusText("stats"),:noop,null));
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
                names.addItem(new WatchUi.MenuItem(groups[i]["n"],(groups[i]["c"]!=null?groups[i]["c"]:groups[i]["i"].size()).toString()+" tracks",i,null));
            }
            WatchUi.pushView(names,new PlaylistKeys(),WatchUi.SLIDE_UP);
            return;
        }
        if (key==:titles) { showSongs(-1,"All tracks"); return; }
        if (key==:now) { showPlayer(); return; }
        if (key==:listen) { startTracks(-1,0); return; }
        if (key==:fromStart) {
            var active=nowSession();
            startTracks(active==null ? -1 : active[1],0);
            return;
        }
        if (key==:restart || key==:sample) {
            forgetSession();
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
            Storage.setValue("result","Waiting Wi-Fi");
            Storage.setValue("until",Toybox.Time.now().value()+300);
            try { Communications.startSync(); }
            catch (e) { Storage.setValue("result","Sync failed"); Storage.deleteValue("until"); }
        }
        WatchUi.requestUpdate();
        return true;
    }
}
class RxSync extends Communications.SyncDelegate {
    var done=false;
    var base="";
    var batch=false;
    var phase="";
    var path="";
    var attempts=0;
    var polls=0;
    var total=0;
    var amount=0;
    var groupTotal=0;
    var groupNum=0;
    var bank="A";
    var revision="";
    var prior=null;
    var known={};
    var refs={};
    var retained={};
    var groups=[];
    var page=[];
    var block=[];
    var cursor=0;
    var reused=0;
    var added=0;
    var limited=false;
    function initialize() { SyncDelegate.initialize(); }
    function isSyncNeeded() {
        var end=Storage.getValue("until");
        return end instanceof Number && end>Toybox.Time.now().value();
    }
    function onStartSync() {
        Storage.deleteValue("until");
        var code=Storage.getValue("pin");
        Storage.deleteValue("pin");
        var ip=Storage.getValue("host");
        if (!(ip instanceof String) || !(code instanceof String)) { finish("Start on watch",false); return; }
        base="http://"+ip+":4519/rx/";
        batch=code.length()==6;
        try {
            Communications.notifySyncProgress(1);
            if (batch) {
                base+=code+"/";
                request("Hello","hello");
            } else { inventory(); audio(); }
        } catch(e) { finish("Start failed",false); }
    }
    function inventory() {
        var it=Media.getContentRefIter({:contentType=>Media.CONTENT_TYPE_AUDIO});
        while (it!=null) {
            var ref=it.next();
            if (ref==null) { break; }
            refs[ref.getId().toString()]=true;
        }
    }
    function request(step,url) {
        phase=step;
        path=url;
        attempts=0;
        sendJson();
    }
    function sendJson() {
        mark("result",phase+" "+(cursor+1).toString());
        Communications.makeWebRequest(base+path,null,{
            :method=>Communications.HTTP_REQUEST_METHOD_GET,
            :responseType=>Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        },method(:jsonReply));
    }
    function retry(status) {
        if (attempts>=2) { return false; }
        if (status==0 || status==-300 || status==-1004 || status==502 || status==503 || status==504) {
            attempts++;
            return true;
        }
        return false;
    }
    function jsonReply(status as Number,data as Communications.ContentType or Null) as Void {
        if (done) { return; }
        try {
            if (retry(status)) { sendJson(); return; }
            if (status!=200) {
                finish(status==404?"Check IP/PIN":phase+" "+status.toString(),false);
                return;
            }
            if (!(data instanceof Dictionary)) { finish("Bad "+phase,false); return; }
            if ("Hello".equals(phase)) { setup(data); }
            else if ("Page".equals(phase)) {
                page=data["songs"];
                if (!(page instanceof Array) || page.size()!=((total-cursor)>8?8:total-cursor)) { finish("Bad page",false); return; }
                block=[];
                advance();
            } else if ("MP3".equals(phase)) { prepared(data["bytes"]); }
            else if ("List".equals(phase)) { acceptGroup(data); }
            else if ("Save".equals(phase)) {
                if (data["ok"]!=1) { finish("Bad commit",false); return; }
                commit();
            }
        } catch(e) { finish(phase+" error",false); }
    }
    function scanBank(slot,count,load,protect) {
        // Offline deletion keeps stable row numbers for playlists in this bank.
        // Never reuse a row hidden by a local deletion, even if its ID gets recycled.
        var visible=null;
        if (protect && prior!=null && prior["live"] instanceof Array) {
            visible={};
            for (var v=0;v<prior["live"].size();v++) { visible[prior["live"][v]]=true; }
        }
        for (var start=0;start<count;start+=8) {
            var rows=Storage.getValue(pageName(slot,start/8));
            if (!(rows instanceof Array)) { continue; }
            for (var i=0;i<rows.size();i++) {
                if (visible!=null && visible[start+i]!=true) { continue; }
                var row=rows[i];
                if (!(row instanceof Array) || row.size()<5) { continue; }
                var id=row[0];
                if (load) {
                    known[row[4]]=id;
                    if (protect) { retained[id.toString()]=true; }
                } else { discard(id); }
            }
            if (!load) { Storage.deleteValue(pageName(slot,start/8)); }
        }
        if (!load) {
            for (var j=0;j<20;j++) { Storage.deleteValue(listName(slot,j)); }
        }
    }
    function discard(id) {
        if (retained[id.toString()]==true || id.equals(Storage.getValue("track"))) { return; }
        try { Media.deleteCachedItem(new Media.ContentRef(id,Media.CONTENT_TYPE_AUDIO)); }
        catch(e) { mark("lookup","Cleanup skipped"); }
    }
    function setup(data) {
        total=data["n"];
        groupTotal=data["g"];
        revision=data["r"];
        if (data["v"]!=2 || !(total instanceof Number) || total<1 || total>500 ||
            !(groupTotal instanceof Number) || groupTotal<1 || groupTotal>20 ||
            !(revision instanceof String) || revision.length()!=32) { finish("Bad header",false); return; }
        Communications.notifySyncProgress(2);
        Storage.setValue("multi",true);
        prior=catalog();
        if (prior!=null) {
            bank="A".equals(prior["bank"])?"B":"A";
            scanBank(prior["bank"],prior["n"],true,true);
        }
        var stage=Storage.getValue("stage15");
        if (stage instanceof Array && bank.equals(stage[0])) {
            scanBank(bank,stage[1],revision.equals(stage[2]),false);
        }
        retained={};
        Storage.setValue("stage15",[bank,total,revision]);
        inventory();
        request("Page","page/0");
    }
    function appendRow(id) {
        var song=page[cursor%8];
        block.add([id,song["t"],song["a"],song["b"],song["k"]]);
        retained[id.toString()]=true;
        cursor++;
    }
    function savePage() {
        if (block.size()>0) { Storage.setValue(pageName(bank,(cursor-1)/8),block); }
    }
    function advance() {
        while (cursor<total && block.size()<page.size()) {
            var song=page[cursor%8];
            if (!(song instanceof Dictionary) || !(song["k"] instanceof String) || song["k"].length()!=32 ||
                !(song["t"] instanceof String) || song["t"].length()>192 ||
                !(song["a"] instanceof String) || song["a"].length()>160 ||
                !(song["b"] instanceof String) || song["b"].length()>144) { finish("Bad track",false); return; }
            var id=known[song["k"]];
            if (id!=null && fetchRef(new Media.ContentRef(id,Media.CONTENT_TYPE_AUDIO))!=null) {
                appendRow(id);
                reused++;
            } else {
                polls=0;
                request("MP3","ready/"+cursor.toString());
                return;
            }
        }
        savePage();
        Communications.notifySyncProgress(3+cursor*87/total);
        if (cursor<total) { request("Page","page/"+(cursor/8).toString()); }
        else { beginGroups(); }
    }
    function prepared(bytes) {
        if (!(bytes instanceof Number) || bytes<0) { finish("See phone",false); return; }
        if (bytes==0) {
            polls++;
            if (polls>250) { finish("MP3 timeout",false); return; }
            Communications.notifySyncProgress(3+cursor*87/total);
            request("MP3","ready/"+cursor.toString());
            return;
        }
        var free=freeAudio();
        if (free!=null && free<bytes) { full(); return; }
        attempts=0;
        audio();
    }
    function full() {
        // Never replace an existing playable library with an incomplete one.
        if (cursor==0 || (prior!=null && queue().size()>0) || legacyRows().size()>0) { finish("Audio full",false); return; }
        limited=true;
        savePage();
        beginGroups();
    }
    function audio() {
        phase="Audio";
        mark("result",batch?"File "+(cursor+1).toString()+"/"+total.toString():"Test MP3");
        Communications.makeWebRequest(base+(batch?"audio/"+cursor.toString()+".mp3":"tone.mp3"),null,{
            :method=>Communications.HTTP_REQUEST_METHOD_GET,
            :responseType=>Communications.HTTP_RESPONSE_CONTENT_TYPE_AUDIO,
            :mediaEncoding=>Media.ENCODING_MP3
        },method(:reply));
    }
    function reply(status as Number,data as Communications.ContentType or Null) as Void {
        handleAudio(status,data);
    }
    function handleAudio(status,data) {
        if (done) { return; }
        try {
            if (retry(status)) { audio(); return; }
            if (batch && status==Communications.STORAGE_FULL) { full(); return; }
            if (status!=200) { finish("Audio "+status.toString(),false); return; }
            var ref=data instanceof Media.ContentRef ? data : null;
            if (data instanceof Media.Content) { ref=data.getContentRef(); }
            if (ref==null) {
                var it=Media.getContentRefIter({:contentType=>Media.CONTENT_TYPE_AUDIO});
                while (it!=null) {
                    var x=it.next();
                    if (x==null) { break; }
                    if (refs[x.getId().toString()]!=true) { ref=x; break; }
                }
            }
            if (ref==null || fetchRef(ref)==null) { finish("Check cache",false); return; }
            var id=ref.getId();
            refs[id.toString()]=true;
            if (!batch) {
                var old=Storage.getValue("track");
                Storage.setValue("track",id);
                if (old!=null && !id.equals(old)) { discard(old); }
                finish("Offline ready",true);
                return;
            }
            appendRow(id);
            savePage();
            added++;
            Communications.notifySyncProgress(3+cursor*87/total);
            advance();
        } catch(e) { finish("Cache error",false); }
    }
    function beginGroups() {
        amount=cursor;
        Communications.notifySyncProgress(90);
        request("List","group/0");
    }
    function acceptGroup(data) {
        var name=data["n"];
        var ids=data["i"];
        if (!(name instanceof String) || name.length()>144 || !(ids instanceof Array) || ids.size()>total) {
            finish("Bad list",false); return;
        }
        var keep=[];
        for (var i=0;i<ids.size();i++) {
            if (!(ids[i] instanceof Number) || ids[i]<0 || ids[i]>=total) { finish("Bad index",false); return; }
            if (ids[i]<amount) { keep.add(ids[i]); }
        }
        if (keep.size()>0) {
            Storage.setValue(listName(bank,groups.size()),keep);
            groups.add({"n"=>name,"c"=>keep.size()});
        }
        groupNum++;
        Communications.notifySyncProgress(90+groupNum*8/groupTotal);
        if (groupNum<groupTotal) { request("List","group/"+groupNum.toString()); }
        else { request("Save","commit"); }
    }
    function commit() {
        if (groups.size()==0 || amount<1) { finish("Empty list",false); return; }
        Storage.setValue("catalog",{"bank"=>bank,"n"=>amount,"groups"=>groups});
        try {
            Storage.deleteValue("stage15");
            Storage.setValue("choice",[-1,0]);
            mark("sample",false);
            forgetSession();
            mark("stats","New "+added.toString()+" Kept "+reused.toString());
            if (prior!=null) { scanBank(prior["bank"],prior["n"],false,false); }
            else {
                var old=legacyRows();
                for (var i=0;i<old.size();i++) { discard(old[i][0]); }
                Storage.deleteValue("queue");
            }
        } catch(e) { mark("lookup","Cleanup skipped"); }
        finish((limited?"Full ":"Ready ")+amount.toString(),true);
    }
    function finish(msg,ok) {
        if (done) { return; }
        done=true;
        mark("result",msg);
        if (ok) { Communications.notifySyncProgress(100); }
        Communications.notifySyncComplete(ok?null:msg);
    }
    function onStopSync() {
        if (done) { return; }
        done=true;
        Storage.deleteValue("until");
        Communications.cancelAllRequests();
        mark("result","Stop "+phase);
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
        try { iter.recordSession(id,event,position); }
        catch(e) { mark("stage","Session error"); }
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
    var sourceGroup=-1;
    function initialize(alt) {
        ContentIterator.initialize();
        alternate=alt;
        if (!alt && Storage.getValue("sample")!=true) {
            var choice=Storage.getValue("choice");
            if (choice instanceof Array && choice.size()==2) {
                sourceGroup=choice[0];
                rows=rowsFor(sourceGroup);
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
        offset=0;
        pos=0;
        complete=false;
    }
    var offset=0;
    function restore(args) {
        if (rows.size()==0 || !rowAt(rows[order[pos]])[0].equals(args["id"])) { return; }
        var saved=args["order"];
        if (mixed && saved instanceof Array && saved.size()==rows.size()) {
            for (var i=0;i<rows.size();i++) { if (saved.indexOf(i)<0) { return; } }
            pos=saved.indexOf(order[pos]);
            order=saved;
        }
        if (args["seek"]>0) { offset=args["seek"]; }
    }
    function recordSession(id,event,position) {
        if (rows.size()==0) { return; }
        var current=nowSession();
        if (event==Media.SONG_EVENT_STOP || event==Media.SONG_EVENT_COMPLETE) {
            if (current!=null && current[0].equals(id)) { forgetSession(); }
            return;
        }
        if (event!=Media.SONG_EVENT_START && event!=Media.SONG_EVENT_RESUME &&
            event!=Media.SONG_EVENT_PAUSE && event!=Media.SONG_EVENT_PLAYBACK_NOTIFY) { return; }
        var sec=position instanceof Number && position>0 ? position : 0;
        var running=event!=Media.SONG_EVENT_PAUSE;
        var i=order[pos];
        var row=rowAt(rows[i]);
        if (row[0].equals(id)) {
            Storage.setValue("now",[id,sourceGroup,row[1],sec,Toybox.Time.now().value(),running,order,i]);
        }
    }
    function songEvent(id,event) {
        if (order.size()==0) { return; }
        if (event==Media.SONG_EVENT_START || event==Media.SONG_EVENT_RESUME) { complete=false; }
        if (event==Media.SONG_EVENT_COMPLETE && rowAt(rows[order[pos]])[0].equals(id)) { complete=true; }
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
        var row=rowAt(rows[order[n]]);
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
        if (item!=null) { pos=index; complete=false; offset=0; }
        return item;
    }
    function get() {
        if (rows.size()>0) {
            var cached=at(pos);
            if (cached!=null && offset>0) {
                var seek=offset;
                offset=0;
                try { return new Media.ActiveContent(cached.getContentRef(),cached.getMetadata(),seek); }
                catch(e) { mark("stage","Seek error"); }
            }
            return cached;
        }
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
