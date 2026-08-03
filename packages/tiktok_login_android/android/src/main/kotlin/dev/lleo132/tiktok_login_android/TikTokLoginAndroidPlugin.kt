package dev.lleo132.tiktok_login_android

import android.content.Context
import android.content.Intent
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.PluginRegistry

internal class TikTokLoginAndroidPlugin(
    private val hostFactory: (Context) -> TikTokLoginPluginHost = { context ->
        TikTokLoginHostApiImpl(context)
    },
    private val setupHostApi: (BinaryMessenger, TikTokLoginHostApi?) -> Unit = { messenger, api ->
        TikTokLoginHostApi.setUp(messenger, api)
    },
) : FlutterPlugin, ActivityAware, PluginRegistry.NewIntentListener {
    private var host: TikTokLoginPluginHost? = null
    private var activityBinding: ActivityPluginBinding? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val host = hostFactory(binding.applicationContext)
        this.host = host
        setupHostApi(binding.binaryMessenger, host)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        detachActivityListener()
        host?.clearForEngineDetach()
        setupHostApi(binding.binaryMessenger, null)
        host = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        detachActivityListener()
        activityBinding = binding
        host?.setActivity(binding.activity)
        binding.addOnNewIntentListener(this)
        host?.handleIntent(binding.activity.intent)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        val binding = activityBinding
        if (binding != null) {
            binding.removeOnNewIntentListener(this)
        }
        activityBinding = null
        host?.clearActivity()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        onAttachedToActivity(binding)
    }

    override fun onDetachedFromActivity() {
        detachActivityListener()
        host?.clearForActivityDetach()
    }

    override fun onNewIntent(intent: Intent): Boolean = host?.handleIntent(intent) ?: false

    private fun detachActivityListener() {
        activityBinding?.removeOnNewIntentListener(this)
        activityBinding = null
    }
}
