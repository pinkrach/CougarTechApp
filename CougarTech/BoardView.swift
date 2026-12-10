import SwiftUI

/// A Board tab: nil lane = All (the running stream). apple = Morgan's queue of Escalated orders.
private struct BoardTab: Hashable, Identifiable {
    let lane: Lane?
    var apple = false
    var id: String { apple ? "apple" : (lane?.rawValue ?? "all") }
    var title: String { apple ? "Apple" : (lane?.title ?? "All") }
    var color: Color { apple ? .black : (lane?.color ?? BYU.navy) }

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

    /// Tab strip + swipe hint, on white under the navy bar.
    private var header: some View {
        VStack(spacing: 6) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(BoardTab.all) { tab in
                            tabChip(tab).id(tab)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 10)
                }
                .onChange(of: selection) { _, tab in
                    withAnimation { proxy.scrollTo(tab, anchor: .center) }
                }
            }
            HStack {
                Button {
                    withAnimation { selection = BoardTab.all[max(index - 1, 0)] }
                } label: {
                    Image(systemName: "chevron.left.circle.fill")
                }
                .disabled(index == 0)
                Spacer()
                Text("Swipe to change lanes · \(selection.title)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    withAnimation { selection = BoardTab.all[min(index + 1, BoardTab.all.count - 1)] }
                } label: {
                    Image(systemName: "chevron.right.circle.fill")
                }
                .disabled(index == BoardTab.all.count - 1)
            }
            .font(.title3)
            .foregroundStyle(BYU.royal)
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .background(.white)
        .overlay(alignment: .bottom) { Divider() }
    }

    private func tabChip(_ tab: BoardTab) -> some View {
        let selected = selection == tab
        return Button {
            withAnimation { selection = tab }
        } label: {
            HStack(spacing: 6) {
                if tab.apple { Image(systemName: "apple.logo") }
                Text(tab.title)
                Text("\(store.count(in: tab.lane, apple: tab.apple))")
                    .font(.caption2.bold())
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(selected ? Color.white.opacity(0.25) : tab.color.opacity(0.12), in: Capsule())
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(selected ? tab.color : Color.white, in: Capsule())
            .overlay(Capsule().stroke(selected ? Color.clear : BYU.lightBlue, lineWidth: 1))
            .foregroundStyle(selected ? Color.white : BYU.navy)
        }
        .buttonStyle(.plain)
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
