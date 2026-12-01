<div align="center">

# 🛡️ Save Backup & Restore

**Zero-dependency Windows save-file protection for high-stakes PC (Steam) runs**  
Built for **Days Gone** *(Survival II / Permadeath)* and **Mortal Shell 2** *(Boss & Achievement Runs)*

<p>
  <img src="https://img.shields.io/badge/Platform-Windows%2010%2F11-0078D6?style=for-the-badge&logo=windows&logoColor=white" alt="Platform: Windows 10/11" />
  <img src="https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?style=for-the-badge&logo=powershell&logoColor=white" alt="PowerShell 5.1+" />
  <img src="https://img.shields.io/badge/Store-Steam%20PC-1B2838?style=for-the-badge&logo=steam&logoColor=white" alt="Store: Steam PC" />
  <img src="https://img.shields.io/badge/Dependencies-None-2EA44F?style=for-the-badge" alt="Dependencies: None" />
</p>

<p>
  <img src="https://img.shields.io/badge/Days%20Gone-Survival%20II%20%2F%20Permadeath-C9510C?style=for-the-badge" alt="Days Gone" />
  <img src="https://img.shields.io/badge/Mortal%20Shell%202-Boss%20%26%20Achievement%20Runs-8B1E3F?style=for-the-badge" alt="Mortal Shell 2" />
</p>

<p>
  <a href="#-features">✨ Features</a> •
  <a href="#-quick-start">🚀 Quick Start</a> •
  <a href="#-supported-games">🎮 Supported Games</a> •
  <a href="#-configuration">⚙️ Configuration</a> •
  <a href="#-cli--hotkeys">💻 CLI & Hotkeys</a> •
  <a href="#-safety">🛡️ Safety</a> •
  <a href="#-project-structure">📁 Project Structure</a>
</p>

</div>

---

## ✨ Features

- **⚡ 1-Click Alt-Tab Backups** — Dedicated quick-backup batch launchers snapshot every active `.sav` file in under a second right before a boss arena or permadeath encounter.
- **🔍 Zero-Config Auto-Detection** — Automatically locates your Steam save folders under `%LOCALAPPDATA%` and creates local `config.ini` / `config_ms2.ini` files from tracked templates on first launch.
- **🧯 Pre-Restore Safety Snapshots** — Every restore automatically creates a `Safety_PreRestore_<timestamp>` backup of your current saves *before* overwriting anything.
- **🚦 Running-Game Guard** — Detects active game processes (`DaysGone.exe`, `MortalShell2.exe`, `MortalShell2-Win64-Shipping.exe`, `Sparta.exe`) and warns you before restoring over live memory state.
- **🏷️ Custom Checkpoint Notes & Metadata** — Tag backups with readable notes (e.g. `before_sawmill_horde`, `Boss Attempt 1`) and inspect per-backup `backup_info.txt` manifests.
- **🧹 Non-Destructive Retention** — `MaxBackupsToKeep` prunes only automated `Backup_*` folders; manually named folders are never touched.
- **📌 Native Windows Shortcuts** — Built-in installers create Start Menu (and optional Desktop) shortcuts stamped with the official game executable icons.

### How It Works

```mermaid
flowchart LR
    A["Launch Backup or Restore"] --> B{"Local config exists?"}
    B -- "No" --> C["Copy *.example.ini to local config"]
    B -- "Yes" --> D["Load INI + expand %ENV_VARS%"]
    C --> D
    D --> E{"SaveFolder set & valid?"}
    E -- "No" --> F["Auto-detect in %LOCALAPPDATA%"]
    E -- "Yes" --> G{"Action"}
    F --> G
    G -- "Backup" --> H["Copy files to Backup_<timestamp>_<note>"]
    H --> I["Write backup_info.txt & prune old Backup_*"]
    G -- "Restore" --> J{"Game process running?"}
    J -- "Yes" --> K["Warn & confirm before overwrite"]
    J -- "No" --> L["Snapshot current saves to Safety_PreRestore_<timestamp>"]
    K --> L
    L --> M["Restore selected backup to SaveFolder"]
```

---

## 🚀 Quick Start

