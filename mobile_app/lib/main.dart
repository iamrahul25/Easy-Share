import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as path;
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EasyShare Mobile',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  String? phoneFolderPath;
  String? mobileIP;
  String? connectedPCIP;
  String? connectedPCPort;
  bool isConnected = false;
  List<FileInfo> pcFiles = [];
  List<FileInfo> phoneFiles = [];

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Request storage permission
    await Permission.storage.request();

    // Get phone folder path
    final appDir = await getApplicationDocumentsDirectory();
    phoneFolderPath = path.join(appDir.path, 'EasyShareAndroid');
    final dir = Directory(phoneFolderPath!);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    // Get mobile device IP address
    await _getMobileIP();

    setState(() {});
  }

  Future<void> _getMobileIP() async {
    try {
      // Get all network interfaces
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );

      // Find the first non-loopback IPv4 address
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4 && 
              !addr.isLoopback &&
              (addr.address.startsWith('192.168.') || 
               addr.address.startsWith('10.') ||
               addr.address.startsWith('172.'))) {
            setState(() {
              mobileIP = addr.address;
            });
            print('Mobile IP address: $mobileIP');
            return;
          }
        }
      }

      // Fallback: if no private IP found, use the first non-loopback IPv4
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (addr.type == InternetAddressType.IPv4 && !addr.isLoopback) {
            setState(() {
              mobileIP = addr.address;
            });
            print('Mobile IP address (fallback): $mobileIP');
            return;
          }
        }
      }

      // If still no IP found
      setState(() {
        mobileIP = 'Not available';
      });
    } catch (e) {
      print('Error getting mobile IP: $e');
      setState(() {
        mobileIP = 'Error: $e';
      });
    }
  }

  Future<void> _scanQRCode() async {
    // Request camera permission before opening scanner
    final cameraStatus = await Permission.camera.request();
    if (!cameraStatus.isGranted) {
      _showErrorDialog('Camera permission is required to scan QR codes. Please grant camera permission in app settings.');
      return;
    }

    String? scannedData;
    
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QRScannerScreen(
          onQRCodeScanned: (data) {
            scannedData = data;
          },
        ),
      ),
    );

    // Process the QR code data after returning from scanner
    if (scannedData != null && scannedData!.isNotEmpty) {
      try {
        final connectionInfo = json.decode(scannedData!) as Map<String, dynamic>;
        
        // Validate required fields
        if (connectionInfo['ip'] == null || connectionInfo['port'] == null) {
          _showErrorDialog('Invalid QR code: Missing IP or port information');
          return;
        }

        final ip = connectionInfo['ip'].toString();
        final port = connectionInfo['port'].toString();

        if (ip.isEmpty || port.isEmpty) {
          _showErrorDialog('Invalid QR code: IP or port is empty');
          return;
        }

        setState(() {
          connectedPCIP = ip;
          connectedPCPort = port;
          isConnected = false; // Will be set to true after successful connection test
        });
        
        // Test connection first before loading files
        await _testConnection();
      } catch (e) {
        print('Error parsing QR code: $e');
        _showErrorDialog('Invalid QR code format. Please scan again.\n\nError: $e');
      }
    }
  }

  Future<void> _scanDevices() async {
    // For mobile, we'll use manual IP entry or QR scan
    _showIPEntryDialog();
  }

  void _showIPEntryDialog() {
    final ipController = TextEditingController();
    final portController = TextEditingController(text: '8080');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter PC IP Address'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ipController,
              decoration: const InputDecoration(
                labelText: 'IP Address',
                hintText: '192.168.1.100',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: portController,
              decoration: const InputDecoration(
                labelText: 'Port',
                hintText: '8080',
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final ip = ipController.text.trim();
              final port = portController.text.trim();
              
              if (ip.isEmpty || port.isEmpty) {
                _showErrorDialog('Please enter both IP address and port');
                return;
              }
              
              setState(() {
                connectedPCIP = ip;
                connectedPCPort = port;
                isConnected = false; // Will be set to true after successful connection test
              });
              Navigator.pop(context);
              
              // Test connection first before loading files
              await _testConnection();
            },
            child: const Text('Connect'),
          ),
        ],
      ),
    );
  }

  Future<void> _testConnection() async {
    if (connectedPCIP == null || connectedPCPort == null) {
      return;
    }

    final ip = connectedPCIP!;
    final port = connectedPCPort!;

    try {
      print('Testing connection to $ip:$port');
      final uri = Uri.parse('http://$ip:$port/api/info');
      
      final response = await http.get(uri).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          throw Exception('Connection timeout. Please check:\n1. Backend server is running\n2. Both devices on same WiFi\n3. Firewall allows connections');
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Connection successful! Server info: $data');
        
        if (mounted) {
          setState(() {
            isConnected = true;
          });
          // Load files after successful connection
          _loadFiles();
        }
      } else {
        throw Exception('Server returned status code: ${response.statusCode}');
      }
    } catch (e) {
      print('Connection test failed: $e');
      if (mounted) {
        setState(() {
          isConnected = false;
          connectedPCIP = null;
          connectedPCPort = null;
        });
        _showErrorDialog(
          'Cannot connect to PC at $ip:$port.\n\n'
          'Please verify:\n'
          '1. Backend server is running on the PC\n'
          '   (Run: cd backend && go run main.go)\n'
          '2. Both devices are on the same WiFi network\n'
          '3. Windows Firewall allows connections on port 8080\n'
          '   (Check Windows Firewall settings)\n'
          '4. The IP address is correct\n\n'
          'Error: $e'
        );
      }
    }
  }

  Future<void> _loadFiles() async {
    if (!isConnected || connectedPCIP == null || connectedPCPort == null) {
      print('Cannot load files: Not connected');
      return;
    }
    
    await _loadPCFiles();
    await _loadPhoneFiles();
  }

  Future<void> _loadPCFiles() async {
    if (connectedPCIP == null || connectedPCPort == null) {
      print('Cannot load PC files: Missing connection info');
      return;
    }
    
    try {
      final uri = Uri.parse('http://$connectedPCIP:$connectedPCPort/api/files/list');
      print('Attempting to connect to: $uri');
      
      final response = await http.get(uri).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          throw Exception('Connection timeout. Make sure the PC server is running and both devices are on the same network.');
        },
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            pcFiles = (data as List).map((f) => FileInfo.fromJson(f)).toList();
          });
        }
        print('Successfully loaded ${pcFiles.length} files from PC');
      } else {
        throw Exception('Server returned status code: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading PC files: $e');
      // Show error to user
      if (mounted) {
        final ip = connectedPCIP;
        final port = connectedPCPort;
        setState(() {
          isConnected = false;
          connectedPCIP = null;
          connectedPCPort = null;
        });
        _showErrorDialog('Cannot connect to PC at $ip:$port.\n\nMake sure:\n1. The backend server is running on the PC\n2. Both devices are on the same WiFi network\n3. The IP address is correct\n\nError: $e');
      }
    }
  }

  Future<void> _loadPhoneFiles() async {
    try {
      final dir = Directory(phoneFolderPath!);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      final files = <FileSystemEntity>[];
      await for (var entity in dir.list()) {
        files.add(entity);
      }

      setState(() {
        phoneFiles = files.map((file) {
          final stat = file.statSync();
          return FileInfo(
            name: path.basename(file.path),
            size: stat.size,
            isDir: stat.type == FileSystemEntityType.directory,
            modified: stat.modified.toString(),
          );
        }).toList();
      });
    } catch (e) {
      print('Error loading phone files: $e');
    }
  }

  Future<void> _transferFiles(String mode) async {
    if (!isConnected || connectedPCIP == null || connectedPCPort == null) {
      _showErrorDialog('No device connected');
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('http://$connectedPCIP:$connectedPCPort/api/files/transfer'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'mode': mode,
          'files': [],
        }),
      );

      if (response.statusCode == 200) {
        if (mode == 'pc_to_phone') {
          await _downloadFilesFromPC();
        } else if (mode == 'phone_to_pc') {
          await _uploadFilesToPC();
        } else if (mode == 'bidirectional') {
          await _bidirectionalTransfer();
        }
        _showSuccessDialog('Files transferred successfully!');
        _loadFiles();
      }
    } catch (e) {
      _showErrorDialog('Error transferring files: $e');
    }
  }

  Future<void> _downloadFilesFromPC() async {
    for (var fileInfo in pcFiles) {
      if (!fileInfo.isDir) {
        try {
          final response = await http.get(
            Uri.parse('http://$connectedPCIP:$connectedPCPort/api/files/download?file=${fileInfo.name}'),
          );
          if (response.statusCode == 200) {
            final file = File(path.join(phoneFolderPath!, fileInfo.name));
            await file.writeAsBytes(response.bodyBytes);
          }
        } catch (e) {
          print('Error downloading file ${fileInfo.name}: $e');
        }
      }
    }
  }

  Future<void> _uploadFilesToPC() async {
    for (var fileInfo in phoneFiles) {
      if (!fileInfo.isDir) {
        final file = File(path.join(phoneFolderPath!, fileInfo.name));
        if (await file.exists()) {
          final request = http.MultipartRequest(
            'POST',
            Uri.parse('http://$connectedPCIP:$connectedPCPort/api/files/upload'),
          );
          request.files.add(
            await http.MultipartFile.fromPath('file', file.path),
          );
          await request.send();
        }
      }
    }
  }

  Future<void> _bidirectionalTransfer() async {
    await _downloadFilesFromPC();
    await _uploadFilesToPC();
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Success'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('EasyShare Mobile'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Connection Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Connection',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    if (mobileIP != null) ...[
                      Row(
                        children: [
                          const Icon(Icons.phone_android, size: 20),
                          const SizedBox(width: 8),
                          const Text(
                            'Mobile IP: ',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            mobileIP!,
                            style: const TextStyle(fontFamily: 'monospace'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    ElevatedButton.icon(
                      onPressed: _scanQRCode,
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan QR Code to Connect'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _scanDevices,
                      icon: const Icon(Icons.search),
                      label: const Text('Enter IP Manually'),
                    ),
                    if (isConnected) ...[
                      const SizedBox(height: 16),
                      Chip(
                        label: Text('Connected to: $connectedPCIP:$connectedPCPort'),
                        backgroundColor: Colors.green,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Transfer Buttons
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Transfer Files',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: isConnected
                          ? () => _transferFiles('pc_to_phone')
                          : null,
                      icon: const Icon(Icons.arrow_downward),
                      label: const Text('Share from PC to Phone'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: isConnected
                          ? () => _transferFiles('phone_to_pc')
                          : null,
                      icon: const Icon(Icons.arrow_upward),
                      label: const Text('Share from Phone to PC'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: isConnected
                          ? () => _transferFiles('bidirectional')
                          : null,
                      icon: const Icon(Icons.sync),
                      label: const Text('Copy Both Content to Each Other'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Files List
            SizedBox(
              height: 300,
              child: Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'PC Files',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: pcFiles.length,
                                itemBuilder: (context, index) {
                                  final file = pcFiles[index];
                                  return ListTile(
                                    leading: Icon(file.isDir ? Icons.folder : Icons.insert_drive_file),
                                    title: Text(file.name),
                                    subtitle: Text('${(file.size / 1024).toStringAsFixed(2)} KB'),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Phone Files',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text('Folder: $phoneFolderPath'),
                            const SizedBox(height: 8),
                            Expanded(
                              child: ListView.builder(
                                itemCount: phoneFiles.length,
                                itemBuilder: (context, index) {
                                  final file = phoneFiles[index];
                                  return ListTile(
                                    leading: Icon(file.isDir ? Icons.folder : Icons.insert_drive_file),
                                    title: Text(file.name),
                                    subtitle: Text('${(file.size / 1024).toStringAsFixed(2)} KB'),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class QRScannerScreen extends StatefulWidget {
  final Function(String) onQRCodeScanned;

  const QRScannerScreen({
    super.key,
    required this.onQRCodeScanned,
  });

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final MobileScannerController controller = MobileScannerController();
  bool _isProcessing = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _handleQRCodeDetected(String data) async {
    if (_isProcessing) return;
    _isProcessing = true;

    // Stop the scanner first to prevent multiple detections
    try {
      await controller.stop();
    } catch (e) {
      print('Error stopping scanner: $e');
    }

    // Call the callback to store the data
    widget.onQRCodeScanned(data);

    // Navigate back after ensuring callback completes
    if (mounted) {
      // Small delay to ensure state is updated
      await Future.delayed(const Duration(milliseconds: 150));
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR Code'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on),
            onPressed: () => controller.toggleTorch(),
          ),
        ],
      ),
      body: MobileScanner(
        controller: controller,
        onDetect: (capture) {
          if (_isProcessing) return;
          
          final List<Barcode> barcodes = capture.barcodes;
          for (final barcode in barcodes) {
            if (barcode.rawValue != null && barcode.rawValue!.isNotEmpty) {
              _handleQRCodeDetected(barcode.rawValue!);
              break;
            }
          }
        },
      ),
    );
  }
}

class FileInfo {
  final String name;
  final int size;
  final bool isDir;
  final String modified;

  FileInfo({
    required this.name,
    required this.size,
    required this.isDir,
    required this.modified,
  });

  factory FileInfo.fromJson(Map<String, dynamic> json) {
    return FileInfo(
      name: json['name'] ?? '',
      size: json['size']?.toInt() ?? 0,
      isDir: json['isDir'] ?? false,
      modified: json['modified'] ?? '',
    );
  }
}

