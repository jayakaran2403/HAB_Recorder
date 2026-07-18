package com.hab.callrecorder

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.util.Log
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.util.concurrent.TimeUnit

class BootReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "BootReceiver"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) {
            return
        }

        Log.d(TAG, "Device boot completed")

        val prefs = context.getSharedPreferences("app_prefs", Context.MODE_PRIVATE)
        val recordingWasEnabled = prefs.getBoolean("recording_enabled", false)

        if (recordingWasEnabled) {
            Log.d(TAG, "Restarting recording service after boot")

            val folderPath = prefs.getString("service_folder_path", null)
            val employeeId = prefs.getString("service_employee_id", null)
            val employeeName = prefs.getString("service_employee_name", null)

            if (folderPath != null && employeeId != null) {
                val serviceIntent = Intent(context, CallRecordingService::class.java).apply {
                    putExtra("folderPath", folderPath)
                    putExtra("employeeId", employeeId)
                    putExtra("employeeName", employeeName)
                }

                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        context.startForegroundService(serviceIntent)
                    } else {
                        context.startService(serviceIntent)
                    }
                    Log.d(TAG, "Service restarted successfully")
                } catch (e: Exception) {
                    Log.e(TAG, "Error restarting service", e)
                }
            }

            // Also schedule a periodic check via WorkManager
            scheduleServiceWatchdog(context)
        }
    }

    private fun scheduleServiceWatchdog(context: Context) {
        try {
            val watchdogWork = PeriodicWorkRequestBuilder<ServiceWatchdogWorker>(
                1, TimeUnit.HOURS
            ).build()

            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                "service_watchdog",
                ExistingPeriodicWorkPolicy.KEEP,
                watchdogWork
            )

            Log.d(TAG, "Service watchdog scheduled")
        } catch (e: Exception) {
            Log.e(TAG, "Error scheduling watchdog", e)
        }
    }
}

class ServiceWatchdogWorker(context: Context, params: WorkerParameters) : Worker(context, params) {

    override fun doWork(): Result {
        return try {
            val prefs = applicationContext.getSharedPreferences("app_prefs", Context.MODE_PRIVATE)
            val recordingEnabled = prefs.getBoolean("recording_enabled", false)

            if (recordingEnabled) {
                val isRunning = isServiceRunning()

                if (!isRunning) {
                    Log.d("ServiceWatchdog", "Service not running, restarting...")

                    val folderPath = prefs.getString("service_folder_path", null)
                    val employeeId = prefs.getString("service_employee_id", null)
                    val employeeName = prefs.getString("service_employee_name", null)

                    if (folderPath != null && employeeId != null) {
                        val intent = Intent(applicationContext, CallRecordingService::class.java).apply {
                            putExtra("folderPath", folderPath)
                            putExtra("employeeId", employeeId)
                            putExtra("employeeName", employeeName)
                        }

                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            applicationContext.startForegroundService(intent)
                        } else {
                            applicationContext.startService(intent)
                        }
                    }
                }
            }

            Result.success()
        } catch (e: Exception) {
            Log.e("ServiceWatchdog", "Error in watchdog", e)
            Result.retry()
        }
    }

    private fun isServiceRunning(): Boolean {
        val manager = applicationContext.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
        return manager.getRunningServices(Integer.MAX_VALUE).any {
            it.service.className == CallRecordingService::class.java.name
        }
    }
}
