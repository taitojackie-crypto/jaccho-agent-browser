#!/usr/bin/env pwsh
# Start Chrome with remote debugging port for agent-browser
# Optimized: Incremental profile sync to user-data folder

param(
    [int]$Port = 9222,
    [string]$ChromePath = "",
    [switch]$Headless,
    [string]$Url,
    [switch]$ForceRestart,
    [switch]$FullSync          # Force full sync instead of incremental
)

# Get skill directory (where this script is located)
$scriptDir = Split-Path -Parent $PSScriptRoot
$skillDir = Split-Path -Parent $scriptDir
$userDataDir = Join-Path $skillDir "user-data"

Write-Host "Skill directory: $skillDir" -ForegroundColor Gray
Write-Host "User data: $userDataDir" -ForegroundColor Gray

# Find Chrome if not specified (cross-platform)
if ([string]::IsNullOrEmpty($ChromePath) -or -not (Test-Path $ChromePath)) {
    $possiblePaths = @()
    
    if ($IsWindows -or $env:OS -eq "Windows_NT") {
        $possiblePaths = @(
            "C:\Program Files\Google\Chrome\Application\chrome.exe",
            "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
            "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe",
            "$env:PROGRAMFILES\Google\Chrome\Application\chrome.exe",
            "$env:PROGRAMFILES(x86)\Google\Chrome\Application\chrome.exe"
        )
    } elseif ($IsMacOS) {
        $possiblePaths = @(
            "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
            "/Applications/Chrome.app/Contents/MacOS/Chrome",
            "~/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
        )
    } else {
        $possiblePaths = @(
            "/usr/bin/google-chrome",
            "/usr/bin/chrome",
            "/usr/bin/chromium",
            "/usr/bin/chromium-browser",
            "/snap/bin/chromium"
        )
    }
    
    foreach ($path in $possiblePaths) {
        $expandedPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($path)
        if (Test-Path $expandedPath) {
            $ChromePath = $expandedPath
            break
        }
    }
}

if (-not (Test-Path $ChromePath)) {
    Write-Error "Chrome not found. Please specify -ChromePath"
    exit 1
}

Write-Host "Chrome found: $ChromePath" -ForegroundColor Gray

# Step 1: Check if debugging port is already available
Write-Host "Checking if port $Port is already open..." -ForegroundColor Cyan
try {
    $tcpTest = Test-NetConnection -ComputerName 127.0.0.1 -Port $Port -WarningAction SilentlyContinue
    if ($tcpTest.TcpTestSucceeded) {
        Write-Host "✓ Port $Port is already open!" -ForegroundColor Green
        try {
            $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/json/version" -TimeoutSec 3
            $version = $response.Content | ConvertFrom-Json
            Write-Host "  Connected to: $($version.Browser)" -ForegroundColor Gray
            Write-Host ""
            Write-Host "Chrome debugging is already running. You can use agent-browser now:" -ForegroundColor Cyan
            Write-Host "  agent-browser --cdp $Port open https://example.com" -ForegroundColor White
            exit 0
        } catch {
            Write-Warning "Port open but CDP not responding. Will start new Chrome..."
        }
    }
} catch {
    Write-Host "Port $Port not available." -ForegroundColor Yellow
}

# Step 2: Check if we need to restart Chrome
if (-not $ForceRestart) {
    $existingChrome = Get-Process chrome -ErrorAction SilentlyContinue
    if ($existingChrome) {
        Write-Host ""
        Write-Host "⚠ Chrome is already running without debugging port." -ForegroundColor Yellow
        Write-Host "   Options:" -ForegroundColor Yellow
        Write-Host "   1. Use -ForceRestart to close existing Chrome and start with debugging" -ForegroundColor White
        Write-Host "   2. Or manually close Chrome first, then run this script again" -ForegroundColor White
        Write-Host ""
        $response = Read-Host "Close existing Chrome and restart with debugging? (y/N)"
        if ($response -eq 'y' -or $response -eq 'Y') {
            $ForceRestart = $true
        } else {
            Write-Host "Cancelled. Exiting..." -ForegroundColor Red
            exit 1
        }
    }
}

# Step 3: Close existing Chrome if ForceRestart
if ($ForceRestart) {
    Write-Host "Closing existing Chrome processes..." -ForegroundColor Yellow
    Stop-Process -Name chrome -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Write-Host "✓ Chrome closed" -ForegroundColor Green
}

# Step 4: Sync Chrome profile (incremental or full)
$defaultChromeProfile = ""
if ($IsWindows -or $env:OS -eq "Windows_NT") {
    $defaultChromeProfile = "$env:LOCALAPPDATA\Google\Chrome\User Data"
} elseif ($IsMacOS) {
    $defaultChromeProfile = "$env:HOME/Library/Application Support/Google/Chrome"
} else {
    $defaultChromeProfile = "$env:HOME/.config/google-chrome"
}

