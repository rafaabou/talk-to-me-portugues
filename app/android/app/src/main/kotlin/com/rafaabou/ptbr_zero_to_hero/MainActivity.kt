package com.rafaabou.ptbr_zero_to_hero

import android.content.Intent
import android.os.Bundle
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

class MainActivity : AudioServiceActivity() {
    private val CHANNEL = "com.rafaabou.ptbr_zero_to_hero/widget"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleOpenFlashcardsIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleOpenFlashcardsIntent(intent)
    }

    private fun handleOpenFlashcardsIntent(intent: Intent?) {
        when (intent?.action) {
            "OPEN_FLASHCARDS" -> MethodChannel(
                flutterEngine?.dartExecutor?.binaryMessenger ?: return,
                CHANNEL,
            ).invokeMethod("navigateToFlashcards", null)
            "OPEN_SPEED_ROUND" -> MethodChannel(
                flutterEngine?.dartExecutor?.binaryMessenger ?: return,
                CHANNEL,
            ).invokeMethod("navigateToSpeedRound", null)
            "OPEN_CULTURE" -> MethodChannel(
                flutterEngine?.dartExecutor?.binaryMessenger ?: return,
                CHANNEL,
            ).invokeMethod("navigateToCulture", null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: io.flutter.embedding.engine.FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "openAppSettings") {
                startActivity(
                    android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = android.net.Uri.fromParts("package", packageName, null)
                    }
                )
                result.success(true)
            } else if (call.method == "updateWidget") {
                val dueCount = call.argument<Int>("dueCount") ?: 0
                val streak = call.argument<Int>("streak") ?: 0
                val lessons = call.argument<Int>("lessonsCompleted") ?: 0
                PtbrWidgetProvider.updateFromFlutter(this, dueCount, streak, lessons)
                result.success(true)
            } else {
                result.notImplemented()
            }
        }
    }
}
