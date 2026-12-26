import ServiceManagement

public protocol LoginItem {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
}

extension SMAppService: LoginItem {}

public extension LoginItem {
    /// System Settings can revoke approval independently of the app.
    func setLaunchAtLogin(_ enabled: Bool) throws -> SMAppService.Status {
        let current = status
        if enabled {
            if current == .enabled || current == .requiresApproval { return current }
            try register()
        } else {
            if current == .notRegistered || current == .notFound { return current }
            try unregister()
        }
        return status
    }
}
