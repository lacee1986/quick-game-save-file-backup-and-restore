<div align="center">

# 🛡️ Save Backup & Restore

**Zero-dependency Windows multi-game save-file protection for PC (Steam & Custom Games)**  
Single entry point with built-in **Days Gone** *(Survival II / Permadeath)*, **Mortal Shell 2** *(Boss & Achievement Runs)*, and **Custom Game** support

<p>
  <a href="https://github.com/lacee1986/quick-game-save-file-backup-and-restore/releases/latest"><img src="https://img.shields.io/github/v/release/lacee1986/quick-game-save-file-backup-and-restore?style=for-the-badge&color=2EA44F" alt="Latest Release" /></a>
  <a href="./LICENSE"><img src="https://img.shields.io/github/license/lacee1986/quick-game-save-file-backup-and-restore?style=for-the-badge&color=blue" alt="License: MIT" /></a>
  <img src="https://img.shields.io/badge/Platform-Windows%2010%2F11-0078D6?style=for-the-badge&logo=windows&logoColor=white" alt="Platform: Windows 10/11" />
  <img src="https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?style=for-the-badge&logo=powershell&logoColor=white" alt="PowerShell 5.1+" />
  <img src="https://img.shields.io/badge/Store-Steam%20%26%20Any%20PC%20Game-1B2838?style=for-the-badge&logo=steam&logoColor=white" alt="Store: Steam and Any PC Game" />
  <img src="https://img.shields.io/badge/Dependencies-None-2EA44F?style=for-the-badge" alt="Dependencies: None" />
</p>

<p>
  <img src="https://img.shields.io/badge/Days%20Gone-Survival%20II%20%2F%20Permadeath-C9510C?style=for-the-badge" alt="Days Gone" />
  <img src="https://img.shields.io/badge/Mortal%20Shell%202-Boss%20%26%20Achievement%20Runs-8B1E3F?style=for-the-badge" alt="Mortal Shell 2" />
  <img src="https://img.shields.io/badge/Custom%20Games-Any%20Save%20Folder-6E40C9?style=for-the-badge" alt="Custom Games" />
</p>

<p>
  <a href="#-screenshots">📸 Screenshots</a> •
  <a href="#-features">✨ Features</a> •
  <a href="#-quick-start">🚀 Quick Start</a> •
  <a href="#-supported-games--custom-profiles">🎮 Games & Custom Profiles</a> •
  <a href="#-configuration">⚙️ Configuration</a> •
  <a href="#-cli--hotkeys">💻 CLI & Hotkeys</a> •
  <a href="#-safety">🛡️ Safety</a> •
  <a href="#-project-structure">📁 Project Structure</a> •
  <a href="#-license">📄 License</a>
</p>

</div>

---

## 📸 Screenshots

**Game Selector (Single Entry Point)**

![Game Selector](./assets/game-selector.png)

**Per-Game Backup & Restore Menu**

![Game Action Menu](./assets/game-menu.png)

---

## ✨ Features

