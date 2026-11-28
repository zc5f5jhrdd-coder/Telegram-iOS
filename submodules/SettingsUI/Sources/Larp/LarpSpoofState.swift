// LarpSpoofState.swift
// Persistent store for LARP spoof values. NSUserDefaults-backed because the
// spoof is machine-local and must never leave the device.
//
// Mirrors the state shape of the 12.6.x in-tree LARP (RSPOOF this account).

import Foundation

public struct LarpSpoofState: Codable, Equatable {
    public var enabled: Bool
    public var realFirstName: String
    public var realLastName: String
    public var realUsername: String
    public var realPhone: String
    public var realBio: String
    public var spoofFirstName: String
    public var spoofLastName: String
    public var spoofUsername: String
    public var spoofPhone: String
    public var spoofBio: String

    public static let `default` = LarpSpoofState(
        enabled: false,
        realFirstName: "", realLastName: "", realUsername: "", realPhone: "", realBio: "",
        spoofFirstName: "", spoofLastName: "", spoofUsername: "", spoofPhone: "", spoofBio: ""
    )

    public init(
        enabled: Bool,
        realFirstName: String, realLastName: String, realUsername: String,
        realPhone: String, realBio: String,
        spoofFirstName: String, spoofLastName: String, spoofUsername: String,
        spoofPhone: String, spoofBio: String
    ) {
        self.enabled = enabled
        self.realFirstName = realFirstName; self.realLastName = realLastName
        self.realUsername = realUsername;   self.realPhone = realPhone
        self.realBio = realBio
        self.spoofFirstName = spoofFirstName; self.spoofLastName = spoofLastName
        self.spoofUsername = spoofUsername;   self.spoofPhone = spoofPhone
        self.spoofBio = spoofBio
    }
}

public final class LarpSpoofStore {
    public static let shared = LarpSpoofStore()

    public static let didChangeNotification = Notification.Name("LarpSpoofStoreDidChange")

    private static let defaultsKey = "Larp_RSpoofState_v1"

    public private(set) var state: LarpSpoofState

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
           let decoded = try? JSONDecoder().decode(LarpSpoofState.self, from: data) {
            self.state = decoded
        } else {
            self.state = .default
        }
    }

    public func update(_ mutate: (inout LarpSpoofState) -> Void) {
        var next = self.state
        mutate(&next)
        if next == self.state { return }
        self.state = next
        if let data = try? JSONEncoder().encode(next) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
        NotificationCenter.default.post(name: Self.didChangeNotification, object: nil)
    }

    public func clearAll() {
        self.update { s in s = .default }
    }
}
