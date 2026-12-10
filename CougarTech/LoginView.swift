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
                                .submitLabel(.go)
                                .onSubmit { if canSubmit { Task { await submit() } } }
                        }
                        if mode == .createAccount {
                            Menu {
                                Picker("Role", selection: $role) {
                                    ForEach(Role.allCases, id: \.self) { Text($0.label).tag($0) }
                                }
                            } label: {
                                HStack {
                                    Text("Role").foregroundStyle(.secondary)
                                    Spacer()
                                    Text(role.label).foregroundStyle(BYU.navy)
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.caption)
                                        .foregroundStyle(BYU.royal)
                                }
                                .padding(12)
                                .background(.white, in: RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        if let message = store.errorMessage {
                            Label(message, systemImage: "exclamationmark.triangle.fill")
                                .font(.footnote)
                                .foregroundStyle(.white)
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.red.opacity(0.85), in: RoundedRectangle(cornerRadius: 10))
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
                            .padding(.vertical, 14)
                            .foregroundStyle(BYU.navy)
                            .background(Color.white.opacity(canSubmit ? 1 : 0.55),
                                        in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                        .disabled(!canSubmit)

                        Button {
                            withAnimation {
                                mode = mode == .signIn ? .createAccount : .signIn
                                store.errorMessage = nil
                                password = ""
                            }
                        } label: {
                            Text(mode == .signIn ? "New here? Create account" : "Already have an account? Sign in")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                        .padding(.top, 4)
                    }
                }
                .padding(24)
            }
            .scrollDismissesKeyboard(.interactively)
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
