import SwiftUI

/// A Board tab: nil = All (the running stream), otherwise one Lane.
/// apple = Morgan's queue of Escalated orders (any Lane).
private struct BoardTab: Hashable, Identifiable {
    let lane: Lane?
    var apple = false
    var id: String { apple ? "apple" : (lane?.rawValue ?? "all") }
    var title: String { apple ? "Apple" : (lane?.title ?? "All") }
    var color: Color { apple ? .black : (lane?.color ?? .accentColor) }

    static let all: [BoardTab] = [BoardTab(lane: nil)] + Lane.allCases.map { BoardTab(lane: $0) }
        + [BoardTab(lane: nil, apple: true)]
}

struct BoardView: View {
    @Environment(WorkOrderStore.self) private var store
    @State private var selection: BoardTab = BoardTab.all[0]
    @State private var showingNew = false

    private var index: Int { BoardTab.all.firstIndex(of: selection) ?? 0 }

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            VStack(spacing: 0) {
                tabStrip
                swipeHint
                TabView(selection: $selection) {
                    ForEach(BoardTab.all) { tab in
                        LaneList(lane: tab.lane, apple: tab.apple)
                            .tag(tab)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
            .navigationTitle("Cougar Tech")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: UUID.self) { id in
                WorkOrderDetailView(orderID: id)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { ActingAsMenu() }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Sort", selection: $store.sort) {
                            ForEach(SortOption.allCases) { Text($0.rawValue).tag($0) }
                        }
                    } label: {
                        Label("Sort", systemImage: "arrow.up.arrow.down")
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
                        .background(.red.opacity(0.9), in: RoundedRectangle(cornerRadius: 8))
                        .foregroundStyle(.white)
                        .padding()
                }
            }
        }
    }

    private var tabStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(BoardTab.all) { tab in
                        Button {
                            withAnimation { selection = tab }
                        } label: {
                            HStack(spacing: 4) {
                                Text(tab.title)
                                Text("\(store.count(in: tab.lane, apple: tab.apple))")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6).padding(.vertical, 2)
                                    .background(.white.opacity(selection == tab ? 0.3 : 0), in: Capsule())
                            }
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(selection == tab ? tab.color : Color(.secondarySystemFill),
                                        in: Capsule())
                            .foregroundStyle(selection == tab ? .white : .primary)
                        }
                        .id(tab)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
            .onChange(of: selection) { _, tab in
                withAnimation { proxy.scrollTo(tab, anchor: .center) }
            }
        }
    }

    /// Arrows make it obvious you can swipe between Lanes.
    private var swipeHint: some View {
        HStack {
            Button {
                withAnimation { selection = BoardTab.all[max(index - 1, 0)] }
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(index == 0)
            Spacer()
            Text("Swipe for lanes · \(selection.title)")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Button {
                withAnimation { selection = BoardTab.all[min(index + 1, BoardTab.all.count - 1)] }
            } label: {
                Image(systemName: "chevron.right")
            }
            .disabled(index == BoardTab.all.count - 1)
        }
        .font(.body.weight(.semibold))
        .padding(.horizontal)
        .padding(.bottom, 4)
    }
}

private struct LaneList: View {
    @Environment(WorkOrderStore.self) private var store
    let lane: Lane?
    var apple = false

    var body: some View {
        let orders = store.orders(in: lane, apple: apple)
        List {
            if orders.isEmpty {
                Text(store.isLoading ? "Loading…" : "No work orders here")
                    .foregroundStyle(.secondary)
            }
            ForEach(orders) { order in
                NavigationLink(value: order.id) {
                    WorkOrderCard(order: order, showLane: lane == nil)
                }
            }
        }
        .listStyle(.plain)
        .refreshable { await store.load() }
    }
}

struct WorkOrderCard: View {
    let order: WorkOrder
    var showLane = true

    var body: some View {
        let followUp = order.followUp()
        HStack(alignment: .top, spacing: 10) {
            RoundedRectangle(cornerRadius: 3)
                .fill(followUp == .stopped ? Color.gray.opacity(0.3) : followUp.color)
                .frame(width: 6)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(order.customerName).font(.headline)
                    Spacer()
                    if showLane { LanePill(lane: order.lane) }
                }
                Text(order.device).font(.subheadline)
                Text(order.problem).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                HStack(spacing: 8) {
                    if followUp == .stopped {
                        Label("Timer stopped", systemImage: "checkmark.circle")
                    } else {
                        Label("Contacted \(order.lastContactedAt.shortAgo)", systemImage: "phone")
                            .foregroundStyle(followUp.color)
                    }
                    if order.underWarranty {
                        Label("Warranty", systemImage: "checkmark.seal").foregroundStyle(.teal)
                    }
                    if order.needsAppleTech {
                        Label("Apple", systemImage: "apple.logo")
                    }
                    if let tech = order.assignedTo {
                        Label(tech, systemImage: "person")
                    }
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct LanePill: View {
    let lane: Lane
    var body: some View {
        Text(lane.title)
            .font(.caption2.bold())
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(lane.color.opacity(0.15), in: Capsule())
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
                Image(systemName: "person.crop.circle")
                Text(store.actingTechnician.rawValue).fixedSize()
            }
        }
    }
}
