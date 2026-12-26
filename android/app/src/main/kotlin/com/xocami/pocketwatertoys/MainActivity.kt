package com.xocami.pocketwatertoys

import android.os.Bundle
import android.preference.PreferenceManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // Restricted data processing for every ad request. The ad SDK reads this key
        // from the default preferences, which have no replacement outside androidx.
        @Suppress("DEPRECATION")
        PreferenceManager.getDefaultSharedPreferences(this).edit().putInt("gad_rdp", 1).apply()
        super.onCreate(savedInstanceState)
    }
}
