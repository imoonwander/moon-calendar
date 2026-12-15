import Foundation

/// Sampled smooth glass curves and area-preserving sand polygons in a 64 × 92 coordinate space.
/// Using the same polygons for measurement and drawing avoids confusing height with sand area.
struct LifeHourglassGeometry {
    static let center = 32.0
    private static let steps = 256
    private static func width(_ t: Double) -> Double {
        let u = 1 - t
        return 20 * u * u * u + 78 * u * u * t + 6 * u * t * t + 2 * t * t * t
    }
    private static func polygon(_ rows: [(y: Double, width: Double)]) -> [CGPoint] {
        rows.map { CGPoint(x: center + $0.width, y: $0.y) }
        + rows.reversed().map { CGPoint(x: center - $0.width, y: $0.y) }
    }
    static let outline: [CGPoint] = {
        let upper = (0...steps).map { i in
            let t = Double(i) / Double(steps)
            return (y: 8 + 36 * t, width: width(t))
        }
        let lower = (0...steps).map { i in
            let t = Double(i) / Double(steps)
            return (y: 48 + 36 * t, width: width(1 - t))
        }
        return polygon(upper + lower)
    }()
    static let upperChamber = polygon((0...steps).map { i in
        let t = Double(i) / Double(steps)
        return (y: 10 + 33 * t, width: width(t) - 1.5)
    })
    static let lowerChamber = polygon((0...steps).map { i in
        let t = Double(i) / Double(steps)
        return (y: 49 + 33 * t, width: width(1 - t) - 1.5)
    })
    static func area(_ polygon: [CGPoint]) -> Double {
        guard polygon.count > 2 else { return 0 }
        return abs(polygon.indices.reduce(0) { sum, i in
            let p = polygon[i], q = polygon[(i + 1) % polygon.count]
            return sum + p.x * q.y - q.x * p.y
        }) / 2
    }
    private static func clippedBelow(_ polygon: [CGPoint], y: Double) -> [CGPoint] {
        guard var previous = polygon.last else { return [] }
        var result = [CGPoint]()
        for current in polygon {
            if (current.y >= y) != (previous.y >= y) {
                let t = (y - previous.y) / (current.y - previous.y)
                result.append(CGPoint(x: previous.x + t * (current.x - previous.x), y: y))
            }
            if current.y >= y { result.append(current) }
            previous = current
        }
        return result
    }
    let upperSand: [CGPoint]
    let lowerSand: [CGPoint]
    let lowerSurfaceY: Double

    init(elapsed: Double) {
        let elapsed = elapsed.isFinite ? min(1, max(0, elapsed)) : 0
        let upperTarget = Self.area(Self.upperChamber) * (1 - elapsed)
        if elapsed == 0 { upperSand = Self.upperChamber }
        else if elapsed == 1 { upperSand = [] }
        else {
            var low = 10.0, high = 43.0
            for _ in 0..<40 {
                let mid = (low + high) / 2
                if Self.area(Self.clippedBelow(Self.upperChamber, y: mid)) > upperTarget { low = mid }
                else { high = mid }
            }
            upperSand = Self.clippedBelow(Self.upperChamber, y: (low + high) / 2)
        }
        // A shallow parabola gives the lower sand a soft mound, clipped to the glass.
        func mound(height: Double) -> [CGPoint] {
            Self.polygon((0...Self.steps).map { i in
                let t = Double(i) / Double(Self.steps)
                let y = 49 + 33 * t
                let pileWidth = sqrt(max(0, (y - 82 + height) / 0.035))
                return (y: y, width: min(Self.width(1 - t) - 1.5, pileWidth))
            })
        }
        if elapsed == 0 { lowerSand = []; lowerSurfaceY = 82 }
        else if elapsed == 1 { lowerSand = Self.lowerChamber; lowerSurfaceY = 49 }
        else {
            let target = Self.area(Self.lowerChamber) * elapsed
            var low = 0.0, high = 64.0
            for _ in 0..<40 {
                let mid = (low + high) / 2
                if Self.area(mound(height: mid)) < target { low = mid }
                else { high = mid }
            }
            let height = (low + high) / 2
            lowerSand = mound(height: height)
            lowerSurfaceY = max(49, 82 - height)
        }
    }
}
