import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:employee_call_recorder/providers/recording_provider.dart';
import 'package:employee_call_recorder/models/recording_metadata.dart';
import 'package:employee_call_recorder/theme/app_theme.dart';
import 'package:employee_call_recorder/widgets/recording_card.dart';

class RecordingHistoryScreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<RecordingHistoryScreen> createState() =>
      _RecordingHistoryScreenState();
}

class _RecordingHistoryScreenState
    extends ConsumerState<RecordingHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(recordingNotifierProvider.notifier).loadRecordings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final recordingState = ref.watch(recordingNotifierProvider);
    final failedUploads = ref.watch(failedUploadsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Recording History'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref
              .read(recordingNotifierProvider.notifier)
              .loadRecordings();
        },
        child: recordingState.isLoading && recordingState.recordings.isEmpty
            ? Center(child: CircularProgressIndicator())
            : recordingState.recordings.isEmpty
                ? _buildEmptyState()
                : Column(
                    children: [
                      failedUploads.when(
                        data: (failed) => failed.isNotEmpty
                            ? _buildFailedUploadsCard(failed)
                            : SizedBox.shrink(),
                        loading: () => SizedBox.shrink(),
                        error: (_, __) => SizedBox.shrink(),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: EdgeInsets.all(12),
                          itemCount: recordingState.recordings.length,
                          itemBuilder: (context, index) {
                            final recording =
                                recordingState.recordings[index];
                            return RecordingCard(
                              recording: recording,
                              onDelete: () {
                                ref
                                    .read(recordingNotifierProvider.notifier)
                                    .deleteRecording(recording.id);
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 64,
            color: AppTheme.dividerColor,
          ),
          SizedBox(height: 16),
          Text(
            'No recordings yet',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          SizedBox(height: 8),
          Text(
            'Calls will appear here once recorded',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildFailedUploadsCard(List<RecordingMetadata> failed) {
    return Container(
      margin: EdgeInsets.all(12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.errorColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error, color: AppTheme.errorColor),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${failed.length} recording(s) failed to upload',
                  style: TextStyle(
                    color: AppTheme.errorColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  ref
                      .read(recordingNotifierProvider.notifier)
                      .retryFailedUploads();
                },
                child: Text('Retry'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
