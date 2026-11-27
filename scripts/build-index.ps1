# 重建 index.json：校验 plugins/ 下所有插件包（签名/清单/哈希），再生成商店索引。
# 用法：
#   .\scripts\build-index.ps1
#   .\scripts\build-index.ps1 -BaseUrl http://127.0.0.1:8000   # 本地预览，不要提交
#   .\scripts\build-index.ps1 -Python "D:\Python311\python.exe"
[CmdletBinding()]
param(
    [string]$Python = '',
    [string]$BaseUrl = '',
    [string]$Name = ''
)

$ErrorActionPreference = 'Stop'
try {
    [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new()
} catch { }

$root = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $root

if (Test-Path -LiteralPath (Join-Path $root 'scripts\dev-env.ps1')) { . (Join-Path $root 'scripts\dev-env.ps1') }

function Resolve-Python {
    if ($Python) {
        if (Test-Path -LiteralPath $Python) { return $Python }
        throw "指定的 Python 不存在：$Python"
    }
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\Python\Python311\python.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\Python\Python312\python.exe')
    )
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) { return $candidate }
    }
    foreach ($name in @('python', 'python3')) {
        $command = Get-Command $name -ErrorAction SilentlyContinue
        if ($command) { return $command.Source }
    }
    throw '找不到 Python 3.11+。安装后重试，或用 -Python <路径> 指定。'
}

$config = @{}
$configPath = Join-Path $root 'store.properties'
if (-not (Test-Path -LiteralPath $configPath)) { throw "缺少 store.properties：$configPath" }
foreach ($line in Get-Content -LiteralPath $configPath -Encoding UTF8) {
    $trimmed = $line.Trim()
    if ($trimmed -eq '' -or $trimmed.StartsWith('#')) { continue }
    $separator = $trimmed.IndexOf('=')
    if ($separator -lt 1) { throw "store.properties 行格式错误：$line" }
    $config[$trimmed.Substring(0, $separator).Trim()] = $trimmed.Substring($separator + 1).Trim()
}
if ($Name) { $config['name'] = $Name }
if ($BaseUrl) { $config['base-url'] = $BaseUrl }

$storeName = $config['name']
$base = $config['base-url']
if (-not $storeName) { throw 'store.properties 缺少 name' }
if (-not $base) { throw 'store.properties 缺少 base-url' }
if ($base -match 'YOUR-NAME|example\.com|[<>]') {
    throw "store.properties 的 base-url 还是占位地址：$base`n改成你真实的站点地址（GitHub Pages 形如 https://<账号>.github.io/<仓库>）。"
}
if ($base -match '[?#]') { throw "base-url 不能包含查询串或片段：$base" }
if ($base.EndsWith('/')) { throw "base-url 不要带结尾斜杠：$base" }

$python = Resolve-Python
$tool = Join-Path $root 'tools\plugin_package.py'
if (-not (Test-Path -LiteralPath $tool)) { throw "缺少工具链：$tool" }

# 让 updatedAt 与提交时间绑定，重复构建同一提交得到同一索引。
try {
    $epoch = (& git -C $root log -1 --format=%ct 2>$null)
    if ($LASTEXITCODE -eq 0 -and $epoch) { $env:SOURCE_DATE_EPOCH = "$epoch".Trim() }
} catch { }

$zips = @(Get-ChildItem -LiteralPath (Join-Path $root 'plugins') -Filter '*.zip' -File -ErrorAction SilentlyContinue)
if ($zips.Count -eq 0) { Write-Host '提示：plugins/ 里还没有插件，将生成空商店索引。' -ForegroundColor Yellow }

Write-Host "校验并生成索引：$($zips.Count) 个插件包…"
& $python $tool index --dir (Join-Path $root 'plugins') --base-url $base --name $storeName --out (Join-Path $root 'index.json')
if ($LASTEXITCODE -ne 0) { throw '索引生成失败：上面的错误说明了哪个包不合格' }

$index = Get-Content -LiteralPath (Join-Path $root 'index.json') -Raw -Encoding UTF8 | ConvertFrom-Json
Write-Host ''
Write-Host "索引已更新：$($index.entries.Count) 个条目  ->  index.json" -ForegroundColor Green
Write-Host ''
Write-Host '在 ADHook 里添加来源：' -ForegroundColor Cyan
Write-Host "  $($base.TrimEnd('/'))/index.json"
Write-Host ''
Write-Host '提交时请把 index.json 与 plugins/ 一起提交（CI 会用同一份内容重新校验并部署）。'
