# Windows Firewall Setup for EasyShare

If you're getting "No route to host" or "This site can't be reached" errors, Windows Firewall is likely blocking port 8080.

## Quick Fix: Allow Port 8080 Through Windows Firewall

### Method 1: Using Windows Defender Firewall GUI

1. Press `Win + R`, type `wf.msc` and press Enter
2. Click **"Inbound Rules"** in the left panel
3. Click **"New Rule..."** in the right panel
4. Select **"Port"** and click Next
5. Select **"TCP"** and enter **8080** in "Specific local ports"
6. Click Next
7. Select **"Allow the connection"**
8. Click Next
9. Check all three profiles (Domain, Private, Public)
10. Click Next
11. Name it "EasyShare Backend Server" (or any name you prefer)
12. Click Finish

### Method 2: Using Command Prompt (Run as Administrator)

Open Command Prompt or PowerShell as Administrator and run:

```powershell
netsh advfirewall firewall add rule name="EasyShare Backend Server" dir=in action=allow protocol=TCP localport=8080
```

### Method 3: Allow Specific Program

1. Press `Win + R`, type `wf.msc` and press Enter
2. Click **"Inbound Rules"** → **"New Rule..."**
3. Select **"Program"** → Next
4. Browse to your Go executable or the terminal running `go run main.go`
5. Select **"Allow the connection"**
6. Apply to all profiles
7. Name it and Finish

## Verify Firewall Rule

After adding the rule, verify it exists:

```powershell
netsh advfirewall firewall show rule name="EasyShare Backend Server"
```

## Test Connection

After setting up the firewall rule:

1. Make sure the backend server is running (`go run main.go`)
2. From your phone's browser, try: `http://192.168.0.102:8080/api/info`
3. You should see JSON response with connection info

## Alternative: Temporarily Disable Firewall (For Testing Only)

⚠️ **Warning: Only for testing! Re-enable firewall after testing.**

1. Press `Win + R`, type `wf.msc` and press Enter
2. Click **"Windows Defender Firewall Properties"** in the right panel
3. Set all profiles to **"Off"** (temporarily)
4. Test the connection
5. **Re-enable firewall** after testing

## Still Not Working?

### Quick Diagnostic Script

Run this PowerShell script (as Administrator) to diagnose issues:

```powershell
cd backend
powershell -ExecutionPolicy Bypass -File test_connection.ps1
```

### Common Issues

1. **Firewall rule exists but only for Public network**
   - Open `wf.msc` (Windows Firewall)
   - Find "EasyShare Backend Server" rule
   - Right-click → Properties
   - Go to "Advanced" tab
   - Make sure "Private" network is checked (not just Public)

2. **Multiple network adapters**
   - Your PC might have multiple IP addresses
   - Run `ipconfig` to see all IPs
   - Make sure you're using the WiFi adapter's IP (not Ethernet or VPN)

3. **Router AP Isolation**
   - Some routers prevent devices from communicating with each other
   - Check router settings for "AP Isolation" or "Client Isolation"
   - Disable it if enabled

4. **Phone using mobile data instead of WiFi**
   - Make sure phone's WiFi is connected (not using mobile data)
   - Check phone's IP address matches network range (192.168.0.x)

5. **Windows Network Profile**
   - Your network might be set to "Public" instead of "Private"
   - Go to Settings → Network & Internet → Wi-Fi
   - Click your network → Set to "Private" network

### Manual Firewall Check

1. Press `Win + R`, type `wf.msc` and press Enter
2. Click **"Inbound Rules"**
3. Find "EasyShare Backend Server" rule
4. Right-click → **Properties**
5. Go to **"Advanced"** tab
6. Make sure **"Private"** is checked (not just Public or Domain)
7. Click OK

### Test from Command Prompt

On your PC, test if the server responds to network requests:

```cmd
curl http://192.168.0.102:8080/api/info
```

If this works but phone doesn't, it's definitely a firewall issue.

