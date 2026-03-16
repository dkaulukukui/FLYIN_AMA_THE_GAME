import Foundation

enum HighScoreStore {
    private static let maxEntries = 5

    static func scores(for level: LevelData) -> [TimeInterval] {
        UserDefaults.standard.array(forKey: key(for: level)) as? [TimeInterval] ?? []
    }

    @discardableResult
    static func record(time: TimeInterval, for level: LevelData) -> Int {
        var updatedScores = scores(for: level)
        updatedScores.append(time)
        updatedScores.sort()
        updatedScores = Array(updatedScores.prefix(maxEntries))
        UserDefaults.standard.set(updatedScores, forKey: key(for: level))
        return updatedScores.firstIndex(of: time) ?? max(0, updatedScores.count - 1)
    }

    static func formattedScores(for level: LevelData) -> [String] {
        let entries = scores(for: level)
        guard !entries.isEmpty else { return ["NO TIMES YET"] }

        return entries.enumerated().map { index, value in
            "\(index + 1). \(formattedTime(value))"
        }
    }

    static func formattedTime(_ value: TimeInterval) -> String {
        let total = Int(value)
        let minutes = total / 60
        let seconds = total % 60
        let hundredths = Int((value - floor(value)) * 100)
        return String(format: "%02d:%02d.%02d", minutes, seconds, hundredths)
    }

    private static func key(for level: LevelData) -> String {
        let slug = level.name
            .lowercased()
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "[^a-z0-9_]", with: "", options: .regularExpression)
        return "high_scores_\(slug)"
    }
}
