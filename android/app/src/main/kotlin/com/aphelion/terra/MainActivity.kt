package com.aphelion.terra

import android.Manifest
import android.app.AppOpsManager
import android.app.NotificationManager
import android.content.ClipData
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.FileProvider
import androidx.core.content.pm.PackageInfoCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterActivity() {

    private var monitorChannel: MethodChannel? = null
    private var pendingEmergencyAlarm: Map<String, Any?>? = null
    private var pendingLocationResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleEmergencyIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleEmergencyIntent(intent)
    }

    override fun onResume() {
        super.onResume()
        TerraMonitorService.isAppForeground = true
        // Flutter menangani notifikasi status saat aplikasi kembali ke depan.
        TerraMonitorService.cancelStatusAlerts(this)
        TerraEmergencyOverlay.dismiss(this)
        TerraEmergencyActivity.finishIfShowing()
    }

    override fun onPause() {
        TerraMonitorService.isAppForeground = false
        super.onPause()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        monitorChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "startMonitoring" -> {
                    val enable = call.argument<Boolean>("enable")
                    if (enable != null) {
                        TerraMonitorService.setMonitorEnabled(this, enable)
                    }
                    val started = TerraMonitorService.startIfAllowed(this)
                    result.success(started)
                }

                "stopMonitoring" -> {
                    val persistDisable = call.argument<Boolean>("persistDisable") ?: false
                    if (persistDisable) {
                        TerraMonitorService.setMonitorEnabled(this, false)
                    }
                    TerraMonitorService.stopService(this, clearStatus = !persistDisable)
                    result.success(true)
                }

                "getStatus" -> {
                    result.success(buildStatusMap())
                }

                "consumePendingEmergencyAlarm" -> {
                    val payload = pendingEmergencyAlarm
                    pendingEmergencyAlarm = null
                    result.success(payload)
                }

                "repostCurrentAlert" -> {
                    result.success(TerraMonitorService.repostCurrentAlert(this))
                }

                "clearLockScreenFlags" -> {
                    applyEmergencyLockScreenFlags(false)
                    result.success(true)
                }

                "openOverlaySettings" -> {
                    result.success(openOverlaySettings())
                }

                "openFullScreenIntentSettings" -> {
                    result.success(openFullScreenIntentSettings())
                }

                "openBatteryOptimizationSettings" -> {
                    result.success(openBatteryOptimizationSettings())
                }

                "openNotificationSettings" -> {
                    result.success(openNotificationSettings())
                }

                "openMiuiAutostartSettings" -> {
                    result.success(openMiuiAutostartSettings())
                }

                "openMiuiPopupPermissionSettings" -> {
                    result.success(openMiuiPopupPermissionSettings())
                }

                "setMiuiPermissionConfirmed" -> {
                    val key = call.argument<String>("key")
                    val confirmed = call.argument<Boolean>("confirmed") ?: false
                    when (key) {
                        "autostart" -> TerraMonitorService.setMiuiAutostartConfirmed(this, confirmed)
                        "popup" -> TerraMonitorService.setMiuiPopupConfirmed(this, confirmed)
                    }
                    result.success(true)
                }

                "acknowledgeActiveDanger" -> {
                    TerraMonitorService.acknowledgeActiveDanger(applicationContext)
                    result.success(true)
                }

                "acknowledgeActiveWarning" -> {
                    TerraMonitorService.acknowledgeActiveWarning(applicationContext)
                    result.success(true)
                }

                "scheduleTestOverlayAlarm" -> {
                    val delaySeconds = (call.argument<Int>("delaySeconds") ?: 5).coerceIn(1, 30)
                    val status = call.argument<String>("status") ?: "BAHAYA"
                    TerraMonitorService.scheduleTestEmergencyAlarm(
                        applicationContext,
                        delaySeconds,
                        status,
                    )
                    result.success(true)
                }

                "dismissEmergencyOverlay" -> {
                    TerraEmergencyOverlay.dismiss(this)
                    TerraEmergencyActivity.finishIfShowing()
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }

        val updaterChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL_NAME)
        updaterChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInstalledVersion" -> result.success(getInstalledVersionMap())
                "getUpdateCacheDir" -> {
                    val dir = File(cacheDir, "updates").apply { mkdirs() }
                    result.success(dir.absolutePath)
                }
                "canInstallPackages" -> result.success(canInstallUnknownApps())
                "openInstallPermissionSettings" -> result.success(openInstallPermissionSettings())
                "installApk" -> {
                    val path = call.argument<String>("filePath")
                    val expectedSha = call.argument<String>("expectedSha256")
                    installApkSafely(path, expectedSha, result)
                }
                else -> result.notImplemented()
            }
        }

        val locationChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LOCATION_CHANNEL_NAME)
        locationChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasLocationPermission" -> result.success(hasAnyLocationPermission())
                "getCurrentCoordinates" -> {
                    val requestPermission = call.argument<Boolean>("requestPermission") ?: false
                    handleCoordinatesRequest(requestPermission, result)
                }
                "openMapsNavigation" -> {
                    val lat = call.argument<Double>("latitude")
                    val lng = call.argument<Double>("longitude")
                    val label = call.argument<String>("label") ?: "TERRA Node-01"
                    if (lat == null || lng == null) {
                        result.success(false)
                    } else {
                        result.success(openExternalMaps(lat, lng, label))
                    }
                }
                else -> result.notImplemented()
            }
        }

        val shareChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FILE_SHARE_CHANNEL_NAME)
        shareChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "shareCsvFile" -> {
                    val fileName = call.argument<String>("fileName")
                    val content = call.argument<String>("content")
                    val subject = call.argument<String>("subject")
                    shareCsvFileSafely(fileName, content, subject, result)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun hasAnyLocationPermission(): Boolean {
        val fine = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_FINE_LOCATION,
        ) == PackageManager.PERMISSION_GRANTED
        val coarse = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACCESS_COARSE_LOCATION,
        ) == PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    private fun handleCoordinatesRequest(requestPermission: Boolean, result: MethodChannel.Result) {
        if (hasAnyLocationPermission()) {
            readCoordinates(result)
            return
        }
        if (!requestPermission) {
            result.success(mapOf("status" to "denied"))
            return
        }
        if (pendingLocationResult != null) {
            result.success(mapOf("status" to "denied"))
            return
        }
        pendingLocationResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION,
            ),
            REQ_COARSE_LOCATION,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQ_COARSE_LOCATION) {
            return
        }
        val pending = pendingLocationResult ?: return
        pendingLocationResult = null
        val granted = grantResults.any { it == PackageManager.PERMISSION_GRANTED }
        if (granted) {
            readCoordinates(pending)
        } else {
            pending.success(mapOf("status" to "denied"))
        }
    }

    @Suppress("MissingPermission")
    private fun readCoordinates(result: MethodChannel.Result) {
        val manager = getSystemService(Context.LOCATION_SERVICE) as? LocationManager
        if (manager == null) {
            result.success(mapOf("status" to "unavailable"))
            return
        }
        val providers = buildList {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) add(LocationManager.FUSED_PROVIDER)
            add(LocationManager.GPS_PROVIDER)
            add(LocationManager.NETWORK_PROVIDER)
            add(LocationManager.PASSIVE_PROVIDER)
        }
        var best: Location? = null
        for (provider in providers) {
            val candidate = runCatching { manager.getLastKnownLocation(provider) }.getOrNull() ?: continue
            if (best == null || candidate.time > best.time) {
                best = candidate
            }
        }
        val freshLimitMs = 2L * 60L * 1000L
        val fresh = best != null && System.currentTimeMillis() - best.time <= freshLimitMs
        if (fresh) {
            result.success(locationMap(best))
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            result.success(if (best != null) locationMap(best) else mapOf("status" to "unavailable"))
            return
        }
        val provider = providers.firstOrNull { runCatching { manager.isProviderEnabled(it) }.getOrDefault(false) }
        if (provider == null) {
            result.success(if (best != null) locationMap(best) else mapOf("status" to "unavailable"))
            return
        }
        val replied = AtomicBoolean(false)
        val fallback = best
        val reply = { location: Location? ->
            if (replied.compareAndSet(false, true)) {
                val chosen = location ?: fallback
                result.success(if (chosen != null) locationMap(chosen) else mapOf("status" to "unavailable"))
            }
        }
        val timeout = android.os.Handler(mainLooper)
        timeout.postDelayed({ reply(null) }, LOCATION_TIMEOUT_MS)
        runCatching {
            manager.getCurrentLocation(provider, null, mainExecutor) { location ->
                timeout.removeCallbacksAndMessages(null)
                reply(location)
            }
        }.onFailure {
            timeout.removeCallbacksAndMessages(null)
            reply(null)
        }
    }

    private fun locationMap(location: Location): Map<String, Any?> {
        return mapOf(
            "status" to "ok",
            "latitude" to location.latitude,
            "longitude" to location.longitude,
            "accuracy" to location.accuracy.toDouble(),
            "provider" to (location.provider ?: "unknown"),
        )
    }

    private fun openExternalMaps(lat: Double, lng: Double, label: String): Boolean {
        val encoded = Uri.encode(label)
        val geoIntent = Intent(
            Intent.ACTION_VIEW,
            Uri.parse("geo:$lat,$lng?q=$lat,$lng($encoded)"),
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        if (startIntentSafely(geoIntent)) {
            return true
        }
        val webIntent = Intent(
            Intent.ACTION_VIEW,
            Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng"),
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return startIntentSafely(webIntent)
    }

    private fun handleEmergencyIntent(intent: Intent?) {
        if (intent == null) {
            return
        }
        val isEmergency =
            intent.getBooleanExtra(TerraMonitorService.EXTRA_EMERGENCY_ALARM, false)
        if (!isEmergency) {
            return
        }

        val bundle = intent.getBundleExtra(TerraMonitorService.EXTRA_ALARM_BUNDLE) ?: return
        val payload = bundleToMap(bundle)
        if (payload.isEmpty()) {
            return
        }

        applyEmergencyLockScreenFlags(true)
        val channel = monitorChannel
        if (channel != null) {
            pendingEmergencyAlarm = null
            channel.invokeMethod("onEmergencyAlarm", payload)
        } else {
            pendingEmergencyAlarm = payload
        }
    }

    private fun applyEmergencyLockScreenFlags(enable: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(enable)
            setTurnScreenOn(enable)
        } else {
            @Suppress("DEPRECATION")
            if (enable) {
                window.addFlags(
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                        WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
                )
            } else {
                window.clearFlags(
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                        WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
                )
            }
        }

        if (enable) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
    }

    private fun buildStatusMap(): Map<String, Any?> {
        val notificationsEnabled =
            NotificationManagerCompat.from(this).areNotificationsEnabled()
        val overlayEnabled = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(this)
        } else {
            true
        }
        val notificationManager =
            getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        val fullScreenIntentEnabled =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                notificationManager?.canUseFullScreenIntent() ?: false
            } else {
                true
            }
        val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager
        val ignoringBattery = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            powerManager?.isIgnoringBatteryOptimizations(packageName) ?: true
        } else {
            true
        }

        val miuiDevice = isMiuiDevice()
        val autoStartOp = if (miuiDevice) checkMiuiAppOp(MIUI_OP_AUTO_START) else null
        val bgStartOp = if (miuiDevice) checkMiuiAppOp(MIUI_OP_BACKGROUND_START_ACTIVITY) else null
        val lockScreenOp = if (miuiDevice) checkMiuiAppOp(MIUI_OP_SHOW_WHEN_LOCKED) else null

        val miuiAutostartAutoDetected = autoStartOp != null
        val miuiAutostartGranted = if (!miuiDevice) {
            true
        } else {
            autoStartOp ?: TerraMonitorService.isMiuiAutostartConfirmed(this)
        }

        val miuiPopupAutoDetected = bgStartOp != null || lockScreenOp != null
        val miuiPopupPermissionGranted = if (!miuiDevice) {
            true
        } else if (bgStartOp != null && lockScreenOp != null) {
            bgStartOp && lockScreenOp
        } else if (bgStartOp != null) {
            bgStartOp
        } else if (lockScreenOp != null) {
            lockScreenOp
        } else {
            TerraMonitorService.isMiuiPopupConfirmed(this)
        }

        return mapOf(
            "isSupported" to true,
            "isRunning" to TerraMonitorService.isRunning,
            "monitorEnabled" to TerraMonitorService.isMonitorEnabled(this),
            "notificationsEnabled" to notificationsEnabled,
            "overlayEnabled" to overlayEnabled,
            "fullScreenIntentEnabled" to fullScreenIntentEnabled,
            "ignoringBatteryOptimizations" to ignoringBattery,
            "androidSdkInt" to Build.VERSION.SDK_INT,
            "isMiuiDevice" to miuiDevice,
            "miuiAutostartGranted" to miuiAutostartGranted,
            "miuiPopupPermissionGranted" to miuiPopupPermissionGranted,
            "miuiAutostartAutoDetected" to miuiAutostartAutoDetected,
            "miuiPopupAutoDetected" to miuiPopupAutoDetected,
        )
    }

    /**
     * Memeriksa AppOps khusus Xiaomi/MIUI/HyperOS untuk paket aplikasi ini sendiri:
     * - 10008: Mulai Otomatis (OP_AUTO_START)
     * - 10020: Tampilkan di Layar kunci (OP_SHOW_WHEN_LOCKED)
     * - 10021: Tampilkan jendela pop-up di latar belakang (OP_BACKGROUND_START_ACTIVITY)
     *
     * Mengembalikan `true` jika MODE_ALLOWED, `false` jika MODE_IGNORED/ERRORED,
     * atau `null` bila ROM tidak mengekspos op tersebut (fallback konfirmasi manual).
     */
    private fun checkMiuiAppOp(opCode: Int): Boolean? {
        return runCatching {
            val ops = getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return null
            val method = AppOpsManager::class.java.getMethod(
                "checkOpNoThrow",
                Int::class.javaPrimitiveType,
                Int::class.javaPrimitiveType,
                String::class.java,
            )
            val mode = method.invoke(ops, opCode, Process.myUid(), packageName) as? Int ?: return null
            when (mode) {
                AppOpsManager.MODE_ALLOWED -> true
                AppOpsManager.MODE_IGNORED, AppOpsManager.MODE_ERRORED -> false
                else -> null
            }
        }.getOrNull()
    }

    private fun isMiuiDevice(): Boolean {
        val brand = Build.BRAND?.lowercase().orEmpty()
        val manufacturer = Build.MANUFACTURER?.lowercase().orEmpty()
        if (brand in MIUI_BRANDS || manufacturer in MIUI_BRANDS) {
            return true
        }
        return runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    "com.miui.securitycenter",
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo("com.miui.securitycenter", 0)
            }
            true
        }.getOrDefault(false)
    }

    private fun openMiuiAutostartSettings(): Boolean {
        val candidates = listOf(
            Intent().setComponent(
                ComponentName(
                    "com.miui.securitycenter",
                    "com.miui.permcenter.autostart.AutoStartManagementActivity",
                ),
            ),
            Intent("miui.intent.action.OP_AUTO_START").addCategory(Intent.CATEGORY_DEFAULT),
        )
        for (candidate in candidates) {
            candidate.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            if (startIntentSafely(candidate)) {
                return true
            }
        }
        return openAppDetailsSettings()
    }

    private fun openMiuiPopupPermissionSettings(): Boolean {
        val permEditor = Intent("miui.intent.action.APP_PERM_EDITOR").apply {
            putExtra("extra_pkgname", packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        if (startIntentSafely(permEditor)) {
            return true
        }
        val legacyEditor = Intent().apply {
            setComponent(
                ComponentName(
                    "com.miui.securitycenter",
                    "com.miui.permcenter.permissions.PermissionsEditorActivity",
                ),
            )
            putExtra("extra_pkgname", packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return startIntentSafely(legacyEditor) || openAppDetailsSettings()
    }

    private fun openOverlaySettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return true
        }
        val uri = Uri.parse("package:$packageName")
        val primary = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, uri).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return startIntentSafely(primary) || openAppDetailsSettings()
    }

    private fun openFullScreenIntentSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            return true
        }
        val uri = Uri.parse("package:$packageName")
        val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, uri).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return startIntentSafely(intent) || openAppDetailsSettings()
    }

    private fun openBatteryOptimizationSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
            return true
        }
        val requestIntent = Intent(
            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
            Uri.parse("package:$packageName"),
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        if (startIntentSafely(requestIntent)) {
            return true
        }
        val listIntent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return startIntentSafely(listIntent) || openAppDetailsSettings()
    }

    private fun openNotificationSettings(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (startIntentSafely(intent)) {
                return true
            }
        }
        return openAppDetailsSettings()
    }

    private fun openAppDetailsSettings(): Boolean {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.parse("package:$packageName"),
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return startIntentSafely(intent)
    }

    private fun startIntentSafely(intent: Intent): Boolean {
        return runCatching {
            startActivity(intent)
            true
        }.getOrDefault(false)
    }

    private fun bundleToMap(bundle: Bundle): Map<String, Any?> {
        val map = LinkedHashMap<String, Any?>()
        bundle.getString("status")?.let { map["status"] = it }
        bundle.getString("previous_status")?.let { map["previous_status"] = it }
        if (bundle.containsKey("roll")) map["roll"] = bundle.getDouble("roll")
        if (bundle.containsKey("pitch")) map["pitch"] = bundle.getDouble("pitch")
        if (bundle.containsKey("tilt_3d")) map["tilt_3d"] = bundle.getDouble("tilt_3d")
        if (bundle.containsKey("tilt_med_2s")) map["tilt_med_2s"] = bundle.getDouble("tilt_med_2s")
        if (bundle.containsKey("moisture")) map["moisture"] = bundle.getDouble("moisture")
        if (bundle.containsKey("soil_raw_adc")) map["soil_raw_adc"] = bundle.getInt("soil_raw_adc")
        bundle.getString("soil_zone")?.let { map["soil_zone"] = it }
        if (bundle.containsKey("vibration_delta")) {
            map["vibration_delta"] = bundle.getDouble("vibration_delta")
        }
        if (bundle.containsKey("air_temp")) map["air_temp"] = bundle.getDouble("air_temp")
        if (bundle.containsKey("air_humidity")) {
            map["air_humidity"] = bundle.getDouble("air_humidity")
        }
        if (bundle.containsKey("gps_lat")) map["gps_lat"] = bundle.getDouble("gps_lat")
        if (bundle.containsKey("gps_lng")) map["gps_lng"] = bundle.getDouble("gps_lng")
        if (bundle.containsKey("gps_sats")) map["gps_sats"] = bundle.getInt("gps_sats")
        if (bundle.containsKey("led_blue")) map["led_blue"] = bundle.getInt("led_blue")
        if (bundle.containsKey("led_yellow")) map["led_yellow"] = bundle.getInt("led_yellow")
        if (bundle.containsKey("led_red")) map["led_red"] = bundle.getInt("led_red")
        if (bundle.containsKey("buzzer_active")) map["buzzer_active"] = bundle.getInt("buzzer_active")
        if (bundle.containsKey("timestamp")) map["timestamp"] = bundle.getLong("timestamp")
        if (bundle.containsKey("triggered_at_ms")) {
            map["triggered_at_ms"] = bundle.getLong("triggered_at_ms")
        }
        return map
    }

    private fun getInstalledVersionMap(): Map<String, Any?> {
        return runCatching {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            mapOf(
                "versionName" to (info.versionName ?: "1.7.0"),
                "buildNumber" to PackageInfoCompat.getLongVersionCode(info).toInt(),
            )
        }.getOrElse {
            mapOf("versionName" to "1.7.0", "buildNumber" to 9)
        }
    }

    private fun canInstallUnknownApps(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openInstallPermissionSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return true
        }
        val intent = Intent(
            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
            Uri.parse("package:$packageName"),
        ).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return startIntentSafely(intent) || openAppDetailsSettings()
    }

    private fun installApkSafely(
        filePath: String?,
        expectedSha256: String?,
        result: MethodChannel.Result,
    ) {
        if (filePath.isNullOrBlank()) {
            result.error("INVALID_PATH", "Lokasi berkas APK kosong.", null)
            return
        }

        val updatesDir = File(cacheDir, "updates").canonicalFile
        val apkFile = File(filePath).canonicalFile
        val allowedPrefix = updatesDir.path + File.separator
        if (!apkFile.path.startsWith(allowedPrefix) || !apkFile.exists() || !apkFile.isFile) {
            result.error("UNSAFE_PATH", "Lokasi berkas APK tidak valid.", null)
            return
        }

        if (!expectedSha256.isNullOrBlank()) {
            val actualHash = sha256Hex(apkFile)
            if (!actualHash.equals(expectedSha256.trim(), ignoreCase = true)) {
                apkFile.delete()
                result.error(
                    "CHECKSUM_MISMATCH",
                    "Checksum SHA-256 berkas pembaruan tidak cocok.",
                    null,
                )
                return
            }
        }

        val uri = runCatching {
            FileProvider.getUriForFile(this, "$packageName.fileprovider", apkFile)
        }.getOrNull()
        if (uri == null) {
            result.error("PROVIDER_ERROR", "Gagal menyiapkan URI berkas pembaruan.", null)
            return
        }

        val installIntent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        val launched = startIntentSafely(installIntent)
        if (launched) {
            result.success(true)
        } else {
            result.error("INSTALLER_UNAVAILABLE", "Tidak ada pemasang APK di perangkat ini.", null)
        }
    }

    private fun shareCsvFileSafely(
        rawFileName: String?,
        content: String?,
        subject: String?,
        result: MethodChannel.Result,
    ) {
        if (content.isNullOrEmpty()) {
            result.error("EMPTY_CSV", "Isi laporan CSV kosong.", null)
            return
        }

        val baseName = File(rawFileName ?: "terra_riwayat.csv")
            .name
            .replace(Regex("[^A-Za-z0-9._-]"), "_")
            .trim('_')
        val safeName = when {
            baseName.isEmpty() -> "terra_riwayat.csv"
            baseName.endsWith(".csv", ignoreCase = true) -> baseName
            else -> "$baseName.csv"
        }

        val exportsDir = File(cacheDir, "exports").apply { mkdirs() }.canonicalFile
        val outFile = File(exportsDir, safeName).canonicalFile
        if (!outFile.path.startsWith(exportsDir.path + File.separator)) {
            result.error("UNSAFE_PATH", "Nama berkas ekspor tidak valid.", null)
            return
        }

        runCatching {
            outFile.writeText(content, Charsets.UTF_8)
        }.onFailure {
            result.error("WRITE_FAILED", "Gagal menyiapkan berkas CSV.", null)
            return
        }

        val uri = runCatching {
            FileProvider.getUriForFile(this, "$packageName.fileprovider", outFile)
        }.getOrNull()
        if (uri == null) {
            result.error("PROVIDER_ERROR", "Gagal membuat URI berkas CSV.", null)
            return
        }

        val shareIntent = Intent(Intent.ACTION_SEND).apply {
            type = "text/csv"
            putExtra(Intent.EXTRA_STREAM, uri)
            if (!subject.isNullOrBlank()) {
                putExtra(Intent.EXTRA_SUBJECT, subject)
            }
            clipData = ClipData.newRawUri("", uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        val chooser = Intent.createChooser(shareIntent, "Bagikan Laporan CSV TERRA").apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        if (startIntentSafely(chooser)) {
            result.success(true)
        } else {
            result.error("SHARE_UNAVAILABLE", "Tidak ada aplikasi penerima ekspor CSV.", null)
        }
    }

    private fun sha256Hex(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(16 * 1024)
            while (true) {
                val read = input.read(buffer)
                if (read <= 0) break
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    companion object {
        private const val CHANNEL_NAME = "com.aphelion.terra/background_monitor"
        private const val UPDATER_CHANNEL_NAME = "com.aphelion.terra/app_updater"
        private const val FILE_SHARE_CHANNEL_NAME = "com.aphelion.terra/file_share"
        private const val LOCATION_CHANNEL_NAME = "com.aphelion.terra/device_location"
        private const val REQ_COARSE_LOCATION = 4102
        private const val LOCATION_TIMEOUT_MS = 4000L
        private const val MIUI_OP_AUTO_START = 10008
        private const val MIUI_OP_SHOW_WHEN_LOCKED = 10020
        private const val MIUI_OP_BACKGROUND_START_ACTIVITY = 10021
        private val MIUI_BRANDS = setOf("xiaomi", "redmi", "poco", "blackshark")
    }
}
