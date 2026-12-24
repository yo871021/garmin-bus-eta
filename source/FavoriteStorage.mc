import Toybox.Application.Storage;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;

module FavoriteStorage {

    function loadAll() as Array<Dictionary> {
        var stored = Storage.getValue(BusEtaConstants.STORAGE_FAV_STOPS);
        if (!(stored instanceof Array)) {
            stored = Storage.getValue(BusEtaConstants.STORAGE_FAV_STOPS_LEGACY);
        }
        if (!(stored instanceof Array)) {
            return [] as Array<Dictionary>;
        }
        var out = [] as Array<Dictionary>;
        var arr = stored as Array;
        for (var i = 0; i < arr.size(); i += 1) {
            if (arr[i] instanceof Dictionary) {
                out.add(arr[i] as Dictionary);
            }
        }
        return out;
    }

    function saveAll(favorites as Array<Dictionary>) as Void {
        Storage.setValue(BusEtaConstants.STORAGE_FAV_STOPS, favorites);
    }

    function loadFavoriteRoutes() as Array<Dictionary> {
        var stored = Storage.getValue(BusEtaConstants.STORAGE_FAV_ROUTES);
        if (!(stored instanceof Array)) {
            return [] as Array<Dictionary>;
        }
        var out = [] as Array<Dictionary>;
        var arr = stored as Array;
        for (var i = 0; i < arr.size(); i += 1) {
            if (arr[i] instanceof Dictionary) {
                out.add(arr[i] as Dictionary);
            }
        }
        return out;
    }

    function saveFavoriteRoutes(routes as Array<Dictionary>) as Void {
        Storage.setValue(BusEtaConstants.STORAGE_FAV_ROUTES, routes);
    }

    function syncCreateBody() as Dictionary {
        return {
            "favoriteStops" => loadAll(),
            "favoriteRoutes" => loadFavoriteRoutes(),
        } as Dictionary;
    }

    function getById(favoriteId as String) as Dictionary? {
        var all = loadAll();
        for (var i = 0; i < all.size(); i += 1) {
            var item = all[i];
            if (!(item instanceof Dictionary)) {
                continue;
            }
            var fav = item as Dictionary;
            var id = JsonUtil.asString(fav, "favoriteId");
            if (id != null && favoriteId.equals(id)) {
                return fav;
            }
        }
        return null;
    }

    function upsert(favorite as Dictionary) as Void {
        var all = loadAll();
        var id = JsonUtil.asString(favorite, "favoriteId");
        if (id == null) {
            return;
        }
        var found = false;
        for (var i = 0; i < all.size(); i += 1) {
            var item = all[i];
            if (!(item instanceof Dictionary)) {
                continue;
            }
            var existingId = JsonUtil.asString(item as Dictionary, "favoriteId");
            if (existingId != null && id.equals(existingId)) {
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
            var item = all[i];
            if (!(item instanceof Dictionary)) {
                continue;
            }
            var id = JsonUtil.asString(item as Dictionary, "favoriteId");
            if (id != null && favoriteId.equals(id)) {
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
        var payload = JsonUtil.syncPayloadFromResponse(root);
        if (payload == null) {
            return;
        }

        var favStops = JsonUtil.asArray(payload.get("favoriteStops"));
        if (favStops == null) {
            favStops = JsonUtil.asArray(payload.get("favStops"));
        }
        if (favStops != null) {
            saveAll(normalizeFavoriteStops(favStops));
        }

        var favRoutes = JsonUtil.asArray(payload.get("favoriteRoutes"));
        if (favRoutes != null) {
            saveFavoriteRoutes(normalizeFavoriteRoutes(favRoutes));
        }
    }

    function normalizeFavoriteStops(favStops as Array) as Array<Dictionary> {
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
        return normalized;
    }

    function normalizeFavoriteRoutes(favRoutes as Array) as Array<Dictionary> {
        var normalized = [] as Array<Dictionary>;
        for (var i = 0; i < favRoutes.size(); i += 1) {
            if (favRoutes[i] instanceof Dictionary) {
                normalized.add(favRoutes[i] as Dictionary);
            }
        }
        return normalized;
    }
}