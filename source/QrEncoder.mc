import Toybox.Lang;

//! Lightweight QR Code encoder: byte mode, ECC-L, versions 1–4.
//! Sufficient for sync URLs (~60–70 chars → Version 4 / 33×33).
module QrEncoder {

    var _gfReady as Boolean = false;
    var _exp as Array<Number> = [] as Array<Number>;
    var _log as Array<Number> = [] as Array<Number>;

    function encode(text as String) as Array<Array<Number>>? {
        if (text.length() == 0) {
            return null;
        }
        ensureGf();
        var nbytes = text.length();
        var version = chooseVersion(nbytes);
        if (version < 1) {
            return null;
        }
        var dataCw = dataCodewordsFor(version);
        var eccCw = eccCodewordsFor(version);
        var data = encodeData(text, dataCw);
        var ecc = rsEncode(data, eccCw);
        var codewords = [] as Array<Number>;
        for (var i = 0; i < data.size(); i += 1) {
            codewords.add(data[i] as Number);
        }
        for (var e = 0; e < ecc.size(); e += 1) {
            codewords.add(ecc[e] as Number);
        }
        var built = buildMatrix(version, codewords);
        var matrix = built[0] as Array<Array<Number>>;
        var reserved = built[1] as Array<Array<Boolean>>;

        var best as Array<Array<Number>>? = null;
        var bestScore = 2147483647;
        for (var mask = 0; mask < 8; mask += 1) {
            var masked = applyMask(matrix, reserved, mask);
            placeFormat(masked, formatBits(mask));
            var score = penalty(masked);
            if (score < bestScore) {
                bestScore = score;
                best = masked;
            }
        }
        return best;
    }

    function sizeOf(matrix as Array<Array<Number>>) as Number {
        return matrix.size();
    }

    function chooseVersion(nbytes as Number) as Number {
        var neededBits = 4 + 8 + nbytes * 8;
        var neededCw = (neededBits + 7) / 8;
        for (var v = 1; v <= 4; v += 1) {
            if (neededCw <= dataCodewordsFor(v)) {
                return v;
            }
        }
        return -1;
    }

    function dataCodewordsFor(version as Number) as Number {
        if (version == 1) {
            return 19;
        }
        if (version == 2) {
            return 34;
        }
        if (version == 3) {
            return 55;
        }
        return 80;
    }

    function eccCodewordsFor(version as Number) as Number {
        if (version == 1) {
            return 7;
        }
        if (version == 2) {
            return 10;
        }
        if (version == 3) {
            return 15;
        }
        return 20;
    }

    function ensureGf() as Void {
        if (_gfReady) {
            return;
        }
        _exp = [] as Array<Number>;
        _log = [] as Array<Number>;
        var i;
        for (i = 0; i < 512; i += 1) {
            _exp.add(0);
        }
        for (i = 0; i < 256; i += 1) {
            _log.add(0);
        }
        var x = 1;
        for (i = 0; i < 255; i += 1) {
            _exp[i] = x;
            _log[x] = i;
            x = x << 1;
            if ((x & 0x100) != 0) {
                x = x ^ 0x11D;
            }
        }
        for (i = 255; i < 512; i += 1) {
            _exp[i] = _exp[i - 255] as Number;
        }
        _gfReady = true;
    }

    function gfMul(a as Number, b as Number) as Number {
        if (a == 0 || b == 0) {
            return 0;
        }
        return _exp[(_log[a] as Number) + (_log[b] as Number)] as Number;
    }

    function rsGenerator(eccLen as Number) as Array<Number> {
        var gen = [1] as Array<Number>;
        for (var i = 0; i < eccLen; i += 1) {
            var next = [] as Array<Number>;
            var factor1 = 1;
            var factor2 = _exp[i] as Number;
            for (var p = 0; p < gen.size() + 1; p += 1) {
                next.add(0);
            }
            for (var g = 0; g < gen.size(); g += 1) {
                var gv = gen[g] as Number;
                next[g] = (next[g] as Number) ^ gfMul(gv, factor1);
                next[g + 1] = (next[g + 1] as Number) ^ gfMul(gv, factor2);
            }
            gen = next;
        }
        return gen;
    }

    function rsEncode(data as Array<Number>, eccLen as Number) as Array<Number> {
        var gen = rsGenerator(eccLen);
        var msg = [] as Array<Number>;
        for (var i = 0; i < data.size(); i += 1) {
            msg.add(data[i] as Number);
        }
        for (var z = 0; z < eccLen; z += 1) {
            msg.add(0);
        }
        for (var d = 0; d < data.size(); d += 1) {
            var coef = msg[d] as Number;
            if (coef != 0) {
                for (var j = 0; j < gen.size(); j += 1) {
                    msg[d + j] = (msg[d + j] as Number) ^ gfMul(gen[j] as Number, coef);
                }
            }
        }
        var ecc = [] as Array<Number>;
        var start = msg.size() - eccLen;
        for (var e = 0; e < eccLen; e += 1) {
            ecc.add(msg[start + e] as Number);
        }
        return ecc;
    }

