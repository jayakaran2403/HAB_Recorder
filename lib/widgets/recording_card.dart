import 'package:flutter/material.dart';
import 'package:employee_call_recorder/models/recording_metadata.dart';
import 'package:employee_call_recorder/theme/app_theme.dart';

class RecordingCard extends StatelessWidget {
  final RecordingMetadata recording;
  final VoidCallback? onDelete;

  const RecordingCard({
    required this.recording,
    this.onDelete,
  });

  Color _getStatusColor() {
    switch (recording.status) {
      case RecordingStatus.inProgress:
        return AppTheme.warningColor;
      case RecordingStatus.completed:
        return AppTheme.primaryColor;
      case RecordingStatus.uploading:
        return AppTheme.primaryColor;
      case RecordingStatus.uploaded:
        return AppTheme.successColor;
      case RecordingStatus.failed:
        return AppTheme.errorColor;
    }
  }

  IconData _getStatusIcon() {
    switch (recording.status) {
      case RecordingStatus.inProgress:
        return Icons.hourglass_bottom;
      case RecordingStatus.completed:
        return Icons.check_circle;
      case RecordingStatus.uploading:
        return Icons.cloud_upload;
      case RecordingStatus.uploaded:
        return Icons.cloud_done;
      case RecordingStatus.failed:
        return Icons.error;
    }
  }

  Color _getQualityColor() {
    switch (recording.recordingQuality) {
      case RecordingQuality.GOOD:
        return Colors.green;
      case RecordingQuality.POOR:
        return Colors.orange;
      case RecordingQuality.SILENT:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Phone number + Status badge
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recording.phoneNumber,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        recording.formattedStartTime,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getStatusColor().withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getStatusIcon(),
                        size: 14,
                        color: _getStatusColor(),
                      ),
                      SizedBox(width: 4),
                      Text(
                        recording.status.name.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          color: _getStatusColor(),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),

            // Recording type and quality info
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.05),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Recording Type Badge
                  Row(
                    children: [
                      Icon(
                        recording.recordingType == RecordingType.FALLBACK
                            ? Icons.backup
                            : Icons.mic,
                        size: 14,
                        color: Colors.blue,
                      ),
                      SizedBox(width: 4),
                      Text(
                        recording.recordingTypeLabel,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.blue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  // Quality Badge
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: _getQualityColor().withOpacity(0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      recording.qualityLabel,
                      style: TextStyle(
                        fontSize: 10,
                        color: _getQualityColor(),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12),

            // Duration and Location
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (recording.duration != null)
                  Row(
                    children: [
                      Icon(Icons.timer, size: 16, color: Colors.grey),
                      SizedBox(width: 4),
                      Text(
                        recording.formattedDuration,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                if (recording.address != null)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: 16),
                      child: Row(
                        children: [
                          Icon(Icons.location_on, size: 16, color: Colors.grey),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              recording.address!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            // Fallback indicator
            if (recording.isFallbackUsed)
              Padding(
                padding: EdgeInsets.only(top: 8),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.warning_amber,
                        size: 12,
                        color: Colors.orange,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Fallback Recording Used',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.orange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Delete button
            if (onDelete != null) ...[
              SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: onDelete,
                  icon: Icon(Icons.delete, size: 16),
                  label: Text('Delete'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.errorColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
