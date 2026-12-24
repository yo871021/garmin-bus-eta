import Toybox.Lang;
import Toybox.Math;

//! Round-AMOLED QR layout: keep the white quiet-zone square strictly inside
//! the inscribed square of the circular display (390×390 / 454×454).
module QrLayout {

    //! floor(diameter / sqrt(2)) - safetyInset
    function inscribedSquare(diameter as Number, safetyInset as Number) as Number {
        var side = Math.floor(diameter.toFloat() / Math.sqrt(2.0)).toNumber() - safetyInset;
        if (side < 1) {
            return 1;
        }
        return side;
    }

    //! Returns [modulePx, qrPx, originX, originY, labelY]
    function compute(
        screenW as Number,
        screenH as Number,
        modules as Number,
        quiet as Number,
        labelSpace as Number
    ) as Array<Number> {
        var diameter = screenW < screenH ? screenW : screenH;
        var total = modules + quiet * 2;
        var inscribed = inscribedSquare(diameter, 2);
        var labelPad = labelSpace;
        var usable = inscribed - labelPad;
        if (usable < total * 2) {
            usable = inscribed;
            labelPad = 0;
        }
        var modulePx = usable / total;
        if (modulePx < 1) {
            modulePx = 1;
        }
        var qrPx = modulePx * total;
        var blockH = qrPx + labelPad;
        var originX = (screenW - qrPx) / 2;
        var originY = (screenH - blockH) / 2;
        if (originY < 0) {
            originY = 0;
        }
        var labelY = originY + qrPx + 4;
        return [modulePx, qrPx, originX, originY, labelY] as Array<Number>;
    }
}
