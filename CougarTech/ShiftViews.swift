import SwiftUI

/// Who is on a Team screen: a Technician, or the Unassigned queue.
enum TeamTarget: Hashable {
    case person(Technician)
    case unassigned
}

/// Strip of all staff under the header. On-shift people are bright with a green dot.
/// Morgan carries the Apple badge; the last bubble is the Unassigned queue.
struct TeamStrip: View {
    @Environment(WorkOrderStore.self) private var store

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                ForEach(store.technicians.sorted { ($0.onShift ? 0 : 1, $0.name) < ($1.onShift ? 0 : 1, $1.name) }) { tech in
                    NavigationLink(value: TeamTarget.person(tech)) {
                        bubble(tech)
                    }
                    .buttonStyle(.plain)
                }
                NavigationLink(value: TeamTarget.unassigned) {
                    VStack(spacing: 4) {
                        Image(systemName: "tray.full.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(BYU.navy)
                            .frame(width: 40, height: 40)
                            .background(BYU.lightBlue.opacity(0.5), in: Circle())
                            .overlay(alignment: .topTrailing) { badge(unassignedCount, color: BYU.burgundy) }
                        Text("Queue").font(.caption2.weight(.semibold)).foregroundStyle(BYU.navy)
                        Text("Unassigned").font(.system(size: 9)).foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .background(.white)
        .overlay(alignment: .bottom) { Divider() }
    }

    private var unassignedCount: Int {
        store.orders.filter { $0.assignedTo == nil && $0.lane != .complete }.count
    }

    private func bubble(_ tech: Technician) -> some View {
        let isMe = tech.email == store.me?.email
        return VStack(spacing: 4) {
            TechAvatar(name: tech.name, size: 40)
                .opacity(tech.onShift ? 1 : 0.35)
                .overlay(Circle().stroke(isMe ? BYU.royal : .clear, lineWidth: 2).padding(-3))
                .overlay(alignment: .bottomTrailing) {
                    Circle()
                        .fill(tech.onShift ? Color.green : Color.gray.opacity(0.5))
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                }
                .overlay(alignment: .topTrailing) {
                    if tech.role == .appleTechnician {
                        badge(store.count(in: nil, apple: true), color: .black, icon: "apple.logo")
                    } else {
                        badge(store.assigned(to: tech.name).count, color: BYU.royal)
                    }
                }
            Text(isMe ? "\(tech.name) (you)" : tech.name)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(BYU.navy)
            Text(tech.onShift ? "On shift" : "Off")
                .font(.system(size: 9))
                .foregroundStyle(tech.onShift ? .green : .secondary)
        }
    }

    @ViewBuilder
    private func badge(_ count: Int, color: Color, icon: String? = nil) -> some View {
        if count > 0 {
            HStack(spacing: 1) {
                if let icon { Image(systemName: icon).font(.system(size: 8, weight: .bold)) }
                Text("\(count)").font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 4)
            .frame(minWidth: 16, minHeight: 16)
            .background(color, in: Capsule())
            .offset(x: 6, y: -4)
        }
    }
}

/// Toolbar menu for the signed-in Technician: shift status, Start/End shift, Sign out.
struct ProfileMenu: View {
    @Environment(WorkOrderStore.self) private var store
    @Binding var showingEndShift: Bool

    var body: some View {
        if let me = store.me {
            Menu {
                Section("\(me.name) · \(me.role.label)") {
                    if me.onShift {
                        Button {
                            showingEndShift = true
                        } label: {
                            Label("End shift…", systemImage: "moon.fill")
                        }
                    } else {
                        Button {
                            Task { await store.startShift() }
                        } label: {
                            Label("Start shift", systemImage: "sun.max.fill")
                        }
                    }
                    Button(role: .destructive) {
                        Task { await store.signOut() }
                    } label: {
                        Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    TechAvatar(name: me.name, size: 24)
                        .overlay(alignment: .bottomTrailing) {
                            Circle().fill(me.onShift ? Color.green : Color.gray)
                                .frame(width: 8, height: 8)
                                .overlay(Circle().stroke(.white, lineWidth: 1))
                        }
                    Text(me.name).fixedSize()
                }
            }
        }
    }
}

/// End of shift: decide what happens to each Work Order assigned to you, then go off shift.
struct EndShiftSheet: View {
    @Environment(WorkOrderStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var choices: [UUID: HandOff] = [:]
    @State private var saving = false

    private var mine: [WorkOrder] { store.assigned(to: store.myName) }
    private var teammates: [Technician] {
        store.onShift.filter { $0.email != store.me?.email && $0.role != .frontDesk }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Hand each of your open work orders to someone on shift, or release it to the queue so the next technician can claim it.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if mine.isEmpty {
                    Section { Text("No open work orders are assigned to you.") }
                } else {
                    Section("Assigned to you (\(mine.count))") {
                        ForEach(mine) { order in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(order.customerName).font(.headline).foregroundStyle(BYU.navy)
                                    Spacer()
                                    LanePill(lane: order.lane)
                                }
                                Text(order.device).font(.subheadline)
                                Picker("Hand-off", selection: binding(for: order.id)) {
                                    Label("Release to queue", systemImage: "tray.and.arrow.down").tag(HandOff.release)
                                    ForEach(teammates) { tech in
                                        Label("Hand to \(tech.name)", systemImage: "person.fill").tag(HandOff.handTo(tech.name))
                                    }
                                    Label("Keep it", systemImage: "hand.raised").tag(HandOff.keep)
                                }
                                .pickerStyle(.menu)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .navigationTitle("End shift")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("End shift") {
                        Task {
                            saving = true
                            let all = Dictionary(uniqueKeysWithValues: mine.map { ($0.id, choices[$0.id] ?? .release) })
                            await store.endShift(handOffs: all)
                            saving = false
                            if store.errorMessage == nil { dismiss() }
                        }
                    }
                    .bold()
                    .disabled(saving)
                }
            }
        }
    }

    private func binding(for id: UUID) -> Binding<HandOff> {
        Binding(get: { choices[id] ?? .release }, set: { choices[id] = $0 })
    }
}

/// Work assigned to one Technician (Morgan also sees the Apple queue), or the Unassigned queue.
struct TeamMemberView: View {
    @Environment(WorkOrderStore.self) private var store
    let target: TeamTarget

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                switch target {
                case .person(let tech):
                    let live = store.technicians.first { $0.email == tech.email } ?? tech
                    profile(live)
                    if live.role == .appleTechnician {
                        section("Apple queue", icon: "apple.logo",
                                empty: "No escalated work orders.",
                                orders: store.orders(in: nil, apple: true))
                    }
                    section("Assigned to \(live.name)", icon: "person.fill",
                            empty: "No open work orders are assigned to \(live.name).",
                            orders: store.assigned(to: live.name))
                case .unassigned:
                    Text("Open work orders with no one assigned. Open one and tap Claim to take it.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    section("Unassigned", icon: "tray.full.fill",
                            empty: "Every open work order has an owner.",
                            orders: store.orders(in: nil).filter { $0.assignedTo == nil && $0.lane != .complete })
                }
            }
            .padding()
        }
        .background(BYU.background)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .byuNavBar()
        .refreshable { await store.load() }
    }

