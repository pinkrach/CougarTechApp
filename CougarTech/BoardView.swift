import SwiftUI

/// A Board tab: nil lane = All (the running stream).
private struct BoardTab: Hashable, Identifiable {
    let lane: Lane?
    var id: String { lane?.rawValue ?? "all" }
    var title: String { lane?.title ?? "All" }
    var color: Color { lane?.color ?? BYU.navy }
    var icon: String {
        switch lane {
        case nil: "square.stack.3d.up.fill"
        case .ready: "tray.fill"
        case .inProgress: "wrench.and.screwdriver.fill"
        case .contactOwner: "phone.fill"
        case .complete: "checkmark.circle.fill"
        }
    }

    static let all: [BoardTab] = [BoardTab(lane: nil)] + Lane.allCases.map { BoardTab(lane: $0) }
}

struct BoardView: View {
    @Environment(WorkOrderStore.self) private var store
    @State private var selection: BoardTab = BoardTab.all[0]
    @State private var showingNew = false
    @State private var showingEndShift = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if store.me?.onShift == false { offShiftBanner }
                TeamStrip()
                header
                TabView(selection: $selection) {
                    ForEach(BoardTab.all) { tab in
                        LaneList(lane: tab.lane)
                            .tag(tab)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
            .background(BYU.background)
            .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
            .navigationBarTitleDisplayMode(.inline)
            .byuNavBar()
            .navigationDestination(for: UUID.self) { id in
                WorkOrderDetailView(orderID: id)
            }
            .navigationDestination(for: TeamTarget.self) { target in
                TeamMemberView(target: target)
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 0) {
                        Text("Cougar Tech").font(.headline).foregroundStyle(.white)
                        Text("Repair Desk").font(.caption2).foregroundStyle(BYU.lightBlue)
                    }
                }
                ToolbarItem(placement: .topBarLeading) { ProfileMenu(showingEndShift: $showingEndShift) }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingNew = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showingNew) { WorkOrderFormView(existing: nil) }
            .sheet(isPresented: $showingEndShift) { EndShiftSheet() }
            .task { await store.load() }
            .overlay(alignment: .bottom) {
                if let message = store.errorMessage {
                    Text(message)
                        .font(.footnote)
                        .padding(10)
                        .background(Color.red.opacity(0.9), in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(.white)
                        .padding()
                        .padding(.bottom, 70)
                }
            }
        }
    }

    /// Shown while the signed-in Technician hasn't started their shift.
    private var offShiftBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "moon.zzz.fill")
            Text("You're off shift").font(.subheadline.weight(.semibold))
            Spacer()
            Button {
                Task { await store.startShift() }
            } label: {
                Label("Start shift", systemImage: "sun.max.fill")
                    .font(.subheadline.weight(.bold))
            }
            .buttonStyle(.borderedProminent)
            .tint(.white)
            .foregroundStyle(BYU.navy)
        }
        .foregroundStyle(.white)
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(BYU.royal)
    }

    private func countLabel(_ n: Int) -> String { n == 1 ? "1 work order" : "\(n) work orders" }

    /// Current lane title + count, with the Sort menu on the right.
    private var header: some View {
        @Bindable var store = store
        return HStack(spacing: 10) {
            Image(systemName: selection.icon)
                .font(.title3)
                .foregroundStyle(selection.color)
            VStack(alignment: .leading, spacing: 0) {
                Text(selection.title)
                    .font(.title3.bold())
                    .foregroundStyle(BYU.navy)
                Text("\(countLabel(store.count(in: selection.lane))) · swipe for lanes")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Menu {
                Picker("Sort by", selection: $store.sort) {
                    ForEach(SortOption.allCases) { Text($0.rawValue).tag($0) }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.arrow.down")
                    Text("Sort: \(store.sort.rawValue)")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(BYU.royal)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(BYU.lightBlue.opacity(0.35), in: Capsule())
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.white)
        .overlay(alignment: .bottom) { Divider() }
        .animation(.default, value: selection)
    }

    /// Bottom nav bar: All + the four Lanes, all visible at once.
    private var bottomBar: some View {
        HStack(spacing: 0) {
            ForEach(BoardTab.all) { tab in
                bottomItem(tab)
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 8)
        .background(.white)
        .overlay(alignment: .top) { Divider() }
        .shadow(color: BYU.navy.opacity(0.08), radius: 8, y: -2)
    }

    private func bottomItem(_ tab: BoardTab) -> some View {
        let selected = selection == tab
        let count = store.count(in: tab.lane)
        return Button {
            withAnimation { selection = tab }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: tab.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 48, height: 28)
                    .background(selected ? tab.color.opacity(0.14) : .clear, in: Capsule())
                    .overlay(alignment: .topTrailing) {
                        if count > 0 {
                            Text("\(count)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 4)
                                .frame(minWidth: 16, minHeight: 16)
                                .background(selected ? tab.color : BYU.navy.opacity(0.55), in: Capsule())
                                .offset(x: 4, y: -4)
                        }
                    }
                Text(tab.title)
                    .font(.system(size: 10, weight: selected ? .bold : .medium))
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
                    .frame(height: 26, alignment: .top)
            }
            .foregroundStyle(selected ? tab.color : Color.secondary)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(tab.title), \(count) work orders")
    }
}

private struct LaneList: View {
    @Environment(WorkOrderStore.self) private var store
    let lane: Lane?

    var body: some View {
        let orders = store.orders(in: lane)
        ScrollView {
            LazyVStack(spacing: 12) {
                if orders.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: store.isLoading ? "hourglass" : "tray")
                            .font(.largeTitle)
                        Text(store.isLoading ? "Loading…" : "No work orders here")
                    }
                    .foregroundStyle(.secondary)
                    .padding(.top, 60)
                }
                if lane == nil {
                    // All: one running stream.
                    cards(orders)
                } else {
                    // A Lane: yours first, then the Queue, then everyone else's.
                    let me = store.myName
                    group("Assigned to you", icon: "person.crop.circle.fill", color: BYU.royal,
                          orders.filter { $0.assignedTo == me })
                    group("Unassigned", icon: "tray.fill", color: BYU.navy,
                          orders.filter { $0.assignedTo == nil })
                    group("Assigned to others", icon: "person.2.fill", color: .secondary,
                          orders.filter { $0.assignedTo != nil && $0.assignedTo != me })
                }
            }
            .padding()
        }
        .refreshable { await store.load() }
    }

    private func cards(_ list: [WorkOrder]) -> some View {
        ForEach(list) { order in
            NavigationLink(value: order.id) {
                WorkOrderCard(order: order, showLane: lane == nil)
            }
            .buttonStyle(.plain)
        }
    }

    /// A titled group of cards; hidden when empty.
    @ViewBuilder
    private func group(_ title: String, icon: String, color: Color, _ list: [WorkOrder]) -> some View {
        if !list.isEmpty {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(title)
                Text("\(list.count)")
                    .font(.caption2.bold())
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(color.opacity(0.12), in: Capsule())
                Spacer()
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(color)
            .padding(.top, 6)
            cards(list)
        }
    }
}

