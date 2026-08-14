import Toybox.Lang;
import Toybox.WatchUi;

class bus_etaDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onMenu() as Boolean {
        WatchUi.pushView(new Rez.Menus.MainMenu(), new bus_etaMenuDelegate(), WatchUi.SLIDE_UP);
        return true;
    }

}