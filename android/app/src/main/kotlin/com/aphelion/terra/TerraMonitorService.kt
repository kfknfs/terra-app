package com.aphelion.terra

import android.app.AlarmManager
import android.app.KeyguardManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import com.google.firebase.FirebaseApp
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.database.DataSnapshot
import com.google.firebase.database.DatabaseError
import com.google.firebase.database.DatabaseReference
import com.google.firebase.database.FirebaseDatabase
import com.google.firebase.database.ValueEventListener
import org.json.JSONObject
import java.text.DecimalFormat
import java.text.DecimalFormatSymbols
import java.util.Locale
import kotlin.math.abs
import kotlin.math.max

/**
 * Foreground Service native Android yang terus memantau `/realtime` pada
 * Firebase RTDB saat TERRA tidak sedang di layar atau ditutup dari Recent Apps.
 *
 * Layanan ini hanya MEMBACA field `/realtime/status` (`AMAN`, `WASPADA`,
 * `BAHAYA`) tanpa menghitung ulang ambang sensor di aplikasi, menjaga aturan
 * Tech Spec TETAP berlaku konsisten di sisi Flutter maupun native Android.
 */
class TerraMonitorService : Service() {

    private var database: FirebaseDatabase? = null
    private var realtimeRef: DatabaseReference? = null
    private var offsetRef: DatabaseReference? = null
    private var realtimeListener: ValueEventListener? = null
    private var offsetListener: ValueEventListener? = null

    @Volatile
    private var serverTimeOffsetMs: Long = 0L

