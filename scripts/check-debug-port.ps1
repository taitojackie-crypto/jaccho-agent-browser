#!/usr/bin/env pwsh
# Check if Chrome debugging port is accessible (cross-platform)

param([int]$Port = 9222)

Write-Host "Checking Chrome debugging port $Port..." -ForegroundColor Cyan

# Test TCP connection (cross-platform)
$tcpTest = Test-NetConnection -ComputerName 127.0.0.1 -Port $Port -WarningAction SilentlyContinue

if ($tcpTest.TcpTestSucceeded) {
    Write-Host "✓ Port $Port is open" -ForegroundColor Green
    
    # Try to get version info
    try {
        $response = Invoke-WebRequest -Uri "http://127.0.0.1:$Port/json/version" -TimeoutSec 3 -MaximumRedirection 0
        $version = $response.Content | ConvertFrom-Json
        Write-Host "  Browser: $($version.Browser)"
        Write-Host "  Protocol: $($version.'Protocol-Version')"
        Write-Host "  WebSocket: $($version.webSocketDebuggerUrl)"
        Write-Host ""
        Write-Host "You can use agent-browser now:" -ForegroundColor Cyan
        Write-Host "  agent-browser --cdp $Port open https://example.com" -ForegroundColor White
    } catch {
        Write-Warning "Port open but CDP not responding: $_"
    }
} else {
    Write-Host "✗ Port $Port is not accessible" -ForegroundColor Red
    Write-Host ""
    Write-Host "To start Chrome with debugging, run:" -ForegroundColor Yellow
    Write-Host "  .\scripts\start-chrome-debug.ps1" -ForegroundColor White
}
