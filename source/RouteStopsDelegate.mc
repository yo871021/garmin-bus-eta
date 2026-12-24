import Toybox.Lang;
import Toybox.WatchUi;

class RouteStopsDelegate extends WatchUi.Menu2InputDelegate {

    private var _view as RouteStopsView;

    function initialize(view as RouteStopsView) {
        Menu2InputDelegate.initialize();
        _view = view;
    }

    //! START / Select on any stop opens the route action menu (not stop detail).
    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == :status) {
            return;
        }
        pushActionMenu();
    }

    function pushActionMenu() as Void {
        var menu = new WatchUi.Menu2({
            :title => WatchUi.loadResource(Rez.Strings.route_actions_title) as String,
        });
        menu.addItem(
            new WatchUi.MenuItem(
                WatchUi.loadResource(Rez.Strings.switch_direction) as String,
                _view.switchDirectionSubtitle(),
                BusEtaConstants.ID_SWITCH_DIR,
                {}
            )
        );
        menu.addItem(
            new WatchUi.MenuItem(
                WatchUi.loadResource(Rez.Strings.refresh) as String,
                null,
                BusEtaConstants.ID_REFRESH,
                {}
            )
        );
        WatchUi.pushView(menu, new RouteStopsActionDelegate(_view), WatchUi.SLIDE_UP);
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

//! Action menu opened via START on the route stops list.
class RouteStopsActionDelegate extends WatchUi.Menu2InputDelegate {

    private var _view as RouteStopsView;

    function initialize(view as RouteStopsView) {
        Menu2InputDelegate.initialize();
        _view = view;
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == BusEtaConstants.ID_SWITCH_DIR) {
            var dir = _view.direction() == 0 ? 1 : 0;
            _view.setDirection(dir);
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
            _view.loadRoute(false);
            return;
        }
        if (id == BusEtaConstants.ID_REFRESH) {
            WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
            _view.loadRoute(false);
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }
}
