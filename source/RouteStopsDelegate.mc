import Toybox.Lang;
import Toybox.WatchUi;

class RouteStopsDelegate extends WatchUi.Menu2InputDelegate {

    private var _view as RouteStopsView;

    function initialize(view as RouteStopsView) {
        Menu2InputDelegate.initialize();
        _view = view;
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == BusEtaConstants.ID_REFRESH) {
            _view.loadRoute(false);
            return;
        }
        if (id == BusEtaConstants.ID_SWITCH_DIR) {
            var dir = _view.direction() == 0 ? 1 : 0;
            _view.setDirection(dir);
            _view.loadRoute(false);
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}