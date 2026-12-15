import Foundation
import TelegramUIPreferences

public enum EnergygramStrings {
    public static func isRussian(languageCode: String) -> Bool {
        let lower = languageCode.lowercased()
        return lower == "ru" || lower.hasPrefix("ru-") || lower.hasPrefix("ru_")
    }
    
    public static func menuTitle(languageCode: String) -> String {
        return "Energygram"
    }
    
    public static func sectionHeader(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "НАСТРОЙКИ ENERGYGRAM" : "ENERGYGRAM SETTINGS"
    }
    
    public static func powerSavingItemTitle(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "Энергосбережение" : "Power Saving"
    }
    
    public static func menuFooter(languageCode: String) -> String {
        if isRussian(languageCode: languageCode) {
            return "Базовые оптимизации Energygram всегда активны автоматически и не меняют интерфейс: пауза анимаций в фоне, повтор GIF без перезапуска декодера, точная работа GPS/компаса и таймеров."
        }
        return "Baseline Energygram optimizations are always active automatically without changing the UI: background animation pause, GIF seek-loops, precise GPS/compass and timer behavior."
    }
    
    public static func powerSavingTitle(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "Энергосбережение" : "Power Saving"
    }
    
    public static func automaticSectionHeader(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "АВТОМАТИЧЕСКАЯ ОПТИМИЗАЦИЯ" : "AUTOMATIC OPTIMIZATION"
    }
    
    public static func displaySectionHeader(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "ЭКРАН И РЕНДЕРИНГ" : "DISPLAY & RENDERING"
    }
    
    public static func telegramSectionHeader(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "СТАНДАРТНЫЕ НАСТРОЙКИ TELEGRAM" : "TELEGRAM POWER SAVING"
    }
    
    public static func adaptiveTitle(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "Адаптация к LPM и нагреву" : "Low Power Mode & Thermal"
    }
    
    public static func adaptiveText(languageCode: String) -> String {
        if isRussian(languageCode: languageCode) {
            return "Автоматически снижает частоту экрана, анимаций и GIF при энергосбережении iOS или сильном нагреве."
        }
        return "Automatically lowers refresh rate, animations, and GIF grid rate under iOS Low Power Mode or serious thermal load."
    }
    
    public static func limitRefreshRateTitle(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "Ограничить частоту до 60 Гц" : "Limit Refresh Rate to 60 Hz"
    }
    
    public static func limitRefreshRateText(languageCode: String) -> String {
        if isRussian(languageCode: languageCode) {
            return "Снижает ProMotion 120 Гц до 60 Гц в списках и анимациях."
        }
        return "Caps ProMotion 120 Hz displays to 60 Hz in lists and animations."
    }
    
    public static func limitAnimationsTitle(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "Эмодзи и стикеры 30 FPS" : "Emoji & Stickers at 30 FPS"
    }
    
    public static func limitAnimationsText(languageCode: String) -> String {
        if isRussian(languageCode: languageCode) {
            return "Снижает частоту кастомных эмодзи и 60 FPS стикеров вдвое без замедления анимации."
        }
        return "Halves custom emoji and 60 FPS sticker render rate while keeping 1.0x speed."
    }
    
    public static func lowPowerGifGridTitle(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "Экономная сетка GIF (15 FPS)" : "Low-Power GIF Grid (15 FPS)"
    }
    
    public static func lowPowerGifGridText(languageCode: String) -> String {
        if isRussian(languageCode: languageCode) {
            return "Снижает нагрузку CPU при просмотре сетки GIF."
        }
        return "Reduces CPU decoding load while browsing GIF grids."
    }
    
    public static func reduceGlassTitle(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "Упростить Liquid Glass" : "Reduce Liquid Glass"
    }
    
    public static func reduceGlassText(languageCode: String) -> String {
        if isRussian(languageCode: languageCode) {
            return "Отключает UIGlassEffect на iOS 26+ (полностью применяется для новых экранов или после перезапуска)."
        }
        return "Disables heavy UIGlassEffect on iOS 26+ (fully applies to newly opened screens or after restart)."
    }
    
    public static func disableWallpaperMotionTitle(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "Отключить параллакс обоев" : "Disable Wallpaper Parallax"
    }
    
    public static func disableWallpaperMotionText(languageCode: String) -> String {
        if isRussian(languageCode: languageCode) {
            return "Отключает сдвиг обоев по гироскопу."
        }
        return "Disables gyroscope tilt motion on chat wallpapers."
    }
    
    public static func powerSavingFooter(languageCode: String) -> String {
        if isRussian(languageCode: languageCode) {
            return "Базовые оптимизации Energygram всегда активны автоматически и не меняют интерфейс: пауза анимаций в фоне, повтор GIF без перезапуска декодера, точная работа GPS/компаса и таймеров."
        }
        return "Baseline Energygram optimizations are always active automatically without changing the UI: background animation pause, GIF seek-loops, precise GPS/compass and timer behavior."
    }
    
    public static func telegramLinkTitle(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "Автоплей медиа и порог заряда" : "Media Autoplay & Battery Limit"
    }
    
    public static func resetTitle(languageCode: String) -> String {
        return isRussian(languageCode: languageCode) ? "Сбросить настройки" : "Reset to Defaults"
    }
}

public func energygramPowerSavingSummary(
    settings: EnergygramPowerSavingSettings,
    languageCode: String
) -> String {
    let count = settings.activeManualOptimizationsCount
    if count > 0 {
        return EnergygramStrings.isRussian(languageCode: languageCode) ? "\(count) вкл." : "\(count) on"
    } else if settings.adaptiveLowPowerAndThermal {
        return EnergygramStrings.isRussian(languageCode: languageCode) ? "Авто" : "Auto"
    } else {
        return EnergygramStrings.isRussian(languageCode: languageCode) ? "Выкл." : "Off"
    }
}
