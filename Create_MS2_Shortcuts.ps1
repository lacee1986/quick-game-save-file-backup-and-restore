<#
.SYNOPSIS
    Creates Windows Start Menu and Desktop shortcuts for Mortal Shell 2 Save Backup & Restore
#>

param(
    [switch]$IncludeDesktop = $true,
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
$DesktopDir = [System.Environment]::GetFolderPath('Desktop')

$DefaultGameDir = "C:\Program Files (x86)\Steam\steamapps\common\Sparta"
if ([string]::IsNullOrWhiteSpace($GameDir)) {
    $GameDir = Get-ConfiguredGameDir -ConfigPath (Join-Path $ScriptDir "config_ms2.ini") -DefaultDir $DefaultGameDir
} else {
    $GameDir = [System.Environment]::ExpandEnvironmentVariables($GameDir.Trim('"', "'").Trim()).TrimEnd('\', '/')
}
$ExeIconPath = Join-Path $GameDir "MortalShell2.exe"

$WshShell = New-Object -ComObject WScript.Shell

# 1. Main Interactive Menu Shortcut (Start Menu)
$mainShortcutPath = Join-Path $StartMenuDir "Mortal Shell 2 Save Backup.lnk"
$mainShortcut = $WshShell.CreateShortcut($mainShortcutPath)
$mainShortcut.TargetPath = "powershell.exe"
$mainShortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$ScriptDir\MortalShell2Backup.ps1`""
$mainShortcut.WorkingDirectory = $ScriptDir
if (Test-Path $ExeIconPath) {
    $mainShortcut.IconLocation = "$ExeIconPath,0"
}
$mainShortcut.Description = "Mortal Shell 2 Save Backup and Restore Utility"
$mainShortcut.Save()

# 2. Quick Backup Shortcut (Start Menu)
$quickShortcutPath = Join-Path $StartMenuDir "Mortal Shell 2 Quick Backup.lnk"
$quickShortcut = $WshShell.CreateShortcut($quickShortcutPath)
$quickShortcut.TargetPath = "cmd.exe"
$quickShortcut.Arguments = "/c `"$ScriptDir\Quick_Backup_MS2.bat`""
$quickShortcut.WorkingDirectory = $ScriptDir
if (Test-Path $ExeIconPath) {
    $quickShortcut.IconLocation = "$ExeIconPath,0"
}
$quickShortcut.Description = "Instantly Backup Mortal Shell 2 Saves"
$quickShortcut.Save()

Write-Host "[SUCCESS] Shortcuts successfully created in Windows Start Menu:" -ForegroundColor Green
Write-Host "  1. $mainShortcutPath" -ForegroundColor Cyan
Write-Host "  2. $quickShortcutPath" -ForegroundColor Cyan

# 3. Optional Desktop Shortcut for instant access
if ($IncludeDesktop -and (Test-Path $DesktopDir)) {
    $deskShortcutPath = Join-Path $DesktopDir "Mortal Shell 2 Quick Backup.lnk"
    $deskShortcut = $WshShell.CreateShortcut($deskShortcutPath)
    $deskShortcut.TargetPath = "cmd.exe"
    $deskShortcut.Arguments = "/c `"$ScriptDir\Quick_Backup_MS2.bat`""
    $deskShortcut.WorkingDirectory = $ScriptDir
    if (Test-Path $ExeIconPath) {
        $deskShortcut.IconLocation = "$ExeIconPath,0"
    }
    $deskShortcut.Description = "Instantly Backup Mortal Shell 2 Saves"
    $deskShortcut.Save()
    Write-Host ""
    Write-Host "[SUCCESS] Desktop shortcut created:" -ForegroundColor Green
    Write-Host "  3. $deskShortcutPath" -ForegroundColor Cyan
}

if (-not (Test-Path $ExeIconPath)) {
    Write-Host ""
    Write-Host "[NOTE] Game icon not found at '$ExeIconPath'." -ForegroundColor DarkYellow
    Write-Host "       If your game is installed in a custom Steam library, set GameDir in config_ms2.ini and re-run this script to attach the game icon." -ForegroundColor DarkYellow
}

Write-Host ""
Write-Host "You can now find them in your Windows Start Menu (search 'Mortal Shell 2')." -ForegroundColor White
Write-Host "To pin to front tiles/grid: In Start -> search 'Mortal Shell 2' -> Right-click -> 'Pin to Start'." -ForegroundColor Yellow
