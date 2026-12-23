import Foundation
import MagicTapCore

struct StoredConfig: Codable {
    var profile: TapProfile
    var enabled: Bool
    var showDragCursorIndicator: Bool

    private enum CodingKeys: String, CodingKey {
        case profile
        case enabled
        case showDragCursorIndicator
        // Legacy multi-profile keys kept solely for migration decoding.
        case profiles
        case selectedProfileID
        case fallbackProfileID
    }

    private struct LegacyProfileEntry: Decodable {
        let id: UUID
        let profile: TapProfile

        private enum EntryKeys: String, CodingKey {
            case id
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: EntryKeys.self)
            self.id = try c.decode(UUID.self, forKey: .id)
            self.profile = try TapProfile(from: decoder)
        }
    }

    init(
        profile: TapProfile = .default,
        enabled: Bool = true,
        showDragCursorIndicator: Bool = true
    ) {
        self.profile = profile
        self.enabled = enabled
        self.showDragCursorIndicator = showDragCursorIndicator
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        self.showDragCursorIndicator = try c.decodeIfPresent(Bool.self, forKey: .showDragCursorIndicator) ?? true

        if let single = try c.decodeIfPresent(TapProfile.self, forKey: .profile) {
            self.profile = single
        } else {
            let entries = try c.decodeIfPresent([LegacyProfileEntry].self, forKey: .profiles) ?? []
            let selectedID = try c.decodeIfPresent(UUID.self, forKey: .selectedProfileID)
            let fallbackID = try c.decodeIfPresent(UUID.self, forKey: .fallbackProfileID)
            let targetID = selectedID ?? fallbackID
            if let targetID, let matched = entries.first(where: { $0.id == targetID }) {
                self.profile = matched.profile
            } else {
                self.profile = entries.first?.profile ?? .default
            }
        }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(profile, forKey: .profile)
        try c.encode(enabled, forKey: .enabled)
        try c.encode(showDragCursorIndicator, forKey: .showDragCursorIndicator)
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
              let decoded = try? JSONDecoder().decode(StoredConfig.self, from: data) else {
            return StoredConfig()
        }
        return decoded
    }

    func save(_ config: StoredConfig) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(config) else { return }
        try? data.write(to: configURL, options: .atomic)
    }
}
