package com.feiniu.music

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel

/** 通过启用 / 禁用 AndroidManifest 中的 activity-alias 切换桌面图标。 */
class AppIconPlugin : FlutterPlugin {
    private var channel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.feiniu.music/app_icon").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "getIcon" -> result.success(currentIcon(context))
                    "setIcon" -> {
                        val id = call.argument<String>("id")
                        if (id == null || id !in aliases) {
                            result.error("unknown_icon", "未知图标：$id", null)
                        } else {
                            setIcon(context, id)
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    /** 清单中只有 default 默认启用，其余 alias 只有被显式启用后才算当前图标。 */
    private fun currentIcon(context: Context): String {
        val packageManager = context.packageManager
        return aliases.entries.firstOrNull { (_, alias) ->
            packageManager.getComponentEnabledSetting(component(context, alias)) ==
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        }?.key ?: DEFAULT_ID
    }

    /** 先启用目标再禁用其余，保证桌面始终至少有一个入口。 */
    private fun setIcon(context: Context, id: String) {
        val packageManager = context.packageManager
        packageManager.setComponentEnabledSetting(
            component(context, aliases.getValue(id)),
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP
        )
        aliases.filterKeys { it != id }.values.forEach { alias ->
            packageManager.setComponentEnabledSetting(
                component(context, alias),
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                PackageManager.DONT_KILL_APP
            )
        }
    }

    /** alias 以 namespace 解析，不随 applicationId 覆盖（如汽水兼容包）变化。 */
    private fun component(context: Context, alias: String) =
        ComponentName(context.packageName, "com.feiniu.music.$alias")

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    private companion object {
        const val DEFAULT_ID = "default"
        val aliases = linkedMapOf(
            "default" to "LauncherDefault",
            "wave" to "LauncherWave",
            "vinyl" to "LauncherVinyl",
            "headphones" to "LauncherHeadphones",
            "nas" to "LauncherNas",
            "wing" to "LauncherWing",
            "mascot" to "LauncherMascot",
        )
    }
}
