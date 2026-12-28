package org.loli.miru_anime

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.net.Uri
import android.os.Bundle
import android.os.SystemClock
import android.view.Gravity
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.ProgressBar
import android.widget.Toast

/**
 * Shows a web page on a television: many have no browser, and web pages are not made
 * for a remote control. The arrows move a pointer, that scrolls the page at its edges,
 * and OK clicks.
 *
 * With a callback scheme, the activity closes when the page goes to an address with that
 * scheme, and returns the address as the data of the result.
 */
class TvWebActivity : Activity() {
    companion object {
        private const val EXTRA_CALLBACK_SCHEME = "callbackScheme"

        fun intent(context: Context, url: String, callbackScheme: String?): Intent =
            Intent(context, TvWebActivity::class.java)
                .setData(Uri.parse(url))
                .putExtra(EXTRA_CALLBACK_SCHEME, callbackScheme)
    }

    private lateinit var webView: WebView
    private lateinit var pointer: PointerView
    private var callbackScheme: String? = null
    private var clickStartedAt = 0L

    @SuppressLint("SetJavaScriptEnabled") // The login pages need it.
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        callbackScheme = intent.getStringExtra(EXTRA_CALLBACK_SCHEME)

        val progress = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal)
        webView = WebView(this).apply {
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.useWideViewPort = true
            settings.loadWithOverviewMode = true
            settings.allowFileAccess = false
            settings.allowContentAccess = false
            webViewClient = PageClient()
            webChromeClient = object : WebChromeClient() {
                override fun onProgressChanged(view: WebView, newProgress: Int) {
                    progress.progress = newProgress
                    progress.visibility = if (newProgress < 100) View.VISIBLE else View.GONE
                }
            }
            setDownloadListener { _, _, _, _, _ ->
                Toast.makeText(
                    this@TvWebActivity,
                    "Scarica questo file da un telefono o da un computer",
                    Toast.LENGTH_LONG,
                ).show()
            }
        }
        pointer = PointerView(this)

        setContentView(
            FrameLayout(this).apply {
                val fill = FrameLayout.LayoutParams.MATCH_PARENT
                addView(webView, FrameLayout.LayoutParams(fill, fill))
                addView(pointer, FrameLayout.LayoutParams(fill, fill))
                addView(
                    progress,
                    FrameLayout.LayoutParams(fill, FrameLayout.LayoutParams.WRAP_CONTENT, Gravity.TOP),
                )
            },
        )
        webView.requestFocus()

        val restored = savedInstanceState?.let(webView::restoreState)
        if (restored == null) webView.loadUrl(intent.dataString!!)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        webView.saveState(outState)
    }

    override fun onPause() {
        webView.onPause()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        webView.onResume()
    }

    override fun onDestroy() {
        webView.destroy()
        super.onDestroy()
    }

    // The keys go to the pointer before the page can use them to move its own focus.
    // While the on-screen keyboard is open, it receives the arrows and OK by itself.
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (event.flags and KeyEvent.FLAG_SOFT_KEYBOARD != 0) return super.dispatchKeyEvent(event)
        when (event.keyCode) {
            KeyEvent.KEYCODE_DPAD_LEFT -> move(event, -1, 0)
            KeyEvent.KEYCODE_DPAD_RIGHT -> move(event, 1, 0)
            KeyEvent.KEYCODE_DPAD_UP -> move(event, 0, -1)
            KeyEvent.KEYCODE_DPAD_DOWN -> move(event, 0, 1)
            KeyEvent.KEYCODE_DPAD_CENTER,
            KeyEvent.KEYCODE_ENTER,
            KeyEvent.KEYCODE_NUMPAD_ENTER,
            KeyEvent.KEYCODE_BUTTON_A,
            -> click(event)
            KeyEvent.KEYCODE_BACK -> if (event.action == KeyEvent.ACTION_UP) goBack()
            else -> return super.dispatchKeyEvent(event)
        }
        return true
    }

    /** Moves the pointer, faster while the key is held, or scrolls the page at the edges. */
    private fun move(event: KeyEvent, x: Int, y: Int) {
        if (event.action != KeyEvent.ACTION_DOWN) return
        val density = resources.displayMetrics.density
        val step = density * minOf(12 + event.repeatCount * 3, 48)
        val moved = pointer.moveBy(x * step, y * step)
        if (moved) return
        val scroll = (step * 2).toInt()
        if (webView.canScrollVertically(y) && y != 0) webView.scrollBy(0, y * scroll)
        if (webView.canScrollHorizontally(x) && x != 0) webView.scrollBy(x * scroll, 0)
    }

    private fun click(event: KeyEvent) {
        if (event.repeatCount > 0) return
        if (event.action == KeyEvent.ACTION_DOWN) clickStartedAt = SystemClock.uptimeMillis()
        val action =
            if (event.action == KeyEvent.ACTION_DOWN) MotionEvent.ACTION_DOWN else MotionEvent.ACTION_UP
        val touch = MotionEvent.obtain(
            clickStartedAt,
            SystemClock.uptimeMillis(),
            action,
            pointer.pointerX,
            pointer.pointerY,
            0,
        )
        touch.source = InputDevice.SOURCE_TOUCHSCREEN
        webView.dispatchTouchEvent(touch)
        touch.recycle()
    }

    private fun goBack() {
        if (webView.canGoBack()) webView.goBack() else finish()
    }

    private inner class PageClient : WebViewClient() {
        private var isDone = false

        override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
            if (finishWith(request.url)) return true
            // The links to other apps can't be opened here.
            return request.url.scheme != "https" && request.url.scheme != "http"
        }

        // Some versions of the WebView don't ask about the redirects that follow a form.
        override fun onPageStarted(view: WebView, url: String, favicon: Bitmap?) {
            finishWith(Uri.parse(url))
        }

        private fun finishWith(url: Uri): Boolean {
            if (callbackScheme == null || url.scheme != callbackScheme) return false
            if (!isDone) {
                isDone = true
                setResult(RESULT_OK, Intent().setData(url))
                finish()
            }
            return true
        }
    }
}

/** The pointer that the remote control moves over the page. */
private class PointerView(context: Context) : View(context) {
    private val density = resources.displayMetrics.density
    private val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.argb(160, 168, 85, 247) }
    private val border = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = 2 * density
        color = Color.WHITE
        setShadowLayer(3 * density, 0f, 0f, Color.BLACK)
    }

    var pointerX = 0f
        private set
    var pointerY = 0f
        private set

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        // It starts at the center. The on-screen keyboard can make the page smaller.
        pointerX = if (oldw == 0) w / 2f else pointerX.coerceIn(0f, w - 1f)
        pointerY = if (oldh == 0) h / 2f else pointerY.coerceIn(0f, h - 1f)
    }

    /** Returns false if the pointer was already at that edge. */
    fun moveBy(x: Float, y: Float): Boolean {
        val newX = (pointerX + x).coerceIn(0f, maxOf(width - 1f, 0f))
        val newY = (pointerY + y).coerceIn(0f, maxOf(height - 1f, 0f))
        if (newX == pointerX && newY == pointerY) return false
        pointerX = newX
        pointerY = newY
        invalidate()
        return true
    }

    override fun onDraw(canvas: Canvas) {
        canvas.drawCircle(pointerX, pointerY, 9 * density, fill)
        canvas.drawCircle(pointerX, pointerY, 9 * density, border)
    }
}