- **🎯 Single Entry Point** — Launch [`Save_Backup_Restore.bat`](./Save_Backup_Restore.bat) and immediately pick **Days Gone**, **Mortal Shell 2**, or **Custom** to add any PC game on the fly.
- **➕ Guided Custom Game Wizard** — Add any game from the selector by entering its name, save folder (`%ENV_VARS%` supported), optional custom backup destination, process name(s), and `.exe` icon path. Saved directly to `games.json`.
- **🔍 Zero-Config Auto-Detection** — Automatically locates Steam save folders under `%LOCALAPPDATA%` and creates your local `games.json` from [`games.example.json`](./games.example.json) on first run.
- **🧯 Pre-Restore Safety Snapshots** — Every restore automatically snapshots your current saves into `Safety_PreRestore_<timestamp>` *before* overwriting anything.
- **🚦 Running-Game Guard** — Checks configured process names (`DaysGone`, `MortalShell2`, `MortalShell2-Win64-Shipping`, `Sparta`, or your custom game's `.exe`) and warns before restoring over live memory state.
- **🏷️ Custom Notes & Recursive Support** — Tag backups with readable labels (e.g. `before_sawmill_horde`, `Boss Attempt 1`) and back up flat or nested save folders cleanly with `backup_info.txt` manifests.
- **🧹 Non-Destructive Retention** — `MaxBackupsToKeep` only prunes automated `Backup_*` folders; manual folders and `Safety_PreRestore_*` snapshots are never touched.
- **📌 Native Windows Start Menu Shortcuts** — Run [`Install_Start_Menu_Shortcut.bat`](./Install_Start_Menu_Shortcut.bat) to add **Save Backup & Restore** plus per-game **Quick Backup** shortcuts with official game icons.

### How It Works

```mermaid
flowchart LR
    A["Launch Save_Backup_Restore.bat"] --> B{"games.json exists?"}
    B -- "No" --> C["Copy games.example.json to games.json"]
    B -- "Yes" --> D["Load game profiles"]
    C --> D
    D --> E["Game Selector: 1 Days Gone / 2 Mortal Shell 2 / 3 Custom"]
    E -- "3 Custom" --> F["Custom Game Wizard -> Save to games.json"]
    F --> G["Game Action Menu"]
    E -- "1 or 2 or Saved Game" --> G
    G -- "Backup" --> H["Recursive copy to Backup_<timestamp>_<note>"]
    H --> I["Write backup_info.txt & prune old Backup_*"]
    G -- "Restore" --> J{"Game process running?"}
    J -- "Yes" --> K["Warn & confirm before overwrite"]
    J -- "No" --> L["Snapshot current saves to Safety_PreRestore_<timestamp>"]
    K --> L
    L --> M["Restore selected backup to SaveFolder"]
```

---

## 🚀 Quick Start

1. **Download or clone** this repository anywhere on your PC (for example `D:\Tools\SaveBackupAndRestore`):
   - **Option A — ZIP**: Grab the archive from the [Latest Release](https://github.com/lacee1986/quick-game-save-file-backup-and-restore/releases/latest) page and extract it.
   - **Option B — Git**:
     ```powershell
     git clone https://github.com/lacee1986/quick-game-save-file-backup-and-restore.git
     ```

> [!IMPORTANT]
> **Windows Downloaded ZIP Notice**: Windows marks `.bat` and `.ps1` files downloaded in a `.zip` from the internet, which can trigger a *"Windows protected your PC"* SmartScreen prompt. Before extracting, right-click the downloaded `.zip` → **Properties** → check **Unblock** → **Apply** (or click **More info → Run anyway** on first launch).

2. **Double-click [`Save_Backup_Restore.bat`](./Save_Backup_Restore.bat)**:
   - On first run, it automatically copies [`games.example.json`](./games.example.json) → `games.json`.
   - Choose **`[1]` Days Gone**, **`[2]` Mortal Shell 2**, or **`[3]` Custom** to add your own game.
   - Built-in games auto-detect your `%LOCALAPPDATA%` save folder and store backups under `.\Backups\<Game Name>` unless you configure another path.
3. **Install Start Menu shortcuts (optional)**:
   - Double-click [`Install_Start_Menu_Shortcut.bat`](./Install_Start_Menu_Shortcut.bat) to create **Save Backup & Restore** and per-game **Quick Backup** shortcuts in your Windows Start Menu.
   - Press **Win**, search `Save Backup & Restore` or `<Game> Quick Backup`, right-click, and select **Pin to Start**.

> [!TIP]
> Local `games.json` and `Backups/` are excluded by [`.gitignore`](./.gitignore), so your Steam ID, Windows username, custom games, and save backups stay private on your machine.

---

## 🎮 Supported Games & Custom Profiles

| Option | Profile | Primary Use Case | Save Folder Detection | Default Backup Location |
| :--- | :--- | :--- | :--- | :--- |
| **`[1]`** | **Days Gone** | Survival II / Permadeath | Auto-detects `%LOCALAPPDATA%\BendGame\Saved\<SteamID>\SaveGames` | `.\Backups\Days Gone` |
| **`[2]`** | **Mortal Shell 2** | Boss & Achievement Runs *(e.g. "No You Still Can't Win")* | Auto-detects `%LOCALAPPDATA%\MortalShell2\Saved\SaveGames` *(or `Sparta`)* | `.\Backups\Mortal Shell 2` |
| **`[3]`** | **Custom** | Any PC game *(Steam, Epic, GOG, indie, etc.)* | Guided prompt (supports `%ENV_VARS%` and nested folders) | `.\Backups\<Game Name>` *(or custom path)* |

<details>
<summary><strong>Interactive Console Flow Preview</strong></summary>

```text
============================================================
        Save Backup & Restore - Select a Game
============================================================

  [1] Days Gone (Survival II / Permadeath)
  [2] Mortal Shell 2 (Boss & Achievement Runs)
  [3] Custom (Add paths for any game)
  [0] Exit

Select game: 2
```

Once a game is selected:

```text
============================================================
  Mortal Shell 2 (Boss & Achievement Runs) - Save Backup & Restore
============================================================
Save Folder   : C:\Users\<You>\AppData\Local\MortalShell2\Saved\SaveGames
Backup Folder : .\Backups\Mortal Shell 2
============================================================

Select an option:
  [1] Create Backup (Quick)
  [2] Create Backup (With Custom Note)
  [3] Restore LATEST Backup
  [4] Choose Backup to Restore from List
  [5] Open Save Folder in Explorer
  [6] Open Backup Folder in Explorer
  [7] Open games.json in Notepad
  [8] Switch Game
  [0] Exit
```

*(Custom game profiles also include `[9] Delete Custom Game Profile`, which removes the entry from `games.json` without deleting backups on disk.)*

</details>

<details>
<summary><strong>Key Save Files (Days Gone & Mortal Shell 2)</strong></summary>

- **Days Gone**
  - `permadeathact.sav` & `permadeathactmanual.sav` — Permadeath mode progress and manual save state.
  - `checkpoint.sav` — Latest checkpoint during missions or encounters.
  - `profile.sav` — General player profile, trophies, and unlockables.
  - `autosave01.sav` – `autosave05.sav` — Standard autosave rotation slots.
- **Mortal Shell 2**
  - `WorldState_0.sav` / `WorldState_1.sav` & `WorldState_Backup_0_*.sav` — Active world/character states and built-in rolling backups.
  - `MetaSaveGame.sav` — Meta progression and unlock state.
  - `SpartaGameSettings.sav` — Game configuration and preferences.
  - `steam_autocloud.vdf` — Steam Cloud sync metadata.

</details>

---

## ⚙️ Configuration

All game profiles live in your local `games.json` (bootstrapped from [`games.example.json`](./games.example.json)). You can add games via option **`[3]` Custom** in the menu, or edit `games.json` directly from option **`[7]`**.

| Field | Default When Blank | Description |
| :--- | :--- | :--- |
| `id` | Auto-slugified from `name` | Unique identifier used with `-Game` on the CLI (e.g. `days-gone`, `mortal-shell-2`). |
| `name` | *(required)* | Display name in menus and Start Menu shortcuts. |
| `saveFolder` | Uses `autoDetect` if configured | Path to your game's save directory (supports `%ENV_VARS%`, flat or nested folders). |
| `backupFolder` | `.\Backups\<name>` | Absolute path (e.g. `D:\Backups\Mortal Shell 2`) or relative path under this folder. |
| `maxBackupsToKeep` | `30` | Maximum automated `Backup_*` folders to keep (`0` = keep all indefinitely). |
| `processNames` | `[]` | Process names (without `.exe`) checked before restore and used for running-game auto-detection. |
| `gameDir` / `exeRelativePath` / `exePath` | Steam default paths for built-in games | Optional path to the game executable used for Start Menu shortcut icons. |

> [!NOTE]
> **Custom Steam Library**: If Days Gone or Mortal Shell 2 is installed outside `C:\Program Files (x86)\Steam\steamapps\common`, update `gameDir` in `games.json` and re-run [`Install_Start_Menu_Shortcut.bat`](./Install_Start_Menu_Shortcut.bat) to attach the game icon.

---

## 💻 CLI & Hotkeys

[`SaveBackup.ps1`](./SaveBackup.ps1) supports full command-line automation for **Stream Deck**, **AutoHotkey**, or custom shortcuts:

| Parameter | Type | Description |
| :--- | :--- | :--- |
| `-Action` | `Menu` \| `Backup` \| `Restore` \| `ListGames` | Operation to execute (defaults to `Menu`). |
| `-Game` | `string` | Target game `id` or `name` (e.g. `days-gone`, `"Mortal Shell 2"`). If omitted on `Backup`/`Restore`, auto-detects if one configured game is running, otherwise opens the selector. |
| `-Note` | `string` | Optional label appended to `Backup_<timestamp>_<note>`. |
| `-Latest` | `switch` | Restores the newest backup when `-Action Restore` is used. |
| `-BackupName` | `string` | Restores a specific backup directory by exact name. |
| `-Force` | `switch` | Skips confirmation prompts (running-game warning and overwrite confirmation). |

**Examples:**

```powershell
# List all configured games and resolved SaveFolder / BackupFolder paths
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\SaveBackup.ps1" -Action ListGames

# 1-click tagged backup for Mortal Shell 2
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\SaveBackup.ps1" -Game "mortal-shell-2" -Action Backup -Note "Before_Boss"

# Backup whichever configured game is currently running
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\SaveBackup.ps1" -Action Backup

# Restore the latest Days Gone backup without prompts (ensure game is closed)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\SaveBackup.ps1" -Game "days-gone" -Action Restore -Latest -Force

# Install only the unified Start Menu launcher (skip per-game Quick Backup shortcuts)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Install_Start_Menu_Shortcut.ps1" -NoQuickBackups
```

---

## 🛡️ Safety

1. **Pre-Restore Safety Snapshots** — Every restore first snapshots your existing `SaveFolder` contents into `Safety_PreRestore_<timestamp>`, so picking the wrong backup is always reversible.
2. **Running Process Guard** — Checks active processes from `processNames` before overwriting save files.
3. **Backup Manifests (`backup_info.txt`)** — Records the game name, ID, timestamp, custom note, source path, file count, and exact byte sizes.
4. **Custom Folder Preservation** — Automatic pruning only targets folders prefixed with `Backup_`. Manually named folders (e.g. `Before Nameless Captive`) and `Safety_PreRestore_*` snapshots are never deleted.

> [!WARNING]
> **Avoid Restoring Mid-Session**: Exit to the Main Menu (or close the game completely) before restoring a save. Otherwise, the game's in-memory state or Steam Cloud sync may overwrite the restored files on exit.

### Backup Directory Layout

```text
Backups/
├── Days Gone/
│   └── Backup_2026-10-07_09-15-00_before_sawmill_horde/
│       ├── backup_info.txt
│       └── permadeathact.sav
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
├── .gitignore                        # Ignores local games.json, Backups/, *.sav, *.lnk
├── LICENSE                           # MIT License
├── README.md                         # Documentation
├── assets/
│   ├── game-selector.png             # Game selector screenshot
│   └── game-menu.png                 # Per-game backup/restore menu screenshot
├── games.example.json                # Default multi-game profile template
├── SaveBackup.ps1                    # Unified multi-game backup, restore & selector engine
├── Save_Backup_Restore.bat           # Single entry point launcher
├── Install_Start_Menu_Shortcut.ps1   # Start Menu & optional Quick Backup shortcut installer
└── Install_Start_Menu_Shortcut.bat   # Shortcut installer launcher
```

---

## 📄 License

Distributed under the MIT License. See [`LICENSE`](./LICENSE) for details.
