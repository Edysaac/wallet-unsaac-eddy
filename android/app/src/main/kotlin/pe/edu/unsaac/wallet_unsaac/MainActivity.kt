package pe.edu.unsaac.wallet_unsaac

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.pm.ApplicationInfo

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wallet_unsaac/debug_trust")
            .setMethodCallHandler { call, result ->
                if (call.method != "workstationRoot") {
                    result.notImplemented()
                } else if ((applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) == 0) {
                    result.success(null)
                } else {
                    // El recurso solo existe en src/localDebug, ignorado por Git.
                    val id = resources.getIdentifier("workstation_root", "raw", packageName)
                    if (id == 0) {
                        result.success(null)
                    } else {
                        try {
                            resources.openRawResource(id).use { result.success(it.readBytes()) }
                        } catch (_: Exception) {
                            result.error("local_certificate", "No se pudo leer el certificado local", null)
                        }
                    }
                }
            }
    }
}
