# Flutter Installation Script for Windows
# Run this script in PowerShell (may require Administrator privileges for PATH modification)

Write-Host "Flutter Installation Script" -ForegroundColor Green
Write-Host "===========================" -ForegroundColor Green
Write-Host ""

# Check if Flutter is already installed
$flutterPath = "C:\flutter\bin\flutter.bat"
if (Test-Path $flutterPath) {
    Write-Host "Flutter is already installed at C:\flutter" -ForegroundColor Yellow
    $addToPath = Read-Host "Do you want to add it to PATH? (Y/N)"
    if ($addToPath -eq "Y" -or $addToPath -eq "y") {
        # Add to PATH
        $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
        if ($currentPath -notlike "*C:\flutter\bin*") {
            [Environment]::SetEnvironmentVariable("Path", "$currentPath;C:\flutter\bin", "User")
            Write-Host "Flutter added to PATH. Please restart your terminal." -ForegroundColor Green
        } else {
            Write-Host "Flutter is already in PATH." -ForegroundColor Green
        }
    }
    exit
}

# Check if C:\flutter directory exists
if (Test-Path "C:\flutter") {
    Write-Host "C:\flutter directory exists but Flutter may not be fully installed." -ForegroundColor Yellow
    $continue = Read-Host "Do you want to reinstall? (Y/N)"
    if ($continue -ne "Y" -and $continue -ne "y") {
        exit
    }
    Remove-Item -Path "C:\flutter" -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "Step 1: Cloning Flutter SDK (this may take a few minutes)..." -ForegroundColor Cyan
Write-Host ""

# Clone Flutter
try {
    git clone https://github.com/flutter/flutter.git -b stable C:\flutter
    Write-Host "Flutter SDK cloned successfully!" -ForegroundColor Green
} catch {
    Write-Host "Error cloning Flutter: $_" -ForegroundColor Red
    Write-Host "Please check your internet connection and try again." -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Step 2: Adding Flutter to PATH..." -ForegroundColor Cyan

# Add to PATH
$currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($currentPath -notlike "*C:\flutter\bin*") {
    try {
        [Environment]::SetEnvironmentVariable("Path", "$currentPath;C:\flutter\bin", "User")
        Write-Host "Flutter added to PATH successfully!" -ForegroundColor Green
        Write-Host ""
        Write-Host "IMPORTANT: Please restart your terminal/PowerShell for the PATH changes to take effect." -ForegroundColor Yellow
    } catch {
        Write-Host "Warning: Could not automatically add to PATH. You may need Administrator privileges." -ForegroundColor Yellow
        Write-Host "Please manually add C:\flutter\bin to your PATH environment variable." -ForegroundColor Yellow
    }
} else {
    Write-Host "Flutter is already in PATH." -ForegroundColor Green
}

Write-Host ""
Write-Host "Step 3: Verifying installation..." -ForegroundColor Cyan
Write-Host ""

# Refresh PATH in current session
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

# Run Flutter doctor
if (Test-Path $flutterPath) {
    & $flutterPath doctor
    Write-Host ""
    Write-Host "Installation complete!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "1. Restart your terminal/PowerShell" -ForegroundColor White
    Write-Host "2. Run: flutter doctor" -ForegroundColor White
    Write-Host "3. Install any missing dependencies shown by flutter doctor" -ForegroundColor White
    Write-Host "4. Navigate to desktop_app and run: flutter pub get" -ForegroundColor White
} else {
    Write-Host "Warning: Flutter installation may not be complete. Please check C:\flutter directory." -ForegroundColor Yellow
}


