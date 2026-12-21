# momoBOOK 改機完整操作紀錄（2026-12-21）

> 本檔記錄本次實機做過的全部主要操作，供另一台 momoBOOK 重做時對照。
> 另一台機器不可直接沿用本機的 `boot_a.img`、`boot_b.img`、`waveform.img`、`boot_a_magisk.img` 或雜湊值。
> 每台機器都要重新讀 GPT、確認開機槽位、重新備份並核對 SHA-256。

## 1. 本機識別與安全基準

- 裝置：momoBOOK 7 吋彩色機，RK3566 / Android 11
- 目前開機槽位：`_a`
- 目前 `boot_a` 位址：`0x14000`
- 目前 `boot_b` 位址：`0x44000`
- 目前 `ro.build.type`：`userdebug`
- 目前 `ro.launcher.package.name`：空
- 目前桌面：`com.zyyme.einklauncher`
- 目前原廠 Reader：`com.moan.momoeinkreader`，保留不停用

本次未使用 `rkdevtool-cli`；專案內只有 RKDevTool GUI：

```text
tools\RKDevTool\RKDevTool_v3.37_for_window\RKDevTool.exe
```

## 2. Loader 與完整備份

### 2.1 產生無限制 Loader

在 `loader\` 執行：

```powershell
..\tools\python\python ..\scripts\patch_usbplug.py rk356x_usbplug_v1.17.bin rk356x_usbplug_v1.17_nolimit.bin
..\tools\python\python ..\scripts\build_ldr.py rk356x_spl_loader_v1.25.114.bin rk3566_ddr_1056MHz_v1.26.bin rk356x_usbplug_v1.17_nolimit.bin rk356x_loader_nolimit_ldr.bin
```

驗證結果：

- `rk356x_usbplug_v1.17_nolimit.bin` SHA-256：
  `56d59b1cb32129a0f2516a4a6e04fa7baa7a108673bbfcd15e732a56e1031053`
- `rk356x_loader_nolimit_ldr.bin` SHA-256：
  `9b3920976b8f73afaa441ef1ff11da97edfdedd681026a5bcef3412c96ef573c`

### 2.2 Maskrom 完整備份

在 RKDevTool「高级功能」→「导出镜像」：

```text
起始扇区：0
扇区数：475136
```

原本匯出兩份：

```text
dump1.img
dump2.img
```

本機原始結果：

- 大小：`243269632` bytes
- SHA-256：
  `E3B8753298BAC141ADE93FC808397548D88D7756EBD86B9DD70F12B61C89F919`
- `dump1.img` 與 `dump2.img` 完全一致

專案整理時，`dump2.img` 與從 `dump1.img` 切出的各分區映像未保留。
目前只保留完整映像：

```text
backups\dump1.img
```

此檔已從 `C:\Users\kuanchiacheng\Downloads\dump1.img` 複製到專案根目錄，
大小與 SHA-256 與原始完整備份一致：

```text
243269632 bytes
E3B8753298BAC141ADE93FC808397548D88D7756EBD86B9DD70F12B61C89F919
```

### 2.3 本機 GPT 分區

本機實際解析到的主要分區：

| 分區 | 起始扇區 | 扇區數 | 大小 |
| --- | ---: | ---: | ---: |
| `waveform` | `0x8000` | 4096 | 2 MiB |
| `misc` | `0xD000` | 8192 | 4 MiB |
| `dtbo_a` | `0xF000` | 8192 | 4 MiB |
| `dtbo_b` | `0x11000` | 8192 | 4 MiB |
| `vbmeta_a` | `0x13000` | 2048 | 1 MiB |
| `vbmeta_b` | `0x13800` | 2048 | 1 MiB |
| `boot_a` | `0x14000` | 196608 | 96 MiB |
| `boot_b` | `0x44000` | 196608 | 96 MiB |

原本切出的檔案與開頭驗證：

- `boot_a.img`：`ANDROID!`
- `boot_b.img`：`ANDROID!`
- `vbmeta_a.img`：`AVB0`
- `vbmeta_b.img`：`AVB0`
- `dtbo_a.img`、`dtbo_b.img`、`misc.img`、`waveform.img`

本機主要分區 SHA-256：

```text
boot_a.img   97C2408429024CAC55AE70165574E1793632D536DC1EDE2A28FB106B133A249D
boot_b.img   A73D653741FF8D56816307651CABB729D59AF69BE4FDB246F37FA99351DA6D5F
vbmeta_a.img 76FF77959F2451EE3838DE5B2D90A0E21017345CAC4F7CE56C9DA7A630EDC752
vbmeta_b.img 76FF77959F2451EE3838DE5B2D90A0E21017345CAC4F7CE56C9DA7A630EDC752
```

> 上面 `vbmeta` 雜湊與分區位址只適用本機；另一台必須重新解析。
> 目前專案只保留 `dump1.img`，若需要切出分區，請從此完整映像重新解析 GPT。

## 3. Magisk v31.1 修補與 Root

### 3.1 修補 `boot_a`

從 `apks\Magisk-v31.1.apk` 解出：

- `assets\boot_patch.sh`
- `assets\util_functions.sh`
- `lib\arm64-v8a\libmagiskboot.so`
- `lib\arm64-v8a\libmagiskinit.so`
- `lib\arm64-v8a\libmagisk.so`
- `lib\arm64-v8a\libinit-ld.so`

四個 `.so` 去掉 `lib` 與 `.so`，分別重新命名為：

```text
magiskboot
magiskinit
magisk
init-ld
```

在 Android 端執行：

```sh
cd /data/local/tmp/magisk_patch
chmod 755 magiskboot magiskinit magisk init-ld boot_patch.sh util_functions.sh
BOOTMODE=true KEEPVERITY=true KEEPFORCEENCRYPT=false PATCHVBMETAFLAG=true PREINITDEVICE=cache \
  sh ./boot_patch.sh ./boot_a.img
