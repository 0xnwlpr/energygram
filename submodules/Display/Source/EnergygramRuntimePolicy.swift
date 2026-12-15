import Foundation
import SwiftSignalKit

public struct EnergygramRuntimePowerPolicy: Equatable {
    public var adaptiveLowPowerAndThermal: Bool
    public var limitRefreshRateTo60Hz: Bool
    public var limitAnimationsTo30Fps: Bool
    public var lowPowerGifGrid: Bool
    public var reduceGlassEffects: Bool
    public var disableWallpaperMotion: Bool
    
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
    
    public static let `default` = EnergygramRuntimePowerPolicy(
        adaptiveLowPowerAndThermal: true,
        limitRefreshRateTo60Hz: false,
        limitAnimationsTo30Fps: false,
        lowPowerGifGrid: false,
        reduceGlassEffects: false,
        disableWallpaperMotion: false
    )
}

public enum EnergygramRuntimePolicy {
    public static let didChangeNotification = Notification.Name("EnergygramRuntimePolicyDidChangeNotification")
    
    private static let _power = Atomic<EnergygramRuntimePowerPolicy>(value: .default)
    
    public static var power: EnergygramRuntimePowerPolicy {
        return self._power.with { $0 }
    }
    
    public static func updatePower(_ policy: EnergygramRuntimePowerPolicy) {
        let previous = self._power.swap(policy)
        if previous != policy {
            if Thread.isMainThread {
                NotificationCenter.default.post(name: self.didChangeNotification, object: nil)
            } else {
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: self.didChangeNotification, object: nil)
                }
            }
        }
    }
}
