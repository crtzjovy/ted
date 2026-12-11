import SwiftUI

struct RootView: View {
    @EnvironmentObject var auth: Auth
    var body: some View {
        if let u = auth.user {
            if auth.locked { LockView() } else { MainTabs(uid: u.id).id(u.id) }
        } else {
            AuthView()
        }
    }
}

struct LockView: View {
    @EnvironmentObject var auth: Auth
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.fill").font(.system(size: 56)).foregroundColor(.green)
            Text("Nector is locked").font(.title2.bold())
            Button("Unlock") { auth.unlock() }.buttonStyle(.borderedProminent).tint(.green)
            Button("Log out") { auth.logOut() }.foregroundColor(.secondary)
        }
        .onAppear { auth.unlock() }
    }
}

struct AuthView: View {
    @EnvironmentObject var auth: Auth
    @State private var creating = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirm = ""
    @State private var show = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "chart.line.uptrend.xyaxis").font(.system(size: 52)).foregroundColor(.green).padding(.top, 40)
                Text("Nector").font(.largeTitle.bold())
                Text("Learn forex step by step and practise with virtual money.")
                    .font(.subheadline).foregroundColor(.secondary).multilineTextAlignment(.center)

                Picker("", selection: $creating) {
                    Text("Log in").tag(false)
                    Text("Create account").tag(true)
                }.pickerStyle(.segmented).padding(.vertical, 8)
                .onChange(of: creating) { _ in auth.error = nil }

                if creating { field("Name", text: $name).textContentType(.name) }
                field("Email", text: $email).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                    .autocorrectionDisabled().textContentType(.emailAddress)
                secure("Password", text: $password)
                if creating { secure("Confirm password", text: $confirm) }

                if let e = auth.error { Text(e).font(.footnote).foregroundColor(.red).frame(maxWidth: .infinity, alignment: .leading) }

                Button {
                    if creating { auth.signUp(name: name, email: email, password: password, confirm: confirm) }
                    else { auth.logIn(email: email, password: password) }
                } label: {
                    Text(creating ? "Create account" : "Log in").frame(maxWidth: .infinity).padding(.vertical, 6)
                }.buttonStyle(.borderedProminent).tint(.green)

                Text("Your account and progress are stored only on this iPhone. There is no password reset, so remember your password.")
                    .font(.caption).foregroundColor(.secondary).multilineTextAlignment(.center).padding(.top, 8)
            }.padding(.horizontal, 24)
        }
    }

    private func field(_ title: String, text: Binding<String>) -> some View {
        TextField(title, text: text).padding(12)
            .background(Color(.secondarySystemBackground)).cornerRadius(10)
    }

    private func secure(_ title: String, text: Binding<String>) -> some View {
        SecureField(title, text: text).textContentType(creating ? .newPassword : .password).padding(12)
            .background(Color(.secondarySystemBackground)).cornerRadius(10)
    }
}

struct ProfileView: View {
    @EnvironmentObject var auth: Auth
    @EnvironmentObject var s: Store
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: "person.crop.circle.fill").font(.system(size: 44)).foregroundColor(.green)
                        VStack(alignment: .leading) {
                            Text(auth.user?.name ?? "").font(.headline)
                            Text(auth.user?.email ?? "").font(.subheadline).foregroundColor(.secondary)
                        }
                    }
                }
                Section("Progress") {
                    row("Lessons read", "\(s.done.count) of \(AppData.lessons.count)")
                    row("Practical lessons done", "\(AppData.practical.filter { s.isComplete($0) }.count) of \(AppData.practical.count)")
                    row("Best full test", "\(s.best)%")
                }
                if Auth.biometricsAvailable {
                    Section("Security") {
                        Toggle("Lock app with Face ID / passcode", isOn: $auth.biometricOn)
                    }
                }
                Section {
                    Button("Log out") { auth.logOut() }
                    Button("Delete account and data", role: .destructive) { confirmDelete = true }
                }
            }
            .navigationTitle("Profile")
            .confirmationDialog("Delete this account and all its progress from this iPhone?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) { auth.deleteAccount() }
            }
        }
    }

    private func row(_ a: String, _ b: String) -> some View {
        HStack { Text(a); Spacer(); Text(b).foregroundColor(.secondary) }
    }
}
