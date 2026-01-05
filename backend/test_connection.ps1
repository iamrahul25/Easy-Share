# EasyShare Connection Test Script
# Run this script to diagnose connection issues

Write-Host "=== EasyShare Connection Diagnostics ===" -ForegroundColor Cyan
Write-Host ""

# Check if server is running
Write-Host "1. Checking if server is running on port 8080..." -ForegroundColor Yellow
$portCheck = Get-NetTCPConnection -LocalPort 8080 -ErrorAction SilentlyContinue
if ($portCheck) {
    Write-Host "   ✓ Port 8080 is in use (server likely running)" -ForegroundColor Green
    Write-Host "   Process: $($portCheck.OwningProcess)" -ForegroundColor Gray
} else {
    Write-Host "   ✗ Port 8080 is not in use (server not running)" -ForegroundColor Red
    Write-Host "   Please start the server with: go run main.go" -ForegroundColor Yellow
}

Write-Host ""

# Check firewall rules
Write-Host "2. Checking Windows Firewall rules for port 8080..." -ForegroundColor Yellow
$firewallRules = Get-NetFirewallRule | Where-Object { $_.DisplayName -like "*8080*" -or $_.DisplayName -like "*EasyShare*" }
if ($firewallRules) {
    Write-Host "   ✓ Found firewall rules:" -ForegroundColor Green
    foreach ($rule in $firewallRules) {
        Write-Host "     - $($rule.DisplayName) (Enabled: $($rule.Enabled), Direction: $($rule.Direction))" -ForegroundColor Gray
    }
} else {
    Write-Host "   ✗ No firewall rule found for port 8080" -ForegroundColor Red
    Write-Host "   Creating firewall rule..." -ForegroundColor Yellow
    try {
        netsh advfirewall firewall add rule name="EasyShare Backend Server" dir=in action=allow protocol=TCP localport=8080 | Out-Null
        Write-Host "   ✓ Firewall rule created successfully" -ForegroundColor Green
    } catch {
        Write-Host "   ✗ Failed to create firewall rule. Run PowerShell as Administrator." -ForegroundColor Red
    }
}

Write-Host ""

# Get local IP address
Write-Host "3. Network Configuration:" -ForegroundColor Yellow
$ipConfig = Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254.*" } | Select-Object -First 1
if ($ipConfig) {
    Write-Host "   Your PC IP Address: $($ipConfig.IPAddress)" -ForegroundColor Cyan
    Write-Host "   Interface: $($ipConfig.InterfaceAlias)" -ForegroundColor Gray
} else {
    Write-Host "   ✗ Could not determine IP address" -ForegroundColor Red
}

Write-Host ""

# Test local connection
Write-Host "4. Testing local connection (localhost:8080)..." -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "http://localhost:8080/api/info" -TimeoutSec 2 -UseBasicParsing -ErrorAction Stop
    Write-Host "   ✓ Local connection works (Status: $($response.StatusCode))" -ForegroundColor Green
} catch {
    Write-Host "   ✗ Local connection failed: $_" -ForegroundColor Red
}

Write-Host ""

# Test network connection (if IP found)
if ($ipConfig) {
    Write-Host "5. Testing network connection ($($ipConfig.IPAddress):8080)..." -ForegroundColor Yellow
    Write-Host "   (This should work from other devices on the same network)" -ForegroundColor Gray
    try {
        $response = Invoke-WebRequest -Uri "http://$($ipConfig.IPAddress):8080/api/info" -TimeoutSec 2 -UseBasicParsing -ErrorAction Stop
        Write-Host "   ✓ Network connection works (Status: $($response.StatusCode))" -ForegroundColor Green
    } catch {
        Write-Host "   ✗ Network connection failed: $_" -ForegroundColor Red
        Write-Host "   This is likely a firewall issue!" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "=== Recommendations ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "If network connection failed:" -ForegroundColor Yellow
Write-Host "1. Make sure firewall rule exists and is enabled for Private network" -ForegroundColor White
Write-Host "2. Check Windows Firewall: wf.msc" -ForegroundColor White
Write-Host "3. Verify both devices are on the same WiFi network" -ForegroundColor White
Write-Host "4. Try temporarily disabling firewall to test (re-enable after!)" -ForegroundColor White
Write-Host ""
Write-Host "To add firewall rule manually, run as Administrator:" -ForegroundColor Yellow
Write-Host '   netsh advfirewall firewall add rule name="EasyShare Backend Server" dir=in action=allow protocol=TCP localport=8080' -ForegroundColor Cyan
Write-Host ""