1. **Download or clone** this repository anywhere on your PC (for example `D:\Tools\SaveBackupAndRestore`).
2. **Run a launcher** for your game:
   - **Days Gone**: Double-click [`DaysGone_Backup_Restore.bat`](./DaysGone_Backup_Restore.bat) or [`Quick_Backup.bat`](./Quick_Backup.bat).
   - **Mortal Shell 2**: Double-click [`MortalShell2_Backup_Restore.bat`](./MortalShell2_Backup_Restore.bat) or [`Quick_Backup_MS2.bat`](./Quick_Backup_MS2.bat).
   - On first run, the script automatically copies [`config.example.ini`](./config.example.ini) → `config.ini` (or [`config_ms2.example.ini`](./config_ms2.example.ini) → `config_ms2.ini`), auto-detects your Steam save folder, and stores backups under `.\Backups\Days Gone` or `.\Backups\Mortal Shell 2`.
3. **Install Start Menu shortcuts (optional)**:
   - Run [`Install_Start_Menu_Shortcut.bat`](./Install_Start_Menu_Shortcut.bat) (Days Gone) or [`Install_MS2_Shortcuts.bat`](./Install_MS2_Shortcuts.bat) (Mortal Shell 2).
   - Press **Win**, search the game name, right-click a shortcut, and choose **Pin to Start** for one-click access while gaming.

> [!TIP]
> Local `config.ini`, `config_ms2.ini`, and `Backups/` are ignored by [`.gitignore`](./.gitignore), so your Steam ID, Windows username, and save files stay private on your machine.

---

## 🎮 Supported Games

| Game | Primary Use Case | Auto-Detected Save Path | Interactive Menu | 1-Click Backup / Restore | Shortcut Installer | Config Template |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Days Gone** | Survival II / Permadeath | `%LOCALAPPDATA%\BendGame\Saved\<SteamID>\SaveGames` | [`DaysGone_Backup_Restore.bat`](./DaysGone_Backup_Restore.bat) | [`Quick_Backup.bat`](./Quick_Backup.bat) / [`Quick_Restore.bat`](./Quick_Restore.bat) | [`Install_Start_Menu_Shortcut.bat`](./Install_Start_Menu_Shortcut.bat) | [`config.example.ini`](./config.example.ini) |
| **Mortal Shell 2** | Boss & Achievement Runs | `%LOCALAPPDATA%\MortalShell2\Saved\SaveGames` *(or `Sparta`)* | [`MortalShell2_Backup_Restore.bat`](./MortalShell2_Backup_Restore.bat) | [`Quick_Backup_MS2.bat`](./Quick_Backup_MS2.bat) / [`Quick_Restore_MS2.bat`](./Quick_Restore_MS2.bat) | [`Install_MS2_Shortcuts.bat`](./Install_MS2_Shortcuts.bat) | [`config_ms2.example.ini`](./config_ms2.example.ini) |

### 🏍️ Days Gone

| Launcher | What It Does |
| :--- | :--- |
| [`DaysGone_Backup_Restore.bat`](./DaysGone_Backup_Restore.bat) | Opens the full interactive console menu (Quick Backup, Custom Note, Restore Latest, Pick from History, Open Folders, Edit `config.ini`). |
| [`Quick_Backup.bat`](./Quick_Backup.bat) | Immediately creates a timestamped backup and pauses to show copied file sizes. |
| [`Quick_Restore.bat`](./Quick_Restore.bat) | Checks if `DaysGone` is running, asks for confirmation, takes a safety snapshot, and restores the latest backup. |
| [`Install_Start_Menu_Shortcut.bat`](./Install_Start_Menu_Shortcut.bat) | Adds **Days Gone Save Backup** and **Days Gone Quick Backup** to your Windows Start Menu using `DaysGone.exe` for the icon. |

<details>
<summary><strong>Key Days Gone Permadeath Save Files</strong></summary>

- **`permadeathact.sav`** & **`permadeathactmanual.sav`** — Permadeath mode progress and manual save state.
- **`checkpoint.sav`** — Latest checkpoint during missions or encounters.
- **`profile.sav`** — General player profile, trophies, and unlockables.
- **`autosave01.sav` – `autosave05.sav`** — Standard autosave rotation slots.

</details>

### ⚔️ Mortal Shell 2

Tailored for boss attempts and no-death / achievement runs (such as *"No You Still Can't Win"*):

