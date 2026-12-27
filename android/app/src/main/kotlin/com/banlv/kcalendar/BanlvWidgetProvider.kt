package com.banlv.kcalendar

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.util.TypedValue
import android.widget.RemoteViews
import org.json.JSONObject
import java.time.DayOfWeek
import java.time.Duration
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.temporal.TemporalAdjusters
import java.util.Locale

/** One precomputed day from Dart. Null [name] means unscheduled. */
data class WidgetMemo(
    val text: String,
    val done: Boolean,
)

data class WidgetDay(
    val date: LocalDate,
    val name: String?,
    val shortLabel: String?,
    val colorValue: Int,
    val startMinute: Int,
    val endMinute: Int,
    val isOff: Boolean,
    val memos: List<WidgetMemo> = emptyList(),
) {
    val spanMinutes: Int
        get() {
            if (name == null || isOff) return 0
            val raw = Math.floorMod(endMinute - startMinute, 1440)
            return if (raw == 0) 1440 else raw
        }
}

private enum class WidgetLayoutMode {
    /** Legacy 4×2 instances keep the full two-week grid but omit notes. */
    COMPACT,

    /** Default 4×3: both weeks plus a compact today-memo panel. */
    STANDARD,

    /** Taller 4×4+ instances get larger type and more memo lines. */
    TALL,
}

/** Private persisted rolling calendar shared by the provider and the app. */
object BanlvWidgetStore {
    private const val PREFS_NAME = "banlv_native_home_widget"
    private const val KEY_SNAPSHOT = "schedule_snapshot_v1"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun save(context: Context, raw: String): Boolean {
        val decoded = decode(raw) ?: return false
        if (decoded.isEmpty()) return false
        return prefs(context).edit().putString(KEY_SNAPSHOT, raw).commit()
    }

    fun load(context: Context): List<WidgetDay> {
        val raw = prefs(context).getString(KEY_SNAPSHOT, null) ?: return emptyList()
        return decode(raw) ?: emptyList()
    }

    private fun decode(raw: String?): List<WidgetDay>? {
        if (raw.isNullOrBlank()) return null
        return try {
            val root = JSONObject(raw)
            if (root.optInt("version", -1) != 1) return null
            val array = root.optJSONArray("days") ?: return null
            val days = ArrayList<WidgetDay>(array.length())
            for (index in 0 until array.length()) {
                val item = array.optJSONObject(index) ?: continue
                val date = LocalDate.parse(item.getString("date"))
                val name =
                    if (item.isNull("name")) null
                    else item.optString("name").takeIf { it.isNotBlank() }
                val shortLabel =
                    if (item.isNull("shortLabel")) null
                    else item.optString("shortLabel").takeIf { it.isNotBlank() }
                val memos = ArrayList<WidgetMemo>()
                val memoArray = item.optJSONArray("memos")
                if (memoArray != null) {
                    for (memoIndex in 0 until memoArray.length()) {
                        val memo = memoArray.optJSONObject(memoIndex) ?: continue
                        val text = memo.optString("text").trim()
                        if (text.isNotEmpty()) {
                            memos.add(WidgetMemo(text = text, done = memo.optBoolean("done", false)))
                        }
                    }
                }
                days.add(
                    WidgetDay(
                        date = date,
                        name = name,
                        shortLabel = shortLabel,
                        colorValue = item.optLong("colorValue", 0L).toInt(),
                        startMinute = item.optInt("startMinute", 0),
                        endMinute = item.optInt("endMinute", 0),
                        isOff = item.optBoolean("isOff", false),
                        memos = memos,
                    ),
                )
            }
            days
        } catch (_: Exception) {
            null
        }
    }
}

private data class ActiveShift(
    val date: LocalDate,
    val day: WidgetDay,
    val start: LocalDateTime,
    val end: LocalDateTime,
)

/**
 * Native home/side-screen widget. Dart sends a rolling, precomputed calendar;
 * this class only selects today/current week/next week and formats the
 * hours:minutes countdown. A lightweight inexact minute tick keeps the header
 * current while the launcher is visible. It never requests exact-alarm access.
 */
class BanlvWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        refreshAll(context)
        scheduleNextTick(context)
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        refreshAll(context)
        scheduleNextTick(context)
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        cancelNextTick(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: android.os.Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        refreshAll(context)
        scheduleNextTick(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_TICK) {
            refreshAll(context)
            scheduleNextTick(context)
            return
        }
        super.onReceive(context, intent)
    }

    companion object {
        const val ACTION_TICK = "com.banlv.kcalendar.action.WIDGET_TICK"
        private const val TICK_REQUEST_CODE = 72031
        private const val COLOR_WHITE_FOREGROUND = 0xFFFFFBF5.toInt()
        private const val COLOR_DARK_FOREGROUND = 0xFF1E2926.toInt()
        private const val COLOR_GOLD = 0xFFF4C86A.toInt()
        private const val COLOR_SOFT = 0xFFC7DCCF.toInt()
        private const val COLOR_PAST = 0xFFB5CFC1.toInt()
        private const val COMPACT_MAX_HEIGHT_DP = 220
        private const val TALL_MIN_HEIGHT_DP = 330

        private val WEEK1_DAY_IDS =
            intArrayOf(
                R.id.widget_week1_day_0,
                R.id.widget_week1_day_1,
                R.id.widget_week1_day_2,
                R.id.widget_week1_day_3,
                R.id.widget_week1_day_4,
                R.id.widget_week1_day_5,
                R.id.widget_week1_day_6,
            )
        private val WEEK2_DAY_IDS =
            intArrayOf(
                R.id.widget_week2_day_0,
                R.id.widget_week2_day_1,
                R.id.widget_week2_day_2,
                R.id.widget_week2_day_3,
                R.id.widget_week2_day_4,
                R.id.widget_week2_day_5,
                R.id.widget_week2_day_6,
            )
        private val WEEK1_CHIP_IDS =
            intArrayOf(
                R.id.widget_week1_chip_0,
                R.id.widget_week1_chip_1,
                R.id.widget_week1_chip_2,
                R.id.widget_week1_chip_3,
                R.id.widget_week1_chip_4,
                R.id.widget_week1_chip_5,
                R.id.widget_week1_chip_6,
            )
        private val WEEK2_CHIP_IDS =
            intArrayOf(
                R.id.widget_week2_chip_0,
                R.id.widget_week2_chip_1,
                R.id.widget_week2_chip_2,
                R.id.widget_week2_chip_3,
                R.id.widget_week2_chip_4,
                R.id.widget_week2_chip_5,
                R.id.widget_week2_chip_6,
            )
        private val MEMO_LINE_IDS =
            intArrayOf(
                R.id.widget_memo_0,
                R.id.widget_memo_1,
                R.id.widget_memo_2,
                R.id.widget_memo_3,
            )

        private fun layoutMode(heightDp: Int): WidgetLayoutMode =
            when {
                heightDp <= 0 -> WidgetLayoutMode.STANDARD
                heightDp < COMPACT_MAX_HEIGHT_DP -> WidgetLayoutMode.COMPACT
                heightDp >= TALL_MIN_HEIGHT_DP -> WidgetLayoutMode.TALL
                else -> WidgetLayoutMode.STANDARD
            }

        fun refreshAll(context: Context) {
            val appContext = context.applicationContext
            val manager = AppWidgetManager.getInstance(appContext)
            val ids =
                manager.getAppWidgetIds(
                    ComponentName(appContext, BanlvWidgetProvider::class.java),
                )
            if (ids.isEmpty()) return
            val days = BanlvWidgetStore.load(appContext)
            val now = LocalDateTime.now()
            for (id in ids) {
                val options = manager.getAppWidgetOptions(id)
                val heightDp =
                    options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
                val mode = layoutMode(heightDp)
                manager.updateAppWidget(id, render(appContext, days, now, mode))
            }
        }

        /** Plain inexact RTC slot: no wake permission, no exact-alarm permission. */
        fun scheduleNextTick(context: Context) {
            val appContext = context.applicationContext
            val manager = AppWidgetManager.getInstance(appContext)
            val ids =
                manager.getAppWidgetIds(
                    ComponentName(appContext, BanlvWidgetProvider::class.java),
                )
            val alarmManager = appContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            if (ids.isEmpty()) {
                alarmManager.cancel(tickPendingIntent(appContext))
                return
            }
            val now = System.currentTimeMillis()
            val nextMinute = ((now / 60_000L) + 1L) * 60_000L + 120L
            try {
                alarmManager.set(AlarmManager.RTC, nextMinute, tickPendingIntent(appContext))
            } catch (_: SecurityException) {
                // The regular AppWidget update period is the fallback.
            }
        }

        private fun cancelNextTick(context: Context) {
            val appContext = context.applicationContext
            val alarmManager = appContext.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.cancel(tickPendingIntent(appContext))
        }

        private fun tickPendingIntent(context: Context): PendingIntent {
            val intent =
                Intent(context, BanlvWidgetProvider::class.java).setAction(ACTION_TICK)
            return PendingIntent.getBroadcast(
                context,
                TICK_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        private fun clock(minute: Int): String {
            val normalized = Math.floorMod(minute, 1440)
            return String.format(
                Locale.US,
                "%02d:%02d",
                normalized / 60,
                normalized % 60,
            )
        }

        private fun shiftRange(day: WidgetDay): String =
            "${clock(day.startMinute)}–${clock(day.endMinute)}"

        private fun countdown(duration: Duration): String {
            val totalMinutes = duration.toMinutes().coerceAtLeast(0L)
            return String.format(
                Locale.US,
                "%02d:%02d",
                totalMinutes / 60L,
                totalMinutes % 60L,
            )
        }

        private fun weekRange(monday: LocalDate): String {
            val sunday = monday.plusDays(6)
            val left = "${monday.monthValue}.${monday.dayOfMonth}"
            val right =
                if (monday.monthValue == sunday.monthValue) "${sunday.dayOfMonth}"
                else "${sunday.monthValue}.${sunday.dayOfMonth}"
            return "$left–$right"
        }

        private fun startAt(date: LocalDate, day: WidgetDay): LocalDateTime =
            date.atStartOfDay().plusMinutes(day.startMinute.toLong())

        private fun activeShift(
            now: LocalDateTime,
            byDate: Map<LocalDate, WidgetDay>,
        ): ActiveShift? {
            val today = now.toLocalDate()
            // Yesterday is checked first because an overnight shift crosses midnight.
            for (date in listOf(today.minusDays(1), today)) {
                val day = byDate[date] ?: continue
                if (day.name == null || day.isOff) continue
                val start = startAt(date, day)
                val end = start.plusMinutes(day.spanMinutes.toLong())
                if (!now.isBefore(start) && now.isBefore(end)) {
                    return ActiveShift(date, day, start, end)
                }
            }
            return null
        }

        private fun render(
            context: Context,
            days: List<WidgetDay>,
            now: LocalDateTime,
            mode: WidgetLayoutMode,
        ): RemoteViews {
            val layoutId =
                if (mode == WidgetLayoutMode.COMPACT) R.layout.banlv_widget_compact
                else R.layout.banlv_widget
            val views = RemoteViews(context.packageName, layoutId)
            val byDate = days.associateBy { it.date }
            val today = now.toLocalDate()
            val todayShift = byDate[today]?.takeIf { it.name != null }
            val active = activeShift(now, byDate)

            var status = "今日未排班"
            var name = "未排班"
            var range = if (days.isEmpty()) "打开班刻开始排班" else "今天还没有排班"
            var countLabel = ""
            var countValue = "—"
            var counting = false

            if (active != null) {
                status = if (active.date == today) "正在当班" else "跨夜当班"
                name = active.day.name ?: ""
                range = shiftRange(active.day)
                countLabel = "距下班"
                countValue = countdown(Duration.between(now, active.end))
                counting = true
            } else if (todayShift != null && !todayShift.isOff) {
                name = todayShift.name ?: ""
                range = shiftRange(todayShift)
                val start = startAt(today, todayShift)
                if (now.isBefore(start)) {
                    status = "今天有班"
                    countLabel = "距上班"
                    countValue = countdown(Duration.between(now, start))
                    counting = true
                } else {
                    status = "今日已下班"
                    countValue = "已下班"
                }
            } else if (todayShift != null && todayShift.isOff) {
                status = "今天休息"
                name = todayShift.name ?: "休息"
                range = "不计工时 · 慢慢充电"
                countValue = "休息"
            }

            views.setTextViewText(R.id.widget_today_status, status)
            views.setTextViewText(R.id.widget_today_name, name)
            views.setTextViewText(R.id.widget_today_range, range)
            views.setTextViewText(R.id.widget_countdown_label, countLabel)
            views.setTextViewText(R.id.widget_countdown_value, countValue)
            views.setTextColor(
                R.id.widget_today_status,
                if (counting) COLOR_GOLD else COLOR_SOFT,
            )
            views.setTextColor(
                R.id.widget_countdown_value,
                if (counting) COLOR_GOLD else COLOR_SOFT,
            )
            views.setTextViewTextSize(
                R.id.widget_countdown_value,
                TypedValue.COMPLEX_UNIT_SP,
                if (counting) 24f else 19f,
            )

            val monday = today.with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY))
            views.setTextViewText(R.id.widget_week1_range, weekRange(monday))
            views.setTextViewText(R.id.widget_week2_range, weekRange(monday.plusWeeks(1)))
            fillWeek(views, monday, today, byDate, WEEK1_DAY_IDS, WEEK1_CHIP_IDS)
            fillWeek(
                views,
                monday.plusWeeks(1),
                today,
                byDate,
                WEEK2_DAY_IDS,
                WEEK2_CHIP_IDS,
            )
            if (mode != WidgetLayoutMode.COMPACT) {
                fillMemos(views, today, byDate, mode)
            }
            views.setOnClickPendingIntent(R.id.widget_root, launchPendingIntent(context))
            return views
        }

        private fun fillMemos(
            views: RemoteViews,
            today: LocalDate,
            byDate: Map<LocalDate, WidgetDay>,
            mode: WidgetLayoutMode,
        ) {
            val memos = byDate[today]?.memos.orEmpty()
            val capacity = if (mode == WidgetLayoutMode.TALL) MEMO_LINE_IDS.size else 2
            views.setTextViewText(
                R.id.widget_memo_count,
                if (memos.isEmpty()) "" else "${memos.size} 条",
            )
            val overflowing = memos.size > capacity
            val shown = if (overflowing) capacity - 1 else memos.size
            for (index in MEMO_LINE_IDS.indices) {
                val lineId = MEMO_LINE_IDS[index]
                when {
                    index < shown -> {
                        val memo = memos[index]
                        views.setViewVisibility(lineId, android.view.View.VISIBLE)
                        views.setTextViewText(
                            lineId,
                            (if (memo.done) "✓ " else "• ") + memo.text,
                        )
                        views.setTextColor(
                            lineId,
                            if (memo.done) COLOR_PAST else COLOR_WHITE_FOREGROUND,
                        )
                    }
                    overflowing && index == capacity - 1 -> {
                        views.setViewVisibility(lineId, android.view.View.VISIBLE)
                        views.setTextViewText(
                            lineId,
                            "… 还有 ${memos.size - shown} 条备忘",
                        )
                        views.setTextColor(lineId, COLOR_SOFT)
                    }
                    memos.isEmpty() && index == 0 -> {
                        views.setViewVisibility(lineId, android.view.View.VISIBLE)
                        views.setTextViewText(lineId, "今天还没有备忘 · 点开班刻记一条")
                        views.setTextColor(lineId, COLOR_SOFT)
                    }
                    else -> views.setViewVisibility(lineId, android.view.View.GONE)
                }
            }
        }

        private fun fillWeek(
            views: RemoteViews,
            monday: LocalDate,
            today: LocalDate,
            byDate: Map<LocalDate, WidgetDay>,
            dayIds: IntArray,
            chipIds: IntArray,
        ) {
            for (index in 0..6) {
                val date = monday.plusDays(index.toLong())
                val dayId = dayIds[index]
                val chipId = chipIds[index]
                views.setTextViewText(dayId, date.dayOfMonth.toString())
                views.setTextColor(
                    dayId,
                    when {
                        date == today -> COLOR_GOLD
                        date.isBefore(today) -> COLOR_PAST
                        else -> COLOR_WHITE_FOREGROUND
                    },
                )
                val shift = byDate[date]?.takeIf { it.name != null }
                if (shift == null) {
                    views.setTextViewText(chipId, "—")
                    views.setInt(chipId, "setBackgroundResource", R.drawable.widget_chip_empty)
                    views.setTextColor(chipId, COLOR_SOFT)
                } else {
                    val shiftName = shift.name ?: ""
                    val label =
                        if (shiftName.length <= 2) shiftName
                        else shift.shortLabel?.takeIf { it.isNotBlank() } ?: shiftName.take(1)
                    views.setTextViewText(chipId, label)
                    views.setInt(
                        chipId,
                        "setBackgroundResource",
                        chipBackground(shift.colorValue),
                    )
                    views.setTextColor(chipId, shiftForeground(shift.colorValue))
                }
            }
        }

        private fun launchPendingIntent(context: Context): PendingIntent {
            val launch =
                context.packageManager.getLaunchIntentForPackage(context.packageName)
                    ?: Intent(context, MainActivity::class.java)
            launch.addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
            return PendingIntent.getActivity(
                context,
                0,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }

        /** Static rounded-chip resources mirror [shiftPalette] in models.dart. */
        private fun chipBackground(colorValue: Int): Int =
            when (colorValue) {
                0xFFB64D36.toInt() -> R.drawable.widget_chip_0
                0xFF1E6B60.toInt() -> R.drawable.widget_chip_1
                0xFF4053A0.toInt() -> R.drawable.widget_chip_2
                0xFF8A5C16.toInt() -> R.drawable.widget_chip_3
                0xFF76477F.toInt() -> R.drawable.widget_chip_4
                0xFF27658C.toInt() -> R.drawable.widget_chip_5
                0xFF566D35.toInt() -> R.drawable.widget_chip_6
                0xFF98455F.toInt() -> R.drawable.widget_chip_7
                0xFF984F29.toInt() -> R.drawable.widget_chip_8
                0xFF475B63.toInt() -> R.drawable.widget_chip_9
                0xFFE4DCCB.toInt() -> R.drawable.widget_chip_10
                else -> R.drawable.widget_chip_default
            }

        private fun shiftForeground(colorValue: Int): Int {
            val red = Color.red(colorValue)
            val green = Color.green(colorValue)
            val blue = Color.blue(colorValue)
            val brightness = (red * 299 + green * 587 + blue * 114) / 1000
            return if (brightness > 170) COLOR_DARK_FOREGROUND else COLOR_WHITE_FOREGROUND
        }
    }
}
