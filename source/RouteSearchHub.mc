import Toybox.Lang;
import Toybox.WatchUi;

class RouteSearchHub extends WatchUi.Menu2 {

    var keyword as String = "";

    function initialize() {
        Menu2.initialize({:title => WatchUi.loadResource(Rez.Strings.action_search_route)});
        rebuild();
    }

    function appendChar(ch as String) as Void {
        keyword += ch;
        rebuild();
    }

    function backspace() as Void {
        if (keyword.length() > 0) {
            keyword = keyword.substring(0, keyword.length() - 1);
        }
        rebuild();
    }

    function clearKeyword() as Void {
        keyword = "";
        rebuild();
    }

    function rebuild() as Void {
        clearItems();
        var preview = keyword.length() > 0 ? keyword : (WatchUi.loadResource(Rez.Strings.search_hint) as String);
        addItem(new WatchUi.MenuItem(preview, null, :preview, {}));

        var digits = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"] as Array<String>;
        for (var i = 0; i < digits.size(); i += 1) {
            addCharItem(digits[i]);
        }

        var prefixes = ["藍", "紅", "綠", "棕", "橘", "幹線", "市民", "內科"] as Array<String>;
        for (var p = 0; p < prefixes.size(); p += 1) {
            addCharItem(prefixes[p]);
        }

        addItem(new WatchUi.MenuItem(WatchUi.loadResource(Rez.Strings.search_clear) as String, null, :clear, {}));
        addItem(new WatchUi.MenuItem(WatchUi.loadResource(Rez.Strings.search_backspace) as String, null, :backspace, {}));
        addItem(new WatchUi.MenuItem(WatchUi.loadResource(Rez.Strings.search_go) as String, null, :search, {}));
    }

    private function addCharItem(ch as String) as Void {
        addItem(new WatchUi.MenuItem(ch, null, ("ch_" + ch) as Symbol, {}));
    }

    private function clearItems() as Void {
        var items = getItems();
        for (var r = items.size() - 1; r >= 0; r -= 1) {
            removeItem(items[r] as WatchUi.MenuItem);
        }
    }
}