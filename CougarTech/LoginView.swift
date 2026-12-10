import SwiftUI

/// Supabase Auth email + password sign-in, with demo staff tiles that fill in the email.
struct LoginView: View {
    @Environment(WorkOrderStore.self) private var store
    @State private var email = ""
    @State private var password = ""
    @State private var signingIn = false
    @FocusState private var passwordFocused: Bool

    /// Demo staff (the technicians table can't be read before signing in).
    private let staff: [(name: String, role: Role, email: String)] = [
        ("Jordan", .frontDesk, "jordan@cougartech.test"),
        ("Alex", .technician, "alex@cougartech.test"),
        ("Sam", .technician, "sam@cougartech.test"),
        ("Morgan", .appleTechnician, "morgan@cougartech.test"),
    ]

    private var canSignIn: Bool { !email.isEmpty && !password.isEmpty && !signingIn }

    var body: some View {
        ZStack {
            BYU.navy.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 6) {
                        Image(systemName: "wrench.and.screwdriver.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(BYU.lightBlue)
                        Text("Cougar Tech")
                            .font(.largeTitle.bold())
                            .foregroundStyle(.white)
                        Text("Repair Desk · Staff sign-in")
                            .font(.subheadline)
                            .foregroundStyle(BYU.lightBlue)
                    }
                    .padding(.top, 40)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Who's signing in?")
                            .font(.caption.bold())
                            .foregroundStyle(BYU.lightBlue)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(staff, id: \.email) { person in
                                Button {
                                    email = person.email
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

                    VStack(spacing: 12) {
                        TextField("Email", text: $email)
                            .textContentType(.username)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(12)
                            .background(.white, in: RoundedRectangle(cornerRadius: 10))
                        SecureField("Password", text: $password)
                            .textContentType(.password)
                            .focused($passwordFocused)
                            .submitLabel(.go)
                            .onSubmit { if canSignIn { Task { await signIn() } } }
                            .padding(12)
                            .background(.white, in: RoundedRectangle(cornerRadius: 10))
                        if let message = store.errorMessage {
                            Label(message, systemImage: "exclamationmark.triangle.fill")
                                .font(.footnote)
                                .foregroundStyle(.white)
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(BYU.burgundy, in: RoundedRectangle(cornerRadius: 10))
                        }
                        Button {
                            Task { await signIn() }
                        } label: {
                            Group {
                                if signingIn { ProgressView().tint(BYU.navy) } else { Text("Sign in") }
                            }
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.white)
                        .foregroundStyle(BYU.navy)
                        .disabled(!canSignIn)
                    }
                }
                .padding(24)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private func signIn() async {
        signingIn = true
        await store.signIn(email: email, password: password)
        signingIn = false
        password = ""
    }
}
