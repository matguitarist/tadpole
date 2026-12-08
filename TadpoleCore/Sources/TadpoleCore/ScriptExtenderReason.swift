// Which installed mods need Norbyte's Script Extender, and how we know. Its own scripts in the .pak are the
// surest sign; a mod can also need it without shipping any, through a mod it depends on (meta.lsx) or because
// its Nexus page lists it.

import Foundation

/// Why an installed mod needs the Script Extender.
public enum ScriptExtenderReason: Hashable, Sendable {
    /// Its .pak ships ScriptExtender files.
    case scripts
    /// Its Nexus page lists it, or a mod that needs it.
    case nexus(ScriptExtenderNeed)
    /// Its meta.lsx depends on an installed mod that needs it (that mod's name).
    case dependency(String)
}

extension ScriptExtender {
    /// For each installed mod (by `PakMod.id`) that needs the Script Extender, why. Its own scripts come first,
    /// then its Nexus requirements (`nexusNeeds`, by `PakMod.id`), then a meta.lsx dependency on a mod that needs
    /// it, followed through chains of dependencies.
    public static func reasons(for mods: [PakMod], nexusNeeds: [String: ScriptExtenderNeed] = [:]) -> [String: ScriptExtenderReason] {
        var result: [String: ScriptExtenderReason] = [:]
        for mod in mods {
            if mod.usesScriptExtender {
                result[mod.id] = .scripts
            } else if let need = nexusNeeds[mod.id] {
                result[mod.id] = .nexus(need)
            }
        }
        // Installed mods by their meta.lsx UUID, to follow dependencies.
        var byUUID: [String: PakMod] = [:]
        for mod in mods { if let uuid = mod.info?.uuid, byUUID[uuid] == nil { byUUID[uuid] = mod } }
        var changed = true
        while changed {
            changed = false
            for mod in mods where result[mod.id] == nil {
                guard let dependencies = mod.info?.dependencies else { continue }
                if let needing = dependencies.lazy.compactMap({ byUUID[$0.uuid] }).first(where: { result[$0.id] != nil }) {
                    result[mod.id] = .dependency(needing.name)
                    changed = true
                }
            }
        }
        return result
    }
}
