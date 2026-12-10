import SwiftUI

/// Supabase Auth email + password: sign in, or create your own account.
struct LoginView: View {
    @Environment(WorkOrderStore.self) private var store

    private enum Mode { case signIn, createAccount }

    @State private var mode: Mode = .signIn
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var role: Role = .technician
    @State private var working = false
    @FocusState private var passwordFocused: Bool

    /// Demo staff shortcuts. They only fill in the form; the password is always typed.
    private let staff: [(name: String, role: Role, email: String)] = [
        ("Jordan", .frontDesk, "jordan@cougartech.test"),
        ("Alex", .technician, "alex@cougartech.test"),
        ("Sam", .technician, "sam@cougartech.test"),
        ("Morgan", .appleTechnician, "morgan@cougartech.test"),
    ]

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }

    private var canSubmit: Bool {
        guard !email.isEmpty, !working else { return false }
        switch mode {
        case .signIn: return !password.isEmpty
        case .createAccount: return !trimmedName.isEmpty && password.count >= 6
        }
    }

    var body: some View {
        ZStack {
            BYU.navy.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 22) {
                    VStack(spacing: 6) {
                        Image(systemName: "wrench.and.screwdriver.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(BYU.lightBlue)
                        Text("Cougar Tech")
                            .font(.largeTitle.bold())
                            .foregroundStyle(.white)
                        Text(mode == .signIn ? "Repair Desk · Staff sign-in" : "Repair Desk · Create your account")
                            .font(.subheadline)
                            .foregroundStyle(BYU.lightBlue)
                    }
                    .padding(.top, 32)

                    Picker("Mode", selection: $mode) {
                        Text("Sign in").tag(Mode.signIn)
                        Text("Create account").tag(Mode.createAccount)
                    }
                    .pickerStyle(.segmented)
                    .environment(\.colorScheme, .dark)
                    .onChange(of: mode) { _, _ in store.errorMessage = nil }

                    staffTiles

                    VStack(spacing: 12) {
                        if mode == .createAccount {
                            field { TextField("Your name", text: $name).textContentType(.name) }
                        }
                        field {
                            TextField("Email", text: $email)
                                .textContentType(.username)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                        field {
                            SecureField(mode == .signIn ? "Password" : "Password (6+ characters)", text: $password)
                                .textContentType(mode == .signIn ? .password : .newPassword)
                                .focused($passwordFocused)
                                .submitLabel(.go)
                                .onSubmit { if canSubmit { Task { await submit() } } }
                        }
                        if mode == .createAccount {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Your role")
                                    .font(.caption.bold())
                                    .foregroundStyle(BYU.lightBlue)
                                Picker("Role", selection: $role) {
                                    ForEach(Role.allCases, id: \.self) { Text($0.label).tag($0) }
                                }
                                .pickerStyle(.segmented)
                                .environment(\.colorScheme, .dark)
                            }
                        }
                        if let message = store.errorMessage {
                            Label(message, systemImage: "exclamationmark.triangle.fill")
                                .font(.footnote)
                                .foregroundStyle(.white)
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(BYU.burgundy, in: RoundedRectangle(cornerRadius: 10))
                        }
                        Button {
                            Task { await submit() }
                        } label: {
                            Group {
                                if working {
                                    ProgressView().tint(BYU.navy)
                                } else {
                                    Text(mode == .signIn ? "Sign in" : "Create account")
                                }
                            }
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.white)
                        .foregroundStyle(BYU.navy)
                        .disabled(!canSubmit)
                    }
                }
                .padding(24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var staffTiles: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(mode == .signIn ? "Who's signing in?" : "Demo staff (fills in the form)")
                .font(.caption.bold())
                .foregroundStyle(BYU.lightBlue)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(staff, id: \.email) { person in
                    Button {
                        email = person.email
                        if mode == .createAccount {
                            name = person.name
                            role = person.role
                        }
                        passwordFocused = true
                    } label: {
                        HStack(spacing: 10) {
                            TechAvatar(name: person.name, size: 34)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(person.name).font(.subheadline.bold())
                                Text(person.role.label).font(.caption2)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(10)
                        .foregroundStyle(email == person.email ? BYU.navy : .white)
                        .background(email == person.email ? Color.white : Color.white.opacity(0.1),
                                    in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func field<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        content()
            .padding(12)
            .background(.white, in: RoundedRectangle(cornerRadius: 10))
    }

    private func submit() async {
        working = true
        switch mode {
        case .signIn:
            await store.signIn(email: email, password: password)
        case .createAccount:
            await store.signUp(name: trimmedName, email: email, password: password, role: role)
        }
        working = false
        password = ""
    }
}
