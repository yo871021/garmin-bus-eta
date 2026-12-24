import Toybox.Lang;

//! Round-AMOLED QR layout: keep the white quiet-zone square strictly inside
//! the inscribed square of the circular display (390×390 / 454×454).
//! Pure integer math only — no Toybox.Math, Float, or Double.
module QrLayout {

    //! Approx floor(diameter / sqrt(2)) - safetyInset using 705/1000 ≈ 0.705
    //! (strictly inside 1/sqrt(2) ≈ 0.7071 so corners stay in the circle).
    function inscribedSquare(diameter as Number, safetyInset as Number) as Number {
        var side = (diameter * 705) / 1000 - safetyInset;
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
        // Comfortable gap under the QR square for the 6-char code (FONT_TINY).
        var labelY = originY + qrPx + 8;
        return [modulePx, qrPx, originX, originY, labelY] as Array<Number>;
    }
}
