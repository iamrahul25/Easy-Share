# Flutter Installation Guide for Windows

## Quick Installation Steps

### Option 1: Using Git (Recommended)

1. **Install Git** (if not already installed):
   - Download from: https://git-scm.com/download/win
   - Or use: `winget install Git.Git`

2. **Clone Flutter SDK**:
   ```powershell
   cd C:\
   git clone https://github.com/flutter/flutter.git -b stable
   ```

3. **Add Flutter to PATH**:
   - Press `Win + X` and select "System"
   - Click "Advanced system settings"
   - Click "Environment Variables"
   - Under "User variables", find "Path" and click "Edit"
   - Click "New" and add: `C:\flutter\bin`
   - Click "OK" on all dialogs
   - **Restart your terminal/PowerShell**

4. **Verify Installation**:
   ```powershell
   flutter doctor
   ```

### Option 2: Download ZIP (Alternative)

1. **Download Flutter SDK**:
   - Go to: https://docs.flutter.dev/get-started/install/windows
   - Download the latest stable release ZIP file
   - Extract to `C:\flutter` (or your preferred location)

2. **Add Flutter to PATH** (same as Option 1, step 3)

3. **Verify Installation**:
   ```powershell
   flutter doctor
   ```

## After Installation

1. **Run Flutter Doctor** to check for missing dependencies:
   ```powershell
   flutter doctor
   ```

2. **Install Missing Dependencies**:
   - Flutter doctor will tell you what's missing
   - **IMPORTANT for Windows Desktop Apps**: Install Visual Studio Community with "Desktop development with C++" workload
     - Download from: https://visualstudio.microsoft.com/downloads/
     - During installation, make sure to select "Desktop development with C++" workload
     - This is required to build Flutter Windows apps
   - Other common requirements:
     - Android Studio (for Android development)
     - Chrome (for web development)

3. **Accept Android Licenses** (if developing for Android):
   ```powershell
   flutter doctor --android-licenses
   ```

## Quick Setup Script (PowerShell)

Run this in PowerShell as Administrator:

```powershell
# Install Flutter using Git
cd C:\
if (-not (Test-Path "C:\flutter")) {
    git clone https://github.com/flutter/flutter.git -b stable
}

# Add to PATH (requires admin)
$currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($currentPath -notlike "*C:\flutter\bin*") {
    [Environment]::SetEnvironmentVariable("Path", "$currentPath;C:\flutter\bin", "User")
    Write-Host "Flutter added to PATH. Please restart your terminal."
} else {
    Write-Host "Flutter is already in PATH."
}

# Verify
Write-Host "Verifying Flutter installation..."
& "C:\flutter\bin\flutter.bat" doctor
```

## Troubleshooting

### Flutter command not found after adding to PATH
- **Restart your terminal/PowerShell** completely
- Or restart your computer
- Verify PATH: `$env:Path -split ';' | Select-String flutter`

### Flutter doctor shows issues
- Install Visual Studio with "Desktop development with C++" workload
- Install Android Studio and Android SDK
- Run `flutter doctor -v` for detailed information

### Network issues during installation
- If behind a proxy, configure Git proxy settings
- Or download the ZIP file manually

## Next Steps

After Flutter is installed:

1. Navigate to your project:
   ```powershell
   cd C:\Users\Rahul\Desktop\React_Native_App\EasyShare\desktop_app
   ```

2. Get dependencies:
   ```powershell
   flutter pub get
   ```

3. Run the app:
   ```powershell
   flutter run -d windows
   ```


