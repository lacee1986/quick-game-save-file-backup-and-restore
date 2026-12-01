<#
.SYNOPSIS
    Mortal Shell 2 - Save Game Backup and Restore Script
    Designed for achievement runs (e.g. "No You Still Can't Win"), boss fights, and save management on PC (Steam).
#>

[CmdletBinding()]
param(
    [Parameter(Position=0)]
    [ValidateSet("Backup", "Restore", "Menu")]
    [string]$Action = "Menu",

    [Parameter()]
    [string]$Note = "",

    [Parameter()]
    [switch]$Latest,

    [Parameter()]
    [string]$BackupName = "",

    [Parameter()]
    [switch]$Force
)

function Get-ScriptDirectory {
    if ($PSScriptRoot) { return $PSScriptRoot }
    if ($MyInvocation.MyCommand.Path) { return (Split-Path -Parent $MyInvocation.MyCommand.Path) }
    if ($MyInvocation.MyCommand.Definition) { return (Split-Path -Parent $MyInvocation.MyCommand.Definition) }
    return (Get-Location).Path
}

# Function to read INI file robustly
function Get-IniContent ($filePath) {
    $ini = @{}
    if (Test-Path $filePath) {
        $content = Get-Content $filePath -Encoding UTF8 -ErrorAction SilentlyContinue
        if (-not $content) {
            $content = Get-Content $filePath -ErrorAction SilentlyContinue
        }

        $currentSection = "Settings"
        $ini[$currentSection] = @{}

        foreach ($line in $content) {
            $trimmed = $line.Trim()
            if ($trimmed.StartsWith(";") -or $trimmed.StartsWith("#") -or [string]::IsNullOrWhiteSpace($trimmed)) {
                continue
            }
            if ($trimmed -match "^\[(.*)\]$") {
                $currentSection = $matches[1].Trim()
                if (-not $ini.ContainsKey($currentSection)) {
                    $ini[$currentSection] = @{}
                }
            } elseif ($trimmed -match "^([^=]+)=(.*)$") {
                $key = $matches[1].Trim()
                $val = $matches[2].Trim()

                # Strip trailing comments if any
                if ($val -match "^(.*?)\s+[;#]") {
                    $val = $matches[1].Trim()
                }

                # Strip surrounding double or single quotes
                $val = $val.Trim('"', "'").Trim()

                # Expand environment variables and strip trailing slashes for directory paths
                if ($key -like "*Folder*" -or $key -like "*Dir*" -or $key -like "*Path*") {
                    if (-not [string]::IsNullOrWhiteSpace($val)) {
                        $val = [System.Environment]::ExpandEnvironmentVariables($val)
                    }
                    $val = $val.TrimEnd('\', '/')
                }

                if (-not $ini.ContainsKey($currentSection)) {
                    $ini[$currentSection] = @{}
                }
                $ini[$currentSection][$key] = $val
            }
        }
    }
    return $ini
}

# Auto-detect Mortal Shell 2 save folder
function Find-MS2SaveFolder {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA "MortalShell2\Saved\SaveGames"),
        (Join-Path $env:LOCALAPPDATA "Sparta\Saved\SaveGames")
    )
    foreach ($cand in $candidates) {
        if (Test-Path $cand) {
            return $cand
        }
    }
    return ""
}

