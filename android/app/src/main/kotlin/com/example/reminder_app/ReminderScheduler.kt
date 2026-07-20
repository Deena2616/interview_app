package com.example.reminder_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.SystemClock

/**
 * Handles persisting reminder configs (so they survive process death / reboot)
 * and scheduling/cancelling the underlying AlarmManager alarms.
 *
 * No third-party packages used — only android.app.AlarmManager and
 * SharedPreferences from the Android SDK.
 */
object ReminderScheduler {
    private const val PREFS = "reminder_prefs"
    private const val MIN_INTERVAL_NO_PERMISSION_MS = 60_000L // Android floor for setExactAndAllowWhileIdle spam protection

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun schedule(context: Context, id: Int, title: String, body: String, intervalSeconds: Int) {
        // Persist config so BootReceiver / the receiver itself can re-arm.
        prefs(context).edit()
            .putBoolean("enabled_$id", true)
            .putString("title_$id", title)
            .putString("body_$id", body)
            .putInt("interval_$id", intervalSeconds)
            .apply()

        armAlarm(context, id, title, body, intervalSeconds)
    }

    fun cancel(context: Context, id: Int) {
        prefs(context).edit().putBoolean("enabled_$id", false).apply()

        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pi = pendingIntentFor(context, id, "", "")
        am.cancel(pi)
    }

    /** Called by the receiver right after showing a notification, to schedule the next one. */
    fun rescheduleNext(context: Context, id: Int) {
        val p = prefs(context)
        val enabled = p.getBoolean("enabled_$id", false)
        if (!enabled) return
        val title = p.getString("title_$id", "Reminder") ?: "Reminder"
        val body = p.getString("body_$id", "") ?: ""
        val interval = p.getInt("interval_$id", 60)
        armAlarm(context, id, title, body, interval)
    }

    /** Re-arms every enabled reminder — used after device reboot. */
    fun rescheduleAll(context: Context) {
        val p = prefs(context)
        // Reminder ids are fixed (1..5) in this app; loop over a small known range.
        for (id in 1..20) {
            if (p.getBoolean("enabled_$id", false)) {
                val title = p.getString("title_$id", "Reminder") ?: "Reminder"
                val body = p.getString("body_$id", "") ?: ""
                val interval = p.getInt("interval_$id", 60)
                armAlarm(context, id, title, body, interval)
            }
        }
    }

    private fun armAlarm(context: Context, id: Int, title: String, body: String, intervalSecondsIn: Int) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            am.canScheduleExactAlarms()
        } else true

        var intervalMs = intervalSecondsIn * 1000L
        if (!canExact && intervalMs < MIN_INTERVAL_NO_PERMISSION_MS) {
            intervalMs = MIN_INTERVAL_NO_PERMISSION_MS
        }

        val triggerAt = SystemClock.elapsedRealtime() + intervalMs
        val pi = pendingIntentFor(context, id, title, body)

        if (canExact) {
            // Fires even in Doze, at (near) exact time.
            am.setExactAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
        } else {
            // Best-effort; OS may batch/delay this.
            am.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, triggerAt, pi)
        }
    }

    private fun pendingIntentFor(context: Context, id: Int, title: String, body: String): PendingIntent {
        val intent = Intent(context, ReminderReceiver::class.java).apply {
            action = "com.example.reminder_app.ACTION_REMINDER"
            putExtra("id", id)
            putExtra("title", title)
            putExtra("body", body)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, id, intent, flags)
    }
}
