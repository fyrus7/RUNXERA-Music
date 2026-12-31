// Between the page's player and Android's media controls. The page tells Android what plays
// (window.LooptoneAndroid.update); the notification and lock screen buttons, and unplugged
// headphones, reach the page's player through window.looptoneMedia (apps/ui/src/player/androidMedia.ts).
// The page also says when it shows, which ends the splash screen (Splash.kt).
package app.looptone

import android.app.Activity
import android.content.Context
import android.content.Intent
import java.lang.ref.WeakReference
import android.os.Handler
import android.os.Looper
import android.webkit.JavascriptInterface
import android.webkit.WebView
import org.json.JSONObject

object MediaBridge {
    private val main = Handler(Looper.getMainLooper())
    private var webView: WebView? = null
    private var context: Context? = null

    /** Called once the app's webview exists: from then on its pages can reach Android. */
    fun attach(view: WebView, activity: Activity) {
        webView = view
        context = view.context.applicationContext
        view.addJavascriptInterface(PageSide(activity), "LooptoneAndroid")
    }

    /** Hand a button press to the page's player: play, pause, next or previous. */
    fun send(action: String) {
        val quoted = JSONObject.quote(action)
        main.post { webView?.evaluateJavascript("window.looptoneMedia?.($quoted)", null) }
    }

    /** What the page calls. Its methods run on a background thread of the webview's. */
    private class PageSide(activity: Activity) {
        private val host = WeakReference(activity)
        @Volatile private var exiting = false

        @JavascriptInterface
        fun exitApp() {
            if (exiting) return
            exiting = true
            main.post {
                val activity = host.get() ?: return@post
                if (activity.isFinishing || activity.isDestroyed) return@post
                PlaybackService.stop(activity.applicationContext)
                try {
                    activity.startActivity(Intent(Intent.ACTION_MAIN).apply {
                        addCategory(Intent.CATEGORY_HOME)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    })
                } catch (_: android.content.ActivityNotFoundException) {
                    activity.moveTaskToBack(true)
                } catch (_: SecurityException) {
                    activity.moveTaskToBack(true)
                }
                activity.finishAndRemoveTask()
            }
        }

        @JavascriptInterface
        fun probe(action: String, ip: String): String {
            val app = context ?: return """{"error":"Open the app again."}"""
            val permission = "android.permission.ACCESS_LOCAL_NETWORK"
            if (action != "stop" && android.os.Build.VERSION.SDK_INT >= 37 &&
                app.applicationInfo.targetSdkVersion >= 37 &&
                app.checkSelfPermission(permission) != android.content.pm.PackageManager.PERMISSION_GRANTED) {
                if (action == "permission") main.post {
                    (webView?.context as? android.app.Activity)?.requestPermissions(arrayOf(permission), 4519)
                }
                return """{"permission":true,"error":"Allow Local network access in Android, then tap Refresh."}"""
            }
            if (action == "start") {
                try {
                    app.resources.openRawResource(R.raw.rx_test).use {
                        NetworkProbe.installTone(it.readBytes())
                    }
                } catch (_: Exception) {
                    return """{"error":"Test audio unavailable."}"""
                }
            }
            val reply = if (action.startsWith("share:")) {
                NetworkProbe.share(ip, java.io.File(app.filesDir, "looptone/data/downloads"),
                    action.substring(6), app.cacheDir, GarminEncoder(app, app.noBackupFilesDir))
            } else NetworkProbe.command(action, ip)
            val status = JSONObject(reply)
            val sharing = status.has("preparing") || status.optInt("count", 0) > 0
            main.post { webView?.keepScreenOn = sharing }
            return reply
        }

        /** The page's first screen is there: the splash screen may go. */
        @JavascriptInterface
        fun shown() {
            main.post { Splash.end() }
        }

        @JavascriptInterface
        fun update(json: String) {
            val state = JSONObject(json)
            val context = context ?: return
            main.post {
                if (exiting) return@post
                if (!state.optBoolean("hasTrack")) {
                    PlaybackService.stop(context)
                    return@post
                }
                PlaybackService.show(
                    context,
                    NowPlaying(
                        title = state.optString("title"),
                        artist = state.optString("artist"),
                        artworkUrl = state.optString("artworkUrl"),
                        playing = state.optBoolean("playing"),
                    ),
                )
            }
        }
    }
}