# Load configuration dynamically
function Load-Configuration {
    $ScriptDir = Get-ScriptDirectory
    $script:ConfigFile = Join-Path $ScriptDir "config_ms2.ini"
    if (-not (Test-Path $script:ConfigFile)) {
        if (Test-Path ".\config_ms2.ini") {
            $script:ConfigFile = (Resolve-Path ".\config_ms2.ini").Path
        } else {
            $exampleConfig = Join-Path $ScriptDir "config_ms2.example.ini"
            if (Test-Path $exampleConfig) {
                Copy-Item -Path $exampleConfig -Destination $script:ConfigFile -Force
            }
        }
    }

    $script:BackupFolder = Join-Path $ScriptDir "Backups\Mortal Shell 2"
    $script:SaveFolder = ""
    $script:MaxBackupsToKeep = 30
    $script:GameDir = "C:\Program Files (x86)\Steam\steamapps\common\Sparta"

    if (Test-Path $script:ConfigFile) {
        $ini = Get-IniContent $script:ConfigFile

        $sectionsToRead = @("Settings", "MortalShell2")
        foreach ($sec in $sectionsToRead) {
            if ($ini.ContainsKey($sec)) {
                foreach ($k in $ini[$sec].Keys) {
                    if ($k -ieq "SaveFolder" -and -not [string]::IsNullOrWhiteSpace($ini[$sec][$k])) {
                        $script:SaveFolder = $ini[$sec][$k]
                    }
                    if ($k -ieq "BackupFolder" -and -not [string]::IsNullOrWhiteSpace($ini[$sec][$k])) {
                        $script:BackupFolder = $ini[$sec][$k]
                    }
                    if ($k -ieq "MaxBackupsToKeep") {
                        [int]::TryParse($ini[$sec][$k], [ref]$script:MaxBackupsToKeep) | Out-Null
                    }
                    if ($k -ieq "GameDir" -and -not [string]::IsNullOrWhiteSpace($ini[$sec][$k])) {
                        $script:GameDir = $ini[$sec][$k]
                    }
                }
            }
        }
    }

    # Auto-detect SaveFolder if empty or non-existent
    if ([string]::IsNullOrWhiteSpace($script:SaveFolder) -or -not (Test-Path $script:SaveFolder)) {
        $detected = Find-MS2SaveFolder
        if (-not [string]::IsNullOrWhiteSpace($detected)) {
            $script:SaveFolder = $detected
        }
    }

    # Resolve relative BackupFolder against ScriptDir
    if (-not [string]::IsNullOrWhiteSpace($script:BackupFolder) -and -not [System.IO.Path]::IsPathRooted($script:BackupFolder)) {
        $script:BackupFolder = Join-Path $ScriptDir $script:BackupFolder
    }

    # Ensure BackupFolder exists
    if (-not [string]::IsNullOrWhiteSpace($script:BackupFolder) -and -not (Test-Path $script:BackupFolder)) {
        try {
            New-Item -ItemType Directory -Path $script:BackupFolder -Force -ErrorAction SilentlyContinue | Out-Null
        } catch {}
    }
}

function Show-Header {
    Load-Configuration
    Clear-Host
    Write-Host "============================================================" -ForegroundColor DarkYellow
    Write-Host "     Mortal Shell 2 - Save Backup & Restore Utility" -ForegroundColor White
    Write-Host "============================================================" -ForegroundColor DarkYellow
    Write-Host "Save Folder   : " -NoNewline; Write-Host "$($script:SaveFolder)" -ForegroundColor Yellow
    Write-Host "Backup Folder : " -NoNewline; Write-Host "$($script:BackupFolder)" -ForegroundColor Yellow
    Write-Host "============================================================" -ForegroundColor DarkYellow
    Write-Host ""
}

function Check-GameRunning {
    $processes = Get-Process -Name "MortalShell2", "MortalShell2-Win64-Shipping", "Sparta" -ErrorAction SilentlyContinue
    if ($processes) {
        Write-Host ""
        Write-Host "[WARNING] Mortal Shell 2 appears to be running!" -ForegroundColor Yellow
        Write-Host "Restoring saves while the game is running may cause files to be overwritten by the game in memory." -ForegroundColor DarkYellow
        Write-Host "Tip: It is recommended to be at the Main Menu or close the game before restoring." -ForegroundColor DarkYellow
        if (-not $Force) {
            $confirm = Read-Host "Do you want to proceed anyway? (y/N)"
            if ($confirm -notmatch "^[Yy]$") {
                Write-Host "Operation cancelled." -ForegroundColor Red
                return $false
            }
        }
    }
    return $true
}

