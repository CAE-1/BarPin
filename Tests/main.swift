import Foundation
import ServiceManagement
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

private final class TestLoginItem: LoginItem {
    enum Failure: Error { case denied }
    var status: SMAppService.Status = .notRegistered
    var registrationStatus: SMAppService.Status = .enabled
    var denied = false
    var calls: [Bool] = []

    func register() throws {
        calls.append(true)
        if denied { throw Failure.denied }
        status = registrationStatus
    }

    func unregister() throws {
        calls.append(false)
        if denied { throw Failure.denied }
        status = .notRegistered
    }
}

func verifyLoginItem() throws {
    let item = TestLoginItem()
    for enabled in [false, true, true, false, false] {
        check(try item.setLaunchAtLogin(enabled) == (enabled ? .enabled : .notRegistered))
    }
    check(item.calls == [true, false])
    item.registrationStatus = .requiresApproval
    check(try item.setLaunchAtLogin(true) == .requiresApproval)
    check(try item.setLaunchAtLogin(true) == .requiresApproval)
    check(try item.setLaunchAtLogin(false) == .notRegistered)
    check(item.calls == [true, false, true, false])

    item.denied = true
    for current in [SMAppService.Status.notRegistered, .enabled] {
        item.status = current
        do {
            _ = try item.setLaunchAtLogin(current != .enabled)
            fatalError("Login item failure was ignored")
        } catch TestLoginItem.Failure.denied {}
        check(item.status == current)
    }
}

try verifyRules()
try verifyLoginItem()
print("Passed rule validation, isolation and round trips, login item changes, approval and denial.")
