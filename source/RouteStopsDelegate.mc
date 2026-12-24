import Toybox.Lang;
import Toybox.WatchUi;

class RouteStopsDelegate extends WatchUi.Menu2InputDelegate {

    private var _routeUid as String;
    private var _routeName as String;
    private var _direction as Number;
    private var _api as BusEtaApi or Null = null;

    function initialize(routeUid as String, routeName as String, direction as Number) {
        Menu2InputDelegate.initialize();
        _routeUid = routeUid;
        _routeName = routeName;
        _direction = direction;
        _api = new BusEtaApi();
    }

    function onShow() as Void {
        loadRoute();
    }

    function loadRoute() as Void {
        var view = WatchUi.getCurrentView();
        if (view instanceof RouteStopsView) {
            (view as RouteStopsView).setStatus(WatchUi.loadResource(Rez.Strings.loading) as String);
        }
        _api.fetchRouteEta(_routeUid, _direction, method(:onRouteResponse));
    }

    function onRouteResponse(code as Number, data as Lang.Object?) as Void {
        var view = WatchUi.getCurrentView();
        if (!(view instanceof RouteStopsView)) {
            return;
        }
        var routeView = view as RouteStopsView;
        if (code != 200 || !(data instanceof Dictionary)) {
            var msg = code == 401
                ? (WatchUi.loadResource(Rez.Strings.error_unauthorized) as String)
                : (WatchUi.loadResource(Rez.Strings.error_network) as String);
            routeView.setStatus(msg);
            WatchUi.requestUpdate();
            return;
        }
        routeView.applyRouteEta(data as Dictionary);
        WatchUi.requestUpdate();
    }

    function onSelect(item as MenuItem) as Void {
        var id = item.getId();
        if (id == BusEtaConstants.ID_REFRESH) {
            loadRoute();
            return;
        }
        if (id == BusEtaConstants.ID_SWITCH_DIR) {
            _direction = _direction == 0 ? 1 : 0;
            var view = WatchUi.getCurrentView();
            if (view instanceof RouteStopsView) {
                (view as RouteStopsView).setDirection(_direction);
            }
            loadRoute();
        }
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}