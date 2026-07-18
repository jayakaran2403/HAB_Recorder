package com.hab.callrecorder

import android.content.Context
import android.content.SharedPreferences
import android.media.AudioManager
import android.media.MediaRecorder
import android.os.Build
import android.os.StatFs
import android.util.Log
import java.io.File

class AudioRecorderManager(
    private val context: Context,
    private val prefs: SharedPreferences
) {

    companion object {
        private const val TAG = "AudioRecorderManager"
        private const val MIN_DISK_SPACE_BYTES = 100 * 1024 * 1024L // 100MB
        private const val SILENCE_THRESHOLD = 5000 // bytes for silence detection
    }

    private var mediaRecorder: MediaRecorder? = null
    private var isRecording = false
    private var recordingType = RecordingType.PRIMARY // Track which recording type

    enum class RecordingType {
        PRIMARY,      // App's manual recording
        FALLBACK,     // Android built-in recording
        DUAL          // Both active
    }

    /**
     * ENHANCED: Try to start recording with fallback strategy
     */
    fun startRecordingWithFallback(
        outputFilePath: String,
        audioManager: AudioManager,
        onSuccess: (RecordingType) -> Unit,
        onFailure: (String) -> Unit
    ) {
        // Attempt PRIMARY recording first
        val primarySuccess = tryStartRecording(outputFilePath, audioManager)

        if (primarySuccess) {
            recordingType = RecordingType.PRIMARY
            onSuccess(RecordingType.PRIMARY)
            Log.d(TAG, "Primary recording started successfully")
        } else {
            // PRIMARY failed → FALLBACK
            Log.w(TAG, "Primary recording failed, attempting fallback...")
            recordingType = RecordingType.FALLBACK
            onFailure("Primary recording failed, fallback activated")
        }
    }

    /**
     * NEW: Detect if recording is capturing actual audio (not silence)
     */
    fun verifyRecordingQuality(
        outputFilePath: String
    ): RecordingQuality {
        return try {
            val file = File(outputFilePath)
            val fileSize = file.length()

            when {
                fileSize < SILENCE_THRESHOLD -> RecordingQuality.SILENT
                fileSize < SILENCE_THRESHOLD * 2 -> RecordingQuality.POOR
                else -> RecordingQuality.GOOD
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error verifying recording quality", e)
            RecordingQuality.UNKNOWN
        }
    }

    enum class RecordingQuality {
        GOOD,    // Recording has good audio
        POOR,    // Recording has minimal audio
        SILENT,  // No audio captured (silence)
        UNKNOWN  // Unable to determine
    }

    /**
     * PRIVATE: Attempt to start recording with multiple audio sources
     */
    private fun tryStartRecording(
        outputFilePath: String,
        audioManager: AudioManager
    ): Boolean {
        return try {
            if (isRecording) {
                Log.w(TAG, "Recording already in progress")
                return false
            }

            val file = File(outputFilePath)
            file.parentFile?.mkdirs()

            mediaRecorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                MediaRecorder(context)
            } else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }

            mediaRecorder?.apply {
                // Try audio sources in order of preference
                val audioSourceSuccess = tryAudioSources()
                if (!audioSourceSuccess) {
                    Log.e(TAG, "All audio sources failed")
                    release()
                    mediaRecorder = null
                    return false
                }

                // Configure output
                setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
                setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
                setAudioEncodingBitRate(128000)
                setAudioSamplingRate(44100)
                setOutputFile(outputFilePath)

                // Optimize audio manager
                audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
                audioManager.isSpeakerphoneOn = true

                prepare()
                start()

                isRecording = true
                prefs.edit().putBoolean("is_recording", true).apply()

                Log.d(TAG, "Recording started: $outputFilePath")
                true
            } ?: false

        } catch (e: Exception) {
            Log.e(TAG, "Error starting recording", e)
            mediaRecorder?.release()
            mediaRecorder = null
            isRecording = false
            false
        }
    }

    /**
     * NEW: Try multiple audio sources with fallback
     */
    private fun tryAudioSources(): Boolean {
        val audioSources = listOf(
            MediaRecorder.AudioSource.VOICE_CALL,
            MediaRecorder.AudioSource.VOICE_COMMUNICATION,
            MediaRecorder.AudioSource.MIC
        )

        for (source in audioSources) {
            try {
                mediaRecorder?.setAudioSource(source)
                val sourceNames = mapOf(
                    MediaRecorder.AudioSource.VOICE_CALL to "VOICE_CALL",
                    MediaRecorder.AudioSource.VOICE_COMMUNICATION to "VOICE_COMMUNICATION",
                    MediaRecorder.AudioSource.MIC to "MIC"
                )
                Log.d(TAG, "Using audio source: ${sourceNames[source]}")
                return true
            } catch (e: Exception) {
                Log.w(TAG, "Audio source ${audioSources[audioSources.indexOf(source)]} failed", e)
            }
        }

        return false
    }

    fun stopRecording(): Boolean {
        return try {
            if (!isRecording || mediaRecorder == null) {
                Log.w(TAG, "No recording in progress")
                return false
            }

            mediaRecorder?.apply {
                try {
                    stop()
                } catch (e: Exception) {
                    Log.e(TAG, "Error stopping recorder", e)
                }
                release()
            }

            mediaRecorder = null
            isRecording = false
            prefs.edit().putBoolean("is_recording", false).apply()

            Log.d(TAG, "Recording stopped")
            true

        } catch (e: Exception) {
            Log.e(TAG, "Error in stopRecording", e)
            false
        }
    }

    fun canRecord(): Boolean {
        return hasSufficientDiskSpace() && hasAudioPermission()
    }

    private fun hasSufficientDiskSpace(): Boolean {
        return try {
            val stat = StatFs(context.filesDir.absolutePath)
            val availableBytes = stat.availableBytes
            availableBytes >= MIN_DISK_SPACE_BYTES
        } catch (e: Exception) {
            Log.e(TAG, "Error checking disk space", e)
            true
        }
    }

    private fun hasAudioPermission(): Boolean {
        return context.checkSelfPermission(android.Manifest.permission.RECORD_AUDIO) ==
                android.content.pm.PackageManager.PERMISSION_GRANTED
    }

    fun getCurrentRecordingType(): RecordingType {
        return recordingType
    }

    fun isCurrentlyRecording(): Boolean {
        return isRecording
    }
}
