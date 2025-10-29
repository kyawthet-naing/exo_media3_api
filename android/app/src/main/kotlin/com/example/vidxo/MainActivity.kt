package com.example.vidxo

import android.app.PictureInPictureParams
import android.content.res.Configuration
import android.os.Build
import android.util.Rational
import androidx.annotation.OptIn
import androidx.annotation.RequiresApi
import androidx.media3.common.util.UnstableApi
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

@UnstableApi
class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.example.advanced_player/player"
    private var playerManager: AdvancedExoPlayerManager? = null
    private var isInPipMode = false

    @OptIn(UnstableApi::class)
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        playerManager = AdvancedExoPlayerManager(this, methodChannel)

        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "initializePlayer" -> {
                    val url = call.argument<String>("url")
                    val title = call.argument<String>("title")
                    val headers = call.argument<Map<String, String>>("headers")
                    val drmLicenseUrl = call.argument<String>("drmLicenseUrl")
                    val drmScheme = call.argument<String>("drmScheme")

                    if (url != null && title != null) {
                        playerManager?.initializePlayer(url, title, headers, drmLicenseUrl, drmScheme)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENT", "URL and title are required", null)
                    }
                }
                "playPause" -> {
                    playerManager?.playPause()
                    result.success(null)
                }
                "seekTo" -> {
                    val position = call.argument<Double>("position")
                    if (position != null) {
                        playerManager?.seekTo(position)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENT", "Position is required", null)
                    }
                }
                "skip" -> {
                    val seconds = call.argument<Int>("seconds")
                    if (seconds != null) {
                        playerManager?.skip(seconds)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENT", "Seconds is required", null)
                    }
                }
                "setPlaybackSpeed" -> {
                    val speed = call.argument<Double>("speed")
                    if (speed != null) {
                        playerManager?.setPlaybackSpeed(speed.toFloat())
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENT", "Speed is required", null)
                    }
                }
                "setVideoQuality" -> {
                    val trackIndex = call.argument<Int>("trackIndex")
                    if (trackIndex != null) {
                        playerManager?.setVideoQuality(trackIndex)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENT", "Track index is required", null)
                    }
                }
                "setAudioTrack" -> {
                    val trackIndex = call.argument<Int>("trackIndex")
                    if (trackIndex != null) {
                        playerManager?.setAudioTrack(trackIndex)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENT", "Track index is required", null)
                    }
                }
                "setSubtitle" -> {
                    val trackIndex = call.argument<Int>("trackIndex")
                    if (trackIndex != null) {
                        playerManager?.setSubtitle(trackIndex)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENT", "Track index is required", null)
                    }
                }
                "enterPipMode" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        enterPictureInPictureMode()
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "releasePlayer" -> {
                    playerManager?.releasePlayer()
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        // Register platform view
        flutterEngine
            .platformViewsController
            .registry
            .registerViewFactory(
                "advanced_exoplayer_view",
                AdvancedExoPlayerViewFactory(playerManager)
            )
    }

    @Deprecated("Deprecated in Java")
    @RequiresApi(Build.VERSION_CODES.O)
    override fun enterPictureInPictureMode() {
        val params = PictureInPictureParams.Builder()
            .setAspectRatio(Rational(16, 9))
            .build()

        enterPictureInPictureMode(params)
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        isInPipMode = isInPictureInPictureMode

        flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
            MethodChannel(messenger, CHANNEL).invokeMethod(
                "onPipModeChanged",
                mapOf("isInPipMode" to isInPictureInPictureMode)
            )
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (playerManager?.isPlaying() == true) {
                enterPictureInPictureMode()
            }
        }
    }

    override fun onDestroy() {
        playerManager?.releasePlayer()
        super.onDestroy()
    }
}
