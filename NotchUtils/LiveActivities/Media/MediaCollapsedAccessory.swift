import SwiftUI

/// Shows a music note and animated playing bars while media is playing.
struct MediaCollapsedAccessory: View {
    @EnvironmentObject private var center: LiveActivityCenter

    var body: some View {
        if let info = center.media.nowPlaying, info.isPlaying {
            HStack(spacing: 3) {
                if let artwork = info.artwork {
                    Image(nsImage: artwork)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 10, height: 10)
                        .clipShape(RoundedRectangle(cornerRadius: 2))
                } else {
                    Image(systemName: "music.note")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(.pink)
                }
                PlayingBars()
            }
        }
    }
}

/// Three animated bars to indicate playback, like a music visualizer.
private struct PlayingBars: View {
    @State private var heights: [CGFloat] = [3, 6, 4]

    var body: some View {
        HStack(alignment: .bottom, spacing: 1) {
            ForEach(heights.indices, id: \.self) { i in
                Capsule()
                    .fill(Color.pink.opacity(0.8))
                    .frame(width: 2, height: heights[i])
                    .animation(
                        .easeInOut(duration: Double.random(in: 0.3...0.5))
                            .repeatForever(autoreverses: true)
                            .delay(Double(i) * 0.1),
                        value: heights[i]
                    )
            }
        }
        .frame(height: 8, alignment: .bottom)
        .onAppear { animate() }
    }

    private func animate() {
        for i in heights.indices {
            withAnimation(
                .easeInOut(duration: Double.random(in: 0.3...0.5))
                    .repeatForever(autoreverses: true)
                    .delay(Double(i) * 0.1)
            ) {
                heights[i] = CGFloat.random(in: 3...8)
            }
        }
    }
}
