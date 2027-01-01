package com.example.zenhome_app

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors

/** Only a user-requested update of this installed application may enter a session. */
class SelfUpdateInstaller(private val activity: Activity) {
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private val installer = activity.packageManager.packageInstaller
    private var reply: MethodChannel.Result? = null
    private var sessionId = -1
    private var foreground = false
    private var waitingForPermission = false
    private var pendingUi: (() -> Unit)? = null
    private var callback: PendingIntent? = null
    private val timeout = Runnable { finish("timeout") }

    companion object {
        private const val ACTION = "com.example.zenhome_app.UPDATE_RESULT"
        private var active: SelfUpdateInstaller? = null
    }

    // Explicit, non-exported receiver. Android fills in the session status.
    class Receiver : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action != ACTION) return
            val current = active ?: return
            if (current.sessionId < 0 ||
                intent.getIntExtra(PackageInstaller.EXTRA_SESSION_ID, -1) != current.sessionId) return
            current.onStatus(intent)
        }
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "installSelfUpdate") return result.notImplemented()
        if (active != null) return result.success("busy")
        val path = call.argument<String>("path") ?: return result.success("invalid")
        val hash = call.argument<String>("sha256") ?: return result.success("invalid")
        val build = call.argument<Number>("build")?.toLong() ?: return result.success("invalid")
        if (build <= 0 || !hash.matches(Regex("[a-fA-F0-9]{64}"))) return result.success("invalid")
        active = this
        reply = result
        main.postDelayed(timeout, 5 * 60_000L)
        worker.execute {
            try {
                val file = File(path).canonicalFile
                require(file.parentFile == activity.cacheDir.canonicalFile && file.isFile &&
                    file.name.matches(Regex("zenhome_update_[a-zA-Z0-9._-]+\\.apk")))
                checkPackage(file, build)
                val id = stage(file, hash)
                main.post {
                    if (reply !== result) {
                        abandon(id)
                    } else {
                        sessionId = id
                        if (canInstall()) commit() else whenVisible {
                            waitingForPermission = true
                            activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:${activity.packageName}")))
                        }
                    }
                }
            } catch (_: IllegalArgumentException) {
                main.post { if (reply === result) finish("invalid") }
            } catch (_: Exception) {
                main.post { if (reply === result) finish("failed") }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun checkPackage(file: File, build: Long) {
        val manager = activity.packageManager
        val flags = if (Build.VERSION.SDK_INT >= 28) PackageManager.GET_SIGNING_CERTIFICATES
            else PackageManager.GET_SIGNATURES
        val installed = manager.getPackageInfo(activity.packageName, flags)
        val update = requireNotNull(manager.getPackageArchiveInfo(file.path, flags))
        fun PackageInfo.code() = if (Build.VERSION.SDK_INT >= 28) longVersionCode else versionCode.toLong()
        fun PackageInfo.signers() = if (Build.VERSION.SDK_INT >= 28)
            signingInfo?.apkContentsSigners?.toSet() else signatures?.toSet()
        val trusted = installed.signers()
        require(update.packageName == activity.packageName && update.code() == build && build > installed.code())
        require(!trusted.isNullOrEmpty() && update.signers() == trusted)
    }

    private fun stage(file: File, expected: String): Int {
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL).apply {
            setAppPackageName(activity.packageName)
            setSize(file.length())
            if (Build.VERSION.SDK_INT >= 31) {
                setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
            }
            if (Build.VERSION.SDK_INT >= 33) setPackageSource(PackageInstaller.PACKAGE_SOURCE_DOWNLOADED_FILE)
        }
        val id = installer.createSession(params)
        try {
            val digest = MessageDigest.getInstance("SHA-256")
            installer.openSession(id).use { session ->
                session.openWrite("base.apk", 0, file.length()).use { output ->
                    file.inputStream().use { input ->
                        val buffer = ByteArray(128 * 1024)
                        while (true) {
                            val count = input.read(buffer)
                            if (count < 0) break
                            digest.update(buffer, 0, count)
                            output.write(buffer, 0, count)
                        }
                    }
                    session.fsync(output)
                }
            }
            // Verify the actual bytes staged for installation, including cached downloads.
            val hash = digest.digest().joinToString("") { "%02x".format(it) }
            require(hash.equals(expected, ignoreCase = true))
            return id
        } catch (error: Exception) {
            abandon(id)
            throw error
        }
    }

    private fun canInstall() = Build.VERSION.SDK_INT < 26 || activity.packageManager.canRequestPackageInstalls()

    private fun commit() {
        try {
            val intent = Intent(activity, Receiver::class.java).setAction(ACTION)
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
            val status = PendingIntent.getBroadcast(activity, sessionId, intent, flags)
            callback = status
            installer.openSession(sessionId).use { it.commit(status.intentSender) }
        } catch (_: Exception) {
            finish("failed")
        }
    }

    @Suppress("DEPRECATION")
    private fun onStatus(intent: Intent) {
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_SUCCESS -> finish("success")
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                val prompt = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT) ?: return finish("failed")
                whenVisible { activity.startActivity(prompt) }
            }
            PackageInstaller.STATUS_FAILURE_ABORTED -> finish("cancelled")
            PackageInstaller.STATUS_FAILURE_BLOCKED -> finish("blocked")
            PackageInstaller.STATUS_FAILURE_STORAGE -> finish("storage")
            PackageInstaller.STATUS_FAILURE_INVALID, PackageInstaller.STATUS_FAILURE_CONFLICT -> finish("invalid")
            else -> finish("failed")
        }
    }

    private fun whenVisible(action: () -> Unit) {
        if (!foreground) {
            pendingUi = action
            return
        }
        try {
            action()
        } catch (_: Exception) {
            finish("failed")
        }
    }

    fun onResume() {
        foreground = true
        if (waitingForPermission) {
            waitingForPermission = false
            if (canInstall()) commit() else finish("permission")
        } else {
            val action = pendingUi ?: return
            pendingUi = null
            whenVisible(action)
        }
    }

    fun onPause() { foreground = false }

    private fun abandon(id: Int) {
        if (id >= 0) runCatching { installer.abandonSession(id) }
    }

    private fun finish(status: String) {
        val result = reply ?: return
        reply = null
        if (active === this) active = null
        main.removeCallbacks(timeout)
        waitingForPermission = false
        pendingUi = null
        callback?.cancel()
        callback = null
        if (status != "success") abandon(sessionId)
        sessionId = -1
        result.success(status)
    }

    fun dispose() {
        finish("cancelled")
        worker.shutdown()
    }
}
