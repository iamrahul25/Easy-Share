# EasyShare Mobile App

Flutter mobile application for Android/iOS that allows file sharing with PC over LAN.

## Features

- Scan QR code to connect to PC
- Manual IP entry option
- View files on both PC and phone
- Transfer files between devices
- Three transfer modes:
  - PC to Phone
  - Phone to PC
  - Bidirectional sync

## Setup

1. Install Flutter dependencies:
```bash
flutter pub get
```

2. For Android:
   - Connect device via USB or start emulator
   - Enable USB debugging (if using physical device)

3. Run the app:
```bash
flutter run
```

## Requirements

- Flutter SDK
- Android Studio (for Android) or Xcode (for iOS)
- Backend server must be running on PC (see backend/README.md)
- Both devices must be on the same WiFi network

## Permissions

The app requires:
- Camera permission (for QR code scanning)
- Storage permission (for file access)
- Internet permission (for network communication)

## Usage

1. Ensure backend server is running on PC
2. Open this mobile app
3. Scan QR code from PC or enter IP address manually
4. Once connected, use transfer buttons to share files

## File Location

Files are stored in: `App Documents/EasyShareAndroid/`


