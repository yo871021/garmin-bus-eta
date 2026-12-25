#!/usr/bin/env python3
"""Verification for v0.2: server qrRows rendering, integer QrLayout, filters, wiring."""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

URL = "https://icy-desert-09000fd00.8.azurestaticapps.net/?code=ABC123"
QUIET = 4
MODULES = 33  # Version-4 QR (typical sync URL length)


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


def inscribed_square(diameter: int, safety_inset: int = 2) -> int:
    """Mirror of QrLayout.inscribedSquare — pure integer, 705/1000 ≈ 0.705."""
    side = (diameter * 705) // 1000 - safety_inset
    return 1 if side < 1 else side


def qr_layout(screen: int, modules: int, quiet: int = QUIET, label_space: int = 40):
    """Mirror of QrLayout.compute for a square round watch face."""
    diameter = screen
    total = modules + quiet * 2
    inscribed = inscribed_square(diameter, 2)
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
    label_y = origin_y + qr_px + 8
    return module_px, qr_px, origin_x, origin_y, label_y


def make_qr_rows(text: str) -> list[str]:
    """Build server-style qrRows ('1'/'0' strings, no quiet zone) via qrcode lib."""
    import qrcode

    qr = qrcode.QRCode(
        version=None,
        error_correction=qrcode.constants.ERROR_CORRECT_L,
        box_size=1,
        border=0,
    )
    qr.add_data(text)
    qr.make(fit=True)
    matrix = qr.get_matrix()
    rows = []
    for row in matrix:
        rows.append("".join("1" if cell else "0" for cell in row))
    assert rows, "empty QR"
    n = len(rows)
    assert all(len(r) == n for r in rows), "non-square qrRows"
    return rows


def validate_qr_rows(rows: list[str] | None) -> list[str] | None:
    """Mirror of JsonUtil.qrRowsFromResponse validation rules."""
    if not rows or not isinstance(rows, list) or len(rows) == 0:
        return None
    n = len(rows)
    out: list[str] = []
    for item in rows:
        if not isinstance(item, str) or len(item) != n:
            return None
        out.append(item)
    return out


def test_qr_rows_roundtrip() -> None:
    rows = make_qr_rows(URL)
    assert validate_qr_rows(rows) is not None
    assert validate_qr_rows(None) is None
    assert validate_qr_rows([]) is None
    assert validate_qr_rows(["10", "1"]) is None
    assert validate_qr_rows(["10", 1]) is None  # type: ignore[list-item]

    import cv2
    import numpy as np

    quiet = QUIET
    scale = 8
    size = len(rows) + quiet * 2
    img = np.ones((size * scale, size * scale), dtype=np.uint8) * 255
    for r, row in enumerate(rows):
        for c, ch in enumerate(row):
            if ch == "1":
                r0 = (r + quiet) * scale
                c0 = (c + quiet) * scale
                img[r0 : r0 + scale, c0 : c0 + scale] = 0

    value, _, _ = cv2.QRCodeDetector().detectAndDecode(img)
    assert value == URL, repr(value)
    print(f"PASS qrRows decode modules={len(rows)}")


