# EasyShare

A file sharing application that allows you to share files between a Windows PC and a smartphone using the same WiFi network (LAN). The app uses local area network (LAN) for file transfer, so it doesn't require an internet connection or WiFi data plan.

## Features

- **LAN-based Transfer**: Uses local network for fast file transfer without internet
- **QR Code Connection**: Scan QR code from PC to connect mobile device
- **Device Scanning**: Scan for devices on the same WiFi network
- **Three Transfer Modes**:
  - PC to Phone
  - Phone to PC
  - Bidirectional (sync both ways)

## Project Structure

```
EasyShare/
├── backend/          # Go backend server
├── desktop_app/      # Flutter desktop app (Windows)
├── mobile_app/       # Flutter mobile app (Android/iOS)
└── README.md
```

## Tech Stack

- **Backend**: Go (Golang)
- **Desktop App**: Flutter (Windows)
- **Mobile App**: Flutter (Android/iOS)

## Setup Instructions

### 1. Backend Server Setup

1. Navigate to the backend directory:
```bash
cd backend
```

2. Install Go dependencies:
```bash
go mod download
```

3. Run the server:
```bash
go run main.go
```

The server will:
- Start on port 8080
- Create `Documents/EasySharePC` folder automatically
- Display connection info and QR code in terminal

### 2. Desktop App Setup

1. Navigate to the desktop_app directory:
```bash
cd desktop_app
```

2. Install Flutter dependencies:
```bash
flutter pub get
```

3. Run the desktop app:
```bash
flutter run -d windows
```

### 3. Mobile App Setup

1. Navigate to the mobile_app directory:
```bash
cd mobile_app
```

2. Install Flutter dependencies:
```bash
flutter pub get
```

3. Run the mobile app:
```bash
flutter run
```

## Usage

### Connecting Devices

1. **Start the Backend Server** on your PC
2. **Open the Desktop App** - it will display a QR code with connection information
3. **Open the Mobile App** and either:
   - Scan the QR code from the PC screen
   - Or manually enter the PC's IP address and port

### Transferring Files

Once connected:

1. **PC to Phone**: Click "Share from PC to Phone" to transfer files from `Documents/EasySharePC` to the phone's `EasyShareAndroid` folder
2. **Phone to PC**: Click "Share from Phone to PC" to transfer files from the phone to the PC
3. **Bidirectional**: Click "Copy Both Content to Each Other" to sync files in both directions

## Folders

- **PC Folder**: `Documents/EasySharePC` (created automatically)
- **Phone Folder**: `EasyShareAndroid` (created automatically in app documents)

## Requirements

- Both devices must be connected to the same WiFi network
- Go 1.21 or higher
- Flutter SDK (latest stable version)
- Windows 10/11 for desktop app
- Android/iOS device for mobile app

## API Endpoints

The backend server provides the following endpoints:

- `GET /api/info` - Get connection information (IP, port, device ID)
- `GET /api/files/list?folder=path` - List files in folder
- `POST /api/files/upload` - Upload file (multipart/form-data)
- `GET /api/files/download?file=filename` - Download file
- `POST /api/files/transfer` - Initiate file transfer
- `GET /api/scan` - Scan for devices on network

## Notes

- The app uses HTTP for file transfer over the local network
- No authentication is required (same network only)
- File size limit: 100 MB per file (configurable in backend)
- The app automatically creates the required folders on first run

## Troubleshooting

1. **Cannot connect**: Ensure both devices are on the same WiFi network
2. **QR code not scanning**: Check that the mobile app has camera permissions
3. **Files not transferring**: Verify the backend server is running and accessible
4. **IP address not found**: Check your PC's local IP address using `ipconfig` (Windows) or `ifconfig` (Linux/Mac)

## License

This project is open source and available for personal use.


