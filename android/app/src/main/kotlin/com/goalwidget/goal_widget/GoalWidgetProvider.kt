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
import java.time.LocalDate
import java.time.temporal.ChronoUnit

class GoalWidgetProvider : AppWidgetProvider() {
    companion object {
        const val TOGGLE = "com.goalwidget.TOGGLE"
        const val QUICK_ADD = "com.goalwidget.QUICK_ADD"
        private val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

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
        }

        private fun render(context: Context, manager: AppWidgetManager, id: Int) {
            val data = read(context)
            val goal = data.optJSONObject("goal")
            val today = LocalDate.now()
            val days = ChronoUnit.DAYS.between(today, today.withMonth(12).withDayOfMonth(31))
            val tasks = data.optJSONArray("tasks")
            var total = 0
            var done = 0
            if (tasks != null) for (i in 0 until tasks.length()) {
                val task = tasks.optJSONObject(i) ?: continue
                if (task.optString("date") == today.toString()) {
                    total++
                    if (task.optBoolean("isCompleted")) done++
                }
            }
            val views = RemoteViews(context.packageName, R.layout.goal_widget)
            views.setTextViewText(R.id.goal_title, goal?.optString("title")?.takeIf { it.isNotBlank() } ?: "Set your yearly goal")
            val why = goal?.optString("why").orEmpty()
            views.setTextViewText(R.id.goal_why, if (why.isBlank()) "" else "Why: $why")
            views.setViewVisibility(R.id.goal_why, if (why.isBlank()) android.view.View.GONE else android.view.View.VISIBLE)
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
            if (task.optString("id") == id && task.optString("date") == LocalDate.now().toString()) {
                task.put("isCompleted", !task.optBoolean("isCompleted"))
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
    private var rows = emptyList<Pair<JSONObject, JSONObject?>>()
    override fun onCreate() = Unit
    override fun onDataSetChanged() {
        val data = GoalWidgetProvider.read(context)
        val tasks = data.optJSONArray("tasks")
        val cats = data.optJSONArray("categories")
        val categories = (0 until (cats?.length() ?: 0)).mapNotNull { cats?.optJSONObject(it) }.associateBy { it.optString("id") }
        rows = (0 until (tasks?.length() ?: 0)).mapNotNull { i ->
            val task = tasks?.optJSONObject(i) ?: return@mapNotNull null
            if (task.optString("date") != LocalDate.now().toString()) null else task to categories[task.optString("categoryId")]
        }
    }
    override fun onDestroy() { rows = emptyList() }
    override fun getCount() = rows.size
    override fun getViewAt(position: Int): RemoteViews? {
        val (task, category) = rows.getOrNull(position) ?: return null
        val views = RemoteViews(context.packageName, R.layout.goal_widget_row)
        val completed = task.optBoolean("isCompleted")
        views.setImageViewResource(R.id.check, if (completed) R.drawable.checked else R.drawable.unchecked)
        val title = SpannableString(task.optString("title"))
        if (completed) title.setSpan(StrikethroughSpan(), 0, title.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        views.setTextViewText(R.id.task_title, title)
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
