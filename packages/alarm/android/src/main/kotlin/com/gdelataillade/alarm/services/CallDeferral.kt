package com.gdelataillade.alarm.services

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.app.NotificationCompat
import com.gdelataillade.alarm.alarm.AlarmPlugin
import com.gdelataillade.alarm.alarm.AlarmService
import com.gdelataillade.alarm.models.AlarmEventCause
import com.gdelataillade.alarm.models.AlarmEventVerb
import com.gdelataillade.alarm.models.AlarmSettings
import com.gdelataillade.alarm.models.HostAlarmEvent
import io.flutter.Log
import java.util.Date

/**
 * NOT part of the original plugin: added for Tefilat HaDerech.
 *
 * Keeps the recitation from playing over a phone call:
 * - due during a call: tries again every [RETRY_MILLIS] until the call ends;
 * - a call comes in while it plays: stops, and plays from the beginning after
 *   the call;
 * - still in a call [MAX_WAIT_MILLIS] after it first had to wait: gives up and
 *   leaves a notification.
 *
 * Uses only [AudioManager.getMode], which needs no permission and also covers
 * internet calls such as WhatsApp. Moves the alarm the same way
 * [SnoozeCoordinator] does, so it survives the process being killed.
 */
object CallDeferral {
    private const val TAG = "CallDeferral"

    const val RETRY_MILLIS = 30_000L
    const val MAX_WAIT_MILLIS = 60L * 60 * 1000
    private const val WATCH_MILLIS = 500L

    private const val PREFS = "call_deferral"
    private const val MISSED_CHANNEL_ID = "missed_recitation"
    private const val MISSED_NOTIFICATION_ID = 973_423

    // The app's own shared_preferences. The app saves the text there because
    // its language can differ from the phone's.
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val MISSED_TEXT_KEY = "flutter.missed_because_of_call"

    enum class Decision { PLAY, WAIT, GIVE_UP }

    /** [waitingSince] is null when the alarm hasn't had to wait for a call yet. */
    internal fun decide(inCall: Boolean, waitingSince: Long?, now: Long): Decision = when {
        !inCall -> Decision.PLAY
        waitingSince != null && now - waitingSince >= MAX_WAIT_MILLIS -> Decision.GIVE_UP
        else -> Decision.WAIT
    }

    /** Ringing counts too: anything but the normal mode belongs to a call. */
    private fun inCall(context: Context): Boolean {
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        return audio != null && audio.mode != AudioManager.MODE_NORMAL
    }

    /**
     * Called when [alarm] is due, before anything plays. Returns true when it
     * must not play now: it was moved, or given up.
     */
    fun holdBack(context: Context, alarm: AlarmSettings): Boolean {
        val stored = AlarmStorage(context).getSavedAlarms().firstOrNull { it.id == alarm.id }
        // Stopped or re-armed: the service knows how to ignore those.
        if (!AlarmService.isCurrentDelivery(alarm, stored)) return false

        val now = System.currentTimeMillis()
        val since = waitingSince(context, alarm)
        return when (decide(inCall(context), since, now)) {
            Decision.PLAY -> {
                // An earlier "not recited" notice is out of date now.
                (context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
                    .cancel(MISSED_NOTIFICATION_ID)
                false
            }
            // If it can't be moved, playing over the call beats losing it.
            Decision.WAIT -> moveLater(context, alarm, since ?: now, now)
            Decision.GIVE_UP -> {
                giveUp(context, alarm)
                true
            }
        }
    }

    /** Called when [alarm] starts playing: moves it if a call comes in. */
    fun watch(context: Context, alarm: AlarmSettings) {
        val handler = Handler(Looper.getMainLooper())
        handler.postDelayed(object : Runnable {
            override fun run() {
                if (!AlarmService.ringingAlarmIds.contains(alarm.id)) return
                if (inCall(context)) {
                    val now = System.currentTimeMillis()
                    // Counts from the first wait, if it had to wait before.
                    val since = waitingSince(context, alarm) ?: now
                    if (moveLater(context, alarm, since, now)) {
                        AlarmService.instance?.silenceRing(alarm.id)
                        return
                    }
                }
                handler.postDelayed(this, WATCH_MILLIS)
            }
        }, WATCH_MILLIS)
    }

    private fun moveLater(
        context: Context,
        alarm: AlarmSettings,
        since: Long,
        now: Long,
    ): Boolean {
        val storage = AlarmStorage(context)
        val nextAt = now + RETRY_MILLIS
        val event = HostAlarmEvent(
            alarmId = alarm.id,
            verb = AlarmEventVerb.MOVED,
            // The Dart side only needs to know that the time moved.
            cause = AlarmEventCause.SNOOZE,
            atMillis = nextAt,
            recordedAtMillis = now,
        )
        // Same order as SnoozeCoordinator: recorded before it is armed.
        storage.saveAlarmEvent(event)
        if (!AlarmScheduler.schedule(context, alarm.copy(dateTime = Date(nextAt)), true)) {
            storage.saveAlarm(alarm)
            storage.clearAlarmEvent(alarm.id)
            Log.e(TAG, "Could not move alarm ${alarm.id}.")
            return false
        }
        saveWaiting(context, alarm.id, since, nextAt)
        AlarmPlugin.alarmTriggerApi?.alarmEvent(event.toWire()) {}
        Log.d(TAG, "In a call: alarm ${alarm.id} moved to $nextAt.")
        return true
    }

    private fun giveUp(context: Context, alarm: AlarmSettings) {
        clear(context, alarm.id)
        AlarmStorage(context).unsaveAlarm(alarm.id)
        WarningNotificationState.refresh(context)
        AlarmPlugin.alarmTriggerApi?.alarmStopped(alarm.id.toLong()) {}
        postMissed(context, alarm)
        Log.d(TAG, "Still in a call: gave up on alarm ${alarm.id}.")
    }

    private fun postMissed(context: Context, alarm: AlarmSettings) {
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val settings = alarm.notificationSettings
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Quiet: the user is on the phone.
            manager.createNotificationChannel(
                NotificationChannel(
                    MISSED_CHANNEL_ID,
                    settings.title,
                    NotificationManager.IMPORTANCE_LOW,
                )
            )
        }
        val text = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getString(MISSED_TEXT_KEY, null) ?: settings.body
        val builder = NotificationCompat.Builder(context, MISSED_CHANNEL_ID)
            .setSmallIcon(NotificationHandler(context).iconResId(settings))
            .setContentTitle(settings.title)
            .setContentText(text)
            .setStyle(NotificationCompat.BigTextStyle().bigText(text))
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setAutoCancel(true)
        context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
            builder.setContentIntent(
                PendingIntent.getActivity(context, 0, it, PendingIntent.FLAG_IMMUTABLE)
            )
        }
        manager.notify(MISSED_NOTIFICATION_ID, builder.build())
    }

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /**
     * When [alarm] first had to wait for a call. Valid only for the time it was
     * moved to, so a new or snoozed alarm with the same id starts afresh.
     */
    private fun waitingSince(context: Context, alarm: AlarmSettings): Long? {
        val prefs = prefs(context)
        if (prefs.getLong("next_${alarm.id}", -1) != alarm.dateTime.time) return null
        return prefs.getLong("since_${alarm.id}", -1).takeIf { it >= 0 }
    }

    private fun saveWaiting(context: Context, id: Int, since: Long, nextAt: Long) {
        prefs(context).edit()
            .putLong("since_$id", since)
            .putLong("next_$id", nextAt)
            .commit()
    }

    private fun clear(context: Context, id: Int) {
        prefs(context).edit().remove("since_$id").remove("next_$id").apply()
    }
}
