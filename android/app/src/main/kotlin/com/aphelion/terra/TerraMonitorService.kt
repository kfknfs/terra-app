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
import android.os.Handler
import android.os.IBinder
import android.os.Looper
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
 * Tech Spec tetap berlaku konsisten di sisi Flutter maupun native Android.
 */
class TerraMonitorService : Service() {

    private var database: FirebaseDatabase? = null
    private var realtimeRef: DatabaseReference? = null
    private var offsetRef: DatabaseReference? = null
    private var connectedRef: DatabaseReference? = null
    private var realtimeListener: ValueEventListener? = null
    private var offsetListener: ValueEventListener? = null
    private var connectedListener: ValueEventListener? = null

    @Volatile
    private var serverTimeOffsetMs: Long = 0L

    @Volatile
    private var hasServerTimeOffset: Boolean = false

    @Volatile
    private var isFirebaseConnected: Boolean = false

    @Volatile
    private var connectedAtElapsedMs: Long = 0L

    @Volatile
    private var latestSnapshot: DataSnapshot? = null

    @Volatile
    private var hasDeliveredActiveDangerInSession: Boolean = false

    @Volatile
    private var hasDeliveredActiveWarningInSession: Boolean = false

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
        explicitStop = false
        ensureNotificationChannels(this)
        startForegroundSafely("Menjaga pemantauan Node-01 tetap aktif.")

        if (!isMonitorEnabled(this)) {
            Log.i(TAG, "Pemantauan latar dimatikan pengguna, menghentikan service.")
            explicitStop = true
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
            explicitStop = true
            stopSelf()
            return START_NOT_STICKY
        }

