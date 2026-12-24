import Toybox.Lang;
import Toybox.WatchUi;

class RouteFilterDelegate extends WatchUi.Menu2InputDelegate {

    private var _favorite as Dictionary;
    private var _api as BusEtaApi or Null = null;

    function initialize(favorite as Dictionary) {
        Menu2InputDelegate.initialize();
        _favorite = favorite;
        _api = new BusEtaApi();
    }

    function onShow() as Void {
        var stopUid = _favorite.get("stopUid") as String;
        _api.fetchStopEta(stopUid, method(:onEtaResponse));
    }

    function onEtaResponse(code as Number, data as Lang.Object?) as Void {
        var menu = WatchUi.getCurrentView();
        if (!(menu instanceof RouteFilterMenu)) {
            return;
        }
        var filterMenu = menu as RouteFilterMenu;
        if (code != 200 || !(data instanceof Dictionary)) {
            filterMenu.rebuildFromEta([]);
            return;
        }
        var etas = JsonUtil.asArray((data as Dictionary).get("etas"));
        var rows = [] as Array<Dictionary>;
        if (etas != null) {
            for (var i = 0; i < etas.size(); i += 1) {
                var e = etas[i];
                if (e instanceof Dictionary) {
                    rows.add(e as Dictionary);
                }
            }
        }
        filterMenu.rebuildFromEta(rows);
        WatchUi.requestUpdate();
    }

    function onBack() as Void {
        var menu = WatchUi.getCurrentView();
        if (menu instanceof RouteFilterMenu) {
            var selected = (menu as RouteFilterMenu).selectedFilters();
            _favorite.put("routeFilter", selected);
            FavoriteStorage.upsert(_favorite);
        }
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }
}