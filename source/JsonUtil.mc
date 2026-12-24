import Toybox.Lang;

module JsonUtil {

    function asString(dict as Dictionary?, key as String) as String? {
        if (dict == null) {
            return null;
        }
        var v = dict.get(key);
        if (v == null) {
            return null;
        }
        if (v instanceof String) {
            return v as String;
        }
        return v.toString();
    }

    function asNumber(dict as Dictionary?, key as String) as Number? {
        if (dict == null) {
            return null;
        }
        var v = dict.get(key);
        if (v == null) {
            return null;
        }
        if (v instanceof Number) {
            return v as Number;
        }
        // JSON may decode distances / versions as Float.
        if (v instanceof Float) {
            return (v as Float).toNumber();
        }
        if (v instanceof Double) {
            return (v as Double).toNumber();
        }
        if (v instanceof Long) {
            return (v as Long).toNumber();
        }
        return null;
    }

    function asBool(dict as Dictionary?, key as String) as Boolean? {
        if (dict == null) {
            return null;
        }
        var v = dict.get(key);
        if (v == null) {
            return null;
        }
        if (v instanceof Boolean) {
            return v as Boolean;
        }
        return null;
    }

    function asArray(data as Lang.Object?) as Array? {
        if (data instanceof Array) {
            return data as Array;
        }
        if (data instanceof Dictionary) {
            var d = data as Dictionary;
            var items = d.get("items");
            if (items instanceof Array) {
                return items as Array;
            }
            var fav = d.get("favorites");
            if (fav instanceof Array) {
                return fav as Array;
            }
            var favStops = d.get("favStops");
            if (favStops instanceof Array) {
                return favStops as Array;
            }
            var etas = d.get("etas");
            if (etas instanceof Array) {
                return etas as Array;
            }
            var stops = d.get("stops");
            if (stops instanceof Array) {
                return stops as Array;
            }
            var buses = d.get("buses");
            if (buses instanceof Array) {
                return buses as Array;
            }
            var routes = d.get("routes");
            if (routes instanceof Array) {
                return routes as Array;
            }
        }
        return null;
    }

    function asDict(data as Lang.Object?) as Dictionary? {
        if (data instanceof Dictionary) {
            return data as Dictionary;
        }
        return null;
    }

    function readStringArray(dict as Dictionary?, keys as Array<String>) as Array<String> {
        var out = [] as Array<String>;
        for (var i = 0; i < keys.size(); i += 1) {
            var key = keys[i] as String;
            var raw = dict != null ? dict.get(key) : null;
            if (raw instanceof Array) {
                var arr = raw as Array;
                for (var j = 0; j < arr.size(); j += 1) {
                    var item = arr[j];
                    if (item instanceof String) {
                        out.add(item as String);
                    }
                }
                return out;
            }
        }
        return out;
    }

    function syncCodeFromResponse(data as Dictionary?) as String? {
        var code = asString(data, "code");
        if (code != null && code.length() > 0) {
            return code;
        }
        return asString(data, "sessionCode");
    }

    //! Server-computed QR modules: non-empty Array of Strings where each row
    //! length equals qrRows.size(). Values are '1' (dark) / '0' (light).
    //! Returns null if absent or invalid (caller falls back to text code).
    function qrRowsFromResponse(data as Dictionary?) as Array<String>? {
        if (data == null) {
            return null;
        }
        var raw = data.get("qrRows");
        if (!(raw instanceof Array)) {
            return null;
        }
        var arr = raw as Array;
        var n = arr.size();
        if (n == 0) {
            return null;
        }
        var out = [] as Array<String>;
        for (var i = 0; i < n; i += 1) {
            var item = arr[i];
            if (!(item instanceof String)) {
                return null;
            }
            var row = item as String;
            if (row.length() != n) {
                return null;
            }
            out.add(row);
        }
        return out;
    }

    function statusFromResponse(data as Dictionary?) as String? {
        return asString(data, "status");
    }

    function versionFromResponse(data as Dictionary?) as Number? {
        if (data == null) {
            return null;
        }
        var v = data.get("version");
        if (v instanceof Number) {
            return v as Number;
        }
        return asNumber(data, "version");
    }

    function syncPayloadFromResponse(data as Dictionary?) as Dictionary? {
        if (data == null) {
            return null;
        }
        var payload = data.get("payload");
        if (payload instanceof Dictionary) {
            return payload as Dictionary;
        }
        return data;
    }
}