import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:employee_call_recorder/providers/permission_provider.dart';
import 'package:employee_call_recorder/theme/app_theme.dart';

class PermissionsScreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(permissionProvider.notifier).checkAllPermissions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final permState = ref.watch(permissionProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Permissions'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              color: AppTheme.successColor.withOpacity(0.1),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: AppTheme.successColor,
                          size: 24,
                        ),
                        SizedBox(width: 8),
                        Text(
                          permState.allPermissionsGranted
                              ? 'All Permissions Granted'
                              : 'Missing Permissions',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      permState.allPermissionsGranted
                          ? 'You can now use all app features'
                          : 'Grant the required permissions to enable recording',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24),
            Text(
              'Required Permissions',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 12),
            _buildPermissionTile(
              icon: Icons.mic,
              title: 'Microphone',
              subtitle: 'Required to record calls',
              granted: _isPermissionGranted('RECORD_AUDIO', permState),
              onTap: () =>
                  ref.read(permissionProvider.notifier).requestRecordAudio(),
            ),
            _buildPermissionTile(
              icon: Icons.phone,
              title: 'Phone State',
              subtitle: 'Required to detect calls',
              granted: _isPermissionGranted('READ_PHONE_STATE', permState),
              onTap: () =>
                  ref.read(permissionProvider.notifier).requestPhoneState(),
            ),
            _buildPermissionTile(
              icon: Icons.location_on,
              title: 'Location',
              subtitle: 'Optional: To tag recordings with location',
              granted: _isPermissionGranted('LOCATION', permState),
              onTap: () =>
                  ref.read(permissionProvider.notifier).requestLocation(),
            ),
            _buildPermissionTile(
              icon: Icons.storage,
              title: 'Storage',
              subtitle: 'Required to save recordings',
              granted: _isPermissionGranted('STORAGE', permState),
              onTap: () =>
                  ref.read(permissionProvider.notifier).requestStorage(),
            ),
            _buildPermissionTile(
              icon: Icons.notifications,
              title: 'Notifications',
              subtitle: 'To show recording status',
              granted: _isPermissionGranted('NOTIFICATION', permState),
              onTap: () =>
                  ref.read(permissionProvider.notifier).requestNotification(),
            ),
            SizedBox(height: 24),
            if (!permState.allPermissionsGranted) ...[
              Card(
                color: AppTheme.infoColor.withOpacity(0.1),
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.info, color: Color(0xFF1976D2)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You can change permissions anytime in Settings',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () =>
                      ref.read(permissionProvider.notifier).openAppSettings(),
                  child: Text('Open App Settings'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool _isPermissionGranted(String name, PermissionState state) {
    return state.permissionStatus.any((p) => p.name == name && p.isGranted);
  }

  Widget _buildPermissionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool granted,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(
          icon,
          color: granted ? AppTheme.successColor : AppTheme.primaryColor,
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: granted
            ? Icon(Icons.check_circle, color: AppTheme.successColor)
            : ElevatedButton(
                onPressed: onTap,
                child: Text('Grant'),
              ),
      ),
    );
  }
}
