package com.codecore.player

import android.app.Activity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.nio.ByteBuffer
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Test

/** With the engine alive and the activity gone: buttons are delivered or kept, dialogs never hang. */
class EngineOutlivesActivityTest {
    /** Plays Dart: [answer] replies to what Kotlin sends; [handlers] receive what Dart would send. */
    private class Dart(private val answer: (BinaryMessenger.BinaryReply) -> Unit = {}) : BinaryMessenger {
        val handlers = mutableMapOf<String, BinaryMessenger.BinaryMessageHandler>()
        override fun send(channel: String, message: ByteBuffer?) {}
        override fun send(channel: String, message: ByteBuffer?, callback: BinaryMessenger.BinaryReply?) {
            answer(callback!!)
        }
        override fun setMessageHandler(channel: String, handler: BinaryMessenger.BinaryMessageHandler?) {
            if (handler != null) handlers[channel] = handler
        }

        /** The error code Kotlin answers to [method], null when it succeeds. */
        fun errorOf(channel: String, method: String, args: Any): String? {
            var code: String? = "never answered"
            val message = StandardMethodCodec.INSTANCE.encodeMethodCall(MethodCall(method, args)).apply { flip() }
            handlers.getValue(channel).onMessage(message) { reply ->
                reply!!.flip()
                code = try {
                    StandardMethodCodec.INSTANCE.decodeEnvelope(reply)
                    null
                } catch (e: io.flutter.plugin.common.FlutterException) {
                    e.code
                }
            }
            return code
        }
    }

    @After
    fun reset() {
        ShareBridge.channel = null
        for (bridge in listOf(MediaDeleteBridge, SaveFileBridge, CompanionResume)) set(bridge, null)
    }

    private fun press(dart: Dart?): Pair<Int, Int> {
        ShareBridge.channel = dart?.let { MethodChannel(it, "codecore/share") }
        var delivered = 0
        var warned = 0
        ShareBridge.deliver("offerAction", null, warn = { warned++ }) { delivered++ }
        return delivered to warned
    }

    @Test
    fun aButtonWithoutDartClearsNothingAndIsLogged() = assertEquals(0 to 1, press(null))

    @Test
    fun aButtonDartAnsweredClearsTheNotification() {
        val ok = StandardMethodCodec.INSTANCE.encodeSuccessEnvelope(null)
        assertEquals(1 to 0, press(Dart { reply -> ok.flip(); reply.reply(ok) }))
    }

    @Test
    fun aButtonNobodyListensToClearsNothing() = assertEquals(0 to 1, press(Dart { it.reply(null) }))

    @Test
    fun aButtonForADeadEngineClearsNothing() = assertEquals(0 to 0, press(Dart()))

    private class Screen(private val finishing: Boolean) : Activity() {
        override fun isFinishing() = finishing
        override fun getWindow(): android.view.Window? = null
    }

    private class Answer : MethodChannel.Result {
        var value: Any? = "never answered"
        override fun success(result: Any?) { value = result }
        override fun error(code: String, message: String?, details: Any?) { value = code }
        override fun notImplemented() { value = "notImplemented" }
    }

    private fun set(bridge: Any, value: Any?) =
        bridge.javaClass.getDeclaredField("pending").apply { isAccessible = true }.set(bridge, value)

    /** A dialog is up: what [bridge] holds. No public way in without the system's classes. */
    private fun waiting(bridge: Any, value: (Answer) -> Any): Answer {
        val answer = Answer()
        set(bridge, value(answer))
        return answer
    }

    @Test
    fun aRecreatedActivityLeavesTheDialogsWaiting() {
        val bridges = EngineBridges()
        val first = Screen(finishing = false)
        bridges.attach(first)
        val asked = listOf(
            waiting(MediaDeleteBridge) { it }, waiting(SaveFileBridge) { it },
            waiting(CompanionResume) { "AA" to it })
        bridges.detach(first)
        assertEquals(List(3) { "never answered" }, asked.map { it.value })

        val last = Screen(finishing = true)
        bridges.attach(last)
        bridges.detach(first) // an old activity going away late changes nothing
        assertEquals("never answered", asked[0].value)
        bridges.detach(last)
        assertEquals(listOf("failed", "failed", false), asked.map { it.value })
    }

    @Test
    fun thePickersAnswerAnErrorWithoutAnActivity() {
        val dart = Dart()
        SaveFileBridge.register(dart)
        assertEquals("no_activity", dart.errorOf("codecore/save", "saveFile", mapOf("path" to "p", "name" to "n")))
    }
}
