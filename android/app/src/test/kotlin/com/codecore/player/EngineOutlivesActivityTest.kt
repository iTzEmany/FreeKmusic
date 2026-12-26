package com.codecore.player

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

    @Test
    fun thePickersAnswerAnErrorWithoutAnActivity() {
        val dart = Dart()
        SaveFileBridge.register(dart)
        assertEquals("no_activity", dart.errorOf("codecore/save", "saveFile", mapOf("path" to "p", "name" to "n")))
    }
}
