// LarpSpoofSwap.swift
// String swap pipeline used by display sites. Public so other modules can call
// into it. If LARP is disabled or empty, returns input unchanged.

import Foundation

public enum LarpSpoofSwap {

    public struct Pair {
        public let real: String
        public let spoof: String
    }

    /// Applies every real→spoof pair to `input` and returns the swapped string.
    /// The matching is case-insensitive, whole-substring, and skips empty pairs.
    public static func apply(_ input: String) -> String {
        let s = LarpSpoofStore.shared.state
        guard s.enabled, !input.isEmpty else { return input }
        var result = input
        let pairs: [Pair] = [
            Pair(real: s.realFirstName, spoof: s.spoofFirstName),
            Pair(real: s.realLastName,  spoof: s.spoofLastName),
            Pair(real: s.realUsername,  spoof: s.spoofUsername),
            Pair(real: s.realPhone,     spoof: s.spoofPhone),
            Pair(real: s.realBio,       spoof: s.spoofBio),
        ]
        for p in pairs {
            guard !p.real.isEmpty else { continue }
            result = result.replacingOccurrences(
                of: p.real, with: p.spoof, options: [.caseInsensitive], range: nil
            )
        }
        return result
    }

    public static func applyAttributed(_ input: NSAttributedString) -> NSAttributedString {
        let s = LarpSpoofStore.shared.state
        guard s.enabled else { return input }
        let mutable = NSMutableAttributedString(attributedString: input)
        let text = mutable.string
        let pairs: [Pair] = [
            Pair(real: s.realFirstName, spoof: s.spoofFirstName),
            Pair(real: s.realLastName,  spoof: s.spoofLastName),
            Pair(real: s.realUsername,  spoof: s.spoofUsername),
            Pair(real: s.realPhone,     spoof: s.spoofPhone),
            Pair(real: s.realBio,       spoof: s.spoofBio),
        ]
        var changed = false
        for p in pairs {
            guard !p.real.isEmpty else { continue }
            let plain = NSMutableAttributedString(string: text)
            let r = (plain.string as NSString).range(of: p.real, options: [.caseInsensitive])
            if r.location != NSNotFound {
                mutable.replaceCharacters(in: r, with: p.spoof)
                changed = true
            }
        }
        return changed ? mutable : input
    }
}
