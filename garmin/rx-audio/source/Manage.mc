import Toybox.Application;
import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Media;
import Toybox.Timer;
import Toybox.WatchUi;

// Playlist slots never move inside a published bank. Only the visible order changes.
function listIndexes(cat,groups,index) {
    if (cat==null) { return groups[index]["i"]; }
    var slot=groups[index]["slot"];
    if (slot==null) { slot=index; }
    var ids=Storage.getValue(listName(cat["bank"],slot));
    if (!(ids instanceof Array) || ids.size()!=groups[index]["c"]) { return null; }
    return ids;
}

function removalPlan(cat,groups,index,all) {
    if (index<0 || index>=groups.size()) { return null; }
    var keep={};
    var names=[];
    var target={};
    var count=cat==null ? all.size() : cat["n"];
    for (var i=0;i<groups.size();i++) {
        var ids=listIndexes(cat,groups,i);
        if (!(ids instanceof Array)) { return null; }
        for (var j=0;j<ids.size();j++) {
            var id=ids[j];
            if (!(id instanceof Number) || id<0 || id>=count) { return null; }
            if (i==index) { target[id]=true; }
            else { keep[id]=true; }
        }
        if (i!=index) {
            var g=groups[i];
            if (cat!=null && g["slot"]==null) { g["slot"]=i; }
            names.add(g);
        }
    }
    var live=[];
    var drop=[];
    var shared=0;
    for (var n=0;n<all.size();n++) {
        var k=cat==null ? n : all[n];
        if (target[k]==true && keep[k]!=true) { drop.add(k); }
        else {
            live.add(k);
            if (target[k]==true) { shared++; }
        }
    }
    return {"live"=>live,"drop"=>drop,"groups"=>names,"shared"=>shared};
}

// 1.4.x kept up to five songs and the playlists together in the queue key.
function legacyEdit(all,plan) {
    var rows=[];
    var names=plan["groups"];
    var live=plan["live"];
    for (var i=0;i<live.size();i++) { rows.add(all[live[i]]); }
    for (var g=0;g<names.size();g++) {
        var ids=names[g]["i"];
        var mapped=[];
        for (var k=0;k<ids.size();k++) {
            var ix=live.indexOf(ids[k]);
            if (ix<0) { return null; }
            mapped.add(ix);
        }
        names[g]["i"]=mapped;
    }
    var remove=[];
    var drop=plan["drop"];
    for (var j=0;j<drop.size();j++) { remove.add(all[drop[j]][0]); }
    return {"rows"=>rows,"lists"=>names,"purge"=>remove};
}

function clearPlayChoice() {
    Storage.deleteValue("now");
    Storage.deleteValue("choice");
    Storage.deleteValue("sample");
    Storage.deleteValue("stats");
    Storage.deleteValue("until");
    Storage.deleteValue("pin");
    mark("result","Local changes");
}

function sizeText(bytes) {
    if (bytes==null || bytes<0) { return "Unknown"; }
    if (bytes>0 && bytes<1048576) { return "<1 MiB"; }
    return (bytes/1048576).toString()+" MiB";
}
function manageView(menu,keys) {
    WatchUi.switchToView(menu,keys,WatchUi.SLIDE_IMMEDIATE);
}
function manageHome() {
    var views=Application.getApp().menu();
    manageView(views[0],views[1]);
}
function manageScreen() {
    var menu=new WatchUi.Menu2({:title=>"Manage Music"});
    var groups=playlists();
    var root=catalog();
    if (root==null) { root=Storage.getValue("queue"); }
    if (root instanceof Dictionary && root["purge"] instanceof Array && root["purge"].size()>0) {
        menu.addItem(new WatchUi.MenuItem("Retry cleanup","Removed tracks",:retry,null));
    } else if (groups.size()>0) {
        menu.addItem(new WatchUi.MenuItem("Delete Playlist",groups.size().toString()+" playlists",:pick,null));
    }
    menu.addItem(new WatchUi.MenuItem("Storage",queue().size().toString()+" tracks",:space,null));
    menu.addItem(new WatchUi.MenuItem("Delete All Music","RUNXERA only",:wipe,null));
    manageView(menu,new ManageKeys(:main));
}
function manageStatus(title,detail) {
    var m=new WatchUi.Menu2({:title=>title});
    m.addItem(new WatchUi.MenuItem("OK",detail,:ok,null));
    manageView(m,new ManageKeys(:result));
}
function manageStorage() {
    var m=new WatchUi.Menu2({:title=>"Audio storage"});
    var used="Unknown";
    var free="Unknown";
    var total="Unknown";
    try {
        var stats=Media.getCacheStatistics();
        if (stats.capacity>0 && stats.size>=0) {
            total=sizeText(stats.capacity);
            used=sizeText(stats.size);
            free=sizeText(stats.capacity-stats.size);
        }
    } catch(e) {}
    m.addItem(new WatchUi.MenuItem("Used",used,:noop,null));
    m.addItem(new WatchUi.MenuItem("Free",free,:noop,null));
    m.addItem(new WatchUi.MenuItem("Capacity",total,:noop,null));
    m.addItem(new WatchUi.MenuItem("RUNXERA tracks",queue().size().toString()+" / 500",:noop,null));
    m.addItem(new WatchUi.MenuItem("Playlists",playlists().size().toString()+" / 20",:noop,null));
    manageView(m,new ManageKeys(:space));
}
function pickPlaylist() {
    var m=new WatchUi.Menu2({:title=>"Delete Playlist"});
    var groups=playlists();
    for (var i=0;i<groups.size();i++) {
        var g=groups[i];
        var count=g["c"]==null ? g["i"].size() : g["c"];
        m.addItem(new WatchUi.MenuItem(g["n"],count.toString()+" tracks",i,null));
    }
    manageView(m,new ManageKeys(:pick));
}
function askDelete(index) {
    var title="All RUNXERA?";
    var detail="Incl. test + partial";
    if (index>=0) {
        var groups=playlists();
        var plan=removalPlan(catalog(),groups,index,queue());
        if (plan==null) { manageStatus("List error","Sync again"); return; }
        title=groups[index]["n"];
        detail=plan["drop"].size().toString()+" files, keep "+plan["shared"].toString()+" shared";
    }
    var m=new WatchUi.Menu2({:title=>title});
    m.addItem(new WatchUi.MenuItem("Cancel","Keep music",:cancel,null));
    m.addItem(new WatchUi.MenuItem(index<0?"Delete all":"Delete playlist",detail,:confirm,null));
    m.setFocus(0);
    var keys=new ManageKeys(:confirm);
    keys.index=index;
    manageView(m,keys);
}

