import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'port_service.dart';

void main() {
  runApp(const PortMirrorApp());
}

class PortMirrorApp extends StatelessWidget {
  const PortMirrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Port Mirror',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const PortMirrorHomePage(),
    );
  }
}

class PortMirrorHomePage extends StatefulWidget {
  const PortMirrorHomePage({super.key});

  @override
  State<PortMirrorHomePage> createState() => _PortMirrorHomePageState();
}

class _PortMirrorHomePageState extends State<PortMirrorHomePage> {
  bool _isPortEnabled = false;
  bool _isLoading = false;
  String? _ipAddress;
  String? _errorMessage;
  bool _permissionsGranted = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    _updateStatus();
  }

  Future<void> _checkPermissions() async {
    // Check if permissions are already granted
    bool notificationPermission = true;

    if (await Permission.notification.isGranted) {
      notificationPermission = true;
    }

    setState(() {
      _permissionsGranted = notificationPermission;
    });
  }

  Future<void> _requestPermissions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Request notification permission (required for Android 13+)
      final status = await Permission.notification.request();

      if (status.isGranted) {
        setState(() {
          _permissionsGranted = true;
          _errorMessage = null;
        });
      } else if (status.isDenied) {
        setState(() {
          _errorMessage =
              'Notification permission is required for background service';
        });
      } else if (status.isPermanentlyDenied) {
        setState(() {
          _errorMessage = 'Please enable notifications in Settings';
        });
        openAppSettings();
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error requesting permissions: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _updateStatus() async {
    final isRunning = await PortServiceHelper.isServiceRunning();
    final ip = await PortServiceHelper.getIpAddress();

    setState(() {
      _isPortEnabled = isRunning;
      _ipAddress = ip;
    });
  }

  Future<void> _togglePort() async {
    if (!_permissionsGranted) {
      await _requestPermissions();
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      if (_isPortEnabled) {
        // Stop the service
        await PortServiceHelper.stopService();
        setState(() {
          _isPortEnabled = false;
        });
      } else {
        // Start the service
        await PortServiceHelper.startService();
        setState(() {
          _isPortEnabled = true;
        });
      }

      // Update IP address
      await _updateStatus();
    } catch (e) {
      setState(() {
        _errorMessage = 'Error toggling port: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Port Mirror'),
        centerTitle: true,
        elevation: 2,
        backgroundColor: theme.colorScheme.inversePrimary,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Status Card
              Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Icon(
                        _isPortEnabled
                            ? Icons.wifi_tethering
                            : Icons.wifi_tethering_off,
                        size: 80,
                        color: _isPortEnabled ? Colors.green : Colors.grey,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Port Status',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isPortEnabled ? 'ENABLED' : 'DISABLED',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: _isPortEnabled ? Colors.green : Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Network Info Card
              Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Network Information',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildInfoRow(
                        'IP Address',
                        _ipAddress ?? 'Not available',
                      ),
                      const SizedBox(height: 12),
                      _buildInfoRow('Port', '5555'),
                      const SizedBox(height: 12),
                      _buildInfoRow('Protocol', 'TCP'),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Permissions Warning
              if (!_permissionsGranted)
                Card(
                  color: Colors.orange.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber,
                          color: Colors.orange.shade700,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Permissions required for background service',
                            style: TextStyle(color: Colors.orange.shade900),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Error Message
              if (_errorMessage != null)
                Card(
                  color: Colors.red.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: Colors.red.shade700),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(color: Colors.red.shade900),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 24),

              // Toggle Button
              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _togglePort,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(_isPortEnabled ? Icons.stop : Icons.play_arrow),
                  label: Text(
                    _isLoading
                        ? 'Please wait...'
                        : _isPortEnabled
                        ? 'Disable Port'
                        : 'Enable Port',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isPortEnabled ? Colors.red : Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Refresh Button
              OutlinedButton.icon(
                onPressed: _isLoading ? null : _updateStatus,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh Status'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),

              const SizedBox(height: 32),

              // Instructions Card
              Card(
                color: theme.colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.help_outline,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'How to use',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildInstructionItem(
                        '1. Grant notification permission when prompted',
                      ),
                      _buildInstructionItem(
                        '2. Tap "Enable Port" to start the service',
                      ),
                      _buildInstructionItem(
                        '3. Service runs in background with notification',
                      ),
                      _buildInstructionItem(
                        '4. Connect from other devices using IP:5555',
                      ),
                      _buildInstructionItem(
                        '5. Tap "Disable Port" to stop the service',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildInstructionItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, size: 16, color: Colors.green),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