| Launcher | What It Does |
| :--- | :--- |
| [`MortalShell2_Backup_Restore.bat`](./MortalShell2_Backup_Restore.bat) | Opens the full interactive console menu (Quick Backup, Custom Note, Restore Latest, Pick from History, Open Folders, Edit `config_ms2.ini`). |
| [`Quick_Backup_MS2.bat`](./Quick_Backup_MS2.bat) | Immediately backs up all save files right before entering a boss encounter. |
| [`Quick_Restore_MS2.bat`](./Quick_Restore_MS2.bat) | Checks for running `MortalShell2` / `Sparta` processes, asks for confirmation, takes a safety snapshot, and restores the latest backup. |
| [`Install_MS2_Shortcuts.bat`](./Install_MS2_Shortcuts.bat) | Adds **Mortal Shell 2 Save Backup** and **Mortal Shell 2 Quick Backup** to your Start Menu, plus a **Mortal Shell 2 Quick Backup** Desktop shortcut. |

<details>
<summary><strong>Typical Mortal Shell 2 Save Files</strong></summary>

- **`WorldState_0.sav`** / **`WorldState_1.sav`** & **`WorldState_Backup_0_*.sav`** — Active world/character states and built-in rolling backups.
- **`MetaSaveGame.sav`** — Meta progression and unlock state.
- **`SpartaGameSettings.sav`** — Game configuration and preferences.
- **`steam_autocloud.vdf`** — Steam Cloud sync metadata.

</details>

<details>
<summary><strong>Interactive Menu Preview</strong></summary>

```text
============================================================
     Mortal Shell 2 - Save Backup & Restore Utility
============================================================
Save Folder   : C:\Users\<You>\AppData\Local\MortalShell2\Saved\SaveGames
Backup Folder : .\Backups\Mortal Shell 2
============================================================

Select an option:
  [1] Create Backup (Quick)
  [2] Create Backup (With Custom Note, e.g. 'Boss Attempt 1')
  [3] Restore LATEST Backup
  [4] Choose Backup to Restore from List
  [5] Open Save Folder in Explorer
  [6] Open Backup Folder in Explorer
  [7] Open config_ms2.ini in Notepad
  [0] Exit
```

</details>

---

## ⚙️ Configuration

Edit your local `config.ini` (Days Gone) or `config_ms2.ini` (Mortal Shell 2) at any time from option `[7]` in the interactive menu or in any text editor.

| Setting | Default When Blank | Supported Values | Description |
| :--- | :--- | :--- | :--- |
| `SaveFolder` | Auto-detected in `%LOCALAPPDATA%` | Absolute path, supports `%ENV_VARS%` | Source folder containing your `.sav` files. |
| `BackupFolder` | `.\Backups\Days Gone` or `.\Backups\Mortal Shell 2` | Absolute path or path relative to repo folder, supports `%ENV_VARS%` | Destination folder where backup snapshots are stored. |
| `MaxBackupsToKeep` | `30` | Integer (`0` = unlimited) | Maximum number of automated `Backup_*` folders to retain. |
| `GameDir` | Default Steam path (`Days Gone` or `Sparta`) | Absolute path, supports `%ENV_VARS%` | Game install directory used by the shortcut installers to locate the `.exe` icon. |

```ini
[Settings]
; Leave empty to auto-detect, or specify a custom path (supports %ENV_VARS%)
SaveFolder=

; Absolute path (e.g. D:\Backups\Mortal Shell 2) or relative to this folder
; Leave empty to default to .\Backups\Mortal Shell 2
BackupFolder=

; Number of recent automated backups to keep (0 = keep all without deleting old ones)
MaxBackupsToKeep=30

; Optional: Game install folder used by the Start Menu shortcut installer for the game icon
GameDir=C:\Program Files (x86)\Steam\steamapps\common\Sparta
```

> [!NOTE]
> **Custom Steam Library**: If your game is installed on another drive (e.g. `D:\SteamLibrary\steamapps\common\Sparta`), set `GameDir` in `config.ini` / `config_ms2.ini` and re-run the shortcut installer so Windows attaches the game icon.

---

## 💻 CLI & Hotkeys

Both [`DaysGoneBackup.ps1`](./DaysGoneBackup.ps1) and [`MortalShell2Backup.ps1`](./MortalShell2Backup.ps1) accept PowerShell parameters for **Stream Deck**, **AutoHotkey**, or scripted workflows:

