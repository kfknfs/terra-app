package com.aphelion.terra

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Menghidupkan kembali [TerraMonitorService] setelah perangkat menyala ulang,
 * pembaruan paket, atau pembersihan tugas di perangkat OEM/MIUI selama sesi
 * pengguna masih aktif dan pemantauan latar diaktifkan.
 */
class TerraMonitorRestartReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED &&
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
}