struct WorkOrderCard: View {
    let order: WorkOrder
    var showLane = true

    var body: some View {
        let followUp = order.followUp()
        HStack(spacing: 0) {
            Rectangle()
                .fill(followUp == .stopped ? BYU.lightBlue : followUp.color)
                .frame(width: 6)
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(order.customerName)
                        .font(.headline)
                        .foregroundStyle(BYU.navy)
                    Spacer()
                    if showLane { LanePill(lane: order.lane) }
                }
                HStack(spacing: 6) {
                    Image(systemName: "laptopcomputer")
                    Text(order.device).lineLimit(1)
                    Spacer(minLength: 4)
                    if order.underWarranty { InfoChip(text: "Warranty") }
                    if order.needsAppleTech { InfoChip(text: "Apple", icon: "apple.logo") }
                }
                .font(.subheadline.weight(.medium))
                Text(order.problem)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                HStack(spacing: 10) {
                    if followUp == .stopped {
                        Label("Timer stopped", systemImage: "checkmark.circle")
                            .foregroundStyle(.secondary)
                    } else {
                        Label("Contacted \(order.lastContactedAt.shortAgo)", systemImage: "phone.fill")
                            .foregroundStyle(followUp == .green ? Color.secondary : followUp.color)
                    }
                    Spacer(minLength: 0)
                    OwnerBadge(name: order.assignedTo)
                }
                .font(.caption.weight(.semibold))
            }
            .padding(14)
        }
        .background(BYU.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: BYU.navy.opacity(0.08), radius: 8, y: 3)
    }
}

/// Assigned Technician's avatar + name, or an "Unassigned" pill.
struct OwnerBadge: View {
    let name: String?
    var body: some View {
        if let name {
            HStack(spacing: 4) {
                TechAvatar(name: name, size: 20)
                Text(name).foregroundStyle(BYU.navy)
            }
        } else {
            Label("Unassigned", systemImage: "tray")
                .font(.caption2.bold())
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 7).padding(.vertical, 3)
                .overlay(Capsule().stroke(Color.gray.opacity(0.4), lineWidth: 1))
                .foregroundStyle(.secondary)
        }
    }
}

/// Small neutral labeled chip on a card ("Warranty", "Apple").
struct InfoChip: View {
    let text: String
    var icon: String?
    var body: some View {
        HStack(spacing: 3) {
            if let icon { Image(systemName: icon) }
            Text(text)
        }
        .font(.caption2.bold())
        .padding(.horizontal, 6).padding(.vertical, 2)
        .background(BYU.background, in: Capsule())
        .foregroundStyle(BYU.navy)
    }
}

struct LanePill: View {
    let lane: Lane
    var body: some View {
        Text(lane.title)
            .font(.caption2.bold())
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(lane.color.opacity(0.12), in: Capsule())
            .foregroundStyle(lane.color)
    }
}