| Parameter | Type | Description |
| :--- | :--- | :--- |
| `-Action` | `Backup` \| `Restore` \| `Menu` | Operation to run (defaults to `Menu`). |
| `-Note` | `string` | Optional label appended to the backup folder name (`Backup_<timestamp>_<note>`). |
| `-Latest` | `switch` | Automatically selects the newest backup when `-Action Restore` is used. |
| `-BackupName` | `string` | Restores a specific backup folder by exact directory name. |
| `-Force` | `switch` | Skips confirmation prompts (including the running-game warning and overwrite confirmation). |

**Examples:**

```powershell
# Create a tagged backup before a boss fight
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\MortalShell2Backup.ps1" -Action Backup -Note "Before_Boss"

# Restore the latest Days Gone backup silently (use with caution while game is closed)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\DaysGoneBackup.ps1" -Action Restore -Latest -Force

# Restore a specific named backup folder
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\MortalShell2Backup.ps1" -Action Restore -BackupName "Backup_2026-10-07_10-24-22_Before_Boss"

# Install Mortal Shell 2 Start Menu shortcuts only (skip Desktop shortcut) with a custom Steam path
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Create_MS2_Shortcuts.ps1" -IncludeDesktop:$false -GameDir "D:\SteamLibrary\steamapps\common\Sparta"
```

---

## 🛡️ Safety

1. **Pre-Restore Safety Snapshots** — Every restore first copies your current `SaveFolder` contents into `Safety_PreRestore_<timestamp>`, so choosing the wrong backup is always reversible.
2. **Running Process Guard** — Checks for `DaysGone` (Days Gone) or `MortalShell2`, `MortalShell2-Win64-Shipping`, and `Sparta` (Mortal Shell 2) before overwriting any save files.
3. **Backup Manifests (`backup_info.txt`)** — Each automated backup records the game, timestamp, custom note, source directory, file count, and exact byte sizes.
4. **Custom Folder Preservation** — Automatic pruning only targets folders prefixed with `Backup_`. Any manually named folders (e.g. `Before Nameless Captive`) and `Safety_PreRestore_*` snapshots are left untouched.

> [!WARNING]
> **Avoid Restoring Mid-Session**: Exit to the Main Menu (or close the game completely) before restoring a save. Otherwise, the game's in-memory state or Steam Cloud sync may overwrite the restored `.sav` files on exit.

### Backup Directory Layout

```text
Backups/
└── Mortal Shell 2/
    ├── Backup_2026-10-07_10-24-22_Before_Boss/
    │   ├── backup_info.txt
    │   ├── MetaSaveGame.sav
    │   └── WorldState_0.sav
    ├── Before Nameless Captive/               # Manual folder (never pruned)
    └── Safety_PreRestore_2026-10-07_10-30-05/ # Auto-created before each restore
```

---

## 📁 Project Structure

```text
SaveBackupAndRestore/
├── .gitignore                        # Ignores local config*.ini, Backups/, *.sav, *.lnk
├── README.md                         # Documentation
├── config.example.ini                # Days Gone configuration template
├── config_ms2.example.ini            # Mortal Shell 2 configuration template
├── DaysGoneBackup.ps1                # Days Gone core backup & restore engine
├── DaysGone_Backup_Restore.bat       # Days Gone interactive menu launcher
├── Quick_Backup.bat                  # Days Gone 1-click backup
├── Quick_Restore.bat                 # Days Gone 1-click restore (latest)
├── Create_Start_Menu_Shortcuts.ps1   # Days Gone Windows Start Menu shortcut installer
├── Install_Start_Menu_Shortcut.bat   # Days Gone shortcut installer launcher
├── MortalShell2Backup.ps1            # Mortal Shell 2 core backup & restore engine
├── MortalShell2_Backup_Restore.bat   # Mortal Shell 2 interactive menu launcher
├── Quick_Backup_MS2.bat              # Mortal Shell 2 1-click backup
├── Quick_Restore_MS2.bat             # Mortal Shell 2 1-click restore (latest)
├── Create_MS2_Shortcuts.ps1          # Mortal Shell 2 Start Menu & Desktop shortcut installer
└── Install_MS2_Shortcuts.bat         # Mortal Shell 2 shortcut installer launcher
```
