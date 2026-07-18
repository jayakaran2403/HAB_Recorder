package com.hab.callrecorder

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val SERVICE_CHANNEL = "com.hab.callrecorder/service"
        private const val RECORDING_CHANNEL = "com.hab.callrecorder/recording"
        private const val CALL_EVENTS_CHANNEL = "com.hab.callrecorder/call_events"
        private const val TAG = "MainActivity"
    }

    private lateinit var serviceChannel: MethodChannel
    private lateinit var recordingChannel: MethodChannel
    private lateinit var callEventsChannel: EventChannel
    private lateinit var prefs: SharedPreferences

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        prefs = getSharedPreferences("app_prefs", Context.MODE_PRIVATE)

        setupServiceChannel(flutterEngine)
        setupRecordingChannel(flutterEngine)
        setupCallEventsChannel(flutterEngine)

        Log.d(TAG, "Flutter channels configured successfully")
    }

    private fun setupServiceChannel(flutterEngine: FlutterEngine) {
        serviceChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SERVICE_CHANNEL
        )

        serviceChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "startService" -> {
                    val folderPath = call.argument<String>("folderPath") ?: ""
                    val employeeId = call.argument<String>("employeeId") ?: "UNKNOWN"
                    val employeeName = call.argument<String>("employeeName") ?: "Unknown"

                    // Save to SharedPreferences for persistence
                    prefs.edit().apply {
                        putString("service_folder_path", folderPath)
                        putString("service_employee_id", employeeId)
                        putString("service_employee_name", employeeName)
                        putBoolean("recording_enabled", true)
                        apply()
                    }

                    val intent = Intent(this, CallRecordingService::class.java).apply {
                        putExtra("folderPath", folderPath)
                        putExtra("employeeId", employeeId)
                        putExtra("employeeName", employeeName)
                    }

                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        Log.d(TAG, "Service started: $employeeId")
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(TAG, "Error starting service", e)
                        result.error("SERVICE_ERROR", e.message, null)
                    }
                }

                "stopService" -> {
                    prefs.edit().putBoolean("recording_enabled", false).apply()
                    stopService(Intent(this, CallRecordingService::class.java))
                    Log.d(TAG, "Service stopped")
                    result.success(true)
                }

                "isServiceRunning" -> {
                    val isRunning = isServiceRunning(CallRecordingService::class.java)
                    result.success(isRunning)
                }

                "getServiceStatus" -> {
                    val employeeId = prefs.getString("service_employee_id", null)
                    val folderPath = prefs.getString("service_folder_path", null)
                    val isEnabled = prefs.getBoolean("recording_enabled", false)

                    result.success(mapOf(
                        "isRunning" to isServiceRunning(CallRecordingService::class.java),
                        "employeeId" to employeeId,
                        "folderPath" to folderPath,
                        "isEnabled" to isEnabled
                    ))
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun setupRecordingChannel(flutterEngine: FlutterEngine) {
        recordingChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            RECORDING_CHANNEL
        )

        recordingChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getRecordingState" -> {
                    val recordingId = prefs.getString("current_recording_id", null)
                    val startTime = prefs.getLong("current_recording_start", 0L)

                    result.success(mapOf(
                        "isRecording" to (recordingId != null),
                        "recordingId" to recordingId,
                        "startTime" to startTime
                    ))
                }

                "testMicrophone" -> {
                    // Basic microphone test
                    val canRecord = android.media.MediaRecorder().apply {
                        try {
                            setAudioSource(android.media.MediaRecorder.AudioSource.MIC)
                            setOutputFormat(android.media.MediaRecorder.OutputFormat.THREE_GPP)
                            setAudioEncoder(android.media.MediaRecorder.AudioEncoder.AMR_NB)
                            setOutputFile("/dev/null")
                            prepare()
                            start()
                            Thread.sleep(500)
                            stop()
                            Log.d(TAG, "Microphone test: SUCCESS")
                            result.success(true)
                        } catch (e: Exception) {
                            Log.e(TAG, "Microphone test failed", e)
                            result.success(false)
                        } finally {
                            release()
                        }
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    private fun setupCallEventsChannel(flutterEngine: FlutterEngine) {
        callEventsChannel = EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CALL_EVENTS_CHANNEL
        )

        callEventsChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                // Store the event sink so CallRecordingService can emit events
                if (events != null) {
                    CallRecordingService.setEventSink(events)
                    Log.d(TAG, "Call events listener attached")
                }
            }

            override fun onCancel(arguments: Any?) {
                CallRecordingService.setEventSink(null)
                Log.d(TAG, "Call events listener detached")
            }
        })
    }

    private fun isServiceRunning(serviceClass: Class<*>): Boolean {
        val manager = getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
        return manager.getRunningServices(Integer.MAX_VALUE).any {
            it.service.className == serviceClass.name
        }
    }
}
