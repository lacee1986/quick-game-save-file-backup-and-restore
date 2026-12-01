<#
.SYNOPSIS
    Creates Windows Start Menu shortcuts for Days Gone Save Backup & Restore
#>

param(
    [string]$GameDir = ""
)

function Get-ConfiguredGameDir {
    param([string]$ConfigPath, [string]$DefaultDir)
    if (Test-Path $ConfigPath) {
        $lines = Get-Content $ConfigPath -Encoding UTF8 -ErrorAction SilentlyContinue
        foreach ($line in $lines) {
            $trimmed = $line.Trim()
            if ($trimmed.StartsWith(";") -or $trimmed.StartsWith("#") -or [string]::IsNullOrWhiteSpace($trimmed)) {
                continue
            }
            if ($trimmed -match "^GameDir\s*=\s*(.*)$") {
                $val = $matches[1].Trim()
                if ($val -match "^(.*?)\s+[;#]") {
                    $val = $matches[1].Trim()
                }
                $val = $val.Trim('"', "'").Trim()
                if (-not [string]::IsNullOrWhiteSpace($val)) {
                    $val = [System.Environment]::ExpandEnvironmentVariables($val).TrimEnd('\', '/')
                    return $val
                }
            }
        }
    }
    return $DefaultDir
}

$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Definition }
$StartMenuDir = [System.IO.Path]::Combine($env:APPDATA, 'Microsoft\Windows\Start Menu\Programs')

$DefaultGameDir = "C:\Program Files (x86)\Steam\steamapps\common\Days Gone"
if ([string]::IsNullOrWhiteSpace($GameDir)) {
    $GameDir = Get-ConfiguredGameDir -ConfigPath (Join-Path $ScriptDir "config.ini") -DefaultDir $DefaultGameDir
} else {
    $GameDir = [System.Environment]::ExpandEnvironmentVariables($GameDir.Trim('"', "'").Trim()).TrimEnd('\', '/')
}
$ExeIconPath = Join-Path $GameDir "BendGame\Binaries\Win64\DaysGone.exe"

$WshShell = New-Object -ComObject WScript.Shell

# 1. Main Interactive Menu Shortcut
$mainShortcutPath = Join-Path $StartMenuDir "Days Gone Save Backup.lnk"
$mainShortcut = $WshShell.CreateShortcut($mainShortcutPath)
$mainShortcut.TargetPath = "powershell.exe"
$mainShortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptDir\DaysGoneBackup.ps1`""
$mainShortcut.WorkingDirectory = $ScriptDir
if (Test-Path $ExeIconPath) {
    $mainShortcut.IconLocation = "$ExeIconPath,0"
}
$mainShortcut.Description = "Days Gone Save Backup and Restore Utility"
$mainShortcut.Save()

# 2. Quick Backup Shortcut (One-click)
$quickShortcutPath = Join-Path $StartMenuDir "Days Gone Quick Backup.lnk"
$quickShortcut = $WshShell.CreateShortcut($quickShortcutPath)
$quickShortcut.TargetPath = "cmd.exe"
$quickShortcut.Arguments = "/c `"$ScriptDir\Quick_Backup.bat`""
$quickShortcut.WorkingDirectory = $ScriptDir
if (Test-Path $ExeIconPath) {
    $quickShortcut.IconLocation = "$ExeIconPath,0"
}
$quickShortcut.Description = "Instantly Backup Days Gone Saves"
$quickShortcut.Save()

Write-Host "[SUCCESS] Shortcuts successfully created in Windows Start Menu:" -ForegroundColor Green
Write-Host "  1. $mainShortcutPath" -ForegroundColor Cyan
Write-Host "  2. $quickShortcutPath" -ForegroundColor Cyan
if (-not (Test-Path $ExeIconPath)) {
    Write-Host ""
    Write-Host "[NOTE] Game icon not found at '$ExeIconPath'." -ForegroundColor DarkYellow
    Write-Host "       If your game is installed in a custom Steam library, set GameDir in config.ini and re-run this script to attach the game icon." -ForegroundColor DarkYellow
}
Write-Host ""
Write-Host "You can now find them in your Windows Start Menu (or search 'Days Gone')." -ForegroundColor White
Write-Host "To pin to the front tiles/grid: Right-click the shortcut in Start -> 'Pin to Start'." -ForegroundColor Yellow
