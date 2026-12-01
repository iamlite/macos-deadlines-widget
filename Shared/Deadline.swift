import Foundation

struct Deadline: Codable, Identifiable, Hashable {
    let title: String
    let course: String
    let kind: String
    let date: Date
    let hardDate: Date?
    let note: String?

    var id: String { title }
}

struct DeadlineFeed: Codable {
    let updated: Date
    let items: [Deadline]
}

enum DeadlineStore {
    static let feedURL = URL(string: "https://raw.githubusercontent.com/iamlite/deadlines-feed/main/deadlines.json")!

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    /// Bundled copy of the feed, used when the network fetch fails so the
    /// widget and app never render empty.
    static func bundled() -> [Deadline] {
        guard let url = Bundle.main.url(forResource: "deadlines", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let feed = try? makeDecoder().decode(DeadlineFeed.self, from: data) else {
            return []
        }
        return feed.items
    }

    /// Sorted by date; past items are dropped except anything dated today.
    static func upcoming(_ items: [Deadline], now: Date = Date()) -> [Deadline] {
        let startOfToday = Calendar.current.startOfDay(for: now)
        return items
            .filter { $0.date >= startOfToday }
            .sorted { $0.date < $1.date }
    }

    static func fetch() async -> [Deadline] {
        do {
            let (data, _) = try await URLSession.shared.data(from: feedURL)
            let feed = try makeDecoder().decode(DeadlineFeed.self, from: data)
            return upcoming(feed.items)
        } catch {
            return upcoming(bundled())
        }
    }
}
