param(
    [int]$Port = 8088,
    [string]$WebHostname = '127.0.0.1',
    [string]$FlutterPath = ''
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

if (-not $FlutterPath) {
    $flutterCommand = Get-Command flutter.bat -ErrorAction SilentlyContinue
    if (-not $flutterCommand) { $flutterCommand = Get-Command flutter -ErrorAction SilentlyContinue }
    if ($flutterCommand) { $FlutterPath = $flutterCommand.Source }
}
if (-not $FlutterPath -or -not (Test-Path -LiteralPath $FlutterPath)) {
    throw '找不到 Flutter。请先把 Flutter SDK 的 bin 目录加入 PATH，或传入 -FlutterPath <flutter.bat 的完整路径>。'
}

$occupied = Get-NetTCPConnection -State Listen -LocalPort $Port -ErrorAction SilentlyContinue
if ($occupied) {
    Write-Host "端口 $Port 已有服务在监听；直接打开 http://${WebHostname}:${Port} 即可。" -ForegroundColor Yellow
    exit 2
}

Write-Host "班刻 · 浏览器调试服务器" -ForegroundColor Green
Write-Host "打开：http://${WebHostname}:${Port}"
Write-Host '调试时桌面浏览器会把手机 App 放在居中画布里；缩小窗口到 640px 以下即可预览窄屏布局。'
Write-Host '按 Ctrl+C 停止。'
& $FlutterPath run -d web-server "--web-hostname=$WebHostname" "--web-port=$Port"
exit $LASTEXITCODE
