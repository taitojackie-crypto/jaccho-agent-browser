---
name: jaccho-agent-browser
description: |
  Jaccho's optimized Chrome debugging setup for agent-browser automation.
  Features incremental profile sync to skill's user-data folder for fast subsequent starts.
  
  Use when:
  - Starting Chrome with CDP for agent-browser
  - Need to preserve login states across sessions
  - Want fast startup after first run (incremental sync)
  - Cross-platform browser automation (Windows/macOS/Linux)
  
  Triggers: chrome debug, agent-browser, CDP, remote debugging, browser automation,
  chrome-debug-default, jaccho-agent-browser
---

# Jaccho Agent Browser

Optimized Chrome debugging configuration with **incremental profile sync** for lightning-fast subsequent starts.

## Key Features

- ⚡ **Incremental Profile Sync** - First run copies profile, subsequent runs only sync changes
- 💾 **Persistent User Data** - Profile stored in skill's `user-data/` folder
- 🔒 **Login State Preserved** - Stay logged in to X.com, 小红书, etc.
- 🖥️ **Cross-Platform** - Windows, macOS, Linux support
- 🎯 **Smart Port Detection** - Reuses existing debugging port if available

## Directory Structure

```
jaccho-agent-browser/
├── SKILL.md              # This file
├── scripts/
│   ├── start-chrome-debug.ps1   # Main script (incremental sync)
│   ├── check-debug-port.ps1     # Port checker
│   └── stop-chrome.ps1          # Chrome stopper
└── user-data/            # Your Chrome profile (persistent)
    ├── Default/          # Chrome profile data
    ├── Local State
    └── ...
```

## Quick Start

```powershell
# Navigate to skill directory
cd ~/.agents/skills/jaccho-agent-browser

# Start Chrome with debugging (first run: full copy, subsequent: incremental)
.\scripts\start-chrome-debug.ps1

# Use agent-browser
agent-browser --cdp 9222 open https://x.com
```

**First run:** Copies your Chrome profile (~30-60s depending on size)
**Subsequent runs:** Only syncs changed files (~2-5s)

## How It Works

### Profile Sync Strategy

```powershell
# First run: Full copy
Source: %LOCALAPPDATA%\Google\Chrome\User Data
Target: skill-dir\user-data\
Excludes: Code Cache, GPUCache, Cache, blob_storage (to save space/time)

# Subsequent runs: Incremental (only newer/changed files)
robocopy /XO  # Exclude older files
```

### Workflow

```
┌─────────────────┐     ┌──────────────────┐     ┌─────────────────┐
│  Check if port  │────▶│  Port available? │────▶│  Use existing   │
│  9222 is open   │     │                  │     │  connection     │
└─────────────────┘     └──────────────────┘     └─────────────────┘
                                │
                                ▼ (No)
                       ┌──────────────────┐
                       │ Chrome running?  │
                       └──────────────────┘
                                │
                    ┌───────────┴───────────┐
                    ▼                       ▼
              (Yes - Ask to        (No - Continue)
               restart)                    │
                    │                       ▼
                    ▼              ┌──────────────────┐
            Stop Chrome            │ Sync profile     │
                                   │ (incremental)    │
                                   └──────────────────┘
                                            │
                                            ▼
                                   ┌──────────────────┐
                                   │ Start Chrome     │
                                   │ with debugging   │
                                   └──────────────────┘
```

## Commands

### Start Chrome

```powershell
# Default (incremental sync)
.\scripts\start-chrome-debug.ps1

# Force full resync (if profile corrupted)
.\scripts\start-chrome-debug.ps1 -FullSync

# Force restart (close existing Chrome)
.\scripts\start-chrome-debug.ps1 -ForceRestart

# Custom port
.\scripts\start-chrome-debug.ps1 -Port 9223

# Specify Chrome path
.\scripts\start-chrome-debug.ps1 -ChromePath "C:\Program Files\Google\Chrome\Application\chrome.exe"
```

### Check Port

```powershell
.\scripts\check-debug-port.ps1
# or
.\scripts\check-debug-port.ps1 -Port 9223
```

### Stop Chrome

```powershell
.\scripts\stop-chrome.ps1

# Force kill
.\scripts\stop-chrome.ps1 -Force
```

## Cross-Platform

| Platform | Chrome Profile Source | User Data Target |
|----------|----------------------|------------------|
| Windows | `%LOCALAPPDATA%\Google\Chrome\User Data` | `skill/user-data/` |
| macOS | `~/Library/Application Support/Google/Chrome` | `skill/user-data/` |
| Linux | `~/.config/google-chrome` | `skill/user-data/` |

## Troubleshooting

### "Profile sync failed"
- Ensure Chrome is closed before running script
- Use `-FullSync` to force complete resync
- Check disk space in skill directory

### "Port not accessible"
- Check if another app uses port 9222: `netstat -ano | findstr 9222`
- Try different port: `-Port 9223`

### "Chrome not found"
- Script auto-detects common locations
- Specify manually: `-ChromePath "/path/to/chrome"`

### Reset profile
```powershell
# Delete user-data folder and re-sync
Remove-Item -Recurse -Force .\user-data
.\scripts\start-chrome-debug.ps1
```

## Performance

| Operation | Time |
|-----------|------|
| First run (full copy) | 30-90s |
| Subsequent runs (incremental) | 2-5s |
| Port check | <1s |

## Migration to Other Systems

1. **Copy skill folder:**
   ```bash
   cp -r jaccho-agent-browser ~/.agents/skills/
   ```

2. **Install dependencies:**
   ```bash
   npm install -g agent-browser
   agent-browser install
   ```

3. **Run:**
   ```bash
   pwsh ./scripts/start-chrome-debug.ps1
   ```

**Note:** The `user-data/` folder contains your Chrome profile with login states. It will be recreated on first run on the new system.
