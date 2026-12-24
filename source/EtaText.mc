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

    function filterSummary(routeFilter as Array<String>) as String {
        if (routeFilter == null || routeFilter.size() == 0) {
            return WatchUi.loadResource(Rez.Strings.all_routes) as String;
        }
        var summary = "";
        for (var i = 0; i < routeFilter.size() && i < 3; i += 1) {
            if (summary.length() > 0) {
                summary += "、";
            }
            summary += routeFilter[i] as String;
        }
        if (routeFilter.size() > 3) {
            summary += "…";
        }
        return summary;
    }

    function matchesRouteFilter(
        filter as Array<String>,
        routeUid as String,
        routeName as String
    ) as Boolean {
        if (filter == null || filter.size() == 0) {
            return true;
        }
        for (var i = 0; i < filter.size(); i += 1) {
            var token = filter[i] as String;
            if (token.equals(routeUid) || token.equals(routeName)) {
                return true;
            }
        }
        return false;
    }
}