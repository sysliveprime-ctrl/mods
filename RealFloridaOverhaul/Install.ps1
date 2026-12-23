# Install.ps1 - Installs Real Florida Overhaul v2.7.0. Add -IncludeRadio for the experimental radio stations.
[CmdletBinding()]
param([string]$RunnerDir, [switch]$IncludeRadio)
$ErrorActionPreference = 'Stop'

function Find-ViseDir([string]$hint) {
    $candidates = @()
    if ($hint) { $candidates += $hint }
    $vodkaCfg = Join-Path $env:APPDATA 'app.skuza.vodka\launcher-config.json'
    if (Test-Path -LiteralPath $vodkaCfg) {
        try {
            $exe = (Get-Content -LiteralPath $vodkaCfg -Raw | ConvertFrom-Json).paths.larpExe
            if ($exe) { $candidates += (Split-Path -Parent $exe) }
        } catch {}
    }
    $candidates += (Join-Path $env:LOCALAPPDATA 'VODKA')
    foreach ($c in $candidates) {
        if (-not $c) { continue }
        foreach ($d in @($c, (Join-Path $c 'bin'))) {
            if (Test-Path -LiteralPath (Join-Path $d 'vise_core.dll')) {
                return (Resolve-Path -LiteralPath $d).Path
            }
        }
    }
    return $null
}

function Ensure-ViseTextStoreConfig([string]$viseDir) {
    $iniPath = Join-Path $viseDir 'vise.ini'
    $lines = New-Object System.Collections.Generic.List[string]
    if (Test-Path -LiteralPath $iniPath) { foreach ($ln in (Get-Content -LiteralPath $iniPath)) { [void]$lines.Add([string]$ln) } } else { [void]$lines.Add('[vise]') }
    $inVise = $false; $viseEnd = -1; $hasMax = $false; $hasKib = $false; $changed = $false
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $t = $lines[$i].Trim()
        if ($t -match '^\[(.+)\]$') {
            if ($inVise) { $viseEnd = $i; break }
            if ($Matches[1].ToLower() -eq 'vise') { $inVise = $true }
        } elseif ($inVise) {
            if ($t -match '^text_label_max_overrides\s*=\s*(\d+)') {
                $hasMax = $true
                if ([int]$Matches[1] -lt 1024) { $lines[$i] = 'text_label_max_overrides = 1024'; $changed = $true }
            } elseif ($t -match '^text_label_store_kib\s*=\s*(\d+)') {
                $hasKib = $true
                if ([int]$Matches[1] -lt 1024) { $lines[$i] = 'text_label_store_kib = 1024'; $changed = $true }
            }
        }
    }
    if (-not $inVise) {
        $lines.Insert(0, '[vise]'); $viseEnd = 1; $changed = $true
    } elseif ($viseEnd -lt 0) {
        $viseEnd = $lines.Count
    }
    if (-not $hasKib) { $lines.Insert($viseEnd, 'text_label_store_kib = 1024'); $changed = $true }
    if (-not $hasMax) { $lines.Insert($viseEnd, 'text_label_max_overrides = 1024'); $changed = $true }
    if ($changed) {
        [System.IO.File]::WriteAllLines($iniPath, $lines, (New-Object System.Text.UTF8Encoding($false)))
        Write-Host '  [OK] Configured vise.ini [vise]: text_label_max_overrides = 1024, text_label_store_kib = 1024 (+1,024 dedicated text slots!)' -ForegroundColor Cyan
    }
}

$target = Find-ViseDir $RunnerDir
if (-not $target) {
    $inputDir = Read-Host 'Enter your VISE / VODKA runner folder (the folder with vodka.exe and vise_core.dll)'
    $target = Find-ViseDir $inputDir
    if (-not $target) { throw 'Could not find vise_core.dll in that folder. Install VISE 0.9.5+ first.' }
}

Write-Host "Installing Real Florida Overhaul v2.7.0 into: $target" -ForegroundColor Cyan

