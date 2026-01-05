# Installing Go on Windows

## Method 1: Using Installer (Recommended)

1. **Download Go for Windows:**
   - Visit: https://golang.org/dl/
   - Download the latest Windows installer (e.g., `go1.21.x.windows-amd64.msi`)

2. **Run the Installer:**
   - Double-click the downloaded `.msi` file
   - Follow the installation wizard
   - Default installation path: `C:\Program Files\Go`

3. **Verify Installation:**
   - Open a new terminal/PowerShell window
   - Run: `go version`
   - You should see something like: `go version go1.21.x windows/amd64`

## Method 2: Using Chocolatey (If you have Chocolatey)

```powershell
choco install golang
```

## Method 3: Using Scoop (If you have Scoop)

```powershell
scoop install go
```

## After Installation

1. **Close and reopen your terminal** (important for PATH to update)

2. **Verify Go is in PATH:**
   ```bash
   go version
   ```

3. **Set up Go workspace (optional):**
   ```bash
   go env GOPATH
   ```

## Troubleshooting

### Go command not found after installation

1. **Check if Go is installed:**
   - Look in `C:\Program Files\Go\bin\` for `go.exe`

2. **Add to PATH manually:**
   - Open System Properties → Environment Variables
   - Edit "Path" in System variables
   - Add: `C:\Program Files\Go\bin`
   - Click OK and restart terminal

3. **Verify PATH:**
   ```powershell
   $env:PATH -split ';' | Select-String -Pattern "Go"
   ```

### Using Git Bash or WSL

If you're using Git Bash or WSL, you may need to:
- Install Go in WSL separately, OR
- Use the Windows Go installation from WSL by accessing the Windows PATH

## Quick Test

After installation, test with:
```bash
go version
go env
```

Then navigate to the backend folder and run:
```bash
cd backend
go mod download
go run main.go
```