        isRunning = true
        attachFirebaseListeners(app)
        return START_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        scheduleServiceRestartIfNeeded(this, delayMs = 1500L)
    }

    override fun onDestroy() {
        isRunning = false
        detachFirebaseListeners()
        // Jangan batalkan simulasi uji yang dijadwalkan AlarmManager saat task diswipe,
        // tetapi tetap bersihkan overlay bila layanan dihentikan secara eksplisit.
        if (explicitStop) {
            TerraEmergencyOverlay.dismiss(this)
            TerraEmergencyActivity.finishIfShowing()
        } else {
            scheduleServiceRestartIfNeeded(this, delayMs = 2500L)
        }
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

        val connRef = db.getReference(".info/connected")
        val connListener = object : ValueEventListener {
            override fun onDataChange(snapshot: DataSnapshot) {
                val connected = snapshot.getValue(Boolean::class.java) == true
                isFirebaseConnected = connected
                if (connected) {
                    connectedAtElapsedMs = SystemClock.elapsedRealtime()
                    latestSnapshot?.let { handleRealtimeSnapshot(it) }
                } else {
                    connectedAtElapsedMs = 0L
                    hasServerTimeOffset = false
                    updateOngoingNotification("Node-01 · Menyambungkan ulang Firebase")
                }
            }

            override fun onCancelled(error: DatabaseError) {
                Log.w(TAG, "Gagal membaca .info/connected: ${error.message}")
            }
        }
        connRef.addValueEventListener(connListener)
        connectedRef = connRef
        connectedListener = connListener

        val offRef = db.getReference(".info/serverTimeOffset")
        val offListener = object : ValueEventListener {
            override fun onDataChange(snapshot: DataSnapshot) {
                val raw = snapshot.value
                if (raw is Number) {
                    serverTimeOffsetMs = raw.toLong()
                    if (isFirebaseConnected) {
                        hasServerTimeOffset = true
                        latestSnapshot?.let { handleRealtimeSnapshot(it) }
                    }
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
                latestSnapshot = snapshot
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
        val connRef = connectedRef
        val connListener = connectedListener
        if (connRef != null && connListener != null) {
            connRef.removeEventListener(connListener)
        }
        realtimeRef = null
        realtimeListener = null
        offsetRef = null
        offsetListener = null
        connectedRef = null
        connectedListener = null
        latestSnapshot = null
        isFirebaseConnected = false
        connectedAtElapsedMs = 0L
        hasServerTimeOffset = false
        database = null
    }

    private fun handleRealtimeSnapshot(snapshot: DataSnapshot) {
        // Hindari memicu alarm dari cache disk lama sebelum soket RTDB tersambung.
        if (!isFirebaseConnected) {
            updateOngoingNotification("Node-01 · Menyambungkan ke Firebase")
            return
        }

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
        if (timestampMs <= 0L) {
            updateOngoingNotification("Node-01 · Menunggu waktu sensor")
            return
        }
        if (ageMs > DATA_STALE_AFTER_MS) {
            // Bila offset waktu server belum tiba, tunggu singkat agar listener
            // serverTimeOffset menyelaraskan jam perangkat lalu mengevaluasi ulang.
            val offsetSettled = hasServerTimeOffset ||
                (connectedAtElapsedMs > 0L &&
                    SystemClock.elapsedRealtime() - connectedAtElapsedMs >= 2000L)
            if (!offsetSettled) {
                updateOngoingNotification("Node-01 · Menyelaraskan waktu server")
                return
            }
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
        val airTemp = (snapshot.child("air_temp").value as? Number)?.toDouble()
        val airHumidity = (snapshot.child("air_humidity").value as? Number)?.toDouble()
        val gpsLat = (snapshot.child("gps_lat").value as? Number)?.toDouble()
            ?: (snapshot.child("lat").value as? Number)?.toDouble()
        val gpsLng = (snapshot.child("gps_lng").value as? Number)?.toDouble()
            ?: (snapshot.child("lng").value as? Number)?.toDouble()
            ?: (snapshot.child("lon").value as? Number)?.toDouble()
        val gpsSats = (snapshot.child("gps_sats").value as? Number)?.toInt()
            ?: (snapshot.child("satellites").value as? Number)?.toInt()
        val ledBlue = (snapshot.child("led_blue").value as? Number)?.toInt()
        val ledYellow = (snapshot.child("led_yellow").value as? Number)?.toInt()
        val ledRed = (snapshot.child("led_red").value as? Number)?.toInt()
        val buzzerActive = (snapshot.child("buzzer_active").value as? Number)?.toInt()

        val effectiveTilt = computeEffectiveTilt(roll, pitch)
        val tiltLabel = if (effectiveTilt != null) "${numberFormat.format(effectiveTilt)}°" else "-"
        val moistLabel = if (moisture != null) "${numberFormat.format(moisture)}%" else "-"
        updateOngoingNotification("Node-01 · $status ($tiltLabel, kadar air $moistLabel)")

        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val previousStatus = prefs.getString(KEY_LAST_LIVE_STATUS, null)
        prefs.edit().putString(KEY_LAST_LIVE_STATUS, status).apply()

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        if (status == "AMAN") {
            hasDeliveredActiveDangerInSession = false
            hasDeliveredActiveWarningInSession = false
            prefs.edit()
                .remove(KEY_LAST_ALERT_PAYLOAD)
                .putBoolean(KEY_BAHAYA_ACKNOWLEDGED, false)
                .putBoolean(KEY_WASPADA_ACKNOWLEDGED, false)
                .apply()
            TerraEmergencyOverlay.dismiss(this)
            TerraEmergencyActivity.finishIfShowing()
            manager?.cancel(WASPADA_NOTIF_ID)
            manager?.cancel(BAHAYA_NOTIF_ID)
            return
        }

        if (status == "WASPADA") {
            hasDeliveredActiveDangerInSession = false
            prefs.edit().putBoolean(KEY_BAHAYA_ACKNOWLEDGED, false).apply()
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
            airTemp = airTemp,
            airHumidity = airHumidity,
            gpsLat = gpsLat,
            gpsLng = gpsLng,
            gpsSats = gpsSats,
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

        // Saat aplikasi berada di depan (foreground), MainShell & StatusAlertCoordinator
        // Flutter menangani pop-up dan audio in-app.
        if (isAppForeground) {
            return
        }

        val isDangerAcknowledged = prefs.getBoolean(KEY_BAHAYA_ACKNOWLEDGED, false)
        val isWarningAcknowledged = prefs.getBoolean(KEY_WASPADA_ACKNOWLEDGED, false)
        if (previousStatus == status) {
            val vibLabel = formatVibrationLabel(vibDelta)
            val metaLabel = if (status == "BAHAYA") {
                "Node-01 · LED Merah · Buzzer Aktif"
            } else {
                "Node-01 · LED Kuning · Buzzer Beep"
            }
            if (TerraEmergencyOverlay.isShowing || TerraEmergencyActivity.isShowing) {
                TerraEmergencyOverlay.updateIfShowing(
                    tiltLabel = tiltLabel,
                    moistureLabel = moistLabel,
                    vibrationLabel = vibLabel,
                    metaLabel = metaLabel,
                )
                TerraEmergencyActivity.updateIfShowing(
                    tiltLabel = tiltLabel,
                    moistureLabel = moistLabel,
                    vibrationLabel = vibLabel,
                    metaLabel = metaLabel,
                )
                return
            }
            // Bila service baru hidup ulang setelah swipe-kill/reboot dan peringatan
            // aktif belum ditanggapi pengguna, tampilkan pop-up layar penuh.
            if (status == "BAHAYA" && !isDangerAcknowledged && !hasDeliveredActiveDangerInSession) {
                hasDeliveredActiveDangerInSession = true
                postStatusAlert(
                    context = this,
                    status = status,
                    previousStatus = null,
                    payloadBundle = payloadBundle,
                    launchUi = true,
                    isSimulation = false,
                )
            } else if (status == "WASPADA" && !isWarningAcknowledged && !hasDeliveredActiveWarningInSession) {
                hasDeliveredActiveWarningInSession = true
                postStatusAlert(
                    context = this,
                    status = status,
                    previousStatus = null,
                    payloadBundle = payloadBundle,
                    launchUi = true,
                    isSimulation = false,
                )
            }
            return
        }

        if (status == "BAHAYA") {
            prefs.edit().putBoolean(KEY_BAHAYA_ACKNOWLEDGED, false).apply()
            hasDeliveredActiveDangerInSession = true
        } else if (status == "WASPADA") {
            prefs.edit().putBoolean(KEY_WASPADA_ACKNOWLEDGED, false).apply()
            hasDeliveredActiveWarningInSession = true
        }

        postStatusAlert(
            context = this,
            status = status,
            previousStatus = previousStatus,
            payloadBundle = payloadBundle,
            launchUi = true,
            isSimulation = false,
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
        airTemp: Double?,
        airHumidity: Double?,
        gpsLat: Double?,
        gpsLng: Double?,
        gpsSats: Int?,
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
            if (airTemp != null) putDouble("air_temp", airTemp)
            if (airHumidity != null) putDouble("air_humidity", airHumidity)
            if (gpsLat != null) putDouble("gps_lat", gpsLat)
            if (gpsLng != null) putDouble("gps_lng", gpsLng)
            if (gpsSats != null) putInt("gps_sats", gpsSats)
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
        private val mainHandler = Handler(Looper.getMainLooper())
        private val testTriggerLock = Any()

        /** Format getaran untuk kartu overlay & layar darurat, aman dipakai lintas thread. */
        fun formatVibrationLabel(value: Double?): String {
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
        const val KEY_BAHAYA_ACKNOWLEDGED = "bahaya_acknowledged"
        const val KEY_WASPADA_ACKNOWLEDGED = "waspada_acknowledged"
        private const val KEY_MIUI_AUTOSTART_CONFIRMED = "miui_autostart_confirmed"
        private const val KEY_MIUI_POPUP_CONFIRMED = "miui_popup_confirmed"
        private const val KEY_PENDING_TEST_TOKEN = "pending_test_alarm_token"
        private const val KEY_PENDING_TEST_STATUS = "pending_test_alarm_status"

        const val CHANNEL_MONITOR_ID = "terra_monitor_service_v1"
        const val CHANNEL_WASPADA_ID = "terra_alert_waspada_v2"
        const val CHANNEL_BAHAYA_ID = "terra_alert_bahaya_v2"
        private const val LEGACY_CHANNEL_ALARM_ID = "terra_emergency_alarm_v2"
        private const val LEGACY_CHANNEL_STATUS_ID = "terra_status_alerts"

        const val ONGOING_NOTIF_ID = 9001
        const val WASPADA_NOTIF_ID = 1001
        const val BAHAYA_NOTIF_ID = 1002
        private const val RESTART_REQUEST_CODE = 9091
        private const val TEST_ALARM_REQUEST_CODE = 9092

        const val ACTION_RESTART_MONITOR = "com.aphelion.terra.ACTION_RESTART_MONITOR"
        const val ACTION_TEST_EMERGENCY_ALARM = "com.aphelion.terra.ACTION_TEST_EMERGENCY_ALARM"
        const val ACTION_EMERGENCY_ALARM = "com.aphelion.terra.ACTION_EMERGENCY_ALARM"
        const val EXTRA_EMERGENCY_ALARM = "terra_emergency_alarm"
        const val EXTRA_ALARM_BUNDLE = "terra_alarm_bundle"
        const val EXTRA_TEST_TOKEN = "terra_test_token"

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
            "air_temp",
            "air_humidity",
            "gps_lat",
            "gps_lng",
        )
        private val ALERT_INT_KEYS = arrayOf(
            "soil_raw_adc",
            "gps_sats",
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

        @Volatile
        private var explicitStop: Boolean = false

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

        fun isMiuiAutostartConfirmed(context: Context): Boolean {
            return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_MIUI_AUTOSTART_CONFIRMED, false)
        }

        fun setMiuiAutostartConfirmed(context: Context, confirmed: Boolean) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_MIUI_AUTOSTART_CONFIRMED, confirmed)
                .apply()
        }

        fun isMiuiPopupConfirmed(context: Context): Boolean {
            return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getBoolean(KEY_MIUI_POPUP_CONFIRMED, false)
        }

        fun setMiuiPopupConfirmed(context: Context, confirmed: Boolean) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_MIUI_POPUP_CONFIRMED, confirmed)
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
            explicitStop = false
            val serviceIntent = Intent(context, TerraMonitorService::class.java)
            return runCatching {
                ContextCompat.startForegroundService(context, serviceIntent)
                true
            }.onFailure { err ->
                Log.w(TAG, "Gagal memulai TerraMonitorService di latar: ${err.message}")
            }.getOrDefault(false)
        }

        fun clearLastStatus(context: Context) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .remove(KEY_LAST_LIVE_STATUS)
                .remove(KEY_LAST_ALERT_PAYLOAD)
                .putBoolean(KEY_BAHAYA_ACKNOWLEDGED, false)
                .putBoolean(KEY_WASPADA_ACKNOWLEDGED, false)
                .apply()
        }

        fun stopService(context: Context, clearStatus: Boolean = false) {
            explicitStop = true
            if (clearStatus) {
                clearLastStatus(context)
            }
            cancelScheduledRestart(context)
            context.stopService(Intent(context, TerraMonitorService::class.java))
        }

        /** Menandai kondisi BAHAYA aktif sudah ditanggapi pengguna ("Saya Mengerti"). */
        fun acknowledgeActiveDanger(context: Context) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_BAHAYA_ACKNOWLEDGED, true)
                .apply()
            cancelStatusAlerts(context)
            TerraEmergencyOverlay.dismiss(context)
            TerraEmergencyActivity.finishIfShowing()
        }

        /** Menandai kondisi WASPADA aktif sudah ditanggapi (eskalasi BAHAYA tetap aktif). */
        fun acknowledgeActiveWarning(context: Context) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putBoolean(KEY_WASPADA_ACKNOWLEDGED, true)
                .apply()
            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            manager?.cancel(WASPADA_NOTIF_ID)
            if (!TerraEmergencyOverlay.activeIsDanger) {
                TerraEmergencyOverlay.dismiss(context)
            }
            TerraEmergencyActivity.finishIfShowing()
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
         * Menjadwalkan simulasi pop-up penuh (BAHAYA atau WASPADA) via AlarmManager +
         * fallback timer sehingga tetap muncul meski aplikasi disapu dari Recent Apps.
         */
        fun scheduleTestEmergencyAlarm(
            context: Context,
            delaySeconds: Int,
            status: String = "BAHAYA",
        ) {
            val appContext = context.applicationContext
            val clampedSec = delaySeconds.coerceIn(1, 30)
            val delayMs = clampedSec * 1000L
            val token = System.currentTimeMillis()
            val normalizedStatus =
                if (status.trim().uppercase(Locale.ROOT) == "WASPADA") "WASPADA" else "BAHAYA"

            appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putLong(KEY_PENDING_TEST_TOKEN, token)
                .putString(KEY_PENDING_TEST_STATUS, normalizedStatus)
                .apply()

            val alarmIntent = Intent(appContext, TerraMonitorRestartReceiver::class.java).apply {
                action = ACTION_TEST_EMERGENCY_ALARM
                putExtra(EXTRA_TEST_TOKEN, token)
            }
            val pendingIntent = PendingIntent.getBroadcast(
                appContext,
                TEST_ALARM_REQUEST_CODE,
                alarmIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val alarmManager = appContext.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            val triggerAt = SystemClock.elapsedRealtime() + delayMs
            if (alarmManager != null) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.ELAPSED_REALTIME_WAKEUP,
                        triggerAt,
                        pendingIntent,
                    )
                } else {
                    alarmManager.set(
                        AlarmManager.ELAPSED_REALTIME_WAKEUP,
                        triggerAt,
                        pendingIntent,
                    )
                }
            }

            // Cadangan in-process agar tembakan tepat 5,0 detik bila proses masih hidup.
            mainHandler.postDelayed(
                { triggerScheduledTestAlarm(appContext, token) },
                delayMs,
            )
        }

        /** Memicu simulasi uji alarm penuh tepat satu kali untuk [token] terjadwal. */
        fun triggerScheduledTestAlarm(context: Context, token: Long) {
            val appContext = context.applicationContext
            val targetStatus: String
            synchronized(testTriggerLock) {
                val prefs = appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val expected = prefs.getLong(KEY_PENDING_TEST_TOKEN, -1L)
                if (token > 0L && expected != token) {
                    return
                }
                if (expected <= 0L) {
                    return
                }
                targetStatus = prefs.getString(KEY_PENDING_TEST_STATUS, "BAHAYA") ?: "BAHAYA"
                prefs.edit()
                    .remove(KEY_PENDING_TEST_TOKEN)
                    .remove(KEY_PENDING_TEST_STATUS)
                    .apply()
            }

            ensureNotificationChannels(appContext)
            val nowMs = System.currentTimeMillis()
            val isDanger = targetStatus == "BAHAYA"
            val simBundle = Bundle().apply {
                putString("status", if (isDanger) "BAHAYA" else "WASPADA")
                putString("previous_status", if (isDanger) "WASPADA" else "AMAN")
                putString("tilt_label", if (isDanger) "16,8°" else "8,4°")
                putString("moist_label", if (isDanger) "84,2%" else "64,5%")
                putDouble("roll", if (isDanger) 16.8 else 8.4)
                putDouble("pitch", if (isDanger) -4.2 else -2.1)
                putDouble("moisture", if (isDanger) 84.2 else 64.5)
                putDouble("vibration_delta", if (isDanger) 0.42 else 0.16)
                putInt("led_yellow", if (isDanger) 0 else 1)
                putInt("led_red", if (isDanger) 1 else 0)
                putInt("buzzer_active", 1)
                putLong("timestamp", nowMs)
                putLong("triggered_at_ms", nowMs)
            }
            postStatusAlert(
                context = appContext,
                status = if (isDanger) "BAHAYA" else "WASPADA",
                previousStatus = if (isDanger) "WASPADA" else "AMAN",
                payloadBundle = simBundle,
                launchUi = true,
                isSimulation = true,
            )
        }

        /**
         * Menjadwalkan hidup ulang service lewat `setAndAllowWhileIdle` apabila OEM
         * (seperti MIUI) membunuh proses saat pengguna menyapu Recent Apps.
         */
        fun scheduleServiceRestartIfNeeded(context: Context, delayMs: Long) {
            if (explicitStop || !isMonitorEnabled(context)) {
                return
            }
            val app = ensureFirebaseApp(context) ?: return
            val user = runCatching { FirebaseAuth.getInstance(app).currentUser }.getOrNull()
            if (user == null) {
                return
            }
            val restartIntent = Intent(context, TerraMonitorRestartReceiver::class.java).apply {
                action = ACTION_RESTART_MONITOR
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                RESTART_REQUEST_CODE,
                restartIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return
            val triggerAt = SystemClock.elapsedRealtime() + delayMs
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.ELAPSED_REALTIME_WAKEUP,
                    triggerAt,
                    pendingIntent,
                )
            } else {
                alarmManager.set(
                    AlarmManager.ELAPSED_REALTIME_WAKEUP,
                    triggerAt,
                    pendingIntent,
                )
            }
        }

        private fun cancelScheduledRestart(context: Context) {
            val restartIntent = Intent(context, TerraMonitorRestartReceiver::class.java).apply {
                action = ACTION_RESTART_MONITOR
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                RESTART_REQUEST_CODE,
                restartIntent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            ) ?: return
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            alarmManager?.cancel(pendingIntent)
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
                isSimulation = false,
            )
            return true
        }

        /**
         * Mengganti notifikasi BAHAYA menjadi senyap tanpa `FLAG_INSISTENT` segera
         * setelah [TerraEmergencyActivity] tampil penuh, sehingga sirene tunggal
         * hanya berasal dari layar darurat tanpa suara ganda.
         */
        fun silenceActiveDangerNotification(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val payloadBundle =
                jsonToBundle(prefs.getString(KEY_LAST_ALERT_PAYLOAD, null)) ?: return
            if (payloadBundle.getString("status") != "BAHAYA") {
                return
            }
            notifyDangerStatus(
                context = context,
                previousStatus = payloadBundle.getString("previous_status"),
                payloadBundle = payloadBundle,
                silent = true,
                attachFullScreenIntent = false,
                isSimulation = false,
            )
        }

        fun silenceActiveWarningNotification(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val payloadBundle =
                jsonToBundle(prefs.getString(KEY_LAST_ALERT_PAYLOAD, null)) ?: return
            if (payloadBundle.getString("status") != "WASPADA") {
                return
            }
            notifyWaspadaStatus(
                context = context,
                previousStatus = payloadBundle.getString("previous_status"),
                payloadBundle = payloadBundle,
                silent = true,
                attachFullScreenIntent = false,
                isSimulation = false,
            )
        }

        private fun postStatusAlert(
            context: Context,
            status: String,
            previousStatus: String?,
            payloadBundle: Bundle,
            launchUi: Boolean,
            isSimulation: Boolean,
        ) {
            val isDanger = status == "BAHAYA"

            if (!launchUi) {
                if (isDanger) {
                    notifyDangerStatus(
                        context = context,
                        previousStatus = previousStatus,
                        payloadBundle = payloadBundle,
                        silent = false,
                        attachFullScreenIntent = false,
                        isSimulation = isSimulation,
                    )
                } else {
                    notifyWaspadaStatus(
                        context = context,
                        previousStatus = previousStatus,
                        payloadBundle = payloadBundle,
                        silent = false,
                        attachFullScreenIntent = false,
                        isSimulation = isSimulation,
                    )
                }
                return
            }

            acquireBriefWakeLock(context)
            val canOverlay = TerraEmergencyOverlay.canDrawOverlays(context)
            val powerManager =
                context.getSystemService(Context.POWER_SERVICE) as? PowerManager
            val keyguardManager =
                context.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
            val screenInteractive = powerManager?.isInteractive ?: true
            val isLocked = keyguardManager?.isKeyguardLocked ?: false

            val tiltLabel = payloadBundle.getString("tilt_label") ?: "-"
            val moistLabel = payloadBundle.getString("moist_label") ?: "-"
            val vibration = payloadBundle.getDouble("vibration_delta", Double.NaN)
            val vibLabel = formatVibrationLabel(vibration)
            val title = when {
                isSimulation && isDanger -> "Uji Pop-Up BAHAYA"
                isSimulation -> "Uji Pop-Up WASPADA"
                isDanger -> "Status BAHAYA"
                else -> "Status WASPADA"
            }
            val directive = when {
                isSimulation && isDanger ->
                    "Simulasi layar penuh BAHAYA berhasil tampil di atas aplikasi lain. " +
                        "Kondisi nyata juga membunyikan sirene darurat dan LED Merah."
                isSimulation ->
                    "Simulasi layar penuh WASPADA berhasil tampil di atas aplikasi lain. " +
                        "Kondisi nyata juga memicu bunyi peringatan dan LED Kuning."
                isDanger ->
                    "Segera jauhi area lereng dan pastikan warga menjauh dari zona rawan."
                else ->
                    "Terdeteksi tanda perubahan pada lereng Node-01. Pantau kondisi dan bersiap evakuasi."
            }
            val metaLabel = if (isSimulation) {
                if (isDanger) "Node-01 · Simulasi uji BAHAYA" else "Node-01 · Simulasi uji WASPADA"
            } else {
                val statusTag = if (isDanger) "BAHAYA · LED Merah" else "WASPADA · LED Kuning"
                if (previousStatus != null) {
                    "Node-01 · $previousStatus -> $statusTag"
                } else {
                    "Node-01 · Status $statusTag"
                }
            }
            val openTerraIntent = buildOpenTerraIntent(context, payloadBundle, isSimulation)

            // Saat layar menyala & tidak terkunci serta izin overlay aktif:
            // tampilkan overlay layar penuh (BAHAYA merah / WASPADA amber) di atas app lain,
            // dengan notifikasi bilah status senyap agar audio tunggal tidak menggema.
            if (canOverlay && screenInteractive && !isLocked) {
                if (isDanger) {
                    notifyDangerStatus(
                        context = context,
                        previousStatus = previousStatus,
                        payloadBundle = payloadBundle,
                        silent = true,
                        attachFullScreenIntent = false,
                        isSimulation = isSimulation,
                    )
                } else {
                    notifyWaspadaStatus(
                        context = context,
                        previousStatus = previousStatus,
                        payloadBundle = payloadBundle,
                        silent = true,
                        attachFullScreenIntent = false,
                        isSimulation = isSimulation,
                    )
                }
                TerraEmergencyOverlay.show(
                    context = context,
                    title = title,
                    directive = directive,
                    tiltLabel = tiltLabel,
                    moistureLabel = moistLabel,
                    vibrationLabel = vibLabel,
                    metaLabel = metaLabel,
                    isDanger = isDanger,
                    isSimulation = isSimulation,
                    openTerraIntent = openTerraIntent,
                    onAttachFailed = {
                        dispatchFullScreenEmergencyActivity(
                            context = context,
                            isDanger = isDanger,
                            previousStatus = previousStatus,
                            payloadBundle = payloadBundle,
                            title = title,
                            directive = directive,
                            tiltLabel = tiltLabel,
                            moistLabel = moistLabel,
                            vibLabel = vibLabel,
                            metaLabel = metaLabel,
                            isSimulation = isSimulation,
                        )
                    },
                )
                return
            }

            // Saat layar mati/terkunci atau izin overlay belum aktif:
            // bangunkan layar lewat Notification Full-Screen Intent ke TerraEmergencyActivity.
            TerraEmergencyOverlay.dismiss(context)
            dispatchFullScreenEmergencyActivity(
                context = context,
                isDanger = isDanger,
                previousStatus = previousStatus,
                payloadBundle = payloadBundle,
                title = title,
                directive = directive,
                tiltLabel = tiltLabel,
                moistLabel = moistLabel,
                vibLabel = vibLabel,
                metaLabel = metaLabel,
                isSimulation = isSimulation,
            )
        }

        private fun dispatchFullScreenEmergencyActivity(
            context: Context,
            isDanger: Boolean,
            previousStatus: String?,
            payloadBundle: Bundle,
            title: String,
            directive: String,
            tiltLabel: String,
            moistLabel: String,
            vibLabel: String,
            metaLabel: String,
            isSimulation: Boolean,
        ) {
            val emergencyActivityIntent = TerraEmergencyActivity.buildIntent(
                context = context,
                title = title,
                directive = directive,
                tiltLabel = tiltLabel,
                moistureLabel = moistLabel,
                vibrationLabel = vibLabel,
                metaLabel = metaLabel,
                isDanger = isDanger,
                isSimulation = isSimulation,
                payloadBundle = payloadBundle,
            )
            if (isDanger) {
                notifyDangerStatus(
                    context = context,
                    previousStatus = previousStatus,
                    payloadBundle = payloadBundle,
                    silent = false,
                    attachFullScreenIntent = true,
                    isSimulation = isSimulation,
                    customFullScreenIntent = emergencyActivityIntent,
                )
            } else {
                notifyWaspadaStatus(
                    context = context,
                    previousStatus = previousStatus,
                    payloadBundle = payloadBundle,
                    silent = false,
                    attachFullScreenIntent = true,
                    isSimulation = isSimulation,
                    customFullScreenIntent = emergencyActivityIntent,
                )
            }
            runCatching { context.startActivity(emergencyActivityIntent) }
                .onFailure { err ->
                    Log.w(TAG, "Full-screen intent diandalkan karena BAL: ${err.message}")
                }
        }

        private fun notifyWaspadaStatus(
            context: Context,
            previousStatus: String?,
            payloadBundle: Bundle,
            silent: Boolean = false,
            attachFullScreenIntent: Boolean = false,
            isSimulation: Boolean = false,
            customFullScreenIntent: Intent? = null,
        ) {
            val openIntent = buildOpenTerraIntent(context, payloadBundle, isSimulation = isSimulation)
            val contentPendingIntent = PendingIntent.getActivity(
                context,
                WASPADA_NOTIF_ID,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val tiltLabel = payloadBundle.getString("tilt_label") ?: "-"
            val moistLabel = payloadBundle.getString("moist_label") ?: "-"
            val title = if (isSimulation) "TERRA · Uji Peringatan WASPADA" else "TERRA · Status WASPADA"
            val body = if (isSimulation) {
                "Simulasi peringatan WASPADA (kemiringan $tiltLabel, kadar air $moistLabel). Ketuk untuk membuka TERRA."
            } else {
                val prefix = if (previousStatus != null) {
                    "Node-01 berubah dari $previousStatus ke WASPADA"
                } else {
                    "Node-01 dalam kondisi WASPADA"
                }
                "$prefix (kemiringan $tiltLabel, kadar air $moistLabel). Pantau lereng dan siap evakuasi."
            }

            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            manager?.cancel(BAHAYA_NOTIF_ID)

            val builder = NotificationCompat.Builder(context, CHANNEL_WASPADA_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setColor(Color.parseColor("#D97706"))
                .setAutoCancel(true)
                .setOngoing(false)
                .setOnlyAlertOnce(silent)
                .setSilent(silent)
                .setContentIntent(contentPendingIntent)
                .addAction(0, "Buka Peringatan", contentPendingIntent)

            if (!silent) {
                val soundUri =
                    Uri.parse("android.resource://${context.packageName}/${R.raw.alert_waspada}")
                builder
                    .setVibrate(longArrayOf(0L, 240L, 140L, 240L))
                    .setSound(soundUri)
            }

            if (attachFullScreenIntent) {
                val fsIntent = customFullScreenIntent ?: TerraEmergencyActivity.buildIntent(
                    context = context,
                    title = if (isSimulation) "Uji Pop-Up WASPADA" else "Status WASPADA",
                    directive = "Terdeteksi tanda perubahan pada lereng Node-01. Pantau kondisi dan bersiap evakuasi.",
                    tiltLabel = tiltLabel,
                    moistureLabel = moistLabel,
                    vibrationLabel = formatVibrationLabel(
                        payloadBundle.getDouble("vibration_delta", Double.NaN),
                    ),
                    metaLabel = "Node-01 · Status WASPADA · LED Kuning",
                    isDanger = false,
                    isSimulation = isSimulation,
                    payloadBundle = payloadBundle,
                )
                val fullScreenPendingIntent = PendingIntent.getActivity(
                    context,
                    WASPADA_NOTIF_ID + 50,
                    fsIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                builder.setFullScreenIntent(fullScreenPendingIntent, true)
            }

            manager?.notify(WASPADA_NOTIF_ID, builder.build())
        }

        private fun notifyDangerStatus(
            context: Context,
            previousStatus: String?,
            payloadBundle: Bundle,
            silent: Boolean,
            attachFullScreenIntent: Boolean,
            isSimulation: Boolean,
            customFullScreenIntent: Intent? = null,
        ) {
            val openIntent = buildOpenTerraIntent(context, payloadBundle, isSimulation)
            val contentPendingIntent = PendingIntent.getActivity(
                context,
                BAHAYA_NOTIF_ID,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val tiltLabel = payloadBundle.getString("tilt_label") ?: "-"
            val moistLabel = payloadBundle.getString("moist_label") ?: "-"
            val title = if (isSimulation) "TERRA · Uji Alarm BAHAYA" else "TERRA · Status BAHAYA"
            val body = if (isSimulation) {
                "Simulasi alarm darurat (kemiringan $tiltLabel, kadar air $moistLabel). Ketuk untuk membuka TERRA."
            } else {
                val prefix = if (previousStatus != null) {
                    "Node-01 berubah dari $previousStatus ke BAHAYA"
                } else {
                    "Node-01 dalam kondisi BAHAYA"
                }
                "$prefix (kemiringan $tiltLabel, kadar air $moistLabel). Segera jauhi area lereng!"
            }

            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            manager?.cancel(WASPADA_NOTIF_ID)

            val builder = NotificationCompat.Builder(context, CHANNEL_BAHAYA_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setColor(Color.parseColor("#E11D48"))
                .setAutoCancel(isSimulation)
                .setOngoing(!isSimulation)
                .setOnlyAlertOnce(silent)
                .setSilent(silent)
                .setContentIntent(contentPendingIntent)
                .addAction(0, "Buka Peringatan", contentPendingIntent)

            if (!silent) {
                val soundUri =
                    Uri.parse("android.resource://${context.packageName}/${R.raw.alert_bahaya}")
                builder
                    .setVibrate(longArrayOf(0L, 400L, 160L, 400L, 160L, 500L))
                    .setSound(soundUri)
            }

            if (attachFullScreenIntent) {
                val fsIntent = customFullScreenIntent ?: TerraEmergencyActivity.buildIntent(
                    context = context,
                    title = if (isSimulation) "Uji Pop-Up BAHAYA" else "Status BAHAYA",
                    directive = if (isSimulation) {
                        "Simulasi layar penuh berhasil tampil."
                    } else {
                        "Segera jauhi area lereng dan pastikan warga menjauh dari zona rawan."
                    },
                    tiltLabel = tiltLabel,
                    moistureLabel = moistLabel,
                    vibrationLabel = formatVibrationLabel(
                        payloadBundle.getDouble("vibration_delta", Double.NaN),
                    ),
                    metaLabel = "Node-01 · Status BAHAYA · LED Merah",
                    isDanger = true,
                    isSimulation = isSimulation,
                    payloadBundle = payloadBundle,
                )
                val fullScreenPendingIntent = PendingIntent.getActivity(
                    context,
                    BAHAYA_NOTIF_ID + 50,
                    fsIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                builder.setFullScreenIntent(fullScreenPendingIntent, true)
            }

            val notification = builder.build()
            if (!silent) {
                // Ulangi bunyi selama notifikasi ongoing aktif apabila UI layar penuh
                // tertahan oleh pembatasan OEM/Android.
                notification.flags = notification.flags or Notification.FLAG_INSISTENT
            }
            manager?.notify(BAHAYA_NOTIF_ID, notification)
        }

        private fun buildOpenTerraIntent(
            context: Context,
            payloadBundle: Bundle,
            isSimulation: Boolean,
        ): Intent {
            return Intent(context, MainActivity::class.java).apply {
                if (isSimulation) {
                    action = Intent.ACTION_MAIN
                    addCategory(Intent.CATEGORY_LAUNCHER)
                } else {
                    action = ACTION_EMERGENCY_ALARM
                    putExtra(EXTRA_EMERGENCY_ALARM, true)
                    putExtra(EXTRA_ALARM_BUNDLE, payloadBundle)
                }
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
                )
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
                cpuLock.acquire(4000L)
            }
            if (!powerManager.isInteractive) {
                runCatching {
                    @Suppress("DEPRECATION")
                    val screenLock = powerManager.newWakeLock(
                        PowerManager.SCREEN_BRIGHT_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP,
                        "terra:EmergencyScreenWakeLock",
                    )
                    screenLock.acquire(4000L)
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
