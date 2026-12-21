package com.banlv.kcalendar

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ReminderScheduler.ensureNotificationChannel(this)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "syncReminders" -> {
                    try {
                        val rawPlan = call.argument<List<*>>("plan").orEmpty()
                        val events = rawPlan.mapNotNull { raw ->
                            val map = raw as? Map<*, *> ?: return@mapNotNull null
                            val id = (map["id"] as? Number)?.toInt() ?: return@mapNotNull null
                            val date = map["date"] as? String ?: return@mapNotNull null
                            val startMinute = (map["startMinute"] as? Number)?.toInt() ?: return@mapNotNull null
                            val leadMinutes = (map["leadMinutes"] as? Number)?.toInt() ?: return@mapNotNull null
                            val title = map["title"] as? String ?: "班刻提醒"
                            val body = map["body"] as? String ?: ""
                            ReminderEvent(id, date, startMinute, leadMinutes, title, body)
                        }
                        ReminderScheduler.replacePlan(applicationContext, events)
                        result.success(ReminderScheduler.status(applicationContext))
                    } catch (error: Exception) {
                        result.error("REMINDER_SYNC_FAILED", error.message ?: "Could not save reminder plan", null)
                    }
                }
                "reminderStatus" -> result.success(ReminderScheduler.status(applicationContext))
                "syncHomeWidget" -> {
                    val snapshot = call.argument<String>("snapshot")
                    if (snapshot.isNullOrBlank()) {
                        result.error("WIDGET_SYNC_FAILED", "Missing widget snapshot", null)
                    } else {
                        try {
                            if (!BanlvWidgetStore.save(applicationContext, snapshot)) {
                                result.error("WIDGET_SYNC_FAILED", "Could not save widget snapshot", null)
                            } else {
                                BanlvWidgetProvider.refreshAll(applicationContext)
                                BanlvWidgetProvider.scheduleNextTick(applicationContext)
                                result.success(true)
                            }
                        } catch (error: Exception) {
                            result.error("WIDGET_SYNC_FAILED", error.message ?: "Could not sync widget", null)
                        }
                    }
                }
                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                    ) {
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), NOTIFICATION_REQUEST_CODE)
                        result.success(false)
                    } else {
                        result.success(ReminderScheduler.notificationsEnabled(this))
                    }
                }
                "openNotificationSettings" -> result.success(openNotificationSettings())
                else -> result.notImplemented()
            }
        }
    }

    private fun openNotificationSettings(): Boolean {
        val direct = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
            putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
        }
        return try {
            startActivity(direct)
            true
        } catch (_: ActivityNotFoundException) {
            openAppDetails()
        }
    }

    private fun openAppDetails(): Boolean {
        return try {
            val details = Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:$packageName"),
            )
            startActivity(details)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }

    companion object {
        private const val CHANNEL = "com.banlv.kcalendar/native"
        private const val NOTIFICATION_REQUEST_CODE = 9071
    }
}
