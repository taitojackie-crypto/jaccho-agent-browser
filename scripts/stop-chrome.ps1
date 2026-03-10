#!/usr/bin/env pwsh
# Stop all Chrome processes (cross-platform)

param([switch]$Force)

# Cross-platform process name
$processName = "chrome"
if ($IsMacOS) {
    $processName = "Google Chrome"
} elseif (-not ($IsWindows -or $env:OS -eq "Windows_NT")) {
    $processName = "chrome"
}

$chromeProcesses = Get-Process -Name $processName -ErrorAction SilentlyContinue

if ($chromeProcesses) {
    $count = $chromeProcesses.Count
    Write-Host "Found $count Chrome process(es). Stopping..." -ForegroundColor Yellow
    
    if ($Force) {
        Stop-Process -Name $processName -Force -ErrorAction SilentlyContinue
    } else {
        Stop-Process -Name $processName -ErrorAction SilentlyContinue
    }
    
    Start-Sleep -Seconds 2
    
    # Verify
    $remaining = Get-Process -Name $processName -ErrorAction SilentlyContinue
    if ($remaining) {
        Write-Warning "$($remaining.Count) process(es) still running. Use -Force to kill."
    } else {
        Write-Host "✓ All Chrome processes stopped" -ForegroundColor Green
    }
} else {
    Write-Host "No Chrome processes found" -ForegroundColor Gray
}
