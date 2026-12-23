param([string]$Folder, [ValidateSet('ru','en')][string]$Language)
$ErrorActionPreference = 'Stop'
function Localize([string]$English, [string]$Russian) {
    if ($Language -eq 'ru' -or (!$Language -and $PSUICulture -like 'ru*')) { return $Russian }
    return $English
}

function Select-Language {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.Application]::EnableVisualStyles()
    $form = New-Object System.Windows.Forms.Form
    try {
        $form.Text = 'Yandaxi Taxi'
        $form.StartPosition = 'CenterScreen'
        $form.FormBorderStyle = 'FixedDialog'
        $form.MaximizeBox = $form.MinimizeBox = $false
        $form.AutoSize = $true
        $form.AutoSizeMode = 'GrowAndShrink'
        $form.Padding = 16
        $form.Font = [Drawing.SystemFonts]::MessageBoxFont
        $panel = New-Object System.Windows.Forms.TableLayoutPanel
        $panel.AutoSize = $true
        $panel.ColumnCount = 2
        foreach ($column in 1,2) {
            [void]$panel.ColumnStyles.Add([Windows.Forms.ColumnStyle]::new('Percent', 50))
        }
        $form.Controls.Add($panel)
        $label = New-Object System.Windows.Forms.Label
        $label.Text = 'Выберите язык / Choose a language'
        $label.AutoSize = $true
        $label.Anchor = 'None'
        $label.Padding = 8
        $panel.Controls.Add($label, 0, 0)
        $panel.SetColumnSpan($label, 2)
        foreach ($code in 'ru','en') {
            $button = New-Object System.Windows.Forms.Button
            $button.Text = if ($code -eq 'ru') { 'Русский' } else { 'English' }
            $button.DialogResult = if ($code -eq 'ru') { 'Yes' } else { 'No' }
            $button.AutoSize = $true
            $button.Padding = [Windows.Forms.Padding]::new(12, 4, 12, 4)
            $button.Dock = 'Fill'
            $panel.Controls.Add($button)
        }
        switch ($form.ShowDialog()) {
            'Yes' { return 'ru' }
            'No'  { return 'en' }
        }
    } finally { $form.Dispose() }
}

# Work byte-for-byte, including BOM and non-ASCII comments in UTF-8 or legacy INI files.
function Enable-Overlay([string]$Content) {
    if ($Content.Contains([char]0)) {
        throw (Localize 'Use a UTF-8 vise.ini file.' 'Сохраните vise.ini в UTF-8.')
    }
    $newline = if ($Content.Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = $Content -split '\r?\n'
    $section = -1
    $key = -1
    $inside = $false
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i] -replace '^\xEF\xBB\xBF', ''
        if ($line -match '^\s*\[([^\]]+)\]') {
            $inside = $Matches[1].Trim() -eq 'vise'
            if ($inside) { $section = $i }
        } elseif ($inside -and $line -match '^\s*enable_overlay\s*=') {
            $key = $i
        }
    }
    if ($key -ge 0) {
        $lines[$key] = $lines[$key] -replace '^(\s*enable_overlay\s*=\s*)[^;#\s]*', '$1true'
    } elseif ($section -ge 0) {
        $lines[$section] += $newline + 'enable_overlay = true'
    } else {
        return $Content + $newline + '[vise]' + $newline + 'enable_overlay = true' + $newline
    }
    return $lines -join $newline
}

if (!$Language) {
    $choice = Select-Language
    if (!$choice) { exit 0 }
    $Language = $choice
}
if (!$Folder) {
    Add-Type -AssemblyName System.Windows.Forms
    $picker = New-Object System.Windows.Forms.OpenFileDialog
    $picker.Title = Localize 'Select vodka.exe to install Yandaxi Taxi and enable the VISE overlay' 'Выберите vodka.exe для установки Yandaxi Taxi и включения оверлея VISE'
    $picker.Filter = 'VODKA|vodka.exe'
    if ($picker.ShowDialog() -ne 'OK') { exit 0 }
    $Folder = [IO.Path]::GetDirectoryName($picker.FileName)
}
$Folder = (Get-Item -LiteralPath $Folder).FullName
if (Get-Process -Name vodka -ErrorAction SilentlyContinue) {
    throw (Localize 'Close the game and run Install.cmd again.' 'Закройте игру и снова запустите Install.cmd.')
}
foreach ($name in 'vodka.exe','vise.ini','vise_core.dll','plugins/vise-luau.asi') {
    if (![IO.File]::Exists((Join-Path $Folder $name))) {
        throw (Localize "Missing $name. Check the folder and install VISE with Luau. See INSTALL.txt." "Нет файла $name. Проверьте папку и установите VISE с Luau. См. INSTALL.txt.")
    }
}

