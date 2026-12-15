import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import PresentationDataUtils
import AccountContext

public enum EnergygramPowerSavingItemType: CaseIterable {
    case adaptiveLowPowerAndThermal
    case limitRefreshRateTo60Hz
    case limitAnimationsTo30Fps
    case lowPowerGifGrid
    case reduceGlassEffects
    case disableWallpaperMotion
    
    var settingsKeyPath: WritableKeyPath<EnergygramPowerSavingSettings, Bool> {
        switch self {
        case .adaptiveLowPowerAndThermal:
            return \.adaptiveLowPowerAndThermal
        case .limitRefreshRateTo60Hz:
            return \.limitRefreshRateTo60Hz
        case .limitAnimationsTo30Fps:
            return \.limitAnimationsTo30Fps
        case .lowPowerGifGrid:
            return \.lowPowerGifGrid
        case .reduceGlassEffects:
            return \.reduceGlassEffects
        case .disableWallpaperMotion:
            return \.disableWallpaperMotion
        }
    }
    
    func titleAndText(languageCode: String) -> (UIImage?, String, String) {
        switch self {
        case .adaptiveLowPowerAndThermal:
            return (
                PresentationResourcesSettings.energygram,
                EnergygramStrings.adaptiveTitle(languageCode: languageCode),
                EnergygramStrings.adaptiveText(languageCode: languageCode)
            )
        case .limitRefreshRateTo60Hz:
            return (
                PresentationResourcesSettings.clock,
                EnergygramStrings.limitRefreshRateTitle(languageCode: languageCode),
                EnergygramStrings.limitRefreshRateText(languageCode: languageCode)
            )
        case .limitAnimationsTo30Fps:
            return (
                PresentationResourcesSettings.emojiTeal,
                EnergygramStrings.limitAnimationsTitle(languageCode: languageCode),
                EnergygramStrings.limitAnimationsText(languageCode: languageCode)
            )
        case .lowPowerGifGrid:
            return (
                PresentationResourcesSettings.gifs,
                EnergygramStrings.lowPowerGifGridTitle(languageCode: languageCode),
                EnergygramStrings.lowPowerGifGridText(languageCode: languageCode)
            )
        case .reduceGlassEffects:
            return (
                PresentationResourcesSettings.effects,
                EnergygramStrings.reduceGlassTitle(languageCode: languageCode),
                EnergygramStrings.reduceGlassText(languageCode: languageCode)
            )
        case .disableWallpaperMotion:
            return (
                PresentationResourcesSettings.appearance,
                EnergygramStrings.disableWallpaperMotionTitle(languageCode: languageCode),
                EnergygramStrings.disableWallpaperMotionText(languageCode: languageCode)
            )
        }
    }
}

public enum EnergygramPowerSavingEntryTag: ItemListItemTag, Equatable {
    case item(EnergygramPowerSavingItemType)
    
    public func isEqual(to other: ItemListItemTag) -> Bool {
        if let other = other as? EnergygramPowerSavingEntryTag, self == other {
            return true
        } else {
            return false
        }
    }
}

private final class EnergygramPowerSavingScreenArguments {
    let toggleItem: (EnergygramPowerSavingItemType) -> Void
    let openTelegramPowerSaving: () -> Void
    let resetToDefaults: () -> Void
    
    init(toggleItem: @escaping (EnergygramPowerSavingItemType) -> Void, openTelegramPowerSaving: @escaping () -> Void, resetToDefaults: @escaping () -> Void) {
        self.toggleItem = toggleItem
        self.openTelegramPowerSaving = openTelegramPowerSaving
        self.resetToDefaults = resetToDefaults
    }
}

private enum EnergygramPowerSavingScreenSection: Int32 {
    case automatic
    case displayAndRendering
    case telegramPowerSaving
    case reset
}

private enum EnergygramPowerSavingScreenEntry: ItemListNodeEntry {
    enum StableId: Hashable {
        case automaticHeader
        case adaptiveItem
        case displayHeader
        case item(EnergygramPowerSavingItemType)
        case displayFooter
        case telegramHeader
        case telegramLink
        case reset
    }
    