./magiskboot unpack ./new-boot.img
./magiskboot cpio ramdisk.cpio "add 0644 overlay.d/bootstrap.rc bootstrap.rc"
./magiskboot repack ./new-boot.img ./boot_a_magisk.img
```

三次 `Failed to patch` 是本機 DTB 的預期提示。

驗證：

- `kernel`、`dtb`、`second` 與原廠逐位元相同
- `bootstrap.rc` 已加入 ramdisk
- `boot_a_magisk.img` 大小：`100663296` bytes
- `boot_a_magisk.img` SHA-256：
  `90481627FEEA5B24FD8A83235F1FB367190C45AC4193693FC21EFD4725DA24F0`

寫入 `_a` 的地址：

```text
0x00014000
```

開機後 Root 回讀：

```text
boot_a 90481627FEEA5B24FD8A83235F1FB367190C45AC4193693FC21EFD4725DA24F0
boot_b A73D653741FF8D56816307651CABB729D59AF69BE4FDB246F37FA99351DA6D5F
```

確認 `boot_a` 與修補檔一致，`boot_b` 未變。

### 3.2 補齊 Magisk App 執行環境

首次 Magisk App 顯示「需要修復執行環境」。Android 沒有 DNS，無法自行下載修復包。

從官方 Magisk v31.1 `app-debug.apk` 解出 ARM64：

- `libbusybox.so` → `busybox`
- `libmagiskpolicy.so` → `magiskpolicy`
- `libbootctl.so` → `bootctl`

複製到 `/data/adb/magisk`，並執行：

```sh
chown -R 0:0 /data/adb/magisk
chmod -R 755 /data/adb/magisk
chcon -R u:object_r:system_file:s0 /data/adb/magisk
```

最終 Magisk 版本：

```text
31.1:MAGISK:R (31100)
```

## 4. OTA、Cromite WebView 與 ZRAM

停用原廠 OTA：

```sh
pm disable-user --user 0 com.abupdate.fota_demo_iot
pm disable-user --user 0 android.rockchip.update.service
```

安裝 Magisk App 後，將 `module\momobook_open\` 複製到：

```text
/data/adb/modules/momobook_open
```

模組內包含：

- `module.prop`
- `service.sh`
- `system/product/app/webview/.replace`
- `system/product/app/webview/webview.apk`

重開機後驗證：

```text
WebView package: com.android.webview
Version: 153.0.8010.37
ZRAM: /dev/block/zram0 1572860 KB
```

## 5. Aurora Store 與 HyRead

### 5.1 Aurora Store

安裝檔：

```text
AuroraStore-4.8.6.apk
```

SHA-256：

```text
2D8AF441C4C6BA638BD549C281DC8BEA04BD8AE8389C916BFB11A92FB7E75045
```

本機套件／UID：

```text
com.aurora.store
UID 10109
```

已完成：

- 匿名登入
- 安裝器權限
- Root 授權表：
  `policy=2`
- Aurora 設定 → 安裝 → `Root 安裝方式`

### 5.2 HyRead

Aurora 搜尋並安裝：

```text
com.hyread.reader.v3
Version: 3.2.5
Version code: 202612021
UID: 10110
```

已確認完整分割：

```text
base.apk
split_config.arm64_v8a.apk
split_config.xhdpi.apk
split_config.zh.apk
```

已允許媒體存取，HyRead 正常進入「書櫃」。

## 6. E-Ink Launcher 桌面切換

安裝：

```text
Eink-Launcher-5.1.apk
SHA-256 94D82934CDCCA7730126B7F46441FA77184B5B23745B61B4DE194C064A812825
```

本機套件／UID：

```text
com.zyyme.einklauncher
UID 10111
```

切換時使用同一條 ADB 指令：

```sh
pm disable-user --user 0 com.softwinner.einklaunchrecent
pm enable com.zyyme.einklauncher
```

保留原廠：

```text
com.moan.momoeinkreader
```

已確認目前 HOME Activity：

```text
com.zyyme.einklauncher/cn.modificator.launcher.Launcher
```

桌面可看到 Aurora、HyRead、Magisk、momoBOOK Reader、Lock Screen 等圖示。

## 7. HyRead 效能與閃退修正

完整編譯：

```sh
cmd package compile -m speed -f com.hyread.reader.v3
```

結果：

```text
Success
```

停用的預載套件：

```text
com.android.printspooler
com.android.traceur
com.android.dynsystem
com.android.managedprovisioning
com.android.providers.calendar
com.android.localtransport
com.android.se
```

繪本閃退修正：

```sh
echo "_ --disable-features=PartitionAllocDanglingPtr" > /data/local/tmp/webview-command-line
am set-debug-app --persistent com.hyread.reader.v3
```

已確認 HyRead 為 persistent debug app，重新開啟後正常。

## 8. HyRead 翻頁修正

### 8.1 先前的分頁設定

本機目前書籍的設定：

```text
enablePagination=true
```

原設定備份：

```text
/data/local/tmp/EPUB_SETTING_526926.xml.orig
```

### 8.2 音量鍵實際問題

抓到實體按鍵事件：

```text
KEY_VOLUMEDOWN DOWN
KEY_VOLUMEDOWN UP
```

硬體只有一次 `DOWN`＋一次 `UP`，不是按鍵重複。

HyRead 內建設定原為：

```text
volumeToTurnPage=true
```

曾暫時改為：

```text
volumeToTurnPage=false
```

備份：

```text
/data/local/tmp/USER_EPUB_SETTING.xml.orig
```

### 8.3 曾安裝 momotune 按鍵監聽（後已還原）

來源：

```text
momobook-tune\keys\gpio-keys.kl
momobook-tune\keys\momotune-keys.sh
```

安裝位置：

```text
/data/system/devices/keylayout/gpio-keys.kl
/data/adb/service.d/momotune-keys.sh
```

`gpio-keys.kl` 將 114／115 改成 F11／F12，避免系統直接調音量。

曾重新綁定 `gpio-keys` 驅動，`dumpsys input` 顯示：

```text
KeyLayoutFile: /data/system/devices/keylayout/gpio-keys.kl
```

暫時測試方向：

```text
音量下＝上一頁
音量上＝下一頁
```

每次按鍵只觸發一次右／左邊緊貼邊界的點擊，曾確認「按一次只翻一頁」。

> 這套方案會把 Android 看到的音量鍵改成 F11／F12，會讓原廠的長按功能收不到音量鍵。
> 因此後來已移除 `momotune-keys.sh` 與自訂 `gpio-keys.kl`，並重新綁定驅動。

### 8.4 還原底層按鍵映射

已刪除：

```text
/data/adb/service.d/momotune-keys.sh
/data/system/devices/keylayout/gpio-keys.kl
```

重新綁定 `gpio-keys` 後，`dumpsys input` 已恢復為：

```text
KeyLayoutFile: /system/usr/keylayout/Generic.kl
```

已重新開啟 HyRead 的內建音量翻頁：

```text
volumeToTurnPage=true
```

目前不再有 `getevent` 按鍵監聽程序，Android 的原廠長按功能可以再次收到音量鍵。

## 9. 還原方式

### 9.1 還原 HyRead 音量鍵

```sh
rm -f /data/system/devices/keylayout/gpio-keys.kl
rm -f /data/adb/service.d/momotune-keys.sh
```

若要恢復原本的 HyRead 內建音量翻頁設定，使用：

```sh
cat /data/local/tmp/USER_EPUB_SETTING.xml.orig > \
  /data/user/0/com.hyread.reader.v3/shared_prefs/USER_EPUB_SETTING.xml