    function encodeData(text as String, dataCw as Number) as Array<Number> {
        var bits = [] as Array<Number>;
        appendBits(bits, 0x4, 4);
        appendBits(bits, text.length(), 8);
        var chars = text.toCharArray();
        for (var i = 0; i < chars.size(); i += 1) {
            appendBits(bits, (chars[i] as Char).toNumber(), 8);
        }
        var remaining = dataCw * 8 - bits.size();
        var term = remaining < 4 ? remaining : 4;
        appendBits(bits, 0, term);
        while ((bits.size() % 8) != 0) {
            bits.add(0);
        }
        var codewords = [] as Array<Number>;
        for (var b = 0; b < bits.size(); b += 8) {
            var val = 0;
            for (var k = 0; k < 8; k += 1) {
                val = (val << 1) | (bits[b + k] as Number);
            }
            codewords.add(val);
        }
        var padAlt = 0;
        while (codewords.size() < dataCw) {
            codewords.add(padAlt == 0 ? 0xEC : 0x11);
            padAlt = padAlt == 0 ? 1 : 0;
        }
        return codewords;
    }

    function appendBits(bits as Array<Number>, val as Number, n as Number) as Void {
        for (var i = n - 1; i >= 0; i -= 1) {
            bits.add((val >> i) & 1);
        }
    }

    function buildMatrix(version as Number, codewords as Array<Number>) as Array {
        var size = 17 + 4 * version;
        var matrix = newBlank(size, -1);
        var reserved = newBoolBlank(size);

        placeFinder(matrix, reserved, size, 0, 0);
        placeFinder(matrix, reserved, size, 0, size - 7);
        placeFinder(matrix, reserved, size, size - 7, 0);

        var i;
        for (i = 8; i < size - 8; i += 1) {
            setModule(matrix, reserved, 6, i, (i % 2) == 0 ? 1 : 0, true);
            setModule(matrix, reserved, i, 6, (i % 2) == 0 ? 1 : 0, true);
        }

        placeAlignments(matrix, reserved, version);

        setModule(matrix, reserved, size - 8, 8, 1, true);

        reserveFormat(reserved, size);

        var bits = [] as Array<Number>;
        for (var c = 0; c < codewords.size(); c += 1) {
            var cw = codewords[c] as Number;
            for (var bi = 7; bi >= 0; bi -= 1) {
                bits.add((cw >> bi) & 1);
            }
        }

        var bitIdx = 0;
        var col = size - 1;
        var upward = true;
        while (col > 0) {
            if (col == 6) {
                col -= 1;
            }
            if (upward) {
                for (var row = size - 1; row >= 0; row -= 1) {
                    bitIdx = placeDataBit(matrix, reserved, row, col, bits, bitIdx);
                    bitIdx = placeDataBit(matrix, reserved, row, col - 1, bits, bitIdx);
                }
            } else {
                for (var row2 = 0; row2 < size; row2 += 1) {
                    bitIdx = placeDataBit(matrix, reserved, row2, col, bits, bitIdx);
                    bitIdx = placeDataBit(matrix, reserved, row2, col - 1, bits, bitIdx);
                }
            }
            upward = !upward;
            col -= 2;
        }

        return [matrix, reserved] as Array;
    }

    function placeDataBit(
        matrix as Array<Array<Number>>,
        reserved as Array<Array<Boolean>>,
        row as Number,
        col as Number,
        bits as Array<Number>,
        bitIdx as Number
    ) as Number {
        if (col < 0) {
            return bitIdx;
        }
        if (reserved[row][col] as Boolean) {
            return bitIdx;
        }
        if ((matrix[row][col] as Number) != -1) {
            return bitIdx;
        }
        var val = 0;
        if (bitIdx < bits.size()) {
            val = bits[bitIdx] as Number;
            bitIdx += 1;
        }
        matrix[row][col] = val;
        return bitIdx;
    }

    function newBlank(size as Number, fill as Number) as Array<Array<Number>> {
        var matrix = [] as Array<Array<Number>>;
        for (var r = 0; r < size; r += 1) {
            var row = [] as Array<Number>;
            for (var c = 0; c < size; c += 1) {
                row.add(fill);
            }
            matrix.add(row);
        }
        return matrix;
    }

