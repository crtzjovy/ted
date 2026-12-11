import Foundation
import CryptoKit
import LocalAuthentication
import Security

/// Small wrapper around the iOS Keychain.
enum Keychain {
    private static func base(_ key: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "nector.accounts",
         kSecAttrAccount as String: key]
    }
    static func save(_ data: Data, key: String) {
        SecItemDelete(base(key) as CFDictionary)
        var q = base(key)
        q[kSecValueData as String] = data
        q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        SecItemAdd(q as CFDictionary, nil)
    }
    static func load(key: String) -> Data? {
        var q = base(key)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess else { return nil }
        return out as? Data
    }
}

struct Account: Codable, Identifiable {
    let id: String
    var name: String
    let email: String
    let salt: String
    var hash: String
}

/// Local accounts stored on this iPhone only. Passwords are salted, hashed and kept in the Keychain.
/// There is no server, so a forgotten password cannot be reset.
final class Auth: ObservableObject {
    @Published var user: Account?
    @Published var locked = false
    @Published var error: String?
    @Published var biometricOn: Bool { didSet { UserDefaults.standard.set(biometricOn, forKey: "biometricOn") } }

    private var failures = 0
    private var blockedUntil = Date.distantPast
    private let accountsKey = "accounts"
    private let sessionKey = "session"

    init() {
        biometricOn = UserDefaults.standard.bool(forKey: "biometricOn")
        if let id = UserDefaults.standard.string(forKey: sessionKey),
           let a = accounts.first(where: { $0.id == id }) {
            user = a
            locked = biometricOn
        }
    }

    private var accounts: [Account] {
        get { (try? JSONDecoder().decode([Account].self, from: Keychain.load(key: accountsKey) ?? Data())) ?? [] }
        set { if let d = try? JSONEncoder().encode(newValue) { Keychain.save(d, key: accountsKey) } }
    }

    static var biometricsAvailable: Bool {
        var err: NSError?
        return LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: &err)
    }

    private static func hash(_ password: String, salt: String) -> String {
        var d = Data((salt + password).utf8)
        for _ in 0..<20_000 { d = Data(SHA256.hash(data: d)) }
        return d.map { String(format: "%02x", $0) }.joined()
    }

    private static func newSalt() -> String {
        (0..<16).map { _ in String(format: "%02x", UInt8.random(in: 0...255)) }.joined()
    }

    private func isValid(email: String) -> Bool {
        email.range(of: "^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$", options: .regularExpression) != nil
    }

    func signUp(name: String, email: String, password: String, confirm: String) {
        error = nil
        let n = name.trimmingCharacters(in: .whitespaces)
        let e = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard !n.isEmpty else { error = "Enter your name."; return }
        guard isValid(email: e) else { error = "Enter a valid email address."; return }
        guard password.count >= 8 else { error = "Password must be at least 8 characters."; return }
        guard password == confirm else { error = "Passwords do not match."; return }
        var list = accounts
        guard !list.contains(where: { $0.email == e }) else { error = "An account with this email already exists on this iPhone."; return }
        let salt = Auth.newSalt()
        let a = Account(id: UUID().uuidString, name: n, email: e, salt: salt, hash: Auth.hash(password, salt: salt))
        list.append(a)
        accounts = list
        start(a)
    }

    func logIn(email: String, password: String) {
        error = nil
        if Date() < blockedUntil {
            error = "Too many attempts. Try again in \(Int(blockedUntil.timeIntervalSinceNow) + 1) seconds."
            return
        }
        let e = email.trimmingCharacters(in: .whitespaces).lowercased()
        if let a = accounts.first(where: { $0.email == e }), Auth.hash(password, salt: a.salt) == a.hash {
            failures = 0
            start(a)
        } else {
            failures += 1
            if failures >= 5 { blockedUntil = Date().addingTimeInterval(30); failures = 0 }
            error = "Wrong email or password."
        }
    }

    private func start(_ a: Account) {
        UserDefaults.standard.set(a.id, forKey: sessionKey)
        locked = false
        user = a
    }

    func logOut() {
        UserDefaults.standard.removeObject(forKey: sessionKey)
        locked = false
        user = nil
    }

    func deleteAccount() {
        guard let u = user else { return }
        accounts = accounts.filter { $0.id != u.id }
        Store.wipe(uid: u.id)
        logOut()
    }

    func unlock() {
        let ctx = LAContext()
        ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock Nector") { ok, _ in
            DispatchQueue.main.async { if ok { self.locked = false } }
        }
    }
}
