import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class bus_etaApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var home = new HomeMenu();
        return [ home, new HomeMenuDelegate(home) ];
    }
}

function getApp() as bus_etaApp {
    return Application.getApp() as bus_etaApp;
}