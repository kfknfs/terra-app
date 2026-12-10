package com.aphelion.terra

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Menghidupkan kembali [TerraMonitorService] setelah perangkat menyala ulang,
 * pembaruan paket, atau pembersihan tugas di perangkat OEM/MIUI, serta memicu
 * alarm uji latar penuh terjadwal via AlarmManager.
 */
class TerraMonitorRestartReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return

        if (action == TerraMonitorService.ACTION_TEST_EMERGENCY_ALARM) {
            val token = intent.getLongExtra(TerraMonitorService.EXTRA_TEST_TOKEN, -1L)
            TerraMonitorService.triggerScheduledTestAlarm(context, token)
            return
        }

        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_LOCKED_BOOT_COMPLETED &&
            action != ACTION_QUICKBOOT_POWERON &&
            action != ACTION_HTC_QUICKBOOT_POWERON &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED &&
            action != TerraMonitorService.ACTION_RESTART_MONITOR
        ) {
            return
        }

        if (!TerraMonitorService.isMonitorEnabled(context) || TerraMonitorService.isRunning) {
            return
        }

        TerraMonitorService.startIfAllowed(context)
    }

    companion object {
        private const val ACTION_QUICKBOOT_POWERON = "android.intent.action.QUICKBOOT_POWERON"
        private const val ACTION_HTC_QUICKBOOT_POWERON = "com.htc.intent.action.QUICKBOOT_POWERON"
    }
}
