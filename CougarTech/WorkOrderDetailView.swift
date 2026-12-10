import SwiftUI

struct WorkOrderDetailView: View {
    @Environment(WorkOrderStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let orderID: UUID

    @State private var log: [LogEntry] = []
    @State private var editing = false
    @State private var addingEntry = false
    @State private var confirmArchive = false

    var body: some View {
        if let order = store.order(id: orderID) {
            content(order)
        } else {
            ContentUnavailableView("Work order not found", systemImage: "questionmark.folder")
        }
    }

    private func content(_ order: WorkOrder) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                lastLeftOff
                statusCard(order)
                assignmentCard(order)
                customerCard(order)
                logSection(order)
                Button(role: .destructive) { confirmArchive = true } label: {
                    Label("Archive work order", systemImage: "archivebox")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.red)
                .padding(.top, 8)
            }
            .padding()
        }
        .background(BYU.background)
        .navigationTitle(order.customerName)
        .navigationBarTitleDisplayMode(.inline)
        .byuNavBar()
        .toolbar {
            Button("Edit") { editing = true }
        }
        .sheet(isPresented: $editing) { WorkOrderFormView(existing: order) }
        .sheet(isPresented: $addingEntry) {
            AddLogEntrySheet(order: order) { await reloadLog(order) }
                .presentationDetents([.medium, .large])
        }
        .confirmationDialog("Archive this work order? It will be hidden from the board.",
                            isPresented: $confirmArchive, titleVisibility: .visible) {
            Button("Archive", role: .destructive) {
                Task { await store.archive(order); dismiss() }
            }
        }
        .task { await reloadLog(order) }
        .refreshable { await reloadLog(order) }
    }

    // MARK: Shift handoff

    /// Where did the last person leave off?
    private var lastLeftOff: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("LAST LEFT OFF", systemImage: "arrow.uturn.backward.circle.fill")
                .font(.caption.bold())
                .foregroundStyle(BYU.lightBlue)
            if let last = log.first(where: { !$0.isAutomatic }) {
                Text(last.note)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                HStack(spacing: 6) {
                    TechAvatar(name: last.technician, size: 22)
                    Text("\(last.technician) · \(last.createdAt.shortAgo)")
                        .font(.caption)
                        .foregroundStyle(BYU.lightBlue)
                }
            } else {
                Text("No notes yet. Add one so the next shift knows where you left off.")
                    .font(.subheadline)
                    .foregroundStyle(.white)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(BYU.navy, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: Status

    private func statusCard(_ order: WorkOrder) -> some View {
        let followUp = order.followUp()
        return VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Status", icon: "flag.fill")
            HStack {
                Text("Lane").foregroundStyle(.secondary)
                Spacer()
                Menu {
                    ForEach(Lane.allCases) { lane in
                        Button(lane.title) {
                            Task { await store.move(order, to: lane); await reloadLog(order) }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Circle().fill(order.lane.color).frame(width: 10, height: 10)
                        Text(order.lane.title).font(.subheadline.weight(.semibold))
                        Image(systemName: "chevron.up.chevron.down").font(.caption)
                    }
                    .foregroundStyle(BYU.navy)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(BYU.background, in: Capsule())
                }
            }
            Divider()
            HStack {
                Circle().fill(followUp == .stopped ? BYU.lightBlue : followUp.color)
                    .frame(width: 12, height: 12)
                Text(followUp == .stopped ? "Timer stopped"
                                          : "Last contact \(order.lastContactedAt.shortAgo)")
                    .font(.subheadline)
                Spacer(minLength: 8)
                Button {
                    Task { await store.recordContact(order); await reloadLog(order) }
                } label: {
                    Label("Record contact", systemImage: "phone.fill")
                        .font(.subheadline.weight(.semibold))
                        .fixedSize()
                }
                .buttonStyle(.borderedProminent)
                .tint(BYU.royal)
                .disabled(order.lane == .complete)
            }
        }
        .card()
    }

    // MARK: Who's on it

    private func assignmentCard(_ order: WorkOrder) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionTitle("Who's on it", icon: "person.2.fill")
                Spacer()
                if order.assignedTo != store.myName {
                    Button {
                        Task { await store.assign(order, to: store.myName); await reloadLog(order) }
                    } label: {
                        Label(order.assignedTo == nil ? "Claim" : "Take over", systemImage: "hand.raised.fill")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 4)
                            .frame(minHeight: 30)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .tint(BYU.royal)
                }
            }
            HStack {
                Text("Assigned to").foregroundStyle(.secondary)
                Spacer()
                Menu {
                    Button {
                        Task { await store.assign(order, to: nil); await reloadLog(order) }
                    } label: { Label("Release to queue", systemImage: "tray.and.arrow.down") }
                    ForEach(store.technicians) { tech in
                        Button {
                            Task { await store.assign(order, to: tech.name); await reloadLog(order) }
                        } label: {
                            Label("\(tech.name)\(tech.onShift ? " · on shift" : "")", systemImage: "person.fill")
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        OwnerBadge(name: order.assignedTo).font(.subheadline.weight(.semibold))
                        Image(systemName: "chevron.up.chevron.down").font(.caption)
                    }
                }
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
            .tint(BYU.royal)
        }
        .card()
    }

    // MARK: Customer & device

    private func customerCard(_ order: WorkOrder) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("Customer & device", icon: "person.text.rectangle.fill")
            infoRow("Customer", order.customerName)
            if let phone = order.phone { infoRow("Phone", phone) }
            if let email = order.email { infoRow("Email", email) }
            infoRow("Device", "\(order.device) · \(order.deviceType.label)")
            infoRow("Warranty", order.underWarranty ? "Yes" : "No")
            VStack(alignment: .leading, spacing: 4) {
                Text("Problem").font(.caption).foregroundStyle(.secondary)
                Text(order.problem)
            }
        }
        .card()
    }

    // MARK: Technician log

    private func logSection(_ order: WorkOrder) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                sectionTitle("Technician Log", icon: "list.bullet.clipboard.fill")
                Spacer()
                Button { addingEntry = true } label: {
                    Label("Add entry", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 4)
                        .frame(minHeight: 30)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(BYU.royal)
            }

            if log.isEmpty {
                Text("No entries yet. Tap Add entry to start the log.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            // Timeline, newest first. Written notes are cards; automatic activity is a quiet gray line.
            let latestNote = log.first(where: { !$0.isAutomatic })?.id
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(log.enumerated()), id: \.element.id) { index, entry in
                    LogEntryRow(entry: entry,
                                isLatest: entry.id == latestNote,
                                isLast: index == log.count - 1)
                }
            }
        }
        .card()
    }

    private func sectionTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .foregroundStyle(BYU.navy)
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }

    private func reloadLog(_ order: WorkOrder) async {
        log = await store.log(for: order)
    }
}

