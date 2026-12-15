package com.example.learningdart

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.SmsManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL_NAME = "women_safety_app/sos"
        private const val NOTIFICATION_CHANNEL_ID = "active_sos_status"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "sendSms" -> sendSms(
                    call.argument<List<String>>("recipients"),
                    call.argument<String>("message"),
                    result
                )
                "showActiveNotification" -> showActiveNotification(
                    call.argument<Boolean>("testMode") ?: false,
                    call.argument<Int>("notificationId") ?: 4721,
                    result
                )
                "cancelActiveNotification" -> {
                    getSystemService(NotificationManager::class.java)
                        .cancel(4721)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun sendSms(
        recipients: List<String>?,
        message: String?,
        result: MethodChannel.Result
    ) {
        if (ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.SEND_SMS
            ) != PackageManager.PERMISSION_GRANTED
        ) {
            result.error("permission_denied", "SMS permission is not granted.", null)
            return
        }

        if (recipients.isNullOrEmpty() || message.isNullOrBlank()) {
            result.error("invalid_arguments", "Recipients and message are required.", null)
            return
        }

        try {
            val smsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                getSystemService(SmsManager::class.java)
            } else {
                @Suppress("DEPRECATION")
                SmsManager.getDefault()
            }
            val parts = smsManager.divideMessage(message)
            val statuses = linkedMapOf<String, Boolean>()

            for (recipient in recipients.distinct()) {
                if (recipient.isBlank()) {
                    statuses[recipient] = false
                    continue
                }
                try {
                    if (parts.size > 1) {
                        smsManager.sendMultipartTextMessage(
                            recipient,
                            null,
                            parts,
                            null,
                            null
                        )
                    } else {
                        smsManager.sendTextMessage(
                            recipient,
                            null,
                            message,
                            null,
                            null
                        )
                    }
                    statuses[recipient] = true
                } catch (_: Exception) {
                    statuses[recipient] = false
                }
            }
            result.success(statuses)
        } catch (error: Exception) {
            result.error("sms_failed", error.message ?: "SMS dispatch failed.", null)
        }
    }

    private fun showActiveNotification(
        testMode: Boolean,
        notificationId: Int,
        result: MethodChannel.Result
    ) {
        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) != PackageManager.PERMISSION_GRANTED
        ) {
            result.error(
                "notification_permission_denied",
                "Notification permission is not granted.",
                null
            )
            return
        }

        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NOTIFICATION_CHANNEL_ID,
                "Active SOS status",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Visible status while an SOS is active."
                setSound(null, null)
                enableVibration(false)
                enableLights(false)
            }
            manager.createNotificationChannel(channel)
        }

        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = launchIntent?.let {
            PendingIntent.getActivity(
                this,
                0,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
        val title = if (testMode) "Safety test alert active" else "Emergency SOS active"
        val body = if (testMode) {
            "TEST ALERT - NO EMERGENCY. Open the app to end."
        } else {
            "SOS is active. Open the app to end with your PIN."
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NOTIFICATION_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        builder
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_STATUS)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setContentIntent(pendingIntent)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            builder.setSound(null)
            builder.setVibrate(longArrayOf(0L))
        }

        manager.notify(notificationId, builder.build())
        result.success(null)
    }
}
