package com.goalwidget.goal_widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.text.SpannableString
import android.text.style.StrikethroughSpan
import android.text.Spanned
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import org.json.JSONObject
import org.json.JSONArray
import java.time.LocalDate
import java.time.temporal.ChronoUnit

class GoalWidgetProvider : AppWidgetProvider() {
    companion object {
        const val TOGGLE = "com.goalwidget.TOGGLE"
        const val QUICK_ADD = "com.goalwidget.QUICK_ADD"
        private val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

        fun due(task: JSONObject, day: LocalDate): Boolean {
            val start = try { LocalDate.parse(task.optString("date")) } catch (_: Exception) { return false }
            val days = ChronoUnit.DAYS.between(start, day)
            val repeat = task.optInt("repeatDays", 0)
            return days >= 0 && (if (repeat > 0) days % repeat == 0L else days == 0L)
        }

        fun completed(task: JSONObject, day: LocalDate): Boolean {
            val dates = task.optJSONArray("completedDates")
            if (dates != null) for (i in 0 until dates.length()) {
                if (dates.optString(i) == day.toString()) return true
            }
            return task.optString("date") == day.toString() && task.optBoolean("isCompleted")
        }

        fun updateStreakStats(data: JSONObject) {
            val tasks = data.optJSONArray("tasks") ?: JSONArray()
            val first = (0 until tasks.length()).mapNotNull { i ->
                try { LocalDate.parse(tasks.optJSONObject(i)?.optString("date")) } catch (_: Exception) { null }
            }.minOrNull()
            val perfect = JSONArray()
            run {
                var day: LocalDate? = first
                val today = LocalDate.now()
                while (day != null) {
                    val currentDay = day ?: break
                    if (currentDay.isAfter(today)) break
                    var total = 0
                    var done = 0
                    for (i in 0 until tasks.length()) {
                        val task = tasks.optJSONObject(i) ?: continue
                        if (due(task, currentDay)) {
                            total++
                            if (completed(task, currentDay)) done++
                        }
                    }
                    if (total > 0 && total == done) perfect.put(currentDay.toString())
                    day = currentDay.plusDays(1)
                }
            }
            val perfectDates = (0 until perfect.length()).map { perfect.optString(it) }.toSet()
            var streak = 0
            var cursor = if (perfectDates.contains(LocalDate.now().toString())) LocalDate.now() else LocalDate.now().minusDays(1)
            while (perfectDates.contains(cursor.toString())) { streak++; cursor = cursor.minusDays(1) }
            var best = 0
            var run = 0
            var day: LocalDate? = first
            val today = LocalDate.now()
            while (day != null) {
                val currentDay = day ?: break
                if (currentDay.isAfter(today)) break
                if (perfectDates.contains(currentDay.toString())) { run++; best = maxOf(best, run) } else run = 0
                day = currentDay.plusDays(1)
            }
            data.put("streakStats", JSONObject().put("perfectDayDates", perfect)
                .put("perfectDaysCount", perfect.length()).put("currentPerfectStreak", streak)
                .put("bestPerfectStreak", best))
        }

        fun read(context: Context): JSONObject = try {
            val raw = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getString("flutter.goal_data", null)
            if (raw == null) JSONObject() else JSONObject(raw)
        } catch (_: Exception) { JSONObject() }

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, GoalWidgetProvider::class.java))
            for (id in ids) render(context, manager, id)
            if (ids.isNotEmpty()) manager.notifyAppWidgetViewDataChanged(ids, R.id.task_list)
            PerfectStreakWidgetProvider.refresh(context)
        }

        private fun render(context: Context, manager: AppWidgetManager, id: Int) {
            val data = read(context)
            val goals = data.optJSONArray("goals")
            val activeRoomId = data.optString("activeRoomId")
            val rooms = data.optJSONArray("rooms")
            val room = if (rooms == null || activeRoomId.isBlank()) null else
                (0 until rooms.length()).mapNotNull { rooms.optJSONObject(it) }
                    .firstOrNull { it.optString("id") == activeRoomId }
            val goal = goals?.optJSONObject(0) ?: data.optJSONObject("goal")
            val titles = if (goals != null) (0 until goals.length()).mapNotNull {
                goals.optJSONObject(it)?.optString("title")?.takeIf { title -> title.isNotBlank() }
            } else emptyList()
            val today = LocalDate.now()
            val days = ChronoUnit.DAYS.between(today, today.withMonth(12).withDayOfMonth(31))
            val tasks = data.optJSONArray("tasks")
            var total = 0
            var done = 0
            if (tasks != null) for (i in 0 until tasks.length()) {
                val task = tasks.optJSONObject(i) ?: continue
                if (due(task, today)) {
                    total++
                    if (completed(task, today)) done++
                }
            }
            val views = RemoteViews(context.packageName, R.layout.goal_widget)
            views.setTextViewText(R.id.goal_title, room?.optString("goalTitle")?.takeIf { it.isNotBlank() }
                ?: titles.joinToString(" · ").takeIf { it.isNotBlank() }
                ?: goal?.optString("title")?.takeIf { it.isNotBlank() } ?: "Set your yearly goal")
            val why = if (room == null) goal?.optString("why").orEmpty() else ""
            views.setTextViewText(R.id.goal_why, if (why.isBlank()) "" else "Why: $why")
            views.setViewVisibility(R.id.goal_why, if (why.isBlank()) android.view.View.GONE else android.view.View.VISIBLE)
            val target = room?.optDouble("target", 0.0) ?: goal?.optDouble("targetValue", 0.0) ?: 0.0
            val current = room?.optDouble("progress", 0.0) ?: goal?.optDouble("currentValue", 0.0) ?: 0.0
            val unit = room?.optString("unit", "%") ?: goal?.optString("unit", "%") ?: "%"
            views.setTextViewText(R.id.goal_progress, if (target > 0) "${current.toInt()} / ${target.toInt()} $unit  ·  ${(100 * current / target).toInt()}%" else "")
            views.setViewVisibility(R.id.goal_progress, if (target > 0) android.view.View.VISIBLE else android.view.View.GONE)
            views.setTextViewText(R.id.days_left, "$days days left")
            views.setTextViewText(R.id.progress, "$done/$total done")
            val service = Intent(context, GoalWidgetService::class.java).putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
            service.data = Uri.parse(service.toUri(Intent.URI_INTENT_SCHEME))
            views.setRemoteAdapter(R.id.task_list, service)
            views.setEmptyView(R.id.task_list, R.id.empty_tasks)
            val toggle = Intent(context, GoalWidgetProvider::class.java).setAction(TOGGLE)
            val mutable = if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
            views.setPendingIntentTemplate(R.id.task_list, PendingIntent.getBroadcast(context, id, toggle, PendingIntent.FLAG_UPDATE_CURRENT or mutable))
            val add = Intent(context, MainActivity::class.java).setAction(QUICK_ADD)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            views.setOnClickPendingIntent(R.id.add_task, PendingIntent.getActivity(context, id, add, FLAGS))
            manager.updateAppWidget(id, views)
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id)
        manager.notifyAppWidgetViewDataChanged(ids, R.id.task_list)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action != TOGGLE) return
        val id = intent.getStringExtra("task_id") ?: return
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val data = read(context)
        val tasks = data.optJSONArray("tasks") ?: return
        for (i in 0 until tasks.length()) {
            val task = tasks.optJSONObject(i) ?: continue
            val today = LocalDate.now()
            if (task.optString("id") == id && due(task, today)) {
                val wasCompleted = completed(task, today)
                val old = task.optJSONArray("completedDates")
                val dates = JSONArray()
                if (old != null) for (n in 0 until old.length()) {
                    if (old.optString(n) != today.toString()) dates.put(old.optString(n))
                }
                if (task.optBoolean("isCompleted") && task.optString("date") != today.toString())
                    dates.put(task.optString("date"))
                if (!wasCompleted) dates.put(today.toString())
                task.put("isCompleted", false)
                task.put("completedDates", dates)
                updateStreakStats(data)
                if (prefs.edit().putString("flutter.goal_data", data.toString()).commit()) refresh(context)
                return
            }
        }
    }
}

