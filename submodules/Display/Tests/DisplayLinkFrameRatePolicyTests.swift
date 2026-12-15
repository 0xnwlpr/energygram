import XCTest
import QuartzCore
@testable import Display

@available(iOS 15.0, *)
final class DisplayLinkFrameRatePolicyTests: XCTestCase {
    private func assertRange(_ actual: CAFrameRateRange, _ expected: (Float, Float, Float), _ message: String) {
        XCTAssertEqual(actual.minimum, expected.0, "\(message) minimum")
        XCTAssertEqual(actual.maximum, expected.1, "\(message) maximum")
        XCTAssertEqual(actual.preferred, expected.2, "\(message) preferred")
        // Energygram: preferred is Optional in the Xcode 27.2 SDK; the policy always sets it.
        if let preferred = actual.preferred {
            XCTAssertLessThanOrEqual(actual.minimum, preferred, message)
            XCTAssertLessThanOrEqual(preferred, actual.maximum, message)
        } else {
            XCTFail("\(message) preferred must be set")
        }
    }

    func testNormal120Hz() {
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal), (30.0, 120.0, 120.0), "max 120Hz")
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal, minimumForHighRate: 60.0), (60.0, 120.0, 120.0), "max 120Hz min60")
        assertRange(displayLinkFrameRateRange(requested: .fps(60), screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal), (30.0, 60.0, 60.0), "fps60 120Hz")
        assertRange(displayLinkFrameRateRange(requested: .fps(30), screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal), (30.0, 30.0, 30.0), "fps30 120Hz")
        assertRange(displayLinkFrameRateRange(requested: .fps(24), screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal), (24.0, 24.0, 24.0), "fps24 120Hz")
        assertRange(displayLinkFrameRateRange(requested: .fps(120), screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal), (30.0, 120.0, 120.0), "fps120 120Hz")
        assertRange(displayLinkFrameRateRange(requested: .fps(0), screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal), (1.0, 1.0, 1.0), "fps0 120Hz")
    }

    func testNormal60Hz() {
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 60.0, isLowPowerModeEnabled: false, thermalState: .nominal), (30.0, 60.0, 60.0), "max 60Hz")
        assertRange(displayLinkFrameRateRange(requested: .fps(60), screenMaxFps: 60.0, isLowPowerModeEnabled: false, thermalState: .nominal), (30.0, 60.0, 60.0), "fps60 60Hz")
        assertRange(displayLinkFrameRateRange(requested: .fps(30), screenMaxFps: 60.0, isLowPowerModeEnabled: false, thermalState: .nominal), (30.0, 30.0, 30.0), "fps30 60Hz")
    }

    func testLowPowerModeCapsAt60() {
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: true, thermalState: .nominal), (30.0, 60.0, 60.0), "LPM max")
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: true, thermalState: .nominal, minimumForHighRate: 60.0), (60.0, 60.0, 60.0), "LPM max min60")
        assertRange(displayLinkFrameRateRange(requested: .fps(30), screenMaxFps: 120.0, isLowPowerModeEnabled: true, thermalState: .nominal), (30.0, 30.0, 30.0), "LPM fps30")
    }

    func testThermalStates() {
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal), (30.0, 120.0, 120.0), "nominal keeps 120")
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .fair), (30.0, 120.0, 120.0), "fair keeps 120")
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .serious), (30.0, 60.0, 60.0), "serious caps 60")
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .critical), (30.0, 60.0, 60.0), "critical caps 60")
    }

    func testLimitTo60Hz() {
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal, limitTo60Hz: true), (30.0, 60.0, 60.0), "limit60 max")
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal, minimumForHighRate: 60.0, limitTo60Hz: true), (60.0, 60.0, 60.0), "limit60 max min60")
        assertRange(displayLinkFrameRateRange(requested: .fps(120), screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal, limitTo60Hz: true), (30.0, 60.0, 60.0), "limit60 fps120 clamped")
        assertRange(displayLinkFrameRateRange(requested: .fps(30), screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal, limitTo60Hz: true), (30.0, 30.0, 30.0), "limit60 fps30 unaffected")
    }
    
    func testAdaptiveOffKeepsFullRateUnderPressure() {
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: true, thermalState: .nominal, adaptiveLowPowerAndThermal: false), (30.0, 120.0, 120.0), "adaptive off LPM keeps 120")
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .serious, adaptiveLowPowerAndThermal: false), (30.0, 120.0, 120.0), "adaptive off serious keeps 120")
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .critical, adaptiveLowPowerAndThermal: false), (30.0, 120.0, 120.0), "adaptive off critical keeps 120")
        // limitTo60Hz still applies when adaptive is off
        assertRange(displayLinkFrameRateRange(requested: .max, screenMaxFps: 120.0, isLowPowerModeEnabled: false, thermalState: .nominal, limitTo60Hz: true, adaptiveLowPowerAndThermal: false), (30.0, 60.0, 60.0), "adaptive off + limit60 caps")
    }
    
    func testRuntimePolicyUpdateAndNotification() {
        let initial = EnergygramRuntimePolicy.power
        XCTAssertEqual(initial, .default)
        
        var fireCount = 0
        let observer = NotificationCenter.default.addObserver(forName: EnergygramRuntimePolicy.didChangeNotification, object: nil, queue: nil, using: { _ in
            fireCount += 1
        })
        defer {
            EnergygramRuntimePolicy.updatePower(.default)
            NotificationCenter.default.removeObserver(observer)
        }
        
        var updated = EnergygramRuntimePowerPolicy.default
        updated.limitRefreshRateTo60Hz = true
        EnergygramRuntimePolicy.updatePower(updated)
        XCTAssertEqual(EnergygramRuntimePolicy.power, updated)
        XCTAssertEqual(fireCount, 1)
        
        // same policy again: no notification
        EnergygramRuntimePolicy.updatePower(updated)
        XCTAssertEqual(fireCount, 1)
        
        EnergygramRuntimePolicy.updatePower(.default)
        XCTAssertEqual(fireCount, 2)
        XCTAssertEqual(EnergygramRuntimePolicy.power, .default)
    }
    
    func testInvariantAcrossAllCombinations() {
        let requests: [SharedDisplayLinkDriver.FramesPerSecond] = [.max, .fps(0), .fps(1), .fps(15), .fps(24), .fps(30), .fps(60), .fps(120)]
        for requested in requests {
            for screenMaxFps: Float in [60.0, 120.0] {
                for lpm in [false, true] {
                    for thermalState in [ProcessInfo.ThermalState.nominal, .fair, .serious, .critical] {
                        for minimumForHighRate: Float in [30.0, 60.0] {
                            for limitTo60Hz in [false, true] {
                                for adaptive in [false, true] {
                                    let range = displayLinkFrameRateRange(requested: requested, screenMaxFps: screenMaxFps, isLowPowerModeEnabled: lpm, thermalState: thermalState, minimumForHighRate: minimumForHighRate, limitTo60Hz: limitTo60Hz, adaptiveLowPowerAndThermal: adaptive)
                                    if let preferred = range.preferred {
                                        XCTAssertLessThanOrEqual(range.minimum, preferred, "\(requested) \(screenMaxFps) lpm=\(lpm) thermal=\(thermalState)")
                                        XCTAssertLessThanOrEqual(preferred, range.maximum, "\(requested) \(screenMaxFps) lpm=\(lpm) thermal=\(thermalState)")
                                    } else {
                                        XCTFail("preferred must be set")
                                    }
                                    XCTAssertGreaterThanOrEqual(range.minimum, 1.0)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
