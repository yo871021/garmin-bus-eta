import Toybox.Lang;

module BusEtaConstants {
    const API_BASE = "https://bus-eta-api.kindisland-73c7bf0e.eastasia.azurecontainerapps.io";
    const STORAGE_FAV_STOPS = "favoriteStops";
    const STORAGE_FAV_STOPS_LEGACY = "favStops";
    const STORAGE_FAV_ROUTES = "favoriteRoutes";
    const NEARBY_RADIUS_M = 500;

    // Menu / navigation symbols
    const ID_NEARBY = :nearby;
    const ID_SEARCH_ROUTE = :searchRoute;
    const ID_SYNC = :sync;
    const ID_REFRESH = :refresh;
    const ID_FILTER = :filter;
    const ID_DELETE_FAV = :deleteFav;
    const ID_ADD_FAV = :addFav;
    const ID_SWITCH_DIR = :switchDir;
    const ID_CHECK_SYNC = :checkSync;
}