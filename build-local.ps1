# Valhalla Combat Reborn 1.0.2 - local build
# 在 "Developer PowerShell for VS 2022" 里运行：
#   powershell -ExecutionPolicy Bypass -File .\build-local.ps1
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot
$root = (Get-Location).Path

function Require-Tool([string]$name, [string]$hint) {
    if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
        Write-Host "[X] 找不到 $name - $hint" -ForegroundColor Red
        exit 1
    }
    Write-Host "[ok] $name"
}

Write-Host "== 检查工具链 ==" -ForegroundColor Cyan
Require-Tool "cl"    "请在 Developer PowerShell for VS 2022 中运行"
Require-Tool "cmake" "安装 CMake 或用 VS 自带的 CMake"
Require-Tool "ninja" "VS 自带 ninja 在 Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja"
Require-Tool "git"   "安装 Git for Windows"

$deps = Join-Path $root "deps"
New-Item -ItemType Directory -Force -Path $deps | Out-Null

Write-Host "== vcpkg ==" -ForegroundColor Cyan
if (-not $env:VCPKG_ROOT) {
    $vcpkg = Join-Path $deps "vcpkg"
    if (-not (Test-Path (Join-Path $vcpkg ".git"))) {
        git clone --filter=blob:none --no-checkout https://github.com/microsoft/vcpkg.git $vcpkg
        if ($LASTEXITCODE -ne 0) { exit 1 }
    }
    git -C $vcpkg checkout 9bdf622306cc71f2e605154578976af66c59af43
    if ($LASTEXITCODE -ne 0) { exit 1 }
    & (Join-Path $vcpkg "bootstrap-vcpkg.bat") -disableMetrics
    if ($LASTEXITCODE -ne 0) { exit 1 }
    $env:VCPKG_ROOT = $vcpkg
}
Write-Host "[ok] VCPKG_ROOT=$env:VCPKG_ROOT"

Write-Host "== CommonLibSSE-NG ==" -ForegroundColor Cyan
if (-not $env:CommonLibSSEPath_NG_New) {
    $clib = Join-Path $deps "clib"
    if (-not (Test-Path (Join-Path $clib ".git"))) {
        git clone https://github.com/CharmedBaryon/CommonLibSSE-NG.git $clib
        if ($LASTEXITCODE -ne 0) { exit 1 }
    }
    git -C $clib checkout b93280e832f263dbef44e44cbe2936622a02f91a
    if ($LASTEXITCODE -ne 0) { exit 1 }
    $env:CommonLibSSEPath_NG_New = $clib
}
Write-Host "[ok] CommonLibSSEPath_NG_New=$env:CommonLibSSEPath_NG_New"

Write-Host "== configure ==" -ForegroundColor Cyan
cmake --preset release -DCompiledPluginsPath="$root\compiled"
if ($LASTEXITCODE -ne 0) { Write-Host "[X] configure 失败，看上面输出" -ForegroundColor Red; exit 1 }

Write-Host "== build ==" -ForegroundColor Cyan
cmake --build build/release
if ($LASTEXITCODE -ne 0) { Write-Host "[X] build 失败，看上面输出" -ForegroundColor Red; exit 1 }

Write-Host "== 打包 ==" -ForegroundColor Cyan
$dll = Get-ChildItem -Path (Join-Path $root "compiled"), (Join-Path $root "build") -Recurse -Filter "ValhallaCombat.dll" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $dll) { Write-Host "[X] 没找到 ValhallaCombat.dll" -ForegroundColor Red; exit 1 }

$out = Join-Path $root "out"
Remove-Item $out -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path (Join-Path $out "SKSE\Plugins") | Out-Null
Copy-Item $dll.FullName (Join-Path $out "SKSE\Plugins\ValhallaCombat.dll")

$zipPath = Join-Path $root "ValhallaCombat-exec-fix.zip"
Compress-Archive -Path (Join-Path $out "*") -DestinationPath $zipPath -Force
Write-Host "[ok] $zipPath" -ForegroundColor Green
Write-Host "    zip 里只有 SKSE\Plugins\ValhallaCombat.dll，不覆盖你的 ini"
