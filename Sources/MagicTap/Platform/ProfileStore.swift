import Foundation
import MagicTapCore

struct StoredConfig: Codable {
    var profiles: [TapProfile]
    var selectedProfileID: UUID
    var fallbackProfileID: UUID
    var autoSwitchByApp: Bool
    var enabled: Bool
    var showDragCursorIndicator: Bool

    enum CodingKeys: String, CodingKey {
        case profiles
        case selectedProfileID
        case fallbackProfileID
        case autoSwitchByApp
        case enabled
        case showDragCursorIndicator
    }

    init(
        profiles: [TapProfile],
        selectedProfileID: UUID,
        fallbackProfileID: UUID,
        autoSwitchByApp: Bool,
        enabled: Bool,
        showDragCursorIndicator: Bool = true
    ) {
        self.profiles = profiles
        self.selectedProfileID = selectedProfileID
        self.fallbackProfileID = fallbackProfileID
        self.autoSwitchByApp = autoSwitchByApp
        self.enabled = enabled
        self.showDragCursorIndicator = showDragCursorIndicator
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.profiles = try c.decode([TapProfile].self, forKey: .profiles)
        self.selectedProfileID = try c.decode(UUID.self, forKey: .selectedProfileID)
        self.fallbackProfileID = try c.decode(UUID.self, forKey: .fallbackProfileID)
        self.autoSwitchByApp = try c.decode(Bool.self, forKey: .autoSwitchByApp)
        self.enabled = try c.decode(Bool.self, forKey: .enabled)
        self.showDragCursorIndicator = try c.decodeIfPresent(Bool.self, forKey: .showDragCursorIndicator) ?? true
    }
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
