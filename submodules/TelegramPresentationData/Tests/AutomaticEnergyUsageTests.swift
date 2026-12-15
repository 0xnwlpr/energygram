import Foundation
import XCTest
import TelegramPresentationData

// Automatic power saving goes by the reported battery percentage (UIDevice.batteryLevel rounded) and turns on once it
// is at or below the threshold.
final class AutomaticEnergyUsageTests: XCTestCase {
    func testTurnsOnBelowTheThreshold() {
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.14))
        // 0.144 rounds to 14%.
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.144))
    }

    func testTurnsOnAtTheThreshold() {
        // 0.146, 0.15 and 0.153 all round to 15%.
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.146))
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.15))
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.153))
    }

    func testStaysOffAboveTheThreshold() {
        // 0.157 rounds to 16%.
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.157))
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.16))
    }

    // iOS reports the level in 5% steps (a status bar 43% arrives as 0.45), and the setting's thresholds are 5% steps:
    // a threshold turns on at its own step.
    func testFivePercentSteps() {
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.15))
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.1))
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.2))
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 45, batteryLevel: 0.45))
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 45, batteryLevel: 0.5))
    }

    func testEveryWholePercentage() {
        for threshold: Int32 in 5 ... 95 {
            for percentage in 0 ... 100 {
                let level = Float(percentage) / 100.0
                XCTAssertEqual(automaticEnergyUsageShouldBeOn(activationThreshold: threshold, batteryLevel: level), percentage <= Int(threshold), "threshold \(threshold), level \(level)")
            }
        }
    }

    func testUnknownLevelKeepsItOff() {
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: -1.0))
    }

    func testAlwaysOffAndAlwaysOnIgnoreTheLevel() {
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 4, batteryLevel: 0.01))
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 96, batteryLevel: 1.0))
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 96, batteryLevel: -1.0))
    }

    func testBatteryPercentageRoundsTheReportedLevel() {
        for percentage in 0 ... 100 {
            XCTAssertEqual(batteryPercentage(level: Float(percentage) / 100.0), percentage)
        }
        XCTAssertEqual(batteryPercentage(level: 0.53), 53)
        XCTAssertEqual(batteryPercentage(level: 0.59), 59)
        XCTAssertEqual(batteryPercentage(level: 0.153), 15)
        XCTAssertEqual(batteryPercentage(level: 0.157), 16)
        XCTAssertNil(batteryPercentage(level: -1.0))
    }

    func testLowPowerModeTurnsItOn() {
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.9, isLowPowerModeEnabled: true, thermalState: .nominal))
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 1.0, isLowPowerModeEnabled: true, thermalState: .fair))
    }

    func testThermalPressureTurnsItOn() {
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.9, isLowPowerModeEnabled: false, thermalState: .serious))
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.9, isLowPowerModeEnabled: false, thermalState: .critical))
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.9, isLowPowerModeEnabled: false, thermalState: .nominal))
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.9, isLowPowerModeEnabled: false, thermalState: .fair))
    }

    func testDisabledWinsOverLowPowerModeAndThermal() {
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 4, batteryLevel: 0.01, isLowPowerModeEnabled: true, thermalState: .critical))
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 0, batteryLevel: 0.9, isLowPowerModeEnabled: true, thermalState: .serious))
    }

    func testAlwaysOnIgnoresEverything() {
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 96, batteryLevel: 1.0, isLowPowerModeEnabled: false, thermalState: .nominal))
    }

    func testAdaptiveOffDoesNotOverrideBatteryThreshold() {
        // LPM with adaptive off: battery threshold decides
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.5, isLowPowerModeEnabled: true, thermalState: .nominal, adaptiveLowPowerAndThermal: false))
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.1, isLowPowerModeEnabled: true, thermalState: .nominal, adaptiveLowPowerAndThermal: false))
        // serious/critical with adaptive off: battery threshold decides
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.5, isLowPowerModeEnabled: false, thermalState: .serious, adaptiveLowPowerAndThermal: false))
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.5, isLowPowerModeEnabled: false, thermalState: .critical, adaptiveLowPowerAndThermal: false))
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.1, isLowPowerModeEnabled: false, thermalState: .serious, adaptiveLowPowerAndThermal: false))
        // adaptive on (default): pressure wins
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.5, isLowPowerModeEnabled: true, thermalState: .nominal))
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.5, isLowPowerModeEnabled: false, thermalState: .serious))
        // default param value is adaptive on
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.5, isLowPowerModeEnabled: false, thermalState: .critical, adaptiveLowPowerAndThermal: true))
    }
    
    func testBatteryStillAppliesWithoutPressure() {
        XCTAssertTrue(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.14, isLowPowerModeEnabled: false, thermalState: .nominal))
        XCTAssertFalse(automaticEnergyUsageShouldBeOn(activationThreshold: 15, batteryLevel: 0.16, isLowPowerModeEnabled: false, thermalState: .nominal))
    }

    func testThermalDwellActivatesImmediately() {
        var dwell = AutomaticEnergyUsageThermalDwell()
        let result = dwell.update(thermalState: .serious, now: 100.0)
        XCTAssertTrue(result.isThrottled)
        XCTAssertNil(result.remainingDwell)
    }

    func testThermalDwellStaysOnDuringTheCooldown() {
        var dwell = AutomaticEnergyUsageThermalDwell()
        _ = dwell.update(thermalState: .critical, now: 100.0)
        let during = dwell.update(thermalState: .nominal, now: 110.0)
        XCTAssertTrue(during.isThrottled)
        XCTAssertEqual(during.remainingDwell ?? 0.0, 30.0, accuracy: 0.001)
        XCTAssertEqual(dwell.update(thermalState: .nominal, now: 120.0).remainingDwell ?? 0.0, 20.0, accuracy: 0.001)
        let duringFair = dwell.update(thermalState: .fair, now: 139.0)
        XCTAssertTrue(duringFair.isThrottled)
    }

    func testThermalDwellTurnsOffAfterThirtySeconds() {
        var dwell = AutomaticEnergyUsageThermalDwell()
        _ = dwell.update(thermalState: .serious, now: 100.0)
        _ = dwell.update(thermalState: .nominal, now: 105.0)
        let after = dwell.update(thermalState: .nominal, now: 135.0)
        XCTAssertFalse(after.isThrottled)
        XCTAssertNil(after.remainingDwell)
        XCTAssertFalse(dwell.update(thermalState: .nominal, now: 200.0).isThrottled)
    }

    func testThermalDwellReheatingResetsTheCooldown() {
        var dwell = AutomaticEnergyUsageThermalDwell()
        _ = dwell.update(thermalState: .serious, now: 100.0)
        _ = dwell.update(thermalState: .nominal, now: 110.0)
        _ = dwell.update(thermalState: .critical, now: 120.0)
        let again = dwell.update(thermalState: .nominal, now: 125.0)
        XCTAssertTrue(again.isThrottled)
        XCTAssertEqual(again.remainingDwell ?? 0.0, 30.0, accuracy: 0.001)
        XCTAssertTrue(dwell.update(thermalState: .nominal, now: 154.0).isThrottled)
        XCTAssertFalse(dwell.update(thermalState: .nominal, now: 155.0).isThrottled)
    }

    func testThermalDwellColdIsNeverThrottled() {
        var dwell = AutomaticEnergyUsageThermalDwell()
        XCTAssertFalse(dwell.update(thermalState: .nominal, now: 1.0).isThrottled)
        XCTAssertFalse(dwell.update(thermalState: .fair, now: 2.0).isThrottled)
    }

    func testNextSwitchDelayDaytimeBeforeSunset() {
        XCTAssertEqual(nextAutomaticThemeSwitchDelay(nowSeconds: 12 * 3600, fromSeconds: 79200, toSeconds: 21600), 79200 - 12 * 3600)
    }

    func testNextSwitchDelayNighttimeBeforeMidnight() {
        XCTAssertEqual(nextAutomaticThemeSwitchDelay(nowSeconds: 23 * 3600, fromSeconds: 79200, toSeconds: 21600), 3600)
    }

    func testNextSwitchDelayAfterMidnightBeforeSunrise() {
        XCTAssertEqual(nextAutomaticThemeSwitchDelay(nowSeconds: 3600, fromSeconds: 79200, toSeconds: 21600), 21601 - 3600)
    }

    func testNextSwitchDelayExactBoundaries() {
        let atFrom = nextAutomaticThemeSwitchDelay(nowSeconds: 79200, fromSeconds: 79200, toSeconds: 21600)
        XCTAssertEqual(atFrom, 7200, "22:00 exactly: midnight is next")
        let atToEnd = nextAutomaticThemeSwitchDelay(nowSeconds: 21601, fromSeconds: 79200, toSeconds: 21600)
        XCTAssertEqual(atToEnd, 79200 - 21601, "06:00:01 exactly: sunset is next")
        XCTAssertGreaterThanOrEqual(nextAutomaticThemeSwitchDelay(nowSeconds: 0, fromSeconds: 0, toSeconds: 0), 1)
    }

    func testNextSwitchDelayNeverZeroOrNegative() {
        for now: Int32 in [0, 1, 43200, 86399] {
            for from: Int32 in [0, 21600, 79200] {
                for to: Int32 in [0, 21600, 79200] {
                    let delay = nextAutomaticThemeSwitchDelay(nowSeconds: now, fromSeconds: from, toSeconds: to)
                    XCTAssertGreaterThanOrEqual(delay, 1)
                    XCTAssertLessThanOrEqual(delay, 86400)
                }
            }
        }
    }
}
