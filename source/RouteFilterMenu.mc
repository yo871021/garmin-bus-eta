import Toybox.Lang;
import Toybox.WatchUi;

class RouteFilterMenu extends WatchUi.Menu2 {

    private var _favorite as Dictionary;
    var _routeOptions as Array<Dictionary> = [];
    private var _api as BusEtaApi or Null = null;

    function initialize(favorite as Dictionary) {
        _favorite = favorite;
        _api = new BusEtaApi();
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.filter_routes)});
        rebuildFromEta([] as Array<Dictionary>);
    }

    function onShow() as Void {
        var stopUid = _favorite.get("stopUid") as String;
        _api.fetchStopEta(stopUid, method(:onEtaResponse));
    }

    function onEtaResponse(code as Number, data as Lang.Object?) as Void {
        if (code != 200 || !(data instanceof Dictionary)) {
            rebuildFromEta([] as Array<Dictionary>);
            WatchUi.requestUpdate();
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
        rebuildFromEta(rows);
        WatchUi.requestUpdate();
    }

    function favorite() as Dictionary {
        return _favorite;
    }

    function rebuildFromEta(etas as Array<Dictionary>) as Void {
        MenuUtil.clearMenu(self);

        var filter = FavoriteStorage.routeFilterFromFavorite(_favorite);
        _routeOptions = [] as Array<Dictionary>;

        if (etas.size() == 0) {
            addItem(new WatchUi.MenuItem(WatchUi.loadResource(Rez.Strings.loading) as String, null, :status, {}));
            return;
        }

        for (var i = 0; i < etas.size(); i += 1) {
            var row = etas[i] as Dictionary;
            var routeUid = JsonUtil.asString(row, "routeUid");
            var routeName = JsonUtil.asString(row, "routeName");
            if (routeUid == null || routeName == null) {
                continue;
            }
            var checked = filter.size() == 0 || EtaText.matchesRouteFilter(filter, routeUid, routeName);
            _routeOptions.add({"routeUid" => routeUid, "routeName" => routeName} as Dictionary);
            addItem(
                new WatchUi.CheckboxMenuItem(
                    routeName,
                    routeUid,
                    "rf" + i.toString(),
                    checked,
                    {}
                )
            );
        }
    }

    function selectedFilters() as Array<String> {
        var selected = [] as Array<String>;
        var optionIndex = 0;
        var i = 0;
        while (true) {
            var item = getItem(i);
            if (item == null) {
                break;
            }
            if (item instanceof WatchUi.CheckboxMenuItem) {
                var cb = item as WatchUi.CheckboxMenuItem;
                if (optionIndex < _routeOptions.size() && cb.isChecked()) {
                    var opt = _routeOptions[optionIndex] as Dictionary;
                    selected.add(opt.get("routeUid") as String);
                }
                optionIndex += 1;
            }
            i += 1;
        }
        if (selected.size() == 0 || selected.size() == _routeOptions.size()) {
            return [] as Array<String>;
        }
        return selected;
    }
}