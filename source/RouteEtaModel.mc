import Toybox.Lang;
import Toybox.WatchUi;

//! Parses route-ETA API payloads into stop list rows (no Menu2 / Timer).
module RouteEtaModel {

    //! Result keys: routeName?, departure, destination, stops (Array of {stopName, sub}).
    function parse(
        data as Dictionary,
        direction as Number,
        departure as String or Null,
        destination as String or Null
    ) as Dictionary {
        var routeName = JsonUtil.asString(data, "routeName");
        var outDeparture = departure;
        var outDestination = destination;

        var stops = JsonUtil.asArray(data.get("stops"));
        var buses = JsonUtil.asArray(data.get("buses"));
        var busBySeq = indexBusesBySeq(buses);

        // Learn endpoints from the last stop of the current direction.
        if (stops != null && stops.size() > 0) {
            var lastStop = stops[stops.size() - 1];
            if (lastStop instanceof Dictionary) {
                var lastName = JsonUtil.asString(lastStop as Dictionary, "stopName");
                if (lastName != null && lastName.length() > 0) {
                    if (direction == 0) {
                        outDestination = lastName;
                    } else {
                        outDeparture = lastName;
                    }
                }
            }
        }

        var rows = [] as Array<Dictionary>;
        if (stops != null) {
            var marker = WatchUi.loadResource(Rez.Strings.bus_marker) as String;
            for (var i = 0; i < stops.size(); i += 1) {
                var s = stops[i];
                if (!(s instanceof Dictionary)) {
                    continue;
                }
                var sd = s as Dictionary;
                var stopName = JsonUtil.asString(sd, "stopName");
                if (stopName == null) {
                    stopName = "—";
                }
                var stopSeq = JsonUtil.asNumber(sd, "seq");
                var sub = stopSubLabel(sd, stopSeq, busBySeq, marker);
                rows.add({
                    "stopName" => stopName,
                    "sub" => sub.length() > 0 ? sub : null,
                } as Dictionary);
            }
        }

        return {
            "routeName" => routeName,
            "departure" => outDeparture,
            "destination" => outDestination,
            "stops" => rows,
        } as Dictionary;
    }

    private function indexBusesBySeq(buses as Array?) as Dictionary {
        var busBySeq = {} as Dictionary;
        if (buses == null) {
            return busBySeq;
        }
        for (var b = 0; b < buses.size(); b += 1) {
            var bus = buses[b];
            if (!(bus instanceof Dictionary)) {
                continue;
            }
            var bd = bus as Dictionary;
            var seq = JsonUtil.asNumber(bd, "seq");
            if (seq != null) {
                busBySeq.put(seq, bd);
            }
        }
        return busBySeq;
    }

    private function stopSubLabel(
        sd as Dictionary,
        stopSeq as Number?,
        busBySeq as Dictionary,
        marker as String
    ) as String {
        var matchedBus = stopSeq != null ? busBySeq.get(stopSeq) : null;
        if (matchedBus instanceof Dictionary) {
            var busDict = matchedBus as Dictionary;
            var plate = JsonUtil.asString(busDict, "plate");
            var status = JsonUtil.asString(busDict, "status");
            var busEtaSec = JsonUtil.asNumber(busDict, "etaSec");
            var etaLabel = EtaText.formatEtaLine(status, busEtaSec, null);
            return marker + (plate != null ? " " + plate + " " : " ") + etaLabel;
        }
        var stopStatus = JsonUtil.asString(sd, "status");
        var stopEtaSec = JsonUtil.asNumber(sd, "etaSec");
        if (stopStatus != null || stopEtaSec != null) {
            return EtaText.formatEtaLine(stopStatus, stopEtaSec, null);
        }
        return "";
    }
}
