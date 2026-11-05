// tvOS 16 playback guard: diagnose hardware VP9 availability and cap the forward
// buffer for high-bitrate streams to avoid Jetsam on memory-constrained Apple TV
// hardware running tvOS 16.

import AVFoundation
import CoreMedia
import VideoToolbox

public enum TVOS16PlaybackGuard {
    /// Whether the VideoToolbox hardware VP9 decoder is available (TrollStore
    /// entitlement dependent on tvOS 16).
    public static var isHardwareVP9Supported: Bool {
        VTIsHardwareDecodeSupported(kCMVideoCodecType_VP9)
    }

    /// Whether the current runtime is tvOS 16 or lower.
    public static var isRunningOnTVOS16OrLower: Bool {
        #if os(tvOS)
        if #available(tvOS 17.0, *) {
            return false
        }
        return true
        #else
        return false
        #endif
    }

    /// Cap the forward buffer for 1440p+ streams to limit the RAM peak on tvOS 16.
    @MainActor
    public static func configurePlayerItem(
        _ item: AVPlayerItem,
        videoID: String,
        resolutionHeight: Int,
        codecSummary: String = ""
    ) {
        if resolutionHeight >= 1440 {
            item.preferredForwardBufferDuration = 15.0
        } else {
            item.preferredForwardBufferDuration = 30.0
        }

        CrashTrapLogger.currentContext =
            "Video=\(videoID) res=\(resolutionHeight)p codec=\(codecSummary) hwVP9=\(isHardwareVP9Supported)"
    }

    /// On tvOS 16, prefer MP4 containers to avoid WebM parsing errors in
    /// AVMutableComposition (-12847 / -11828).
    public static func shouldPreferMP4Container(mimeType: String) -> Bool {
        guard isRunningOnTVOS16OrLower else { return false }
        return mimeType.lowercased().contains("mp4")
    }
}
