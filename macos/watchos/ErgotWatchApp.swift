import SwiftUI

@main
struct ErgotWatchApp: App {
    var body: some Scene {
        WindowGroup { Home() }
    }
}

private let blue = Color(red: 0.55, green: 0.72, blue: 1)

struct Found: Decodable, Identifiable, Hashable {
    let id, title, plain, level, date: String

    var day: String {
        (try? Date(date, strategy: .iso8601.year().month().day()))?
            .formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, timeZone: .gmt)) ?? date
    }
}

struct Question: Identifiable, Hashable {
    let field, text: String
    var id: String { field }
}

/// The same results and questions the iPhone app carries.
enum Ledger {
    private struct Results: Decodable { let discoveries: [Found] }
    private struct Fields: Decodable { let fields: [[String?]] }

    private static func read<T: Decodable>(_ name: String) -> T? {
        Bundle.main.url(forResource: name, withExtension: "json")
            .flatMap { try? Data(contentsOf: $0) }
            .flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    static let found: [Found] = (read("discoveries") as Results?)?.discoveries.sorted { $0.date > $1.date } ?? []

    // each row is group, field, the folder that answered part of it, the question, the source
    static let questions: [Question] = (read("fields") as Fields?)?.fields.compactMap { row in
        guard row.count > 3, let field = row[1], let text = row[3] else { return nil }
        return Question(field: field, text: text)
    } ?? []

    static var today: Question? {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0
        return questions.isEmpty ? nil : questions[day % questions.count]
    }
}

private struct Home: View {
    var body: some View {
        NavigationStack {
            List {
                if let question = Ledger.today {
                    Section("Today's question") {
                        NavigationLink { Page(title: question.field, lines: [question.text]) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(question.field).font(.headline).foregroundStyle(blue)
                                Text(question.text).font(.caption2).lineLimit(3)
                            }
                        }
                    }
                }
                Section("Found") {
                    ForEach(Ledger.found) { found in
                        NavigationLink { Page(title: found.title, lines: [found.plain, "\(found.level.capitalized) · \(found.day)"]) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(found.title).font(.headline).lineLimit(3)
                                Text(found.day).font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                NavigationLink("All \(Ledger.questions.count) fields") {
                    List(Ledger.questions) { question in
                        NavigationLink(question.field) { Page(title: question.field, lines: [question.text]) }
                    }
                    .navigationTitle("Fields")
                }
            }
            .navigationTitle("Ergot")
        }
    }
}

private struct Page: View {
    let title: String
    let lines: [String]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.headline).foregroundStyle(blue)
                ForEach(lines, id: \.self) { Text($0) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