```

再重開機，或重新綁定 `gpio-keys` 驅動。

### 9.2 還原 HyRead 分頁設定

```sh
cat /data/local/tmp/EPUB_SETTING_526926.xml.orig > \
  /data/user/0/com.hyread.reader.v3/shared_prefs/EPUB_SETTING_526926.xml
```

### 9.3 還原繪本閃退修正

```sh
am clear-debug-app
rm -f /data/local/tmp/webview-command-line
```

### 9.4 還原預載套件

```sh
pm enable com.android.printspooler
pm enable com.android.traceur
pm enable com.android.dynsystem
pm enable com.android.managedprovisioning
pm enable com.android.providers.calendar
pm enable com.android.localtransport
pm enable com.android.se
```

### 9.5 還原桌面

若要回到原先桌面：

```sh
pm disable-user --user 0 com.zyyme.einklauncher
pm enable com.softwinner.einklaunchrecent
```

原廠 `com.moan.momoeinkreader` 不要停用。

## 10. 另一台機器重做時的硬性規則

1. 不要複製本機的 `boot_a.img`、`boot_b.img`、`waveform.img` 或 `boot_a_magisk.img`。
2. 每台機器先用自己的完整備份解析 GPT。
3. 先確認 `ro.boot.slot_suffix`，只修目前使用的槽位。
4. 先完成兩份完整備份，大小與 SHA-256 完全一致後才寫入。
5. 每台機器的 `boot_a`／`boot_b`／`waveform` 雜湊都不同。
6. 切桌面時，停用舊桌面與啟用新桌面必須放在同一條 ADB 指令。
7. Aurora／HyRead 的 UID 會因機器與安裝順序而變；重新取得 UID，不要照抄 `10109`／`10110`。
8. HyRead 更新後要重新執行完整編譯；若繪本又閃退，重新套用 9.3 的修正。
9. 不要同時使用自訂 `gpio-keys.kl` 與原廠長按功能；自訂 keylayout 會攔走音量鍵。