function Invoke-BackupSave {
    param([string]$CustomNote = "")

    Load-Configuration

    if (-not (Test-Path $script:SaveFolder)) {
        Write-Host "[ERROR] Save folder does not exist: $($script:SaveFolder)" -ForegroundColor Red
        Write-Host "Please check config_ms2.ini or verify the SaveFolder path." -ForegroundColor Yellow
        return $false
    }

    $saveFiles = Get-ChildItem -Path $script:SaveFolder -File
    if ($saveFiles.Count -eq 0) {
        Write-Host "[WARNING] No save files found in $($script:SaveFolder)" -ForegroundColor Yellow
        $confirm = Read-Host "Create empty backup anyway? (y/N)"
        if ($confirm -notmatch "^[Yy]$") { return $false }
    }

    $timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
    $cleanNote = ""
    if (-not [string]::IsNullOrWhiteSpace($CustomNote)) {
        $cleanNote = "_" + ($CustomNote -replace '[\\/:*?"<>|]', '_').Trim()
    }
    $targetDirName = "Backup_$timestamp$cleanNote"
    $targetPath = Join-Path $script:BackupFolder $targetDirName

    New-Item -ItemType Directory -Path $targetPath -Force | Out-Null

    Write-Host "Creating Mortal Shell 2 backup in:" -ForegroundColor Cyan
    Write-Host "  -> $targetPath" -ForegroundColor White
    Write-Host ""

    $copiedCount = 0
    foreach ($file in $saveFiles) {
        Copy-Item -Path $file.FullName -Destination $targetPath -Force
        Write-Host "  + Copied: $($file.Name) ($([math]::Round($file.Length / 1KB, 1)) KB)" -ForegroundColor Gray
        $copiedCount++
    }

    # Write backup metadata
    $infoFile = Join-Path $targetPath "backup_info.txt"
    $infoContent = @"
Game             : Mortal Shell 2
Backup Timestamp : $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
Note             : $CustomNote
Source Folder    : $($script:SaveFolder)
File Count       : $copiedCount
Files:
$($saveFiles | ForEach-Object { "$($_.Name) ($($_.Length) bytes)" } | Out-String)
"@
    Set-Content -Path $infoFile -Value $infoContent

    Write-Host ""
    Write-Host "[SUCCESS] Backup complete! $copiedCount files saved to:" -ForegroundColor Green
    Write-Host "          $targetPath" -ForegroundColor Green

    # Prune old automatic backups if enabled
    if ($script:MaxBackupsToKeep -gt 0) {
        Prune-Backups
    }

    return $true
}

# Helper to determine where .sav files are located within a backup folder
function Get-BackupContentDirectory ($folderPath) {
    $subSaveGames = Join-Path $folderPath "SaveGames"
    if (Test-Path $subSaveGames) {
        $subSavs = Get-ChildItem -Path $subSaveGames -Filter "*.sav" -File -ErrorAction SilentlyContinue
        if ($subSavs.Count -gt 0) {
            return $subSaveGames
        }
    }
    return $folderPath
}

# Finds all valid backup directories inside BackupFolder
function Get-BackupList {
    if (-not (Test-Path $script:BackupFolder)) { return @() }
    
    $dirs = Get-ChildItem -Path $script:BackupFolder -Directory | Where-Object {
        # Skip automatic pre-restore safety snapshots from regular restore list
        if ($_.Name -like "Safety_PreRestore_*") { return $false }

        # Check if folder has .sav files directly, or inside a SaveGames subfolder, or has backup_info.txt, or starts with Backup_
        $hasSavDirect = (Get-ChildItem -Path $_.FullName -Filter "*.sav" -File -ErrorAction SilentlyContinue).Count -gt 0
        $hasSavSub = (Test-Path (Join-Path $_.FullName "SaveGames")) -and ((Get-ChildItem -Path (Join-Path $_.FullName "SaveGames") -Filter "*.sav" -File -ErrorAction SilentlyContinue).Count -gt 0)
        $hasInfo = Test-Path (Join-Path $_.FullName "backup_info.txt")

        return ($hasSavDirect -or $hasSavSub -or $hasInfo -or ($_.Name -like "Backup_*"))
    } | Sort-Object LastWriteTime -Descending

    return $dirs
}

function Prune-Backups {
    if ($script:MaxBackupsToKeep -le 0) { return }
    # Only prune automatic backups starting with "Backup_", NEVER custom user folders or manual backups
    $autoBackups = Get-ChildItem -Path $script:BackupFolder -Directory | Where-Object {
        $_.Name -like "Backup_*"
    } | Sort-Object CreationTime -Descending

    if ($autoBackups.Count -gt $script:MaxBackupsToKeep) {
        $toRemove = $autoBackups | Select-Object -Skip $script:MaxBackupsToKeep
        Write-Host ""
        Write-Host "Pruning old automated backups (Keeping latest $($script:MaxBackupsToKeep))..." -ForegroundColor DarkGray
        foreach ($item in $toRemove) {
            Write-Host "  - Removing old backup: $($item.Name)" -ForegroundColor DarkGray
            Remove-Item -Path $item.FullName -Recurse -Force
        }
    }
}

