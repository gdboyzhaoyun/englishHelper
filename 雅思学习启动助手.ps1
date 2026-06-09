# ============================================
# IELTS Learning Startup Assistant
# ============================================
# Usage:
#   1. Double-click to run (requires PowerShell execution permission)
#   2. Or run in PowerShell: .\雅思学习启动助手.ps1
#
# Note:
#   First time run may need to set execution policy:
#   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
# ============================================

# Set console encoding
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# Display welcome
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "    IELTS Learning Startup Assistant" -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Get script path and change to project directory
$scriptPath = $PSScriptRoot
$projectPath = $scriptPath

Write-Host "[Info] Project path: $projectPath" -ForegroundColor Gray

# Change to project directory
Set-Location $projectPath
Write-Host "[OK] Changed to project directory" -ForegroundColor Green

# Function: Check if port is in use
function Test-PortInUse {
    param([int]$Port)
    $connections = netstat -ano | Select-String ":$Port\s"
    return $connections -ne $null
}

# Function: Find available port
function Find-AvailablePort {
    param([int]$StartPort = 5173)
    $port = $StartPort
    $maxAttempts = 20
    
    for ($i = 0; $i -lt $maxAttempts; $i++) {
        if (-not (Test-PortInUse -Port $port)) {
            return $port
        }
        $port++
    }
    return $null
}

# Step 1: Check port
Write-Host ""
Write-Host "[Step 1] Checking port..." -ForegroundColor Cyan

$defaultPort = 5173
$port = Find-AvailablePort -StartPort $defaultPort

if ($null -eq $port) {
    Write-Host "[Error] Cannot find available port (5173-5192)" -ForegroundColor Red
    Read-Host "Press any key to exit"
    exit 1
}

if ($port -eq $defaultPort) {
    Write-Host "[OK] Port $port is available" -ForegroundColor Green
} else {
    Write-Host "[Warning] Port $defaultPort is in use, switching to port $port" -ForegroundColor Yellow
}

# Step 2: Check dependencies
Write-Host ""
Write-Host "[Step 2] Checking dependencies..." -ForegroundColor Cyan

$nodeModulesPath = Join-Path $projectPath "node_modules"
if (-not (Test-Path $nodeModulesPath)) {
    Write-Host "[Warning] Dependencies not found, installing..." -ForegroundColor Yellow
    
    npm install
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[Error] Failed to install dependencies" -ForegroundColor Red
        Read-Host "Press any key to exit"
        exit 1
    }
    Write-Host "[OK] Dependencies installed" -ForegroundColor Green
} else {
    Write-Host "[OK] Dependencies exist" -ForegroundColor Green
}

# Step 3: Start frontend service
Write-Host ""
Write-Host "[Step 3] Starting frontend service..." -ForegroundColor Cyan

# Set port environment variable
$env:PORT = $port.ToString()

Write-Host "[Info] Starting Vite dev server..." -ForegroundColor Gray

# Start Vite dev server (use npm.cmd for Windows)
$process = Start-Process -FilePath "cmd.exe" -ArgumentList "/c", "npm run dev" -WorkingDirectory $projectPath -PassThru -NoNewWindow

Write-Host "[OK] Frontend service started" -ForegroundColor Green

# Step 4: Wait for service ready
Write-Host ""
Write-Host "[Step 4] Waiting for service..." -ForegroundColor Cyan

$maxWaitTime = 30
$waitInterval = 1
$waited = 0

$url = "http://localhost:$port/"

while ($waited -lt $maxWaitTime) {
    Start-Sleep -Seconds $waitInterval
    $waited += $waitInterval
    
    try {
        $response = Invoke-WebRequest -Uri $url -TimeoutSec 2 -UseBasicParsing -ErrorAction SilentlyContinue
        if ($response.StatusCode -eq 200) {
            Write-Host "[OK] Service is ready!" -ForegroundColor Green
            break
        }
    } catch {
        # Continue waiting
    }
    
    Write-Host "." -NoNewline -ForegroundColor Gray
}

Write-Host ""

if ($waited -ge $maxWaitTime) {
    Write-Host "[Warning] Service startup is slow, please refresh browser manually" -ForegroundColor Yellow
}

# Step 5: Open browser
Write-Host ""
Write-Host "[Step 5] Opening browser..." -ForegroundColor Cyan

try {
    Start-Process $url
    Write-Host "[OK] Browser opened: $url" -ForegroundColor Green
} catch {
    Write-Host "[Error] Cannot open browser: $_" -ForegroundColor Red
    Write-Host "Please visit manually: $url" -ForegroundColor Yellow
}

# Complete
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "    Startup Complete!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "URL: $url" -ForegroundColor Yellow
Write-Host "Path: $projectPath" -ForegroundColor Gray
Write-Host ""
Write-Host "Tips:" -ForegroundColor Cyan
Write-Host "  - Press Ctrl+C to stop service" -ForegroundColor Gray
Write-Host "  - Close this window will also stop service" -ForegroundColor Gray
Write-Host ""

# Keep script running
Read-Host "Press Enter to exit (service will continue running)"
