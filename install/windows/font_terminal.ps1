# Configure Windows Terminal. Emit status + tab + detail for Bash to display.
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding
$FONT_FACE = 'JetBrainsMono Nerd Font'
$FONT_SIZE = 12

try {
    $settingsPaths = @(Get-ChildItem -Path "$env:LOCALAPPDATA\Packages" -Directory -Filter 'Microsoft.WindowsTerminal*' -ErrorAction SilentlyContinue |
        ForEach-Object { Join-Path $_.FullName 'LocalState\settings.json' })
    $settingsPaths += Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\settings.json'
    $settingsPath = $settingsPaths | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

    if (-not $settingsPath) {
        Write-Output "warning`tsettings.json not found; select the font in terminal settings"
        return
    }

    # Windows PowerShell 5.1 requires strict JSON.
    $json = Get-Content -LiteralPath $settingsPath -Raw
    $quotedString = '"(?:\\.|[^"\\])*"'
    $lineComment = '//[^\r\n]*'
    $blockComment = '/\*[\s\S]*?\*/'
    $trailingComma = ',(?=\s*[}\]])'

    # Match quoted strings first to preserve URLs, escapes and comment markers.
    $preserveStrings = {
        param($match)
        if ($match.Value.StartsWith('"')) { return $match.Value }
        return ' '
    }

    $withoutComments = [regex]::Replace($json, "$quotedString|$lineComment|$blockComment", $preserveStrings)
    $strictJson = [regex]::Replace($withoutComments, "$quotedString|$trailingComma", $preserveStrings)
    $settings = $strictJson | ConvertFrom-Json
    if (-not $settings.profiles) {
        $settings | Add-Member -NotePropertyName 'profiles' -NotePropertyValue ([PSCustomObject]@{}) -Force
    }
    if (-not $settings.profiles.defaults) {
        $settings.profiles | Add-Member -NotePropertyName 'defaults' -NotePropertyValue ([PSCustomObject]@{}) -Force
    }

    $font = $settings.profiles.defaults.font
    if ($font.face -eq $FONT_FACE -and $font.size -eq $FONT_SIZE) {
        Write-Output "unchanged`talready correct ($FONT_FACE, $FONT_SIZE)"
        return
    }

    $status = 'updated'
    if (-not $font) {
        $status = 'new'
        $font = [PSCustomObject]@{}
        $settings.profiles.defaults | Add-Member -NotePropertyName 'font' -NotePropertyValue $font -Force
    }
    $font | Add-Member -NotePropertyName 'face' -NotePropertyValue $FONT_FACE -Force
    $font | Add-Member -NotePropertyName 'size' -NotePropertyValue $FONT_SIZE -Force
    $settings | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath $settingsPath -Encoding UTF8
    Write-Output "$status`tfont set to $FONT_FACE ($FONT_SIZE)"
}
catch {
    Write-Output $_.Exception.Message
    exit 1
}
