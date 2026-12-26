package com.designer1974.goccialu

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.os.Build
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

private const val PREFS = "goccialu_update"

/** Aggiornamento dentro l'app, come in Devoo Radio. */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "goccialu/update")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "cacheDir" -> result.success(cacheDir.path)
                    "installStatus" -> result.success(
                        getSharedPreferences(PREFS, MODE_PRIVATE).getInt("status", -100)
                    )
                    "installApk" -> {
                        val path = call.argument<String>("path") ?: ""
                        Thread {
                            val r = try {
                                installApk(File(path))
                                "ok"
                            } catch (e: Exception) {
                                e.message ?: "errore"
                            }
                            runOnUiThread { result.success(r) }
                        }.start()
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /** Passa l'APK all'installatore di Android, che mostra la conferma "Installa". */
    private fun installApk(file: File) {
        getSharedPreferences(PREFS, MODE_PRIVATE).edit().putInt("status", -100).commit()
        val installer = packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        val id = installer.createSession(params)
        installer.openSession(id).use { session ->
            file.inputStream().use { input ->
                session.openWrite("update.apk", 0, file.length()).use { out ->
                    input.copyTo(out, 256 * 1024)
                    session.fsync(out)
                }
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0)
            val sender = PendingIntent.getBroadcast(
                this, id, Intent(this, InstallReceiver::class.java), flags
            ).intentSender
            session.commit(sender)
        }
    }
}

/** Risposta di Android: apre la conferma e ricorda l'esito per l'app. */
class InstallReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, -999)
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putInt("status", status).apply()
        if (status == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            @Suppress("DEPRECATION")
            val confirm = intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT) ?: return
            confirm.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            try {
                context.startActivity(confirm)
            } catch (e: Exception) {
                Log.e("Goccialu", "conferma installazione", e)
            }
        }
    }
}
