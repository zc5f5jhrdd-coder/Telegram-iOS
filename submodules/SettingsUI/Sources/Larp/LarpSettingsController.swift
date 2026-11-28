// LarpSettingsController.swift
// The dedicated LARP settings screen, reached from the Appearance tab.
//
// Section layout:
//   Status            — Enabled toggle
//   Real values       — first name, last name, username, phone, bio (what to find)
//   Spoof values      — first name, last name, username, phone, bio (what to show)
//   Danger zone       — Clear all

import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramPresentationData
import ItemListUI
import PresentationDataUtils
import AccountContext

private final class LarpSettingsArguments {
    let toggleEnabled: (Bool) -> Void
    let updateReal: (LarpField, String) -> Void
    let updateSpoof: (LarpField, String) -> Void
    let clearAll: () -> Void

    init(
        toggleEnabled: @escaping (Bool) -> Void,
        updateReal: @escaping (LarpField, String) -> Void,
        updateSpoof: @escaping (LarpField, String) -> Void,
        clearAll: @escaping () -> Void
    ) {
        self.toggleEnabled = toggleEnabled
        self.updateReal = updateReal
        self.updateSpoof = updateSpoof
        self.clearAll = clearAll
    }
}

private enum LarpField: Int32 {
    case firstName = 0
    case lastName
    case username
    case phone
    case bio

    var title: String {
        switch self {
        case .firstName: return "First name"
        case .lastName:  return "Last name"
        case .username:  return "Username"
        case .phone:     return "Phone"
        case .bio:       return "Bio"
        }
    }
}

private enum LarpSettingsSection: Int32 {
    case status
    case real
    case spoof
    case danger
}

private enum LarpSettingsEntry: ItemListNodeEntry {
    case statusHeader(PresentationTheme, String)
    case enabled(PresentationTheme, String, Bool)
    case statusInfo(PresentationTheme, String)

    case realHeader(PresentationTheme, String)
    case realField(PresentationTheme, LarpField, String)

    case spoofHeader(PresentationTheme, String)
    case spoofField(PresentationTheme, LarpField, String)

    case dangerClear(PresentationTheme, String)

    var section: ItemListSectionId {
        switch self {
        case .statusHeader, .enabled, .statusInfo:
            return LarpSettingsSection.status.rawValue
        case .realHeader, .realField:
            return LarpSettingsSection.real.rawValue
        case .spoofHeader, .spoofField:
            return LarpSettingsSection.spoof.rawValue
        case .dangerClear:
            return LarpSettingsSection.danger.rawValue
        }
    }

    var stableId: Int32 {
        switch self {
        case .statusHeader:              return 0
        case .enabled:                   return 1
        case .statusInfo:                return 2
        case .realHeader:                return 10
        case let .realField(_, f, _):    return 100 + f.rawValue
        case .spoofHeader:               return 20
        case let .spoofField(_, f, _):   return 200 + f.rawValue
        case .dangerClear:               return 900
        }
    }

    static func == (lhs: LarpSettingsEntry, rhs: LarpSettingsEntry) -> Bool {
        switch (lhs, rhs) {
        case let (.statusHeader(a, t), .statusHeader(b, u)): return a === b && t == u
        case let (.enabled(a, t, v), .enabled(b, u, w)):     return a === b && t == u && v == w
        case let (.statusInfo(a, t), .statusInfo(b, u)):     return a === b && t == u
        case let (.realHeader(a, t), .realHeader(b, u)):     return a === b && t == u
        case let (.realField(a, f, t), .realField(b, g, u)): return a === b && f == g && t == u
        case let (.spoofHeader(a, t), .spoofHeader(b, u)):   return a === b && t == u
        case let (.spoofField(a, f, t), .spoofField(b, g, u)): return a === b && f == g && t == u
        case let (.dangerClear(a, t), .dangerClear(b, u)):   return a === b && t == u
        default: return false
        }
    }

