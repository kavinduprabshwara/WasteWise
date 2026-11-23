package lk.wastewise.wastewise

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val mapsPackage = "com.google.android.apps.maps"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "lk.wastewise/navigation")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasGoogleMaps" -> result.success(packageManager.getLaunchIntentForPackage(mapsPackage) != null)
                    "openGoogleMaps" -> {
                        val uri = (call.arguments as? String)?.let { Uri.parse(it) }
                        if (uri == null || uri.scheme != "https" || uri.host != "www.google.com" ||
                            uri.path?.startsWith("/maps/") != true) {
                            result.error("invalid-url", "A Google Maps URL is required.", null)
                        } else {
                            try {
                                startActivity(Intent(Intent.ACTION_VIEW, uri).apply {
                                    setPackage(mapsPackage)
                                    addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                                })
                                result.success(true)
                            } catch (_: ActivityNotFoundException) {
                                result.success(false)
                            } catch (_: SecurityException) {
                                result.success(false)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
