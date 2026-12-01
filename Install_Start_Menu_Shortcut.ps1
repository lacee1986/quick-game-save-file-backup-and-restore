<#
.SYNOPSIS
    Creates Windows Start Menu shortcuts for Save Backup & Restore
    and optional per-game Quick Backup shortcuts from games.json.
#>

param(
    [switch]$NoQuickBackups,
    [switch]$IncludeDesktopQuickBackups
)

function Expand-CleanPath {
    param([string]$RawPath)
    if ([string]::IsNullOrWhiteSpace($RawPath)) { return "" }
    $val = $RawPath.Trim().Trim('"', "'").Trim()
    if ([string]::IsNullOrWhiteSpace($val)) { return "" }
    return [System.Environment]::ExpandEnvironmentVariables($val).TrimEnd('\', '/')
}

$ScriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Definition }
$StartMenuDir = [System.IO.Path]::Combine($env:APPDATA, 'Microsoft\Windows\Start Menu\Programs')
$DesktopDir = [System.Environment]::GetFolderPath('Desktop')

$ConfigPath = Join-Path $ScriptDir "games.json"
$ExamplePath = Join-Path $ScriptDir "games.example.json"
if (-not (Test-Path $ConfigPath) -and (Test-Path $ExamplePath)) {
    Copy-Item -Path $ExamplePath -Destination $ConfigPath -Force
}

$config = Get-Content -Path $ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
$SaveBackupScript = Join-Path $ScriptDir "SaveBackup.ps1"
$WshShell = New-Object -ComObject WScript.Shell

# Remove stale legacy per-game interactive menu shortcuts if present
foreach ($staleName in @("Days Gone Save Backup.lnk", "Mortal Shell 2 Save Backup.lnk")) {
    $stalePath = Join-Path $StartMenuDir $staleName
    if (Test-Path $stalePath) {
        Remove-Item -Path $stalePath -Force -ErrorAction SilentlyContinue
        Write-Host "[CLEANUP] Removed legacy shortcut: $staleName" -ForegroundColor DarkGray
    }
}

# 1. Single Main Entry Point Shortcut
$mainShortcutPath = Join-Path $StartMenuDir "Save Backup & Restore.lnk"
$mainShortcut = $WshShell.CreateShortcut($mainShortcutPath)
$mainShortcut.TargetPath = "powershell.exe"
$mainShortcut.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$SaveBackupScript`""
$mainShortcut.WorkingDirectory = $ScriptDir
$mainShortcut.Description = "Multi-Game Save Backup and Restore Utility"
$mainShortcut.Save()

Write-Host "[SUCCESS] Start Menu shortcut created:" -ForegroundColor Green
Write-Host "  - $mainShortcutPath" -ForegroundColor Cyan

# 2. Per-Game Quick Backup Shortcuts (Start Menu + existing/requested Desktop shortcuts)
if (-not $NoQuickBackups) {
    foreach ($g in @($config.games)) {
        $exePath = Expand-CleanPath $g.exePath
        if ([string]::IsNullOrWhiteSpace($exePath) -and -not [string]::IsNullOrWhiteSpace($g.gameDir) -and -not [string]::IsNullOrWhiteSpace($g.exeRelativePath)) {
            $exePath = Join-Path (Expand-CleanPath $g.gameDir) $g.exeRelativePath
        }

        $quickArgs = "/c powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$SaveBackupScript`" -Game `"$($g.id)`" -Action Backup & echo. & pause"
        $quickShortcutName = "$($g.name) Quick Backup.lnk"

        $startQuickPath = Join-Path $StartMenuDir $quickShortcutName
        $sq = $WshShell.CreateShortcut($startQuickPath)
        $sq.TargetPath = "cmd.exe"
        $sq.Arguments = $quickArgs
        $sq.WorkingDirectory = $ScriptDir
        if (-not [string]::IsNullOrWhiteSpace($exePath) -and (Test-Path $exePath)) {
            $sq.IconLocation = "$exePath,0"
        }
        $sq.Description = "Instantly Backup $($g.name) Saves"
        $sq.Save()
        Write-Host "  - $startQuickPath" -ForegroundColor Cyan

        $deskQuickPath = Join-Path $DesktopDir $quickShortcutName
        if ($IncludeDesktopQuickBackups -or (Test-Path $deskQuickPath)) {
            $dq = $WshShell.CreateShortcut($deskQuickPath)
            $dq.TargetPath = "cmd.exe"
            $dq.Arguments = $quickArgs
            $dq.WorkingDirectory = $ScriptDir
            if (-not [string]::IsNullOrWhiteSpace($exePath) -and (Test-Path $exePath)) {
                $dq.IconLocation = "$exePath,0"
            }
            $dq.Description = "Instantly Backup $($g.name) Saves"
            $dq.Save()
            Write-Host "  - $deskQuickPath (Desktop updated)" -ForegroundColor DarkCyan
        }
    }
}

Write-Host ""
Write-Host "Search 'Save Backup & Restore' (or any game's Quick Backup) in the Windows Start Menu." -ForegroundColor White
Write-Host "To pin to front tiles/grid: Right-click the shortcut in Start -> 'Pin to Start'." -ForegroundColor Yellow
