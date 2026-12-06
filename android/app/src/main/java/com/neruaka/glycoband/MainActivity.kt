package com.neruaka.glycoband

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.view.WindowInsets
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

class MainActivity : Activity() {
    private lateinit var status: TextView

    private val observer: (BridgeStatus.Snapshot) -> Unit = { s ->
        status.text = "Service: ${if (s.running) "running" else "stopped"}\n" +
            "Nodes: ${s.nodes}\n" +
            "Permission: ${s.permission}\n" +
            "Last send: ${s.lastSend}"
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val pad = (16 * resources.displayMetrics.density).toInt()
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(pad, pad, pad, pad)
            // Edge-to-edge (targetSdk 35): keep content clear of the system bars and cutout.
            setOnApplyWindowInsetsListener { v, insets ->
                val (top, bottom) = if (Build.VERSION.SDK_INT >= 30) {
                    val i = insets.getInsets(WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout())
                    i.top to i.bottom
                } else {
                    @Suppress("DEPRECATION")
                    insets.systemWindowInsetTop to insets.systemWindowInsetBottom
                }
                v.setPadding(pad, pad + top, pad, pad + bottom)
                insets
            }
        }
        status = TextView(this).apply { textSize = 16f }
        val start = Button(this).apply {
            text = "Start"
            setOnClickListener {
                requestNotificationPermission()
                BridgeService.start(this@MainActivity)
            }
        }
        val stop = Button(this).apply {
            text = "Stop"
            setOnClickListener { BridgeService.stop(this@MainActivity) }
        }
        val now = Button(this).apply {
            text = "Send now"
            setOnClickListener { BridgeService.sendNow(this@MainActivity) }
        }
        listOf(status, start, stop, now).forEach { root.addView(it) }
        DebugActions.install(this, root)
        setContentView(root)
    }

    override fun onStart() {
        super.onStart()
        BridgeStatus.observe(observer)
    }

    override fun onStop() {
        BridgeStatus.unobserve(observer)
        super.onStop()
    }

    private fun requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
        }
    }
}
