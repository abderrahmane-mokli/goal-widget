package com.goalwidget.goal_widget

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "goal_widget/native")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidget" -> { GoalWidgetProvider.refresh(this); result.success(null) }
                "pinWidget" -> {
                    val manager = AppWidgetManager.getInstance(this)
                    val supported = Build.VERSION.SDK_INT >= 26 && manager.isRequestPinAppWidgetSupported
                    result.success(if (supported && Build.VERSION.SDK_INT >= 26)
                        manager.requestPinAppWidget(ComponentName(this, GoalWidgetProvider::class.java), null, null) else false)
                }
                "pinStreakWidget" -> {
                    val manager = AppWidgetManager.getInstance(this)
                    val component = ComponentName(this, PerfectStreakWidgetProvider::class.java)
                    val supported = Build.VERSION.SDK_INT >= 26 && manager.isRequestPinAppWidgetSupported
                    result.success(if (supported && Build.VERSION.SDK_INT >= 26)
                        manager.requestPinAppWidget(component, null, null) else false)
                }
                "shareText" -> {
                    val text = call.argument<String>("text")
                    if (text.isNullOrBlank()) result.error("empty_text", "Text is required", null)
                    else {
                        startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text), "Share template"))
                        result.success(null)
                    }
                }
                "takeQuickAdd" -> {
                    val add = intent?.action == GoalWidgetProvider.QUICK_ADD
                    if (add) intent.action = Intent.ACTION_MAIN
                    result.success(add)
                }
                "takeIncomingLink" -> {
                    val link = intent?.dataString
                    if (link != null) intent.data = null
                    result.success(link)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.action == GoalWidgetProvider.QUICK_ADD) channel?.invokeMethod("quickAdd", null)
        intent.dataString?.let { channel?.invokeMethod("incomingLink", it); intent.data = null }
    }
}

