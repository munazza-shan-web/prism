package com.example.brick_breaker

import android.content.ActivityNotFoundException
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val clips = mutableMapOf<String, Int>()
    private val ready = mutableSetOf<Int>()
    private var effects: SoundPool? = null
    private var soundtrack: MediaPlayer? = null
    private var foreground = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()
        val pool = SoundPool.Builder().setMaxStreams(3).setAudioAttributes(attributes).build()
        effects = pool
        pool.setOnLoadCompleteListener { _, id, status -> if (status == 0) ready.add(id) }
        val loader = flutterEngine.dartExecutor
        val flutterAssets = io.flutter.FlutterInjector.instance().flutterLoader()
        val names = listOf("button", "paddle", "hit", "broken", "lost", "complete")
        for (name in names) {
            val path = flutterAssets.getLookupKeyForAsset("assets/sounds/$name.wav")
            assets.openFd(path).use { clips[name] = pool.load(it, 1) }
        }
        MethodChannel(loader.binaryMessenger, "prism_breaker/platform")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sound" -> {
                        val id = clips[call.arguments as? String]
                        if (foreground && id != null && id in ready) {
                            pool.play(id, .65f, .65f, 1, 0, 1f)
                        }
                        result.success(true)
                    }
                    "music" -> {
                        if (call.arguments == true && foreground) {
                            if (soundtrack == null) {
                                val path = flutterAssets.getLookupKeyForAsset("assets/sounds/music.wav")
                                val player = MediaPlayer()
                                try {
                                    player.setAudioAttributes(attributes)
                                    assets.openFd(path).use { player.setDataSource(it.fileDescriptor, it.startOffset, it.length) }
                                    player.prepare()
                                    player.isLooping = true
                                    player.setVolume(.38f, .38f)
                                    soundtrack = player
                                } catch (_: java.io.IOException) {
                                    player.release()
                                }
                            }
                            soundtrack?.start()
                        } else {
                            soundtrack?.pause()
                        }
                        result.success(true)
                    }
                    "email" -> {
                        val address = call.argument<String>("address").orEmpty()
                        val subject = Uri.encode(call.argument<String>("subject").orEmpty())
                        val body = Uri.encode(call.argument<String>("body").orEmpty())
                        val intent = Intent(Intent.ACTION_SENDTO,
                            Uri.parse("mailto:${Uri.encode(address, "@")}?subject=$subject&body=$body"))
                        try {
                            startActivity(intent)
                            result.success(true)
                        } catch (_: ActivityNotFoundException) {
                            result.success(false)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onResume() {
        super.onResume()
        foreground = true
        effects?.autoResume()
    }

    override fun onPause() {
        foreground = false
        soundtrack?.pause()
        effects?.autoPause()
        super.onPause()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "prism_breaker/platform")
            .setMethodCallHandler(null)
        soundtrack?.release()
        soundtrack = null
        effects?.release()
        effects = null
        ready.clear()
        clips.clear()
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
