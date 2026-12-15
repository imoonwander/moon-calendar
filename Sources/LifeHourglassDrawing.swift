import SwiftUI

/// Deterministic drawing at a given time; no changes to counted days or sand areas.
struct LifeHourglassDrawing: View {
    let progress: Double?
    let palette: MobilePalette
    let sand: LifeHourglassGeometry?
    let time: Double?
    var body: some View {
        Canvas { context, size in
            func point(_ x: Double, _ y: Double) -> CGPoint {
                CGPoint(x: x * size.width / 64, y: y * size.height / 92)
            }
            func polygon(_ points: [CGPoint]) -> Path {
                var path = Path()
                guard let first = points.first else { return path }
                path.move(to: point(first.x, first.y))
                for p in points.dropFirst() { path.addLine(to: point(p.x, p.y)) }
                path.closeSubpath()
                return path
            }
            if let progress, let sand {
                context.fill(polygon(sand.upperSand), with: .color(palette.accent.opacity(0.32)))
                context.fill(polygon(sand.lowerSand), with: .color(palette.accent.opacity(0.78)))
                if progress > 0 && progress < 1 {
                    var stream = Path()
                    stream.move(to: point(32, 44))
                    stream.addLine(to: point(32, max(48, sand.lowerSurfaceY - 2)))
                    if let time {
                        // Negative phase sends short round grains downwards. Periodic phase stays bounded.
                        let phase = -(time * 12).truncatingRemainder(dividingBy: 5)
                        context.stroke(stream, with: .color(palette.accent.opacity(0.65)),
                                       style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [1, 4], dashPhase: phase))
                    } else {
                        context.stroke(stream, with: .color(palette.accent.opacity(0.4)),
                                       style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
                    }
                }
            }
            context.stroke(polygon(LifeHourglassGeometry.outline), with: .color(palette.accent.opacity(0.6)),
                           style: StrokeStyle(lineWidth: 1.2, lineJoin: .round))
            for y in [8.0, 84.0] {
                var rim = Path()
                rim.move(to: point(10, y)); rim.addLine(to: point(54, y))
                context.stroke(rim, with: .color(palette.accent.opacity(0.6)),
                               style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
        }
    }
}

