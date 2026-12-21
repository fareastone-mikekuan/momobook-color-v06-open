# momoBOOK 7 吋彩色機（V06 韌體）開放式改機指南 — Windows ＋ Magisk ＋ Readest

將 **momoBOOK 7 吋彩色電子書閱讀器**（主板 `Moaan EPD108_A06`，Rockchip RK3566 / Android 11，韌體 **`MOMO_EPD108_A06_T114_V06`**）在 **Windows** 環境下安裝 **Magisk v31.1 Root**、升級 **Cromite SystemWebView 153 ＋ 1.5GB ZRAM**，並打造成流暢好用的 **Readest / 電子紙開放式閱讀機** 的完整實作紀錄與工具腳本。

本專案基於 [LZ-cpu326/momobook-open](https://github.com/LZ-cpu326/momobook-open)（MIT 授權）延伸整理，完整記錄 **V06 韌體與 `_a` 開機槽實測**、Windows 與 **RKDevTool 實戰踩坑解法**，以及一鍵從官方來源下載全部工具與推薦開源 App 的自動化腳本 [`download_all.ps1`](./download_all.ps1)。

> ⚠️ **免責聲明**：改機會失去原廠保固，操作錯誤可能導致機器無法開機。本專案為實機紀錄而非保證成功的教學；**所有分區位址與開機槽請務必以自己機器讀出的資料為準，切勿照抄**。

---

## 一、實測機型與規格

| 項目 | 本次實測值 | 備註 |
| :--- | :--- | :--- |
| **裝置型號** | momoBOOK 7 吋彩色機（Kaleido 3） | 2GB RAM / 64GB ROM |
| **主板 / 晶片** | `Moaan EPD108_A06` / Rockchip `RK3566`（`arm64-v8a`） | 採用 A/B 雙系統分區 |
| **系統 / 韌體** | Android 11 / **`MOMO_EPD108_A06_T114_V06`**（`2026-10-27`） | 實測進工程模式依然可正常開啟 ADB |
| **本次開機槽** | **`_a`**（`boot_a` 位址 `0x00014000`，96 MiB） | ⚠️ 務必用 `getprop ro.boot.slot_suffix` 確認自己的槽位（可能是 `_a` 或 `_b`） |
| **系統屬性** | `ro.build.type=user`、`ro.crypto.state=unsupported` | 修補參數 `KEEPFORCEENCRYPT=false` |

---

## 二、專案結構與刻意不收錄的檔案

| 路徑 | 說明 |
| :--- | :--- |
| [`download_all.ps1`](./download_all.ps1) | Windows 一鍵下載腳本：自動從官方來源抓齊刷機工具、Loader 原料、Magisk、Cromite WebView 與推薦開源 App，核對 SHA-256 並自動產出無限制 RK3566 Loader |
| [`MOMBOOK_OPERATION_LOG.md`](./MOMBOOK_OPERATION_LOG.md) | 2026-12-21 本次實機完整操作紀錄：Loader、雙重備份、Magisk、Cromite、Aurora、HyRead、桌面、效能與按鍵修正 |
| [`SHA256SUMS.md`](./SHA256SUMS.md) | 所有官方下載檔案與 Loader 產出檔的預期 SHA-256 雜湊 |
| [`scripts/patch_usbplug.py`](./scripts/patch_usbplug.py) | 解除 Rockchip 官方 `rk356x_usbplug_v1.17.bin` 的 32MiB 讀取上限（僅修改 8 bytes，內建雜湊核對） |
| [`scripts/build_ldr.py`](./scripts/build_ldr.py) | 打包 RK3566 BootROM 可接受的 `LDR ` / NEWIDB 格式 Loader（只載入 RAM、不寫 eMMC） |
| [`magisk/bootstrap.rc`](./magisk/bootstrap.rc) | 寫入 boot ramdisk `overlay.d/` 的啟動腳本：解除 APK 安裝封鎖、清空原廠桌面鎖定、賦予 `adb shell` Root 權限 |
| [`module/momobook_open/`](./module/momobook_open/) | Magisk 模組：將原廠 Chromium 83 WebView 換成 Cromite 153，並開啟 1.5GB lz4 ZRAM |
| [`LICENSE`](./LICENSE) | MIT 授權條款（保留上游原作者版權聲明） |

**本 Repo 刻意不放的東西**：
- 任何原廠韌體、分區備份或 `boot.img` / `waveform.img`（有版權且綁定機台與版本，刷別人的 boot 會變磚）。
- 任何第三方閉源二進位或超過 GitHub 100MB 限制的大型 APK（一律改以 [`download_all.ps1`](./download_all.ps1) 從各官方來源下載並驗算 SHA-256）。
- 個人機器序號、MAC 位址等隱私資料。

---

## 三、三條保命原則

1. **只刷自己機器備份出、自己修補的 `boot` 映像。**
2. **A/B 雙槽一次只動目前正在使用的那一槽**，另一槽完全不動留作退路。
3. **備份務必匯出兩次、比對 SHA-256 完全一致才往下走**；寫回開機後立刻以 Root 回讀確認 SHA-256。

---

## 四、Windows 改機完整流程

### 步驟 0：一鍵準備工具、製作 Loader 與下載 App
在 Windows PowerShell 進入本專案資料夾執行：
```powershell
powershell -ExecutionPolicy Bypass -File .\download_all.ps1
```
*(若只要下載刷機核心工具與 Magisk/WebView，可加上 `-CoreOnly`。)*

執行完成後：
- 已自動下載並驗證所有工具、產出 `loader\rk356x_loader_nolimit_ldr.bin`（SHA-256：`9b392097...573c`）並整理好 `module\momobook_open\`。
- 請以**系統管理員身分**執行 `tools\DriverAssistant\DriverAssitant_v5.0\DriverInstall.exe` → 點 **「驱动安装」** 安裝 Rockchip 官方驅動。

### 步驟 1：進入工程模式、開啟 ADB 與讀取實機規格
1. 確保電量 60% 以上並保持 USB 充電。
2. 閱讀器「設定 → 系統重置」（會清除機內資料）。
3. 重開機停在歡迎畫面第一頁（**不要按開始**），依序點擊螢幕四角：**右上 → 左下 → 右下**，再重複一次 **右上 → 左下 → 右下**，進入 MMI 工廠測試模式。
4. 接上電腦本體 USB-A 孔，在 PowerShell 檢查連線與實機屬性：
   ```powershell
   $env:ADB_LIBUSB = '1'
   .\tools\platform-tools\adb.exe devices -l
   .\tools\platform-tools\adb.exe shell "getprop ro.fota.version; getprop ro.boot.slot_suffix; getprop ro.build.type; getprop ro.crypto.state; ls -l /dev/block/by-name"
   ```
   > 確認你自己的 `ro.boot.slot_suffix` 是 `_a` 還是 `_b`！以下以本機實測 **`_a` 槽（`boot_a`，位址 `0x00014000`）** 為例。

### 步驟 2：Maskrom 雙重備份（最重要的一步）
1. 讓機器進入 Loader 模式：
   ```powershell
   $env:ADB_LIBUSB = '1'
   .\tools\platform-tools\adb.exe reboot loader
   ```
2. 開啟 `tools\RKDevTool\RKDevTool_v3.37_for_window\RKDevTool.exe`，確認最下方顯示 **「发现一个LOADER设备」**。
3. 切到 **「高级功能」** 分頁 → 點 **「进入Maskrom」**（等下方變 **「发现一个MASKROM设备」**）。
4. 在 **「Boot」** 欄選 `loader\rk356x_loader_nolimit_ldr.bin` → 點 **「下载」**（只載入 RAM，等日誌顯示 **下载Boot成功**）。
5. 在 **「导出镜像」** 填入：
   - **起始扇区**：`0`
   - **扇区数**：**`475136`** ⚠️（十六進位 `0x74000` 的**十進位**值，詳見下方踩坑紀錄！）
   - 點 **「导出镜像」**，完成後將 `Output\ExportImage.img` 搬移存成 `backups\dump1.img`。
6. **不需重載 Loader，再點一次「导出镜像」** 存成 `backups\dump2.img`，比對兩份檔案大小（應精準為 `243,269,632 bytes` = 232 MiB）與 SHA-256 **完全一致**。
7. 依自己機器讀出的 GPT 分區表切出各分區保存（`waveform.img` 為螢幕專屬校正檔、`boot_a.img`、`boot_b.img`、`vbmeta_a/b`、`dtbo_a/b`、`misc` 等），並確認 `boot_a`/`boot_b` 開頭為 `ANDROID!`、`vbmeta_a/b` 為 `AVB0`。

### 步驟 3：在機器上用 Magisk 修補自己的 `boot` 並寫回
1. 在 RKDevTool「高级功能」點 **「重启设备」**（或長按電源鍵 15 秒）回到 Android 系統。
2. 從 `apks\Magisk-v31.1.apk` 解出 `assets\boot_patch.sh`、`assets\util_functions.sh` 與 `lib\arm64-v8a\` 的 `libmagiskboot.so`、`libmagiskinit.so`、`libmagisk.so`、`libinit-ld.so`（去掉 `lib` 與 `.so`），連同 `magisk\bootstrap.rc` 與自己的 `boot_a.img` 推至 `/data/local/tmp/magisk_patch/`（確保腳本為 Unix LF 換行）。
3. 在機器上執行修補（過程中 dtb 出現 3 次 `Failed to patch` 屬正常）：
   ```sh
   cd /data/local/tmp/magisk_patch
   chmod 755 magiskboot magiskinit magisk init-ld boot_patch.sh util_functions.sh
   BOOTMODE=true KEEPVERITY=true KEEPFORCEENCRYPT=false PATCHVBMETAFLAG=true PREINITDEVICE=cache \
     sh ./boot_patch.sh ./boot_a.img
   ./magiskboot unpack ./new-boot.img
   ./magiskboot cpio ramdisk.cpio "add 0644 overlay.d/bootstrap.rc bootstrap.rc"
   ./magiskboot repack ./new-boot.img ./boot_a_magisk.img
   ```
4. 確認解包後的 `kernel`、`dtb`、`second` 與原廠逐位元一致，僅 ramdisk 變動，再將 `boot_a_magisk.img` 拉回電腦並核對 SHA-256。
5. 切回 Loader → Maskrom 並載入無限制 Loader 後，切到 **「下载镜像」** 分頁：
   - **取消第 1 列（`Loader`）與全部其他列的勾選！**
   - 只勾選 **第 8 列（`Boot`）**：地址填 **`0x00014000`**（若你是 `_b` 槽則為 `0x00044000`）、路徑選 `boot_a_magisk.img`。
   - 勾選下方 **「强制按地址写」** → 再次核對後按 **「执行」**。寫完會自動重開機。

### 步驟 4：開機回讀驗證、停用 OTA 與安裝 WebView / ZRAM 模組
1. 開機後確認 `ro.build.type` 為 `userdebug`、`ro.launcher.package.name` 為空，並以 `/debug_ramdisk/su` 回讀 `/dev/block/by-name/boot_a` 與 `boot_b` 比對 SHA-256（確認 `boot_a` 吻合修補檔、`boot_b` 原封不動）。
2. 安裝 `Magisk-v31.1.apk`，並從 APK 補齊 `/data/adb/magisk/` 的執行檔與腳本（`chown -R 0:0`、`chmod -R 755`、`chcon -R u:object_r:system_file:s0`）。
3. **停用原廠 OTA**（避免自動更新換槽導致 Magisk 失效）：
   ```bash
   adb shell pm disable-user --user 0 com.abupdate.fota_demo_iot
   adb shell pm disable-user --user 0 android.rockchip.update.service
   ```
4. 將 `module\momobook_open\`（內含更名為 `webview.apk` 的 Cromite `arm64_SystemWebView.apk`、`.replace`、`service.sh`）推到 `/data/adb/modules/momobook_open`，設好權限與 SELinux context 後重開機。
5. 重開機後確認：
   - `adb shell dumpsys webviewupdate` 顯示 `Current WebView package: (com.android.webview, 153.0.8010.37)`
   - `adb shell su -c cat /proc/swaps` 顯示 `/dev/block/zram0` 約 `1,572,860 KB`（1.5GB）

---

## 五、Windows 實戰踩坑與解法總結

1. **ADB 顯示 `offline`**：安裝 Rockchip `DriverAssistant v5.0`、改插電腦本體其他 USB-A 孔，並在 PowerShell 加上 `$env:ADB_LIBUSB = '1'` 即可穩定連線。
2. **進入 Maskrom 逾時（裝置管理員顯示「未知的 USB 裝置 / 要求裝置描述元失敗」）**：拔線 → 長按電源鍵 15 秒強制重開機 → 換另一個 USB-A 孔重試即可。
3. **RKDevTool v3.37「导出镜像」十進位陷阱**：扇區數填 `74000` 會被當十進位（只讀出 36 MiB，還沒碰到 `boot_a`）；必須填換算後的十進位 **`475136`** 才會完整讀出 232 MiB（`0x74000` 扇區）。
4. **RKDevTool「下载镜像」報「创建IMAGE对象失败,停止执行！」**：第 1 列是 RKDevTool 保留給 `Loader` 專用的，**不要填在第 1 列**！務必先在「高级功能」載入特製 Loader，再到「下载镜像」取消第 1 列勾選、改用**第 8 列（`Boot`）**寫入。
5. **不需開啟 Magisk App 就授權第三方 App Root**：查詢該 App UID（`dumpsys package <pkg> | grep userId`），再用 Root 寫入 Magisk 資料庫：
   ```
   /debug_ramdisk/magisk --sqlite "REPLACE INTO policies (uid,policy,until,logging,notification) VALUES (<UID>,2,0,1,0);"
   ```

---

## 六、電子紙桌面與推薦 App 配置（免裝 GMS）

以下皆為官方 Release 或開源無廣告版本，已實測在 momoBOOK 彩色機（2GB RAM + 1.5GB ZRAM + WebView 153）上流暢運作：

| 類別 | App | 實測版本 | 推薦理由與設定技巧 |
| :--- | :--- | :--- | :--- |
| **極簡桌面** | [**E-Ink Launcher（咩版）**](https://github.com/zanjie1999/Eink-Launcher) | `v5.1` | 純白高對比零動畫，建議設為 **3×3（9 格）**；**內建「Lock Screen」一鍵休眠按鈕** |
| **電子書閱讀** | [**Readest**](https://github.com/readest/readest/releases) | `v0.12.26` (`arm64`) | 現代開源跨平台閱讀器；因採 Tauri v2 架構，**搭配升級後的 Cromite WebView 153 即可順暢運作不白屏** |
| **電子書閱讀** | [**Librera Reader (FOSS)**](https://github.com/foobnix/LibreraReader/releases) | `v10.2.36` (`mupdf-arm64`) | 開源無廣告，內建 Ink 墨水屏主題、實體翻頁鍵、支援 EPUB/PDF/DJVU/TXT |
| **電子書閱讀** | **Reasily** | 官方免費版 | 輕量順手的 EPUB3 閱讀器（可從 Google Play / 官方管道取得） |
| **有聲書** | [**Voice Audiobook Player**](https://github.com/PaulWoitaschek/Voice/releases) | `26.12.5` (`FOSS`) | 開源極簡、自動記憶章節與進度、睡眠定時器、超省電 |
| **音樂播放** | [**foobar2000 mobile**](https://www.foobar2000.org/apk) | `v2.26.4` (`arm64`) | 搭配 momoBOOK 藍牙 5.1 邊看書邊聽無損音樂 |
| **瀏覽器** | [**EinkBro**](https://github.com/plateaukao/einkbro/releases) | `v16.7.1` (`arm64`) | 專為電子紙打造的開源瀏覽器，支援音量/翻頁鍵翻頁 |
| **檔案管理** | [**Material Files**](https://github.com/zhanghai/MaterialFiles/releases) | `v1.7.5` | 開源檔案管理員，支援 FTP / SMB Wi-Fi 無線傳書 |
| **背景清理** | [**SuperFreezZ**](https://f-droid.org/packages/superfreeze.tool.android/) | `v1.1` | 開源工具，開啟 Root 模式可一鍵 `force-stop` 非系統背景程式且**完全不會隱藏桌面圖示** |

### 實用設定指令速查
- **設為預設桌面**：
  ```
  adb shell cmd package set-home-activity com.zyyme.einklauncher/cn.modificator.launcher.Launcher
  ```
- **直接啟用 E-Ink Launcher 內建的一鍵休眠按鈕**（省去手動進設定勾選）：
  ```
  adb shell dpm set-active-admin com.zyyme.einklauncher/cn.modificator.launcher.model.AdminReceiver
  ```
- **隱藏多餘的桌面內建圖示**：可在桌面設定隱藏，或編輯 `/data/data/com.zyyme.einklauncher/shared_prefs/launcherPropertyFile.xml` 的 `hideAppsKey`（例如加入 `E-ink_Launcher.WiFi`、`E-ink_Launcher.Clear`、`com.topjohnwu.magisk`）。
- **關於背景管理 App 選型**：曾實測 **Hail（雹）** 的「Root - 停用」模式，凍結時會把桌面圖示一併隱藏；若只希望一鍵清除背景佔用記憶體的 App 並保留全部桌面圖示，**SuperFreezZ（Root 模式）** 體驗更直覺。
- **原廠下拉控制中心與懸浮球**：系統原本的 `com.android.systemui`（冷暖前光燈、Wi-Fi、刷新模式）與原廠懸浮球（`com.moan.floatball`）皆完整保留，從螢幕最頂端邊緣下滑即可拉出。

---

## 七、還原方式

| 項目 | 還原方式 |
| :--- | :--- |
| **`boot` 分區** | 進 Maskrom 載入無限制 Loader，於 RKDevTool「下载镜像」第 8 列將備份的原廠 `boot_a.img` 寫回 `0x00014000`（`_b` 槽則寫回 `0x00044000`），勾選「强制按地址写」 |
| **原廠 OTA** | `adb shell pm enable com.abupdate.fota_demo_iot` 與 `android.rockchip.update.service` |
| **Magisk 模組** | 於 Magisk App 停用或刪除 `momobook_open` 模組後重開機 |
| **預設桌面** | 到原生「設定 → 應用程式 → 預設應用程式」改回原廠桌面 |

---

## 致謝與授權

- 核心方法與 MIT 腳本源自 [**LZ-cpu326/momobook-open**](https://github.com/LZ-cpu326/momobook-open)，以及前人 **kywk**〈momoBOOK 開放式改機〉、**巴哈姆特 jinly18**〈刷機筆記〉與 **MoaanInkPalmPlusRoot** 的研究成果。
- 本專案之腳本、設定檔與文件採 [MIT License](./LICENSE) 釋出；所有第三方工具與 App 皆依其原專案授權，由使用者透過官方連結自行下載。
- 本次 V06 實測與文件整理以人機協作方式完成。
