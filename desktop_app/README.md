# EasyShare Desktop App

Flutter desktop application for Windows that allows file sharing with mobile devices over LAN.

## Features

- Display connection information (IP, port, device ID)
- Generate QR code for easy mobile connection
- Scan for devices on the same network
- Transfer files between PC and mobile device
- Three transfer modes:
  - PC to Phone
  - Phone to PC
  - Bidirectional sync

## Setup

1. Install Flutter dependencies:
```bash
flutter pub get
```

2. Run the app:
```bash
flutter run -d windows
```

## Requirements

- Flutter SDK
- Windows 10/11
- Backend server must be running (see backend/README.md)

## Usage

1. Start the backend server first
2. Open this desktop app
3. The app will display connection info and QR code
4. Connect mobile device by scanning QR code or entering IP manually
5. Use transfer buttons to share files