    static func < (lhs: LarpSettingsEntry, rhs: LarpSettingsEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let args = arguments as! LarpSettingsArguments
        switch self {
        case let .statusHeader(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .enabled(_, title, value):
            return ItemListSwitchItem(
                presentationData: presentationData,
                title: title, value: value, sectionId: self.section, style: .blocks,
                updated: { v in args.toggleEnabled(v) }
            )
        case let .statusInfo(_, text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .realHeader(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .realField(_, field, current):
            return ItemListSingleLineInputItem(
                presentationData: presentationData,
                title: NSAttributedString(string: field.title),
                text: current,
                placeholder: "Your real \(field.title.lowercased())",
                type: .regular(capitalization: true, autocorrection: false),
                sectionId: self.section,
                textUpdated: { text in args.updateReal(field, text) },
                action: {}
            )
        case let .spoofHeader(_, text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .spoofField(_, field, current):
            return ItemListSingleLineInputItem(
                presentationData: presentationData,
                title: NSAttributedString(string: field.title),
                text: current,
                placeholder: "Shown \(field.title.lowercased())",
                type: .regular(capitalization: true, autocorrection: false),
                sectionId: self.section,
                textUpdated: { text in args.updateSpoof(field, text) },
                action: {}
            )
        case let .dangerClear(_, text):
            return ItemListActionItem(
                presentationData: presentationData,
                title: text,
                kind: .destructive,
                alignment: .natural,
                sectionId: self.section,
                style: .blocks,
                action: { args.clearAll() }
            )
        }
    }
}

private func larpSettingsEntries(theme: PresentationTheme, state: LarpSpoofState) -> [LarpSettingsEntry] {
    var entries: [LarpSettingsEntry] = []

    entries.append(.statusHeader(theme, "STATUS"))
    entries.append(.enabled(theme, "Enabled", state.enabled))
    entries.append(.statusInfo(theme, "When enabled, every match of a real value in text shown by the app is replaced with the corresponding spoof value. Nothing is sent to anyone."))

    entries.append(.realHeader(theme, "REAL VALUES (WHAT TO FIND)"))
    entries.append(.realField(theme, .firstName, state.realFirstName))
    entries.append(.realField(theme, .lastName,  state.realLastName))
    entries.append(.realField(theme, .username,  state.realUsername))
    entries.append(.realField(theme, .phone,     state.realPhone))
    entries.append(.realField(theme, .bio,       state.realBio))

    entries.append(.spoofHeader(theme, "SPOOF VALUES (WHAT TO SHOW)"))
    entries.append(.spoofField(theme, .firstName, state.spoofFirstName))
    entries.append(.spoofField(theme, .lastName,  state.spoofLastName))
    entries.append(.spoofField(theme, .username,  state.spoofUsername))
    entries.append(.spoofField(theme, .phone,     state.spoofPhone))
    entries.append(.spoofField(theme, .bio,       state.spoofBio))

    entries.append(.dangerClear(theme, "Clear all"))
    return entries
}

public func larpSettingsController(context: AccountContext) -> ViewController {
    let statePromise = ValuePromise<LarpSpoofState>(LarpSpoofStore.shared.state, ignoreRepeated: true)

    let arguments = LarpSettingsArguments(
        toggleEnabled: { v in
            LarpSpoofStore.shared.update { $0.enabled = v }
            statePromise.set(LarpSpoofStore.shared.state)
        },
        updateReal: { field, text in
            LarpSpoofStore.shared.update { s in
                switch field {
                case .firstName: s.realFirstName = text
                case .lastName:  s.realLastName = text
                case .username:  s.realUsername = text
                case .phone:     s.realPhone = text
                case .bio:       s.realBio = text
                }
            }
            statePromise.set(LarpSpoofStore.shared.state)
        },
        updateSpoof: { field, text in
            LarpSpoofStore.shared.update { s in
                switch field {
                case .firstName: s.spoofFirstName = text
                case .lastName:  s.spoofLastName = text
                case .username:  s.spoofUsername = text
                case .phone:     s.spoofPhone = text
                case .bio:       s.spoofBio = text
                }
            }
            statePromise.set(LarpSpoofStore.shared.state)
        },
        clearAll: {
            LarpSpoofStore.shared.clearAll()
            statePromise.set(LarpSpoofStore.shared.state)
        }
    )

    let signal = combineLatest(
        context.sharedContext.presentationData,
        statePromise.get()
    )
    |> map { presentationData, state -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let title = ItemListControllerTitle.text("LARP")
        let controllerState = ItemListControllerState(
            presentationData: ItemListPresentationData(presentationData),
            title: title,
            leftNavigationButton: nil,
            rightNavigationButton: nil,
            backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back),
            animateChanges: true
        )
        let listState = ItemListNodeState(
            presentationData: ItemListPresentationData(presentationData),
            entries: larpSettingsEntries(theme: presentationData.theme, state: state),
            style: .blocks,
            animateChanges: true
        )
        return (controllerState, (listState, arguments))
    }

    let controller = ItemListController(context: context, state: signal)
    return controller
}
