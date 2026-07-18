import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:employee_call_recorder/providers/settings_provider.dart';
import 'package:employee_call_recorder/services/native_bridge_service.dart';
import 'package:employee_call_recorder/theme/app_theme.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final settingsState = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Settings'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Recording settings
            Text(
              'Recording',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text('Enable Recording'),
                    subtitle: Text('Automatically record all calls'),
                    value: settingsState.recordingEnabled,
                    onChanged: (value) {
                      ref
                          .read(settingsProvider.notifier)
                          .setRecordingEnabled(value);
                    },
                  ),
                  Divider(),
                  ListTile(
                    title: Text('Recording Folder'),
                    subtitle:
                        Text(settingsState.recordingFolderPath ?? 'Default'),
                    trailing: Icon(Icons.chevron_right),
                    onTap: () async {
                      // Implement folder picker if needed
                    },
                  ),
                  Divider(),
                  SwitchListTile(
                    title: Text('Enable Location'),
                    subtitle: Text('Tag recordings with location'),
                    value: settingsState.enableLocation,
                    onChanged: (value) {
                      ref
                          .read(settingsProvider.notifier)
                          .setEnableLocation(value);
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),

            // Upload settings
            Text(
              'Upload & Sync',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text('Auto-Retry Uploads'),
                    subtitle: Text('Automatically retry failed uploads'),
                    value: settingsState.autoRetryUploads,
                    onChanged: (value) {
                      ref
                          .read(settingsProvider.notifier)
                          .setAutoRetryUploads(value);
                    },
                  ),
                  Divider(),
                  SwitchListTile(
                    title: Text('Remote Sync'),
                    subtitle: Text('Sync recordings to cloud'),
                    value: settingsState.enableRemoteSync,
                    onChanged: (value) {
                      ref
                          .read(settingsProvider.notifier)
                          .setEnableRemoteSync(value);
                    },
                  ),
                  Divider(),
                  ListTile(
                    title: Text('Delete After'),
                    subtitle: Text(
                      '${settingsState.deleteAfterDays} days',
                    ),
                    trailing: Icon(Icons.chevron_right),
                    onTap: () {
                      _showDeleteAfterDialog();
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),

            // Diagnostics
            Text(
              'Diagnostics',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text('Service Status'),
                    subtitle: Text('Check if service is running'),
                    trailing: Icon(Icons.chevron_right),
                    onTap: _checkServiceStatus,
                  ),
                  Divider(),
                  ListTile(
                    title: Text('Test Microphone'),
                    subtitle: Text('Verify microphone recording'),
                    trailing: Icon(Icons.chevron_right),
                    onTap: _testMicrophone,
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),

            // About
            Text(
              'About',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text('App Version'),
                    subtitle: Text('1.0.0'),
                  ),
                  Divider(),
                  ListTile(
                    title: Text('Organization'),
                    subtitle: Text('HAB Business Solutions'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteAfterDialog() {
    final settingsState = ref.read(settingsProvider);
    final selectedDays = [7, 14, 30, 60, 90];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Recordings After'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: selectedDays.map((days) {
            return RadioListTile(
              title: Text('$days days'),
              value: days,
              groupValue: settingsState.deleteAfterDays,
              onChanged: (value) {
                ref
                    .read(settingsProvider.notifier)
                    .setDeleteAfterDays(value ?? 30);
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _checkServiceStatus() async {
    try {
      final status = await nativeBridgeService.getServiceStatus();
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Service Status'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Running: ${status['isRunning'] ?? false}'),
              Text('Employee ID: ${status['employeeId'] ?? 'N/A'}'),
              Text('Folder: ${status['folderPath'] ?? 'N/A'}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _testMicrophone() async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Testing microphone...')),
      );

      final result = await nativeBridgeService.testMicrophone();

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Microphone Test'),
          content: Text(
            result
                ? 'Microphone is working correctly'
                : 'Microphone test failed',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }
}
