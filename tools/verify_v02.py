#!/usr/bin/env python3
"""Verification for v0.2: QR encode/decode, round-screen fit, filters, wiring."""
from __future__ import annotations

import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from tools.qr_encoder_ref import encode  # noqa: E402

URL = "https://icy-desert-09000fd00.8.azurestaticapps.net/?code=ABC123"
QUIET = 4


def matches_route_filter_dir(
    filter_tokens: list[str],
    route_uid: str,
    route_name: str,
    direction: int | None,
) -> bool:
    """Mirror of EtaText.matchesRouteFilterDir."""
    if not filter_tokens:
        return True
    for token in filter_tokens:
        if token == route_uid or token == route_name:
            return True
        if ":" in token:
            uid_part, _, dir_part = token.partition(":")
            if uid_part == route_uid:
                if direction is None or dir_part == str(direction):
                    return True
    return False


def qr_layout(screen: int, modules: int, quiet: int = QUIET, label_space: int = 40):
    """Mirror of QrLayout.compute for a square round watch face."""
    diameter = screen
    total = modules + quiet * 2
    inscribed = int(math.floor(diameter / math.sqrt(2.0))) - 2
    label_pad = label_space
    usable = inscribed - label_pad
    if usable < total * 2:
        usable = inscribed
        label_pad = 0
    module_px = max(1, usable // total)
    qr_px = module_px * total
    block_h = qr_px + label_pad
    origin_x = (screen - qr_px) // 2
    origin_y = (screen - block_h) // 2
    if origin_y < 0:
        origin_y = 0
    label_y = origin_y + qr_px + 4
    return module_px, qr_px, origin_x, origin_y, label_y


def test_qr_roundtrip() -> None:
    matrix, version, mask = encode(URL)
    assert version == 4, version
    assert mask == 0, mask
    assert len(matrix) == 33

    import cv2
    import numpy as np

    quiet = QUIET
    scale = 8
    size = len(matrix) + quiet * 2
    img = np.ones((size * scale, size * scale), dtype=np.uint8) * 255
    for r, row in enumerate(matrix):
        for c, val in enumerate(row):
            if val:
                r0 = (r + quiet) * scale
                c0 = (c + quiet) * scale
                img[r0 : r0 + scale, c0 : c0 + scale] = 0

    value, _, _ = cv2.QRCodeDetector().detectAndDecode(img)
    assert value == URL, repr(value)
    print(f"PASS qr decode version={version} mask={mask}")


def test_round_screen_qr_fit_and_decode() -> None:
    import cv2
    import numpy as np

    matrix, version, mask = encode(URL)
    modules = len(matrix)
    assert version == 4 and modules == 33
    assert mask == 0, mask

    for screen in (390, 454):
        module_px, qr_px, ox, oy, _label_y = qr_layout(screen, modules, QUIET, 40)
        radius = screen / 2.0
        center = radius

        # Outer corners of the white quiet-zone square must lie strictly inside the circle.
        corners = [
            (ox, oy),
            (ox + qr_px, oy),
            (ox, oy + qr_px),
            (ox + qr_px, oy + qr_px),
        ]
        for x, y in corners:
            dist = math.hypot(x - center, y - center)
            assert dist < radius, (
                f"{screen}x{screen}: corner ({x},{y}) dist={dist:.3f} >= R={radius} "
                f"(module_px={module_px} qr_px={qr_px})"
            )

        # Also check the farthest module corner (quiet zone inner content still inside).
        # Render full watch framebuffer and apply circular mask, then decode.
        img = np.zeros((screen, screen), dtype=np.uint8)  # outside circle = black bezel
        yy, xx = np.ogrid[:screen, :screen]
        circle = (xx - center) ** 2 + (yy - center) ** 2 <= (radius - 0.5) ** 2
        frame = np.zeros((screen, screen), dtype=np.uint8)
        # white quiet zone + modules
        frame[oy : oy + qr_px, ox : ox + qr_px] = 255
        for r, row in enumerate(matrix):
            for c, val in enumerate(row):
                if val:
                    x0 = ox + (c + QUIET) * module_px
                    y0 = oy + (r + QUIET) * module_px
                    frame[y0 : y0 + module_px, x0 : x0 + module_px] = 0

        masked = np.zeros_like(frame)
        masked[circle] = frame[circle]

        # Confirm no white/black QR pixels were clipped off the circle:
        # every pixel of the QR square must be inside the circle.
        for y in range(oy, oy + qr_px):
            for x in (ox, ox + qr_px - 1):
                assert (x - center) ** 2 + (y - center) ** 2 < radius**2
        for x in range(ox, ox + qr_px):
            for y in (oy, oy + qr_px - 1):
                assert (x - center) ** 2 + (y - center) ** 2 < radius**2

        value, _, _ = cv2.QRCodeDetector().detectAndDecode(masked)
        assert value == URL, f"{screen}x{screen} round-masked decode failed: {value!r}"
        print(
            f"PASS round {screen}x{screen}: module_px={module_px} qr_px={qr_px} "
            f"inscribed_fit decoded OK"
        )


def test_route_filter() -> None:
    cases = [
        ([], "TPE16111", "307", 0, True),
        (["TPE16111"], "TPE16111", "307", 0, True),
        (["307"], "TPE16111", "307", 1, True),
        (["TPE16111:0"], "TPE16111", "307", 0, True),
        (["TPE16111:0"], "TPE16111", "307", 1, False),
        (["TPE16111:0"], "TPE999", "307", 0, False),
        (["TPE16111:0", "OTHER"], "TPE16111", "307", None, True),
        (["NOPE"], "TPE16111", "307", 0, False),
    ]
    for filt, uid, name, direction, expect in cases:
        got = matches_route_filter_dir(filt, uid, name, direction)
        assert got is expect, (filt, uid, name, direction, got, expect)
    print(f"PASS route filter ({len(cases)} cases)")


def test_constants_and_strings() -> None:
    constants = (ROOT / "source" / "Constants.mc").read_text()
    assert "AUTO_REFRESH_MS = 20000" in constants
    assert "WEB_BASE = \"https://icy-desert-09000fd00.8.azurestaticapps.net\"" in constants
    assert "ID_SEARCH_ROUTE" not in constants

    eng = (ROOT / "resources" / "strings" / "strings.xml").read_text()
    zht = (ROOT / "resources-zht" / "strings" / "strings.xml").read_text()
    assert ">Bus ETA TW<" in eng
    assert "$1$ stops" in eng

    # Compile-safety: no explicit local `as Type` on the previously failing lines.
    for rel, needle in (
        ("source/HomeMenu.mc", "var stopSub as "),
        ("source/HomeMenu.mc", "var routeSub as "),
        ("source/FavoriteRoutesMenu.mc", "var sub as "),
        ("source/QrEncoder.mc", "var best as "),
    ):
        text = (ROOT / rel).read_text()
        assert needle not in text, f"explicit local typing still present in {rel}"

    home_delegate = (ROOT / "source" / "HomeMenuDelegate.mc").read_text()
    assert "private var _menu" not in home_delegate

    sync = (ROOT / "source" / "SyncView.mc").read_text()
    assert "_isActive" in sync
    assert "QrLayout.compute" in sync
    assert "try {" in sync and "QrEncoder.encode" in sync
    assert "onCreateRetry" in sync
    assert "sync_waking" in sync
    assert "onSelect" in sync
    assert "fillRectangle" in sync

    qr = (ROOT / "source" / "QrEncoder.mc").read_text()
    assert "applyMask0InPlace" in qr
    assert "penalty(" not in qr
    assert "for (var mask = 0; mask < 8" not in qr
    assert "formatBits(0)" in qr

    assert "SYNC_CREATE_RETRY_MS = 2000" in constants
    assert "sync_waking" in eng and "sync_retrying" in eng
    assert "喚醒伺服器中" in zht and "重試中" in zht

    stop_eta = (ROOT / "source" / "StopEtaMenu.mc").read_text()
    route_stops = (ROOT / "source" / "RouteStopsView.mc").read_text()
    assert "loadEta(true)" in stop_eta or "onAutoRefresh" in stop_eta
    assert "_requestInFlight" in stop_eta and "_silentLoad" in stop_eta
    assert "_requestInFlight" in route_stops and "onAutoRefresh" in route_stops

    route_filter = (ROOT / "source" / "RouteFilterMenu.mc").read_text()
    assert "matchesRouteFilterDir" in route_filter
    assert '"token"' in route_filter or "token" in route_filter

    assert (ROOT / "source" / "QrLayout.mc").is_file()
    assert re.search(r"SYNC_POLL_MS|4000", sync)

    print("PASS constants/strings/resources/wiring")


def main() -> int:
    test_qr_roundtrip()
    test_round_screen_qr_fit_and_decode()
    test_route_filter()
    test_constants_and_strings()
    print("ALL CHECKS PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
