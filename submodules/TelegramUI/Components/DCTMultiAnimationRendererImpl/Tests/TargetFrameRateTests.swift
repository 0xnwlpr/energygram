import XCTest
@testable import DCTMultiAnimationRendererImpl

final class TargetFrameRateTests: XCTestCase {
    private func q(_ fps: Double) -> Double {
        return Double(Float32(1.0 / fps))
    }

    private func fps(durations: [Double?], lpm: Bool = false, thermal: ProcessInfo.ThermalState = .nominal, cores: Int = 6) -> Int {
        return dctAnimationTargetFramesPerSecond(isLowPowerModeEnabled: lpm, thermalState: thermal, processorCount: cores, playingFrameDurations: durations)
    }

    func testQuantizedFrameRates() {
        XCTAssertEqual(fps(durations: [q(30.0)]), 30)
        XCTAssertEqual(fps(durations: [q(15.0)]), 30)
        XCTAssertEqual(fps(durations: [q(10.0)]), 30)
        XCTAssertEqual(fps(durations: [q(30.0), q(15.0)]), 30)
    }

    func testNonQuantizedFrameRates() {
        XCTAssertEqual(fps(durations: [q(60.0)]), 60)
        XCTAssertEqual(fps(durations: [q(30.0), q(60.0)]), 60)
        XCTAssertEqual(fps(durations: [q(24.0)]), 60)
        XCTAssertEqual(fps(durations: [q(25.0)]), 60)
        XCTAssertEqual(fps(durations: [q(20.0)]), 60)
    }

    func testEmptyAndLoading() {
        XCTAssertEqual(fps(durations: []), 60)
        XCTAssertEqual(fps(durations: [nil]), 60)
        XCTAssertEqual(fps(durations: [q(30.0), nil]), 60)
    }

    func testLowPowerMode() {
        XCTAssertEqual(fps(durations: [q(60.0)], lpm: true), 30)
        XCTAssertEqual(fps(durations: [nil], lpm: true), 30)
        XCTAssertEqual(fps(durations: [q(30.0)], lpm: true), 30)
    }

    func testThermalStates() {
        XCTAssertEqual(fps(durations: [q(60.0)], thermal: .serious), 30)
        XCTAssertEqual(fps(durations: [q(60.0)], thermal: .critical), 30)
        XCTAssertEqual(fps(durations: [q(60.0)], thermal: .nominal), 60)
        XCTAssertEqual(fps(durations: [q(60.0)], thermal: .fair), 60)
    }

    func testForce30Fps() {
        XCTAssertEqual(dctAnimationTargetFramesPerSecond(isLowPowerModeEnabled: false, thermalState: .nominal, processorCount: 6, playingFrameDurations: [q(60.0)], force30Fps: true), 30)
        XCTAssertEqual(dctAnimationTargetFramesPerSecond(isLowPowerModeEnabled: false, thermalState: .nominal, processorCount: 6, playingFrameDurations: [nil], force30Fps: true), 30)
        XCTAssertEqual(dctAnimationTargetFramesPerSecond(isLowPowerModeEnabled: false, thermalState: .nominal, processorCount: 6, playingFrameDurations: [], force30Fps: true), 30)
        XCTAssertEqual(dctAnimationTargetFramesPerSecond(isLowPowerModeEnabled: false, thermalState: .nominal, processorCount: 6, playingFrameDurations: [q(60.0)], force30Fps: false), 60)
    }
    
    func testAdaptiveOff() {
        XCTAssertEqual(dctAnimationTargetFramesPerSecond(isLowPowerModeEnabled: true, thermalState: .nominal, processorCount: 6, playingFrameDurations: [q(60.0)], adaptiveLowPowerAndThermal: false), 60)
        XCTAssertEqual(dctAnimationTargetFramesPerSecond(isLowPowerModeEnabled: false, thermalState: .serious, processorCount: 6, playingFrameDurations: [q(60.0)], adaptiveLowPowerAndThermal: false), 60)
        XCTAssertEqual(dctAnimationTargetFramesPerSecond(isLowPowerModeEnabled: false, thermalState: .critical, processorCount: 6, playingFrameDurations: [q(60.0)], adaptiveLowPowerAndThermal: false), 60)
        // processorCount cap is independent of adaptive
        XCTAssertEqual(dctAnimationTargetFramesPerSecond(isLowPowerModeEnabled: false, thermalState: .nominal, processorCount: 2, playingFrameDurations: [q(60.0)], adaptiveLowPowerAndThermal: false), 30)
    }
    
    func testProcessorCount() {
        XCTAssertEqual(fps(durations: [q(60.0)], cores: 2), 30)
        XCTAssertEqual(fps(durations: [q(60.0)], cores: 1), 30)
        XCTAssertEqual(fps(durations: [q(60.0)], cores: 4), 60)
    }
}
