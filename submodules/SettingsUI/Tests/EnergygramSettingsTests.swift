import XCTest
import TelegramUIPreferences
@testable import SettingsUI

final class EnergygramSettingsTests: XCTestCase {
    func testDefaultSettings() {
        let settings = EnergygramPowerSavingSettings.defaultSettings
        XCTAssertTrue(settings.adaptiveLowPowerAndThermal)
        XCTAssertFalse(settings.limitRefreshRateTo60Hz)
        XCTAssertFalse(settings.limitAnimationsTo30Fps)
        XCTAssertFalse(settings.lowPowerGifGrid)
        XCTAssertFalse(settings.reduceGlassEffects)
        XCTAssertFalse(settings.disableWallpaperMotion)
        XCTAssertEqual(settings.activeManualOptimizationsCount, 0)
    }
    
    func testCodableRoundTrip() throws {
        var settings = EnergygramPowerSavingSettings.defaultSettings
        settings.limitRefreshRateTo60Hz = true
        settings.disableWallpaperMotion = true
        settings.adaptiveLowPowerAndThermal = false
        
        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(EnergygramPowerSavingSettings.self, from: data)
        XCTAssertEqual(decoded, settings)
        
        let root = EnergygramSettings(powerSaving: settings)
        let rootData = try JSONEncoder().encode(root)
        let decodedRoot = try JSONDecoder().decode(EnergygramSettings.self, from: rootData)
        XCTAssertEqual(decodedRoot, root)
    }
    
    func testMissingKeysDecodeToDefaults() throws {
        let decoded = try JSONDecoder().decode(EnergygramPowerSavingSettings.self, from: "{}".data(using: .utf8)!)
        XCTAssertEqual(decoded, EnergygramPowerSavingSettings.defaultSettings)
        
        let partial = try JSONDecoder().decode(EnergygramPowerSavingSettings.self, from: "{\"limitRefreshRateTo60Hz\":1}".data(using: .utf8)!)
        XCTAssertTrue(partial.limitRefreshRateTo60Hz)
        XCTAssertTrue(partial.adaptiveLowPowerAndThermal)
        XCTAssertFalse(partial.lowPowerGifGrid)
        
        let root = try JSONDecoder().decode(EnergygramSettings.self, from: "{}".data(using: .utf8)!)
        XCTAssertEqual(root, EnergygramSettings.defaultSettings)
    }
    
    func testAdaptiveDefaultsToTrueWhenAbsentButNotWhenZero() throws {
        let absent = try JSONDecoder().decode(EnergygramPowerSavingSettings.self, from: "{}".data(using: .utf8)!)
        XCTAssertTrue(absent.adaptiveLowPowerAndThermal)
        let zero = try JSONDecoder().decode(EnergygramPowerSavingSettings.self, from: "{\"adaptiveLowPowerAndThermal\":0}".data(using: .utf8)!)
        XCTAssertFalse(zero.adaptiveLowPowerAndThermal)
    }
    
    func testActiveManualOptimizationsCount() {
        var settings = EnergygramPowerSavingSettings.defaultSettings
        XCTAssertEqual(settings.activeManualOptimizationsCount, 0)
        settings.limitRefreshRateTo60Hz = true
        settings.limitAnimationsTo30Fps = true
        XCTAssertEqual(settings.activeManualOptimizationsCount, 2)
        settings.lowPowerGifGrid = true
        settings.reduceGlassEffects = true
        settings.disableWallpaperMotion = true
        XCTAssertEqual(settings.activeManualOptimizationsCount, 5)
        // adaptive is automatic, never counted
        settings.adaptiveLowPowerAndThermal = false
        XCTAssertEqual(settings.activeManualOptimizationsCount, 5)
    }
    
    func testSummaryEnglish() {
        var settings = EnergygramPowerSavingSettings.defaultSettings
        XCTAssertEqual(energygramPowerSavingSummary(settings: settings, languageCode: "en"), "Auto")
        settings.adaptiveLowPowerAndThermal = false
        XCTAssertEqual(energygramPowerSavingSummary(settings: settings, languageCode: "en"), "Off")
        settings.limitRefreshRateTo60Hz = true
        XCTAssertEqual(energygramPowerSavingSummary(settings: settings, languageCode: "en"), "1 on")
        settings.lowPowerGifGrid = true
        XCTAssertEqual(energygramPowerSavingSummary(settings: settings, languageCode: "en"), "2 on")
    }
    
    func testSummaryRussian() {
        var settings = EnergygramPowerSavingSettings.defaultSettings
        XCTAssertEqual(energygramPowerSavingSummary(settings: settings, languageCode: "ru"), "Авто")
        settings.adaptiveLowPowerAndThermal = false
        XCTAssertEqual(energygramPowerSavingSummary(settings: settings, languageCode: "ru"), "Выкл.")
        settings.limitRefreshRateTo60Hz = true
        XCTAssertEqual(energygramPowerSavingSummary(settings: settings, languageCode: "ru"), "1 вкл.")
        // ru-RU / ru_RU variants count as Russian
        XCTAssertEqual(energygramPowerSavingSummary(settings: settings, languageCode: "ru-RU"), "1 вкл.")
        XCTAssertEqual(energygramPowerSavingSummary(settings: settings, languageCode: "ru_RU"), "1 вкл.")
        XCTAssertEqual(energygramPowerSavingSummary(settings: settings, languageCode: "de"), "1 on")
    }
}
