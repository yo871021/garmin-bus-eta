import Toybox.Lang;

module BusEtaConstants {
    const API_BASE = "https://bus-eta-api.kindisland-73c7bf0e.eastasia.azurecontainerapps.io";
    const WEB_BASE = "https://icy-desert-09000fd00.8.azurestaticapps.net";
    //! Device storage + sync payload: single canonical keys only.
    const STORAGE_FAV_STOPS = "favStops";
    const STORAGE_FAV_ROUTES = "favRoutes";
    const NEARBY_RADIUS_M = 500;
    //! Route / stop ETA foreground poll: 10s → 20s → 40s on transient errors.
    const AUTO_REFRESH_MS = 10000;
    const AUTO_REFRESH_CAP_MS = 40000;
    //! QR sync poll: 3s → 6s → 12s → 24s on transient errors.
    const SYNC_POLL_MS = 3000;
    const SYNC_POLL_CAP_MS = 24000;
    const SYNC_CREATE_RETRY_MS = 2000;
    const QR_QUIET_ZONE = 4;

    // Menu / navigation symbols
    const ID_FAV_STOPS = :favStops;
    const ID_FAV_ROUTES = :favRoutes;
    const ID_NEARBY = :nearby;
    const ID_SETTINGS = :settings;
    const ID_REFRESH = :refresh;
    const ID_FILTER = :filter;
    const ID_DELETE_FAV = :deleteFav;
    const ID_ADD_FAV = :addFav;
    const ID_SWITCH_DIR = :switchDir;
}
