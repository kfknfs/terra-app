package com.aphelion.terra

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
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
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * Pengelola overlay layar penuh native (`TYPE_APPLICATION_OVERLAY`) dan
 * pemilik tunggal audio sirene + getaran kontinu untuk alarm darurat BAHAYA.
 *
 * Komponen tampilan dan umpan balik audio/getar juga dipakai bersama oleh
 * [TerraEmergencyActivity] agar tidak ada duplikasi UI maupun sirene ganda.
 */
object TerraEmergencyOverlay {
    private const val TAG = "TerraEmergencyOverlay"

    private val mainHandler = Handler(Looper.getMainLooper())
    private val feedbackLock = Any()

    @Volatile
    var isShowing: Boolean = false
        private set

    @Volatile
    var isFeedbackPlaying: Boolean = false
        private set

    private var windowManager: WindowManager? = null
    private var activeHolder: EmergencyViewHolder? = null
    private var mediaPlayer: MediaPlayer? = null
    private var activeVibrator: Vibrator? = null
    private var audioFocusRequest: AudioFocusRequest? = null

    class EmergencyViewHolder(
        val rootView: View,
        private val badgeView: TextView,
        private val titleView: TextView,
        private val directiveView: TextView,
        private val tiltValueView: TextView,
        private val moistureValueView: TextView,
        private val vibrationValueView: TextView,
        private val metaView: TextView,
    ) {
        fun bind(
            title: String,
            directive: String,
            tiltLabel: String,
            moistureLabel: String,
            vibrationLabel: String,
            metaLabel: String,
            isSimulation: Boolean,
        ) {
            badgeView.text = if (isSimulation) {
                "SIMULASI POP-UP · NODE-01"
            } else {
                "PERINGATAN DARURAT · NODE-01"
            }
            titleView.text = title
            directiveView.text = directive
            tiltValueView.text = tiltLabel
            moistureValueView.text = moistureLabel
            vibrationValueView.text = vibrationLabel
            metaView.text = metaLabel
        }

        fun updateMetrics(
            tiltLabel: String,
            moistureLabel: String,
            vibrationLabel: String,
            metaLabel: String,
        ) {
            tiltValueView.text = tiltLabel
            moistureValueView.text = moistureLabel
            vibrationValueView.text = vibrationLabel
            metaView.text = metaLabel
        }
    }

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
        onAttachFailed: (() -> Unit)? = null,
    ): Boolean {
        val appContext = context.applicationContext
        if (!canDrawOverlays(appContext)) {
            onAttachFailed?.invoke()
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
            if (isShowing && activeHolder != null) {
                activeHolder?.bind(
                    title = title,
                    directive = directive,
                    tiltLabel = tiltLabel,
                    moistureLabel = moistureLabel,
                    vibrationLabel = vibrationLabel,
                    metaLabel = metaLabel,
                    isSimulation = isSimulation,
                )
                if (!isFeedbackPlaying) {
                    startAlarmFeedback(appContext)
                }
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
                onAttachFailed = onAttachFailed,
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
            if (!isShowing) {
                return@runOnMainThread
            }
            activeHolder?.updateMetrics(
                tiltLabel = tiltLabel,
                moistureLabel = moistureLabel,
                vibrationLabel = vibrationLabel,
                metaLabel = metaLabel,
            )
        }
    }

    fun dismiss(context: Context? = null, stopFeedback: Boolean = true) {
        runOnMainThread {
            if (stopFeedback) {
                stopAlarmFeedback(context)
            }
            val manager = windowManager
                ?: context?.applicationContext?.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
            val existing = activeHolder?.rootView
            if (existing != null && manager != null) {
                runCatching {
                    manager.removeViewImmediate(existing)
                }.onFailure { err ->
                    Log.w(TAG, "Gagal melepas overlay darurat: ${err.message}")
                }
            }
            activeHolder = null
            windowManager = null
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
        onAttachFailed: (() -> Unit)?,
    ) {
        val manager = appContext.getSystemService(Context.WINDOW_SERVICE) as? WindowManager
        if (manager == null) {
            Log.w(TAG, "WindowManager tidak tersedia untuk menampilkan overlay.")
            onAttachFailed?.invoke()
            return
        }

        val holder = buildFullScreenEmergencyView(
            context = appContext,
            title = title,
            directive = directive,
            tiltLabel = tiltLabel,
            moistureLabel = moistureLabel,
            vibrationLabel = vibrationLabel,
            metaLabel = metaLabel,
            isSimulation = isSimulation,
            onOpenTerra = {
                dismiss(appContext, stopFeedback = true)
                TerraMonitorService.cancelStatusAlerts(appContext)
                launchActivitySafely(appContext, openTerraIntent)
            },
            onAcknowledge = {
                dismiss(appContext, stopFeedback = true)
                TerraMonitorService.cancelStatusAlerts(appContext)
                if (!isSimulation) {
                    TerraMonitorService.acknowledgeActiveDanger(appContext)
                }
            },
        )

        val windowType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        var flags = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
            WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O_MR1) {
            @Suppress("DEPRECATION")
            flags = flags or
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            windowType,
            flags,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.CENTER
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }

        runCatching {
            manager.addView(holder.rootView, params)
            holder.rootView.requestFocus()
            windowManager = manager
            activeHolder = holder
            isShowing = true
            startAlarmFeedback(appContext)
        }.onFailure { err ->
            Log.w(TAG, "Gagal menambahkan overlay WindowManager: ${err.message}")
            activeHolder = null
            windowManager = null
            isShowing = false
            if (onAttachFailed != null) {
                onAttachFailed.invoke()
            } else {
                launchActivitySafely(appContext, openTerraIntent)
            }
        }
    }

    /**
     * Membangun tampilan darurat layar penuh berkontras tinggi yang dipakai
     * bersama oleh [TerraEmergencyOverlay] dan [TerraEmergencyActivity].
     */
    fun buildFullScreenEmergencyView(
        context: Context,
        title: String,
        directive: String,
        tiltLabel: String,
        moistureLabel: String,
        vibrationLabel: String,
        metaLabel: String,
        isSimulation: Boolean,
        onOpenTerra: () -> Unit,
        onAcknowledge: () -> Unit,
    ): EmergencyViewHolder {
        val rootScrim = object : FrameLayout(context) {
            override fun dispatchKeyEvent(event: KeyEvent?): Boolean {
                if (event?.keyCode == KeyEvent.KEYCODE_BACK) {
                    return true
                }
                return super.dispatchKeyEvent(event)
            }
        }.apply {
            setBackgroundColor(Color.parseColor("#F2080E1C"))
            isClickable = true
            isFocusable = true
            isFocusableInTouchMode = true
        }

        val outerWrapper = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(context, 20), dp(context, 44), dp(context, 20), dp(context, 32))
        }

        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#111A2F"))
                cornerRadius = dpF(context, 20)
                setStroke(dp(context, 2), Color.parseColor("#DC2626"))
            }
            clipToOutline = true
        }

        val topBeacon = View(context).apply {
            setBackgroundColor(Color.parseColor("#DC2626"))
        }
        card.addView(
            topBeacon,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(context, 6),
            ),
        )

        val contentScroll = ScrollView(context).apply {
            isVerticalScrollBarEnabled = false
        }
        val body = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(context, 20), dp(context, 20), dp(context, 20), dp(context, 20))
        }

        val badge = TextView(context).apply {
            text = if (isSimulation) {
                "SIMULASI POP-UP · NODE-01"
            } else {
                "PERINGATAN DARURAT · NODE-01"
            }
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            letterSpacing = 0.05f
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#DC2626"))
                cornerRadius = dpF(context, 7)
            }
            setPadding(dp(context, 12), dp(context, 6), dp(context, 12), dp(context, 6))
        }
        body.addView(
            badge,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ),
        )

        val titleTv = TextView(context).apply {
            text = title
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#F8FAFC"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 24f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
        }
        body.addView(
            titleTv,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(context, 14) },
        )

        val directiveTv = TextView(context).apply {
            text = directive
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#CBD5E1"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            setLineSpacing(dpF(context, 3), 1f)
        }
        body.addView(
            directiveTv,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(context, 8) },
        )

        val metricsBox = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#17223D"))
                cornerRadius = dpF(context, 12)
                setStroke(dp(context, 1), Color.parseColor("#2B3B5E"))
            }
        }
        val (tiltCol, tiltVal) = buildMetricColumn(context, "Kemiringan", tiltLabel)
        val (moistCol, moistVal) = buildMetricColumn(context, "Kadar Air", moistureLabel)
        val (vibCol, vibVal) = buildMetricColumn(context, "Getaran", vibrationLabel)

        metricsBox.addView(tiltCol, metricColParams())
        metricsBox.addView(buildDivider(context))
        metricsBox.addView(moistCol, metricColParams())
        metricsBox.addView(buildDivider(context))
        metricsBox.addView(vibCol, metricColParams())
        body.addView(
            metricsBox,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(context, 16) },
        )

        val metaTv = TextView(context).apply {
            text = metaLabel
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#94A3B8"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
        }
        body.addView(
            metaTv,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(context, 12) },
        )

        val openBtn = Button(context).apply {
            text = "Buka TERRA"
            isAllCaps = false
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#DC2626"))
                cornerRadius = dpF(context, 12)
            }
            minHeight = dp(context, 50)
            setOnClickListener { onOpenTerra() }
        }
        body.addView(
            openBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(context, 50),
            ).apply { topMargin = dp(context, 18) },
        )

        val dismissBtn = Button(context).apply {
            text = "Saya Mengerti"
            isAllCaps = false
            setTextColor(Color.parseColor("#F1F5F9"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14.5f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#17223D"))
                cornerRadius = dpF(context, 12)
                setStroke(dp(context, 1), Color.parseColor("#334155"))
            }
            minHeight = dp(context, 48)
            setOnClickListener { onAcknowledge() }
        }
        body.addView(
            dismissBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                dp(context, 48),
            ).apply { topMargin = dp(context, 10) },
        )

        val hintTv = TextView(context).apply {
            text = "Alarm prioritas tinggi TERRA · Respon tombol di atas untuk menghentikan sirene"
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#64748B"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
        }
        body.addView(
            hintTv,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(context, 12) },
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
        rootScrim.addView(
            outerWrapper,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
                Gravity.CENTER,
            ),
        )

        return EmergencyViewHolder(
            rootView = rootScrim,
            badgeView = badge,
            titleView = titleTv,
            directiveView = directiveTv,
            tiltValueView = tiltVal,
            moistureValueView = moistVal,
            vibrationValueView = vibVal,
            metaView = metaTv,
        )
    }

    private fun buildMetricColumn(
        context: Context,
        label: String,
        value: String,
    ): Pair<LinearLayout, TextView> {
        val col = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(dp(context, 6), dp(context, 12), dp(context, 6), dp(context, 12))
        }
        val labelTv = TextView(context).apply {
            text = label
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#94A3B8"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 10.5f)
            maxLines = 1
        }
        val valueTv = TextView(context).apply {
            text = value
            gravity = Gravity.CENTER
            setTextColor(Color.parseColor("#FCA5A5"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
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
            ).apply { topMargin = dp(context, 4) },
        )
        return col to valueTv
    }

    private fun metricColParams(): LinearLayout.LayoutParams {
        return LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
    }

    private fun buildDivider(context: Context): View {
        return View(context).apply {
            setBackgroundColor(Color.parseColor("#2B3B5E"))
            layoutParams = LinearLayout.LayoutParams(
                dp(context, 1),
                LinearLayout.LayoutParams.MATCH_PARENT,
            )
        }
    }

    /**
     * Memutar sirene darurat tunggal (`USAGE_ALARM`) sambil mengambil audio focus
     * sementara agar media lain (TikTok/YouTube) otomatis meredup, disertai getaran
     * berulang terus-menerus sampai pengguna menanggapi.
     */
    fun startAlarmFeedback(context: Context) {
        val appContext = context.applicationContext
        synchronized(feedbackLock) {
            stopAlarmFeedbackLocked(appContext)

            val alarmAttributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()

            requestAlarmAudioFocusLocked(appContext, alarmAttributes)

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
                    player.setAudioAttributes(alarmAttributes)
                    player.setDataSource(appContext, soundUri)
                    player.isLooping = true
                    player.prepare()
                    player.start()
                    mediaPlayer = player
                }
            }.onFailure { err ->
                Log.w(TAG, "Gagal memutar audio darurat: ${err.message}")
            }

            runCatching {
                val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val vm =
                        appContext.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                    vm?.defaultVibrator
                } else {
                    @Suppress("DEPRECATION")
                    appContext.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
                }
                if (vibrator != null && vibrator.hasVibrator()) {
                    // Pola getar darurat berulang (repeat = 0) sampai pengguna merespons.
                    val pattern = longArrayOf(0L, 400L, 160L, 400L, 160L, 500L, 400L)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0))
                    } else {
                        @Suppress("DEPRECATION")
                        vibrator.vibrate(pattern, 0)
                    }
                    activeVibrator = vibrator
                }
            }.onFailure { err ->
                Log.w(TAG, "Gagal memicu getaran darurat: ${err.message}")
            }

            isFeedbackPlaying = mediaPlayer != null || activeVibrator != null
        }
    }

    fun stopAlarmFeedback(context: Context? = null) {
        synchronized(feedbackLock) {
            stopAlarmFeedbackLocked(context?.applicationContext)
        }
    }

    private fun stopAlarmFeedbackLocked(appContext: Context?) {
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

        abandonAlarmAudioFocusLocked(appContext)
        isFeedbackPlaying = false
    }

    private fun requestAlarmAudioFocusLocked(
        appContext: Context,
        alarmAttributes: AudioAttributes,
    ) {
        val audioManager =
            appContext.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                    .setAudioAttributes(alarmAttributes)
                    .setAcceptsDelayedFocusGain(false)
                    .build()
                audioManager.requestAudioFocus(request)
                audioFocusRequest = request
            } else {
                @Suppress("DEPRECATION")
                audioManager.requestAudioFocus(
                    null,
                    AudioManager.STREAM_ALARM,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
                )
            }
        }
    }

    private fun abandonAlarmAudioFocusLocked(appContext: Context?) {
        val audioManager =
            appContext?.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                audioFocusRequest?.let { audioManager.abandonAudioFocusRequest(it) }
                audioFocusRequest = null
            } else {
                @Suppress("DEPRECATION")
                audioManager.abandonAudioFocus(null)
            }
        }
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
