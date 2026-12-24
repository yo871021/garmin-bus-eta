# garmin-bus-eta（Descent Mk3 Beta）

Garmin Connect IQ 手錶應用程式，連線至公開的 [bus-eta-api](https://bus-eta-api.kindisland-73c7bf0e.eastasia.azurecontainerapps.io)，在 **Garmin Descent Mk3**（`descentmk343mm` / `descentmk351mm`）上查詢公車到站、路線與收藏站牌。

## 功能摘要

- **常用站牌**：多筆收藏群組（同一站可存多組，含自訂名稱與路線篩選）
- **站牌 ETA**：依收藏篩選顯示即將進站／X 分／未發車／末班已過
- **路線站序**：即時車輛位置與各站 ETA，可切換去程／返程
- **附近站牌 (GPS)**：500m 內站牌與距離
- **搜尋路線**：數字 0–9 與台灣路線字首（藍、紅、綠、棕、橘、幹線、市民、內科）
- **手機 6 碼同步**：與 [bus-eta-web](https://icy-desert-09000fd00.8.azurestaticapps.net) 配對匯入收藏

## 專案結構

```
manifest.xml
monkey.jungle
resources/
  drawables/          # Launcher 圖示
  strings/            # 英文預設字串
resources-zht/
  strings/            # 繁體中文字串
source/
  bus-etaApp.mc       # 程式進入點
  BusEtaApi.mc        # HTTPS API 客戶端
  Constants.mc
  EtaText.mc
  FavoriteStorage.mc
  JsonUtil.mc
  HomeMenu.mc         # 首頁常用清單
  StopEtaMenu.mc      # 站牌 ETA
  RouteStopsView.mc   # 路線站序
  NearbyView.mc       # GPS 附近站牌
  RouteSearchHub.mc   # 路線搜尋鍵盤
  SyncView.mc         # 6 碼同步
  …（各畫面 Delegate）
```

## 編譯與簽章（本機 Connect IQ SDK）

1. 安裝 [Garmin Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/)（建議 7.x 或 8.x）並設定 `connectiq` 環境。
2. 在 [Garmin Developer Portal](https://apps.garmin.com/developer) 產生 **RSA-4096** 開發者金鑰（`developer_key.der`）。
3. 於專案根目錄執行：

```bash
monkeyc -f monkey.jungle -o bin/bus-eta.iq \
  -y /path/to/developer_key.der \
  -d descentmk351mm_sim \
  -w
```

若要正式裝置檔，將 `-d` 改為 `descentmk351mm` 或 `descentmk343mm`，並視需要加上 `-e` 匯出上架用套件：

```bash
monkeyc -f monkey.jungle -o bin/bus-eta.iq \
  -y /path/to/developer_key.der \
  -d descentmk351mm descentmk343mm \
  -e
```

4. 模擬器測試：

```bash
connectiq
# 載入 bin/bus-eta.iq 至 Descent Mk3 模擬器
```

## Beta 上架（Garmin Connect IQ Store）

1. 登入 [Connect IQ Developer Portal](https://apps.garmin.com/developer)。
2. 選擇應用程式 ID `da896f17-c52e-426a-8e20-ac45c2ddb99f`（或新建後與 `manifest.xml` 對齊）。
3. 上傳 `-e` 產生的 `.iq` 套件，產品勾選 **Descent Mk3 43mm / 51mm**。
4. 在 **Beta → Manage Testers** 加入測試者 Garmin 帳號或建立測試連結。
5. 測試者於手機 **Garmin Connect** → **IQ Store** → **My Apps** 安裝 Beta 版。

## API 後端

- Base URL：`https://bus-eta-api.kindisland-73c7bf0e.eastasia.azurecontainerapps.io`
- 手錶不內嵌 API Key；若即時 ETA 或同步建立／拉取回傳 **401**，請在 `bus-eta-api` 將手錶所需端點設為公開，或依產品規劃提供手錶專用存取（勿將金鑰寫進此 repo）。

### 主要端點

| 方法 | 路徑 | 用途 |
|------|------|------|
| GET | `/api/v1/stops/{stopUid}/eta` | 單站 ETA |
| GET | `/api/v1/stops/nearby?lat&lon&radius=500` | 附近站牌 |
| GET | `/api/v1/routes/search?keyword=` | 路線搜尋 |
| GET | `/api/v1/routes/uid/{routeUid}/eta?direction=` | 路線站序 |
| POST | `/api/v1/sync/sessions` | 手錶建立 6 碼 |
| GET | `/api/v1/sync/sessions/{code}` | 手錶拉取收藏 |

## 本機儲存

收藏僅存於 `Application.Storage` 鍵 `favStops`，欄位含 `favoriteId`、`stopUid`、`stopName`、`customName`、`city`、`direction`、`routeFilter`（路線 UID／名稱陣列；空陣列表示全部路線）。

## 授權

依專案擁有者設定為準。