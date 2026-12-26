import Foundation
import BarPinCore

func check(_ condition: Bool, _ message: String = #function, line: UInt = #line) {
    precondition(condition, "\(message) failed at line \(line)")
}

func verifyRules() throws {
    for id in ["", "-g", "NSGlobalDomain", ".GlobalPreferences", "com.apple.GlobalPreferences",
               "kCFPreferencesAnyApplication", "org.barpin.app", "demo..app", "a.b/c", "../a", "a.b\n"] {
        check((try? ApplicationID(id)) == nil, "Reject invalid domain")
    }
    let store = Rules()
    let id = try ApplicationID("org.barpin.test." + UUID().uuidString)
    let defaults = UserDefaults(suiteName: id.value)!
    defer { defaults.removePersistentDomain(forName: id.value) }
    defaults.set("keep", forKey: "Other")
    defaults.synchronize()
    let global = store.globalRule
    check(try store.read(id) == .system)
    for rule in [Rule.show, .show, .hide, .system] {
        try store.set(rule, for: id)
        check(try store.read(id) == rule)
        check(store.globalRule == global)
        let domain = defaults.persistentDomain(forName: id.value)
        check(domain?["Other"] as? String == "keep")
        if rule == .system { check(domain?[Rules.key] == nil) }
        else { check(domain?[Rules.key] as? Bool == (rule == .show)) }
    }
    defaults.set("unexpected", forKey: Rules.key)
    defaults.synchronize()
    do {
        try store.set(.hide, for: id)
        fatalError("Unexpected type was overwritten")
    } catch RuleError.unexpectedType {}
    check(defaults.string(forKey: Rules.key) == "unexpected")
}

try verifyRules()
print("Passed: domain validation, round trips, idempotence, global and sibling isolation, type protection.")
