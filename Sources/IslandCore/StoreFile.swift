import Foundation

public struct StoreFile: Sendable {
    public let location: URL

    public init(location: URL) {
        self.location = location
    }

    public static var standard: StoreFile {
        let applicationSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return StoreFile(location: applicationSupport.appendingPathComponent("MagicIsland/store.json"))
    }

    public func load() -> IslandStore {
        guard let data = try? Data(contentsOf: location),
              let store = try? Self.decoder.decode(IslandStore.self, from: data)
        else { return .initial }
        return store
    }

    public func save(_ store: IslandStore) throws {
        try FileManager.default.createDirectory(
            at: location.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Self.encoder.encode(store).write(to: location, options: .atomic)
    }

    private static let dateStyle = Date.ISO8601FormatStyle(includingFractionalSeconds: true)

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(date.formatted(dateStyle))
        }
        return encoder
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            guard let date = try? Date(text, strategy: dateStyle) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid date: \(text)")
            }
            return date
        }
        return decoder
    }
}
