import SwiftUI

/// Intake form (existing == nil) and Edit form (existing set), one view.
struct WorkOrderFormView: View {
    @Environment(WorkOrderStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let existing: WorkOrder?

    @State private var customerName = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var deviceMake = ""
    @State private var deviceModel = ""
    @State private var deviceType: DeviceType = .laptop
    @State private var problem = ""
    @State private var underWarranty = false
    @State private var saving = false
    @FocusState private var focused: Bool

    private func trimmed(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var hasContactInfo: Bool { !trimmed(phone).isEmpty || !trimmed(email).isEmpty }

    private var canSave: Bool {
        !trimmed(customerName).isEmpty && !trimmed(deviceMake).isEmpty && !trimmed(deviceModel).isEmpty
            && !trimmed(problem).isEmpty && hasContactInfo && !saving
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Customer") {
                    TextField("Name", text: $customerName)
                    TextField("Phone", text: $phone)
                        .keyboardType(.phonePad)
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if !hasContactInfo {
                        Label("Enter a phone or an email so we can follow up.", systemImage: "exclamationmark.circle")
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }
                }
                Section("Device") {
                    HStack(spacing: 8) {
                        ForEach(DeviceType.allCases) { type in
                            let selected = deviceType == type
                            Button { deviceType = type } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: type.icon).font(.title3)
                                    Text(type.label).font(.caption.weight(.semibold))
                                }
                                .frame(maxWidth: .infinity, minHeight: 56)
                                .foregroundStyle(selected ? .white : BYU.navy)
                                .background(selected ? BYU.royal : BYU.background,
                                            in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 4)
                    TextField("Make (e.g. Apple)", text: $deviceMake)
                    TextField("Model (e.g. MacBook Pro 14\")", text: $deviceModel)
                    Toggle("Under warranty", isOn: $underWarranty)
                }
                Section("Problem") {
                    TextField("Describe the problem", text: $problem, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .focused($focused)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(existing == nil ? "New Work Order" : "Edit Work Order")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focused = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                        .disabled(!canSave)
                }
            }
            .onAppear(perform: fill)
        }
    }

    private func fill() {
        guard let o = existing else { return }
        customerName = o.customerName
        phone = o.phone ?? ""
        email = o.email ?? ""
        deviceMake = o.deviceMake
        deviceModel = o.deviceModel
        deviceType = o.deviceType
        problem = o.problem
        underWarranty = o.underWarranty
    }

    private func save() async {
        saving = true
        defer { saving = false }
        let p = trimmed(phone), e = trimmed(email)
        if var o = existing {
            o.customerName = trimmed(customerName)
            o.phone = p.isEmpty ? nil : p
            o.email = e.isEmpty ? nil : e
            o.deviceMake = trimmed(deviceMake)
            o.deviceModel = trimmed(deviceModel)
            o.deviceType = deviceType
            o.problem = trimmed(problem)
            o.underWarranty = underWarranty
            await store.save(o)
        } else {
            await store.create(WorkOrder(customerName: trimmed(customerName),
                                         phone: p.isEmpty ? nil : p,
                                         email: e.isEmpty ? nil : e,
                                         deviceMake: trimmed(deviceMake),
                                         deviceModel: trimmed(deviceModel),
                                         deviceType: deviceType,
                                         problem: trimmed(problem),
                                         underWarranty: underWarranty))
        }
        if store.errorMessage == nil { dismiss() }
    }
}
