import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:employee_call_recorder/providers/auth_provider.dart';
import 'package:employee_call_recorder/providers/permission_provider.dart';
import 'package:employee_call_recorder/providers/settings_provider.dart';
import 'package:employee_call_recorder/services/native_bridge_service.dart';
import 'package:employee_call_recorder/theme/app_theme.dart';
import 'package:employee_call_recorder/screens/permissions_screen.dart';
import 'package:employee_call_recorder/screens/recording_history_screen.dart';
import 'package:employee_call_recorder/screens/settings_screen.dart';
import 'package:employee_call_recorder/screens/login_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    await ref.read(permissionProvider.notifier).checkAllPermissions();
  }

  Future<void> _toggleRecording(bool enable) async {
    try {
      final authState = ref.read(authProvider);
      final settingsState = ref.read(settingsProvider);

      if (!authState.isLoggedIn) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please log in first')),
        );
        return;
      }

      if (enable) {
        // Check permissions
        final permState = ref.read(permissionProvider);
        if (!permState.allPermissionsGranted) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => PermissionsScreen()),
          );
          return;
        }

        // Start service
        final folderPath = settingsState.recordingFolderPath ?? '';
        final success = await nativeBridgeService.startService(
          folderPath: folderPath,
          employeeId: authState.currentEmployee!.id,
          employeeName: authState.currentEmployee!.name,
        );

        if (success) {
          await ref.read(settingsProvider.notifier).setRecordingEnabled(true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Recording started')),
          );
        }
      } else {
        // Stop service
        final success = await nativeBridgeService.stopService();
        if (success) {
          await ref.read(settingsProvider.notifier).setRecordingEnabled(false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Recording stopped')),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final settingsState = ref.watch(settingsProvider);
    final permState = ref.watch(permissionProvider);

    final screens = [
      _buildHomeTab(),
      RecordingHistoryScreen(),
      SettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('Call Recorder Dashboard'),
        elevation: 0,
        actions: [
          PopupMenuButton(
            itemBuilder: (context) => [
              PopupMenuItem(
                child: Text('Logout'),
                onTap: () async {
                  await ref.read(authProvider.notifier).logout();
                  if (mounted) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => LoginScreen()),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    final authState = ref.watch(authProvider);
    final settingsState = ref.watch(settingsProvider);
    final permState = ref.watch(permissionProvider);

    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome card
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back, ${authState.currentEmployee?.name ?? 'User'}!',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  SizedBox(height: 8),
                  Text(
                    authState.currentEmployee?.email ?? '',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 24),

          // Recording status
          Text(
            'Recording Status',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          SizedBox(height: 12),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: settingsState.recordingEnabled
                          ? AppTheme.successColor.withOpacity(0.1)
                          : AppTheme.dividerColor,
                    ),
                    child: Icon(
                      settingsState.recordingEnabled
                          ? Icons.fiber_manual_record
                          : Icons.stop_circle_outlined,
                      size: 50,
                      color: settingsState.recordingEnabled
                          ? AppTheme.successColor
                          : AppTheme.primaryColor,
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    settingsState.recordingEnabled
                        ? 'Recording Active'
                        : 'Recording Inactive',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  SizedBox(height: 24),
                  if (!permState.allPermissionsGranted) ...[
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.warningColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning, color: AppTheme.warningColor),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${permState.missingPermissions.length} permission(s) missing',
                              style: TextStyle(color: AppTheme.warningColor),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          _toggleRecording(!settingsState.recordingEnabled),
                      icon: Icon(settingsState.recordingEnabled
                          ? Icons.stop
                          : Icons.play_arrow),
                      label: Text(settingsState.recordingEnabled
                          ? 'Stop Recording'
                          : 'Start Recording'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 24),

          // Quick actions
          Text(
            'Quick Actions',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          SizedBox(height: 12),
          Column(
            children: [
              if (!permState.allPermissionsGranted)
                _buildQuickActionTile(
                  icon: Icons.security,
                  title: 'Grant Permissions',
                  subtitle: '${permState.missingPermissions.length} missing',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => PermissionsScreen()),
                    );
                  },
                ),
              _buildQuickActionTile(
                icon: Icons.history,
                title: 'View History',
                subtitle: 'All recorded calls',
                onTap: () => setState(() => _selectedIndex = 1),
              ),
              _buildQuickActionTile(
                icon: Icons.settings,
                title: 'Settings',
                subtitle: 'Configure app',
                onTap: () => setState(() => _selectedIndex = 2),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: AppTheme.primaryColor),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
