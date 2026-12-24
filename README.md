# Bus ETA TW（Descent Mk3）

Garmin Connect IQ 手錶應用程式，連線至公開的 [bus-eta-api](https://bus-eta-api.kindisland-73c7bf0e.eastasia.azurecontainerapps.io)，在 **Garmin Descent Mk3**（`descentmk343mm` / `descentmk351mm`）上查詢公車到站、常用站牌／車次與附近站牌。

## 功能摘要（v0.2.4）

主選單固定 4 項：

1. **常用站牌** — 收藏站牌清單 → 站牌 ETA（重新整理／篩選路線／刪除收藏）
2. **常用車次** — 同步下來的常用路線 → 路線站序（車輛標記、車牌、ETA）；**START** 開啟「路線操作」（切換方向／重新整理）
3. **附近站牌** — GPS 定位後列出 500m 內站牌 → 站牌 ETA（可加入常用）
4. **設置** — 建立同步 session，顯示伺服器計算的 **QR Code**（`qrRows`；每 3 秒輪詢 `?client=watch&sinceVersion=`，失敗指數退避至 24 秒；無變更 `304`；返回時確認後 `DELETE` 關閉）

其他：

- 前景自動重新整理：路線站序 base **10 秒**（網路／5xx 退避 `10→20→40`；成功或手動重整立刻回到 10 秒）；站牌 ETA 仍為固定 10 秒
- 輪詢皆為 **one-shot**（回應後再排程），避免請求堆疊；邏輯集中在 `PollBackoff`
- 路線篩選相容 web 的 `routeUid:direction`（例如 `TPE16111:0`）
- 路線操作「切換方向」副標優先顯示 **往 XX**（無終點時退回「切換去／回程」）；常用車次列表副標為 `往XX/往XX`
- QR 在 API 端編碼；手錶只繪製 `qrRows`（無 on-device QR 數學，避免 Descent Mk3 `IQ!`）
- 離開 QR 設置頁：確認「是否已完成設置？」→ ✅ `DELETE /api/v1/sync/sessions/{code}`（後端 `CLOSED`）

## 專案結構（分層）

```
manifest.xml
monkey.jungle
resources/ / resources-zht/   # 字串與 launcher
source/
  BusEtaApi.mc        # HTTP only（Communications）
  FavoriteStorage.mc  # 正規 schema 持久化（favStops / favRoutes）
  PollBackoff.mc      # one-shot 輪詢 + 指數退避
  Constants.mc        # API_BASE / 間隔常數
  JsonUtil.mc / EtaText.mc / QrLayout.mc / MenuUtil.mc
  HomeMenu*.mc        # 四項主選單
  Favorite*Menu.mc / StopEta* / RouteStops* / Nearby* / SyncView.mc
tools/
  verify_v02.py       # 無 SDK 驗證腳本
```

## 編譯與簽章（本機 Connect IQ SDK）

1. 安裝 [Garmin Connect IQ SDK](https://developer.garmin.com/connect-iq/sdk/)（建議 9.3.1）並設定 `connectiq` 環境。
2. 在 [Garmin Developer Portal](https://apps.garmin.com/developer) 產生 **RSA-4096** 開發者金鑰（`developer_key.der`）。
3. 於專案根目錄執行：

```bash
monkeyc -f monkey.jungle -o bin/bus-eta.iq \
  -y /path/to/developer_key.der \
  -d descentmk351mm_sim \
  -l 3 \
  -w
```

正式裝置：

```bash
monkeyc -f monkey.jungle -o bin/bus-eta.iq \
  -y /path/to/developer_key.der \
  -d descentmk351mm descentmk343mm \
  -l 3 \
  -e
```

## 無 SDK 驗證

```bash
python3 tools/verify_v02.py
```

會驗證：

- 伺服器風格 `qrRows`（`'1'`/`'0'`）繪製後可被解碼回同步 URL
- 純整數 `QrLayout` 在 390×390／454×454 圓螢幕內（含 quiet zone）且 OpenCV 圓遮罩解碼成功
- `routeUid:direction` 篩選邏輯
- 字串／圖示／主選單與 10 秒自動重新整理接線（含已移除 on-device `QrEncoder`）
- QR 離開確認（`CONFIRM_YES` → `DELETE`）、同步輪詢 `client=watch` + `sinceVersion`（`304` 無變更心跳）

## API 後端

- API Base：`https://bus-eta-api.kindisland-73c7bf0e.eastasia.azurecontainerapps.io`
- Web Base（QR）：`https://icy-desert-09000fd00.8.azurestaticapps.net`（`BusEtaConstants.WEB_BASE`）
- 手錶不內嵌 API Key；若回傳 **401**，請在 API 將手錶所需端點設為公開。

### 主要端點

| 方法 | 路徑 | 用途 |
|------|------|------|
| GET | `/api/v1/stops/{stopUid}/eta` | 單站 ETA |
| GET | `/api/v1/stops/nearby?lat&lon&radius=500` | 附近站牌 |
| GET | `/api/v1/routes/uid/{routeUid}/eta?direction=` | 路線站序 |
| POST | `/api/v1/sync/sessions` | 建立同步碼（回傳 `code` + 可選 `qrSize`/`qrRows`） |
| GET | `/api/v1/sync/sessions/{code}?client=watch&sinceVersion=` | 拉取收藏（手錶心跳；無變更時 `304`） |
| DELETE | `/api/v1/sync/sessions/{code}` | 手錶離開設置頁時關閉 session（`CLOSED`） |

`POST /api/v1/sync/sessions` 的 `qrRows` 為 `qrSize` 條字串，每條長度 `qrSize`，`'1'`＝深色模組、`'0'`＝淺色（不含 quiet zone；手錶端加 `QR_QUIET_ZONE = 4`）。若欄位缺失或無效，畫面改顯示 6 碼同步碼，不會崩潰。

## 本機儲存與同步契約（單一 schema，無舊鍵 fallback）

裝置 Storage 與 `POST /api/v1/sync/sessions` payload 皆只使用：

- **`favStops`**：`favoriteId`, `customName`, `stopUid`, `stopName`, `city`, `direction`, `routeUids`
- **`favRoutes`**：`favoriteId`, `customName`, `routeUid`, `routeName`, `city`, `departure`, `destination`, `direction`

不讀寫 `favoriteStops` / `favoriteRoutes` / `routeFilter` / `defaultDirection`。

## 授權

依專案擁有者設定為準。
