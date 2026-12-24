import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

module FavoriteStorage {

    function loadAll() as Array<Dictionary> {
        var stored = Storage.getValue(BusEtaConstants.STORAGE_FAV_STOPS);
        if (!(stored instanceof Array)) {
            return [] as Array<Dictionary>;
        }
        return stored as Array<Dictionary>;
    }

    function saveAll(favorites as Array<Dictionary>) as Void {
        Storage.setValue(BusEtaConstants.STORAGE_FAV_STOPS, favorites);
    }

    function getById(favoriteId as String) as Dictionary? {
        var all = loadAll();
        for (var i = 0; i < all.size(); i += 1) {
            var fav = all[i] as Dictionary;
            if (favoriteId.equals(fav.get("favoriteId") as String)) {
                return fav;
            }
        }
        return null;
    }

    function upsert(favorite as Dictionary) as Void {
        var all = loadAll();
        var id = favorite.get("favoriteId") as String;
        var found = false;
        for (var i = 0; i < all.size(); i += 1) {
            if (id.equals((all[i] as Dictionary).get("favoriteId") as String)) {
                all[i] = favorite;
                found = true;
                break;
            }
        }
        if (!found) {
            all.add(favorite);
        }
        saveAll(all);
    }

    function removeById(favoriteId as String) as Void {
        var all = loadAll();
        for (var i = all.size() - 1; i >= 0; i -= 1) {
            if (favoriteId.equals((all[i] as Dictionary).get("favoriteId") as String)) {
                all.remove(all[i]);
            }
        }
        saveAll(all);
    }

    function newFavoriteId() as String {
        return "fav-" + System.getTimer().format("%d") + "-" + Math.rand().format("%d");
    }

    function routeFilterFromFavorite(fav as Dictionary?) as Array<String> {
        if (fav == null) {
            return [] as Array<String>;
        }
        var filter = JsonUtil.readStringArray(fav, ["routeFilter", "routeUids"] as Array<String>);
        return filter;
    }

    function favoriteDirection(fav as Dictionary?) as Number? {
        if (fav == null) {
            return null;
        }
        return JsonUtil.asNumber(fav, "direction");
    }

    function replaceFromSyncPayload(root as Dictionary) as Void {
        var favStops = JsonUtil.asArray(root.get("favStops"));
        if (favStops == null) {
            favStops = JsonUtil.asArray(root);
        }
        if (favStops == null) {
            return;
        }

        var normalized = [] as Array<Dictionary>;
        for (var i = 0; i < favStops.size(); i += 1) {
            var src = favStops[i];
            if (!(src instanceof Dictionary)) {
                continue;
            }
            var d = src as Dictionary;
            var favoriteId = JsonUtil.asString(d, "favoriteId");
            if (favoriteId == null) {
                favoriteId = newFavoriteId();
            }
            var stopUid = JsonUtil.asString(d, "stopUid");
            if (stopUid == null) {
                continue;
            }
            var routeFilter = JsonUtil.readStringArray(d, ["routeFilter", "routeUids"] as Array<String>);
            normalized.add({
                "favoriteId" => favoriteId,
                "stopUid" => stopUid,
                "stopName" => JsonUtil.asString(d, "stopName"),
                "customName" => JsonUtil.asString(d, "customName"),
                "city" => JsonUtil.asString(d, "city"),
                "direction" => JsonUtil.asNumber(d, "direction"),
                "routeFilter" => routeFilter,
            } as Dictionary);
        }
        saveAll(normalized);
    }
}