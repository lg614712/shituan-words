# 拾光词屿 一键构建脚本
# 依赖：Windows + .NET Framework 4.x（系统自带 csc.exe）；联网下载 WebView2 SDK
# 用法：右键「使用 PowerShell 运行」，或在 PowerShell 中执行 .\build.ps1

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$root = Split-Path -Parent $PSScriptRoot        # 项目根目录（src 的上一级）
$src = $PSScriptRoot
$work = Join-Path $env:TEMP 'sgcy_build'
New-Item -ItemType Directory -Force -Path $work | Out-Null

$csc = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) { throw "找不到 .NET Framework 编译器：$csc" }

# 1. 取 WebView2 SDK
Write-Host '[1/4] 获取 WebView2 SDK ...'
$idx = Invoke-RestMethod 'https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/index.json'
$ver = ($idx.versions | Where-Object { $_ -notmatch '-' } | Select-Object -Last 1)
$pkgDir = Join-Path $work 'pkg'
if (-not (Test-Path (Join-Path $pkgDir 'lib\net462\Microsoft.Web.WebView2.Core.dll'))) {
    $nupkg = Join-Path $work 'wv2.nupkg'
    Invoke-WebRequest "https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/$ver/microsoft.web.webview2.$ver.nupkg" -OutFile $nupkg -UseBasicParsing
    Expand-Archive -LiteralPath $nupkg -DestinationPath $pkgDir -Force
}
Write-Host "      版本 $ver"

# 2. 生成图标
Write-Host '[2/4] 生成图标 ...'
& (Join-Path $src 'make_icon.ps1')
$ico = Join-Path $env:TEMP 'wv2\app.ico'
if (-not (Test-Path $ico)) { throw '图标生成失败' }

# 3. 编译
Write-Host '[3/4] 编译 exe ...'
$html = Join-Path $root '拾光词屿.html'
$out = Join-Path $root '拾光词屿.exe'
$native = Join-Path $pkgDir 'runtimes\win-x64\native\WebView2Loader.dll'
$coreDll = Join-Path $pkgDir 'lib\net462\Microsoft.Web.WebView2.Core.dll'
$wfDll = Join-Path $pkgDir 'lib\net462\Microsoft.Web.WebView2.WinForms.dll'

$args = @(
    '/nologo', '/target:winexe', '/platform:x64', '/optimize+',
    "/out:$out",
    "/win32icon:$ico",
    "/resource:$html,app.html",
    "/resource:$native,WebView2Loader.dll",
    "/resource:$coreDll,Microsoft.Web.WebView2.Core.dll",
    "/resource:$wfDll,Microsoft.Web.WebView2.WinForms.dll",
    "/r:$coreDll", "/r:$wfDll",
    '/r:System.Windows.Forms.dll', '/r:System.Drawing.dll',
    (Join-Path $src 'Main.cs')
)
& $csc @args
if ($LASTEXITCODE -ne 0) { throw "编译失败，退出码 $LASTEXITCODE" }

# 4. 完成
Write-Host '[4/4] 完成'
$f = Get-Item $out
Write-Host ("      {0}  {1:N2} MB" -f $f.FullName, ($f.Length / 1MB))