class GoalWidgetService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory = TaskFactory(applicationContext)
}

private class TaskFactory(private val context: Context) : RemoteViewsService.RemoteViewsFactory {
    private var rows = emptyList<Triple<JSONObject, JSONObject?, String?>>()
    override fun onCreate() = Unit
    override fun onDataSetChanged() {
        val data = GoalWidgetProvider.read(context)
        val tasks = data.optJSONArray("tasks")
        val cats = data.optJSONArray("categories")
        val categories = (0 until (cats?.length() ?: 0)).mapNotNull { cats?.optJSONObject(it) }.associateBy { it.optString("id") }
        val goals = data.optJSONArray("goals")
        val goalNames = (0 until (goals?.length() ?: 0)).mapNotNull { goals?.optJSONObject(it) }
            .associate { it.optString("id") to it.optString("title") }
        rows = (0 until (tasks?.length() ?: 0)).mapNotNull { i ->
            val task = tasks?.optJSONObject(i) ?: return@mapNotNull null
            if (!GoalWidgetProvider.due(task, LocalDate.now())) null else {
                val category = categories[task.optString("categoryId")]
                val goal = goalNames[task.optString("goalId", "legacy")]
                Triple(task, category, goal)
            }
        }
    }
    override fun onDestroy() { rows = emptyList() }
    override fun getCount() = rows.size
    override fun getViewAt(position: Int): RemoteViews? {
        val (task, category, goal) = rows.getOrNull(position) ?: return null
        val views = RemoteViews(context.packageName, R.layout.goal_widget_row)
        val completed = GoalWidgetProvider.completed(task, LocalDate.now())
        views.setImageViewResource(R.id.check, if (completed) R.drawable.checked else R.drawable.unchecked)
        val title = SpannableString(task.optString("title"))
        if (completed) title.setSpan(StrikethroughSpan(), 0, title.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        views.setTextViewText(R.id.task_title, title)
        views.setTextViewText(R.id.task_goal, goal ?: "")
        views.setViewVisibility(R.id.task_goal, if (goal == null) android.view.View.GONE else android.view.View.VISIBLE)
        views.setTextViewText(R.id.category_name, category?.optString("name") ?: "")
        val color = try { Color.parseColor(category?.optString("colorHex") ?: "#168579") } catch (_: Exception) { Color.GRAY }
        views.setInt(R.id.category_dot, "setColorFilter", color)
        views.setContentDescription(R.id.row_root, "${task.optString("title")}, ${if (completed) "completed" else "not completed"}, ${category?.optString("name") ?: ""}")
        views.setOnClickFillInIntent(R.id.row_root, Intent().putExtra("task_id", task.optString("id")))
        return views
    }
    override fun getLoadingView(): RemoteViews? = null
    override fun getViewTypeCount() = 1
    override fun getItemId(position: Int) = position.toLong()
    override fun hasStableIds() = false
}

