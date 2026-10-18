//
//  RoomEstimateTests.swift
//  EtherealDimensionTests
//
//  📐 Tests for the pure estimate math — the numbers users see on the card,
//  so they'd better be right.
//

import XCTest
@testable import EtherealDimension

final class RoomEstimateTests: XCTestCase {

    /// A 4×5 m room, 2.5 m ceiling, four walls (two along x, two along z).
    func testRectangularRoomMath() {
        let estimate = RoomEstimate.from(
            roomDimensions: SIMD3<Float>(4, 2.5, 5),
            walls: [
                SIMD3<Float>(4, 2.5, 0.1),   // length 4 → 10 m²
                SIMD3<Float>(5, 2.5, 0.1),   // length 5 → 12.5 m²
                SIMD3<Float>(4, 2.5, 0.1),   // 10 m²
                SIMD3<Float>(0.1, 2.5, 5),   // max(0.1, 5) = 5 → 12.5 m²
            ],
            doorCount: 1,
            windowCount: 2,
            openingCount: 0
        )

        XCTAssertEqual(estimate.widthM, 4, accuracy: 0.001)
        XCTAssertEqual(estimate.depthM, 5, accuracy: 0.001)
        XCTAssertEqual(estimate.heightM, 2.5, accuracy: 0.001)
        XCTAssertEqual(estimate.floorAreaM2, 20, accuracy: 0.001)
        XCTAssertEqual(estimate.wallAreaM2, 45, accuracy: 0.001)
        XCTAssertEqual(estimate.volumeM3, 50, accuracy: 0.001)
        XCTAssertEqual(estimate.wallCount, 4)
        XCTAssertEqual(estimate.doorCount, 1)
        XCTAssertEqual(estimate.windowCount, 2)
        XCTAssertEqual(estimate.openingCount, 0)
    }

    func testEmptyRoomFallsBackToZero() {
        let estimate = RoomEstimate.from(
            roomDimensions: SIMD3<Float>(0, 0, 0),
            walls: [], doorCount: 0, windowCount: 0, openingCount: 0
        )
        XCTAssertEqual(estimate.floorAreaM2, 0, accuracy: 0.001)
        XCTAssertEqual(estimate.wallAreaM2, 0, accuracy: 0.001)
        XCTAssertEqual(estimate.volumeM3, 0, accuracy: 0.001)
    }

    func testCodableRoundTrip() throws {
        let original = RoomEstimate(
            widthM: 4.2, depthM: 5.1, heightM: 2.6,
            floorAreaM2: 21.42, wallAreaM2: 48.5,
            wallCount: 6, doorCount: 2, windowCount: 3, openingCount: 1
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(RoomEstimate.self, from: data)
        XCTAssertEqual(original, decoded)
    }

    func testRecordCodableRoundTrip() throws {
        let record = ScanRecord(
            name: "Living Room",
            fileName: "Hylios-Room-AB12CD34.usdz",
            fileSizeBytes: 12_400_000,
            estimate: RoomEstimate(
                widthM: 4.2, depthM: 5.1, heightM: 2.6,
                floorAreaM2: 21.42, wallAreaM2: 48.5,
                wallCount: 6, doorCount: 2, windowCount: 3, openingCount: 0
            )
        )
        let data = try JSONEncoder().encode([record])
        let decoded = try JSONDecoder().decode([ScanRecord].self, from: data)
        XCTAssertEqual(decoded, [record])
    }
}
