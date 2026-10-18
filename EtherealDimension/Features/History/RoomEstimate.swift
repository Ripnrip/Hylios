//
//  RoomEstimate.swift
//  Hylios
//
//  📐 **RoomEstimate** — *The Measured Truth*
//
//  Pure value type derived once from `CapturedRoom` at export time and persisted
//  alongside the USDZ, so history rows and detail screens render without ever
//  re-parsing geometry. All lengths in meters; presenters format for humans.
//

import Foundation
import RoomPlan
import simd

struct RoomEstimate: Codable, Equatable, Hashable, Sendable {
    var widthM: Double
    var depthM: Double
    var heightM: Double
    /// Floor footprint (width × depth), m².
    var floorAreaM2: Double
    /// Sum of wall surfaces, m².
    var wallAreaM2: Double
    var wallCount: Int
    var doorCount: Int
    var windowCount: Int
    var openingCount: Int

    /// 🧊 Air volume of the space, m³.
    var volumeM3: Double { (widthM * depthM * heightM).rounded(to: 2) }

    /// 🧮 Derive from raw structure dimensions (meters). A wall's live length is
    /// its horizontal extent (max of x/z); its surface is length × height.
    static func from(
        roomDimensions: SIMD3<Float>,
        walls: [SIMD3<Float>],
        doorCount: Int,
        windowCount: Int,
        openingCount: Int
    ) -> RoomEstimate {
        let wallArea = walls
            .map { Double(max($0.x, $0.z)) * Double($0.y) }
            .reduce(0, +)
        return RoomEstimate(
            widthM: Double(roomDimensions.x).rounded(to: 2),
            depthM: Double(roomDimensions.z).rounded(to: 2),
            heightM: Double(roomDimensions.y).rounded(to: 2),
            floorAreaM2: (Double(roomDimensions.x) * Double(roomDimensions.z)).rounded(to: 2),
            wallAreaM2: wallArea.rounded(to: 2),
            wallCount: walls.count,
            doorCount: doorCount,
            windowCount: windowCount,
            openingCount: openingCount
        )
    }

    /// 🪄 Convenience: pull the numbers straight out of a captured room.
    /// (iOS 26 SDK: `CapturedRoom` exposes `walls`/`doors`/`windows`/`openings`/`floors`
    /// directly — there is no `.structures` sub-object or room-level `dimensions`.)
    static func from(room: CapturedRoom) -> RoomEstimate {
        from(
            roomDimensions: roomExtents(room),
            walls: room.walls.map(\.dimensions),
            doorCount: room.doors.count,
            windowCount: room.windows.count,
            openingCount: room.openings.count
        )
    }

    /// 📏 Axis-aligned extents (width, height, depth) over every wall + floor
    /// surface: center (from the transform) ± half extents, then max − min.
    private static func roomExtents(_ room: CapturedRoom) -> SIMD3<Float> {
        var low = SIMD3<Float>(repeating: .infinity)
        var high = SIMD3<Float>(repeating: -.infinity)
        for surface in room.walls + room.floors {
            let center = SIMD3(
                surface.transform.columns.3.x,
                surface.transform.columns.3.y,
                surface.transform.columns.3.z
            )
            let half = surface.dimensions / 2
            low = simd_min(low, center - half)
            high = simd_max(high, center + half)
        }
        guard low.x.isFinite, high.x > low.x else { return .zero }
        return high - low
    }
}

private extension Double {
    func rounded(to places: Int) -> Double {
        let factor = pow(10, Double(places))
        return (self * factor).rounded() / factor
    }
}
