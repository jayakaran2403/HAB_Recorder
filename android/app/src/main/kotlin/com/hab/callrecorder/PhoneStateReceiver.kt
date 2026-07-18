package com.hab.callrecorder

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.telephony.TelephonyManager
import android.util.Log

class PhoneStateReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "PhoneStateReceiver"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val prefs = context.getSharedPreferences("app_prefs", Context.MODE_PRIVATE)
        val recordingEnabled = prefs.getBoolean("recording_enabled", false)

        if (!recordingEnabled) {
            Log.d(TAG, "Recording not enabled, ignoring call")
            return
        }

        when (intent.action) {
            Intent.ACTION_PHONE_STATE -> {
                handlePhoneState(context, intent, prefs)
            }
            Intent.ACTION_NEW_OUTGOING_CALL -> {
                handleOutgoingCall(context, intent, prefs)
            }
        }
    }

    private fun handlePhoneState(context: Context, intent: Intent, prefs: SharedPreferences) {
        val state = intent.getStringExtra(TelephonyManager.EXTRA_STATE)
        val incomingNumber = intent.getStringExtra(TelephonyManager.EXTRA_INCOMING_NUMBER) ?: ""

        Log.d(TAG, "Phone state: $state, Number: $incomingNumber")

        when (state) {
            TelephonyManager.EXTRA_STATE_RINGING -> {
                Log.d(TAG, "Incoming call ringing: $incomingNumber")
            }

            TelephonyManager.EXTRA_STATE_OFFHOOK -> {
                Log.d(TAG, "Call connected")
                startRecording(context, incomingNumber, prefs)
            }

            TelephonyManager.EXTRA_STATE_IDLE -> {
                Log.d(TAG, "Call ended")
                stopRecording(context)

                // NEW: Check recording quality after call ends
                checkRecordingQuality(context, prefs)
            }
        }
    }

    private fun handleOutgoingCall(context: Context, intent: Intent, prefs: SharedPreferences) {
        val outgoingNumber = intent.getStringExtra(Intent.EXTRA_PHONE_NUMBER) ?: ""
        Log.d(TAG, "Outgoing call initiated: $outgoingNumber")
    }

    private fun startRecording(context: Context, phoneNumber: String, prefs: SharedPreferences) {
        try {
            val serviceIntent = Intent(context, CallRecordingService::class.java).apply {
                action = "START_RECORDING"
                putExtra("phoneNumber", phoneNumber)
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }

            Log.d(TAG, "Started recording service for: $phoneNumber")
        } catch (e: Exception) {
            Log.e(TAG, "Error starting recording service", e)
        }
    }

    private fun stopRecording(context: Context) {
        try {
            val serviceIntent = Intent(context, CallRecordingService::class.java).apply {
                action = "STOP_RECORDING"
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }

            Log.d(TAG, "Stopped recording service")
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping recording service", e)
        }
    }

    /**
     * NEW: Check recording quality after call ends
     */
    private fun checkRecordingQuality(context: Context, prefs: SharedPreferences) {
        try {
            val recordingId = prefs.getString("last_recording_id", null) ?: return
            val filePath = prefs.getString("last_recording_file", null) ?: return

            val file = java.io.File(filePath)
            val fileSize = file.length()

            Log.d(TAG, "Recording size: $fileSize bytes")

            // Mark as silent if too small
            if (fileSize < 5000) {
                Log.w(TAG, "Recording appears to be SILENT - marking for review")
                prefs.edit().apply {
                    putBoolean("silent_recording_$recordingId", true)
                    apply()
                }
            }

        } catch (e: Exception) {
            Log.e(TAG, "Error checking recording quality", e)
        }
    }
}
