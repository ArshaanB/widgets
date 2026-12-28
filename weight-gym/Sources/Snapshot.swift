import Foundation

/// The file Fitness Tracker writes to the App Group container. The format is
/// described in weight-gym/fitness-tracker-instructions.md.
public struct WidgetSnapshot: Codable, Sendable, Equatable {
    public struct BodyWeight: Codable, Sendable, Equatable {
        public var measuredAt: Date
        public var pounds: Double

        public init(measuredAt: Date, pounds: Double) {
            self.measuredAt = measuredAt
            self.pounds = pounds
        }
    }

    public static let appGroup = "group.com.arshaanbhimani.fitnesstracker"
    public static let filename = "widget-snapshot.json"
    public static let supportedVersion = 1

    public var version: Int
    public var generatedAt: Date
    public var unit: String
    public var weeklyGoal: Int
    public var bodyWeights: [BodyWeight]
    public var workoutDates: [Date]

    public init(version: Int = supportedVersion, generatedAt: Date, unit: String, weeklyGoal: Int,
                bodyWeights: [BodyWeight], workoutDates: [Date]) {
        self.version = version
        self.generatedAt = generatedAt
        self.unit = unit
        self.weeklyGoal = weeklyGoal
        self.bodyWeights = bodyWeights
        self.workoutDates = workoutDates
    }

    public static func decode(_ data: Data) throws -> WidgetSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var snapshot = try decoder.decode(WidgetSnapshot.self, from: data)
        guard snapshot.version == supportedVersion else {
            throw CocoaError(.coderReadCorrupt)
        }
        snapshot.bodyWeights.sort { $0.measuredAt < $1.measuredAt }
        snapshot.workoutDates.sort()
        return snapshot
    }

    /// Nil when the app hasn't written the file yet. Throws when it's there but
    /// can't be read, as between a restart and the first unlock.
    static func load() throws -> WidgetSnapshot? {
        guard let folder = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroup) else { return nil }
        do {
            return try decode(Data(contentsOf: folder.appendingPathComponent(filename)))
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
    }
}
