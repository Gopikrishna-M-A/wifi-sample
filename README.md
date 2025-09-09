# WiFi Scanner Flutter App

A Flutter application that scans and displays available WiFi networks using `wpa_supplicant` subprocess calls.

## Features

- 🔍 **WiFi Network Scanning**: Uses `wpa_supplicant` to scan for available networks
- 📊 **Signal Strength Display**: Shows signal levels with color-coded indicators
- 🔒 **Security Information**: Displays security type (WPA3, WPA2, WPA, WEP, Open)
- 🖥️ **Cross-platform**: Works on Linux desktop and Android (with proper setup)
- 🔄 **Auto-refresh**: Pull-to-refresh functionality
- 🧪 **Demo Mode**: Automatically shows demo networks when no WiFi interface is detected

## Screenshots

The app displays WiFi networks in a clean, Material Design interface with:
- Network name (SSID)
- BSSID (MAC address)
- Frequency (MHz)
- Signal strength (dBm)
- Security type with lock/unlock icons

## Prerequisites

### For Linux Desktop
```bash
# Install wpa_supplicant
sudo apt install wpasupplicant

# Install wireless tools (optional, for interface detection)
sudo apt install wireless-tools

# Ensure your user can run wpa_cli with sudo
# Add to /etc/sudoers:
# your_username ALL=(ALL) NOPASSWD: /sbin/wpa_cli
```

### For Android
- Android 6.0+ (API level 23+)
- Location permission for WiFi scanning
- Device with WiFi capability

## Installation

1. **Clone the repository**
   ```bash
   cd /path/to/your/projects
   git clone <repository-url>
   cd wifi
   ```

2. **Install Flutter dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   
   For Linux desktop:
   ```bash
   flutter run -d linux
   ```
   
   For Android (with device connected):
   ```bash
   flutter run -d android
   ```

## Usage

1. **Launch the app** - It will automatically start scanning for WiFi networks
2. **View networks** - Browse the list of available networks with their details
3. **Refresh** - Tap the refresh button or pull down to scan again
4. **Demo mode** - If no WiFi interface is detected, the app shows sample networks

## Technical Details

### WiFi Scanning Process

1. **Interface Detection**: Uses `iw dev` and `/sys/class/net/` to find WiFi interfaces
2. **Scan Trigger**: Executes `sudo wpa_cli -i <interface> scan`
3. **Results Retrieval**: Calls `sudo wpa_cli -i <interface> scan_results`
4. **Parsing**: Extracts SSID, BSSID, frequency, signal level, and security flags

### Subprocess Commands Used

```bash
# Detect wireless interfaces
iw dev
ls /sys/class/net/

# Trigger WiFi scan
sudo wpa_cli -i wlan0 scan

# Get scan results
sudo wpa_cli -i wlan0 scan_results
```

### Network Information Displayed

- **SSID**: Network name
- **BSSID**: MAC address of access point
- **Frequency**: WiFi frequency in MHz
- **Signal Level**: Signal strength in dBm
- **Security**: WPA3, WPA2, WPA, WEP, or Open

## Permissions

### Android Permissions (AndroidManifest.xml)
```xml
<uses-permission android:name="android.permission.ACCESS_WIFI_STATE" />
<uses-permission android:name="android.permission.CHANGE_WIFI_STATE" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
```

### Linux Permissions
The app requires sudo access to `wpa_cli`. For security, you can configure sudoers to allow specific commands:

```bash
# Edit sudoers file
sudo visudo

# Add line (replace 'username' with your username):
username ALL=(ALL) NOPASSWD: /sbin/wpa_cli
```

## Troubleshooting

### Common Issues

1. **"No WiFi interface found"**
   - Ensure WiFi drivers are installed
   - Check if wireless interface exists: `ls /sys/class/net/`
   - Install wireless tools: `sudo apt install wireless-tools`

2. **"wpa_supplicant may not be running"**
   - Start wpa_supplicant: `sudo systemctl start wpa_supplicant`
   - Check status: `sudo systemctl status wpa_supplicant`

3. **Permission denied**
   - Configure sudo access for wpa_cli
   - Ensure user is in appropriate groups (netdev, sudo)

4. **No networks found**
   - Check if WiFi is enabled
   - Verify wpa_supplicant configuration
   - Try manual scan: `sudo wpa_cli scan; sudo wpa_cli scan_results`

### Testing Script

Use the included test script to verify functionality:
```bash
chmod +x test_wifi.sh
./test_wifi.sh
```

## Development

### Project Structure
```
lib/
├── main.dart          # Main application with WiFi scanning logic
android/
├── app/src/main/
    └── AndroidManifest.xml  # Android permissions
test_wifi.sh           # Shell script for testing wpa_supplicant
```

### Key Classes

- `WiFiNetwork`: Data model for network information
- `WifiScannerPage`: Main UI widget with scanning functionality
- `_WifiScannerPageState`: State management and subprocess execution

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test on both Linux and Android (if possible)
5. Submit a pull request

## License

This project is open source. See LICENSE file for details.

## Support

For issues and questions:
- Check the troubleshooting section
- Verify wpa_supplicant installation and configuration
- Test manually with `wpa_cli` commands
- Check system logs for wireless interface issues