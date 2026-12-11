import Foundation

struct Lesson: Codable, Identifiable { let id: Int; let t: String; let c: String }
struct Question: Codable, Identifiable { let id: Int; let l: Int; let q: String; let o: [String]; let a: Int }
struct Practical: Codable, Identifiable {
    let id: Int; let t: String; let level: String; let mins: Int; let tab: String
    let goal: String; let steps: [String]; let example: String; let checks: [String]
}
struct Trade: Codable, Identifiable { var id = UUID(); let d: String; let l: Double; let e: Double; let x: Double; let p: Double }

enum AppData {
    static func load<T: Decodable>(_ name: String) -> [T] {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let items = try? JSONDecoder().decode([T].self, from: data) else { return [] }
        return items
    }
    static let lessons: [Lesson] = load("lessons")
    static let questions: [Question] = load("questions")
    static let practical: [Practical] = load("practical")
}

/// Progress is saved on the phone (UserDefaults), separately for each logged-in account.
final class Store: ObservableObject {
    let uid: String
    @Published var tab = 0
    @Published var done: Set<Int> { didSet { save(Array(done), "done") } }
    @Published var best: Int { didSet { UserDefaults.standard.set(best, forKey: key("best")) } }
    @Published var trades: [Trade] { didSet { save(trades, "trades") } }
    @Published var checks: Set<String> { didSet { save(Array(checks), "checks") } }

    private static let names = ["done", "best", "trades", "checks"]
    private func key(_ k: String) -> String { "\(uid).\(k)" }

    init(uid: String) {
        self.uid = uid
        let d = UserDefaults.standard
        func load<T: Decodable>(_ k: String, _ t: T.Type) -> T? {
            try? JSONDecoder().decode(t, from: d.data(forKey: "\(uid).\(k)") ?? Data())
        }
        done = Set(load("done", [Int].self) ?? [])
        best = d.integer(forKey: "\(uid).best")
        trades = load("trades", [Trade].self) ?? []
        checks = Set(load("checks", [String].self) ?? [])
    }
    private func save<T: Encodable>(_ v: T, _ k: String) {
        if let data = try? JSONEncoder().encode(v) { UserDefaults.standard.set(data, forKey: key(k)) }
    }
    static func wipe(uid: String) {
        for n in names { UserDefaults.standard.removeObject(forKey: "\(uid).\(n)") }
    }
    func isComplete(_ p: Practical) -> Bool {
        p.checks.indices.allSatisfy { checks.contains("\(p.id).\($0)") }
    }
    var balance: Double { 10000 + trades.reduce(0) { $0 + $1.p } }
}
