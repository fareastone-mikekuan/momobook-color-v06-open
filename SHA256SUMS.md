# 預期的 SHA-256 校驗碼

所有第三方二進位與 APK 均由官方來源下載（本 repo 不轉散布第三方二進位或韌體）。下載後請先核對雜湊值，若不符請勿使用。執行 [`download_all.ps1`](./download_all.ps1) 時會自動進行比對。

## 1. RK3566 Loader 原料與產出

| 檔案 | 來源 | SHA-256 |
| :--- | :--- | :--- |
| `rk3566_ddr_1056MHz_v1.26.bin` | [rockchip-linux/rkbin @ 3e288fe](https://github.com/rockchip-linux/rkbin/raw/3e288fe814e059dd06833495f845cab04ac20a5c/bin/rk35/rk3566_ddr_1056MHz_v1.26.bin) | `9966c21aadf00737ccecc2fad6fe3c902ff26956433029f70dfd759d4f60616a` |
| `rk356x_usbplug_v1.17.bin` | [rockchip-linux/rkbin @ 3e288fe](https://github.com/rockchip-linux/rkbin/raw/3e288fe814e059dd06833495f845cab04ac20a5c/bin/rk35/rk356x_usbplug_v1.17.bin) | `4038b7857b840f539760decc0daf1601b8ff61cc17798101e93b11128a7f333e` |
| `rk356x_spl_loader_v1.25.114.bin` | [radxa/rkbin @ 220af00](https://github.com/radxa/rkbin/raw/220af00f0c52952ab493442c1463bcccfb3c5718/bin/rk35/rk356x_spl_loader_v1.25.114.bin)（只當 LDR 模板） | `d7db6f39d0b0dd2b5d12e3944d670b2e8ad7ba42029b249f03d9c8ff71bf9bba` |
| `→ rk356x_usbplug_v1.17_nolimit.bin` | `scripts/patch_usbplug.py` 產出 | `56d59b1cb32129a0f2516a4a6e04fa7baa7a108673bbfcd15e732a56e1031053` |
| `→ rk356x_loader_nolimit_ldr.bin` | `scripts/build_ldr.py` 產出（實際備份與刷寫用） | `9b3920976b8f73afaa441ef1ff11da97edfdedd681026a5bcef3412c96ef573c` |

## 2. Windows 刷機工具

| 檔案 | 來源 | SHA-256 |
| :--- | :--- | :--- |
| `DriverAssitant_v5.0.zip` | [dl.radxa.com](https://dl.radxa.com/tools/windows/DriverAssitant_v5.0.zip) | `30044d0a6a15f922963d13b8409120abef16783e456c73bceb8148bc30f806c3` |
| `RKDevTool_Release_v3.37.zip` | [dl.radxa.com](https://dl.radxa.com/tools/windows/RKDevTool_Release_v3.37.zip) | `ef2f2a8839602a0a7654f69dbf5a3af82c471e51c0d4fa0697e422992e04403d` |

## 3. 核心改機與推薦 App（官方／開源版本）

| 檔案 | 版本與官方來源 | SHA-256 |
| :--- | :--- | :--- |
| `Magisk-v31.1.apk` | [topjohnwu/Magisk v31.1](https://github.com/topjohnwu/Magisk/releases/tag/v31.1) | `89cefac0a318afa39fb3880c45c87b036c05bc1ebf02a7a715b7f8d7c26ac6e7` |
| `arm64_SystemWebView.apk` | [Cromite v153.0.8010.37](https://github.com/uazo/cromite/releases/tag/v153.0.8010.37-11507ac1061b5ea227806f5e84db5a57df6ccf6a) | `dcb233a86d58ca922f8aa08dd4216c9158450866286d727a1358e502e935baa3` |
| `Eink-Launcher-5.1.apk` | [zanjie1999/Eink-Launcher 5.1](https://github.com/zanjie1999/Eink-Launcher/releases/tag/5.1) | `94d82934cdcca7730126b7f46441fa77184b5b23745b61b4de194c064a812825` |
| `Readest_0.12.26_arm64.apk` | [readest/readest v0.12.26](https://github.com/readest/readest/releases/tag/v0.12.26) | `0f96183468d4704b4598e71e1d51944c6baf027b822669da89b38f7f788dc458` |
| `Librera.Fdroid-10.2.36-mupdf-arm64.apk` | [foobnix/LibreraReader 10.2.36](https://github.com/foobnix/LibreraReader/releases/tag/10.2.36) | `205299e6f3e2358a47f8519df10bc8ea691cf960d94bb005a07503647b6058ed` |
| `Voice-26.12.5-5449966-voice-foss-release.apk` | [PaulWoitaschek/Voice 26.12.5](https://github.com/PaulWoitaschek/Voice/releases/tag/26.12.5-5449966) | `1140fe901646213368b718b05c41a11cbee8a93917f094ec5d9014a5afc29919` |
| `foobar2000-mobile-v2.26.4-arm64.apk` | [foobar2000.org 官方 APK](https://www.foobar2000.org/apk) | `a21ff993ea20159bee8967b2f4f05ef01f56fe4bc4dc1895b3271720276808fb` |
| `EinkBro-v16.7.1-arm64-v8a.apk` | [plateaukao/einkbro v16.7.1](https://github.com/plateaukao/einkbro/releases/tag/v16.7.1) | `95f75e7d77004ff63d1dc6d02fbd889a0fb4e5a3ccd5accdb19fb5138feda1fc` |
| `MaterialFiles-v1.7.5.apk` | [zhanghai/MaterialFiles v1.7.5](https://github.com/zhanghai/MaterialFiles/releases/tag/v1.7.5) | `2fe900bf43d725b655008d438f5ca46d0da0f301e3784403b5b96c3fc2df6e8a` |
| `SuperFreezZ-1.1.apk` | [F-Droid SuperFreezZ 1.1](https://f-droid.org/packages/superfreeze.tool.android/) | `09abdca43d35df17040901e3bca6d6f97cb4a90c76845d01c7ab9ab08f44d152` |
| `AuroraStore-4.8.5.apk`（選用） | [auroraoss.com](https://auroraoss.com/downloads/AuroraStore/Release/AuroraStore-4.8.5.apk) | `8de3fee45516ceff15564606adc63e1032c9460c49521aa0c2fee9065d0424a1` |

> 各機台的 `boot_a.img`、`boot_b.img` 與 `waveform.img` 雜湊值皆不同，請以**自己機器雙重備份比對一致**的值為準。