# tools/release.py supplies only the packaged mod paths. Never copy a whole user folder.
$files = @(
    'plugins/yandaxi-locale.asi'
    'scripts/lib/yandaxi_atlas.luau'
    'scripts/lib/yandaxi_city.luau'
    'scripts/lib/yandaxi_controls.luau'
    'scripts/lib/yandaxi_dispatch.luau'
    'scripts/lib/yandaxi_display.luau'
    'scripts/lib/yandaxi_game.luau'
    'scripts/lib/yandaxi_models.luau'
    'scripts/lib/yandaxi_passenger.luau'
    'scripts/lib/yandaxi_payments.luau'
    'scripts/lib/yandaxi_phone.luau'
    'scripts/lib/yandaxi_places.luau'
    'scripts/lib/yandaxi_profile.luau'
    'scripts/lib/yandaxi_quality.luau'
    'scripts/lib/yandaxi_ride.luau'
    'scripts/lib/yandaxi_routes.luau'
    'scripts/lib/yandaxi_ui.luau'
    'scripts/lib/yandaxi_vehicle.luau'
    'scripts/media/yandaxi/OFL.txt'
    'scripts/media/yandaxi/Ober-LICENSE.txt'
    'scripts/media/yandaxi/VISE-LICENSE.txt'
    'scripts/media/yandaxi/accept.png'
    'scripts/media/yandaxi/atlas_city_en.png'
    'scripts/media/yandaxi/atlas_city_ru.png'
    'scripts/media/yandaxi/atlas_driver_en.png'
    'scripts/media/yandaxi/atlas_driver_ru.png'
    'scripts/media/yandaxi/atlas_en1.png'
    'scripts/media/yandaxi/atlas_en2.png'
    'scripts/media/yandaxi/atlas_ru1.png'
    'scripts/media/yandaxi/atlas_ru2.png'
    'scripts/media/yandaxi/atlas_trip.png'
    'scripts/media/yandaxi/dev_en.png'
    'scripts/media/yandaxi/dev_ru.png'
    'scripts/media/yandaxi/digits.png'
    'scripts/media/yandaxi/e04_new.png'
    'scripts/media/yandaxi/e04_profile.png'
    'scripts/media/yandaxi/e04_rating.png'
    'scripts/media/yandaxi/e04_star.png'
    'scripts/media/yandaxi/e04_unrated.png'
    'scripts/media/yandaxi/en/accept.png'
    'scripts/media/yandaxi/en/digits.png'
    'scripts/media/yandaxi/en/e04_new.png'
    'scripts/media/yandaxi/en/e04_profile.png'
    'scripts/media/yandaxi/en/e04_rating.png'
    'scripts/media/yandaxi/en/e04_unrated.png'
    'scripts/media/yandaxi/en/kb_offer.png'
    'scripts/media/yandaxi/en/kb_receipt.png'
    'scripts/media/yandaxi/en/kb_trip.png'
    'scripts/media/yandaxi/en/online.png'
    'scripts/media/yandaxi/en/ps_offer.png'
    'scripts/media/yandaxi/en/ps_receipt.png'
    'scripts/media/yandaxi/en/ps_trip.png'
    'scripts/media/yandaxi/en/r_ab.png'
    'scripts/media/yandaxi/en/r_bill.png'
    'scripts/media/yandaxi/en/r_board.png'
    'scripts/media/yandaxi/en/r_damage.png'
    'scripts/media/yandaxi/en/r_damage_speed.png'
    'scripts/media/yandaxi/en/r_damage_turn.png'
    'scripts/media/yandaxi/en/r_drive.png'
    'scripts/media/yandaxi/en/r_inside.png'
    'scripts/media/yandaxi/en/r_offer.png'
    'scripts/media/yandaxi/en/r_pickup.png'
    'scripts/media/yandaxi/en/r_rates.png'
    'scripts/media/yandaxi/en/r_row.png'
    'scripts/media/yandaxi/en/r_speed.png'
    'scripts/media/yandaxi/en/r_turn.png'
    'scripts/media/yandaxi/en/r_zone_board.png'
    'scripts/media/yandaxi/en/r_zone_drive.png'
    'scripts/media/yandaxi/en/r_zone_exit.png'
    'scripts/media/yandaxi/en/r_zone_full.png'
    'scripts/media/yandaxi/en/r_zone_move.png'
    'scripts/media/yandaxi/en/r_zone_pickup.png'
    'scripts/media/yandaxi/en/r_zone_searching.png'
    'scripts/media/yandaxi/en/r_zone_stop.png'
    'scripts/media/yandaxi/en/reaction_damage.png'
    'scripts/media/yandaxi/en/reaction_speed.png'
    'scripts/media/yandaxi/en/reaction_stop.png'
    'scripts/media/yandaxi/en/reaction_turn.png'
    'scripts/media/yandaxi/en/state_bank.png'
    'scripts/media/yandaxi/en/state_blocked.png'
    'scripts/media/yandaxi/en/state_cancel.png'
    'scripts/media/yandaxi/en/state_checking.png'
    'scripts/media/yandaxi/en/state_damage.png'
    'scripts/media/yandaxi/en/state_driver.png'
    'scripts/media/yandaxi/en/state_expired.png'
    'scripts/media/yandaxi/en/state_full.png'
    'scripts/media/yandaxi/en/state_lost.png'
    'scripts/media/yandaxi/en/state_mission.png'
    'scripts/media/yandaxi/en/state_money.png'
    'scripts/media/yandaxi/en/state_offline.png'
    'scripts/media/yandaxi/en/state_road.png'
    'scripts/media/yandaxi/en/state_skipped.png'
    'scripts/media/yandaxi/en/state_unknown.png'
    'scripts/media/yandaxi/en/state_vehicle.png'
    'scripts/media/yandaxi/en/state_wallet.png'
    'scripts/media/yandaxi/en/state_wanted.png'
    'scripts/media/yandaxi/en/v2_board.png'
    'scripts/media/yandaxi/en/v2_cancelled.png'
    'scripts/media/yandaxi/en/v2_comfort.png'
    'scripts/media/yandaxi/en/v2_confirm.png'
    'scripts/media/yandaxi/en/v2_eco.png'
    'scripts/media/yandaxi/en/v2_economy.png'
    'scripts/media/yandaxi/en/v2_empty.png'
    'scripts/media/yandaxi/en/v2_exit.png'
    'scripts/media/yandaxi/en/v2_home.png'
    'scripts/media/yandaxi/en/v2_income.png'
    'scripts/media/yandaxi/en/v2_kb_again.png'
    'scripts/media/yandaxi/en/v2_kb_back.png'
    'scripts/media/yandaxi/en/v2_kb_confirm.png'
    'scripts/media/yandaxi/en/v2_kb_home.png'
    'scripts/media/yandaxi/en/v2_kb_income.png'
    'scripts/media/yandaxi/en/v2_kb_profile.png'
    'scripts/media/yandaxi/en/v2_kb_search.png'
    'scripts/media/yandaxi/en/v2_kb_trip.png'
    'scripts/media/yandaxi/en/v2_move.png'
    'scripts/media/yandaxi/en/v2_ps_again.png'
    'scripts/media/yandaxi/en/v2_ps_back.png'
    'scripts/media/yandaxi/en/v2_ps_confirm.png'
    'scripts/media/yandaxi/en/v2_ps_home.png'
    'scripts/media/yandaxi/en/v2_ps_income.png'
    'scripts/media/yandaxi/en/v2_ps_profile.png'
    'scripts/media/yandaxi/en/v2_ps_search.png'
    'scripts/media/yandaxi/en/v2_ps_trip.png'
    'scripts/media/yandaxi/en/v2_search.png'
    'scripts/media/yandaxi/en/v2_waiting.png'
    'scripts/media/yandaxi/en/v2_xbox_again.png'
    'scripts/media/yandaxi/en/v2_xbox_back.png'
    'scripts/media/yandaxi/en/v2_xbox_confirm.png'
    'scripts/media/yandaxi/en/v2_xbox_home.png'
    'scripts/media/yandaxi/en/v2_xbox_income.png'
    'scripts/media/yandaxi/en/v2_xbox_profile.png'
    'scripts/media/yandaxi/en/v2_xbox_search.png'
    'scripts/media/yandaxi/en/v2_xbox_trip.png'
    'scripts/media/yandaxi/en/xbox_offer.png'
    'scripts/media/yandaxi/en/xbox_receipt.png'
    'scripts/media/yandaxi/en/xbox_trip.png'
    'scripts/media/yandaxi/icon.png'
    'scripts/media/yandaxi/kb_offer.png'
    'scripts/media/yandaxi/kb_receipt.png'
    'scripts/media/yandaxi/kb_trip.png'
    'scripts/media/yandaxi/online.png'
    'scripts/media/yandaxi/order.wav'
    'scripts/media/yandaxi/pixel.png'
    'scripts/media/yandaxi/ps_offer.png'
    'scripts/media/yandaxi/ps_receipt.png'
    'scripts/media/yandaxi/ps_trip.png'
    'scripts/media/yandaxi/r_ab.png'
    'scripts/media/yandaxi/r_bill.png'
    'scripts/media/yandaxi/r_board.png'
    'scripts/media/yandaxi/r_damage.png'
    'scripts/media/yandaxi/r_damage_speed.png'
    'scripts/media/yandaxi/r_damage_turn.png'
    'scripts/media/yandaxi/r_drive.png'
    'scripts/media/yandaxi/r_inside.png'
    'scripts/media/yandaxi/r_offer.png'
    'scripts/media/yandaxi/r_pickup.png'
    'scripts/media/yandaxi/r_places.png'
    'scripts/media/yandaxi/r_rates.png'
    'scripts/media/yandaxi/r_row.png'
    'scripts/media/yandaxi/r_speed.png'
    'scripts/media/yandaxi/r_turn.png'
    'scripts/media/yandaxi/r_zone_board.png'
    'scripts/media/yandaxi/r_zone_drive.png'
    'scripts/media/yandaxi/r_zone_exit.png'
    'scripts/media/yandaxi/r_zone_full.png'
    'scripts/media/yandaxi/r_zone_move.png'
    'scripts/media/yandaxi/r_zone_pickup.png'
    'scripts/media/yandaxi/r_zone_searching.png'
    'scripts/media/yandaxi/r_zone_stop.png'
    'scripts/media/yandaxi/reaction_damage.png'
    'scripts/media/yandaxi/reaction_speed.png'
    'scripts/media/yandaxi/reaction_stop.png'
    'scripts/media/yandaxi/reaction_turn.png'
    'scripts/media/yandaxi/state_bank.png'
    'scripts/media/yandaxi/state_blocked.png'
    'scripts/media/yandaxi/state_cancel.png'
    'scripts/media/yandaxi/state_checking.png'
    'scripts/media/yandaxi/state_damage.png'
    'scripts/media/yandaxi/state_driver.png'
    'scripts/media/yandaxi/state_expired.png'
    'scripts/media/yandaxi/state_full.png'
    'scripts/media/yandaxi/state_lost.png'
    'scripts/media/yandaxi/state_mission.png'
    'scripts/media/yandaxi/state_money.png'
    'scripts/media/yandaxi/state_offline.png'
    'scripts/media/yandaxi/state_road.png'
    'scripts/media/yandaxi/state_skipped.png'
    'scripts/media/yandaxi/state_unknown.png'
    'scripts/media/yandaxi/state_vehicle.png'
    'scripts/media/yandaxi/state_wallet.png'
    'scripts/media/yandaxi/state_wanted.png'
    'scripts/media/yandaxi/v2_board.png'
    'scripts/media/yandaxi/v2_cancelled.png'
    'scripts/media/yandaxi/v2_comfort.png'
    'scripts/media/yandaxi/v2_confirm.png'
    'scripts/media/yandaxi/v2_eco.png'
    'scripts/media/yandaxi/v2_economy.png'
    'scripts/media/yandaxi/v2_empty.png'
    'scripts/media/yandaxi/v2_exit.png'
    'scripts/media/yandaxi/v2_home.png'
    'scripts/media/yandaxi/v2_income.png'
    'scripts/media/yandaxi/v2_kb_again.png'
    'scripts/media/yandaxi/v2_kb_back.png'
    'scripts/media/yandaxi/v2_kb_confirm.png'
    'scripts/media/yandaxi/v2_kb_home.png'
    'scripts/media/yandaxi/v2_kb_income.png'
    'scripts/media/yandaxi/v2_kb_profile.png'
    'scripts/media/yandaxi/v2_kb_search.png'
    'scripts/media/yandaxi/v2_kb_trip.png'
    'scripts/media/yandaxi/v2_move.png'
    'scripts/media/yandaxi/v2_off.png'
    'scripts/media/yandaxi/v2_on.png'
    'scripts/media/yandaxi/v2_ps_again.png'
    'scripts/media/yandaxi/v2_ps_back.png'
    'scripts/media/yandaxi/v2_ps_confirm.png'
    'scripts/media/yandaxi/v2_ps_home.png'
    'scripts/media/yandaxi/v2_ps_income.png'
    'scripts/media/yandaxi/v2_ps_profile.png'
    'scripts/media/yandaxi/v2_ps_search.png'
    'scripts/media/yandaxi/v2_ps_trip.png'
    'scripts/media/yandaxi/v2_search.png'
    'scripts/media/yandaxi/v2_waiting.png'
    'scripts/media/yandaxi/v2_xbox_again.png'
    'scripts/media/yandaxi/v2_xbox_back.png'
    'scripts/media/yandaxi/v2_xbox_confirm.png'
    'scripts/media/yandaxi/v2_xbox_home.png'
    'scripts/media/yandaxi/v2_xbox_income.png'
    'scripts/media/yandaxi/v2_xbox_profile.png'
    'scripts/media/yandaxi/v2_xbox_search.png'
    'scripts/media/yandaxi/v2_xbox_trip.png'
    'scripts/media/yandaxi/xbox_offer.png'
    'scripts/media/yandaxi/xbox_receipt.png'
    'scripts/media/yandaxi/xbox_trip.png'
    'scripts/yandaxi.luau'
)
if (!$files.Count) { throw 'Run Install.cmd from the extracted Yandaxi Taxi release ZIP.' }
# Refuse redirected subdirectories before changing anything in the selected folder.
$checked = @{}
$preference = 'plugins/yandaxi-locale.ini'
foreach ($name in ($files + 'vise.ini' + $preference)) {
    $path = $Folder
    foreach ($part in $name.Split('/')) {
        $path = Join-Path $path $part
        if (!$checked.ContainsKey($path)) {
            if ((Test-Path -LiteralPath $path) -and
                ([IO.File]::GetAttributes($path) -band [IO.FileAttributes]::ReparsePoint)) {
                throw "Link or junction: $path"
            }
            $checked[$path] = $true
        }
    }
}
foreach ($name in $files) {
    if (![IO.File]::Exists((Join-Path $PSScriptRoot $name))) {
        throw (Localize "Missing $name. Extract the entire ZIP." "Не найден $name. Распакуйте весь ZIP.")
    }
}
$localePath = Join-Path $Folder $preference
if ([IO.Directory]::Exists($localePath) -or
    ([IO.File]::Exists($localePath) -and ([IO.File]::GetAttributes($localePath) -band [IO.FileAttributes]::ReadOnly))) {
    throw (Localize "Cannot write to $preference." "Невозможно записать $preference.")
}
$ini = Join-Path $Folder 'vise.ini'
$encoding = [Text.Encoding]::GetEncoding(28591)
$previous = $encoding.GetString([IO.File]::ReadAllBytes($ini))
$updated = Enable-Overlay $previous
foreach ($name in $files) {
    if ($PSScriptRoot -eq $Folder) { break }
    $target = Join-Path $Folder $name
    if ($name -eq 'scripts/media/yandaxi/order.wav' -and [IO.File]::Exists($target)) { continue }
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
    [IO.File]::Copy((Join-Path $PSScriptRoot $name), $target, $true)
}
$localeTemp = Join-Path $Folder ([IO.Path]::GetRandomFileName())
try {
    [IO.File]::WriteAllText($localeTemp, "[Yandaxi]`r`nLanguage=$($Language.ToLowerInvariant())`r`n", [Text.Encoding]::ASCII)
    if ([IO.File]::Exists($localePath)) {
        # Windows PowerShell marshals $null as an empty (invalid) backup path.
        [IO.File]::Replace($localeTemp, $localePath, [System.Management.Automation.Language.NullString]::Value)
    } else {
        [IO.File]::Move($localeTemp, $localePath)
    }
} finally {
    if ([IO.File]::Exists($localeTemp)) { [IO.File]::Delete($localeTemp) }
}
if ($updated -cne $previous) {
    $temp = Join-Path $Folder ([IO.Path]::GetRandomFileName())
    $backup = "$ini.yandaxi-$(Get-Date -Format yyyyMMdd-HHmmssfff).bak"
    try {
        [IO.File]::WriteAllBytes($temp, $encoding.GetBytes($updated))
        [IO.File]::Replace($temp, $ini, $backup)
        Write-Host "vise.ini -> $backup"
    } finally {
        if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
    }
}
Write-Host (Localize 'Yandaxi Taxi installed. In free roam, open the yellow phone app and select Go online.' 'Yandaxi Taxi установлен. В свободной игре откройте жёлтое приложение в телефоне и нажмите «На линию».')
