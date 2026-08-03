package dev.lleo132.tiktok_login_android

import android.app.Activity
import android.content.Context
import android.content.Intent
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.BinaryMessenger
import io.mockk.Runs
import io.mockk.every
import io.mockk.just
import io.mockk.mockk
import io.mockk.verify
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

class TikTokLoginAndroidPluginTest {
    private val context = mockk<Context>()
    private val messenger = mockk<BinaryMessenger>()
    private val activity = mockk<Activity>()
    private val activityBinding = mockk<ActivityPluginBinding>(relaxed = true)
    private val flutterBinding = mockk<FlutterPlugin.FlutterPluginBinding>()
    private val host = PluginHostSpy()

    @Test
    fun `registers Pigeon host on engine attach`() {
        every { flutterBinding.applicationContext } returns context
        every { flutterBinding.binaryMessenger } returns messenger
        var registered: TikTokLoginHostApi? = null
        val plugin = TikTokLoginAndroidPlugin(
            hostFactory = { host },
            setupHostApi = { _, api -> registered = api },
        )

        plugin.onAttachedToEngine(flutterBinding)

        assertEquals(host, registered)
    }

    @Test
    fun `attaches Activity, registers new-intent listener and inspects initial intent`() {
        val initialIntent = mockk<Intent>()
        every { flutterBinding.applicationContext } returns context
        every { flutterBinding.binaryMessenger } returns messenger
        every { activityBinding.activity } returns activity
        every { activity.intent } returns initialIntent
        every { activityBinding.addOnNewIntentListener(any()) } just Runs
        val plugin = plugin()

        plugin.onAttachedToActivity(activityBinding)

        assertEquals(activity, host.attachedActivity)
        assertEquals(listOf(initialIntent), host.handledIntents)
        verify(exactly = 1) { activityBinding.addOnNewIntentListener(plugin) }
    }

    @Test
    fun `forwards new intents and preserves the boolean result`() {
        val intent = mockk<Intent>()
        every { flutterBinding.applicationContext } returns context
        every { flutterBinding.binaryMessenger } returns messenger
        every { activityBinding.activity } returns activity
        every { activity.intent } returns mockk()
        every { activityBinding.addOnNewIntentListener(any()) } just Runs
        val plugin = plugin()
        plugin.onAttachedToActivity(activityBinding)
        host.nextHandleResult = true

        assertTrue(plugin.onNewIntent(intent))
        assertEquals(intent, host.handledIntents.last())
    }

    @Test
    fun `configuration detach only clears Activity and keeps host state`() {
        every { flutterBinding.applicationContext } returns context
        every { flutterBinding.binaryMessenger } returns messenger
        every { activityBinding.activity } returns activity
        every { activity.intent } returns mockk()
        every { activityBinding.addOnNewIntentListener(any()) } just Runs
        every { activityBinding.removeOnNewIntentListener(any()) } just Runs
        val plugin = plugin()
        plugin.onAttachedToActivity(activityBinding)

        plugin.onDetachedFromActivityForConfigChanges()

        assertTrue(host.clearedActivity)
        assertFalse(host.clearedForActivityDetach)
        verify(exactly = 1) { activityBinding.removeOnNewIntentListener(plugin) }
    }

    @Test
    fun `final Activity detach fails closed`() {
        every { flutterBinding.applicationContext } returns context
        every { flutterBinding.binaryMessenger } returns messenger
        every { activityBinding.activity } returns activity
        every { activity.intent } returns mockk()
        every { activityBinding.addOnNewIntentListener(any()) } just Runs
        every { activityBinding.removeOnNewIntentListener(any()) } just Runs
        val plugin = plugin()
        plugin.onAttachedToActivity(activityBinding)

        plugin.onDetachedFromActivity()

        assertTrue(host.clearedForActivityDetach)
    }

    @Test
    fun `engine detach unregisters Pigeon and clears host`() {
        every { flutterBinding.applicationContext } returns context
        every { flutterBinding.binaryMessenger } returns messenger
        val registrations = mutableListOf<TikTokLoginHostApi?>()
        val plugin = TikTokLoginAndroidPlugin(
            hostFactory = { host },
            setupHostApi = { _, api -> registrations += api },
        )
        plugin.onAttachedToEngine(flutterBinding)

        plugin.onDetachedFromEngine(flutterBinding)

        assertEquals(listOf(host, null), registrations)
        assertTrue(host.clearedForEngineDetach)
    }

    private fun plugin(): TikTokLoginAndroidPlugin = TikTokLoginAndroidPlugin(
        hostFactory = { host },
        setupHostApi = { _, _ -> },
    ).also { it.onAttachedToEngine(flutterBinding) }
}

private class PluginHostSpy : TikTokLoginPluginHost {
    var attachedActivity: Activity? = null
    var clearedActivity = false
    var clearedForActivityDetach = false
    var clearedForEngineDetach = false
    var nextHandleResult = false
    val handledIntents = mutableListOf<Intent>()

    override fun setActivity(activity: Activity) {
        attachedActivity = activity
    }

    override fun clearActivity() {
        clearedActivity = true
    }

    override fun clearForActivityDetach() {
        clearedForActivityDetach = true
    }

    override fun handleIntent(intent: Intent): Boolean {
        handledIntents += intent
        return nextHandleResult
    }

    override fun clearForEngineDetach() {
        clearedForEngineDetach = true
    }

    override fun initialize(configuration: NativeLoginConfiguration) = Unit

    override fun authorize(
        request: NativeAuthorizationRequest,
        callback: (Result<NativeAuthorizationResult>) -> Unit,
    ) = Unit

    override fun cancelAuthorization(): Boolean = false

    override fun isTikTokInstalled(): Boolean = false

    override fun setDebugLoggingEnabled(enabled: Boolean) = Unit
}