class ManageKeys extends WatchUi.Menu2InputDelegate {
    var mode;
    var index=-1;
    var accepted=false;
    function initialize(value) { Menu2InputDelegate.initialize(); mode=value; }
    function onBack() {
        if (accepted) { return; }
        if (mode==:main) { manageHome(); }
        else if (mode==:confirm && index>=0) { pickPlaylist(); }
        else { manageScreen(); }
    }
    function onSelect(item) {
        if (accepted) { return; }
        var key=item.getId();
        try {
            if (key==:cancel || key==:ok) { onBack(); return; }
            if (mode==:pick && key instanceof Number) { askDelete(key); return; }
            if (mode==:main) {
                if (key==:pick) { pickPlaylist(); }
                if (key==:space) { manageStorage(); }
                if (key==:wipe) { askDelete(-1); }
                if (key==:retry) { beginCleanup(); }
                return;
            }
            if (mode==:confirm && key==:confirm) {
                accepted=true;
                if (index<0) { wipeRunxera(); }
                else { deleteGroup(index); }
            }
        } catch(e) { manageStatus("Manage error","Check Storage"); }
    }
}

function deleteGroup(index) {
    var cat=catalog();
    var rows=queue();
    var plan=removalPlan(cat,playlists(),index,rows);
    if (plan==null) { manageStatus("List error","Sync again"); return; }
    var updated=null;
    if (cat==null) {
        updated=legacyEdit(rows,plan);
        if (updated==null) { manageStatus("List error","Sync again"); return; }
    } else {
        cat["groups"]=plan["groups"];
        cat["live"]=plan["live"];
        cat["purge"]=plan["drop"];
        updated=cat;
    }
    // A single publish makes removal atomic. Unreferenced audio is reclaimed afterwards.
    Media.stopPlayback();
    clearPlayChoice();
    Storage.setValue(cat==null?"queue":"catalog",updated);
    beginCleanup();
}

function wipeRunxera() {
    Media.stopPlayback();
    // The native operation is scoped to this provider, including partial downloads.
    Media.resetContentCache();
    Storage.deleteValue("catalog");
    Storage.deleteValue("queue");
    Storage.deleteValue("stage15");
    Storage.deleteValue("pending");
    Storage.deleteValue("track");
    Storage.deleteValue("multi");
    clearPlayChoice();
    for (var b=0;b<2;b++) {
        var bank=b==0?"A":"B";
        for (var i=0;i<63;i++) { Storage.deleteValue(pageName(bank,i)); }
        for (var g=0;g<20;g++) { Storage.deleteValue(listName(bank,g)); }
    }
    manageStatus("Music cleared","Watch only");
}

function beginCleanup() {
    var cat=catalog();
    var root=cat==null?Storage.getValue("queue"):cat;
    if (root["purge"].size()==0) { manageStatus("Deleted","All audio shared"); return; }
    var job=new CleanupKeys(root,cat==null);
    var m=new WatchUi.Menu2({:title=>"Removing files"});
    m.addItem(new WatchUi.MenuItem("Please wait",root["purge"].size().toString()+" tracks",:wait,null));
    manageView(m,job);
    job.start();
}
class CleanupKeys extends WatchUi.Menu2InputDelegate {
    var root;
    var legacy;
    var pos=0;
    var remaining=[];
    var clock;
    function initialize(data,old) { Menu2InputDelegate.initialize(); root=data; legacy=old; }
    function onSelect(item) {}
    function onBack() {}
    function start() {
        clock=new Timer.Timer();
        clock.start(method(:tick),100,true);
    }
    function tick() as Void {
        try {
            var items=root["purge"];
            var stop=pos+8;
            while (pos<items.size() && pos<stop) {
                var k=items[pos];
                pos++;
                try {
                    var id=legacy?k:bankRow(root["bank"],k)[0];
                    var ref=new Media.ContentRef(id,Media.CONTENT_TYPE_AUDIO);
                    if (Media.getCachedContentObj(ref)!=null) { Media.deleteCachedItem(ref); }
                } catch(e) { remaining.add(k); }
            }
            if (pos<items.size()) { return; }
            clock.stop();
            root["purge"]=remaining;
            Storage.setValue(legacy?"queue":"catalog",root);
            if (remaining.size()>0) { manageStatus("List deleted","Retry cleanup"); }
            else { manageStatus("List deleted",pos.toString()+" files removed"); }
        } catch(e) {
            clock.stop();
            manageStatus("List deleted","Retry cleanup");
        }
    }
}