    case automaticHeader(String)
    case adaptiveItem(value: Bool)
    case displayHeader(String)
    case item(index: Int, type: EnergygramPowerSavingItemType, value: Bool)
    case displayFooter(String)
    case telegramHeader(String)
    case telegramLink(title: String, label: String)
    case reset(title: String, isDefault: Bool)
    
    var section: ItemListSectionId {
        switch self {
        case .automaticHeader, .adaptiveItem:
            return EnergygramPowerSavingScreenSection.automatic.rawValue
        case .displayHeader, .item, .displayFooter:
            return EnergygramPowerSavingScreenSection.displayAndRendering.rawValue
        case .telegramHeader, .telegramLink:
            return EnergygramPowerSavingScreenSection.telegramPowerSaving.rawValue
        case .reset:
            return EnergygramPowerSavingScreenSection.reset.rawValue
        }
    }
    
    var sortIndex: Int {
        switch self {
        case .automaticHeader:
            return -8
        case .adaptiveItem:
            return -7
        case .displayHeader:
            return -6
        case let .item(index, _, _):
            return index
        case .displayFooter:
            return 100
        case .telegramHeader:
            return 101
        case .telegramLink:
            return 102
        case .reset:
            return 103
        }
    }
    
    var stableId: StableId {
        switch self {
        case .automaticHeader:
            return .automaticHeader
        case .adaptiveItem:
            return .adaptiveItem
        case .displayHeader:
            return .displayHeader
        case let .item(_, type, _):
            return .item(type)
        case .displayFooter:
            return .displayFooter
        case .telegramHeader:
            return .telegramHeader
        case .telegramLink:
            return .telegramLink
        case .reset:
            return .reset
        }
    }
    
    static func <(lhs: EnergygramPowerSavingScreenEntry, rhs: EnergygramPowerSavingScreenEntry) -> Bool {
        return lhs.sortIndex < rhs.sortIndex
    }
    
    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! EnergygramPowerSavingScreenArguments
        let languageCode = presentationData.strings.primaryComponent.languageCode
        switch self {
        case let .automaticHeader(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .adaptiveItem(value):
            let (icon, title, text) = EnergygramPowerSavingItemType.adaptiveLowPowerAndThermal.titleAndText(languageCode: languageCode)
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, icon: icon, title: title, text: text, value: value, enableInteractiveChanges: true, maximumNumberOfLines: 2, sectionId: self.section, style: .blocks, updated: { _ in
                arguments.toggleItem(.adaptiveLowPowerAndThermal)
            }, tag: EnergygramPowerSavingEntryTag.item(.adaptiveLowPowerAndThermal))
        case let .displayHeader(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .item(_, type, value):
            let (icon, title, text) = type.titleAndText(languageCode: languageCode)
            return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, icon: icon, title: title, text: text, value: value, enableInteractiveChanges: true, maximumNumberOfLines: 2, sectionId: self.section, style: .blocks, updated: { _ in
                arguments.toggleItem(type)
            }, tag: EnergygramPowerSavingEntryTag.item(type))
        case let .displayFooter(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .telegramHeader(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .telegramLink(title, label):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: PresentationResourcesSettings.powerSaving, title: title, label: label, sectionId: self.section, style: .blocks, action: {
                arguments.openTelegramPowerSaving()
            })
        case let .reset(title, isDefault):
            return ItemListActionItem(presentationData: presentationData, systemStyle: .glass, title: title, kind: isDefault ? .disabled : .destructive, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                if !isDefault {
                    arguments.resetToDefaults()
                }
            })
        }
    }
}

