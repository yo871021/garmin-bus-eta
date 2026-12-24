import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Pure QR / status painting for SyncView — no networking or storage.
module SyncQrPainter {

    function paint(
        dc as Dc,
        code as String or Null,
        status as String,
        qrRows as Array<String>?,
        awaitingManualRetry as Boolean
    ) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var codeLabel = code;
        var codeLen = codeLabel != null ? (codeLabel as String).length() : 0;

        if (qrRows == null) {
            paintFallback(dc, w, h, codeLabel, codeLen, status, awaitingManualRetry);
            return;
        }

        paintQr(dc, w, h, codeLabel, codeLen, qrRows as Array<String>);
    }

    private function paintFallback(
        dc as Dc,
        w as Number,
        h as Number,
        codeLabel as String or Null,
        codeLen as Number,
        status as String,
        awaitingManualRetry as Boolean
    ) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (codeLen >= 6) {
            // qrRows absent/invalid: show the 6-char code for manual entry.
            dc.drawText(
                w / 2,
                h / 2 - 14,
                Graphics.FONT_MEDIUM,
                codeLabel as String,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
            );
            dc.drawText(
                w / 2,
                h / 2 + 18,
                Graphics.FONT_XTINY,
                status,
                Graphics.TEXT_JUSTIFY_CENTER
            );
            return;
        }
        dc.drawText(
            w / 2,
            h / 2,
            Graphics.FONT_SMALL,
            status,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
        if (awaitingManualRetry) {
            var hint = WatchUi.loadResource(Rez.Strings.sync_retry_hint) as String;
            dc.drawText(
                w / 2,
                h / 2 + 28,
                Graphics.FONT_XTINY,
                hint,
                Graphics.TEXT_JUSTIFY_CENTER
            );
        }
    }

    private function paintQr(
        dc as Dc,
        w as Number,
        h as Number,
        codeLabel as String or Null,
        codeLen as Number,
        rows as Array<String>
    ) as Void {
        var modules = rows.size();
        var quiet = BusEtaConstants.QR_QUIET_ZONE;
        var layout = QrLayout.compute(w, h, modules, quiet, 40);
        var modulePx = layout[0] as Number;
        var qrPx = layout[1] as Number;
        var originX = layout[2] as Number;
        var originY = layout[3] as Number;
        var labelY = layout[4] as Number;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_WHITE);
        dc.fillRectangle(originX, originY, qrPx, qrPx);

        // Merge horizontal runs of dark modules ('1') into fewer fillRectangle calls.
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        for (var r = 0; r < modules; r += 1) {
            var row = rows[r] as String;
            var chars = row.toCharArray();
            var y = originY + (r + quiet) * modulePx;
            var c = 0;
            while (c < modules) {
                if (chars[c] != '1') {
                    c += 1;
                    continue;
                }
                var runStart = c;
                c += 1;
                while (c < modules && chars[c] == '1') {
                    c += 1;
                }
                dc.fillRectangle(
                    originX + (runStart + quiet) * modulePx,
                    y,
                    (c - runStart) * modulePx,
                    modulePx
                );
            }
        }

        // QR path: only the 6-char code under the square (no status line).
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        if (codeLen >= 6 && labelY + 16 < h) {
            dc.drawText(
                w / 2,
                labelY,
                Graphics.FONT_TINY,
                codeLabel as String,
                Graphics.TEXT_JUSTIFY_CENTER
            );
        }
    }
}
