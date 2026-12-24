import Toybox.Lang;

//! Parses stop-ETA API payloads into menu rows (filter + format only).
module StopEtaModel {

    //! Each row: routeUid, routeName, dir, etaLabel, destination.
    function buildRows(
        data as Dictionary,
        favorite as Dictionary?,
        hasFavorite as Boolean
    ) as Array<Dictionary> {
        var filter = FavoriteStorage.routeUidsFromFavorite(hasFavorite ? favorite : null);
        var dirFilter = FavoriteStorage.favoriteDirection(hasFavorite ? favorite : null);

        var etas = JsonUtil.asArray(data.get("etas"));
        if (etas == null) {
            etas = JsonUtil.asArray(data);
        }

        var rows = [] as Array<Dictionary>;
        if (etas == null) {
            return rows;
        }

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
            var dir = JsonUtil.asNumber(d, "dir");
            if (dir == null) {
                dir = JsonUtil.asNumber(d, "direction");
            }
            if (!EtaText.matchesRouteFilterDir(filter, routeUid, routeName, dir)) {
                continue;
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
            rows.add({
                "routeUid" => routeUid,
                "routeName" => routeName,
                "dir" => dir != null ? dir : 0,
                "etaLabel" => etaLabel,
                "destination" => dest,
            } as Dictionary);
        }
        return rows;
    }

    function rowSubLabel(etaLabel as String, destination as String?) as String {
        if (destination != null && destination.length() > 0) {
            return etaLabel + " · " + destination;
        }
        return etaLabel;
    }
}
