import Toybox.Lang;
import Toybox.WatchUi;

module EtaText {

    function formatEtaLine(status as String?, etaSec as Number?, estimateMinutes as Number?) as String {
        if (status != null) {
            var upper = status.toUpper();
            if (upper.equals("ARRIVING")) {
                return WatchUi.loadResource(Rez.Strings.eta_arriving) as String;
            }
            if (upper.equals("NOT_DEPARTED")) {
                return WatchUi.loadResource(Rez.Strings.eta_not_departed) as String;
            }
            if (upper.equals("LAST_DEPARTED")) {
                return WatchUi.loadResource(Rez.Strings.eta_last_departed) as String;
            }
            if (upper.equals("NO_SERVICE")) {
                return WatchUi.loadResource(Rez.Strings.eta_no_service) as String;
            }
        }

        var minutes = estimateMinutes;
        if (minutes == null && etaSec != null) {
            minutes = ((etaSec as Number) + 29) / 60;
        }
        if (minutes != null) {
            var m = minutes as Number;
            if (m <= 0) {
                return WatchUi.loadResource(Rez.Strings.eta_arriving) as String;
            }
            return m.format("%d") + " 分";
        }

        return WatchUi.loadResource(Rez.Strings.eta_unknown) as String;
    }

    function directionLabel(direction as Number) as String {
        if (direction == 0) {
            return WatchUi.loadResource(Rez.Strings.direction_outbound) as String;
        }
        return WatchUi.loadResource(Rez.Strings.direction_inbound) as String;
    }

    function filterSummary(routeFilter as Array<String>) as String {
        if (routeFilter == null || routeFilter.size() == 0) {
            return WatchUi.loadResource(Rez.Strings.all_routes) as String;
        }
        var friendly = [] as Array<String>;
        for (var i = 0; i < routeFilter.size(); i += 1) {
            var display = displayFilterToken(routeFilter[i] as String);
            if (!looksLikeRouteUid(display)) {
                friendly.add(display);
            }
        }
        // Only internal UIDs (e.g. TPE16111) — never show raw codes to the user.
        if (friendly.size() == 0) {
            var template = WatchUi.loadResource(Rez.Strings.filtered_routes_count) as String;
            return Lang.format(template, [routeFilter.size().format("%d")]);
        }
        var summary = "";
        for (var i = 0; i < friendly.size() && i < 3; i += 1) {
            if (summary.length() > 0) {
                summary += "、";
            }
            summary += friendly[i] as String;
        }
        if (friendly.size() > 3) {
            summary += "…";
        }
        return summary;
    }

    function displayFilterToken(token as String) as String {
        var colon = token.find(":");
        if (colon != null && colon > 0) {
            var uid = token.substring(0, colon);
            if (uid != null && uid.length() > 0) {
                return uid;
            }
        }
        return token;
    }

    //! Internal route UIDs look like TPE16111 (letters + digits, length ≥ 5).
    function looksLikeRouteUid(token as String) as Boolean {
        if (token == null || token.length() < 5) {
            return false;
        }
        var chars = token.toCharArray();
        var hasLetter = false;
        var hasDigit = false;
        for (var i = 0; i < chars.size(); i += 1) {
            var ch = chars[i];
            if ((ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z')) {
                hasLetter = true;
            } else if (ch >= '0' && ch <= '9') {
                hasDigit = true;
            } else {
                return false;
            }
        }
        return hasLetter && hasDigit;
    }

    //! Match plain routeUid / routeName, or web `routeUid:direction` tokens.
    function matchesRouteFilter(
        filter as Array<String>,
        routeUid as String,
        routeName as String
    ) as Boolean {
        return matchesRouteFilterDir(filter, routeUid, routeName, null);
    }

    function matchesRouteFilterDir(
        filter as Array<String>,
        routeUid as String,
        routeName as String,
        dir as Number?
    ) as Boolean {
        if (filter == null || filter.size() == 0) {
            return true;
        }
        for (var i = 0; i < filter.size(); i += 1) {
            var token = filter[i] as String;
            if (token.equals(routeUid) || token.equals(routeName)) {
                return true;
            }
            var colon = token.find(":");
            if (colon != null && colon > 0) {
                var uidPart = token.substring(0, colon);
                if (uidPart != null && uidPart.equals(routeUid)) {
                    if (dir == null) {
                        return true;
                    }
                    var dirPart = token.substring(colon + 1, token.length());
                    if (dirPart != null && dirPart.equals((dir as Number).toString())) {
                        return true;
                    }
                }
            }
        }
        return false;
    }
}
