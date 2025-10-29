package com.example.vidxo


import android.content.Context
import android.view.View
import androidx.annotation.OptIn
import androidx.media3.common.util.UnstableApi
import androidx.media3.ui.PlayerView
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

class AdvancedExoPlayerViewFactory @OptIn(UnstableApi::class) constructor
    (
    private val playerManager: AdvancedExoPlayerManager?
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    @OptIn(UnstableApi::class)
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        return AdvancedExoPlayerPlatformView(context, playerManager)
    }
}

@UnstableApi
class AdvancedExoPlayerPlatformView @OptIn(UnstableApi::class) constructor
    (
    private val context: Context,
    private val playerManager: AdvancedExoPlayerManager?
) : PlatformView {

    private val playerView: PlayerView = PlayerView(context).apply {
        useController = false // Use Flutter controls
        playerManager?.getPlayer()?.let { player ->
            this.player = player
        }
    }

    override fun getView(): View {
        return playerView
    }

    override fun dispose() {
        playerView.player = null
    }
}
