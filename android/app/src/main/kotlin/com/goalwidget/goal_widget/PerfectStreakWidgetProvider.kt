package com.goalwidget.goal_widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.time.LocalDate
import java.time.format.TextStyle
import java.util.Locale

class PerfectStreakWidgetProvider : AppWidgetProvider() {
    companion object {
        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, PerfectStreakWidgetProvider::class.java))
            ids.forEach { render(context, manager, it) }
        }

        private fun render(context: Context, manager: AppWidgetManager, id: Int) {
            val data = GoalWidgetProvider.read(context)
            val stats = data.optJSONObject("streakStats") ?: JSONObject()
            val dates = stats.optJSONArray("perfectDayDates")
            val views = RemoteViews(context.packageName, R.layout.streak_widget)
            views.setTextViewText(R.id.perfect_count, stats.optInt("perfectDaysCount", 0).toString())
            views.setTextViewText(R.id.current_streak, "${stats.optInt("currentPerfectStreak", 0)} DAY STREAK")
            views.setTextViewText(R.id.best_streak, "BEST ${stats.optInt("bestPerfectStreak", 0)}")
            val today = LocalDate.now()
            val tasks = data.optJSONArray("tasks")
            var total = 0
            var done = 0
            if (tasks != null) for (i in 0 until tasks.length()) {
                val task = tasks.optJSONObject(i) ?: continue
                if (GoalWidgetProvider.due(task, today)) {
                    total++
                    if (GoalWidgetProvider.completed(task, today)) done++
                }
            }
            val status = if (total == 0) "NO TASKS TODAY" else if (done == total) "ALL DONE ✓" else "$done / $total DONE"
            views.setTextViewText(R.id.today_status, status)
            views.setContentDescription(R.id.today_status, status)
            for (i in 0..6) {
                val day = today.minusDays((6 - i).toLong()).toString()
                val perfect = dates?.let { a -> (0 until a.length()).any { a.optString(it) == day } } ?: false
                val marker = if (perfect) "●" else "○"
                val label = LocalDate.parse(day).dayOfWeek.getDisplayName(TextStyle.SHORT, Locale.US).take(1)
                views.setTextViewText(intArrayOf(R.id.day_0, R.id.day_1, R.id.day_2, R.id.day_3, R.id.day_4, R.id.day_5, R.id.day_6)[i], "$label $marker")
            }
            views.setOnClickPendingIntent(R.id.streak_root, PendingIntent.getActivity(context, id,
                Intent(context, MainActivity::class.java), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
            manager.updateAppWidget(id, views)
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { render(context, manager, it) }
    }
}

