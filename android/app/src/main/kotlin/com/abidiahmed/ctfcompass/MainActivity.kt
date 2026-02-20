package com.ahmed.ctfevents

import android.os.Build
import android.os.Bundle
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Enable edge-to-edge display using the recommended approach for Android 15
        WindowCompat.setDecorFitsSystemWindows(window, false)
        
        // Use WindowInsetsControllerCompat for non-deprecated controls of system bars
        val controller = WindowInsetsControllerCompat(window, window.decorView)
        
        // Make navigation and status bar icons contrast with background
        controller.isAppearanceLightStatusBars = !isDarkMode()
        controller.isAppearanceLightNavigationBars = !isDarkMode()
    }
    
    // Simple check to determine if dark mode is active
    private fun isDarkMode(): Boolean {
        return resources.configuration.uiMode and 
            android.content.res.Configuration.UI_MODE_NIGHT_MASK == 
            android.content.res.Configuration.UI_MODE_NIGHT_YES
    }
} 