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

private final class EnergygramSettingsScreenArguments {
    let openPowerSaving: () -> Void
    
    init(openPowerSaving: @escaping () -> Void) {
        self.openPowerSaving = openPowerSaving
    }
}

private enum EnergygramSettingsScreenSection: Int32 {
    case main
}

private enum EnergygramSettingsScreenEntry: ItemListNodeEntry {
    enum StableId: Hashable {
        case header
        case powerSaving
        case footer
    }
    
    case header(String)
    case powerSaving(title: String, label: String)
    case footer(String)
    
    var section: ItemListSectionId {
        return EnergygramSettingsScreenSection.main.rawValue
    }
    
    var sortIndex: Int {
        switch self {
        case .header:
            return 0
        case .powerSaving:
            return 1
        case .footer:
            return 2
        }
    }
    
    var stableId: StableId {
        switch self {
        case .header:
            return .header
        case .powerSaving:
            return .powerSaving
        case .footer:
            return .footer
        }
    }
    
    static func <(lhs: EnergygramSettingsScreenEntry, rhs: EnergygramSettingsScreenEntry) -> Bool {
        return lhs.sortIndex < rhs.sortIndex
    }
    
    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! EnergygramSettingsScreenArguments
        switch self {
        case let .header(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .powerSaving(title, label):
            return ItemListDisclosureItem(presentationData: presentationData, systemStyle: .glass, icon: PresentationResourcesSettings.energygram, title: title, label: label, sectionId: self.section, style: .blocks, action: {
                arguments.openPowerSaving()
            })
        case let .footer(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        }
    }
}

public func energygramSettingsScreen(context: AccountContext) -> ViewController {
    var pushControllerImpl: ((ViewController) -> Void)?
    
    let arguments = EnergygramSettingsScreenArguments(openPowerSaving: {
        pushControllerImpl?(energygramPowerSavingSettingsScreen(context: context))
    })
    
    let signal = combineLatest(
        context.sharedContext.presentationData,
        context.sharedContext.accountManager.sharedData(keys: [ApplicationSpecificSharedDataKeys.energygramSettings]))
        |> deliverOnMainQueue
        |> map { presentationData, sharedData -> (ItemListControllerState, (ItemListNodeState, Any)) in
            let energygramSettings: EnergygramSettings = sharedData.entries[ApplicationSpecificSharedDataKeys.energygramSettings]?.get(EnergygramSettings.self) ?? .defaultSettings
            let languageCode = presentationData.strings.primaryComponent.languageCode
            
            var entries: [EnergygramSettingsScreenEntry] = []
            entries.append(.header(EnergygramStrings.sectionHeader(languageCode: languageCode)))
            entries.append(.powerSaving(
                title: EnergygramStrings.powerSavingItemTitle(languageCode: languageCode),
                label: energygramPowerSavingSummary(settings: energygramSettings.powerSaving, languageCode: languageCode)
            ))
            entries.append(.footer(EnergygramStrings.menuFooter(languageCode: languageCode)))
            
            let controllerState = ItemListControllerState(
                presentationData: ItemListPresentationData(presentationData),
                title: .text(EnergygramStrings.menuTitle(languageCode: languageCode)),
                leftNavigationButton: nil,
                rightNavigationButton: nil,
                backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back),
                animateChanges: false
            )
            let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, emptyStateItem: nil, animateChanges: true)
            
            return (controllerState, (listState, arguments))
    }
    
    let controller = ItemListController(context: context, state: signal)
    pushControllerImpl = { [weak controller] c in
        if let controller = controller {
            (controller.navigationController as? NavigationController)?.pushViewController(c)
        }
    }
    
    return controller
}
