import Foundation
import MagicTapCore

struct StoredConfig: Codable {
    var profiles: [TapProfile]
    var selectedProfileID: UUID
    var fallbackProfileID: UUID
    var autoSwitchByApp: Bool
    var enabled: Bool
}

final class ProfileStore {
    let configURL: URL

    init() {
        let fm = FileManager.default
        let appSupport = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        let dir = appSupport.appendingPathComponent("MagicTap", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        self.configURL = dir.appendingPathComponent("config.json")
    }

    func load() -> StoredConfig {
        guard let data = try? Data(contentsOf: configURL),
              let decoded = try? JSONDecoder().decode(StoredConfig.self, from: data),
              !decoded.profiles.isEmpty else {
            let presets = TapProfile.builtInPresets
            return StoredConfig(
                profiles: presets,
                selectedProfileID: presets[0].id,
                fallbackProfileID: presets[0].id,
                autoSwitchByApp: true,
                enabled: true
            )
        }
        return decoded
    }

    func save(_ config: StoredConfig) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(config) else { return }
        try? data.write(to: configURL, options: .atomic)
    }

    func exportProfileData(_ profile: TapProfile) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(profile)
    }

    func importProfileData(_ data: Data) throws -> TapProfile {
        var profile = try JSONDecoder().decode(TapProfile.self, from: data)
        profile.id = UUID()
        profile.isBuiltIn = false
        return profile
    }
}