    private val numberFormat = DecimalFormat(
        "0.0",
        DecimalFormatSymbols(Locale.forLanguageTag("id-ID")),
    )

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureNotificationChannels(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        ensureNotificationChannels(this)
        startForegroundSafely("Menjaga pemantauan Node-01 tetap aktif.")

        if (!isMonitorEnabled(this)) {
            Log.i(TAG, "Pemantauan latar dimatikan pengguna, menghentikan service.")
            stopSelf()
            return START_NOT_STICKY
        }

        val app = ensureFirebaseApp(this)
        if (app == null) {
            Log.w(TAG, "FirebaseApp belum siap di latar, menghentikan service.")
            stopSelf()
            return START_NOT_STICKY
        }

        val user = runCatching { FirebaseAuth.getInstance(app).currentUser }.getOrNull()
        if (user == null) {
            Log.i(TAG, "Belum ada sesi pengguna Firebase, menghentikan service.")
            clearLastStatus(this)
            stopSelf()
            return START_NOT_STICKY
        }

        isRunning = true
        attachFirebaseListeners(app)
        return START_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        if (!isMonitorEnabled(this)) {
            return
        }
        val app = ensureFirebaseApp(this) ?: return
        val user = runCatching { FirebaseAuth.getInstance(app).currentUser }.getOrNull()
        if (user == null) {
            return
        }
        // Jadwalkan restart singkat bila OEM (seperti MIUI) menghentikan service saat swipe Recent Apps.
        val restartIntent = Intent(this, TerraMonitorRestartReceiver::class.java).apply {
            action = ACTION_RESTART_MONITOR
        }
        val pendingIntent = PendingIntent.getBroadcast(
            this,
            RESTART_REQUEST_CODE,
            restartIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val alarmManager = getSystemService(Context.ALARM_SERVICE) as? AlarmManager
        alarmManager?.set(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + 1500L,
            pendingIntent,
        )
    }

    override fun onDestroy() {
        isRunning = false
        detachFirebaseListeners()
        TerraEmergencyOverlay.cancelPendingSimulation()
        TerraEmergencyOverlay.dismiss(this)
        super.onDestroy()
    }

    private fun startForegroundSafely(contentText: String) {
        val notification = buildOngoingNotification(contentText)
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                ServiceCompat.startForeground(
                    this,
                    ONGOING_NOTIF_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
                )
            } else {
                startForeground(ONGOING_NOTIF_ID, notification)
            }
        }.onFailure { error ->
            Log.e(TAG, "Gagal mempromosikan foreground service: ${error.message}")
        }
    }

    private fun attachFirebaseListeners(app: FirebaseApp) {
        if (realtimeListener != null) {
            return
        }

        val dbUrl = app.options.databaseUrl
        val db = if (!dbUrl.isNullOrBlank()) {
            FirebaseDatabase.getInstance(app, dbUrl)
        } else {
            FirebaseDatabase.getInstance(app, DEFAULT_RTDB_URL)
        }
        runCatching { db.setPersistenceEnabled(true) }
        database = db

        val offRef = db.getReference(".info/serverTimeOffset")
        val offListener = object : ValueEventListener {
            override fun onDataChange(snapshot: DataSnapshot) {
                val raw = snapshot.value
                if (raw is Number) {
                    serverTimeOffsetMs = raw.toLong()
                }
            }

            override fun onCancelled(error: DatabaseError) {
                Log.w(TAG, "Gagal membaca serverTimeOffset: ${error.message}")
            }
        }
        offRef.addValueEventListener(offListener)
        offsetRef = offRef
        offsetListener = offListener

        val rtRef = db.getReference("realtime")
        runCatching { rtRef.keepSynced(true) }
        val rtListener = object : ValueEventListener {
            override fun onDataChange(snapshot: DataSnapshot) {
                handleRealtimeSnapshot(snapshot)
            }

            override fun onCancelled(error: DatabaseError) {
                Log.w(TAG, "Listener /realtime dibatalkan: ${error.message}")
                updateOngoingNotification("Node-01 · Menunggu akses data")
            }
        }
        rtRef.addValueEventListener(rtListener)
        realtimeRef = rtRef
        realtimeListener = rtListener
    }

    private fun detachFirebaseListeners() {
        val rtRef = realtimeRef
        val rtListener = realtimeListener
        if (rtRef != null && rtListener != null) {
            rtRef.removeEventListener(rtListener)
        }
        val offRef = offsetRef
        val offListener = offsetListener
        if (offRef != null && offListener != null) {
            offRef.removeEventListener(offListener)
        }
        realtimeRef = null
        realtimeListener = null
        offsetRef = null
        offsetListener = null
        database = null
    }

    private fun handleRealtimeSnapshot(snapshot: DataSnapshot) {
        val rawStatus = snapshot.child("status").value
            ?.toString()
            ?.trim()
            ?.uppercase(Locale.ROOT)

        val sensorFaultFlag = snapshot.child("sensor_fault").value == true
        if (rawStatus == "FAULT" || sensorFaultFlag) {
            updateOngoingNotification("Node-01 · Sensor terputus (FAULT)")
            return
        }

        if (rawStatus !in KNOWN_STATUSES) {
            updateOngoingNotification("Node-01 · Menunggu data sensor")
            return
        }

        val status = rawStatus!!
        val timestampMs = (snapshot.child("timestamp").value as? Number)?.toLong() ?: 0L
        val serverNowMs = System.currentTimeMillis() + serverTimeOffsetMs
        val ageMs = serverNowMs - timestampMs
        if (timestampMs <= 0L || ageMs > DATA_STALE_AFTER_MS) {
            updateOngoingNotification("Node-01 · Data usang (>10 dtk)")
            return
        }

        val roll = (snapshot.child("roll").value as? Number)?.toDouble()
        val pitch = (snapshot.child("pitch").value as? Number)?.toDouble()
        val tilt3d = (snapshot.child("tilt_3d").value as? Number)?.toDouble()
        val tiltMed2s = (snapshot.child("tilt_med_2s").value as? Number)?.toDouble()
        val moisture = (snapshot.child("moisture").value as? Number)?.toDouble()
        val soilRawAdc = (snapshot.child("soil_raw_adc").value as? Number)?.toInt()
        val soilZone = snapshot.child("soil_zone").value?.toString()?.trim()?.uppercase(Locale.ROOT)
        val vibDelta = (snapshot.child("vibration_delta").value as? Number)?.toDouble()
        val ledBlue = (snapshot.child("led_blue").value as? Number)?.toInt()
        val ledYellow = (snapshot.child("led_yellow").value as? Number)?.toInt()
        val ledRed = (snapshot.child("led_red").value as? Number)?.toInt()
        val buzzerActive = (snapshot.child("buzzer_active").value as? Number)?.toInt()

        val effectiveTilt = computeEffectiveTilt(roll, pitch)
        val tiltLabel = if (effectiveTilt != null) "${numberFormat.format(effectiveTilt)}°" else "-"
        val moistLabel = if (moisture != null) "${numberFormat.format(moisture)}%" else "-"
        updateOngoingNotification("Node-01 · $status ($tiltLabel, lembap $moistLabel)")

        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val previousStatus = prefs.getString(KEY_LAST_LIVE_STATUS, null)
        prefs.edit().putString(KEY_LAST_LIVE_STATUS, status).apply()

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        if (status == "AMAN") {
            prefs.edit().remove(KEY_LAST_ALERT_PAYLOAD).apply()
            TerraEmergencyOverlay.dismiss(this)
            manager?.cancel(WASPADA_NOTIF_ID)
            manager?.cancel(BAHAYA_NOTIF_ID)
            return
        }

        // Simpan snapshot terbaru agar layanan bisa memposting ulang peringatan
        // saat aplikasi masuk ke latar tanpa menunggu transisi status baru.
        val payloadBundle = buildAlarmBundle(
            status = status,
            previousStatus = previousStatus,
            tiltLabel = tiltLabel,
            moistLabel = moistLabel,
            roll = roll,
            pitch = pitch,
            tilt3d = tilt3d,
            tiltMed2s = tiltMed2s,
            moisture = moisture,
            soilRawAdc = soilRawAdc,
            soilZone = soilZone,
            vibDelta = vibDelta,
            ledBlue = ledBlue,
            ledYellow = ledYellow,
            ledRed = ledRed,
            buzzerActive = buzzerActive,
            timestampMs = timestampMs,
            triggeredAtMs = serverNowMs,
        )
        prefs.edit()
            .putString(KEY_LAST_ALERT_PAYLOAD, bundleToJson(payloadBundle))
            .apply()

        // Saat aplikasi berada di depan (foreground), MainShell & StatusAlertCoordinator Flutter yang menangani pop-up dan notif.
        if (isAppForeground) {
            return
        }

        if (previousStatus == status) {
            if (status == "BAHAYA" && TerraEmergencyOverlay.isShowing) {
                val vibLabel = formatVibration(vibDelta)
                TerraEmergencyOverlay.updateIfShowing(
                    tiltLabel = tiltLabel,
                    moistureLabel = moistLabel,
                    vibrationLabel = vibLabel,
                    metaLabel = "Node-01 · LED Merah · Buzzer Aktif",
                )
            }
            return
        }

        // Pada pemantauan awal setelah reboot/start, hanya BAHAYA yang langsung membangunkan alarm aktif.
        if (previousStatus == null && status != "BAHAYA") {
            return
        }

        postStatusAlert(
            context = this,
            status = status,
            previousStatus = previousStatus,
            payloadBundle = payloadBundle,
            launchUi = true,
        )
    }

    private fun buildAlarmBundle(
        status: String,
        previousStatus: String?,
        tiltLabel: String,
        moistLabel: String,
        roll: Double?,
        pitch: Double?,
        tilt3d: Double?,
        tiltMed2s: Double?,
        moisture: Double?,
        soilRawAdc: Int?,
        soilZone: String?,
        vibDelta: Double?,
        ledBlue: Int?,
        ledYellow: Int?,
        ledRed: Int?,
        buzzerActive: Int?,
        timestampMs: Long,
        triggeredAtMs: Long,
    ): Bundle {
        return Bundle().apply {
            putString("status", status)
            if (previousStatus != null) putString("previous_status", previousStatus)
            putString("tilt_label", tiltLabel)
            putString("moist_label", moistLabel)
            if (roll != null) putDouble("roll", roll)
            if (pitch != null) putDouble("pitch", pitch)
            if (tilt3d != null) putDouble("tilt_3d", tilt3d)
            if (tiltMed2s != null) putDouble("tilt_med_2s", tiltMed2s)
            if (moisture != null) putDouble("moisture", moisture)
            if (soilRawAdc != null) putInt("soil_raw_adc", soilRawAdc)
            if (soilZone != null) putString("soil_zone", soilZone)
            if (vibDelta != null) putDouble("vibration_delta", vibDelta)
            if (ledBlue != null) putInt("led_blue", ledBlue)
            if (ledYellow != null) putInt("led_yellow", ledYellow)
            if (ledRed != null) putInt("led_red", ledRed)
            if (buzzerActive != null) putInt("buzzer_active", buzzerActive)
            putLong("timestamp", timestampMs)
            putLong("triggered_at_ms", triggeredAtMs)
        }
    }

    private fun updateOngoingNotification(text: String) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        manager.notify(ONGOING_NOTIF_ID, buildOngoingNotification(text))
    }

    private fun buildOngoingNotification(contentText: String): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            ONGOING_NOTIF_ID,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        return NotificationCompat.Builder(this, CHANNEL_MONITOR_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("TERRA Siaga Longsor Aktif")
            .setContentText(contentText)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setContentIntent(pendingIntent)
            .build()
    }

    private fun computeEffectiveTilt(roll: Double?, pitch: Double?): Double? {
        if (roll == null && pitch == null) return null
        if (roll != null && pitch != null) return max(abs(roll), abs(pitch))
        return abs(roll ?: pitch!!)
    }

    companion object {
        private const val TAG = "TerraMonitorService"

        /** Format getaran untuk kartu overlay darurat, aman dipakai lintas thread. */
        private fun formatVibration(value: Double?): String {
            if (value == null || value.isNaN()) {
                return "-"
            }
            return String.format(Locale.forLanguageTag("id-ID"), "%.2f g", value)
        }
        private const val DEFAULT_RTDB_URL =
            "https://terra-aphelion-iot-default-rtdb.asia-southeast1.firebasedatabase.app"
        private const val DATA_STALE_AFTER_MS = 10_000L
        private val KNOWN_STATUSES = setOf("AMAN", "WASPADA", "BAHAYA")

        const val PREFS_NAME = "terra_monitor_prefs"
        const val KEY_MONITOR_ENABLED = "monitor_enabled"
        const val KEY_LAST_LIVE_STATUS = "last_live_status"
        const val KEY_LAST_ALERT_PAYLOAD = "last_alert_payload"

        const val CHANNEL_MONITOR_ID = "terra_monitor_service_v1"
        const val CHANNEL_WASPADA_ID = "terra_alert_waspada_v2"
        const val CHANNEL_BAHAYA_ID = "terra_alert_bahaya_v2"
        private const val LEGACY_CHANNEL_ALARM_ID = "terra_emergency_alarm_v2"
        private const val LEGACY_CHANNEL_STATUS_ID = "terra_status_alerts"

        const val ONGOING_NOTIF_ID = 9001
        const val WASPADA_NOTIF_ID = 1001
        const val BAHAYA_NOTIF_ID = 1002
        private const val RESTART_REQUEST_CODE = 9091

        const val ACTION_RESTART_MONITOR = "com.aphelion.terra.ACTION_RESTART_MONITOR"
        const val ACTION_EMERGENCY_ALARM = "com.aphelion.terra.ACTION_EMERGENCY_ALARM"
        const val EXTRA_EMERGENCY_ALARM = "terra_emergency_alarm"
        const val EXTRA_ALARM_BUNDLE = "terra_alarm_bundle"

        private val ALERT_STRING_KEYS = arrayOf(
            "status",
            "previous_status",
            "soil_zone",
            "tilt_label",
            "moist_label",
        )
        private val ALERT_DOUBLE_KEYS = arrayOf(
            "roll",
            "pitch",
            "tilt_3d",
            "tilt_med_2s",
            "moisture",
            "vibration_delta",
        )
        private val ALERT_INT_KEYS = arrayOf(
            "soil_raw_adc",
            "led_blue",
            "led_yellow",
            "led_red",
            "buzzer_active",
        )
        private val ALERT_LONG_KEYS = arrayOf("timestamp", "triggered_at_ms")

        @Volatile
        var isRunning: Boolean = false

        @Volatile
        var isAppForeground: Boolean = false

        fun isMonitorEnabled(context: Context): Boolean {
            return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_MONITOR_ENABLED, true)
        }

        fun setMonitorEnabled(context: Context, enabled: Boolean) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_MONITOR_ENABLED, enabled)
                .apply()
        }

        fun startIfAllowed(context: Context): Boolean {
            if (!isMonitorEnabled(context)) {
                return false
            }
            val app = ensureFirebaseApp(context) ?: return false
            val user = runCatching { FirebaseAuth.getInstance(app).currentUser }.getOrNull()
            if (user == null) {
                return false
            }
            val serviceIntent = Intent(context, TerraMonitorService::class.java)
            return runCatching {
                ContextCompat.startForegroundService(context, serviceIntent)
                true
            }.getOrDefault(false)
        }

        fun clearLastStatus(context: Context) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .remove(KEY_LAST_LIVE_STATUS)
                .remove(KEY_LAST_ALERT_PAYLOAD)
                .apply()
        }

        fun stopService(context: Context, clearStatus: Boolean = false) {
            if (clearStatus) {
                clearLastStatus(context)
            }
            context.stopService(Intent(context, TerraMonitorService::class.java))
        }

        /** Membatalkan notifikasi tray WASPADA/BAHAYA yang masih tampil. */
        fun cancelStatusAlerts(context: Context) {
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return
            manager.cancel(WASPADA_NOTIF_ID)
            manager.cancel(BAHAYA_NOTIF_ID)
        }

        /**
         * Memposting ulang notifikasi untuk status WASPADA/BAHAYA terakhir yang
         * tersimpan, tanpa memerlukan transisi status baru.
         *
         * Dipakai saat aplikasi masuk ke latar dengan pop-up yang belum
         * ditanggapi. Tidak memaksa membuka UI agar aplikasi tetap di latar.
         */
        fun repostCurrentAlert(context: Context): Boolean {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val status = prefs.getString(KEY_LAST_LIVE_STATUS, null) ?: return false
            if (status != "WASPADA" && status != "BAHAYA") {
                return false
            }
            val payloadBundle =
                jsonToBundle(prefs.getString(KEY_LAST_ALERT_PAYLOAD, null)) ?: return false
            postStatusAlert(
                context = context,
                status = status,
                previousStatus = payloadBundle.getString("previous_status"),
                payloadBundle = payloadBundle,
                launchUi = false,
            )
            return true
        }

        private fun postStatusAlert(
            context: Context,
            status: String,
            previousStatus: String?,
            payloadBundle: Bundle,
            launchUi: Boolean,
        ) {
            val isDanger = status == "BAHAYA"
            val notifId = if (isDanger) BAHAYA_NOTIF_ID else WASPADA_NOTIF_ID
            val supersededId = if (isDanger) WASPADA_NOTIF_ID else BAHAYA_NOTIF_ID
            val channelId = if (isDanger) CHANNEL_BAHAYA_ID else CHANNEL_WASPADA_ID

            val alarmIntent = Intent(context, MainActivity::class.java).apply {
                action = ACTION_EMERGENCY_ALARM
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
                )
                putExtra(EXTRA_EMERGENCY_ALARM, true)
                putExtra(EXTRA_ALARM_BUNDLE, payloadBundle)
            }

            val contentPendingIntent = PendingIntent.getActivity(
                context,
                notifId,
                alarmIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val fullScreenPendingIntent = PendingIntent.getActivity(
                context,
                notifId + 50,
                alarmIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

            val tiltLabel = payloadBundle.getString("tilt_label") ?: "-"
            val moistLabel = payloadBundle.getString("moist_label") ?: "-"
            val prefix = if (previousStatus != null) {
                "Node-01 berubah dari $previousStatus ke $status"
            } else {
                "Node-01 dalam kondisi $status"
            }
            val guidance = if (isDanger) {
                "Segera jauhi area lereng!"
            } else {
                "Pantau lereng dan siap evakuasi."
            }
            val body = "$prefix (kemiringan $tiltLabel, kelembapan $moistLabel). $guidance"
            val title = "TERRA · Status $status"

            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            manager?.cancel(supersededId)

            // Suara mentah per status. Pada Android O+ suara diambil dari channel;
            // setSound tetap dipasang untuk perangkat Android 7 ke bawah.
            val soundUri = Uri.parse(
                "android.resource://${context.packageName}/" +
                    if (isDanger) R.raw.alert_bahaya else R.raw.alert_waspada,
            )

            val builder = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(
                    if (isDanger) {
                        NotificationCompat.CATEGORY_ALARM
                    } else {
                        NotificationCompat.CATEGORY_STATUS
                    },
                )
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setColor(
                    if (isDanger) Color.parseColor("#E11D48") else Color.parseColor("#D97706"),
                )
                .setAutoCancel(!isDanger)
                .setOngoing(isDanger)
                .setOnlyAlertOnce(false)
                .setContentIntent(contentPendingIntent)
                .setVibrate(
                    if (isDanger) longArrayOf(0L, 400L, 160L, 400L, 160L, 500L)
                    else longArrayOf(0L, 220L, 140L, 220L),
                )
                .setSound(soundUri)

            if (isDanger) {
                builder.setFullScreenIntent(fullScreenPendingIntent, true)
                builder.addAction(0, "Buka Peringatan", contentPendingIntent)
            }

            val notification = builder.build()
            if (isDanger) {
                // BAHAYA: ulangi bunyi selama notifikasi ongoing masih aktif.
                notification.flags = notification.flags or Notification.FLAG_INSISTENT
            }
            manager?.notify(notifId, notification)

            if (isDanger && launchUi) {
                acquireBriefWakeLock(context)
                val canOverlay =
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                        Settings.canDrawOverlays(context)
                val powerManager =
                    context.getSystemService(Context.POWER_SERVICE) as? PowerManager
                val keyguardManager =
                    context.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
                val screenInteractive = powerManager?.isInteractive ?: true
                val isLocked = keyguardManager?.isKeyguardLocked ?: false

                // Saat pengguna memakai app lain, tampilkan kartu darurat di atas layar aktif.
                if (canOverlay && screenInteractive && !isLocked) {
                    val vibration = payloadBundle.getDouble("vibration_delta", Double.NaN)
                    val vibLabel = formatVibration(vibration)
                    val metaLabel = if (previousStatus != null) {
                        "Node-01 · $previousStatus -> BAHAYA · LED Merah"
                    } else {
                        "Node-01 · Status BAHAYA · LED Merah"
                    }
                    val shown = TerraEmergencyOverlay.show(
                        context = context,
                        title = "Status BAHAYA",
                        directive = "Segera jauhi area lereng dan pastikan warga menjauh dari zona rawan.",
                        tiltLabel = payloadBundle.getString("tilt_label") ?: "-",
                        moistureLabel = payloadBundle.getString("moist_label") ?: "-",
                        vibrationLabel = vibLabel,
                        metaLabel = metaLabel,
                        isSimulation = false,
                        openTerraIntent = alarmIntent,
                    )
                    if (!shown) {
                        runCatching { context.startActivity(alarmIntent) }
                            .onFailure { err -> Log.w(TAG, "Tidak bisa langsung launch MainActivity dari latar: ${err.message}") }
                    }
                } else if (!screenInteractive || isLocked) {
                    TerraEmergencyOverlay.dismiss(context)
                    runCatching { context.startActivity(alarmIntent) }
                        .onFailure { err -> Log.w(TAG, "Tidak bisa langsung launch MainActivity dari latar: ${err.message}") }
                }
            }
        }

        private fun acquireBriefWakeLock(context: Context) {
            val powerManager =
                context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            runCatching {
                val cpuLock = powerManager.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK,
                    "terra:EmergencyCpuWakeLock",
                )
                cpuLock.acquire(3000L)
            }
            if (!powerManager.isInteractive) {
                runCatching {
                    @Suppress("DEPRECATION")
                    val screenLock = powerManager.newWakeLock(
                        PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
                        "terra:EmergencyScreenWakeLock",
                    )
                    screenLock.acquire(3000L)
                }
            }
        }

        private fun bundleToJson(bundle: Bundle): String {
            val json = JSONObject()
            for (key in ALERT_STRING_KEYS) {
                if (bundle.containsKey(key)) {
                    json.put(key, bundle.getString(key))
                }
            }
            for (key in ALERT_DOUBLE_KEYS) {
                if (bundle.containsKey(key)) {
                    json.put(key, bundle.getDouble(key))
                }
            }
            for (key in ALERT_INT_KEYS) {
                if (bundle.containsKey(key)) {
                    json.put(key, bundle.getInt(key))
                }
            }
            for (key in ALERT_LONG_KEYS) {
                if (bundle.containsKey(key)) {
                    json.put(key, bundle.getLong(key))
                }
            }
            return json.toString()
        }

        private fun jsonToBundle(raw: String?): Bundle? {
            if (raw.isNullOrBlank()) {
                return null
            }
            val json = runCatching { JSONObject(raw) }.getOrNull() ?: return null
            val bundle = Bundle()
            for (key in ALERT_STRING_KEYS) {
                if (json.has(key) && !json.isNull(key)) {
                    bundle.putString(key, json.optString(key))
                }
            }
            for (key in ALERT_DOUBLE_KEYS) {
                if (json.has(key)) {
                    bundle.putDouble(key, json.optDouble(key))
                }
            }
            for (key in ALERT_INT_KEYS) {
                if (json.has(key)) {
                    bundle.putInt(key, json.optInt(key))
                }
            }
            for (key in ALERT_LONG_KEYS) {
                if (json.has(key)) {
                    bundle.putLong(key, json.optLong(key))
                }
            }
            return bundle
        }

        fun ensureFirebaseApp(context: Context): FirebaseApp? {
            return runCatching {
                FirebaseApp.getApps(context).firstOrNull() ?: FirebaseApp.initializeApp(context)
            }.getOrNull()
        }

        fun ensureNotificationChannels(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                return
            }
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return

            if (manager.getNotificationChannel(CHANNEL_MONITOR_ID) == null) {
                val monitorChannel = NotificationChannel(
                    CHANNEL_MONITOR_ID,
                    "Pemantauan Latar Belakang TERRA",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description =
                        "Notifikasi senyap selama layanan memantau Firebase RTDB di latar belakang."
                    setShowBadge(false)
                    enableVibration(false)
                    setSound(null, null)
                }
                manager.createNotificationChannel(monitorChannel)
            }

            val waspadaSoundUri = Uri.parse(
                "android.resource://${context.packageName}/${R.raw.alert_waspada}",
            )
            if (manager.getNotificationChannel(CHANNEL_WASPADA_ID) == null) {
                val waspadaAttributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                val waspadaChannel = NotificationChannel(
                    CHANNEL_WASPADA_ID,
                    "Peringatan WASPADA TERRA",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description =
                        "Bunyi peringatan sekali saat status lereng menjadi WASPADA."
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    enableLights(true)
                    lightColor = Color.parseColor("#D97706")
                    enableVibration(true)
                    vibrationPattern = longArrayOf(0L, 220L, 140L, 220L)
                    setSound(waspadaSoundUri, waspadaAttributes)
                }
                manager.createNotificationChannel(waspadaChannel)
            }

            val bahayaSoundUri = Uri.parse(
                "android.resource://${context.packageName}/${R.raw.alert_bahaya}",
            )
            if (manager.getNotificationChannel(CHANNEL_BAHAYA_ID) == null) {
                val bahayaAttributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                val bahayaChannel = NotificationChannel(
                    CHANNEL_BAHAYA_ID,
                    "Alarm BAHAYA TERRA",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description =
                        "Alarm prioritas tinggi dan berulang saat status lereng menjadi BAHAYA."
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    enableLights(true)
                    lightColor = Color.parseColor("#E11D48")
                    enableVibration(true)
                    vibrationPattern = longArrayOf(0L, 400L, 160L, 400L, 160L, 500L)
                    setSound(bahayaSoundUri, bahayaAttributes)
                    setBypassDnd(true)
                }
                manager.createNotificationChannel(bahayaChannel)
            }

            // Hapus channel versi lama agar pengaturan suara lama tidak tersisa.
            runCatching { manager.deleteNotificationChannel(LEGACY_CHANNEL_ALARM_ID) }
            runCatching { manager.deleteNotificationChannel(LEGACY_CHANNEL_STATUS_ID) }
        }
    }
}