    function newBoolBlank(size as Number) as Array<Array<Boolean>> {
        var matrix = [] as Array<Array<Boolean>>;
        for (var r = 0; r < size; r += 1) {
            var row = [] as Array<Boolean>;
            for (var c = 0; c < size; c += 1) {
                row.add(false);
            }
            matrix.add(row);
        }
        return matrix;
    }

    function setModule(
        matrix as Array<Array<Number>>,
        reserved as Array<Array<Boolean>>,
        row as Number,
        col as Number,
        val as Number,
        res as Boolean
    ) as Void {
        var size = matrix.size();
        if (row < 0 || col < 0 || row >= size || col >= size) {
            return;
        }
        matrix[row][col] = val;
        if (res) {
            reserved[row][col] = true;
        }
    }

    function placeFinder(
        matrix as Array<Array<Number>>,
        reserved as Array<Array<Boolean>>,
        size as Number,
        r0 as Number,
        c0 as Number
    ) as Void {
        for (var dr = -1; dr <= 7; dr += 1) {
            for (var dc = -1; dc <= 7; dc += 1) {
                var r = r0 + dr;
                var c = c0 + dc;
                if (r < 0 || c < 0 || r >= size || c >= size) {
                    continue;
                }
                var val = 0;
                if (dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6) {
                    if (dr == 0 || dr == 6 || dc == 0 || dc == 6 || (dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4)) {
                        val = 1;
                    }
                }
                setModule(matrix, reserved, r, c, val, true);
            }
        }
    }

    function placeAlignments(
        matrix as Array<Array<Number>>,
        reserved as Array<Array<Boolean>>,
        version as Number
    ) as Void {
        var positions = alignmentPositions(version);
        for (var i = 0; i < positions.size(); i += 1) {
            for (var j = 0; j < positions.size(); j += 1) {
                var r = positions[i] as Number;
                var c = positions[j] as Number;
                if ((matrix[r][c] as Number) != -1) {
                    continue;
                }
                for (var dr = -2; dr <= 2; dr += 1) {
                    for (var dc = -2; dc <= 2; dc += 1) {
                        var val = 0;
                        if (dr == -2 || dr == 2 || dc == -2 || dc == 2 || (dr == 0 && dc == 0)) {
                            val = 1;
                        }
                        setModule(matrix, reserved, r + dr, c + dc, val, true);
                    }
                }
            }
        }
    }

    function alignmentPositions(version as Number) as Array<Number> {
        if (version == 1) {
            return [] as Array<Number>;
        }
        if (version == 2) {
            return [6, 18] as Array<Number>;
        }
        if (version == 3) {
            return [6, 22] as Array<Number>;
        }
        return [6, 26] as Array<Number>;
    }

    function reserveFormat(reserved as Array<Array<Boolean>>, size as Number) as Void {
        for (var i = 0; i < 9; i += 1) {
            if (i != 6) {
                reserved[8][i] = true;
                reserved[i][8] = true;
            }
        }
        for (var j = 0; j < 8; j += 1) {
            reserved[8][size - 1 - j] = true;
            reserved[size - 1 - j][8] = true;
        }
        reserved[8][8] = true;
    }

    function applyMask(
        matrix as Array<Array<Number>>,
        reserved as Array<Array<Boolean>>,
        mask as Number
    ) as Array<Array<Number>> {
        var size = matrix.size();
        var out = newBlank(size, 0);
        for (var r = 0; r < size; r += 1) {
            for (var c = 0; c < size; c += 1) {
                var val = matrix[r][c] as Number;
                if (val < 0) {
                    val = 0;
                }
                if (!(reserved[r][c] as Boolean) && maskFlip(mask, r, c)) {
                    val = val ^ 1;
                }
                out[r][c] = val;
            }
        }
        return out;
    }

    function maskFlip(mask as Number, r as Number, c as Number) as Boolean {
        if (mask == 0) {
            return ((r + c) % 2) == 0;
        }
        if (mask == 1) {
            return (r % 2) == 0;
        }
        if (mask == 2) {
            return (c % 3) == 0;
        }
        if (mask == 3) {
            return ((r + c) % 3) == 0;
        }
        if (mask == 4) {
            return ((r / 2 + c / 3) % 2) == 0;
        }
        if (mask == 5) {
            return ((r * c) % 2 + (r * c) % 3) == 0;
        }
        if (mask == 6) {
            return (((r * c) % 2 + (r * c) % 3) % 2) == 0;
        }
        return (((r + c) % 2 + (r * c) % 3) % 2) == 0;
    }

