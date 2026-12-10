import SwiftUI

/// A Board tab: nil lane = All (the running stream). apple = Morgan's queue of Escalated orders.
private struct BoardTab: Hashable, Identifiable {
    let lane: Lane?
    var apple = false
    var id: String { apple ? "apple" : (lane?.rawValue ?? "all") }
    var title: String { apple ? "Apple" : (lane?.title ?? "All") }
    var color: Color { apple ? .black : (lane?.color ?? BYU.navy) }
    var icon: String {
        if apple { return "apple.logo" }
        switch lane {
        case nil: return "square.stack.3d.up.fill"
        case .ready: return "tray.fill"
        case .inProgress: return "wrench.and.screwdriver.fill"
        case .contactOwner: return "phone.fill"
        case .complete: return "checkmark.circle.fill"
        }
    }

    static let all: [BoardTab] = [BoardTab(lane: nil)] + Lane.allCases.map { BoardTab(lane: $0) }
        + [BoardTab(lane: nil, apple: true)]
}

struct BoardView: View {
    @Environment(WorkOrderStore.self) private var store
    @State private var selection: BoardTab = BoardTab.all[0]
    @State private var showingNew = false


    var body: some View {
        @Bindable var store = store
        NavigationStack {
            VStack(spacing: 0) {
                header
                TabView(selection: $selection) {
                    ForEach(BoardTab.all) { tab in
                        LaneList(lane: tab.lane, apple: tab.apple)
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
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 0) {
                        Text("Cougar Tech").font(.headline).foregroundStyle(.white)
                        Text("Repair Desk").font(.caption2).foregroundStyle(BYU.lightBlue)
                    }
                }
                ToolbarItem(placement: .topBarLeading) { ActingAsMenu() }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Sort", selection: $store.sort) {
                            ForEach(SortOption.allCases) { Text($0.rawValue).tag($0) }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingNew = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showingNew) { WorkOrderFormView(existing: nil) }
            .task { await store.load() }
            .overlay(alignment: .bottom) {
                if let message = store.errorMessage {
                    Text(message)
                        .font(.footnote)
                        .padding(10)
                        .background(BYU.burgundy, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(.white)
                        .padding()
                }
            }
        }
    }

    /// Current lane title, count and swipe hint, on white under the navy bar.
    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: selection.icon)
                .font(.title3)
                .foregroundStyle(selection.color)
            VStack(alignment: .leading, spacing: 0) {
                Text(selection.title)
                    .font(.title3.bold())
                    .foregroundStyle(BYU.navy)
                Text(countLabel(store.count(in: selection.lane, apple: selection.apple)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 4) {
                Image(systemName: "hand.draw")
                Text("Swipe")
            }
            .font(.caption.weight(.medium))
            .foregroundStyle(BYU.royal)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(BYU.lightBlue.opacity(0.35), in: Capsule())
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.white)
        .overlay(alignment: .bottom) { Divider() }
        .animation(.default, value: selection)
    }

    private func countLabel(_ n: Int) -> String { n == 1 ? "1 work order" : "\(n) work orders" }

    /// Bottom nav bar: every tab visible at once (6 items, no "More").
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
        let count = store.count(in: tab.lane, apple: tab.apple)
        return Button {
            withAnimation { selection = tab }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: tab.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 44, height: 28)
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
    var apple = false

    var body: some View {
        let orders = store.orders(in: lane, apple: apple)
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
                ForEach(orders) { order in
                    NavigationLink(value: order.id) {
                        WorkOrderCard(order: order, showLane: lane == nil)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
        .refreshable { await store.load() }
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
                    Text(order.device)
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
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
                            .foregroundStyle(followUp.color)
                    }
                    if order.underWarranty {
                        Label("Warranty", systemImage: "checkmark.seal.fill").foregroundStyle(BYU.blue)
                    }
                    if order.needsAppleTech {
                        Image(systemName: "apple.logo").foregroundStyle(.black)
                    }
                    if let tech = order.assignedTo {
                        Label(tech, systemImage: "person.fill").foregroundStyle(BYU.navy)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").foregroundStyle(.tertiary)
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

struct ActingAsMenu: View {
    @Environment(WorkOrderStore.self) private var store
    var body: some View {
        @Bindable var store = store
        Menu {
            Picker("Acting as", selection: $store.actingTechnician) {
                ForEach(Technician.allCases) { Text($0.label).tag($0) }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "person.crop.circle.fill")
                Text(store.actingTechnician.rawValue).fixedSize()
            }
        }
    }
}
