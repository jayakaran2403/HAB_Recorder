package com.hab.callrecorder

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.media.AudioManager
import android.os.Build
import android.os.IBinder
import android.util.Log
import androidx.core.app.NotificationCompat
import io.flutter.plugin.common.EventChannel
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class CallRecordingService : Service() {

    companion object {
        private const val NOTIFICATION_ID = 1001
        private const val CHANNEL_ID = "call_recording_channel"
        private const val TAG = "CallRecordingService"
        private var eventSink: EventChannel.EventSink? = null

        fun setEventSink(sink: EventChannel.EventSink?) {
            eventSink = sink
        }

        private fun emitEvent(event: Map<String, Any?>) {
            try {
                eventSink?.success(event)
            } catch (e: Exception) {
                Log.e(TAG, "Error emitting event", e)
            }
        }
    }

    private lateinit var prefs: SharedPreferences
    private lateinit var audioRecorderManager: AudioRecorderManager
    private lateinit var locationHelper: LocationHelper
    private lateinit var notificationManager: NotificationManager
    private lateinit var audioManager: AudioManager
    private lateinit var fallbackRecordingHelper: FallbackRecordingHelper

    private var currentRecordingId: String? = null
    private var currentFilePath: String? = null
    private var recordingStartTime: Long = 0L
    private var recordingPhoneNumber: String? = null
    private var recordingType: AudioRecorderManager.RecordingType =
        AudioRecorderManager.RecordingType.PRIMARY

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "Service created")

        prefs = getSharedPreferences("app_prefs", Context.MODE_PRIVATE)
        notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        audioRecorderManager = AudioRecorderManager(this, prefs)
        locationHelper = LocationHelper(this, prefs)
        fallbackRecordingHelper = FallbackRecordingHelper(this, prefs)

        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        Log.d(TAG, "onStartCommand called")

        val folderPath = intent?.getStringExtra("folderPath")
            ?: prefs.getString("service_folder_path", null)
        val employeeId = intent?.getStringExtra("employeeId")
            ?: prefs.getString("service_employee_id", null)

        if (folderPath == null || employeeId == null) {
            Log.w(TAG, "Missing folder path or employee ID, stopping service")
            stopSelf()
            return START_NOT_STICKY
        }

        if (!audioRecorderManager.canRecord()) {
            Log.w(TAG, "Insufficient disk space")
            showNotification("Storage full — stop recording")
            return START_STICKY
        }

        // Save configuration
        prefs.edit().apply {
            putString("service_folder_path", folderPath)
            putString("service_employee_id", employeeId)
            putBoolean("recording_enabled", true)
            apply()
        }

        startForeground(NOTIFICATION_ID, createServiceNotification())
        Log.d(TAG, "Service started for: $employeeId")

        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    /**
     * ENHANCED: Start recording with fallback strategy
     */
    fun startRecording(phoneNumber: String) {
        if (currentRecordingId != null) {
            Log.w(TAG, "Recording already in progress")
            return
        }

        try {
            recordingPhoneNumber = phoneNumber
            currentRecordingId = generateRecordingId()
            recordingStartTime = System.currentTimeMillis()

            val folderPath = prefs.getString("service_folder_path", null) ?: return
            val employeeId = prefs.getString("service_employee_id", null) ?: return

            val recordingFile = buildRecordingPath(folderPath, employeeId, currentRecordingId!!)
            currentFilePath = recordingFile.absolutePath

            recordingFile.parentFile?.mkdirs()

            Log.d(TAG, "Attempting to start recording: $currentRecordingId")

            // Start with PRIMARY recording + fallback strategy
            audioRecorderManager.startRecordingWithFallback(
                currentFilePath!!,
                audioManager,
                onSuccess = { type ->
                    this.recordingType = type
                    Log.d(TAG, "Recording started with type: $type")

                    // Save state
                    prefs.edit().apply {
                        putString("current_recording_id", currentRecordingId)
                        putString("current_recording_file", currentFilePath)
                        putLong("current_recording_start", recordingStartTime)
                        putString("current_recording_phone", phoneNumber)
                        putString("recording_type", type.name)
                        apply()
                    }

                    // Emit event
                    emitEvent(mapOf(
                        "type" to "call_started",
                        "recordingId" to currentRecordingId,
                        "phoneNumber" to phoneNumber,
                        "timestamp" to recordingStartTime,
                        "recordingType" to type.name
                    ))

                    updateNotification("Recording: $phoneNumber (${type.name})")
                },
                onFailure = { error ->
                    Log.w(TAG, "Primary recording failed: $error")

                    // FALLBACK: Trigger system recording
                    startFallbackRecording(phoneNumber)
                }
            )

        } catch (e: Exception) {
            Log.e(TAG, "Error starting recording", e)
            currentRecordingId = null
            currentFilePath = null
        }
    }

    /**
     * NEW: Start system/built-in recording as fallback
     */
    private fun startFallbackRecording(phoneNumber: String) {
        try {
            Log.w(TAG, "Starting fallback recording for: $phoneNumber")

            recordingType = AudioRecorderManager.RecordingType.FALLBACK

            // Enable system recording features
            fallbackRecordingHelper.enableSystemRecording()

            // Notify user
            updateNotification("Recording (Fallback): $phoneNumber")

            // Emit event
            emitEvent(mapOf(
                "type" to "fallback_activated",
                "recordingId" to currentRecordingId,
                "phoneNumber" to phoneNumber,
                "timestamp" to recordingStartTime,
                "reason" to "Primary recording failed"
            ))

            // Log for analytics
            prefs.edit().apply {
                putString("recording_type", AudioRecorderManager.RecordingType.FALLBACK.name)
                putBoolean("fallback_used_${currentRecordingId}", true)
                apply()
            }

        } catch (e: Exception) {
            Log.e(TAG, "Error starting fallback recording", e)
            showNotification("Recording failed - could not start fallback")
        }
    }

    /**
     * ENHANCED: Stop recording and verify quality
     */
    fun stopRecording() {
        if (currentRecordingId == null) {
            Log.w(TAG, "No recording in progress")
            return
        }

        try {
            val recordingEndTime = System.currentTimeMillis()
            val duration = recordingEndTime - recordingStartTime

            // Stop primary recording if it was active
            if (recordingType == AudioRecorderManager.RecordingType.PRIMARY) {
                audioRecorderManager.stopRecording()
            }

            // Stop fallback if it was active
            if (recordingType == AudioRecorderManager.RecordingType.FALLBACK) {
                fallbackRecordingHelper.stopSystemRecording()
            }

            audioManager.mode = AudioManager.MODE_NORMAL
            audioManager.isSpeakerphoneOn = false

            val recordingId = currentRecordingId!!
            val filePath = currentFilePath!!
            val phoneNumber = recordingPhoneNumber ?: "Unknown"

            // NEW: Verify recording quality
            val quality = audioRecorderManager.verifyRecordingQuality(filePath)
            Log.d(TAG, "Recording quality: $quality")

            // Get location
            val location = locationHelper.getLastKnownLocation()
            val address = location?.let { locationHelper.getAddressFromLocation(it) } ?: "Unknown"

            // Clear state
            currentRecordingId = null
            currentFilePath = null
            recordingPhoneNumber = null

            prefs.edit().apply {
                remove("current_recording_id")
                remove("current_recording_file")
                remove("current_recording_start")
                remove("current_recording_phone")
                apply()
            }

            Log.d(TAG, "Recording stopped: $recordingId, Type: $recordingType, Quality: $quality")

            // Emit event with quality info
            emitEvent(mapOf(
                "type" to "call_ended",
                "recordingId" to recordingId,
                "filePath" to filePath,
                "phoneNumber" to phoneNumber,
                "startTime" to recordingStartTime,
                "endTime" to recordingEndTime,
                "duration" to duration,
                "latitude" to (location?.latitude ?: 0.0),
                "longitude" to (location?.longitude ?: 0.0),
                "address" to address,
                "recordingType" to recordingType.name,
                "recordingQuality" to quality.name
            ))

            updateNotification("Ready to record")

        } catch (e: Exception) {
            Log.e(TAG, "Error stopping recording", e)
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Call Recording",
                NotificationManager.IMPORTANCE_DEFAULT
            ).apply {
                description = "Notification for background call recording"
                setSound(null, null)
            }
            notificationManager.createNotificationChannel(channel)
        }
    }

    private fun createServiceNotification(): Notification {
        val intent = Intent(this, MainActivity::class.java)
        val pendingIntent = PendingIntent.getActivity(
            this, 0, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Call Recorder")
            .setContentText("Ready to record calls")
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .build()
    }

    private fun updateNotification(text: String) {
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Call Recorder")
            .setContentText(text)
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setOngoing(true)
            .build()

        notificationManager.notify(NOTIFICATION_ID, notification)
    }

    private fun showNotification(text: String) {
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Call Recorder")
            .setContentText(text)
            .setSmallIcon(android.R.drawable.ic_dialog_alert)
            .build()

        notificationManager.notify(NOTIFICATION_ID, notification)
    }

    private fun buildRecordingPath(
        basePath: String,
        employeeId: String,
        recordingId: String
    ): File {
        val dateFormat = SimpleDateFormat("yyyy/MM", Locale.US)
        val dateFolder = dateFormat.format(Date())
        return File("$basePath/$employeeId/$dateFolder/$recordingId.mp3")
    }

    private fun generateRecordingId(): String {
        val timeFormat = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US)
        return "REC_${timeFormat.format(Date())}_${System.nanoTime() % 10000}"
    }

    override fun onDestroy() {
        Log.d(TAG, "Service destroyed")
        audioRecorderManager.stopRecording()
        audioManager.mode = AudioManager.MODE_NORMAL
        super.onDestroy()
    }
}
