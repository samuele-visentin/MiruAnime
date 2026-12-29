package org.loli.miru_anime

import android.app.UiModeManager
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    /** Waits for the page that is open in [TvWebActivity]. */
    private var webPageResult: MethodChannel.Result? = null

    // Whether the splash screen of the system is gone.
    private var isSplashOver = false
    private var splashResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Android would fade out the logo over the animation that starts from it.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener {
                it.remove()
                // Its last frame may still be on the screen.
                val view = window.decorView
                view.postOnAnimation { view.postOnAnimation(::endSplash) }
            }
        } else {
            isSplashOver = true
        }
    }

    private fun endSplash() {
        isSplashOver = true
        splashResult?.success(null)
        splashResult = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "miru_anime/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isTv" -> result.success(isTv())
                    "waitForSplash" -> if (isSplashOver) {
                        result.success(null)
                    } else {
                        splashResult = result
                    }
                    "openWebPage" -> openWebPage(
                        call.argument<String>("url")!!,
                        call.argument<String>("callbackScheme"),
                        result,
                    )
                    else -> result.notImplemented()
                }
            }
    }

    private fun openWebPage(url: String, callbackScheme: String?, result: MethodChannel.Result) {
        // Only one page at a time can be open.
        webPageResult?.success(null)
        webPageResult = result
        @Suppress("DEPRECATION") // FlutterActivity has no newer way to do this.
        startActivityForResult(TvWebActivity.intent(this, url, callbackScheme), WEB_PAGE_REQUEST)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == WEB_PAGE_REQUEST) {
            // There is no address if the user closed the page.
            webPageResult?.success(data?.dataString)
            webPageResult = null
        } else {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    private fun isTv(): Boolean {
        val uiMode = getSystemService(Context.UI_MODE_SERVICE) as UiModeManager
        return uiMode.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION ||
            packageManager.hasSystemFeature("android.software.leanback")
    }

    private companion object {
        const val WEB_PAGE_REQUEST = 4201
    }
}