    private var title: String {
        switch target {
        case .person(let tech): tech.role == .appleTechnician ? "\(tech.name) · Apple queue" : tech.name
        case .unassigned: "Queue"
        }
    }

    private func profile(_ tech: Technician) -> some View {
        HStack(spacing: 12) {
            TechAvatar(name: tech.name, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(tech.name).font(.title3.bold()).foregroundStyle(BYU.navy)
                Text(tech.role.label).font(.subheadline).foregroundStyle(.secondary)
                HStack(spacing: 4) {
                    Circle().fill(tech.onShift ? Color.green : Color.gray).frame(width: 8, height: 8)
                    if tech.onShift, let since = tech.shiftStartedAt {
                        Text("On shift since \(since.formatted(date: .omitted, time: .shortened))")
                    } else {
                        Text(tech.onShift ? "On shift" : "Off shift")
                    }
                }
                .font(.caption)
            }
            Spacer()
        }
        .card()
    }

    private func section(_ title: String, icon: String, empty: String, orders: [WorkOrder]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("\(title) (\(orders.count))", systemImage: icon)
                .font(.headline)
                .foregroundStyle(BYU.navy)
            if orders.isEmpty {
                Text(empty).font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(orders) { order in
                NavigationLink(value: order.id) {
                    WorkOrderCard(order: order)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
