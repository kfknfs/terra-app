package com.aphelion.terra

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import android.util.Log
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * Pengelola overlay mengambang native (`WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY`)
 * agar pop-up darurat BAHAYA muncul langsung di atas aplikasi lain (seperti TikTok),
 * lengkap dengan audio alarm prioritas tinggi dan tombol kembali ke TERRA.
 */
object TerraEmergencyOverlay {
    private const val TAG = "TerraEmergencyOverlay"

    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    var isShowing: Boolean = false
        private set

    private var windowManager: WindowManager? = null
    private var rootView: View? = null
    private var badgeView: TextView? = null
    private var titleView: TextView? = null
    private var directiveView: TextView? = null
    private var tiltValueView: TextView? = null
    private var moistureValueView: TextView? = null
    private var vibrationValueView: TextView? = null
    private var metaView: TextView? = null
    private var mediaPlayer: MediaPlayer? = null
    private var activeVibrator: Vibrator? = null
    private var pendingSimulationRunnable: Runnable? = null

    fun canDrawOverlays(context: Context): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)
    }

    fun show(
        context: Context,
        title: String,
        directive: String,
        tiltLabel: String,
        moistureLabel: String,
        vibrationLabel: String,
        metaLabel: String,
        isSimulation: Boolean,
        openTerraIntent: Intent,
    ): Boolean {
        val appContext = context.applicationContext
        if (!canDrawOverlays(appContext)) {
            return false
        }

        val intentCopy = Intent(openTerraIntent).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
            )
        }

        runOnMainThread {
            if (isShowing && rootView != null) {
                bindContent(
                    title = title,
                    directive = directive,
                    tiltLabel = tiltLabel,
                    moistureLabel = moistureLabel,
                    vibrationLabel = vibrationLabel,
                    metaLabel = metaLabel,
                    isSimulation = isSimulation,
                )
                return@runOnMainThread
            }

            attachOverlay(
                appContext = appContext,
                title = title,
                directive = directive,
                tiltLabel = tiltLabel,
                moistureLabel = moistureLabel,
                vibrationLabel = vibrationLabel,
                metaLabel = metaLabel,
                isSimulation = isSimulation,
                openTerraIntent = intentCopy,
            )
        }
        return true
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
        runOnMainThread {
            if (!isShowing || rootView == null) {
                return@runOnMainThread
            }
            tiltValueView?.text = tiltLabel
            moistureValueView?.text = moistureLabel
            vibrationValueView?.text = vibrationLabel
            metaView?.text = metaLabel
        }
    }

    fun scheduleSimulation(context: Context, delaySeconds: Int) {
        val appContext = context.applicationContext
        val clampedSec = delaySeconds.coerceIn(1, 30)
        mainHandler.post {
            pendingSimulationRunnable?.let { mainHandler.removeCallbacks(it) }
            val task = Runnable {
                pendingSimulationRunnable = null
                val launchIntent = Intent(appContext, MainActivity::class.java).apply {
                    action = Intent.ACTION_MAIN
                    addCategory(Intent.CATEGORY_LAUNCHER)
                    addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
                    )
                }
                show(
                    context = appContext,
                    title = "Uji Pop-Up BAHAYA",
                    directive = "Simulasi berhasil tampil di atas aplikasi lain. " +
                        "Kondisi nyata juga membunyikan alarm darurat dan LED Merah.",
                    tiltLabel = "16,8°",
                    moistureLabel = "84,2%",
                    vibrationLabel = "0,42 g",
                    metaLabel = "Node-01 · Simulasi uji overlay",
                    isSimulation = true,
                    openTerraIntent = launchIntent,
                )
            }
            pendingSimulationRunnable = task
            mainHandler.postDelayed(task, clampedSec * 1000L)
        }
    }

    fun cancelPendingSimulation() {
        mainHandler.post {
            pendingSimulationRunnable?.let { mainHandler.removeCallbacks(it) }
            pendingSimulationRunnable = null
        }
    }

    fun dismiss(context: Context? = null) {
        runOnMainThread {
            stopAudioAndVibration()
            val manager = windowManager
                ?: context?.applicationContext?.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
            val existing = rootView
            if (existing != null && manager != null) {
                runCatching {
                    manager.removeViewImmediate(existing)
                }.onFailure { err ->
                    Log.w(TAG, "Gagal melepas overlay darurat: ${err.message}")
                }
            }
            rootView = null
            windowManager = null
            badgeView = null
            titleView = null
            directiveView = null
            tiltValueView = null
            moistureValueView = null
            vibrationValueView = null
            metaView = null
            isShowing = false
        }
    }

    private fun attachOverlay(
        appContext: Context,
        title: String,
        directive: String,
        tiltLabel: String,
        moistureLabel: String,
        vibrationLabel: String,
        metaLabel: String,
        isSimulation: Boolean,
        openTerraIntent: Intent,
    ) {
        val manager = appContext.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
        if (manager == null) {
            Log.w(TAG, "WindowManager tidak tersedia untuk menampilkan overlay.")
            return
        }

        val view = buildOverlayView(
            appContext = appContext,
            title = title,
            directive = directive,
            tiltLabel = tiltLabel,
            moistureLabel = moistureLabel,
            vibrationLabel = vibrationLabel,
            metaLabel = metaLabel,
            isSimulation = isSimulation,
            openTerraIntent = openTerraIntent,
        )

        val windowType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            windowType,
            WindowManager.LayoutParams.FLAG_DIM_BEHIND or
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.CENTER
            dimAmount = 0.72f
        }

        runCatching {
            manager.addView(view, params)
            windowManager = manager
            rootView = view
            isShowing = true
            startAudioAndVibration(appContext)
        }.onFailure { err ->
            Log.w(TAG, "Gagal menambahkan overlay WindowManager: ${err.message}")
            rootView = null
            windowManager = null
            isShowing = false
            launchActivitySafely(appContext, openTerraIntent)
        }
    }

    private fun bindContent(
        title: String,
        directive: String,
        tiltLabel: String,
        moistureLabel: String,
        vibrationLabel: String,
        metaLabel: String,
        isSimulation: Boolean,
    ) {
        badgeView?.text = if (isSimulation) {
            "SIMULASI POP-UP · NODE-01"
        } else {
            "PERINGATAN DARURAT · NODE-01"
        }
        titleView?.text = title
        directiveView?.text = directive
        tiltValueView?.text = tiltLabel
        moistureValueView?.text = moistureLabel
        vibrationValueView?.text = vibrationLabel
        metaView?.text = metaLabel
    }

    private fun buildOverlayView(
        appContext: Context,
        title: String,
        directive: String,
        tiltLabel: String,
        moistureLabel: String,
        vibrationLabel: String,
        metaLabel: String,
        isSimulation: Boolean,
        openTerraIntent: Intent,
    ): View {
        val outerWrapper = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(appContext, 20), dp(appContext, 16), dp(appContext, 20), dp(appContext, 16))
        }

        val card = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#111A2F"))
                cornerRadius = dpF(appContext, 18)
                setStroke(dp(appContext, 1), Color.parseColor("#DC2626"))
            }
            clipToOutline = true
        }

        val topBeacon = View(appContext).apply {
            setBackgroundColor(Color.parseColor("#DC2626"))
        }
        card.addView(
            topBeacon,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(appContext, 5),
            ),
        )

        val contentScroll = ScrollView(appContext).apply {
            isVerticalScrollBarEnabled = false
        }
        val body = LinearLayout(appContext).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(appContext, 18), dp(appContext, 16), dp(appContext, 18), dp(appContext, 18))
        }

        val badge = TextView(appContext).apply {
            text = if (isSimulation) {
                "SIMULASI POP-UP · NODE-01"
            } else {
                "PERINGATAN DARURAT · NODE-01"
            }
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            letterSpacing = 0.04f
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#DC2626"))
                cornerRadius = dpF(appContext, 6)
            }
            setPadding(dp(appContext, 10), dp(appContext, 5), dp(appContext, 10), dp(appContext, 5))
        }
        badgeView = badge
        body.addView(
            badge,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ),
        )

        val titleTv = TextView(appContext).apply {
            text = title
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#F1F5F9"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
        }
        titleView = titleTv
        body.addView(
            titleTv,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(appContext, 12) },
        )

        val directiveTv = TextView(appContext).apply {
            text = directive
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#B8C5DF"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13.5f)
            setLineSpacing(dpF(appContext, 3), 1f)
        }
        directiveView = directiveTv
        body.addView(
            directiveTv,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(appContext, 6) },
        )

        val metricsBox = LinearLayout(appContext).apply {
            orientation = LinearLayout.HORIZONTAL
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#17223D"))
                cornerRadius = dpF(appContext, 10)
                setStroke(dp(appContext, 1), Color.parseColor("#243252"))
            }
        }
        val (tiltCol, tiltVal) = buildMetricColumn(appContext, "Kemiringan", tiltLabel)
        val (moistCol, moistVal) = buildMetricColumn(appContext, "Kelembapan", moistureLabel)
        val (vibCol, vibVal) = buildMetricColumn(appContext, "Getaran", vibrationLabel)
        tiltValueView = tiltVal
        moistureValueView = moistVal
        vibrationValueView = vibVal

        metricsBox.addView(tiltCol, metricColParams())
        metricsBox.addView(buildDivider(appContext))
        metricsBox.addView(moistCol, metricColParams())
        metricsBox.addView(buildDivider(appContext))
        metricsBox.addView(vibCol, metricColParams())
        body.addView(
            metricsBox,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(appContext, 14) },
        )

        val metaTv = TextView(appContext).apply {
            text = metaLabel
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#91A0BE"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f)
        }
        metaView = metaTv
        body.addView(
            metaTv,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(appContext, 10) },
        )

        val openBtn = Button(appContext).apply {
            text = "Buka TERRA"
            isAllCaps = false
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14.5f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#DC2626"))
                cornerRadius = dpF(appContext, 10)
            }
            minHeight = dp(appContext, 48)
            setOnClickListener {
                dismiss(appContext)
                launchActivitySafely(appContext, openTerraIntent)
            }
        }
        body.addView(
            openBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(appContext, 48),
            ).apply { topMargin = dp(appContext, 14) },
        )

        val dismissBtn = Button(appContext).apply {
            text = "Saya Mengerti"
            isAllCaps = false
            setTextColor(Color.parseColor("#F1F5F9"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#17223D"))
                cornerRadius = dpF(appContext, 10)
                setStroke(dp(appContext, 1), Color.parseColor("#243252"))
            }
            minHeight = dp(appContext, 46)
            setOnClickListener {
                dismiss(appContext)
            }
        }
        body.addView(
            dismissBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(appContext, 46),
            ).apply { topMargin = dp(appContext, 8) },
        )

        contentScroll.addView(body)
        card.addView(
            contentScroll,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ),
        )
        outerWrapper.addView(
            card,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ),
        )
        return outerWrapper
    }

    private fun buildMetricColumn(
        context: Context,
        label: String,
        value: String,
    ): Pair<LinearLayout, TextView> {
        val col = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(context, 6), dp(context, 10), dp(context, 6), dp(context, 10))
        }
        val labelTv = TextView(context).apply {
            text = label
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#91A0BE"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 10.5f)
            maxLines = 1
        }
        val valueTv = TextView(context).apply {
            text = value
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#FCA5A5"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            typeface = Typeface.MONOSPACE
            setTypeface(Typeface.MONOSPACE, Typeface.BOLD)
            maxLines = 1
        }
        col.addView(labelTv)
        col.addView(
            valueTv,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(context, 3) },
        )
        return col to valueTv
    }

    private fun metricColParams(): LinearLayout.LayoutParams {
        return LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
    }

    private fun buildDivider(context: Context): View {
        return View(context).apply {
            setBackgroundColor(Color.parseColor("#243252"))
            layoutParams = LinearLayout.LayoutParams(
                dp(context, 1),
                LinearLayout.LayoutParams.MATCH_PARENT,
            )
        }
    }

    private fun startAudioAndVibration(appContext: Context) {
        stopAudioAndVibration()

        runCatching {
            val rawId = appContext.resources.getIdentifier(
                "alert_bahaya",
                "raw",
                appContext.packageName,
            )
            val soundUri: Uri? = if (rawId != 0) {
                Uri.parse("android.resource://${appContext.packageName}/$rawId")
            } else {
                RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                    ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            }
            if (soundUri != null) {
                val player = MediaPlayer()
                player.setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                player.setDataSource(appContext, soundUri)
                player.isLooping = true
                player.prepare()
                player.start()
                mediaPlayer = player
            }
        }.onFailure { err ->
            Log.w(TAG, "Gagal memutar audio overlay darurat: ${err.message}")
        }

        runCatching {
            val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = appContext.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                appContext.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            if (vibrator != null && vibrator.hasVibrator()) {
                val pattern = longArrayOf(0L, 380L, 180L, 380L, 180L, 480L)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
                } else {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(pattern, -1)
                }
                activeVibrator = vibrator
            }
        }.onFailure { err ->
            Log.w(TAG, "Gagal memicu getaran overlay darurat: ${err.message}")
        }
    }

    private fun stopAudioAndVibration() {
        mediaPlayer?.let { player ->
            runCatching {
                if (player.isPlaying) {
                    player.stop()
                }
                player.release()
            }
        }
        mediaPlayer = null

        activeVibrator?.let { vibrator ->
            runCatching { vibrator.cancel() }
        }
        activeVibrator = null
    }

    private fun launchActivitySafely(appContext: Context, intent: Intent) {
        val launchedByPending = runCatching {
            PendingIntent.getActivity(
                appContext,
                9901,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            ).send()
            true
        }.getOrDefault(false)

        if (!launchedByPending) {
            runCatching {
                appContext.startActivity(intent)
            }.onFailure { err ->
                Log.w(TAG, "Gagal membuka TERRA dari overlay: ${err.message}")
            }
        }
    }

    private fun runOnMainThread(action: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            action()
        } else {
            mainHandler.post(action)
        }
    }

    private fun dp(context: Context, value: Int): Int {
        return dpF(context, value).toInt()
    }

    private fun dpF(context: Context, value: Int): Float {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            context.resources.displayMetrics,
        )
    }
}
