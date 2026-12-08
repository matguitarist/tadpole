import Foundation
import TadpoleCore

extension ScriptExtenderReason {
    /// How Tadpole knows a mod needs the Script Extender, when it ships none of its scripts (nil when it does).
    var explanation: String? {
        switch self {
        case .scripts: nil
        case .nexus(.direct): String(localized: "Its Nexus page lists the Script Extender as a requirement.")
        case .nexus(.through(let name)): String(localized: "Its Nexus page requires \(name), which needs the Script Extender.")
        case .dependency(let name): String(localized: "It depends on \(name), which needs the Script Extender.")
        }
    }
}
