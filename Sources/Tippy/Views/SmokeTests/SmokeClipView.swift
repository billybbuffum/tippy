import ImageIO
import SwiftUI
import TippySmokeReports

/// A scenario's recording, a GIF from the pr-media branch, played in a loop
/// when motion is allowed (its first frame otherwise, and always in demo
/// mode, which never animates forever). Frames are decoded one at a time as
/// they show, so a long recording never sits in memory whole.
struct SmokeClipView: View {
    let run: SmokeRun
    let scenario: SmokeScenarioResult
    @Environment(SmokeReportsModel.self) private var reports
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var movie: GIFMovie?
    @State private var loaded = false

    var body: some View {
        Group {
            if let movie {
                if MotionAllowed(reduceMotion: reduceMotion).value && movie.frameCount > 1 {
                    TimelineView(.animation(minimumInterval: movie.shortestDelay)) { context in
                        frame(movie.image(at: movie.frameIndex(at: context.date.timeIntervalSinceReferenceDate)))
                    }
                } else {
                    frame(movie.image(at: 0))
                }
            } else if loaded {
                Text("The recording couldn't be loaded.")
                    .pixelFont(.body, 9)
            } else {
                ProgressView()
                    .frame(width: 60, height: 60)
            }
        }
        .frame(maxWidth: 220, alignment: .leading)
        .task(id: scenario.id) {
            let data = await reports.clip(scenario, of: run)
            movie = data.flatMap(GIFMovie.init(data:))
            loaded = true
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Recording of \(scenario.name)")
        .accessibilityValue(movie != nil ? "loaded" : (loaded ? "unavailable" : "loading"))
        .accessibilityIdentifier("smoke-clip-\(scenario.name)")
    }

    @ViewBuilder
    private func frame(_ image: CGImage?) -> some View {
        if let image {
            Image(decorative: image, scale: 1)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .overlay(Rectangle().stroke(PixelPalette.plum, lineWidth: PixelGrid.uiPoint))
        }
    }
}

/// An animated GIF's frames and timing, read with ImageIO on demand.
private final class GIFMovie {
    private let source: CGImageSource
    let frameCount: Int
    private let delays: [Double]
    private let duration: Double
    private var cached: (index: Int, image: CGImage)?

    init?(data: Data) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let count = CGImageSourceGetCount(source)
        guard count > 0 else { return nil }
        self.source = source
        self.frameCount = count
        let delays = (0..<count).map { index -> Double in
            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
            let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            let delay = (gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                ?? (gif?[kCGImagePropertyGIFDelayTime] as? Double)
                ?? 0.1
            // Browsers treat tiny delays as 0.1 s; so do we.
            return delay < 0.02 ? 0.1 : delay
        }
        self.delays = delays
        self.duration = max(delays.reduce(0, +), 0.1)
    }

    /// How often the picture can change.
    var shortestDelay: Double { delays.min() ?? 0.1 }

    /// The frame showing `time` seconds into an endless loop.
    func frameIndex(at time: TimeInterval) -> Int {
        var t = time.truncatingRemainder(dividingBy: duration)
        if t < 0 { t += duration }
        for (index, delay) in delays.enumerated() {
            if t < delay { return index }
            t -= delay
        }
        return frameCount - 1
    }

    func image(at index: Int) -> CGImage? {
        if let cached, cached.index == index { return cached.image }
        guard let image = CGImageSourceCreateImageAtIndex(source, index, nil) else { return nil }
        cached = (index, image)
        return image
    }
}
