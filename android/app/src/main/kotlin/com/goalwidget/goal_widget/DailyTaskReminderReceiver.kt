package com.goalwidget.goal_widget

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import java.time.LocalDate
import java.util.Calendar

class DailyTaskReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val prefs = context.getSharedPreferences("goal_widget_reminders", Context.MODE_PRIVATE)
        if (intent?.action == Intent.ACTION_BOOT_COMPLETED) {
            schedule(context, prefs.getBoolean("enabled", false), prefs.getInt("hour", 20), prefs.getInt("minute", 0))
            return
        }
        if (!prefs.getBoolean("enabled", false)) return
        val data = GoalWidgetProvider.read(context)
        val tasks = data.optJSONArray("tasks")
        val today = LocalDate.now()
        var total = 0
        var done = 0
        if (tasks != null) for (i in 0 until tasks.length()) {
            val task = tasks.optJSONObject(i) ?: continue
            if (GoalWidgetProvider.due(task, today)) {
                total++
                if (GoalWidgetProvider.completed(task, today)) done++
            }
        }
        if (total > done) notify(context, total - done)
    }

    private fun notify(context: Context, remaining: Int) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(
            NotificationChannel("daily_tasks", "Daily task reminders", NotificationManager.IMPORTANCE_DEFAULT))
        if (Build.VERSION.SDK_INT >= 33 && context.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
        val open = PendingIntent.getActivity(context, 7302, Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        manager.notify(7302, Notification.Builder(context, "daily_tasks")
            .setSmallIcon(R.drawable.target_icon).setContentTitle("A few tasks are still open")
            .setContentText("$remaining due ${if (remaining == 1) "task" else "tasks"} left today. Keep your streak going.")
            .setContentIntent(open).setAutoCancel(true).build())
    }

    companion object {
        fun schedule(context: Context, enabled: Boolean, hour: Int, minute: Int) {
            val intent = Intent(context, DailyTaskReminderReceiver::class.java)
            val pending = PendingIntent.getBroadcast(context, 7301, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            if (!enabled) { alarms.cancel(pending); return }
            val now = Calendar.getInstance()
            val next = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, hour); set(Calendar.MINUTE, minute); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
                if (!after(now)) add(Calendar.DAY_OF_YEAR, 1)
            }
            alarms.setInexactRepeating(AlarmManager.RTC_WAKEUP, next.timeInMillis,
                AlarmManager.INTERVAL_DAY, pending)
        }
    }
}