function Invoke-RestoreSave {
    param(
        [switch]$UseLatest,
        [string]$TargetBackupDirName = ""
    )

    Load-Configuration

    if (-not (Check-GameRunning)) {
        return $false
    }

    $backups = Get-BackupList
    if ($backups.Count -eq 0) {
        Write-Host "[ERROR] No backups found in $($script:BackupFolder)" -ForegroundColor Red
        return $false
    }

    $selectedBackup = $null

    if (-not [string]::IsNullOrWhiteSpace($TargetBackupDirName)) {
        $selectedBackup = $backups | Where-Object { $_.Name -eq $TargetBackupDirName }
        if (-not $selectedBackup) {
            Write-Host "[ERROR] Backup '$TargetBackupDirName' not found in $($script:BackupFolder)." -ForegroundColor Red
            return $false
        }
    } elseif ($UseLatest) {
        $selectedBackup = $backups[0]
    } else {
        # Display list
        Write-Host "Available Mortal Shell 2 Backups in $($script:BackupFolder):" -ForegroundColor Cyan
        Write-Host "------------------------------------------------------------" -ForegroundColor DarkCyan
        for ($i = 0; $i -lt $backups.Count; $i++) {
            $b = $backups[$i]
            $note = ""
            $infoFile = Join-Path $b.FullName "backup_info.txt"
            if (Test-Path $infoFile) {
                $lines = Get-Content $infoFile -ErrorAction SilentlyContinue
                $noteLine = $lines | Where-Object { $_ -match "^Note\s*:\s*(.+)$" }
                if ($noteLine -and $matches[1].Trim()) {
                    $note = " [Note: $($matches[1].Trim())]"
                }
            }
            $contentDir = Get-BackupContentDirectory $b.FullName
            $fileCount = (Get-ChildItem -Path $contentDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne "backup_info.txt" }).Count
            $modTime = $b.LastWriteTime.ToString("yyyy-MM-dd HH:mm")
            Write-Host " [$($i + 1)] $($b.Name)  ($fileCount files, $modTime)$note" -ForegroundColor White
        }
        Write-Host "------------------------------------------------------------" -ForegroundColor DarkCyan
        Write-Host ""
        $selection = Read-Host "Enter backup number to restore (1-$($backups.Count)) or 'C' to cancel"
        if ($selection -match "^[Cc]$" -or [string]::IsNullOrWhiteSpace($selection)) {
            Write-Host "Restore cancelled." -ForegroundColor Yellow
            return $false
        }
        $num = 0
        if (-not [int]::TryParse($selection, [ref]$num) -or $num -lt 1 -or $num -gt $backups.Count) {
            Write-Host "[ERROR] Invalid selection." -ForegroundColor Red
            return $false
        }
        $selectedBackup = $backups[$num - 1]
    }

    Write-Host ""
    Write-Host "Selected backup to restore: $($selectedBackup.Name)" -ForegroundColor Yellow
    Write-Host "Target save location      : $($script:SaveFolder)" -ForegroundColor Yellow
    if (-not $Force) {
        $confirm = Read-Host "Are you sure you want to overwrite current save files? (y/N)"
        if ($confirm -notmatch "^[Yy]$") {
            Write-Host "Restore cancelled." -ForegroundColor Yellow
            return $false
        }
    }

    # Safety Snapshot: Backup current saves before restoring
    if (Test-Path $script:SaveFolder) {
        $currentFiles = Get-ChildItem -Path $script:SaveFolder -File -ErrorAction SilentlyContinue
        if ($currentFiles.Count -gt 0) {
            $safetyDir = Join-Path $script:BackupFolder "Safety_PreRestore_$(Get-Date -Format "yyyy-MM-dd_HH-mm-ss")"
            New-Item -ItemType Directory -Path $safetyDir -Force | Out-Null
            Copy-Item -Path "$($script:SaveFolder)\*" -Destination $safetyDir -Force
            Write-Host "[SAFETY] Current saves backed up to '$([System.IO.Path]::GetFileName($safetyDir))'." -ForegroundColor DarkCyan
        }
    } else {
        New-Item -ItemType Directory -Path $script:SaveFolder -Force | Out-Null
    }

    # Copy files from selected backup to SaveFolder
    $contentDir = Get-BackupContentDirectory $selectedBackup.FullName
    $backupFiles = Get-ChildItem -Path $contentDir -File | Where-Object { $_.Name -ne "backup_info.txt" }
    Write-Host "Restoring files to: $($script:SaveFolder)" -ForegroundColor Cyan
    $restoredCount = 0
    foreach ($file in $backupFiles) {
        Copy-Item -Path $file.FullName -Destination $script:SaveFolder -Force
        Write-Host "  <- Restored: $($file.Name)" -ForegroundColor Gray
        $restoredCount++
    }

    Write-Host ""
    Write-Host "[SUCCESS] Restore complete! $restoredCount files restored successfully." -ForegroundColor Green
    return $true
}