/// One Log Entry on the timeline: dot + line on the left.
/// A written note gets a card; automatic activity (moves, contacts, claims) is one gray line.
private struct LogEntryRow: View {
    let entry: LogEntry
    let isLatest: Bool
    let isLast: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Circle()
                    .fill(entry.isAutomatic ? Color.gray.opacity(0.35) : (isLatest ? BYU.royal : BYU.lightBlue))
                    .frame(width: entry.isAutomatic ? 8 : 14, height: entry.isAutomatic ? 8 : 14)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .padding(.top, entry.isAutomatic ? 6 : 14)
                if !isLast {
                    Rectangle().fill(BYU.lightBlue).frame(width: 2)
                }
            }
            .frame(width: 14)

            if entry.isAutomatic {
                Text("\(entry.note) · \(entry.technician) · \(entry.createdAt.shortAgo)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 12)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        TechAvatar(name: entry.technician, size: 26)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(entry.technician).font(.subheadline.bold()).foregroundStyle(BYU.navy)
                            Text(entry.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    Text(entry.note)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(isLatest ? BYU.lightBlue.opacity(0.25) : BYU.background,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .padding(.bottom, 10)
            }
        }
    }
}

/// Sheet for writing a new Log Entry. Technician defaults to the Acting Technician.
struct AddLogEntrySheet: View {
    @Environment(WorkOrderStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let order: WorkOrder
    let onSaved: () async -> Void

    @State private var note = ""
    @State private var technician = ""
    @State private var saving = false
    @FocusState private var noteFocused: Bool

    private var trimmed: String { note.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Technician") {
                    Picker("Technician", selection: $technician) {
                        ForEach(store.technicians) { Text($0.name).tag($0.name) }
                    }
                    .pickerStyle(.segmented)
                }
                Section("What did you do? Where are you leaving off?") {
                    TextField("e.g. Replaced display, testing overnight", text: $note, axis: .vertical)
                        .lineLimit(4...8)
                        .focused($noteFocused)
                }
            }
            .navigationTitle("New Log Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        Task {
                            saving = true
                            await store.addLog(trimmed, to: order, by: technician)
                            await onSaved()
                            saving = false
                            dismiss()
                        }
                    }
                    .disabled(trimmed.isEmpty || saving)
                }
            }
            .onAppear {
                technician = store.myName
                noteFocused = true
            }
        }
    }
}