    //! ECC level L = 01
    function formatBits(mask as Number) as Number {
        var data = (0x1 << 3) | mask;
        var rem = data << 10;
        var gen = 0x537; // 0b10100110111
        for (var i = 4; i >= 0; i -= 1) {
            if ((rem & (1 << (i + 10))) != 0) {
                rem = rem ^ (gen << i);
            }
        }
        return (data << 10 | rem) ^ 0x5412;
    }

    function placeFormat(matrix as Array<Array<Number>>, bits as Number) as Void {
        var size = matrix.size();
        var coordsA = [
            [8, 0], [8, 1], [8, 2], [8, 3], [8, 4], [8, 5], [8, 7], [8, 8],
            [7, 8], [5, 8], [4, 8], [3, 8], [2, 8], [1, 8], [0, 8]
        ] as Array;
        var coordsB = [
            [size - 1, 8], [size - 2, 8], [size - 3, 8], [size - 4, 8],
            [size - 5, 8], [size - 6, 8], [size - 7, 8],
            [8, size - 8], [8, size - 7], [8, size - 6], [8, size - 5],
            [8, size - 4], [8, size - 3], [8, size - 2], [8, size - 1]
        ] as Array;
        for (var i = 0; i < 15; i += 1) {
            var bit = (bits >> (14 - i)) & 1;
            var a = coordsA[i] as Array;
            var b = coordsB[i] as Array;
            matrix[a[0] as Number][a[1] as Number] = bit;
            matrix[b[0] as Number][b[1] as Number] = bit;
        }
    }

    function penalty(matrix as Array<Array<Number>>) as Number {
        var size = matrix.size();
        var score = 0;
        var r;
        var c;
        for (r = 0; r < size; r += 1) {
            var run = 1;
            for (c = 1; c < size; c += 1) {
                if ((matrix[r][c] as Number) == (matrix[r][c - 1] as Number)) {
                    run += 1;
                } else {
                    if (run >= 5) {
                        score += 3 + (run - 5);
                    }
                    run = 1;
                }
            }
            if (run >= 5) {
                score += 3 + (run - 5);
            }
        }
        for (c = 0; c < size; c += 1) {
            var run2 = 1;
            for (r = 1; r < size; r += 1) {
                if ((matrix[r][c] as Number) == (matrix[r - 1][c] as Number)) {
                    run2 += 1;
                } else {
                    if (run2 >= 5) {
                        score += 3 + (run2 - 5);
                    }
                    run2 = 1;
                }
            }
            if (run2 >= 5) {
                score += 3 + (run2 - 5);
            }
        }
        for (r = 0; r < size - 1; r += 1) {
            for (c = 0; c < size - 1; c += 1) {
                var v = matrix[r][c] as Number;
                if (v == (matrix[r][c + 1] as Number)
                    && v == (matrix[r + 1][c] as Number)
                    && v == (matrix[r + 1][c + 1] as Number)) {
                    score += 3;
                }
            }
        }
        for (r = 0; r < size; r += 1) {
            for (c = 0; c < size - 6; c += 1) {
                if (isFinderLikeRow(matrix, r, c)) {
                    score += 40;
                }
            }
        }
        for (c = 0; c < size; c += 1) {
            for (r = 0; r < size - 6; r += 1) {
                if (isFinderLikeCol(matrix, r, c)) {
                    score += 40;
                }
            }
        }
        var dark = 0;
        for (r = 0; r < size; r += 1) {
            for (c = 0; c < size; c += 1) {
                dark += matrix[r][c] as Number;
            }
        }
        var pct = (dark * 100) / (size * size);
        var k = pct - 50;
        if (k < 0) {
            k = -k;
        }
        score += (k / 5) * 10;
        return score;
    }

    function isFinderLikeRow(matrix as Array<Array<Number>>, r as Number, c as Number) as Boolean {
        return (matrix[r][c] as Number) == 1
            && (matrix[r][c + 1] as Number) == 0
            && (matrix[r][c + 2] as Number) == 1
            && (matrix[r][c + 3] as Number) == 1
            && (matrix[r][c + 4] as Number) == 1
            && (matrix[r][c + 5] as Number) == 0
            && (matrix[r][c + 6] as Number) == 1;
    }

    function isFinderLikeCol(matrix as Array<Array<Number>>, r as Number, c as Number) as Boolean {
        return (matrix[r][c] as Number) == 1
            && (matrix[r + 1][c] as Number) == 0
            && (matrix[r + 2][c] as Number) == 1
            && (matrix[r + 3][c] as Number) == 1
            && (matrix[r + 4][c] as Number) == 1
            && (matrix[r + 5][c] as Number) == 0
            && (matrix[r + 6][c] as Number) == 1;
    }
}
