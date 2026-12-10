package com.aphelion.terra

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.KeyEvent
import android.view.WindowManager
import java.lang.ref.WeakReference

/**
 * Activity peringatan layar penuh native tanpa Flutter Engine agar dapat bangun
 * dalam hitungan milidetik di atas layar terkunci maupun saat aplikasi utama
 * ditutup dari Recent Apps (mendukung BAHAYA merah maupun WASPADA amber).
 */
class TerraEmergencyActivity : Activity() {

    private var uiHolder: TerraEmergencyOverlay.EmergencyViewHolder? = null
    private var isDanger: Boolean = true
    private var isSimulation: Boolean = false
    private var alarmBundle: Bundle? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        configureEmergencyWindow()

        // Pastikan tidak ada overlay WindowManager ganda di atas Activity ini.
        TerraEmergencyOverlay.dismiss(applicationContext, stopFeedback = false)
        activeRef = WeakReference(this)
        isShowing = true

        renderFromIntent(intent)

        // Senyapkan bunyi notifikasi tray agar hanya satu sumber audio aktif.
        if (!isSimulation) {
            if (isDanger) {
                TerraMonitorService.silenceActiveDangerNotification(applicationContext)
            } else {
                TerraMonitorService.silenceActiveWarningNotification(applicationContext)
            }
        }
        TerraEmergencyOverlay.startAlarmFeedback(applicationContext, isDanger = isDanger)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val wasDanger = isDanger
        renderFromIntent(intent)
        if (!isSimulation) {
            if (isDanger) {
                TerraMonitorService.silenceActiveDangerNotification(applicationContext)
            } else {
                TerraMonitorService.silenceActiveWarningNotification(applicationContext)
            }
        }
        if ((!wasDanger && isDanger) || !TerraEmergencyOverlay.isFeedbackPlaying) {
            TerraEmergencyOverlay.startAlarmFeedback(applicationContext, isDanger = isDanger)
        }
    }

    override fun onDestroy() {
        val current = activeRef?.get()
        if (current === this) {
            activeRef = null
            isShowing = false
            if (!TerraEmergencyOverlay.isShowing) {
                TerraEmergencyOverlay.stopAlarmFeedback(applicationContext)
            }
        }
        uiHolder = null
        super.onDestroy()
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_BACK) {
            return true
        }
        return super.onKeyDown(keyCode, event)
    }

    @Suppress("DEPRECATION", "OVERRIDE_DEPRECATION")
    override fun onBackPressed() {
        // Pengguna harus menekan "Buka TERRA" atau "Saya Mengerti".
    }

    private fun configureEmergencyWindow() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD,
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes = window.attributes.apply {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
    }

    private fun renderFromIntent(intent: Intent?) {
        val bundle = intent?.getBundleExtra(TerraMonitorService.EXTRA_ALARM_BUNDLE)
        alarmBundle = bundle
        isDanger = intent?.getBooleanExtra(EXTRA_IS_DANGER, true) ?: true
        isSimulation = intent?.getBooleanExtra(EXTRA_IS_SIMULATION, false) ?: false

        val title = intent?.getStringExtra(EXTRA_TITLE)
            ?: when {
                isSimulation && isDanger -> "Uji Pop-Up BAHAYA"
                isSimulation -> "Uji Pop-Up WASPADA"
                isDanger -> "Status BAHAYA"
                else -> "Status WASPADA"
            }
        val directive = intent?.getStringExtra(EXTRA_DIRECTIVE)
            ?: when {
                isSimulation && isDanger ->
                    "Simulasi layar penuh BAHAYA berhasil tampil di atas aplikasi lain maupun layar kunci."
                isSimulation ->
                    "Simulasi layar penuh WASPADA berhasil tampil di atas aplikasi lain maupun layar kunci."
                isDanger ->
                    "Segera jauhi area lereng dan pastikan warga menjauh dari zona rawan."
                else ->
                    "Terdeteksi tanda perubahan pada lereng Node-01. Pantau kondisi dan bersiap evakuasi."
            }
        val tiltLabel = bundle?.getString("tilt_label")
            ?: intent?.getStringExtra(EXTRA_TILT_LABEL)
            ?: "-"
        val moistLabel = bundle?.getString("moist_label")
            ?: intent?.getStringExtra(EXTRA_MOISTURE_LABEL)
            ?: "-"
        val vibLabel = intent?.getStringExtra(EXTRA_VIBRATION_LABEL)
            ?: bundle?.let {
                if (it.containsKey("vibration_delta")) {
                    TerraMonitorService.formatVibrationLabel(it.getDouble("vibration_delta"))
                } else {
                    "-"
                }
            }
            ?: "-"
        val metaLabel = intent?.getStringExtra(EXTRA_META_LABEL)
            ?: if (isSimulation) {
                if (isDanger) "Node-01 · Simulasi alarm BAHAYA" else "Node-01 · Simulasi peringatan WASPADA"
            } else {
                val prev = bundle?.getString("previous_status")
                val statusLabel = if (isDanger) "BAHAYA · LED Merah" else "WASPADA · LED Kuning"
                if (prev != null) "Node-01 · $prev -> $statusLabel" else "Node-01 · Status $statusLabel"
            }

        val existing = uiHolder
        if (existing != null) {
            existing.bind(
                title = title,
                directive = directive,
                tiltLabel = tiltLabel,
                moistureLabel = moistLabel,
                vibrationLabel = vibLabel,
                metaLabel = metaLabel,
                isDanger = isDanger,
                isSimulation = isSimulation,
            )
            return
        }

        val holder = TerraEmergencyOverlay.buildFullScreenEmergencyView(
            context = this,
            title = title,
            directive = directive,
            tiltLabel = tiltLabel,
            moistureLabel = moistLabel,
            vibrationLabel = vibLabel,
            metaLabel = metaLabel,
            isDanger = isDanger,
            isSimulation = isSimulation,
            onOpenTerra = { handleOpenTerra() },
            onAcknowledge = { handleAcknowledge() },
        )
        uiHolder = holder
        setContentView(holder.rootView)
    }

    private fun handleOpenTerra() {
        TerraEmergencyOverlay.stopAlarmFeedback(applicationContext)
        TerraMonitorService.cancelStatusAlerts(applicationContext)

        val openIntent = Intent(this, MainActivity::class.java).apply {
            if (!isSimulation && alarmBundle != null) {
                action = TerraMonitorService.ACTION_EMERGENCY_ALARM
                putExtra(TerraMonitorService.EXTRA_EMERGENCY_ALARM, true)
                putExtra(TerraMonitorService.EXTRA_ALARM_BUNDLE, alarmBundle)
            } else {
                action = Intent.ACTION_MAIN
                addCategory(Intent.CATEGORY_LAUNCHER)
            }
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
            )
        }

        val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && keyguard?.isKeyguardLocked == true) {
            runCatching {
                keyguard.requestDismissKeyguard(
                    this,
                    object : KeyguardManager.KeyguardDismissCallback() {
                        override fun onDismissSucceeded() = launchAndFinish(openIntent)
                        override fun onDismissCancelled() = launchAndFinish(openIntent)
                        override fun onDismissError() = launchAndFinish(openIntent)
                    },
                )
            }.onFailure {
                launchAndFinish(openIntent)
            }
        } else {
            launchAndFinish(openIntent)
        }
    }

    private fun launchAndFinish(openIntent: Intent) {
        runCatching {
            startActivity(openIntent)
        }.onFailure { err ->
            Log.w(TAG, "Gagal membuka MainActivity dari layar darurat: ${err.message}")
        }
        finishSafely()
    }

    private fun handleAcknowledge() {
        TerraEmergencyOverlay.stopAlarmFeedback(applicationContext)
        TerraMonitorService.cancelStatusAlerts(applicationContext)
        if (!isSimulation) {
            if (isDanger) {
                TerraMonitorService.acknowledgeActiveDanger(applicationContext)
            } else {
                TerraMonitorService.acknowledgeActiveWarning(applicationContext)
            }
        }
        finishSafely()
    }

    private fun finishSafely() {
        isShowing = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            finishAndRemoveTask()
        } else {
            finish()
        }
    }

    companion object {
        private const val TAG = "TerraEmergencyActivity"
        private val mainHandler = Handler(Looper.getMainLooper())

        const val EXTRA_TITLE = "terra_em_title"
        const val EXTRA_DIRECTIVE = "terra_em_directive"
        const val EXTRA_TILT_LABEL = "terra_em_tilt"
        const val EXTRA_MOISTURE_LABEL = "terra_em_moisture"
        const val EXTRA_VIBRATION_LABEL = "terra_em_vibration"
        const val EXTRA_META_LABEL = "terra_em_meta"
        const val EXTRA_IS_DANGER = "terra_em_is_danger"
        const val EXTRA_IS_SIMULATION = "terra_em_simulation"

        @Volatile
        var isShowing: Boolean = false
            private set

        private var activeRef: WeakReference<TerraEmergencyActivity>? = null

        fun buildIntent(
            context: Context,
            title: String,
            directive: String,
            tiltLabel: String,
            moistureLabel: String,
            vibrationLabel: String,
            metaLabel: String,
            isDanger: Boolean,
            isSimulation: Boolean,
            payloadBundle: Bundle?,
        ): Intent {
            return Intent(context, TerraEmergencyActivity::class.java).apply {
                action = TerraMonitorService.ACTION_EMERGENCY_ALARM
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_NO_USER_ACTION or
                        Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP,
                )
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_DIRECTIVE, directive)
                putExtra(EXTRA_TILT_LABEL, tiltLabel)
                putExtra(EXTRA_MOISTURE_LABEL, moistureLabel)
                putExtra(EXTRA_VIBRATION_LABEL, vibrationLabel)
                putExtra(EXTRA_META_LABEL, metaLabel)
                putExtra(EXTRA_IS_DANGER, isDanger)
                putExtra(EXTRA_IS_SIMULATION, isSimulation)
                if (payloadBundle != null) {
                    putExtra(TerraMonitorService.EXTRA_ALARM_BUNDLE, payloadBundle)
                }
            }
        }

        fun updateIfShowing(
            tiltLabel: String,
            moistureLabel: String,
            vibrationLabel: String,
            metaLabel: String,
        ) {
            if (!isShowing) {
                return
            }
            mainHandler.post {
                val activity = activeRef?.get() ?: return@post
                if (activity.isFinishing || activity.isDestroyed) {
                    return@post
                }
                activity.uiHolder?.updateMetrics(
                    tiltLabel = tiltLabel,
                    moistureLabel = moistureLabel,
                    vibrationLabel = vibrationLabel,
                    metaLabel = metaLabel,
                )
            }
        }

        fun finishIfShowing() {
            mainHandler.post {
                val activity = activeRef?.get()
                isShowing = false
                if (activity != null && !activity.isFinishing && !activity.isDestroyed) {
                    activity.finishSafely()
                }
            }
        }
    }
}
