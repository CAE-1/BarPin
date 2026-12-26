import Foundation

public enum Rule: String, CaseIterable {
    case system, show, hide

    var value: CFBoolean? {
        switch self {
        case .system: return nil
        case .show: return kCFBooleanTrue
        case .hide: return kCFBooleanFalse
        }
    }
}

public enum RuleError: Error, Equatable {
    case invalidDomain, unexpectedType, synchronizationFailed, verificationFailed
}

/// A single, explicit application domain. Never write to the global search list.
public struct ApplicationID: Hashable {
    public let value: String

    public init(_ id: String) throws {
        let components = id.split(separator: ".", omittingEmptySubsequences: false)
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-")
        guard components.count >= 2, !components.contains(where: { $0.isEmpty }),
              id.utf8.count <= 255,
              components.allSatisfy({ part in part.unicodeScalars.allSatisfy(allowed.contains) }),
              ![".globalpreferences", "com.apple.globalpreferences",
                "com.apple.globaldomain", "org.barpin.app"].contains(id.lowercased())
        else { throw RuleError.invalidDomain }
        value = id
    }
}

public struct Rules {
    public static let key = "AppleMenuBarVisibleInFullscreen"
    public init() {}

    public var globalRule: Rule {
        UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)?[Self.key] as? Bool == true
            ? .show : .hide
    }

    private func sync(_ id: ApplicationID) throws {
        guard CFPreferencesSynchronize(id.value as CFString, kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        else { throw RuleError.synchronizationFailed }
    }

    public func read(_ id: ApplicationID) throws -> Rule {
        try sync(id)
        guard let value = CFPreferencesCopyValue(Self.key as CFString, id.value as CFString,
                                                 kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        else { return .system }
        guard CFGetTypeID(value) == CFBooleanGetTypeID(), let flag = value as? Bool
        else { throw RuleError.unexpectedType }
        return flag ? .show : .hide
    }

    public func set(_ rule: Rule, for id: ApplicationID) throws {
        if try read(id) == rule { return }
        CFPreferencesSetValue(Self.key as CFString, rule.value, id.value as CFString,
                              kCFPreferencesCurrentUser, kCFPreferencesAnyHost)
        guard try read(id) == rule else { throw RuleError.verificationFailed }
    }
}