# 1. Install Luau scripts, configs, 10-language modules
$scriptsSrc = Join-Path $PSScriptRoot 'bin\scripts'
$scriptsDst = Join-Path $target 'scripts'
$libDst     = Join-Path $scriptsDst 'lib'
New-Item -ItemType Directory -Force -Path $scriptsDst, $libDst | Out-Null

foreach ($s in @('real_south_florida.luau', 'real_apps_vi.luau', 'real_brands_vi.luau')) {
    Copy-Item -LiteralPath (Join-Path $scriptsSrc $s) -Destination (Join-Path $scriptsDst $s) -Force
}
foreach ($l in @('real_south_florida_places.luau', 'real_south_florida_i18n.luau', 'real_apps_vi_config.luau', 'real_apps_vi_i18n.luau', 'real_brands_vi_config.luau')) {
    Copy-Item -LiteralPath (Join-Path $scriptsSrc "lib\$l") -Destination (Join-Path $libDst $l) -Force
}

# Map pin pictures (E11EVEN, Club Space, Kaseya Center, Hard Rock Stadium)
$iconDst = Join-Path $scriptsDst 'real_south_florida_icons'
New-Item -ItemType Directory -Force -Path $iconDst | Out-Null
Copy-Item -Path (Join-Path $scriptsSrc 'real_south_florida_icons\*') -Destination $iconDst -Force

# Extra models and scripts. The main script goes last, so a running game never loads it before its parts are there.
$bigwModels = Join-Path $target 'mods\stream\addon'
New-Item -ItemType Directory -Force -Path (Join-Path $scriptsDst 'big_w'), $bigwModels | Out-Null
foreach ($old in @('big_w\patio_loop.wav', 'big_w\music\README.txt')) {
    $p = Join-Path $scriptsDst $old
    if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force }
}
Copy-Item -Path (Join-Path $PSScriptRoot 'bin\mods\stream\addon\bigw_*') -Destination $bigwModels -Force
Copy-Item -Path (Join-Path $PSScriptRoot 'bin\scripts\big_w\*') -Destination (Join-Path $scriptsDst 'big_w') -Recurse -Force
Copy-Item -Path (Join-Path $PSScriptRoot 'bin\scripts\lib\big_w_*.luau') -Destination $libDst -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'bin\scripts\the_big_w.luau') -Destination $scriptsDst -Force
Write-Host '  [OK] Installed the extra models and scripts' -ForegroundColor Green
if (-not (Test-Path -LiteralPath (Join-Path $target 'plugins\vise-vfs.asi'))) {
    Write-Host '  NOTE: plugins\vise-vfs.asi is missing, so custom models and road signs cannot load.' -ForegroundColor Yellow
}

# Road signs with real names (loaded by vise-vfs.asi from mods\stream)
$roadDst = Join-Path $target 'mods\stream\real-miami-roads'
if (Test-Path -LiteralPath $roadDst) { Remove-Item -LiteralPath $roadDst -Recurse -Force }
New-Item -ItemType Directory -Force -Path $roadDst | Out-Null
Copy-Item -Path (Join-Path $PSScriptRoot 'bin\mods\stream\real-miami-roads\*') -Destination $roadDst -Force
Write-Host "  [OK] Installed $(@(Get-ChildItem -LiteralPath $roadDst -File).Count) road sign models with real names" -ForegroundColor Green

