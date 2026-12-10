import SwiftUI

struct WorkOrderDetailView: View {
    @Environment(WorkOrderStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let orderID: UUID

    @State private var log: [LogEntry] = []
    @State private var newNote = ""
    @State private var entryTechnician: Technician = .alex
    @State private var editing = false
    @State private var confirmArchive = false

    var body: some View {
        if let order = store.order(id: orderID) {
            content(order)
        } else {
            ContentUnavailableView("Work order not found", systemImage: "questionmark.folder")
        }
    }

    private func content(_ order: WorkOrder) -> some View {
        let followUp = order.followUp()
        return List {
            // Shift handoff: where did the last person leave off?
            Section {
                if let last = log.first {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Last left off", systemImage: "arrow.uturn.backward.circle.fill")
                            .font(.caption.bold())
                            .foregroundStyle(.blue)
                        Text(last.note).font(.body.weight(.medium))
                        Text("\(last.technician) · \(last.createdAt.formatted(date: .abbreviated, time: .shortened))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                } else {
                    Text("No log entries yet").foregroundStyle(.secondary)
                }
            }

            Section("Status") {
                Picker("Lane", selection: Binding(
                    get: { order.lane },
                    set: { lane in Task { await store.move(order, to: lane, by: entryTechnician); await reloadLog(order) } }
                )) {
                    ForEach(Lane.allCases) { Text($0.title).tag($0) }
                }
                HStack {
                    Circle().fill(followUp == .stopped ? Color.gray.opacity(0.3) : followUp.color)
                        .frame(width: 12, height: 12)
                    if followUp == .stopped {
                        Text("Timer stopped (Complete)")
                    } else {
                        Text("Last contact \(order.lastContactedAt.shortAgo)")
                    }
                    Spacer()
                    Button("Record contact") {
                        Task { await store.recordContact(order, by: entryTechnician); await reloadLog(order) }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(order.lane == .complete)
                }
                Picker("Assigned to", selection: Binding(
                    get: { order.assignedTo ?? "" },
                    set: { name in
                        var o = order
                        o.assignedTo = name.isEmpty ? nil : name
                        Task { await store.save(o) }
                    }
                )) {
                    Text("Nobody").tag("")
                    ForEach(Technician.allCases) { Text($0.rawValue).tag($0.rawValue) }
                }
                Toggle(isOn: Binding(
                    get: { order.needsAppleTech },
                    set: { on in
                        var o = order
                        o.needsAppleTech = on
                        Task { await store.save(o) }
                    }
                )) {
                    Label("Escalate to Morgan (Apple)", systemImage: "apple.logo")
                }
            }

            Section("Customer & device") {
                LabeledContent("Customer", value: order.customerName)
                if let phone = order.phone { LabeledContent("Phone", value: phone) }
                if let email = order.email { LabeledContent("Email", value: email) }
                LabeledContent("Device", value: order.device)
                LabeledContent("Warranty", value: order.underWarranty ? "Yes" : "No")
                VStack(alignment: .leading, spacing: 4) {
                    Text("Problem").font(.caption).foregroundStyle(.secondary)
                    Text(order.problem)
                }
            }

            Section("Technician log") {
                VStack(alignment: .leading, spacing: 8) {
                    TextField("Add a log entry…", text: $newNote, axis: .vertical)
                        .lineLimit(2...4)
                    HStack {
                        Picker("By", selection: $entryTechnician) {
                            ForEach(Technician.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.menu)
                        Spacer()
                        Button("Add entry") {
                            let note = newNote.trimmingCharacters(in: .whitespacesAndNewlines)
                            Task {
                                await store.addLog(note, to: order, by: entryTechnician)
                                newNote = ""
                                await reloadLog(order)
                            }
                        }
                        .buttonStyle(.bordered)
                        .disabled(newNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                ForEach(log) { entry in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.note)
                        Text("\(entry.technician) · \(entry.createdAt.formatted(date: .abbreviated, time: .shortened))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                Button("Archive work order", role: .destructive) { confirmArchive = true }
            }
        }
        .navigationTitle(order.customerName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Edit") { editing = true }
        }
        .sheet(isPresented: $editing) { WorkOrderFormView(existing: order) }
        .confirmationDialog("Archive this work order? It will be hidden from the board.",
                            isPresented: $confirmArchive, titleVisibility: .visible) {
            Button("Archive", role: .destructive) {
                Task { await store.archive(order); dismiss() }
            }
        }
        .task {
            entryTechnician = store.actingTechnician
            await reloadLog(order)
        }
        .refreshable { await reloadLog(order) }
    }

    private func reloadLog(_ order: WorkOrder) async {
        log = await store.log(for: order)
    }
}
