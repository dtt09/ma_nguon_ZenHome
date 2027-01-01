package com.example.zenhome_app

import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.res.Configuration
import android.graphics.Color
import android.hardware.display.DisplayManager
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.Display
import androidx.core.content.ContextCompat
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs

class MainActivity : FlutterActivity(), DisplayManager.DisplayListener {
    private val displays by lazy { getSystemService(DISPLAY_SERVICE) as DisplayManager }
    private val power by lazy { getSystemService(POWER_SERVICE) as PowerManager }
    private var networkChannel: MethodChannel? = null
    private var updateChannel: MethodChannel? = null
    private var selfUpdate: SelfUpdateInstaller? = null
    private var resumed = false
    private val powerChanges = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = updateRefreshPreference()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val updater = SelfUpdateInstaller(this)
        selfUpdate = updater
        updateChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zenhome/self_update").also {
            it.setMethodCallHandler(updater::handle)
        }
        networkChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zenhome/network_diagnostics").also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getNetworkStatus" -> result.success(readNetworkStatus())
                    "openNetworkSettings" -> result.success(openNetworkSettings())
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        updateChannel?.setMethodCallHandler(null)
        updateChannel = null
        selfUpdate?.dispose()
        selfUpdate = null
        networkChannel?.setMethodCallHandler(null)
        networkChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @Suppress("DEPRECATION")
    private fun readNetworkStatus(): Map<String, Boolean?> {
        val connectivity = getSystemService(CONNECTIVITY_SERVICE) as ConnectivityManager
        // Provisioning can bind the app to the Hub while Android uses cellular for other apps.
        val network = connectivity.boundNetworkForProcess ?: connectivity.activeNetwork
        val caps = network?.let(connectivity::getNetworkCapabilities)
        val isWifi = caps?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
        val isDirectWifi = isWifi && caps?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == false
        var ssid: String? = null
        if (isDirectWifi) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                ssid = (caps?.transportInfo as? WifiInfo)?.ssid
            }
            if (ssid.isNullOrEmpty() || ssid == WifiManager.UNKNOWN_SSID) {
                // Legacy Wi-Fi info is global. Only use it when there is one Wi-Fi network.
                val wifiNetworks = connectivity.allNetworks.filter { candidate ->
                    val info = connectivity.getNetworkCapabilities(candidate)
                    info?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true &&
                        !info.hasTransport(NetworkCapabilities.TRANSPORT_VPN)
                }
                if (wifiNetworks.singleOrNull() == network) {
                    val wifi = applicationContext.getSystemService(WifiManager::class.java)
                    ssid = try { wifi?.connectionInfo?.ssid } catch (_: SecurityException) { null }
                }
            }
        }
        val name = ssid?.removeSurrounding("\"")
        val privateDns = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && network != null) {
            connectivity.getLinkProperties(network)?.isPrivateDnsActive
        } else null
        return mapOf(
            "hasNetwork" to (network != null),
            "validated" to caps?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED),
            "isWifi" to isWifi,
            "isHubAp" to (name?.startsWith("ZenHome_Setup_") == true || name?.startsWith("ESP32_") == true),
            "privateDnsActive" to privateDns,
        )
    }

    private fun openNetworkSettings(): Boolean {
        for (action in listOf(Settings.ACTION_WIRELESS_SETTINGS, Settings.ACTION_WIFI_SETTINGS, Settings.ACTION_SETTINGS)) {
            try {
                startActivity(Intent(action))
                return true
            } catch (_: ActivityNotFoundException) {
                // Some OEM builds only expose the main settings activity.
            } catch (_: SecurityException) {
                // Managed devices can restrict specific settings pages.
            }
        }
        return false
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        keepBarsTransparent()
        // Set icon contrast for the launch frame. Flutter owns it afterwards,
        // including when the selected app theme differs from the system theme.
        val lightSurface = (resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) !=
            Configuration.UI_MODE_NIGHT_YES
        WindowCompat.getInsetsController(window, window.decorView).apply {
            isAppearanceLightStatusBars = lightSurface
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                isAppearanceLightNavigationBars = lightSurface
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { splashScreenView ->
                splashScreenView.remove()
            }
        }
    }

    override fun onPostResume() {
        super.onPostResume()
        // Flutter's platform plugin restores its legacy layout on resume,
        // while SystemUiMode.edgeToEdge is a no-op before Android 10.
        restoreLegacyEdgeLayout()
    }

    private fun restoreLegacyEdgeLayout() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            // This adds the three layout flags without hiding any system UI
            // or overwriting the icon brightness chosen by Flutter.
            WindowCompat.setDecorFitsSystemWindows(window, false)
        }
    }

    override fun onResume() {
        super.onResume()
        resumed = true
        selfUpdate?.onResume()
        displays.registerDisplayListener(this, null)
        ContextCompat.registerReceiver(
            this, powerChanges, IntentFilter(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
        updateRefreshPreference()
    }

    override fun onPause() {
        resumed = false
        selfUpdate?.onPause()
        displays.unregisterDisplayListener(this)
        unregisterReceiver(powerChanges)
        updateRefreshPreference()
        super.onPause()
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        // An in-app dialog can briefly move focus away while the activity is
        // still visible. Keep the same preference across that transition.
        if (resumed && hasFocus) {
            restoreLegacyEdgeLayout()
            keepBarsTransparent()
            updateRefreshPreference()
        }
    }

    // Older ROMs can restore a black strip or hairline after the IME or
    // another activity loses focus. Never hide the user's navigation buttons.
    @Suppress("DEPRECATION")
    private fun keepBarsTransparent() {
        if (Build.VERSION.SDK_INT < 35 || applicationInfo.targetSdkVersion < 35) {
            if (window.statusBarColor != Color.TRANSPARENT) {
                window.statusBarColor = Color.TRANSPARENT
            }
            if (window.navigationBarColor != Color.TRANSPARENT) {
                window.navigationBarColor = Color.TRANSPARENT
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P &&
                window.navigationBarDividerColor != Color.TRANSPARENT
            ) {
                window.navigationBarDividerColor = Color.TRANSPARENT
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            if (window.isNavigationBarContrastEnforced) window.isNavigationBarContrastEnforced = false
            if (window.isStatusBarContrastEnforced) window.isStatusBarContrastEnforced = false
        }
    }

    override fun onDisplayChanged(displayId: Int) = updateRefreshPreference()
    override fun onDisplayAdded(displayId: Int) = updateRefreshPreference()
    override fun onDisplayRemoved(displayId: Int) = updateRefreshPreference()

    private fun updateRefreshPreference() {
        val display = window.decorView.display
        val preferred = if (resumed && !power.isPowerSaveMode &&
            display != null && display.isValid
        ) {
            preferredMode(display)
        } else {
            null
        }
        val params = window.attributes
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            // Since API 34 this is a seamless rate hint with system arbitration.
            val rate = preferred?.refreshRate?.coerceAtMost(120f) ?: 0f
            if (params.preferredRefreshRate == rate) return
            params.preferredRefreshRate = rate
        } else {
            // On older Android a standalone rate hint applies to the default
            // display mode, which can have a different resolution.
            val modeId = preferred?.modeId ?: 0
            if (params.preferredDisplayModeId == modeId) return
            params.preferredDisplayModeId = modeId
        }
        window.attributes = params
    }

    private fun preferredMode(display: Display): Display.Mode? {
        val current = display.mode
        // OEMs can report nominal 120 Hz as 119.88 or 120.0xx. A display
        // already running at 144/165 Hz should keep its existing policy.
        if (current.refreshRate >= 120.5f) return null
        val best = display.supportedModes.asSequence().filter { mode ->
            mode.physicalWidth == current.physicalWidth &&
                mode.physicalHeight == current.physicalHeight &&
                mode.refreshRate >= 60.5f && mode.refreshRate < 120.5f
        }.maxByOrNull { it.refreshRate } ?: return null
        // Preserve the current mode when equivalent modes differ in HDR support.
        return if (abs(best.refreshRate - current.refreshRate) < 0.01f) current else best
    }
}