# Restaurants, banks and stores with the real letters (same loader)
$storeDst = Join-Path $target 'mods\stream\real-miami-storefronts'
if (Test-Path -LiteralPath $storeDst) { Remove-Item -LiteralPath $storeDst -Recurse -Force }
New-Item -ItemType Directory -Force -Path $storeDst | Out-Null
Copy-Item -Path (Join-Path $PSScriptRoot 'bin\mods\stream\real-miami-storefronts\*') -Destination $storeDst -Force
# Gas stations and store signs with the real logos (same loader)
$stationDst = Join-Path $target 'mods\stream\real-miami-stations'
if (Test-Path -LiteralPath $stationDst) { Remove-Item -LiteralPath $stationDst -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stationDst | Out-Null
Copy-Item -Path (Join-Path $PSScriptRoot 'bin\mods\stream\real-miami-stations\*') -Destination $stationDst -Force
# Town welcome signs with the real names, and the Brightline engine (same loader)
foreach ($name in @('real-miami-towns', 'real-miami-train')) {
    $extraDst = Join-Path $target "mods\stream\$name"
    if (Test-Path -LiteralPath $extraDst) { Remove-Item -LiteralPath $extraDst -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $extraDst | Out-Null
    Copy-Item -Path (Join-Path $PSScriptRoot "bin\mods\stream\$name\*") -Destination $extraDst -Force
}
Write-Host "  [OK] Installed $(@(Get-ChildItem -LiteralPath $storeDst -File).Count) storefront and $(@(Get-ChildItem -LiteralPath $stationDst -File).Count) gas station models" -ForegroundColor Green
# Car bodies with real badges (loaded by vise-vfs.asi from mods\stream)
$carDst = Join-Path $target 'mods\stream\real-brands-cars'
if (Test-Path -LiteralPath $carDst) { Remove-Item -LiteralPath $carDst -Recurse -Force }
New-Item -ItemType Directory -Force -Path $carDst | Out-Null
Copy-Item -Path (Join-Path $PSScriptRoot 'bin\mods\stream\real-brands-cars\*') -Destination $carDst -Force
Write-Host "  [OK] Installed $(@(Get-ChildItem -LiteralPath $carDst -File).Count) car body files with real badges" -ForegroundColor Green
$viseInfo = Join-Path $target 'vise-bundle.json'
if (Test-Path -LiteralPath $viseInfo) {
    try {
        $viseVersion = [version]((Get-Content -LiteralPath $viseInfo -Raw | ConvertFrom-Json).version)
        if ($viseVersion -lt [version]'0.9.7') { Write-Host "  NOTE: your VISE is $viseVersion. Update it to 0.9.7 so the restaurant walls keep their paint colors." -ForegroundColor Yellow }
    } catch {}
}

# Real Miami Radio is off unless asked for: on game build 1.0.2.1 it can crash the game while loading.
$radioLive = Join-Path $scriptsDst 'real_miami_radio.luau'
if ($IncludeRadio) {
    $radioSrc = Join-Path $PSScriptRoot 'optional\real-miami-radio\scripts'
    Copy-Item -LiteralPath (Join-Path $radioSrc 'real_miami_radio.luau') -Destination $radioLive -Force
    Copy-Item -LiteralPath (Join-Path $radioSrc 'lib\real_miami_radio_config.luau') -Destination $libDst -Force
    $radioDst = Join-Path $scriptsDst 'real_miami_radio'
    New-Item -ItemType Directory -Force -Path (Join-Path $radioDst 'tiles') | Out-Null
    Copy-Item -Path (Join-Path $radioSrc 'real_miami_radio\tiles\*') -Destination (Join-Path $radioDst 'tiles') -Force
    foreach ($st in (Get-ChildItem -LiteralPath (Join-Path $radioSrc 'real_miami_radio\stations') -Directory)) {
        $dstSt = Join-Path $radioDst ("stations\" + $st.Name)
        New-Item -ItemType Directory -Force -Path $dstSt | Out-Null
        Copy-Item -Path (Join-Path $st.FullName '*') -Destination $dstSt -Force
    }
    & (Join-Path $PSScriptRoot 'optional\real-miami-radio\Sync-Radio-Tracks.ps1') -RunnerDir $target
    Write-Host '  [!] Real Miami Radio installed (experimental). If the game crashes while loading, run Install.bat again to turn it off.' -ForegroundColor Yellow
} elseif (Test-Path -LiteralPath $radioLive) {
    $off = Join-Path $scriptsDst '.disabled'
    New-Item -ItemType Directory -Force -Path $off | Out-Null
    Move-Item -LiteralPath $radioLive -Destination (Join-Path $off 'real_miami_radio.luau') -Force
    Write-Host '  [OK] Turned off Real Miami Radio, which can crash the game while loading. Your music files are untouched.' -ForegroundColor Yellow
}

# Clean up legacy picture_bind PNG folders (now delivered natively as .dgtex with 0 picture_bind slots!)
foreach ($oldDir in @('real_apps_vi_icons', 'real_south_florida_blips')) {
    $od = Join-Path $scriptsDst $oldDir
    if (Test-Path -LiteralPath $od) { Remove-Item -LiteralPath $od -Recurse -Force }
}
Write-Host "  [OK] Installed Real South Florida v1.10.1 (562 places, roads and stores, real logo map pins)" -ForegroundColor Green
Write-Host "  [OK] Installed Real Apps VI v1.5.2 (79 phone labels in 10 languages + 51 native .dgtex icons, in-app & wallpapers)" -ForegroundColor Green
Write-Host "  [OK] Installed Real Brands VI v1.8.3 (1,155 car, gun and clothing names, badges, ammo, jerseys and clothes)" -ForegroundColor Green

# 2. Install all 4 modular .dgtex packs 
$totalDgtex = 0
foreach ($pack in @('real-miami', 'real-brands', 'real-south-florida', 'real-apps')) {
    $src = Join-Path $PSScriptRoot "bin\mods\textures\$pack"
    $dst = Join-Path $target "mods\textures\$pack"
    if (Test-Path -LiteralPath $src) {
        if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Recurse -Force }
        New-Item -ItemType Directory -Force -Path $dst | Out-Null
        Copy-Item -Path (Join-Path $src '*') -Destination $dst -Recurse -Force
        $cnt = (Get-ChildItem -Path $dst -Recurse -Filter '*.dgtex').Count
        $totalDgtex += $cnt
        Write-Host "  [OK] Installed mods\textures\$pack ($cnt .dgtex)" -ForegroundColor Green
    }
}
Write-Host "  [OK] Total native .dgtex texture overrides installed: $totalDgtex" -ForegroundColor Cyan

# 3. Configure vise.ini for 1,024-slot dedicated VISE::_SET_TEXT_LABEL store
Ensure-ViseTextStoreConfig $target

# 4. Ensure vise-textures.asi can find data\ttdb on VODKA setups
$runnerTtdb = Join-Path $target 'data\ttdb'
$siblingTtdb = Join-Path (Split-Path -Parent $target) 'game\data\ttdb'
if (-not (Test-Path -LiteralPath $runnerTtdb) -and -not (Test-Path -LiteralPath $siblingTtdb)) {
    $gameDir = $null
    $vodkaCfg = Join-Path $env:APPDATA 'app.skuza.vodka\launcher-config.json'
    if (Test-Path -LiteralPath $vodkaCfg) {
        try { $gameDir = (Get-Content -LiteralPath $vodkaCfg -Raw | ConvertFrom-Json).paths.gameDir } catch {}
    }
    if (-not $gameDir -or -not (Test-Path -LiteralPath (Join-Path $gameDir 'data\ttdb'))) {
        $gameDir = Read-Host 'Enter your GTA VI game folder (the folder containing data\ttdb) so vise-textures.asi can hook it'
    }
    $gameTtdb = Join-Path $gameDir 'data\ttdb'
    if (Test-Path -LiteralPath $gameTtdb) {
        New-Item -ItemType Directory -Force -Path (Join-Path $target 'data') | Out-Null
        New-Item -ItemType Junction -Path $runnerTtdb -Target $gameTtdb | Out-Null
        Write-Host "  [OK] Linked $runnerTtdb -> $gameTtdb (zero-byte junction for vise-textures.asi)" -ForegroundColor Cyan
    }
}

# 5. Warn about conflicting legacy memory-patching ASIs
foreach ($legacy in @('mods\RealPlaces_BySFXenzo.asi', 'mods\RealBrands_BySFXenzo.asi')) {
    $lp = Join-Path $target $legacy
    if (Test-Path -LiteralPath $lp) {
        Write-Host ""
        Write-Host "NOTE: Legacy $legacy detected! Rename it to $legacy.disabled or remove it so it cannot conflict or crash." -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "Real Florida Overhaul v2.7.0 installed: 1,759 real names, $totalDgtex textures and 2,012 road sign models. Restart GTA VI to see everything." -ForegroundColor Green