public func energygramPowerSavingSettingsScreen(context: AccountContext, focusOnItemTag: EnergygramPowerSavingEntryTag? = nil) -> ViewController {
    var pushControllerImpl: ((ViewController) -> Void)?
    
    let arguments = EnergygramPowerSavingScreenArguments(
        toggleItem: { type in
            let _ = updateEnergygramSettingsInteractively(accountManager: context.sharedContext.accountManager, { settings in
                var settings = settings
                settings.powerSaving[keyPath: type.settingsKeyPath] = !settings.powerSaving[keyPath: type.settingsKeyPath]
                return settings
            }).start()
        },
        openTelegramPowerSaving: {
            pushControllerImpl?(energySavingSettingsScreen(context: context))
        },
        resetToDefaults: {
            let _ = updateEnergygramSettingsInteractively(accountManager: context.sharedContext.accountManager, { settings in
                var settings = settings
                settings.powerSaving = .defaultSettings
                return settings
            }).start()
        }
    )
    
    let signal = combineLatest(
        context.sharedContext.presentationData,
        context.sharedContext.accountManager.sharedData(keys: [ApplicationSpecificSharedDataKeys.energygramSettings, ApplicationSpecificSharedDataKeys.automaticMediaDownloadSettings]))
        |> deliverOnMainQueue
        |> map { presentationData, sharedData -> (ItemListControllerState, (ItemListNodeState, Any)) in
            let energygramSettings: EnergygramSettings = sharedData.entries[ApplicationSpecificSharedDataKeys.energygramSettings]?.get(EnergygramSettings.self) ?? .defaultSettings
            let automaticMediaDownloadSettings: MediaAutoDownloadSettings = sharedData.entries[ApplicationSpecificSharedDataKeys.automaticMediaDownloadSettings]?.get(MediaAutoDownloadSettings.self) ?? .defaultSettings
            let languageCode = presentationData.strings.primaryComponent.languageCode
            
            var entries: [EnergygramPowerSavingScreenEntry] = []
            entries.append(.automaticHeader(EnergygramStrings.automaticSectionHeader(languageCode: languageCode)))
            entries.append(.adaptiveItem(value: energygramSettings.powerSaving.adaptiveLowPowerAndThermal))
            entries.append(.displayHeader(EnergygramStrings.displaySectionHeader(languageCode: languageCode)))
            for type in EnergygramPowerSavingItemType.allCases {
                if type == .adaptiveLowPowerAndThermal {
                    continue
                }
                entries.append(.item(index: entries.count, type: type, value: energygramSettings.powerSaving[keyPath: type.settingsKeyPath]))
            }
            entries.append(.displayFooter(EnergygramStrings.powerSavingFooter(languageCode: languageCode)))
            entries.append(.telegramHeader(EnergygramStrings.telegramSectionHeader(languageCode: languageCode)))
            let telegramLabel = automaticEnergyUsageShouldBeOn(activationThreshold: automaticMediaDownloadSettings.energyUsageSettings.activationThreshold, batteryLevel: UIDevice.current.batteryLevel, isLowPowerModeEnabled: ProcessInfo.processInfo.isLowPowerModeEnabled, thermalState: ProcessInfo.processInfo.thermalState, adaptiveLowPowerAndThermal: energygramSettings.powerSaving.adaptiveLowPowerAndThermal) ? presentationData.strings.Settings_PowerSavingOn : presentationData.strings.Settings_PowerSavingOff
            entries.append(.telegramLink(title: EnergygramStrings.telegramLinkTitle(languageCode: languageCode), label: telegramLabel))
            entries.append(.reset(title: EnergygramStrings.resetTitle(languageCode: languageCode), isDefault: energygramSettings.powerSaving == .defaultSettings))
            
            let controllerState = ItemListControllerState(
                presentationData: ItemListPresentationData(presentationData),
                title: .text(EnergygramStrings.powerSavingTitle(languageCode: languageCode)),
                leftNavigationButton: nil,
                rightNavigationButton: nil,
                backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back),
                animateChanges: false
            )
            let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, ensureVisibleItemTag: focusOnItemTag, emptyStateItem: nil, animateChanges: true)
            
            return (controllerState, (listState, arguments))
    }
    
    let controller = ItemListController(context: context, state: signal)
    pushControllerImpl = { [weak controller] c in
        if let controller = controller {
            (controller.navigationController as? NavigationController)?.pushViewController(c)
        }
    }
    
    if let focusOnItemTag {
        var didFocusOnItem = false
        controller.afterTransactionCompleted = { [weak controller] in
            if !didFocusOnItem, let controller {
                controller.forEachItemNode { itemNode in
                    if let itemNode = itemNode as? ItemListItemNode, let tag = itemNode.tag, tag.isEqual(to: focusOnItemTag) {
                        didFocusOnItem = true
                        itemNode.displayHighlight()
                    }
                }
            }
        }
    }
    
    return controller
}
