# Install and register one font. Emit status + tab + detail for Bash to display.
param ([string]$SourcePath)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding

try {
    if (-not (Test-Path -LiteralPath $SourcePath -PathType Leaf)) {
        throw "source file not found : $SourcePath"
    }

    $fontName = Split-Path -Path $SourcePath -Leaf
    $fontsDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
    $destPath = Join-Path $fontsDir $fontName
    $registryPath = 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Fonts'
    $registryName = "$([System.IO.Path]::GetFileNameWithoutExtension($fontName)) (TrueType)"
    $fontExists = Test-Path -LiteralPath $destPath -PathType Leaf
    $entry = Get-ItemProperty -LiteralPath $registryPath -Name $registryName -ErrorAction SilentlyContinue
    $registered = $null -ne $entry -and $entry.$registryName -eq $destPath

    if ($fontExists -and $registered) {
        $sourceHash = (Get-FileHash -LiteralPath $SourcePath -Algorithm SHA256).Hash
        $destHash = (Get-FileHash -LiteralPath $destPath -Algorithm SHA256).Hash
        if ($sourceHash -eq $destHash) {
            Write-Output "unchanged`tup to date"
            return
        }
    }

    New-Item -ItemType Directory -Path $fontsDir -Force | Out-Null
    Copy-Item -LiteralPath $SourcePath -Destination $destPath -Force
    New-ItemProperty -Path $registryPath -Name $registryName -Value $destPath -PropertyType String -Force | Out-Null

    if ($fontExists -or $null -ne $entry) {
        Write-Output "updated`tfont updated"
    } else {
        Write-Output "new`tinstalled"
    }
}
catch {
    Write-Output $_.Exception.Message
    exit 1
}
