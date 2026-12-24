import Toybox.Lang;
import Toybox.WatchUi;

class StopEtaMenu extends WatchUi.Menu2 {

    var _context as Dictionary;
    var _hasFavorite as Boolean;
    private var _etaRows as Array<Dictionary> = [];
    private var _indexByItemId as Dictionary = {};

    function initialize(context as Dictionary, hasFavorite as Boolean) {
        _context = context;
        _hasFavorite = hasFavorite;
        var title = context.get("customName") as String;
        if (title == null || title.length() == 0) {
            title = context.get("stopName") as String;
        }
        Menu2.initialize({:title => title});
        setStatus(WatchUi.loadResource(Rez.Strings.loading) as String);
    }

    function context() as Dictionary {
        return _context;
    }

    function hasFavorite() as Boolean {
        return _hasFavorite;
    }

    function setHasFavorite(hasFavorite as Boolean) as Void {
        _hasFavorite = hasFavorite;
    }

    function etaRows() as Array<Dictionary> {
        return _etaRows;
    }

    function setStatus(message as String) as Void {
        clearItems();
        addItem(new WatchUi.MenuItem(message, null, :status, {}));
    }

    function applyStopEta(data as Dictionary) as Void {
        var stopName = JsonUtil.asString(data, "stopName");
        if (stopName != null) {
            _context.put("stopName", stopName);
        }
        var filter = FavoriteStorage.routeFilterFromFavorite(_hasFavorite ? _context : null);
        var dirFilter = FavoriteStorage.favoriteDirection(_hasFavorite ? _context : null);

        var etas = JsonUtil.asArray(data.get("etas"));
        if (etas == null) {
            etas = JsonUtil.asArray(data);
        }
        _etaRows = [] as Array<Dictionary>;
        _indexByItemId = {};

        if (etas != null) {
            for (var i = 0; i < etas.size(); i += 1) {
                var row = etas[i];
                if (!(row instanceof Dictionary)) {
                    continue;
                }
                var d = row as Dictionary;
                var routeUid = JsonUtil.asString(d, "routeUid");
                var routeName = JsonUtil.asString(d, "routeName");
                if (routeUid == null || routeName == null) {
                    continue;
                }
                if (!EtaText.matchesRouteFilter(filter, routeUid, routeName)) {
                    continue;
                }
                var dir = JsonUtil.asNumber(d, "dir");
                if (dir == null) {
                    dir = JsonUtil.asNumber(d, "direction");
                }
                if (dirFilter != null && dir != null && dir != dirFilter) {
                    continue;
                }
                var status = JsonUtil.asString(d, "status");
                var etaSec = JsonUtil.asNumber(d, "etaSec");
                var etaMin = JsonUtil.asNumber(d, "estimateTime");
                if (etaMin == null) {
                    etaMin = JsonUtil.asNumber(d, "etaMinutes");
                }
                var dest = JsonUtil.asString(d, "destination");
                var etaLabel = EtaText.formatEtaLine(status, etaSec, etaMin);
                var sub = dest != null ? dest : "";
                _etaRows.add({
                    "routeUid" => routeUid,
                    "routeName" => routeName,
                    "dir" => dir != null ? dir : 0,
                    "etaLabel" => etaLabel,
                    "destination" => dest,
                } as Dictionary);
            }
        }
        rebuildList();
    }

    function rebuildList() as Void {
        // Rebuild route rows and action items (e.g. after adding a favorite).
        clearItems();
        if (_etaRows.size() == 0) {
            addItem(new WatchUi.MenuItem("—", null, :empty, {}));
        } else {
            for (var i = 0; i < _etaRows.size(); i += 1) {
                var row = _etaRows[i] as Dictionary;
                var routeName = row.get("routeName") as String;
                var etaLabel = row.get("etaLabel") as String;
                var dest = row.get("destination") as String;
                var sub = etaLabel;
                if (dest != null && dest.length() > 0) {
                    sub = etaLabel + " · " + dest;
                }
                var itemId = ("rt" + i.toString()) as Symbol;
                _indexByItemId.put(itemId, i);
                addItem(new WatchUi.MenuItem(routeName, sub, itemId, {}));
            }
        }
        appendActions();
    }

    private function appendActions() as Void {
        addItem(
            new WatchUi.MenuItem(
                WatchUi.loadResource(Rez.Strings.refresh) as String,
                null,
                BusEtaConstants.ID_REFRESH,
                {}
            )
        );
        if (_hasFavorite) {
            addItem(
                new WatchUi.MenuItem(
                    WatchUi.loadResource(Rez.Strings.filter_routes) as String,
                    null,
                    BusEtaConstants.ID_FILTER,
                    {}
                )
            );
            addItem(
                new WatchUi.MenuItem(
                    WatchUi.loadResource(Rez.Strings.delete_favorite) as String,
                    null,
                    BusEtaConstants.ID_DELETE_FAV,
                    {}
                )
            );
        } else {
            addItem(
                new WatchUi.MenuItem(
                    WatchUi.loadResource(Rez.Strings.add_favorite) as String,
                    null,
                    BusEtaConstants.ID_ADD_FAV,
                    {}
                )
            );
        }
    }

    private function clearItems() as Void {
        var items = getItems();
        for (var r = items.size() - 1; r >= 0; r -= 1) {
            removeItem(items[r] as WatchUi.MenuItem);
        }
    }

    function rowIndexFromId(id as Symbol) as Number {
        var idx = _indexByItemId.get(id);
        if (idx instanceof Number) {
            return idx as Number;
        }
        return -1;
    }
}