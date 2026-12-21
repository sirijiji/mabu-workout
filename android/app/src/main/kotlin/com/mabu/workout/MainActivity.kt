package com.mabu.workout

import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var soundPool: SoundPool? = null
    private val cueIds = mutableMapOf<String, Int>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Six tiny bundled cues are preloaded once so a hold cue starts with
        // no file I/O at the moment it matters. A load failure just leaves
        // that cue silent; the hold itself never depends on audio.
        val pool = SoundPool.Builder()
            .setMaxStreams(2)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
            .build()
        soundPool = pool

        val cues = mapOf(
            "hold" to R.raw.hold,
            "halfway" to R.raw.halfway,
            "ten_seconds" to R.raw.ten_seconds,
            "target_reached" to R.raw.target_reached,
            "new_record" to R.raw.new_record,
            "rest_over" to R.raw.rest_over,
        )
        for ((name, resId) in cues) {
            val id = pool.load(this, resId, 1)
            if (id != 0) cueIds[name] = id
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.mabu.workout/audio_cues",
        ).setMethodCallHandler { call, result ->
            if (call.method != "play") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val name = call.argument<String>("cue")
            val id = cueIds[name]
            if (id == null) {
                result.success(false)
                return@setMethodCallHandler
            }
            val stream = pool.play(id, 1f, 1f, 1, 0, 1f)
            result.success(stream != 0)
        }
    }

    override fun onDestroy() {
        soundPool?.release()
        soundPool = null
        cueIds.clear()
        super.onDestroy()
    }
}
