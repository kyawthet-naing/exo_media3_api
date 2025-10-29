package com.example.vidxo


import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.TrackSelectionOverride
import androidx.media3.common.Tracks
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.exoplayer.trackselection.DefaultTrackSelector
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.exoplayer.drm.DefaultDrmSessionManager
import androidx.media3.exoplayer.drm.FrameworkMediaDrm
import androidx.media3.exoplayer.drm.HttpMediaDrmCallback
import io.flutter.plugin.common.MethodChannel
import java.net.URLConnection.setDefaultRequestProperty
import java.util.UUID
import java.util.concurrent.TimeUnit

@UnstableApi
class AdvancedExoPlayerManager(
    private val context: Context,
    private val methodChannel: MethodChannel
) {
    private var exoPlayer: ExoPlayer? = null
    private var trackSelector: DefaultTrackSelector? = null
    private val handler = Handler(Looper.getMainLooper())
    private var progressRunnable: Runnable? = null

    fun initializePlayer(
        url: String,
        title: String,
        headers: Map<String, String>?,
        drmLicenseUrl: String?,
        drmScheme: String?
    ) {
        releasePlayer()

        // Create track selector
        trackSelector = DefaultTrackSelector(context)

        // Create HTTP data source factory with custom headers
        val httpDataSourceFactory = DefaultHttpDataSource.Factory().apply {
            headers?.forEach { (key, value) ->
                setDefaultRequestProperty(key, value)
            }
            setAllowCrossProtocolRedirects(true)
        }

        // Create media source factory
        val mediaSourceFactory = DefaultMediaSourceFactory(context)
            .setDataSourceFactory(httpDataSourceFactory)

        // Configure DRM if provided
//        if (!drmLicenseUrl.isNullOrEmpty()) {
//            val drmSessionManager = buildDrmSessionManager(
//                drmLicenseUrl,
//                drmScheme ?: "widevine",
//                headers
//            )
//            drmSessionManager?.let {
//                mediaSourceFactory.setDrmSessionManagerProvider { it }
//            }
//        }

        // Build ExoPlayer
        exoPlayer = ExoPlayer.Builder(context)
            .setTrackSelector(trackSelector!!)
            .setMediaSourceFactory(mediaSourceFactory)
            .build()
            .apply {
                // Create media item
                val mediaItem = MediaItem.Builder()
                    .setUri(url)
                    .build()

                setMediaItem(mediaItem)
                prepare()
                playWhenReady = true

                // Add listeners
                addListener(object : Player.Listener {
                    override fun onPlaybackStateChanged(state: Int) {
                        val isLoading = state == Player.STATE_BUFFERING
                        val isPlaying = playWhenReady && state == Player.STATE_READY

                        methodChannel.invokeMethod(
                            "onPlaybackStateChanged", mapOf(
                                "isPlaying" to isPlaying,
                                "isLoading" to isLoading
                            )
                        )
                    }

                    override fun onTracksChanged(tracks: Tracks) {
                        sendAvailableTracks()
                    }

                    override fun onPlayerError(error: androidx.media3.common.PlaybackException) {
                        methodChannel.invokeMethod(
                            "onError", mapOf(
                                "error" to (error.message ?: "Unknown error")
                            )
                        )
                    }
                })
            }

        startProgressUpdates()
    }

    private fun buildDrmSessionManager(
        licenseUrl: String,
        drmScheme: String,
        headers: Map<String, String>?
    ): DefaultDrmSessionManager? {
        return try {
            val drmSchemeUuid = when (drmScheme.lowercase()) {
                "widevine" -> C.WIDEVINE_UUID
                "playready" -> C.PLAYREADY_UUID
                "clearkey" -> C.CLEARKEY_UUID
                else -> C.WIDEVINE_UUID
            }

            val drmCallback =
                HttpMediaDrmCallback(licenseUrl, DefaultHttpDataSource.Factory().apply {
                    headers?.forEach { (key, value) ->
                        setDefaultRequestProperty(key, value)
                    }
                })

            DefaultDrmSessionManager.Builder()
                .setUuidAndExoMediaDrmProvider(drmSchemeUuid, FrameworkMediaDrm.DEFAULT_PROVIDER)
                .build(drmCallback)
        } catch (e: Exception) {
            null
        }
    }

    private fun sendAvailableTracks() {
        exoPlayer?.let { player ->
            val tracks = player.currentTracks

            val videoQualities = mutableListOf<Map<String, Any>>()
            val audioTracks = mutableListOf<Map<String, Any>>()
            val subtitles = mutableListOf<Map<String, Any>>()

            // Extract video qualities
            for (trackGroup in tracks.groups) {
                if (trackGroup.type == C.TRACK_TYPE_VIDEO) {
                    for (i in 0 until trackGroup.length) {
                        val format = trackGroup.getTrackFormat(i)
                        val width = format.width
                        val height = format.height
                        val bitrate = format.bitrate

                        if (width > 0 && height > 0) {
                            videoQualities.add(
                                mapOf(
                                    "name" to "${width}×${height}, ${formatBitrate(bitrate)}",
                                    "index" to i,
                                    "width" to width,
                                    "height" to height,
                                    "bitrate" to bitrate
                                )
                            )
                        }
                    }
                }

                // Extract audio tracks
                if (trackGroup.type == C.TRACK_TYPE_AUDIO) {
                    for (i in 0 until trackGroup.length) {
                        val format = trackGroup.getTrackFormat(i)
                        val language = format.language ?: "Unknown"
                        val label = format.label ?: language
                        val channels = format.channelCount
                        val bitrate = format.bitrate

                        audioTracks.add(
                            mapOf(
                                "name" to "$label, ${formatBitrate(bitrate)}",
                                "index" to i,
                                "language" to language
                            )
                        )
                    }
                }

                // Extract subtitles
                if (trackGroup.type == C.TRACK_TYPE_TEXT) {
                    for (i in 0 until trackGroup.length) {
                        val format = trackGroup.getTrackFormat(i)
                        val language = format.language ?: "Unknown"
                        val label = format.label ?: language

                        subtitles.add(
                            mapOf(
                                "name" to label,
                                "index" to i,
                                "language" to language
                            )
                        )
                    }
                }
            }

            methodChannel.invokeMethod(
                "onTracksAvailable", mapOf(
                    "qualities" to videoQualities,
                    "audioTracks" to audioTracks,
                    "subtitles" to subtitles
                )
            )
        }
    }

    private fun formatBitrate(bitrate: Int): String {
        return when {
            bitrate <= 0 -> "Unknown"
            bitrate < 1000000 -> "${bitrate / 1000} kbps"
            else -> String.format("%.2f Mbps", bitrate / 1000000.0)
        }
    }

    fun setVideoQuality(trackIndex: Int) {
        trackSelector?.let { selector ->
            exoPlayer?.currentTracks?.groups?.forEach { trackGroup ->
                if (trackGroup.type == C.TRACK_TYPE_VIDEO) {
                    if (trackIndex >= 0 && trackIndex < trackGroup.length) {
                        val override = TrackSelectionOverride(
                            trackGroup.mediaTrackGroup,
                            listOf(trackIndex)
                        )
                        selector.parameters = selector.buildUponParameters()
                            .setOverrideForType(override)
                            .build()
                    } else {
                        // Auto selection
                        selector.parameters = selector.buildUponParameters()
                            .clearOverridesOfType(C.TRACK_TYPE_VIDEO)
                            .build()
                    }
                }
            }
        }
    }

    fun setAudioTrack(trackIndex: Int) {
        trackSelector?.let { selector ->
            exoPlayer?.currentTracks?.groups?.forEach { trackGroup ->
                if (trackGroup.type == C.TRACK_TYPE_AUDIO) {
                    if (trackIndex >= 0 && trackIndex < trackGroup.length) {
                        val override = TrackSelectionOverride(
                            trackGroup.mediaTrackGroup,
                            listOf(trackIndex)
                        )
                        selector.parameters = selector.buildUponParameters()
                            .setOverrideForType(override)
                            .build()
                    } else {
                        // Auto selection
                        selector.parameters = selector.buildUponParameters()
                            .clearOverridesOfType(C.TRACK_TYPE_AUDIO)
                            .build()
                    }
                }
            }
        }
    }

    fun setSubtitle(trackIndex: Int) {
        trackSelector?.let { selector ->
            if (trackIndex < 0) {
                // Disable subtitles
                selector.parameters = selector.buildUponParameters()
                    .clearOverridesOfType(C.TRACK_TYPE_TEXT)
                    .build()
            } else {
                exoPlayer?.currentTracks?.groups?.forEach { trackGroup ->
                    if (trackGroup.type == C.TRACK_TYPE_TEXT) {
                        if (trackIndex < trackGroup.length) {
                            val override = TrackSelectionOverride(
                                trackGroup.mediaTrackGroup,
                                listOf(trackIndex)
                            )
                            selector.parameters = selector.buildUponParameters()
                                .setOverrideForType(override)
                                .build()
                        }
                    }
                }
            }
        }
    }

    fun playPause() {
        exoPlayer?.let { player ->
            if (player.isPlaying) {
                player.pause()
            } else {
                player.play()
            }
        }
    }

    fun seekTo(position: Double) {
        exoPlayer?.let { player ->
            val duration = player.duration
            if (duration > 0) {
                val seekPosition = (position * duration).toLong()
                player.seekTo(seekPosition)
            }
        }
    }

    fun skip(seconds: Int) {
        exoPlayer?.let { player ->
            val currentPosition = player.currentPosition
            val newPosition = (currentPosition + (seconds * 1000)).coerceIn(0, player.duration)
            player.seekTo(newPosition)
        }
    }

    fun setPlaybackSpeed(speed: Float) {
        exoPlayer?.setPlaybackSpeed(speed)
    }

    fun releasePlayer() {
        stopProgressUpdates()
        exoPlayer?.release()
        exoPlayer = null
        trackSelector = null
    }

    private fun startProgressUpdates() {
        stopProgressUpdates()
        progressRunnable = object : Runnable {
            override fun run() {
                exoPlayer?.let { player ->
                    val currentPosition = player.currentPosition
                    val duration = player.duration

                    if (duration > 0) {
                        val progress = currentPosition.toDouble() / duration.toDouble()

                        methodChannel.invokeMethod(
                            "onProgressUpdate", mapOf(
                                "currentPosition" to formatTime(currentPosition),
                                "duration" to formatTime(duration),
                                "progress" to progress
                            )
                        )
                    }
                }
                handler.postDelayed(this, 500)
            }
        }
        handler.post(progressRunnable!!)
    }

    private fun stopProgressUpdates() {
        progressRunnable?.let {
            handler.removeCallbacks(it)
        }
        progressRunnable = null
    }

    private fun formatTime(timeMs: Long): String {
        val hours = TimeUnit.MILLISECONDS.toHours(timeMs)
        val minutes = TimeUnit.MILLISECONDS.toMinutes(timeMs) % 60
        val seconds = TimeUnit.MILLISECONDS.toSeconds(timeMs) % 60

        return if (hours > 0) {
            String.format("%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            String.format("%02d:%02d", minutes, seconds)
        }
    }

    fun getPlayer(): ExoPlayer? = exoPlayer

    fun isPlaying(): Boolean = exoPlayer?.isPlaying ?: false
}
