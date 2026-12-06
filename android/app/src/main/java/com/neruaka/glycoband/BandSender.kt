package com.neruaka.glycoband

import android.content.Context
import android.util.Log
import com.xiaomi.xms.wearable.Wearable
import com.xiaomi.xms.wearable.auth.Permission
import com.xiaomi.xms.wearable.node.Node

/**
 * Wraps the XMS SDK: connected node -> DEVICE_MANAGER permission -> launch band app -> send.
 * Callbacks of the SDK arrive on the main thread.
 */
class BandSender(context: Context) {
    private val app = context.applicationContext
    private val nodeApi by lazy { Wearable.getNodeApi(app) }
    private val authApi by lazy { Wearable.getAuthApi(app) }
    private val messageApi by lazy { Wearable.getMessageApi(app) }

    /** Result of one full attempt. [error] is null on success. */
    class Result(val error: String?) {
        val ok get() = error == null
    }

    fun send(reading: GlucoseReading, onDone: (Result) -> Unit) {
        Log.i(TAG, "send start ts=${reading.ts}")
        nodeApi.getConnectedNodes()
            .addOnSuccessListener { nodes ->
                Log.i(TAG, "nodes=${nodes.size} ${nodes.joinToString { describe(it) }}")
                BridgeStatus.update { it.copy(nodes = "${nodes.size} (${nodes.joinToString { n -> describe(n) }})") }
                val node = nodes.firstOrNull()
                if (node == null) fail("no connected node", onDone) else ensurePermission(node, reading, onDone)
            }
            .addOnFailureListener { fail("getConnectedNodes", it, onDone) }
    }

    private fun ensurePermission(node: Node, reading: GlucoseReading, onDone: (Result) -> Unit) {
        authApi.checkPermission(node.id, Permission.DEVICE_MANAGER)
            .addOnSuccessListener { granted ->
                Log.i(TAG, "checkPermission DEVICE_MANAGER=$granted")
                if (granted == true) {
                    BridgeStatus.update { it.copy(permission = "granted") }
                    launch(node, reading, onDone)
                } else {
                    Log.i(TAG, "requestPermission DEVICE_MANAGER (a dialog may appear)")
                    BridgeStatus.update { it.copy(permission = "requesting") }
                    authApi.requestPermission(node.id, Permission.DEVICE_MANAGER)
                        .addOnSuccessListener { perms ->
                            val names = perms.joinToString { it.name }
                            Log.i(TAG, "requestPermission granted=[$names]")
                            if (perms.any { it.name == Permission.DEVICE_MANAGER.name }) {
                                BridgeStatus.update { it.copy(permission = "granted") }
                                launch(node, reading, onDone)
                            } else {
                                BridgeStatus.update { it.copy(permission = "denied") }
                                fail("permission not granted", onDone)
                            }
                        }
                        .addOnFailureListener {
                            BridgeStatus.update { s -> s.copy(permission = "failed") }
                            fail("requestPermission", it, onDone)
                        }
                }
            }
            .addOnFailureListener { fail("checkPermission", it, onDone) }
    }

    private fun launch(node: Node, reading: GlucoseReading, onDone: (Result) -> Unit) {
        nodeApi.launchWearApp(node.id, BAND_PACKAGE)
            .addOnSuccessListener {
                Log.i(TAG, "launchWearApp ok")
                transmit(node, reading, onDone)
            }
            .addOnFailureListener { fail("launchWearApp", it, onDone) }
    }

    private fun transmit(node: Node, reading: GlucoseReading, onDone: (Result) -> Unit) {
        val payload = reading.toJson().toByteArray(Charsets.UTF_8)
        messageApi.sendMessage(node.id, payload)
            .addOnSuccessListener {
                Log.i(TAG, "sendMessage ok bytes=${payload.size}")
                onDone(Result(null))
            }
            .addOnFailureListener { fail("sendMessage", it, onDone) }
    }

    private fun fail(step: String, e: Exception, onDone: (Result) -> Unit) =
        fail("$step: ${e.javaClass.simpleName}: ${e.message}", onDone)

    private fun fail(msg: String, onDone: (Result) -> Unit) {
        Log.w(TAG, "send failed: $msg")
        onDone(Result(msg))
    }

    private fun describe(n: Node) = "${n.name}/${mask(n.id)}"

    private fun mask(id: String?) = if (id == null || id.length <= 4) "****" else id.take(2) + "***" + id.takeLast(2)

    companion object {
        const val TAG = "GlycoBridge"
        const val BAND_PACKAGE = "com.neruaka.glycoband"
    }
}