def test_round_screen_qr_fit_and_decode() -> None:
    import cv2
    import numpy as np

    rows = make_qr_rows(URL)
    modules = len(rows)
    # Sync URLs fit Version 1–4 (21–33 modules). Layout math is verified at 33.
    assert 21 <= modules <= 33, modules

    # Descent Mk3: 43mm=416×416, 51mm=454×454 (33×33 + quiet 4).
    for screen in (416, 454):
        module_px, qr_px, ox, oy, label_y = qr_layout(screen, MODULES, QUIET, 40)
        radius = screen / 2.0
        center = radius
        r2 = (screen // 2) ** 2

        corners = [
            (ox, oy),
            (ox + qr_px, oy),
            (ox, oy + qr_px),
            (ox + qr_px, oy + qr_px),
        ]
        for x, y in corners:
            dx = x - (screen // 2)
            dy = y - (screen // 2)
            assert dx * dx + dy * dy <= r2, (
                f"{screen}x{screen}: corner ({x},{y}) dx2+dy2={dx*dx+dy*dy} > R2={r2} "
                f"(module_px={module_px} qr_px={qr_px})"
            )
            dist = (dx * dx + dy * dy) ** 0.5
            assert dist < radius

        # Single-line 6-char code under QR (no status line) must fit.
        assert label_y + 16 < screen, f"{screen}: labelY={label_y} overlaps / off-screen"
        assert oy + qr_px + 8 == label_y

        print(
            f"PASS layout {screen}x{screen} modules=33: "
            f"module_px={module_px} qr_px={qr_px} ox={ox} oy={oy} label_y={label_y}"
        )

    # Round-masked framebuffer decode using the actual generated qrRows size.
    for screen in (416, 454):
        module_px, qr_px, ox, oy, _label_y = qr_layout(screen, modules, QUIET, 40)
        radius = screen / 2.0
        center = radius

        yy, xx = np.ogrid[:screen, :screen]
        circle = (xx - center) ** 2 + (yy - center) ** 2 <= (radius - 0.5) ** 2
        frame = np.zeros((screen, screen), dtype=np.uint8)
        frame[oy : oy + qr_px, ox : ox + qr_px] = 255
        for r, row in enumerate(rows):
            c = 0
            while c < modules:
                if row[c] != "1":
                    c += 1
                    continue
                run_start = c
                c += 1
                while c < modules and row[c] == "1":
                    c += 1
                x0 = ox + (run_start + QUIET) * module_px
                y0 = oy + (r + QUIET) * module_px
                frame[y0 : y0 + module_px, x0 : x0 + (c - run_start) * module_px] = 0

        masked = np.zeros_like(frame)
        masked[circle] = frame[circle]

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


def test_integer_inscribed_square() -> None:
    layout_src = (ROOT / "source" / "QrLayout.mc").read_text()
    assert "import Toybox.Math" not in layout_src
    assert "toFloat" not in layout_src
    assert "Math.sqrt" not in layout_src
    assert "Math.floor" not in layout_src
    assert "(diameter * 705) / 1000" in layout_src
    assert inscribed_square(416) == (416 * 705) // 1000 - 2
    assert inscribed_square(454) == (454 * 705) // 1000 - 2
    # 0.705 is strictly inside 1/sqrt(2) ≈ 0.7071
    assert inscribed_square(416) < int(416 / (2**0.5))
    assert inscribed_square(454) < int(454 / (2**0.5))
    print("PASS integer QrLayout (no Float/Math)")


def looks_like_route_uid(token: str) -> bool:
    """Mirror of EtaText.looksLikeRouteUid."""
    if token is None or len(token) < 5:
        return False
    has_letter = False
    has_digit = False
    for ch in token:
        if ("A" <= ch <= "Z") or ("a" <= ch <= "z"):
            has_letter = True
        elif "0" <= ch <= "9":
            has_digit = True
        else:
            return False
    return has_letter and has_digit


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

    assert looks_like_route_uid("TPE16111")
    assert looks_like_route_uid("NWT12345")
    assert not looks_like_route_uid("307")
    assert not looks_like_route_uid("藍15")
    assert not looks_like_route_uid("AB")
    print(f"PASS route filter ({len(cases)} cases + UID heuristic)")


def poll_backoff_next(delay_ms: int, base_ms: int, cap_ms: int) -> int:
    """Mirror of PollBackoff.onFailure doubling."""
    next_ms = delay_ms * 2
    if next_ms > cap_ms:
        next_ms = cap_ms
    if next_ms < base_ms:
        next_ms = base_ms
    return next_ms


def test_poll_backoff() -> None:
    # Route ETA: 10s → 20s → 40s (cap 40s)
    d = 10000
    seq = [d]
    for _ in range(4):
        d = poll_backoff_next(d, 10000, 40000)
        seq.append(d)
    assert seq == [10000, 20000, 40000, 40000, 40000], seq

    # QR sync: 3s → 6s → 12s → 24s (cap 24s)
    d = 3000
    seq = [d]
    for _ in range(5):
        d = poll_backoff_next(d, 3000, 24000)
        seq.append(d)
    assert seq == [3000, 6000, 12000, 24000, 24000, 24000], seq

    backoff_src = (ROOT / "source" / "PollBackoff.mc").read_text()
    assert "class PollBackoff" in backoff_src
    assert "_delayMs * 2" in backoff_src
    assert "isTransientFailure" in backoff_src
    assert "code <= 0 || code >= 500" in backoff_src
    assert "_timer.start(callback, _delayMs, false)" in backoff_src
    print("PASS poll backoff (route 10→20→40, sync 3→6→12→24)")


def test_constants_and_strings() -> None:
    constants = (ROOT / "source" / "Constants.mc").read_text()
    assert "AUTO_REFRESH_MS = 10000" in constants
    assert "AUTO_REFRESH_CAP_MS = 40000" in constants
    assert "SYNC_POLL_MS = 3000" in constants
    assert "SYNC_POLL_CAP_MS = 24000" in constants
    assert "WEB_BASE = \"https://icy-desert-09000fd00.8.azurestaticapps.net\"" in constants
    assert "ID_SEARCH_ROUTE" not in constants
    assert "QR_QUIET_ZONE = 4" in constants
    assert "SYNC_CREATE_RETRY_MS = 2000" in constants
    assert 'STORAGE_FAV_STOPS = "favStops"' in constants
    assert 'STORAGE_FAV_ROUTES = "favRoutes"' in constants
    assert "STORAGE_FAV_STOPS_LEGACY" not in constants
    assert "favoriteStops" not in constants
    assert "favoriteRoutes" not in constants

    manifest = (ROOT / "manifest.xml").read_text()
    assert 'version="0.2.5"' in manifest
    assert "da896f17-c52e-426a-8e20-ac45c2ddb99f" in manifest
    assert "descentmk343mm" in manifest and "descentmk351mm" in manifest

    eng = (ROOT / "resources" / "strings" / "strings.xml").read_text()
    zht = (ROOT / "resources-zht" / "strings" / "strings.xml").read_text()
    assert ">Bus ETA TW<" in eng
    assert "$1$ stops" in eng
    assert "sync_waking" in eng and "sync_retrying" in eng
    assert "filtered_routes_count" in eng and "Filtered $1$ routes" in eng
    assert "sync_confirm_done" in eng and "route_actions_title" in eng
    assert "toward_destination" in eng and "switch_direction_hint" in eng
    assert "喚醒伺服器中" in zht and "重試中" in zht
    assert ">回程<" in zht and "返程" not in zht
    assert "已篩選 $1$ 條路線" in zht
    assert "是否已完成設置？" in zht
    assert "路線操作" in zht
    assert "切換去／回程" in zht
    assert "往 $1$" in zht

    # Compile-safety: no explicit local `as Type` on the previously failing lines.
    for rel, needle in (
        ("source/HomeMenu.mc", "var stopSub as "),
        ("source/HomeMenu.mc", "var routeSub as "),
        ("source/FavoriteRoutesMenu.mc", "var sub as "),
    ):
        text = (ROOT / rel).read_text()
        assert needle not in text, f"explicit local typing still present in {rel}"

    assert not (ROOT / "source" / "QrEncoder.mc").exists(), "QrEncoder.mc must be removed"
    assert not (ROOT / "tools" / "qr_encoder_ref.py").exists(), "qr_encoder_ref.py must be removed"

    home_delegate = (ROOT / "source" / "HomeMenuDelegate.mc").read_text()
    assert "private var _menu" not in home_delegate
    for item_id in ("ID_FAV_STOPS", "ID_FAV_ROUTES", "ID_NEARBY", "ID_SETTINGS"):
        assert item_id in home_delegate

    sync = (ROOT / "source" / "SyncView.mc").read_text()
    sync_delegate = (ROOT / "source" / "SyncDelegate.mc").read_text()
    sync_paint = (ROOT / "source" / "SyncQrPainter.mc").read_text()
    assert "_isActive" in sync
    assert "_qrRows" in sync
    assert "SyncQrPainter.paint" in sync
    assert "QrLayout.compute" in sync_paint
    assert "qrRowsFromResponse" in sync
    assert "QrEncoder" not in sync and "QrEncoder" not in sync_paint
    assert "onCreateRetry" in sync
    assert "sync_waking" in sync
    assert "onSelect" in sync_delegate
    assert "fillRectangle" in sync_paint
    assert "toCharArray" in sync_paint
    # Exit confirmation: ❌ stay / ✅ DELETE then pop.
    assert "WatchUi.Confirmation" in sync_delegate
    assert "CONFIRM_YES" in sync_delegate
    assert "CONFIRM_NO" in sync_delegate
    assert "sync_confirm_done" in sync_delegate
    assert "closeSessionAndExit" in sync
    assert "closeSyncSession" in sync
    assert "hasActiveSession" in sync
    # QR path: only the 6-char code — no second status line under the square.
    qr_paint = re.search(
        r"function paintQr\(.*?^    \}",
        sync_paint,
        re.S | re.M,
    )
    assert qr_paint is not None, "QR paintQr block not found in SyncQrPainter"
    assert "codeLabel" in qr_paint.group(0)
    assert "drawText" in qr_paint.group(0)
    assert not re.search(r"drawText\([^;]*\bstatus\b", qr_paint.group(0)), (
        "QR path must not draw status under the code (user: only 6-char code)"
    )
    assert qr_paint.group(0).count("drawText") == 1, (
        "QR path should draw exactly one label (the 6-char code)"
    )
    assert 'payload.get("favRoutes")' in sync
    assert 'payload.get("favStops")' in sync
    assert "favoriteStops" not in sync
    assert "favoriteRoutes" not in sync
    # Must NOT fire pollOnce synchronously inside startPolling / onCreateResponse path.
    start_poll = re.search(
        r"function startPolling\(\) as Void \{.*?^    \}",
        sync,
        re.S | re.M,
    )
    assert start_poll is not None, "startPolling not found"
    assert "pollOnce()" not in start_poll.group(0), (
        "startPolling must not call pollOnce() immediately"
    )

    fav_storage = (ROOT / "source" / "FavoriteStorage.mc").read_text()
    assert '"favStops"' in fav_storage and '"favRoutes"' in fav_storage
    create_body = re.search(
        r"function syncCreateBody\(\) as Dictionary \{.*?^    \}",
        fav_storage,
        re.S | re.M,
    )
    assert create_body is not None, "syncCreateBody not found"
    assert '"favStops"' in create_body.group(0)
    assert '"favRoutes"' in create_body.group(0)
    assert "normalizeFavoriteRoutes" in fav_storage
    assert 'payload.get("favRoutes")' in fav_storage
    assert 'payload.get("favStops")' in fav_storage
    assert "routeUidsFromFavorite" in fav_storage
    assert '"routeUids"' in fav_storage
    # Strict single schema — zero legacy keys anywhere in FavoriteStorage.
    for banned in (
        "favoriteStops",
        "favoriteRoutes",
        "defaultDirection",
        "STORAGE_FAV_STOPS_LEGACY",
    ):
        assert banned not in fav_storage, f"legacy key/path still present: {banned}"
    assert '"routeFilter"' not in fav_storage
    # routeUids: only canonical key; null/missing/[] → empty → show all (EtaText filter).
    assert '["routeUids"]' in fav_storage
    assert "readStringArray" in fav_storage

    # 常用車次 list: 往destination/往departure subLabel — never 去程/回程.
    fav_routes_menu = (ROOT / "source" / "FavoriteRoutesMenu.mc").read_text()
    rebuild = re.search(
        r"function rebuild\(\) as Void \{.*?^    \}",
        fav_routes_menu,
        re.S | re.M,
    )
    assert rebuild is not None, "FavoriteRoutesMenu.rebuild not found"
    assert "directionLabel" not in rebuild.group(0), (
        "FavoriteRoutesMenu must not show 去程/回程 via directionLabel subLabel"
    )
    assert '"destination"' in rebuild.group(0) and '"departure"' in rebuild.group(0)
    assert '"往" + dest + "/往" + dep' in rebuild.group(0)
    assert "new WatchUi.MenuItem(name, sub," in rebuild.group(0)

    # Repo-wide: no legacy sync/storage key strings in Monkey C sources.
    for mc_path in sorted((ROOT / "source").glob("*.mc")):
        text = mc_path.read_text()
        for banned in ("favoriteStops", "favoriteRoutes", "defaultDirection"):
            assert banned not in text, f"{mc_path.name} still references {banned}"
        # Storage field routeFilter is banned; local param names like filterSummary(routeFilter)
        # are OK — only ban quoted dictionary keys.
        assert '"routeFilter"' not in text, f"{mc_path.name} still uses routeFilter key"

    nearby = (ROOT / "source" / "NearbyMenu.mc").read_text()
    assert "instanceof String" in nearby
    assert "routeName" in nearby
    assert "dedupeStops" in nearby or "stopUid" in nearby

    eta = (ROOT / "source" / "EtaText.mc").read_text()
    assert "looksLikeRouteUid" in eta
    assert "filtered_routes_count" in eta

    layout_src = (ROOT / "source" / "QrLayout.mc").read_text()
    assert "qrPx + 8" in layout_src

    json_util = (ROOT / "source" / "JsonUtil.mc").read_text()
    assert "function qrRowsFromResponse" in json_util

    api = (ROOT / "source" / "BusEtaApi.mc").read_text()
    assert "_requestType" not in api
    assert (
        "function onResponse(responseCode as Number, data as Dictionary or String or Null)"
        in api
    )
    # Watch heartbeat query param + sinceVersion conditional poll + DELETE close.
    assert '"client" => "watch"' in api or "'client' => 'watch'" in api
    assert "closeSyncSession" in api
    assert "HTTP_REQUEST_METHOD_DELETE" in api
    fetch_sync = re.search(
        r"function fetchSyncSession\(.*?^    \}",
        api,
        re.S | re.M,
    )
    assert fetch_sync is not None, "fetchSyncSession not found"
    assert '"client"' in fetch_sync.group(0) and "watch" in fetch_sync.group(0), (
        "fetchSyncSession must pass client=watch heartbeat param"
    )
    assert "sinceVersion" in fetch_sync.group(0), (
        "fetchSyncSession must pass sinceVersion for conditional 304 polls"
    )
    close_sync = re.search(
        r"function closeSyncSession\(.*?^    \}",
        api,
        re.S | re.M,
    )
    assert close_sync is not None, "closeSyncSession not found"
    assert "HTTP_REQUEST_METHOD_DELETE" in close_sync.group(0)

    # Sync poll: sinceVersion from _lastAppliedVersion; 304 = clean no-change heartbeat.
    assert "_lastAppliedVersion" in sync
    assert "fetchSyncSession(_code as String, _lastAppliedVersion" in sync or (
        "fetchSyncSession" in sync and "_lastAppliedVersion" in sync
    )
    poll_once = re.search(
        r"function pollOnce\(\) as Void \{.*?^    \}",
        sync,
        re.S | re.M,
    )
    assert poll_once is not None, "pollOnce not found"
    assert "_lastAppliedVersion" in poll_once.group(0), (
        "pollOnce must pass _lastAppliedVersion as sinceVersion"
    )
    fetch_cb = re.search(
        r"function onFetchResponse\(.*?^    \}",
        sync,
        re.S | re.M,
    )
    assert fetch_cb is not None, "onFetchResponse not found"
    assert "code == 304" in fetch_cb.group(0), (
        "onFetchResponse must treat HTTP 304 as successful no-change"
    )
    # 304 branch must not call replaceFromSyncPayload / set error status.
    m304 = re.search(
        r"if \(code == 304\) \{.*?^        \}",
        fetch_cb.group(0),
        re.S | re.M,
    )
    assert m304 is not None, "304 handling block not found"
    assert "replaceFromSyncPayload" not in m304.group(0)
    assert "error_" not in m304.group(0)

    stop_eta = (ROOT / "source" / "StopEtaMenu.mc").read_text()
    stop_model = (ROOT / "source" / "StopEtaModel.mc").read_text()
    route_stops = (ROOT / "source" / "RouteStopsView.mc").read_text()
    route_model = (ROOT / "source" / "RouteEtaModel.mc").read_text()
    route_delegate = (ROOT / "source" / "RouteStopsDelegate.mc").read_text()
    assert "loadEta(true)" in stop_eta or "onAutoRefresh" in stop_eta
    assert "_requestInFlight" in stop_eta and "_silentLoad" in stop_eta
    assert "_requestInFlight" in route_stops and "onAutoRefresh" in route_stops
    assert "StopEtaModel.buildRows" in stop_eta
    assert "matchesRouteFilterDir" in stop_model
    assert "RouteEtaModel.parse" in route_stops
    # Route stops list is stops-only; switch/refresh live in START action menu.
    assert "ID_SWITCH_DIR" not in route_stops
    assert "ID_REFRESH" not in route_stops
    assert "RouteStopsActionDelegate" in route_delegate
    assert "route_actions_title" in route_delegate
    assert "ID_SWITCH_DIR" in route_delegate and "ID_REFRESH" in route_delegate
    assert "AUTO_REFRESH_MS" in stop_eta and "AUTO_REFRESH_MS" in route_stops
    # Route stops title: 路線名 · 往XX (去程/回程); fallback 路線名 · 去程/回程.
    titled_fn = re.search(
        r"function titled\(\) as String \{.*?^    \}",
        route_stops,
        re.S | re.M,
    )
    assert titled_fn is not None, "RouteStopsView.titled not found"
    assert "towardLabel" in titled_fn.group(0)
    assert "currentDirectionDest" in titled_fn.group(0) or "towardLabel(currentDirectionDest()" in route_stops
    assert "directionLabel" in titled_fn.group(0), (
        "titled must include directionLabel (去程/回程)"
    )
    assert '" (" + dirLabel + ")"' in titled_fn.group(0) or (
        '" ("' in titled_fn.group(0) and "dirLabel" in titled_fn.group(0)
    ), "titled must append (去程/回程) when terminus known"
    assert "toward_destination" in route_stops
    assert "function currentDirectionDest" in route_stops
    assert "setTitle(titled())" in route_stops
    apply_route = re.search(
        r"function applyRouteEta\(.*?^    \}",
        route_stops,
        re.S | re.M,
    )
    assert apply_route is not None, "applyRouteEta not found"
    assert "setTitle(titled())" in apply_route.group(0), (
        "title must refresh when route response arrives"
    )
    load_route = re.search(
        r"function loadRoute\(.*?^    \}",
        route_stops,
        re.S | re.M,
    )
    assert load_route is not None, "loadRoute not found"
    assert "setTitle(titled())" in load_route.group(0), (
        "title must refresh on load / direction switch"
    )
    # Route ETA: PollBackoff one-shot after response; manual refresh resets.
    assert "PollBackoff" in route_stops
    assert "refreshNow" in route_stops
    assert "scheduleNextRefresh" in route_stops
    assert "_refreshTimer" not in route_stops
    assert "refreshNow" in route_delegate
    # Sync: PollBackoff one-shot; 200/304 reset; create-retry keeps its own Timer.
    assert "PollBackoff" in sync
    assert "scheduleNextPoll" in sync
    assert "_pollBackoff" in sync
    assert "_timer" not in sync  # poll timer replaced by PollBackoff
    assert "_retryTimer" in sync
    assert "SYNC_POLL_MS" in sync
    assert "_pollBackoff.onSuccess()" in sync
    assert "isTransientFailure" in sync

    route_filter = (ROOT / "source" / "RouteFilterMenu.mc").read_text()
    assert "matchesRouteFilterDir" in route_filter
    assert '"token"' in route_filter or "token" in route_filter

    assert (ROOT / "source" / "QrLayout.mc").is_file()
    assert (ROOT / "source" / "PollBackoff.mc").is_file()
    assert (ROOT / "source" / "SyncDelegate.mc").is_file()
    assert (ROOT / "source" / "SyncQrPainter.mc").is_file()
    assert (ROOT / "source" / "StopEtaModel.mc").is_file()
    assert (ROOT / "source" / "RouteEtaModel.mc").is_file()
    assert (ROOT / "source" / "UiText.mc").is_file()

    # Soft size budget: no single source file should remain a 400+ line kitchen sink.
    for mc_path in sorted((ROOT / "source").glob("*.mc")):
        lines = len(mc_path.read_text().splitlines())
        assert lines <= 280, f"{mc_path.name} is {lines} lines (refactor budget 280)"

    # Layered ownership: HTTP / storage / backoff / UI stay in separate files.
    assert "Communications.makeWebRequest" in api
    assert "Communications.makeWebRequest" not in route_stops
    assert "Communications.makeWebRequest" not in sync
    assert "Communications.makeWebRequest" not in sync_paint
    assert "Communications.makeWebRequest" not in route_model
    assert "Communications.makeWebRequest" not in stop_model
    assert "Storage.setValue" in fav_storage
    assert "Storage.setValue" not in sync
    assert "Storage.setValue" not in sync_paint
    assert "class PollBackoff" in (ROOT / "source" / "PollBackoff.mc").read_text()
    assert "module SyncQrPainter" in sync_paint
    assert "module StopEtaModel" in stop_model
    assert "module RouteEtaModel" in route_model

    print("PASS constants/strings/resources/wiring")


def iter_module_bodies(text: str):
    """Yield (module_name, body) for each top-level Monkey C module block."""
    i = 0
    while True:
        m = re.search(r"\bmodule\s+(\w+)\s*\{", text[i:])
        if not m:
            return
        name = m.group(1)
        brace_start = i + m.end() - 1
        depth = 0
        j = brace_start
        while j < len(text):
            ch = text[j]
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    yield name, text[brace_start + 1 : j]
                    i = j + 1
                    break
            j += 1
        else:
            return


def strip_nested_class_bodies(body: str) -> str:
    """Remove nested class { ... } blocks so class-private members are ignored."""
    out = []
    i = 0
    while i < len(body):
        m = re.search(r"\bclass\s+\w+[^{]*\{", body[i:])
        if not m:
            out.append(body[i:])
            break
        out.append(body[i : i + m.start()])
        brace_start = i + m.end() - 1
        depth = 0
        j = brace_start
        while j < len(body):
            if body[j] == "{":
                depth += 1
            elif body[j] == "}":
                depth -= 1
                if depth == 0:
                    i = j + 1
                    break
            j += 1
        else:
            break
    return "".join(out)


def test_no_module_scope_visibility() -> None:
    """SDK 9.3.1: module blocks disallow both `private` and `hidden` (plain function/var only)."""
    violations: list[str] = []
    for mc_path in sorted((ROOT / "source").glob("*.mc")):
        text = mc_path.read_text()
        for mod_name, body in iter_module_bodies(text):
            scan = strip_nested_class_bodies(body)
            for line in scan.splitlines():
                if re.search(r"\b(?:private|hidden)\s+(?:function|var|const|enum|typedef)\b", line):
                    violations.append(f"{mc_path.name} module {mod_name}: {line.strip()}")
    assert not violations, (
        "module-scope private/hidden is illegal in Monkey C (SDK 9.3.1):\n"
        + "\n".join(violations)
    )
    # Known helpers must be plain function (no visibility keyword).
    for rel, needle in (
        ("source/FavoriteStorage.mc", "function loadDictArray"),
        ("source/RouteEtaModel.mc", "function indexBusesBySeq"),
        ("source/RouteEtaModel.mc", "function stopSubLabel"),
        ("source/SyncQrPainter.mc", "function paintFallback"),
        ("source/SyncQrPainter.mc", "function paintQr"),
    ):
        text = (ROOT / rel).read_text()
        assert needle in text, f"missing {needle!r} in {rel}"
        assert f"private {needle}" not in text and f"hidden {needle}" not in text, (
            f"{rel} still has visibility on {needle!r}"
        )
    print("PASS no module-scope private/hidden (plain function only)")


def main() -> int:
    test_integer_inscribed_square()
    test_qr_rows_roundtrip()
    test_round_screen_qr_fit_and_decode()
    test_route_filter()
    test_poll_backoff()
    test_constants_and_strings()
    test_no_module_scope_visibility()
    print("ALL CHECKS PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
