import Foundation
import TelegramCore
import SwiftSignalKit

public struct EnergygramPowerSavingSettings: Codable, Equatable {
    public var adaptiveLowPowerAndThermal: Bool
    public var limitRefreshRateTo60Hz: Bool
    public var limitAnimationsTo30Fps: Bool
    public var lowPowerGifGrid: Bool
    public var reduceGlassEffects: Bool
    public var disableWallpaperMotion: Bool
    
    public static var defaultSettings: EnergygramPowerSavingSettings {
        return EnergygramPowerSavingSettings(
            adaptiveLowPowerAndThermal: true,
            limitRefreshRateTo60Hz: false,
            limitAnimationsTo30Fps: false,
            lowPowerGifGrid: false,
            reduceGlassEffects: false,
            disableWallpaperMotion: false
        )
    }
    
    public var activeManualOptimizationsCount: Int {
        var count = 0
        if self.limitRefreshRateTo60Hz {
            count += 1
        }
        if self.limitAnimationsTo30Fps {
            count += 1
        }
        if self.lowPowerGifGrid {
            count += 1
        }
        if self.reduceGlassEffects {
            count += 1
        }
        if self.disableWallpaperMotion {
            count += 1
        }
        return count
    }
    
    public init(
        adaptiveLowPowerAndThermal: Bool,
        limitRefreshRateTo60Hz: Bool,
        limitAnimationsTo30Fps: Bool,
        lowPowerGifGrid: Bool,
        reduceGlassEffects: Bool,
        disableWallpaperMotion: Bool
    ) {
        self.adaptiveLowPowerAndThermal = adaptiveLowPowerAndThermal
        self.limitRefreshRateTo60Hz = limitRefreshRateTo60Hz
        self.limitAnimationsTo30Fps = limitAnimationsTo30Fps
        self.lowPowerGifGrid = lowPowerGifGrid
        self.reduceGlassEffects = reduceGlassEffects
        self.disableWallpaperMotion = disableWallpaperMotion
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: StringCodingKey.self)
        self.adaptiveLowPowerAndThermal = (try container.decodeIfPresent(Int32.self, forKey: "adaptiveLowPowerAndThermal") ?? 1) != 0
        self.limitRefreshRateTo60Hz = (try container.decodeIfPresent(Int32.self, forKey: "limitRefreshRateTo60Hz") ?? 0) != 0
        self.limitAnimationsTo30Fps = (try container.decodeIfPresent(Int32.self, forKey: "limitAnimationsTo30Fps") ?? 0) != 0
        self.lowPowerGifGrid = (try container.decodeIfPresent(Int32.self, forKey: "lowPowerGifGrid") ?? 0) != 0
        self.reduceGlassEffects = (try container.decodeIfPresent(Int32.self, forKey: "reduceGlassEffects") ?? 0) != 0
        self.disableWallpaperMotion = (try container.decodeIfPresent(Int32.self, forKey: "disableWallpaperMotion") ?? 0) != 0
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: StringCodingKey.self)
        try container.encode((self.adaptiveLowPowerAndThermal ? 1 : 0) as Int32, forKey: "adaptiveLowPowerAndThermal")
        try container.encode((self.limitRefreshRateTo60Hz ? 1 : 0) as Int32, forKey: "limitRefreshRateTo60Hz")
        try container.encode((self.limitAnimationsTo30Fps ? 1 : 0) as Int32, forKey: "limitAnimationsTo30Fps")
        try container.encode((self.lowPowerGifGrid ? 1 : 0) as Int32, forKey: "lowPowerGifGrid")
        try container.encode((self.reduceGlassEffects ? 1 : 0) as Int32, forKey: "reduceGlassEffects")
        try container.encode((self.disableWallpaperMotion ? 1 : 0) as Int32, forKey: "disableWallpaperMotion")
    }
}

public struct EnergygramSettings: Codable, Equatable {
    public var powerSaving: EnergygramPowerSavingSettings
    
    public static var defaultSettings: EnergygramSettings {
        return EnergygramSettings(powerSaving: .defaultSettings)
    }
    
    public init(powerSaving: EnergygramPowerSavingSettings) {
        self.powerSaving = powerSaving
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: StringCodingKey.self)
        self.powerSaving = try container.decodeIfPresent(EnergygramPowerSavingSettings.self, forKey: "powerSaving") ?? .defaultSettings
    }
    
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: StringCodingKey.self)
        try container.encode(self.powerSaving, forKey: "powerSaving")
    }
}

public func updateEnergygramSettingsInteractively(accountManager: AccountManager<TelegramAccountManagerTypes>, _ f: @escaping (EnergygramSettings) -> EnergygramSettings) -> Signal<Void, NoError> {
    return accountManager.transaction { transaction -> Void in
        transaction.updateSharedData(ApplicationSpecificSharedDataKeys.energygramSettings, { entry in
            let currentSettings: EnergygramSettings
            if let entry = entry?.get(EnergygramSettings.self) {
                currentSettings = entry
            } else {
                currentSettings = EnergygramSettings.defaultSettings
            }
            return SharedPreferencesEntry(f(currentSettings))
        })
    }
}
