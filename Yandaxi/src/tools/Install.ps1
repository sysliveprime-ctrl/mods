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
    # PACKAGE_FILES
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
