package com.banlv.kcalendar

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.time.LocalDate
import java.time.ZoneId

data class ReminderEvent(
    val id: Int,
    val date: String,
    val startMinute: Int,
    val leadMinutes: Int,
    val title: String,
    val body: String,
) {
    /** Wall-clock reminder time in the device's current time zone. */
    fun triggerAtMillis(): Long {
        val localTime = LocalDate.parse(date).atStartOfDay()
            .plusMinutes((startMinute - leadMinutes).toLong())
        return localTime.atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()
    }
}

/**
 * Local-only alarm scheduler. The complete future plan lives in private
 * SharedPreferences. Only the earliest alarm is armed with AlarmManager; when
 * it fires, the receiver arms the next one. Boot/time-zone broadcasts re-arm it.
 */
object ReminderScheduler {
    private const val PREFS_NAME = "banlv_native_reminders"
    private const val KEY_PLAN = "future_plan"
    private const val CHANNEL_ID = "shift_reminders"
    private const val ALARM_REQUEST_CODE = 71001
    const val ALARM_ACTION = "com.banlv.kcalendar.action.SHIFT_REMINDER"
    const val EXTRA_ID = "reminder_id"
    const val EXTRA_TITLE = "reminder_title"
    const val EXTRA_BODY = "reminder_body"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    private fun encode(events: List<ReminderEvent>): String {
        val array = JSONArray()
        for (event in events) {
            array.put(
                JSONObject()
                    .put("id", event.id)
                    .put("date", event.date)
                    .put("startMinute", event.startMinute)
                    .put("leadMinutes", event.leadMinutes)
                    .put("title", event.title)
                    .put("body", event.body),
            )
        }
        return array.toString()
    }

    private fun decode(raw: String?): List<ReminderEvent> {
        if (raw.isNullOrBlank()) return emptyList()
        return try {
            val array = JSONArray(raw)
            val events = ArrayList<ReminderEvent>(array.length())
            for (index in 0 until array.length()) {
                val item = array.optJSONObject(index) ?: continue
                val date = item.optString("date")
                if (date.isBlank()) continue
                try {
                    LocalDate.parse(date)
                } catch (_: Exception) {
                    continue
                }
                events.add(
                    ReminderEvent(
                        id = item.optInt("id"),
                        date = date,
                        startMinute = item.optInt("startMinute"),
                        leadMinutes = item.optInt("leadMinutes"),
                        title = item.optString("title", "班刻提醒"),
                        body = item.optString("body", ""),
                    ),
                )
            }
            events
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun loadEvents(context: Context): List<ReminderEvent> = decode(prefs(context).getString(KEY_PLAN, null))

    fun replacePlan(context: Context, events: List<ReminderEvent>) {
        // commit() makes the plan durable before we arm an alarm that may wake a new process.
        prefs(context).edit().putString(KEY_PLAN, encode(events)).commit()
        cancelCurrentAlarm(context)
        armNext(context)
    }

    private fun pendingIntent(context: Context, event: ReminderEvent?): PendingIntent? {
        val appContext = context.applicationContext
        val intent = Intent(appContext, ShiftReminderReceiver::class.java).setAction(ALARM_ACTION)
        if (event == null) {
            return PendingIntent.getBroadcast(
                appContext,
                ALARM_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        intent.putExtra(EXTRA_ID, event.id)
        intent.putExtra(EXTRA_TITLE, event.title)
        intent.putExtra(EXTRA_BODY, event.body)
        return PendingIntent.getBroadcast(
            appContext,
            ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun cancelCurrentAlarm(context: Context) {
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        pendingIntent(context, null)?.let { manager.cancel(it) }
    }

    private fun nextUpcoming(events: List<ReminderEvent>, now: Long): ReminderEvent? =
        events.asSequence()
            .filter { it.triggerAtMillis() > now }
            .minByOrNull { it.triggerAtMillis() }

    /**
     * Arms the next event (if any). Returns its epoch milliseconds for status.
     * Falls back to an inexact wake-up when exact-alarm access is unavailable.
     */
    fun armNext(context: Context): Long? {
        val appContext = context.applicationContext
        val manager = appContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        cancelCurrentAlarm(appContext)
        val now = System.currentTimeMillis()
        // Small safety margin avoids re-arming the very alarm that just fired.
        val next = nextUpcoming(loadEvents(appContext), now + 500) ?: return null
        val triggerAt = next.triggerAtMillis()
        val operation = pendingIntent(appContext, next) ?: return null
        val exactAllowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()
        try {
            if (exactAllowed) {
                manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, operation)
            } else {
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, operation)
            }
        } catch (_: SecurityException) {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, operation)
        }
        return triggerAt
    }

    fun notificationsEnabled(context: Context): Boolean {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return manager.areNotificationsEnabled()
    }

    fun exactAlarmAllowed(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return manager.canScheduleExactAlarms()
    }

    fun status(context: Context): Map<String, Any?> {
        val events = loadEvents(context)
        val now = System.currentTimeMillis()
        val future = events.filter { it.triggerAtMillis() > now }
        return mapOf(
            "supported" to true,
            "notificationsEnabled" to notificationsEnabled(context),
            "exactAlarmAllowed" to exactAlarmAllowed(context),
            "plannedCount" to future.size,
            "nextTriggerAtMs" to nextUpcoming(events, now)?.triggerAtMillis(),
        )
    }

    fun ensureNotificationChannel(context: Context) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channel = NotificationChannel(
            CHANNEL_ID,
            "班次提醒",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "在班次开始前提醒你，所有提醒都在本机生成。"
            enableVibration(true)
            setShowBadge(true)
        }
        manager.createNotificationChannel(channel)
    }

    fun showNotification(context: Context, id: Int, title: String, body: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        ensureNotificationChannel(context)
        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)?.apply {
            addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        } ?: Intent()
        val contentIntent = PendingIntent.getActivity(
            context,
            id,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = Notification.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_banlv)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setContentIntent(contentIntent)
            .setAutoCancel(true)
            .setShowWhen(true)
            .setWhen(System.currentTimeMillis())
            .build()
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(id, notification)
    }
}

class ShiftReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ReminderScheduler.ALARM_ACTION) return
        val id = intent.getIntExtra(ReminderScheduler.EXTRA_ID, -1)
        if (id >= 0) {
            val title = intent.getStringExtra(ReminderScheduler.EXTRA_TITLE) ?: "班刻提醒"
            val body = intent.getStringExtra(ReminderScheduler.EXTRA_BODY) ?: "新班次即将开始。"
            try {
                ReminderScheduler.showNotification(context, id, title, body)
            } catch (_: SecurityException) {
                // Permission can be revoked between arming and delivery; still re-arm the next event.
            }
        }
        ReminderScheduler.armNext(context)
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_LOCALE_CHANGED,
            "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED",
            -> ReminderScheduler.armNext(context)
        }
    }
}
