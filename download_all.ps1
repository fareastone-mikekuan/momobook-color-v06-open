<#
.SYNOPSIS
  一鍵從官方來源下載 momoBOOK 彩色機改機工具、Loader 原料與推薦開源/官方 App，並核對 SHA-256。

.USAGE
  # 下載全部工具 + 推薦 App，並自動產出無限制 RK3566 Loader
  powershell -ExecutionPolicy Bypass -File .\download_all.ps1

  # 僅下載刷機必備工具與核心（Magisk + Cromite WebView）
  powershell -ExecutionPolicy Bypass -File .\download_all.ps1 -CoreOnly
#>
param(
  [switch]$CoreOnly
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path

New-Item -ItemType Directory -Force -Path `
  "$Root\downloads", "$Root\tools", "$Root\loader", "$Root\apks", "$Root\backups" | Out-Null

function Get-AndVerify {
  param(
    [string]$Url,
    [string]$OutPath,
    [string]$ExpectedSha256 = ""
  )
  if (Test-Path $OutPath) {
    if ($ExpectedSha256) {
      $cur = (Get-FileHash -Algorithm SHA256 -Path $OutPath).Hash.ToLower()
      if ($cur -eq $ExpectedSha256.ToLower()) {
        Write-Host "[SKIP/OK] $(Split-Path -Leaf $OutPath)"
        return
      }
    }
  }
  Write-Host "[DL] $(Split-Path -Leaf $OutPath) ..."
  & curl.exe -fSL --retry 2 -o $OutPath $Url
  if ($LASTEXITCODE -ne 0) { throw "下載失敗：$Url" }
  $actual = (Get-FileHash -Algorithm SHA256 -Path $OutPath).Hash.ToLower()
  if ($ExpectedSha256 -and ($actual -ne $ExpectedSha256.ToLower())) {
    throw "SHA-256 不符！檔案：$OutPath`n預期：$ExpectedSha256`n實際：$actual"
  }
  Write-Host "[OK] $(Split-Path -Leaf $OutPath) ($actual)"
}

Write-Host "=== 1. 下載 Windows 工具與可攜版 Python ==="
Get-AndVerify `
  -Url "https://dl.google.com/android/repository/platform-tools-latest-windows.zip" `
  -OutPath "$Root\downloads\platform-tools-latest-windows.zip"

Get-AndVerify `
  -Url "https://dl.radxa.com/tools/windows/DriverAssitant_v5.0.zip" `
  -OutPath "$Root\downloads\DriverAssitant_v5.0.zip" `
  -ExpectedSha256 "30044d0a6a15f922963d13b8409120abef16783e456c73bceb8148bc30f806c3"

Get-AndVerify `
  -Url "https://dl.radxa.com/tools/windows/RKDevTool_Release_v3.37.zip" `
  -OutPath "$Root\downloads\RKDevTool_Release_v3.37.zip" `
  -ExpectedSha256 "ef2f2a8839602a0a7654f69dbf5a3af82c471e51c0d4fa0697e422992e04403d"

Get-AndVerify `
  -Url "https://www.python.org/ftp/python/3.12.8/python-3.12.8-embed-amd64.zip" `
  -OutPath "$Root\downloads\python-3.12.8-embed-amd64.zip"

Write-Host "`n=== 2. 下載 RK3566 Loader 官方原料並產出無限制 Loader ==="
Get-AndVerify `
  -Url "https://github.com/rockchip-linux/rkbin/raw/3e288fe814e059dd06833495f845cab04ac20a5c/bin/rk35/rk3566_ddr_1056MHz_v1.26.bin" `
  -OutPath "$Root\loader\rk3566_ddr_1056MHz_v1.26.bin" `
  -ExpectedSha256 "9966c21aadf00737ccecc2fad6fe3c902ff26956433029f70dfd759d4f60616a"

Get-AndVerify `
  -Url "https://github.com/rockchip-linux/rkbin/raw/3e288fe814e059dd06833495f845cab04ac20a5c/bin/rk35/rk356x_usbplug_v1.17.bin" `
  -OutPath "$Root\loader\rk356x_usbplug_v1.17.bin" `
  -ExpectedSha256 "4038b7857b840f539760decc0daf1601b8ff61cc17798101e93b11128a7f333e"

Get-AndVerify `
  -Url "https://github.com/radxa/rkbin/raw/220af00f0c52952ab493442c1463bcccfb3c5718/bin/rk35/rk356x_spl_loader_v1.25.114.bin" `
  -OutPath "$Root\loader\rk356x_spl_loader_v1.25.114.bin" `
  -ExpectedSha256 "d7db6f39d0b0dd2b5d12e3944d670b2e8ad7ba42029b249f03d9c8ff71bf9bba"

Expand-Archive -Path "$Root\downloads\platform-tools-latest-windows.zip" -DestinationPath "$Root\tools" -Force
Expand-Archive -Path "$Root\downloads\DriverAssitant_v5.0.zip"           -DestinationPath "$Root\tools\DriverAssistant" -Force
Expand-Archive -Path "$Root\downloads\RKDevTool_Release_v3.37.zip"       -DestinationPath "$Root\tools\RKDevTool" -Force
Expand-Archive -Path "$Root\downloads\python-3.12.8-embed-amd64.zip"     -DestinationPath "$Root\tools\python" -Force

$py = "$Root\tools\python\python.exe"
& $py "$Root\scripts\patch_usbplug.py" "$Root\loader\rk356x_usbplug_v1.17.bin" "$Root\loader\rk356x_usbplug_v1.17_nolimit.bin"
if ($LASTEXITCODE -ne 0) { throw "patch_usbplug.py 失敗" }

& $py "$Root\scripts\build_ldr.py" `
  "$Root\loader\rk356x_spl_loader_v1.25.114.bin" `
  "$Root\loader\rk3566_ddr_1056MHz_v1.26.bin" `
  "$Root\loader\rk356x_usbplug_v1.17_nolimit.bin" `
  "$Root\loader\rk356x_loader_nolimit_ldr.bin"
if ($LASTEXITCODE -ne 0) { throw "build_ldr.py 失敗" }

$ldrHash = (Get-FileHash -Algorithm SHA256 -Path "$Root\loader\rk356x_loader_nolimit_ldr.bin").Hash.ToLower()
if ($ldrHash -ne "9b3920976b8f73afaa441ef1ff11da97edfdedd681026a5bcef3412c96ef573c") {
  throw "產出的 Loader SHA-256 不符：$ldrHash"
}
Write-Host "[OK] 無限制 RK3566 Loader 已就緒：$Root\loader\rk356x_loader_nolimit_ldr.bin"

Write-Host "`n=== 3. 下載核心 APK（Magisk v31.1 + Cromite SystemWebView v153） ==="
Get-AndVerify `
  -Url "https://github.com/topjohnwu/Magisk/releases/download/v31.1/Magisk-v31.1.apk" `
  -OutPath "$Root\apks\Magisk-v31.1.apk" `
  -ExpectedSha256 "89cefac0a318afa39fb3880c45c87b036c05bc1ebf02a7a715b7f8d7c26ac6e7"

Get-AndVerify `
  -Url "https://github.com/uazo/cromite/releases/download/v153.0.8010.37-11507ac1061b5ea227806f5e84db5a57df6ccf6a/arm64_SystemWebView.apk" `
  -OutPath "$Root\apks\arm64_SystemWebView.apk" `
  -ExpectedSha256 "dcb233a86d58ca922f8aa08dd4216c9158450866286d727a1358e502e935baa3"

Copy-Item "$Root\apks\arm64_SystemWebView.apk" "$Root\module\momobook_open\system\product\app\webview\webview.apk" -Force

if (-not $CoreOnly) {
  Write-Host "`n=== 4. 下載推薦電子紙 App（全部官方 / 開源來源） ==="
  $apps = @(
    @{ Url="https://github.com/zanjie1999/Eink-Launcher/releases/download/5.1/app-release.apk"; Out="Eink-Launcher-5.1.apk"; Sha="94d82934cdcca7730126b7f46441fa77184b5b23745b61b4de194c064a812825" },
    @{ Url="https://github.com/readest/readest/releases/download/v0.12.26/Readest_0.12.26_arm64.apk"; Out="Readest_0.12.26_arm64.apk"; Sha="0f96183468d4704b4598e71e1d51944c6baf027b822669da89b38f7f788dc458" },
    @{ Url="https://github.com/foobnix/LibreraReader/releases/download/10.2.36/Librera.Fdroid-10.2.36-mupdf-arm64.apk"; Out="Librera.Fdroid-10.2.36-mupdf-arm64.apk"; Sha="205299e6f3e2358a47f8519df10bc8ea691cf960d94bb005a07503647b6058ed" },
    @{ Url="https://github.com/PaulWoitaschek/Voice/releases/download/26.12.5-5449966/voice-foss-release.apk"; Out="Voice-26.12.5-5449966-voice-foss-release.apk"; Sha="1140fe901646213368b718b05c41a11cbee8a93917f094ec5d9014a5afc29919" },
    @{ Url="https://www.foobar2000.org/downloads/foobar2000-mobile-v2.26.4-arm64.apk"; Out="foobar2000-mobile-v2.26.4-arm64.apk"; Sha="a21ff993ea20159bee8967b2f4f05ef01f56fe4bc4dc1895b3271720276808fb" },
    @{ Url="https://github.com/plateaukao/einkbro/releases/download/v16.7.1/app-arm64-v8a-release.apk"; Out="EinkBro-v16.7.1-arm64-v8a.apk"; Sha="95f75e7d77004ff63d1dc6d02fbd889a0fb4e5a3ccd5accdb19fb5138feda1fc" },
    @{ Url="https://github.com/zhanghai/MaterialFiles/releases/download/v1.7.5/app-release-fdroid.apk"; Out="MaterialFiles-v1.7.5.apk"; Sha="2fe900bf43d725b655008d438f5ca46d0da0f301e3784403b5b96c3fc2df6e8a" },
    @{ Url="https://f-droid.org/repo/superfreeze.tool.android_1001.apk"; Out="SuperFreezZ-1.1.apk"; Sha="09abdca43d35df17040901e3bca6d6f97cb4a90c76845d01c7ab9ab08f44d152" }
  )
  foreach ($a in $apps) {
    Get-AndVerify -Url $a.Url -OutPath "$Root\apks\$($a.Out)" -ExpectedSha256 $a.Sha
  }
}

Write-Host "`n全部下載與驗證完成！請以系統管理員身分執行 tools\DriverAssistant 內的 DriverInstall.exe 後開始備份與刷機。"
