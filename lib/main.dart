import 'package:flutter/material.dart';
import 'dart:io';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WiFi Scanner',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
      ),
      home: const WifiScannerPage(title: 'WiFi Networks'),
    );
  }
}

class WiFiNetwork {
  final String ssid;
  final String bssid;
  final int frequency;
  final int signalLevel;
  final String flags;

  WiFiNetwork({
    required this.ssid,
    required this.bssid,
    required this.frequency,
    required this.signalLevel,
    required this.flags,
  });

  bool get isSecured => flags.contains('WPA') || flags.contains('WEP');

  String get securityType {
    if (flags.contains('WPA3')) return 'WPA3';
    if (flags.contains('WPA2')) return 'WPA2';
    if (flags.contains('WPA')) return 'WPA';
    if (flags.contains('WEP')) return 'WEP';
    return 'Open';
  }
}

class WifiScannerPage extends StatefulWidget {
  const WifiScannerPage({super.key, required this.title});

  final String title;

  @override
  State<WifiScannerPage> createState() => _WifiScannerPageState();
}

class _WifiScannerPageState extends State<WifiScannerPage> {
  List<WiFiNetwork> _wifiNetworks = [];
  bool _isScanning = false;
  String _errorMessage = '';
  bool _demoMode = false;

  @override
  void initState() {
    super.initState();
    _scanWifiNetworks();
  }

  List<WiFiNetwork> _generateDemoNetworks() {
    return [
      WiFiNetwork(
        ssid: 'Home_WiFi_5G',
        bssid: '00:1a:2b:3c:4d:5e',
        frequency: 5180,
        signalLevel: -42,
        flags: '[WPA2-PSK-CCMP][ESS]',
      ),
      WiFiNetwork(
        ssid: 'CoffeeShop_Guest',
        bssid: '11:2a:3b:4c:5d:6e',
        frequency: 2412,
        signalLevel: -55,
        flags: '[ESS]',
      ),
      WiFiNetwork(
        ssid: 'Neighbor_Network',
        bssid: '22:3a:4b:5c:6d:7e',
        frequency: 2437,
        signalLevel: -68,
        flags: '[WPA2-PSK-CCMP][WPS][ESS]',
      ),
      WiFiNetwork(
        ssid: 'Office_WiFi',
        bssid: '33:4a:5b:6c:7d:8e',
        frequency: 5240,
        signalLevel: -72,
        flags: '[WPA3-SAE][ESS]',
      ),
      WiFiNetwork(
        ssid: 'Guest_Network',
        bssid: '44:5a:6b:7c:8d:9e',
        frequency: 2462,
        signalLevel: -78,
        flags: '[WEP][ESS]',
      ),
      WiFiNetwork(
        ssid: 'Weak_Signal',
        bssid: '55:6a:7b:8c:9d:ae',
        frequency: 2484,
        signalLevel: -85,
        flags: '[WPA-PSK-TKIP][ESS]',
      ),
    ];
  }

  Future<String?> _getWifiInterface() async {
    try {
      // Check for wireless interfaces
      final result = await Process.run('iw', ['dev']);
      if (result.exitCode == 0) {
        final lines = result.stdout.toString().split('\n');
        for (final line in lines) {
          if (line.trim().startsWith('Interface ')) {
            return line.trim().split(' ')[1];
          }
        }
      }

      // Fallback: check for wlan interfaces
      final interfaces = await Process.run('ls', ['/sys/class/net/']);
      if (interfaces.exitCode == 0) {
        final interfaceList = interfaces.stdout.toString().split('\n');
        for (final interface in interfaceList) {
          if (interface.startsWith('wlan') || interface.startsWith('wlp')) {
            return interface;
          }
        }
      }
    } catch (e) {
      print('Error detecting WiFi interface: $e');
    }
    return null;
  }