if (Test-Path $defaultChromeProfile) {
    if (-not (Test-Path $userDataDir)) {
        New-Item -ItemType Directory -Path $userDataDir -Force | Out-Null
    }
    
    Write-Host ""
    if ($FullSync -or -not (Get-ChildItem $userDataDir -ErrorAction SilentlyContinue)) {
        # First time: Full copy
        Write-Host "📦 First run: Copying Chrome profile to skill directory..." -ForegroundColor Yellow
        Write-Host "   Source: $defaultChromeProfile" -ForegroundColor Gray
        Write-Host "   Target: $userDataDir" -ForegroundColor Gray
        
        # Use robocopy with progress, exclude large cache files
        $robocopyArgs = @(
            "`"$defaultChromeProfile`"", 
            "`"$userDataDir`"", 
            "/E",           # Include subdirectories (even empty)
            "/XO",          # Exclude older files (copy only newer)
            "/XD", "Code Cache", "GPUCache", "Cache", "blob_storage", "/XJ",
            "/NP",          # No progress (cleaner output)
            "/NDL",         # No directory list
            "/NFL"          # No file list
        )
    } else {
        # Incremental sync: only copy newer/changed files
        Write-Host "🔄 Incremental sync: Updating changed files only..." -ForegroundColor Yellow
        Write-Host "   (Use -FullSync for complete resync)" -ForegroundColor Gray
        
        $robocopyArgs = @(
            "`"$defaultChromeProfile`"", 
            "`"$userDataDir`"", 
            "/E",
            "/XO",          # Exclude older - only copy newer files
            "/XD", "Code Cache", "GPUCache", "Cache", "blob_storage", "/XJ",
            "/NP",
            "/NDL",
            "/NFL"
        )
    }
    
    $proc = Start-Process -FilePath "robocopy" -ArgumentList $robocopyArgs -Wait -PassThru -WindowStyle Hidden
    
    if ($proc.ExitCode -ge 0 -and $proc.ExitCode -le 7) {
        # Robocopy exit codes 0-7 indicate success with various conditions
        Write-Host "✓ Profile sync completed" -ForegroundColor Green
    } else {
        Write-Warning "Profile sync completed with warnings (Exit code: $($proc.ExitCode))"
    }
} else {
    Write-Warning "Default Chrome profile not found at: $defaultChromeProfile"
    if (-not (Test-Path $userDataDir)) {
        New-Item -ItemType Directory -Path $userDataDir -Force | Out-Null
        Write-Host "Created new user data directory: $userDataDir" -ForegroundColor Green
    }
}

# Step 5: Start Chrome with debugging
Write-Host ""
Write-Host "Starting Chrome with debugging on port $Port..." -ForegroundColor Cyan

$arguments = @(
    "--remote-debugging-port=$Port",
    "--user-data-dir=`"$userDataDir`"",
    "--no-first-run",
    "--no-default-browser-check"
)

if ($Headless) {
    $arguments += "--headless=new"
}

if ($Url) {
    $arguments += $Url
}

$process = Start-Process -FilePath $ChromePath -ArgumentList $arguments -PassThru

# Step 6: Wait for port to be ready
Write-Host "Waiting for debugging port..." -ForegroundColor Yellow
$maxAttempts = 30
$attempt = 0
while ($attempt -lt $maxAttempts) {
    Start-Sleep -Milliseconds 500
    try {
        $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/json/version" -TimeoutSec 2 -ErrorAction Stop
        Write-Host "✓ Chrome debugging ready on port $Port" -ForegroundColor Green
        $version = $response.Content | ConvertFrom-Json
        Write-Host "  Browser: $($version.Browser)" -ForegroundColor Gray
        break
    } catch {
        $attempt++
    }
}

if ($attempt -ge $maxAttempts) {
    Write-Error "Timeout: Debugging port not available after 15 seconds"
    exit 1
}

Write-Host ""
Write-Host "Usage:" -ForegroundColor Cyan
Write-Host "  agent-browser --cdp $Port open https://example.com" -ForegroundColor White
Write-Host ""
Write-Host "Your Chrome profile is stored in the skill folder." -ForegroundColor Gray
Write-Host "Next run will be faster (incremental sync)." -ForegroundColor Gray
Write-Host ""
Write-Host "Options:" -ForegroundColor Gray
Write-Host "  -ForceRestart : Close existing Chrome and restart with debugging"
Write-Host "  -FullSync     : Force full profile resync (not incremental)"
Write-Host "  -Port <number>: Use different port (default: 9222)"
