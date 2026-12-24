#!/usr/bin/env python3
"""Verification for v0.2: QR encode/decode, route-filter matching, constants."""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from tools.qr_encoder_ref import encode  # noqa: E402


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


def test_qr_roundtrip() -> None:
    url = "https://icy-desert-09000fd00.8.azurestaticapps.net/?code=ABC123"
    matrix, version, mask = encode(url)
    assert version == 4, version
    assert len(matrix) == 33

    import cv2
    import numpy as np

    quiet = 4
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
    assert value == url, repr(value)
    print(f"PASS qr decode version={version} mask={mask} url={url}")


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
    assert ">Bus ETA TW<" in zht
    assert "action_search_route" not in eng
    assert "action_fav_stops" in eng
    assert "action_fav_routes" in eng
    assert "action_settings" in eng
    assert "$1$ stops" in eng
    assert "v$1$" in eng
    assert "$1$ 站" in zht

    # Follow-up bugfixes from codebase review
    route_filter = (ROOT / "source" / "RouteFilterDelegate.mc").read_text()
    assert "optionsReady" in route_filter
    nearby = (ROOT / "source" / "NearbyView.mc").read_text()
    assert "_active" in nearby
    json_util = (ROOT / "source" / "JsonUtil.mc").read_text()
    assert "instanceof Float" in json_util

    drawables = (ROOT / "resources" / "drawables" / "drawables.xml").read_text()
    assert "launcher_icon.png" in drawables
    assert (ROOT / "resources" / "drawables" / "launcher_icon.png").is_file()
    assert not (ROOT / "resources" / "drawables" / "launcher_icon.svg").exists()

    assert not (ROOT / "source" / "RouteSearchHub.mc").exists()
    assert not (ROOT / "source" / "RouteSearchDelegate.mc").exists()
    assert (ROOT / "source" / "QrEncoder.mc").is_file()
    assert (ROOT / "source" / "FavoriteRoutesMenu.mc").is_file()

    # Auto-refresh wiring
    stop_eta = (ROOT / "source" / "StopEtaMenu.mc").read_text()
    route_stops = (ROOT / "source" / "RouteStopsView.mc").read_text()
    assert "startAutoRefresh" in stop_eta and "onHide" in stop_eta
    assert "startAutoRefresh" in route_stops and "onHide" in route_stops
    assert "AUTO_REFRESH_MS" in stop_eta and "AUTO_REFRESH_MS" in route_stops

    # Sync uses QR + WEB_BASE
    sync = (ROOT / "source" / "SyncView.mc").read_text()
    assert "QrEncoder.encode" in sync
    assert "WEB_BASE" in sync
    assert re.search(r"SYNC_POLL_MS|4000", sync)

    print("PASS constants/strings/resources/wiring")


def main() -> int:
    test_qr_roundtrip()
    test_route_filter()
    test_constants_and_strings()
    print("ALL CHECKS PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
