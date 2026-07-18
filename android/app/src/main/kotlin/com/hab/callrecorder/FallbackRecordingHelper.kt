package com.hab.callrecorder

import android.content.Context
import android.content.SharedPreferences
import android.media.AudioManager
import android.provider.MediaStore
import android.util.Log
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Handles fallback to Android's built-in call recording
 * when the app's manual recording fails
 */
class FallbackRecordingHelper(
    private val context: Context,
    private val prefs: SharedPreferences
) {

    companion object {
        private const val TAG = "FallbackRecordingHelper"
    }

    private var audioManager: AudioManager =
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager

    /**
     * Enable system-level recording features
     */
    fun enableSystemRecording() {
        try {
            // Force speakerphone for better audio capture
            audioManager.isSpeakerphoneOn = true

            // Set to communication mode
            audioManager.mode = AudioManager.MODE_IN_COMMUNICATION

            // Unmute microphone
            audioManager.isMicrophoneMute = false

            // Set volume
            audioManager.setStreamVolume(
                AudioManager.STREAM_VOICE_CALL,
                audioManager.getStreamMaxVolume(AudioManager.STREAM_VOICE_CALL),
                0
            )

            Log.d(TAG, "System recording enabled with speakerphone")

            // Save state
            prefs.edit().apply {
                putBoolean("fallback_recording_active", true)
                putLong("fallback_start_time", System.currentTimeMillis())
                apply()
            }

        } catch (e: Exception) {
            Log.e(TAG, "Error enabling system recording", e)
        }
    }

    /**
     * Stop system recording
     */
    fun stopSystemRecording() {
        try {
            // Reset audio manager
            audioManager.mode = AudioManager.MODE_NORMAL
            audioManager.isSpeakerphoneOn = false
            audioManager.isMicrophoneMute = false

            Log.d(TAG, "System recording stopped")

            // Clear state
            prefs.edit().apply {
                putBoolean("fallback_recording_active", false)
                remove("fallback_start_time")
                apply()
            }

        } catch (e: Exception) {
            Log.e(TAG, "Error stopping system recording", e)
        }
    }

    /**
     * NEW: Copy system recording to app's directory
     * (If Android allows access to system recordings)
     */
    fun retrieveSystemRecordings(employeeId: String): List<File> {
        val recordings = mutableListOf<File>()

        try {
            // Query Android's MediaStore for recent audio files
            val projection = arrayOf(
                MediaStore.Audio.Media._ID,
                MediaStore.Audio.Media.DATA,
                MediaStore.Audio.Media.DATE_ADDED
            )

            // Get audio files from last 5 minutes
            val selection = "${MediaStore.Audio.Media.DATE_ADDED} >= ?"
            val fiveMinutesAgo = (System.currentTimeMillis() / 1000) - 300
            val selectionArgs = arrayOf(fiveMinutesAgo.toString())

            context.contentResolver.query(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                projection,
                selection,
                selectionArgs,
                "${MediaStore.Audio.Media.DATE_ADDED} DESC"
            )?.use { cursor ->
                val dataColumn = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)

                while (cursor.moveToNext()) {
                    val filePath = cursor.getString(dataColumn)
                    val file = File(filePath)

                    // Filter for call recordings (based on path/name)
                    if (isCallRecording(filePath)) {
                        recordings.add(file)
                    }
                }
            }

            Log.d(TAG, "Found ${recordings.size} system recordings")

        } catch (e: SecurityException) {
            Log.w(TAG, "No permission to access system recordings", e)
        } catch (e: Exception) {
            Log.e(TAG, "Error retrieving system recordings", e)
        }

        return recordings
    }

    /**
     * Determine if a file is a call recording
     */
    private fun isCallRecording(filePath: String): Boolean {
        val callRecordingPatterns = listOf(
            "call",
            "recording",
            "voice",
            "audio",
            "rec"
        )

        val fileName = File(filePath).nameWithoutExtension.lowercase(Locale.US)

        return callRecordingPatterns.any { pattern ->
            fileName.contains(pattern)
        }
    }

    /**
     * Copy system recording to app directory
     */
    fun copySystemRecordingToApp(
        sourceFile: File,
        employeeId: String,
        phoneNumber: String
    ): File? {
        return try {
            // Create destination path
            val dateFormat = SimpleDateFormat("yyyy/MM", Locale.US)
            val dateFolder = dateFormat.format(Date())
            val baseDir = File(
                context.getExternalFilesDir(null),
                "recordings/$employeeId/$dateFolder"
            )

            baseDir.mkdirs()

            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date())
            val destFile = File(
                baseDir,
                "FALLBACK_REC_${timestamp}_${System.nanoTime() % 10000}.mp3"
            )

            // Copy file
            sourceFile.inputStream().use { input ->
                destFile.outputStream().use { output ->
                    input.copyTo(output)
                }
            }

            Log.d(TAG, "System recording copied to: ${destFile.absolutePath}")

            destFile

        } catch (e: Exception) {
            Log.e(TAG, "Error copying system recording", e)
            null
        }
    }

    /**
     * Mark recording as fallback in database metadata
     */
    fun markAsFollowupRecording(recordingId: String, isFallback: Boolean) {
        prefs.edit().apply {
            putBoolean("is_fallback_$recordingId", isFallback)
            apply()
        }
    }

    /**
     * Check if a recording was made using fallback
     */
    fun isFallbackRecording(recordingId: String): Boolean {
        return prefs.getBoolean("is_fallback_$recordingId", false)
    }
}
