# EasyShare Backend Server

Go backend server for EasyShare file sharing application.

## Setup

1. Install Go (version 1.21 or higher)

2. Install dependencies:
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

## API Endpoints

- `GET /api/info` - Get connection information (IP, port, device ID)
- `GET /api/files/list?folder=path` - List files in folder
- `POST /api/files/upload` - Upload file (multipart/form-data)
- `GET /api/files/download?file=filename` - Download file
- `POST /api/files/transfer` - Initiate file transfer
- `GET /api/scan` - Scan for devices on network