# Initial configuration load
Load-Configuration

# Main routing logic
if ($Action -eq "Backup") {
    Invoke-BackupSave -CustomNote $Note
} elseif ($Action -eq "Restore") {
    if ($Latest) {
        Invoke-RestoreSave -UseLatest
    } elseif (-not [string]::IsNullOrWhiteSpace($BackupName)) {
        Invoke-RestoreSave -TargetBackupDirName $BackupName
    } else {
        Invoke-RestoreSave
    }
} else {
    # Interactive Menu
    do {
        Show-Header
        Write-Host "Select an option:" -ForegroundColor White
        Write-Host "  [1] Create Backup (Quick)" -ForegroundColor Green
        Write-Host "  [2] Create Backup (With Custom Note, e.g. 'Boss Attempt 1')" -ForegroundColor Green
        Write-Host "  [3] Restore LATEST Backup" -ForegroundColor Yellow
        Write-Host "  [4] Choose Backup to Restore from List" -ForegroundColor Yellow
        Write-Host "  [5] Open Save Folder in Explorer" -ForegroundColor Cyan
        Write-Host "  [6] Open Backup Folder in Explorer" -ForegroundColor Cyan
        Write-Host "  [7] Open config_ms2.ini in Notepad" -ForegroundColor Cyan
        Write-Host "  [0] Exit" -ForegroundColor Gray
        Write-Host ""
        $choice = Read-Host "Choice"

        switch ($choice) {
            "1" {
                Write-Host ""
                Invoke-BackupSave
                Write-Host ""
                Read-Host "Press Enter to continue..."
            }
            "2" {
                Write-Host ""
                $note = Read-Host "Enter a short note (e.g. 'before boss fight', 'attempt 1')"
                Invoke-BackupSave -CustomNote $note
                Write-Host ""
                Read-Host "Press Enter to continue..."
            }
            "3" {
                Write-Host ""
                Invoke-RestoreSave -UseLatest
                Write-Host ""
                Read-Host "Press Enter to continue..."
            }
            "4" {
                Write-Host ""
                Invoke-RestoreSave
                Write-Host ""
                Read-Host "Press Enter to continue..."
            }
            "5" {
                if (Test-Path $script:SaveFolder) {
                    Invoke-Item $script:SaveFolder
                } else {
                    Write-Host "Folder does not exist: $($script:SaveFolder)" -ForegroundColor Red
                    Read-Host "Press Enter to continue..."
                }
            }
            "6" {
                if (Test-Path $script:BackupFolder) {
                    Invoke-Item $script:BackupFolder
                } else {
                    Write-Host "Folder does not exist: $($script:BackupFolder)" -ForegroundColor Red
                    Read-Host "Press Enter to continue..."
                }
            }
            "7" {
                if (Test-Path $script:ConfigFile) {
                    Start-Process "notepad.exe" -ArgumentList "`"$($script:ConfigFile)`""
                } else {
                    Write-Host "File does not exist: $($script:ConfigFile)" -ForegroundColor Red
                    Read-Host "Press Enter to continue..."
                }
            }
            "0" {
                Write-Host "Goodbye!" -ForegroundColor Cyan
                break
            }
            default {
                Write-Host "Invalid option. Press Enter to try again." -ForegroundColor Red
                Start-Sleep -Milliseconds 800
            }
        }
    } while ($choice -ne "0")
}
