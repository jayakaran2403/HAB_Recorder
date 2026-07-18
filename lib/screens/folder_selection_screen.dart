import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:employee_call_recorder/theme/app_theme.dart';

class FolderSelectionScreen extends StatefulWidget {
  final Function(String) onFolderSelected;

  const FolderSelectionScreen({
    required this.onFolderSelected,
  });

  @override
  State<FolderSelectionScreen> createState() => _FolderSelectionScreenState();
}

class _FolderSelectionScreenState extends State<FolderSelectionScreen> {
  String? _selectedFolder;

  Future<void> _selectFolder() async {
    try {
      final result = await FilePicker.platform.getDirectoryPath();
      if (result != null) {
        setState(() => _selectedFolder = result);
        widget.onFolderSelected(result);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error selecting folder: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Select Folder'),
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Choose where to save recordings',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            SizedBox(height: 24),
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.folder, size: 48, color: AppTheme.primaryColor),
                    SizedBox(height: 16),
                    Text(
                      'Selected Folder',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    SizedBox(height: 8),
                    Text(
                      _selectedFolder ?? 'No folder selected',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _selectFolder,
                        icon: Icon(Icons.folder_open),
                        label: Text('Browse'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    _selectedFolder != null ? () => Navigator.pop(context) : null,
                child: Text('Confirm'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
