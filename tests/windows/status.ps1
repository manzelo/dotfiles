param ([Parameter(Mandatory = $true)][string]$TestRoot)
$ErrorActionPreference = 'Stop'

$terminalScript = Join-Path $PSScriptRoot '../../install/windows/font_terminal.ps1'
$fontScript = Join-Path $PSScriptRoot '../../install/windows/font.ps1'
$engine = (Get-Process -Id $PID).Path

foreach ($script in @($terminalScript, $fontScript)) {
    $tokens = $null; $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($script, [ref]$tokens, [ref]$errors)
    if ($errors.Count -gt 0) { throw ($errors | Out-String) }
}

# All settings are fixtures under TestRoot, never the real Windows profile.
$env:LOCALAPPDATA = $TestRoot
$reply = & $terminalScript
if ($reply -notlike "warning`t*") { throw "Expected warning, received: $reply" }

$settingsDir = Join-Path $TestRoot 'Microsoft/Windows Terminal'
New-Item -ItemType Directory -Path $settingsDir -Force | Out-Null
$settingsPath = Join-Path $settingsDir 'settings.json'
$fixture = @'
{
    // Keep an already correct file untouched, comments included.
    "profiles": {
        "defaults": {
            "font": { "face": "JetBrainsMono Nerd Font", "size": 12, "weight": 450, },
            "colorScheme": "Campbell",
            "tabTitle": "literal // /* comment */ ,} \"quoted\"",
        },
    },
    /* A block comment before an array with a trailing comma. */
    "actions": [{ "command": "newTab", },],
}
'@
Set-Content -LiteralPath $settingsPath -Value $fixture -Encoding UTF8
[System.IO.File]::SetLastWriteTimeUtc($settingsPath, [datetime]'2000-01-01T00:00:00Z')
$before = Get-Item -LiteralPath $settingsPath
$hash = (Get-FileHash -LiteralPath $settingsPath).Hash
$reply = & $terminalScript
if ($reply -notlike "unchanged`t*") { throw "Expected unchanged, received: $reply" }
if ((Get-FileHash -LiteralPath $settingsPath).Hash -ne $hash -or
    (Get-Item -LiteralPath $settingsPath).LastWriteTimeUtc -ne $before.LastWriteTimeUtc) {
    throw 'An already correct settings file was rewritten'
}

Set-Content -LiteralPath $settingsPath -Value ($fixture.Replace('JetBrainsMono Nerd Font', 'Consolas')) -Encoding UTF8
$reply = & $terminalScript
if ($reply -notlike "updated`t*") { throw "Expected updated, received: $reply" }
$settings = Get-Content -LiteralPath $settingsPath -Raw | ConvertFrom-Json
if ($settings.profiles.defaults.font.face -ne 'JetBrainsMono Nerd Font' -or
    $settings.profiles.defaults.font.weight -ne 450 -or
    $settings.profiles.defaults.colorScheme -ne 'Campbell' -or
    $settings.profiles.defaults.tabTitle -ne 'literal // /* comment */ ,} "quoted"' -or
    $settings.actions[0].command -ne 'newTab') {
    throw 'Font update lost existing settings'
}

$reply = & $terminalScript
if ($reply -notlike "unchanged`t*") { throw 'A repeat installation must leave the generated JSON unchanged' }

Set-Content -LiteralPath $settingsPath -Value '{}' -Encoding UTF8
$reply = & $terminalScript
if ($reply -notlike "new`t*") { throw "Expected new, received: $reply" }

# Error paths run in child processes because the scripts deliberately exit 1.
Set-Content -LiteralPath $settingsPath -Value '{invalid' -Encoding UTF8
$hash = (Get-FileHash -LiteralPath $settingsPath).Hash
$reply = & $engine -ExecutionPolicy Bypass -NoProfile -File $terminalScript
if ($LASTEXITCODE -ne 1) { throw 'Invalid settings must fail' }
if ((Get-FileHash -LiteralPath $settingsPath).Hash -ne $hash) { throw 'Invalid settings were modified' }
$reply = & $engine -ExecutionPolicy Bypass -NoProfile -File $fontScript -SourcePath (Join-Path $TestRoot 'missing.ttf')
if ($LASTEXITCODE -ne 1) { throw 'A missing source font must fail' }
$global:LASTEXITCODE = 0
Write-Output 'Windows status tests : OK'
