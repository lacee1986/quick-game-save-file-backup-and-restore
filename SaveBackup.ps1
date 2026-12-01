<#
.SYNOPSIS
    Multi-Game Save Backup and Restore Utility (PC / Steam)
    Supports Days Gone, Mortal Shell 2, and user-defined custom games via games.json.
#>

[CmdletBinding()]
param(
    [Parameter(Position=0)]
    [ValidateSet("Menu", "Backup", "Restore", "ListGames")]
    [string]$Action = "Menu",

    [Parameter()]
    [string]$Game = "",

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

function Expand-CleanPath {
    param([string]$RawPath)
    if ([string]::IsNullOrWhiteSpace($RawPath)) { return "" }
    $val = $RawPath.Trim().Trim('"', "'").Trim()
    if ([string]::IsNullOrWhiteSpace($val)) { return "" }
    $val = [System.Environment]::ExpandEnvironmentVariables($val)
    return $val.TrimEnd('\', '/')
}

function ConvertTo-SanitizedName {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return "Game" }
    $clean = ($Text -replace '[\\/:*?"<>|]', '_').Trim()
    if ([string]::IsNullOrWhiteSpace($clean)) { return "Game" }
    return $clean
}

function New-GameId {
    param(
        [string]$Name,
        [array]$ExistingGames
    )
    $base = ($Name.ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
    if ([string]::IsNullOrWhiteSpace($base)) { $base = "custom-game" }
    $candidate = $base
    $suffix = 2
    $existingIds = @($ExistingGames | ForEach-Object { $_.id })
    while ($existingIds -contains $candidate) {
        $candidate = "$base-$suffix"
        $suffix++
    }
    return $candidate
}

function Get-GamesConfigPath {
    $scriptDir = Get-ScriptDirectory
    return (Join-Path $scriptDir "games.json")
}

function Load-GamesConfig {
    $scriptDir = Get-ScriptDirectory
    $configPath = Get-GamesConfigPath
    $examplePath = Join-Path $scriptDir "games.example.json"

    if (-not (Test-Path $configPath)) {
        if (Test-Path $examplePath) {
            Copy-Item -Path $examplePath -Destination $configPath -Force
        } else {
            throw "Configuration file not found: $configPath (and no games.example.json template exists)."
        }
    }

    $rawJson = Get-Content -Path $configPath -Raw -Encoding UTF8
    $parsed = $rawJson | ConvertFrom-Json

    $defaultMax = 30
    if ($null -ne $parsed.defaultMaxBackupsToKeep) {
        $defaultMax = [int]$parsed.defaultMaxBackupsToKeep
    }

    $gamesList = @()
    if ($null -ne $parsed.games) {
        $gamesList = @($parsed.games | ForEach-Object {
            $procs = @()
            if ($null -ne $_.processNames) {
                $procs = @($_.processNames | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
            }
            [PSCustomObject]@{
                id               = [string]$_.id
                name             = [string]$_.name
                subtitle         = [string]$_.subtitle
                saveFolder       = [string]$_.saveFolder
                autoDetect       = $_.autoDetect
                backupFolder     = [string]$_.backupFolder
                maxBackupsToKeep = if ($null -ne $_.maxBackupsToKeep) { [int]$_.maxBackupsToKeep } else { $defaultMax }
                processNames     = [string[]]$procs
                gameDir          = [string]$_.gameDir
                exeRelativePath  = [string]$_.exeRelativePath
                exePath          = [string]$_.exePath
                builtIn          = if ($null -ne $_.builtIn) { [bool]$_.builtIn } else { $false }
            }
        })
    }

    return [PSCustomObject]@{
        defaultMaxBackupsToKeep = $defaultMax
        games                   = [object[]]$gamesList
    }
}

function Save-GamesConfig {
    param([Parameter(Mandatory=$true)]$Config)
    $configPath = Get-GamesConfigPath

    $normalizedGames = [System.Collections.ArrayList]::new()
    foreach ($g in @($Config.games)) {
        $procs = [System.Collections.ArrayList]::new()
        foreach ($p in @($g.processNames)) {
            if (-not [string]::IsNullOrWhiteSpace($p)) {
                [void]$procs.Add([string]$p)
            }
        }
        $obj = [ordered]@{
            id               = [string]$g.id
            name             = [string]$g.name
            subtitle         = [string]$g.subtitle
            saveFolder       = [string]$g.saveFolder
            autoDetect       = $g.autoDetect
            backupFolder     = [string]$g.backupFolder
            maxBackupsToKeep = [int]$g.maxBackupsToKeep
            processNames     = $procs.ToArray()
            gameDir          = [string]$g.gameDir
            exeRelativePath  = [string]$g.exeRelativePath
            exePath          = [string]$g.exePath
            builtIn          = [bool]$g.builtIn
        }
        [void]$normalizedGames.Add($obj)
    }

    $payload = [ordered]@{
        defaultMaxBackupsToKeep = [int]$Config.defaultMaxBackupsToKeep
        games                   = $normalizedGames.ToArray()
    }

    $json = $payload | ConvertTo-Json -Depth 10
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($configPath, $json + [Environment]::NewLine, $utf8NoBom)
}

function Find-GameSaveFolder {
    param($AutoDetect)
    if ($null -eq $AutoDetect -or [string]::IsNullOrWhiteSpace($AutoDetect.type)) {
        return ""
    }

    if ($AutoDetect.type -eq "steamSubdir") {
        $basePath = Expand-CleanPath $AutoDetect.basePath
        $leaf = [string]$AutoDetect.leafFolder
        if (-not [string]::IsNullOrWhiteSpace($basePath) -and (Test-Path $basePath)) {
            $candidates = @(Get-ChildItem -Path $basePath -Directory -ErrorAction SilentlyContinue | Where-Object {
                if ([string]::IsNullOrWhiteSpace($leaf)) { return $true }
                return (Test-Path (Join-Path $_.FullName $leaf))
            })
            if ($candidates.Count -gt 0) {
                if ([string]::IsNullOrWhiteSpace($leaf)) {
                    return $candidates[0].FullName
                }
                return (Join-Path $candidates[0].FullName $leaf)
            }
        }
    } elseif ($AutoDetect.type -eq "candidates") {
        foreach ($rawCand in @($AutoDetect.paths)) {
            $cand = Expand-CleanPath $rawCand
            if (-not [string]::IsNullOrWhiteSpace($cand) -and (Test-Path $cand)) {
                return $cand
            }
        }
    }

    return ""
}

function Resolve-GameProfile {
    param(
        [Parameter(Mandatory=$true)]$GameEntry,
        [int]$DefaultMaxBackups = 30
    )
    $scriptDir = Get-ScriptDirectory

    $saveFolder = Expand-CleanPath $GameEntry.saveFolder
    if ([string]::IsNullOrWhiteSpace($saveFolder) -or -not (Test-Path $saveFolder)) {
        $detected = Find-GameSaveFolder -AutoDetect $GameEntry.autoDetect
        if (-not [string]::IsNullOrWhiteSpace($detected)) {
            $saveFolder = $detected
        }
    }

    $backupFolder = Expand-CleanPath $GameEntry.backupFolder
    if ([string]::IsNullOrWhiteSpace($backupFolder)) {
        $safeGameName = ConvertTo-SanitizedName $GameEntry.name
        $backupFolder = Join-Path $scriptDir (Join-Path "Backups" $safeGameName)
    } elseif (-not [System.IO.Path]::IsPathRooted($backupFolder)) {
        $backupFolder = Join-Path $scriptDir $backupFolder
    }

    $gameDir = Expand-CleanPath $GameEntry.gameDir
    $exePath = Expand-CleanPath $GameEntry.exePath
    if ([string]::IsNullOrWhiteSpace($exePath) -and -not [string]::IsNullOrWhiteSpace($gameDir) -and -not [string]::IsNullOrWhiteSpace($GameEntry.exeRelativePath)) {
        $exePath = Join-Path $gameDir $GameEntry.exeRelativePath
    }

    $maxKeep = $DefaultMaxBackups
    if ($null -ne $GameEntry.maxBackupsToKeep) {
        $maxKeep = [int]$GameEntry.maxBackupsToKeep
    }

    return [PSCustomObject]@{
        id               = [string]$GameEntry.id
        name             = [string]$GameEntry.name
        subtitle         = [string]$GameEntry.subtitle
        saveFolder       = $saveFolder
        backupFolder     = $backupFolder
        maxBackupsToKeep = $maxKeep
        processNames     = @($GameEntry.processNames | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        gameDir          = $gameDir
        exePath          = $exePath
        builtIn          = [bool]$GameEntry.builtIn
    }
}

function Find-MatchingGame {
    param(
        [Parameter(Mandatory=$true)][string]$Identifier,
        [Parameter(Mandatory=$true)][array]$Games
    )
    $needle = $Identifier.Trim()
    foreach ($g in $Games) {
        if ($g.id -ieq $needle -or $g.name -ieq $needle) {
            return $g
        }
    }
    return $null
}

function Get-RunningConfiguredGames {
    param([Parameter(Mandatory=$true)][array]$Games)
    $running = @()
    foreach ($g in $Games) {
        $procs = @($g.processNames | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        if ($procs.Count -gt 0) {
            $found = Get-Process -Name $procs -ErrorAction SilentlyContinue
            if ($found) {
                $running += $g
            }
        }
    }
    return $running
}

function Show-GameHeader {
    param([Parameter(Mandatory=$true)]$Profile)
    Clear-Host
    $title = "$($Profile.name) - Save Backup & Restore"
    if (-not [string]::IsNullOrWhiteSpace($Profile.subtitle)) {
        $title = "$($Profile.name) ($($Profile.subtitle)) - Save Backup & Restore"
    }
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "  $title" -ForegroundColor White
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "Save Folder   : " -NoNewline
    if ([string]::IsNullOrWhiteSpace($Profile.saveFolder)) {
        Write-Host "(not detected - check games.json)" -ForegroundColor Red
    } else {
        Write-Host "$($Profile.saveFolder)" -ForegroundColor Yellow
    }
    Write-Host "Backup Folder : " -NoNewline; Write-Host "$($Profile.backupFolder)" -ForegroundColor Yellow
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""
}

function Check-GameRunning {
    param([Parameter(Mandatory=$true)]$Profile)
    $procs = @($Profile.processNames | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    if ($procs.Count -eq 0) { return $true }

    $running = Get-Process -Name $procs -ErrorAction SilentlyContinue
    if ($running) {
        Write-Host ""
        Write-Host "[WARNING] $($Profile.name) appears to be running!" -ForegroundColor Yellow
        Write-Host "Restoring saves while the game is running may cause files to be overwritten by the game in memory." -ForegroundColor DarkYellow
        Write-Host "Tip: Exit to the Main Menu or close the game before restoring." -ForegroundColor DarkYellow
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

function Get-RelativeFilePath {
    param(
        [string]$BaseDir,
        [string]$FullPath
    )
    $normalizedBase = $BaseDir.TrimEnd('\', '/') + '\'
    if ($FullPath.StartsWith($normalizedBase, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $FullPath.Substring($normalizedBase.Length)
    }
    return (Split-Path -Leaf $FullPath)
}

function Copy-DirectoryTree {
    param(
        [string]$SourceDir,
        [string]$DestDir,
        [string[]]$ExcludeRootFiles = @()
    )
    if (-not (Test-Path $DestDir)) {
        New-Item -ItemType Directory -Path $DestDir -Force | Out-Null
    }
    $files = @(Get-ChildItem -Path $SourceDir -Recurse -File -Force -ErrorAction SilentlyContinue)
    $copied = @()
    foreach ($file in $files) {
        $rel = Get-RelativeFilePath -BaseDir $SourceDir -FullPath $file.FullName
        if ($ExcludeRootFiles -contains $rel) { continue }
        $destFile = Join-Path $DestDir $rel
        $destParent = Split-Path -Parent $destFile
        if (-not (Test-Path $destParent)) {
            New-Item -ItemType Directory -Path $destParent -Force | Out-Null
        }
        Copy-Item -Path $file.FullName -Destination $destFile -Force
        $copied += [PSCustomObject]@{
            RelativePath = $rel
            Length       = $file.Length
        }
    }
    return $copied
}

function Prune-Backups {
    param(
        [string]$BackupFolder,
        [int]$MaxBackupsToKeep
    )
    if ($MaxBackupsToKeep -le 0 -or -not (Test-Path $BackupFolder)) { return }

    # Only prune automated backups starting with "Backup_", NEVER manual folders or safety snapshots
    $autoBackups = @(Get-ChildItem -Path $BackupFolder -Directory -ErrorAction SilentlyContinue | Where-Object {
        $_.Name -like "Backup_*"
    } | Sort-Object CreationTime -Descending)

    if ($autoBackups.Count -gt $MaxBackupsToKeep) {
        $toRemove = $autoBackups | Select-Object -Skip $MaxBackupsToKeep
        Write-Host ""
        Write-Host "Pruning old automated backups (Keeping latest $MaxBackupsToKeep)..." -ForegroundColor DarkGray
        foreach ($item in $toRemove) {
            Write-Host "  - Removing old backup: $($item.Name)" -ForegroundColor DarkGray
            Remove-Item -Path $item.FullName -Recurse -Force
        }
    }
}

function Get-BackupContentDirectory {
    param([string]$FolderPath)
    $hasInfo = Test-Path (Join-Path $FolderPath "backup_info.txt")
    if (-not $hasInfo) {
        $rootFiles = @(Get-ChildItem -Path $FolderPath -File -Force -ErrorAction SilentlyContinue)
        $subSaveGames = Join-Path $FolderPath "SaveGames"
        if ($rootFiles.Count -eq 0 -and (Test-Path $subSaveGames)) {
            $subFiles = @(Get-ChildItem -Path $subSaveGames -Recurse -File -Force -ErrorAction SilentlyContinue)
            if ($subFiles.Count -gt 0) {
                return $subSaveGames
            }
        }
    }
    return $FolderPath
}

function Get-BackupList {
    param([string]$BackupFolder)
    if (-not (Test-Path $BackupFolder)) { return @() }

    $dirs = @(Get-ChildItem -Path $BackupFolder -Directory -ErrorAction SilentlyContinue | Where-Object {
        if ($_.Name -like "Safety_PreRestore_*") { return $false }

        $hasInfo = Test-Path (Join-Path $_.FullName "backup_info.txt")
        $hasAnyFiles = $null -ne (Get-ChildItem -Path $_.FullName -Recurse -File -Force -ErrorAction SilentlyContinue | Select-Object -First 1)
        return ($hasInfo -or $hasAnyFiles -or ($_.Name -like "Backup_*"))
    } | Sort-Object LastWriteTime -Descending)

    return $dirs
}

function Invoke-BackupSave {
    param(
        [Parameter(Mandatory=$true)]$Profile,
        [string]$CustomNote = ""
    )

    if ([string]::IsNullOrWhiteSpace($Profile.saveFolder) -or -not (Test-Path $Profile.saveFolder)) {
        Write-Host "[ERROR] Save folder does not exist: $($Profile.saveFolder)" -ForegroundColor Red
        Write-Host "Please check games.json or update the game's SaveFolder path." -ForegroundColor Yellow
        return $false
    }

    if (-not (Test-Path $Profile.backupFolder)) {
        New-Item -ItemType Directory -Path $Profile.backupFolder -Force | Out-Null
    }

    $saveFiles = @(Get-ChildItem -Path $Profile.saveFolder -Recurse -File -Force -ErrorAction SilentlyContinue)
    if ($saveFiles.Count -eq 0) {
        Write-Host "[WARNING] No save files found in $($Profile.saveFolder)" -ForegroundColor Yellow
        if (-not $Force) {
            $confirm = Read-Host "Create empty backup anyway? (y/N)"
            if ($confirm -notmatch "^[Yy]$") { return $false }
        }
    }

    $timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
    $cleanNote = ""
    if (-not [string]::IsNullOrWhiteSpace($CustomNote)) {
        $cleanNote = "_" + (ConvertTo-SanitizedName $CustomNote)
    }
    $targetDirName = "Backup_$timestamp$cleanNote"
    $targetPath = Join-Path $Profile.backupFolder $targetDirName

    New-Item -ItemType Directory -Path $targetPath -Force | Out-Null

    Write-Host "Creating $($Profile.name) backup in:" -ForegroundColor Cyan
    Write-Host "  -> $targetPath" -ForegroundColor White
    Write-Host ""

    $copiedFiles = @(Copy-DirectoryTree -SourceDir $Profile.saveFolder -DestDir $targetPath)
    foreach ($cf in $copiedFiles) {
        Write-Host "  + Copied: $($cf.RelativePath) ($([math]::Round($cf.Length / 1KB, 1)) KB)" -ForegroundColor Gray
    }

    $fileLines = ($copiedFiles | ForEach-Object { "$($_.RelativePath) ($($_.Length) bytes)" }) -join [Environment]::NewLine
    $infoFile = Join-Path $targetPath "backup_info.txt"
    $infoContent = @"
Game             : $($Profile.name)
Game ID          : $($Profile.id)
Backup Timestamp : $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
Note             : $CustomNote
Source Folder    : $($Profile.saveFolder)
File Count       : $($copiedFiles.Count)
Files:
$fileLines
"@
    Set-Content -Path $infoFile -Value $infoContent -Encoding UTF8

    Write-Host ""
    Write-Host "[SUCCESS] Backup complete! $($copiedFiles.Count) file(s) saved to:" -ForegroundColor Green
    Write-Host "          $targetPath" -ForegroundColor Green

    Prune-Backups -BackupFolder $Profile.backupFolder -MaxBackupsToKeep $Profile.maxBackupsToKeep
    return $true
}

function Invoke-RestoreSave {
    param(
        [Parameter(Mandatory=$true)]$Profile,
        [switch]$UseLatest,
        [string]$TargetBackupDirName = ""
    )

    if (-not (Check-GameRunning -Profile $Profile)) {
        return $false
    }

    $backups = @(Get-BackupList -BackupFolder $Profile.backupFolder)
    if ($backups.Count -eq 0) {
        Write-Host "[ERROR] No backups found in $($Profile.backupFolder)" -ForegroundColor Red
        return $false
    }

    $selectedBackup = $null
    if (-not [string]::IsNullOrWhiteSpace($TargetBackupDirName)) {
        $selectedBackup = $backups | Where-Object { $_.Name -eq $TargetBackupDirName } | Select-Object -First 1
        if (-not $selectedBackup) {
            Write-Host "[ERROR] Backup '$TargetBackupDirName' not found in $($Profile.backupFolder)." -ForegroundColor Red
            return $false
        }
    } elseif ($UseLatest) {
        $selectedBackup = $backups[0]
    } else {
        Write-Host "Available $($Profile.name) Backups in $($Profile.backupFolder):" -ForegroundColor Cyan
        Write-Host "------------------------------------------------------------" -ForegroundColor DarkCyan
        for ($i = 0; $i -lt $backups.Count; $i++) {
            $b = $backups[$i]
            $note = ""
            $infoFile = Join-Path $b.FullName "backup_info.txt"
            if (Test-Path $infoFile) {
                $lines = Get-Content $infoFile -Encoding UTF8 -ErrorAction SilentlyContinue
                $noteLine = $lines | Where-Object { $_ -match "^Note\s*:\s*(.+)$" } | Select-Object -First 1
                if ($noteLine -and $matches[1].Trim()) {
                    $note = " [Note: $($matches[1].Trim())]"
                }
            }
            $contentDir = Get-BackupContentDirectory -FolderPath $b.FullName
            $fileCount = @(Get-ChildItem -Path $contentDir -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object {
                (Get-RelativeFilePath -BaseDir $contentDir -FullPath $_.FullName) -ne "backup_info.txt"
            }).Count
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

    if ([string]::IsNullOrWhiteSpace($Profile.saveFolder)) {
        Write-Host "[ERROR] SaveFolder is not configured for $($Profile.name)." -ForegroundColor Red
        return $false
    }

    Write-Host ""
    Write-Host "Selected backup to restore: $($selectedBackup.Name)" -ForegroundColor Yellow
    Write-Host "Target save location      : $($Profile.saveFolder)" -ForegroundColor Yellow
    if (-not $Force) {
        $confirm = Read-Host "Are you sure you want to overwrite current save files? (y/N)"
        if ($confirm -notmatch "^[Yy]$") {
            Write-Host "Restore cancelled." -ForegroundColor Yellow
            return $false
        }
    }

    if (-not (Test-Path $Profile.backupFolder)) {
        New-Item -ItemType Directory -Path $Profile.backupFolder -Force | Out-Null
    }

    # Pre-restore safety snapshot
    if (Test-Path $Profile.saveFolder) {
        $currentFiles = @(Get-ChildItem -Path $Profile.saveFolder -Recurse -File -Force -ErrorAction SilentlyContinue)
        if ($currentFiles.Count -gt 0) {
            $safetyDir = Join-Path $Profile.backupFolder "Safety_PreRestore_$(Get-Date -Format "yyyy-MM-dd_HH-mm-ss")"
            [void](Copy-DirectoryTree -SourceDir $Profile.saveFolder -DestDir $safetyDir)
            Write-Host "[SAFETY] Current saves backed up to '$([System.IO.Path]::GetFileName($safetyDir))'." -ForegroundColor DarkCyan
        }
    } else {
        New-Item -ItemType Directory -Path $Profile.saveFolder -Force | Out-Null
    }

    $contentDir = Get-BackupContentDirectory -FolderPath $selectedBackup.FullName
    Write-Host "Restoring files to: $($Profile.saveFolder)" -ForegroundColor Cyan
    $restored = @(Copy-DirectoryTree -SourceDir $contentDir -DestDir $Profile.saveFolder -ExcludeRootFiles @("backup_info.txt"))
    foreach ($rf in $restored) {
        Write-Host "  <- Restored: $($rf.RelativePath)" -ForegroundColor Gray
    }

    Write-Host ""
    Write-Host "[SUCCESS] Restore complete! $($restored.Count) file(s) restored successfully." -ForegroundColor Green
    return $true
}

function Add-CustomGameProfile {
    param([Parameter(Mandatory=$true)]$Config)

    Clear-Host
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "           Add Custom Game Profile" -ForegroundColor White
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "Configure paths for any PC game. Leave blank on Name to cancel." -ForegroundColor Gray
    Write-Host ""

    $name = (Read-Host "Game Name (e.g. Dark Souls III, Elden Ring)").Trim()
    if ([string]::IsNullOrWhiteSpace($name)) {
        Write-Host "Cancelled." -ForegroundColor Yellow
        Start-Sleep -Milliseconds 700
        return $null
    }

    $saveInput = Read-Host "Save Folder Path (supports %ENV_VARS%, quotes OK)"
    $saveFolder = Expand-CleanPath $saveInput
    if ([string]::IsNullOrWhiteSpace($saveFolder)) {
        Write-Host "[ERROR] Save Folder Path is required." -ForegroundColor Red
        Read-Host "Press Enter to continue..."
        return $null
    }
    if (-not (Test-Path $saveFolder)) {
        Write-Host "[WARNING] Folder does not currently exist: $saveFolder" -ForegroundColor Yellow
        $proceed = Read-Host "Save this path anyway? (y/N)"
        if ($proceed -notmatch "^[Yy]$") {
            return $null
        }
    }

    $defaultBackupDisplay = ".\Backups\$(ConvertTo-SanitizedName $name)"
    $backupInput = Read-Host "Backup Folder Path (blank = $defaultBackupDisplay)"
    $backupFolder = Expand-CleanPath $backupInput

    $procInput = Read-Host "Process Name(s) to check while running (comma-separated, optional, e.g. DarkSoulsIII)"
    $procNames = @()
    if (-not [string]::IsNullOrWhiteSpace($procInput)) {
        $procNames = @($procInput -split ',' | ForEach-Object {
            ($_.Trim() -replace '\.exe$', '')
        } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    }

    $exeInput = Read-Host "Game .exe Path for Start Menu icon (optional)"
    $exePath = Expand-CleanPath $exeInput
    $gameDir = ""
    if (-not [string]::IsNullOrWhiteSpace($exePath)) {
        $gameDir = Split-Path -Parent $exePath
    }

    $maxInput = Read-Host "Max automated backups to keep (blank = $($Config.defaultMaxBackupsToKeep), 0 = unlimited)"
    $maxKeep = $Config.defaultMaxBackupsToKeep
    if (-not [string]::IsNullOrWhiteSpace($maxInput)) {
        $parsedMax = 0
        if ([int]::TryParse($maxInput.Trim(), [ref]$parsedMax) -and $parsedMax -ge 0) {
            $maxKeep = $parsedMax
        }
    }

    $newId = New-GameId -Name $name -ExistingGames $Config.games
    $newEntry = [PSCustomObject]@{
        id               = $newId
        name             = $name
        subtitle         = "Custom Game"
        saveFolder       = $saveFolder
        autoDetect       = $null
        backupFolder     = $backupFolder
        maxBackupsToKeep = $maxKeep
        processNames     = [string[]]$procNames
        gameDir          = $gameDir
        exeRelativePath  = ""
        exePath          = $exePath
        builtIn          = $false
    }

    $Config.games = @($Config.games) + @($newEntry)
    Save-GamesConfig -Config $Config

    Write-Host ""
    Write-Host "[SUCCESS] Added '$name' ($newId) to games.json!" -ForegroundColor Green
    Start-Sleep -Milliseconds 900
    return $newEntry
}

function Select-GameMenu {
    while ($true) {
        $config = Load-GamesConfig
        $games = @($config.games)

        Clear-Host
        Write-Host "============================================================" -ForegroundColor Cyan
        Write-Host "        Save Backup & Restore - Select a Game" -ForegroundColor White
        Write-Host "============================================================" -ForegroundColor Cyan
        Write-Host ""

        for ($i = 0; $i -lt $games.Count; $i++) {
            $g = $games[$i]
            $label = "  [$($i + 1)] $($g.name)"
            if (-not [string]::IsNullOrWhiteSpace($g.subtitle)) {
                $label += " ($($g.subtitle))"
            }
            $color = if ($g.builtIn) { "Green" } else { "Cyan" }
            Write-Host $label -ForegroundColor $color
        }

        $customChoiceNum = $games.Count + 1
        Write-Host "  [$customChoiceNum] Custom (Add paths for any game)" -ForegroundColor Yellow
        Write-Host "  [0] Exit" -ForegroundColor Gray
        Write-Host ""

        $selection = (Read-Host "Select game").Trim()
        if ($selection -eq "0") {
            return $null
        }

        $num = 0
        if ([int]::TryParse($selection, [ref]$num)) {
            if ($num -ge 1 -and $num -le $games.Count) {
                return $games[$num - 1]
            } elseif ($num -eq $customChoiceNum) {
                $created = Add-CustomGameProfile -Config $config
                if ($null -ne $created) {
                    return $created
                }
                continue
            }
        }

        Write-Host "Invalid selection. Please try again." -ForegroundColor Red
        Start-Sleep -Milliseconds 800
    }
}

function Start-GameMenu {
    param([Parameter(Mandatory=$true)]$InitialGameEntry)

    $currentId = $InitialGameEntry.id
    while ($true) {
        $config = Load-GamesConfig
        $gameEntry = Find-MatchingGame -Identifier $currentId -Games $config.games
        if ($null -eq $gameEntry) {
            return "SwitchGame"
        }

        $profile = Resolve-GameProfile -GameEntry $gameEntry -DefaultMaxBackups $config.defaultMaxBackupsToKeep
        Show-GameHeader -Profile $profile

        Write-Host "Select an option:" -ForegroundColor White
        Write-Host "  [1] Create Backup (Quick)" -ForegroundColor Green
        Write-Host "  [2] Create Backup (With Custom Note)" -ForegroundColor Green
        Write-Host "  [3] Restore LATEST Backup" -ForegroundColor Yellow
        Write-Host "  [4] Choose Backup to Restore from List" -ForegroundColor Yellow
        Write-Host "  [5] Open Save Folder in Explorer" -ForegroundColor Cyan
        Write-Host "  [6] Open Backup Folder in Explorer" -ForegroundColor Cyan
        Write-Host "  [7] Open games.json in Notepad" -ForegroundColor Cyan
        Write-Host "  [8] Switch Game" -ForegroundColor Magenta
        if (-not $profile.builtIn) {
            Write-Host "  [9] Delete Custom Game Profile" -ForegroundColor Red
        }
        Write-Host "  [0] Exit" -ForegroundColor Gray
        Write-Host ""

        $choice = (Read-Host "Choice").Trim()
        switch ($choice) {
            "1" {
                Write-Host ""
                [void](Invoke-BackupSave -Profile $profile)
                Write-Host ""
                Read-Host "Press Enter to continue..."
            }
            "2" {
                Write-Host ""
                $note = Read-Host "Enter a short note (e.g. 'before boss fight', 'checkpoint 1')"
                [void](Invoke-BackupSave -Profile $profile -CustomNote $note)
                Write-Host ""
                Read-Host "Press Enter to continue..."
            }
            "3" {
                Write-Host ""
                [void](Invoke-RestoreSave -Profile $profile -UseLatest)
                Write-Host ""
                Read-Host "Press Enter to continue..."
            }
            "4" {
                Write-Host ""
                [void](Invoke-RestoreSave -Profile $profile)
                Write-Host ""
                Read-Host "Press Enter to continue..."
            }
            "5" {
                if (-not [string]::IsNullOrWhiteSpace($profile.saveFolder) -and (Test-Path $profile.saveFolder)) {
                    Invoke-Item $profile.saveFolder
                } else {
                    Write-Host "Folder does not exist: $($profile.saveFolder)" -ForegroundColor Red
                    Read-Host "Press Enter to continue..."
                }
            }
            "6" {
                if (-not (Test-Path $profile.backupFolder)) {
                    New-Item -ItemType Directory -Path $profile.backupFolder -Force | Out-Null
                }
                Invoke-Item $profile.backupFolder
            }
            "7" {
                $cfgPath = Get-GamesConfigPath
                if (Test-Path $cfgPath) {
                    Start-Process "notepad.exe" -ArgumentList "`"$cfgPath`""
                } else {
                    Write-Host "File does not exist: $cfgPath" -ForegroundColor Red
                    Read-Host "Press Enter to continue..."
                }
            }
            "8" {
                return "SwitchGame"
            }
            "9" {
                if (-not $profile.builtIn) {
                    $confirm = Read-Host "Remove custom profile '$($profile.name)' from games.json? (Backups on disk will NOT be deleted) (y/N)"
                    if ($confirm -match "^[Yy]$") {
                        $config.games = @($config.games | Where-Object { $_.id -ne $profile.id })
                        Save-GamesConfig -Config $config
                        Write-Host "Removed '$($profile.name)'." -ForegroundColor Yellow
                        Start-Sleep -Milliseconds 800
                        return "SwitchGame"
                    }
                } else {
                    Write-Host "Invalid option." -ForegroundColor Red
                    Start-Sleep -Milliseconds 700
                }
            }
            "0" {
                return "Exit"
            }
            default {
                Write-Host "Invalid option. Try again." -ForegroundColor Red
                Start-Sleep -Milliseconds 700
            }
        }
    }
}

# ---------------- Main Routing ----------------

$config = Load-GamesConfig

if ($Action -eq "ListGames") {
    $resolved = @($config.games | ForEach-Object {
        $p = Resolve-GameProfile -GameEntry $_ -DefaultMaxBackups $config.defaultMaxBackupsToKeep
        [PSCustomObject]@{
            Id               = $p.id
            Name             = $p.name
            SaveFolder       = $p.saveFolder
            BackupFolder     = $p.backupFolder
            MaxBackupsToKeep = $p.maxBackupsToKeep
            BuiltIn          = $p.builtIn
        }
    })
    $resolved | Format-Table -AutoSize
    exit 0
}

if ($Action -eq "Backup" -or $Action -eq "Restore") {
    $targetEntry = $null
    if (-not [string]::IsNullOrWhiteSpace($Game)) {
        $targetEntry = Find-MatchingGame -Identifier $Game -Games $config.games
        if ($null -eq $targetEntry) {
            Write-Host "[ERROR] Game '$Game' not found in games.json." -ForegroundColor Red
            Write-Host "Available games: $(($config.games | ForEach-Object { $_.id }) -join ', ')" -ForegroundColor Yellow
            exit 1
        }
    } else {
        $runningGames = @(Get-RunningConfiguredGames -Games $config.games)
        if ($runningGames.Count -eq 1) {
            $targetEntry = $runningGames[0]
            Write-Host "[AUTO-DETECTED] Running game: $($targetEntry.name)" -ForegroundColor Cyan
        } else {
            $targetEntry = Select-GameMenu
            if ($null -eq $targetEntry) { exit 0 }
        }
    }

    $profile = Resolve-GameProfile -GameEntry $targetEntry -DefaultMaxBackups $config.defaultMaxBackupsToKeep
    if ($Action -eq "Backup") {
        $ok = Invoke-BackupSave -Profile $profile -CustomNote $Note
        if (-not $ok) { exit 1 }
    } else {
        if ($Latest) {
            $ok = Invoke-RestoreSave -Profile $profile -UseLatest
        } elseif (-not [string]::IsNullOrWhiteSpace($BackupName)) {
            $ok = Invoke-RestoreSave -Profile $profile -TargetBackupDirName $BackupName
        } else {
            $ok = Invoke-RestoreSave -Profile $profile
        }
        if (-not $ok) { exit 1 }
    }
    exit 0
}

# Interactive Menu Flow: Game Selector first
$initialEntry = $null
if (-not [string]::IsNullOrWhiteSpace($Game)) {
    $initialEntry = Find-MatchingGame -Identifier $Game -Games $config.games
    if ($null -eq $initialEntry) {
        Write-Host "[WARNING] Game '$Game' not found in games.json. Opening game selector..." -ForegroundColor Yellow
        Start-Sleep -Seconds 1
    }
}

while ($true) {
    if ($null -eq $initialEntry) {
        $selected = Select-GameMenu
        if ($null -eq $selected) {
            Write-Host "Goodbye!" -ForegroundColor Cyan
            break
        }
    } else {
        $selected = $initialEntry
        $initialEntry = $null
    }

    $nav = Start-GameMenu -InitialGameEntry $selected
    if ($nav -eq "Exit") {
        Write-Host "Goodbye!" -ForegroundColor Cyan
        break
    }
}
