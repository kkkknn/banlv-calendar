param(
    [string]$PhoneIp = '',
    [int]$Port = 0,
    [string]$ApkPath = '',
    [string]$AdbPath = '',
    [switch]$NoLaunch
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

if (-not $ApkPath) {
    $projectRoot = Split-Path -Parent $PSScriptRoot
    $candidates = @(
        (Join-Path $projectRoot 'dist\banlv-1.0.0-arm64-debug.apk'),
        (Join-Path $projectRoot 'build\app\outputs\flutter-apk\app-debug.apk')
    )
    $ApkPath = $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
if (-not $ApkPath -or -not (Test-Path -LiteralPath $ApkPath)) {
    throw '未找到 APK。请先运行 flutter build apk --debug --target-platform android-arm64，或传入 -ApkPath。'
}
if (-not $PhoneIp) {
    throw '请传入手机当前 Wi-Fi IP：-PhoneIp <IP>。可在手机「无线调试」页面查看地址和端口。'
}
if (-not $AdbPath) {
    $adbCommand = Get-Command adb -ErrorAction SilentlyContinue
    if ($adbCommand) { $AdbPath = $adbCommand.Source }
}
if (-not $AdbPath -or -not (Test-Path -LiteralPath $AdbPath)) {
    throw '找不到 adb。请把 Android SDK platform-tools 加入 PATH，或传入 -AdbPath <adb 的完整路径>。'
}

$apk = (Resolve-Path -LiteralPath $ApkPath).Path
$package = 'com.banlv.kcalendar'
$activity = 'com.banlv.kcalendar/.MainActivity'
$escapedIp = [regex]::Escape($PhoneIp)

Write-Host '› 刷新无线调试 mDNS 服务…'
& $AdbPath start-server | Out-Null
& $AdbPath mdns check | Out-Null
$services = @(& $AdbPath mdns services 2>&1)
$matches = @($services | Where-Object {
        $_ -match '_adb-tls-connect\._tcp' -and $_ -match $escapedIp
    })

if ($Port -gt 0) {
    # 兜底：部分路由器会屏蔽组播，这时可以传入手机无线调试页面本次显示的端口。
    $serial = "${PhoneIp}:${Port}"
    Write-Host "› 使用本次提供的端口：$serial"
} else {
    if ($matches.Count -eq 0) {
        Write-Host '✗ 当前没有发现该手机的无线调试服务。' -ForegroundColor Yellow
        Write-Host '请在手机上：保持与电脑同一 Wi-Fi → 开发者选项 → 打开「无线调试」→ 保持解锁并停留在无线调试页面。'
        Write-Host '如果路由器屏蔽了 mDNS，可查看无线调试页面上的端口，并使用 -Port <5位端口号> 传入本次端口。'
        & $AdbPath devices -l
        exit 2
    }

    # adb mdns 的输出形如：adb-xxxx _adb-tls-connect._tcp 192.168.1.63:41501
    $service = $matches[-1]
    $portMatch = [regex]::Match($service, "${escapedIp}:(\d+)")
    if (-not $portMatch.Success) { $portMatch = [regex]::Match($service, ':(\d+)\s*$') }
    if (-not $portMatch.Success) {
        throw "已发现服务但无法解析端口：$service"
    }
    $serial = "${PhoneIp}:$($portMatch.Groups[1].Value)"
    Write-Host "› 通过 mDNS 发现本次端口：$serial"
}

$connectOutput = @(& $AdbPath connect $serial 2>&1)
$connectOutput | ForEach-Object { Write-Host "  $_" }
if ($LASTEXITCODE -ne 0 -or ($connectOutput -join ' ') -notmatch 'connected to|already connected') {
    throw "连接 $serial 失败。请确认手机仍停留在无线调试页面，然后重试。"
}

$deviceLine = @(& $AdbPath devices -l | Where-Object { $_ -match '^\S+\s+device\b' -and $_ -match [regex]::Escape($serial) })
if ($deviceLine.Count -eq 0) {
    Write-Host '✗ ADB 尚未处于 device 状态。' -ForegroundColor Yellow
    & $AdbPath devices -l
    Write-Host '如手机出现「允许无线调试」提示，请勾选始终允许并确认。'
    exit 3
}

$model = (& $AdbPath -s $serial shell getprop ro.product.model).Trim()
$sdk = (& $AdbPath -s $serial shell getprop ro.build.version.sdk).Trim()
Write-Host "› 已连接：$model · Android SDK $sdk"

Write-Host "› 安装 $([IO.Path]::GetFileName($apk))（保留应用数据）…"
$output = @(& $AdbPath -s $serial install -r -t --user 0 $apk 2>&1)
$output | ForEach-Object { Write-Host "  $_" }
if ($LASTEXITCODE -ne 0 -or ($output -join "`n") -notmatch 'Success') {
    throw '安装失败，请查看上方 adb 输出。'
}

$version = & $AdbPath -s $serial shell dumpsys package $package | Select-String -Pattern 'versionName=' | Select-Object -First 1
if ($version) { Write-Host "  $($version.Line.Trim())" }

if (-not $NoLaunch) {
    Write-Host '› 启动班刻…'
    & $AdbPath -s $serial shell am start -W -n $activity | Out-Null
}
Write-Host "✓ 已安装并启动（$serial）。" -ForegroundColor Green
Write-Host "  查看日志：& '$AdbPath' -s $serial logcat -v brief"
