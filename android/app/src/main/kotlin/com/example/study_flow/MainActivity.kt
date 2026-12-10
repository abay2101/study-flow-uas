package com.example.study_flow

import android.os.Build
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onResume() {
        super.onResume()
        updateRefreshRatePreference()
    }

    @Suppress("DEPRECATION")
    private fun updateRefreshRatePreference() {
        val screen = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display
        } else {
            windowManager.defaultDisplay
        } ?: return

        val currentMode = screen.mode
        val preferredRate = screen.supportedModes
            .filter { mode ->
                mode.physicalWidth == currentMode.physicalWidth &&
                    mode.physicalHeight == currentMode.physicalHeight &&
                    mode.refreshRate <= 90.1f
            }
            .maxOfOrNull { it.refreshRate } ?: 0f

        val params = window.attributes
        if (params.preferredRefreshRate != preferredRate) {
            params.preferredRefreshRate = preferredRate
            window.attributes = params
        }
    }
}