  Future<void> _scanWifiNetworks() async {
    setState(() {
      _isScanning = true;
      _errorMessage = '';
    });

    try {
      // Detect WiFi interface
      final wifiInterface = await _getWifiInterface();

      if (wifiInterface == null) {
        // Enable demo mode with sample networks
        setState(() {
          _demoMode = true;
          _wifiNetworks = _generateDemoNetworks();
        });
        return;
      }

      // First, trigger a scan
      final scanResult = await Process.run('sudo', [
        'wpa_cli',
        '-i',
        wifiInterface,
        'scan',
      ]);

      if (scanResult.exitCode != 0) {
        // Try without specifying interface
        final scanResult2 = await Process.run('sudo', ['wpa_cli', 'scan']);
        if (scanResult2.exitCode != 0) {
          setState(() {
            _errorMessage =
                'Failed to trigger WiFi scan. wpa_supplicant may not be running or configured properly.';
          });
          return;
        }
      }

      // Wait a moment for the scan to complete
      await Future.delayed(const Duration(seconds: 3));

      // Get scan results
      final result = await Process.run('sudo', [
        'wpa_cli',
        '-i',
        wifiInterface,
        'scan_results',
      ]);

      if (result.exitCode == 0) {
        final networks = _parseWifiScanResults(result.stdout.toString());
        setState(() {
          _wifiNetworks = networks;
        });
      } else {
        // Try without specifying interface
        final result2 = await Process.run('sudo', ['wpa_cli', 'scan_results']);
        if (result2.exitCode == 0) {
          final networks = _parseWifiScanResults(result2.stdout.toString());
          setState(() {
            _wifiNetworks = networks;
          });
        } else {
          setState(() {
            _errorMessage =
                'Failed to get WiFi scan results: ${result.stderr}\n\nMake sure wpa_supplicant is running and you have proper permissions.';
          });
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage =
            'Error scanning WiFi networks: $e\n\nMake sure wpa_supplicant is installed and configured.';
      });
    } finally {
      setState(() {
        _isScanning = false;
      });
    }
  }

  List<WiFiNetwork> _parseWifiScanResults(String output) {
    final lines = output.split('\n');
    final networks = <WiFiNetwork>[];

    for (int i = 1; i < lines.length; i++) {
      // Skip header line
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      final parts = line.split('\t');
      if (parts.length >= 5) {
        try {
          final bssid = parts[0];
          final frequency = int.tryParse(parts[1]) ?? 0;
          final signalLevel = int.tryParse(parts[2]) ?? 0;
          final flags = parts[3];
          final ssid = parts[4];

          if (ssid.isNotEmpty) {
            networks.add(
              WiFiNetwork(
                ssid: ssid,
                bssid: bssid,
                frequency: frequency,
                signalLevel: signalLevel,
                flags: flags,
              ),
            );
          }
        } catch (e) {
          // Skip malformed lines
          continue;
        }
      }
    }

    // Sort by signal strength (higher is better)
    networks.sort((a, b) => b.signalLevel.compareTo(a.signalLevel));

    return networks;
  }

  IconData _getWifiIcon(int signalLevel) {
    if (signalLevel > -50) return Icons.wifi;
    if (signalLevel > -60) return Icons.wifi;
    if (signalLevel > -70) return Icons.wifi;
    if (signalLevel > -80) return Icons.wifi;
    return Icons.wifi_off;
  }

  Color _getSignalColor(int signalLevel) {
    if (signalLevel > -50) return Colors.green;
    if (signalLevel > -60) return Colors.lightGreen;
    if (signalLevel > -70) return Colors.orange;
    if (signalLevel > -80) return Colors.deepOrange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Column(
          children: [
            Text(widget.title),
            if (_demoMode)
              const Text(
                'Demo Mode - No WiFi interface',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _isScanning ? null : _scanWifiNetworks,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh WiFi networks',
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isScanning) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Scanning for WiFi networks...'),
          ],
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: Colors.red, size: 64),
            const SizedBox(height: 16),
            Text('Error', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _scanWifiNetworks,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (_wifiNetworks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wifi_off, color: Colors.grey, size: 64),
            const SizedBox(height: 16),
            Text(
              'No WiFi networks found',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text('Pull down to refresh'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _scanWifiNetworks,
      child: ListView.builder(
        itemCount: _wifiNetworks.length,
        itemBuilder: (context, index) {
          final network = _wifiNetworks[index];
          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ListTile(
              leading: Icon(
                _getWifiIcon(network.signalLevel),
                color: _getSignalColor(network.signalLevel),
              ),
              title: Text(
                network.ssid,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('BSSID: ${network.bssid}'),
                  Text('Frequency: ${network.frequency} MHz'),
                  Text('Signal: ${network.signalLevel} dBm'),
                ],
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    network.isSecured ? Icons.lock : Icons.lock_open,
                    color: network.isSecured ? Colors.red : Colors.green,
                  ),
                  Text(
                    network.securityType,
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
