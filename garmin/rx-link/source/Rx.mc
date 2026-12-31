import Toybox.Application;
import Toybox.Application.Storage;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.System;

class RxApp extends Application.AppBase {
    function initialize() { AppBase.initialize(); }
    function getInitialView() {
        var screen = new RxScreen();
        return [screen,new Controls(screen)];
    }
    function getSyncDelegate() { return new RxSync(); }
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
        line(dc,12,"RX LINK",Graphics.FONT_SMALL,pink);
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
            line(dc,63,"START  test",Graphics.FONT_XTINY,Graphics.COLOR_WHITE);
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
        if (screen.cursor==12 || screen.cursor==0) { return false; }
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
    function onStartSync() {
        Storage.deleteValue("until");
        var ip=Storage.getValue("host");
        Storage.setValue("result","Contacting...");
        try {
            Communications.makeWebRequest("http://"+ip+":4519/rx/test",null,
              {:method=>Communications.HTTP_REQUEST_METHOD_GET,
               :responseType=>Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON},
              method(:reply));
        } catch(e) { finish("Request failed",false); }
    }
    function reply(status as Number,data as Dictionary or String or ByteArray or Toybox.PersistedContent.Iterator or Null) as Void {
        if (status==200 && data instanceof Dictionary && data["rx"]==1 && data["code"] instanceof String) {
            finish("Code "+data["code"],true);
        } else { finish("Status "+status.toString(),false); }
    }
    function finish(msg,ok) {
        Storage.setValue("result",msg);
        Communications.notifySyncComplete(ok?null:msg);
    }
    function onStopSync() {
        Communications.cancelAllRequests();
        Storage.deleteValue("until");
        if (Storage.getValue("result")=="Contacting..." || Storage.getValue("result")=="Test pending") {
            Storage.setValue("result","Stopped");
        }
        Communications.notifySyncComplete(null);
    }
}
