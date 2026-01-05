import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as path;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EasyShare Desktop',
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
  String? serverIP;
  String? serverPort;
  String? deviceID;
  String? pcFolderPath;
  bool isConnected = false;
  String? connectedDeviceIP;
  List<FileInfo> pcFiles = [];
  List<FileInfo> phoneFiles = [];

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Get PC folder path
    final documentsDir = await getApplicationDocumentsDirectory();
    pcFolderPath = path.join(documentsDir.parent.path, 'Documents', 'EasySharePC');
    final dir = Directory(pcFolderPath!);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    // Get connection info
    await _getConnectionInfo();
    setState(() {});
  }

  Future<void> _getConnectionInfo() async {
    try {
      final response = await http.get(Uri.parse('http://localhost:8080/api/info'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          serverIP = data['ip'];
          serverPort = data['port'];
          deviceID = data['deviceId'];
        });
      }
    } catch (e) {
      print('Error getting connection info: $e');
    }
  }

  Future<void> _scanDevices() async {
    try {
      final response = await http.get(Uri.parse('http://localhost:8080/api/scan'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List && data.isNotEmpty) {
          // Filter out the local device (current server)
          final otherDevices = data.where((device) {
            return device['ip'] != serverIP;
          }).toList();
          
          if (otherDevices.isEmpty) {
            _showErrorDialog('No other devices found on the network.\n\nMake sure other devices are running EasyShare and connected to the same WiFi network.');
          } else {
            // Show device selection dialog
            _showDeviceSelectionDialog(otherDevices);
          }
        } else {
          _showErrorDialog('No devices found on the network.\n\nMake sure other devices are running EasyShare and connected to the same WiFi network.');
        }
      }
    } catch (e) {
      _showErrorDialog('Error scanning devices: $e');
    }
  }

  void _showDeviceSelectionDialog(List devices) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Device'),
        content: SizedBox(
          width: 300,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: devices.length,
            itemBuilder: (context, index) {
              final device = devices[index];
              return ListTile(
                title: Text('Device: ${device['deviceId']}'),
                subtitle: Text('IP: ${device['ip']}:${device['port']}'),
                onTap: () {
                  setState(() {
                    connectedDeviceIP = device['ip'];
                    isConnected = true;
                  });
                  Navigator.pop(context);
                  _loadFiles();
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _loadFiles() async {
    await _loadPCFiles();
    await _loadPhoneFiles();
  }

  Future<void> _loadPCFiles() async {
    try {
      final response = await http.get(
        Uri.parse('http://localhost:8080/api/files/list'),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          pcFiles = (data as List).map((f) => FileInfo.fromJson(f)).toList();
        });
      }
    } catch (e) {
      print('Error loading PC files: $e');
    }
  }

  Future<void> _loadPhoneFiles() async {
    // Phone files are managed locally on the phone
    // We can't directly list them from PC, but transfer will work
    // This is a placeholder - in a real implementation, you might want
    // the phone to send its file list to the server
    setState(() {
      phoneFiles = [];
    });
  }

  Future<void> _transferFiles(String mode) async {
    if (connectedDeviceIP == null) {
      _showErrorDialog('No device connected');
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('http://$connectedDeviceIP:8080/api/files/transfer'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'mode': mode,
          'files': [],
        }),
      );

      if (response.statusCode == 200) {
        if (mode == 'pc_to_phone') {
          await _uploadFilesToPhone();
        } else if (mode == 'phone_to_pc') {
          await _downloadFilesFromPhone();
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

  Future<void> _uploadFilesToPhone() async {
    if (connectedDeviceIP == null) return;
    for (var fileInfo in pcFiles) {
      if (!fileInfo.isDir) {
        final file = File(path.join(pcFolderPath!, fileInfo.name));
        if (await file.exists()) {
          try {
            final request = http.MultipartRequest(
              'POST',
              Uri.parse('http://$connectedDeviceIP:8080/api/files/upload'),
            );
            request.files.add(
              await http.MultipartFile.fromPath('file', file.path),
            );
            final response = await request.send();
            if (response.statusCode != 200) {
              print('Error uploading ${fileInfo.name}: ${response.statusCode}');
            }
          } catch (e) {
            print('Error uploading ${fileInfo.name}: $e');
          }
        }
      }
    }
  }

  Future<void> _downloadFilesFromPhone() async {
    // Note: Phone files are uploaded to PC server first, then we download them
    // This is handled by the phone app uploading files when Phone to PC is selected
    // For bidirectional, the phone will upload its files first
    print('Download from phone: Phone should upload files to server first');
  }

  Future<void> _bidirectionalTransfer() async {
    await _uploadFilesToPhone();
    await _downloadFilesFromPhone();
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
        title: const Text('EasyShare Desktop'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Connection Info Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Connection Information',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    if (serverIP != null) ...[
                      Text('IP Address: $serverIP'),
                      Text('Port: $serverPort'),
                      Text('Device ID: $deviceID'),
                      const SizedBox(height: 16),
                      if (serverIP != null && serverPort != null)
                        QrImageView(
                          data: json.encode({
                            'ip': serverIP,
                            'port': serverPort,
                            'deviceId': deviceID,
                          }),
                          version: QrVersions.auto,
                          size: 200.0,
                        ),
                    ],
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _scanDevices,
                      icon: const Icon(Icons.search),
                      label: const Text('Scan for Devices'),
                    ),
                    if (isConnected) ...[
                      const SizedBox(height: 8),
                      Chip(
                        label: Text('Connected to: $connectedDeviceIP'),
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
              height: 400,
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
                            Text('Folder: $pcFolderPath'),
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
                            const Text('Folder: EasyShareAndroid (on phone)'),
                            const SizedBox(height: 8),
                            Expanded(
                              child: phoneFiles.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'Phone files are managed on the phone.\nUse transfer buttons to sync files.',
                                        textAlign: TextAlign.center,
                                      ),
                                    )
                                  : ListView.builder(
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

