# EasyShare Setup Guide

## Prerequisites

1. **Go** (version 1.21 or higher)
   - Download from: https://golang.org/dl/
   - Verify installation: `go version`

2. **Flutter SDK** (latest stable version)
   - Download from: https://flutter.dev/docs/get-started/install
   - Verify installation: `flutter doctor`

3. **Windows 10/11** (for desktop app)

4. **Visual Studio** (for Windows desktop app development)
   - Download Visual Studio Community (free) from: https://visualstudio.microsoft.com/downloads/
   - During installation, select the **"Desktop development with C++"** workload
   - This includes all necessary C++ build tools for Flutter Windows apps

5. **Android Studio / Xcode** (for mobile app development)

## Step-by-Step Setup

### 1. Backend Server Setup

1. Open terminal/command prompt
2. Navigate to backend directory:
   ```bash
   cd backend
   ```

3. Install Go dependencies:
   ```bash
   go mod download
   ```

4. Run the server:
   ```bash
   go run main.go
   ```

   The server will:
   - Start on port 8080
   - Display your PC's IP address
   - Show a QR code in the terminal
   - Create `Documents/EasySharePC` folder automatically

5. **Keep this terminal open** - the server must be running for the apps to work

### 2. Desktop App Setup

1. Open a new terminal/command prompt
2. Navigate to desktop_app directory:
   ```bash
   cd desktop_app
   ```

3. Install Flutter dependencies:
   ```bash
   flutter pub get
   ```

4. Run the desktop app:
   ```bash
   flutter run -d windows
   ```

   Or if you have multiple devices:
   ```bash
   flutter devices  # List available devices
   flutter run -d windows  # Run on Windows
   ```

### 3. Mobile App Setup

1. Connect your Android/iOS device via USB, or start an emulator
2. Open a new terminal/command prompt
3. Navigate to mobile_app directory:
   ```bash
   cd mobile_app
   ```

4. Install Flutter dependencies:
   ```bash
   flutter pub get
   ```

5. For Android, ensure you have:
   - Android SDK installed
   - USB debugging enabled on your device
   - Or an Android emulator running

6. Run the mobile app:
   ```bash
   flutter run
   ```

   Flutter will automatically detect your connected device or emulator.

## First Time Usage

1. **Start the Backend Server** (Step 1 above)
2. **Open Desktop App** - You'll see:
   - Connection information (IP address, port)
   - QR code for mobile connection
   - Scan button for devices

3. **Open Mobile App** - You can:
   - Scan the QR code from PC screen
   - Or manually enter PC's IP address (shown in desktop app)

4. **Once Connected**:
   - Both devices show connection status
   - You can now transfer files using the three buttons:
     - **PC to Phone**: Transfer files from PC to phone
     - **Phone to PC**: Transfer files from phone to PC
     - **Bidirectional**: Sync files both ways

## Troubleshooting

### Backend Server Issues

- **Port 8080 already in use**: Change the PORT constant in `backend/main.go`
- **Cannot get local IP**: Check your network connection
- **Firewall blocking**: Allow Go/your terminal through Windows Firewall

### Desktop App Issues

- **Cannot connect to backend**: Make sure backend server is running
- **QR code not showing**: Check console for errors
- **Flutter not found**: Add Flutter to your PATH
- **Symlink support error**: Enable Developer Mode in Windows:
  - Run: `start ms-settings:developers`
  - Toggle "Developer Mode" to ON
  - This is required for Flutter plugins to work on Windows
- **Visual Studio toolchain error**: Install Visual Studio with C++ support:
  - Download Visual Studio Community from: https://visualstudio.microsoft.com/downloads/
  - Install with "Desktop development with C++" workload
  - Restart your terminal after installation
  - Run `flutter doctor` to verify

### Mobile App Issues

- **Cannot scan QR code**: Grant camera permission
- **Cannot connect to PC**: 
  - Ensure both devices are on same WiFi
  - Check PC's IP address is correct
  - Verify backend server is running
- **File transfer fails**: Check network connection and permissions

### Network Issues

- **Both devices must be on the same WiFi network**
- **Check PC's IP address**: 
  - Windows: Open Command Prompt, type `ipconfig`
  - Look for "IPv4 Address" under your WiFi adapter
- **Firewall**: Windows Firewall might block connections
  - Allow the Go server through firewall
  - Or temporarily disable firewall for testing

## File Locations

- **PC Files**: `C:\Users\YourUsername\Documents\EasySharePC\`
- **Phone Files**: App's documents directory → `EasyShareAndroid\`

## Development Notes

- The backend server must be running before using the apps
- Files are transferred over HTTP on the local network
- No internet connection required (LAN only)
- Maximum file size: 100 MB (configurable in backend)

## Building for Production

### Backend
```bash
cd backend
go build -o easyshare-server.exe
```

### Desktop App
```bash
cd desktop_app
flutter build windows
```

### Mobile App
```bash
cd mobile_app
flutter build apk  # For Android
flutter build ios  # For iOS (requires Mac)

```


