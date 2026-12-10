import SwiftUI

enum SortOption: String, CaseIterable, Identifiable {
    case lane = "Lane"
    case mostOverdue = "Most overdue"
    case newest = "Newest"
    case customer = "Customer"

    var id: String { rawValue }
}

@MainActor
@Observable
final class WorkOrderStore {
    var orders: [WorkOrder] = []
    var isLoading = false
    var errorMessage: String?
    var sort: SortOption = .lane

    /// The Technician using the app right now (no login).
    var actingTechnician: Technician = .alex

    private let api = SupabaseAPI()

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            orders = try await api.fetchWorkOrders()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Orders for a tab. nil lane = the All stream.
    /// apple = only Escalated orders (Morgan's queue).
    func orders(in lane: Lane?, apple: Bool = false) -> [WorkOrder] {
        sorted(filter(lane, apple: apple))
    }

    func count(in lane: Lane?, apple: Bool = false) -> Int {
        filter(lane, apple: apple).count
    }

    private func filter(_ lane: Lane?, apple: Bool) -> [WorkOrder] {
        if apple { return orders.filter(\.needsAppleTech) }
        return lane.map { l in orders.filter { $0.lane == l } } ?? orders
    }

    private func sorted(_ list: [WorkOrder]) -> [WorkOrder] {
        let laneOrder = Dictionary(uniqueKeysWithValues: Lane.allCases.enumerated().map { ($1, $0) })
        switch sort {
        case .lane:
            return list.sorted {
                (laneOrder[$0.lane]!, $1.createdAt) < (laneOrder[$1.lane]!, $0.createdAt)
            }
        case .mostOverdue:
            // Complete orders have a stopped timer, so they go last.
            return list.sorted {
                let a = $0.lane == .complete ? -1 : $0.hoursSinceContact()
                let b = $1.lane == .complete ? -1 : $1.hoursSinceContact()
                return a > b
            }
        case .newest:
            return list.sorted { $0.createdAt > $1.createdAt }
        case .customer:
            return list.sorted { $0.customerName.localizedCaseInsensitiveCompare($1.customerName) == .orderedAscending }
        }
    }

    func order(id: UUID) -> WorkOrder? { orders.first { $0.id == id } }

    private func replace(_ order: WorkOrder) {
        if let i = orders.firstIndex(where: { $0.id == order.id }) { orders[i] = order }
    }

    private func run(_ work: () async throws -> Void) async {
        do { try await work(); errorMessage = nil } catch { errorMessage = error.localizedDescription }
    }

    // MARK: Writes

    func create(_ order: WorkOrder) async {
        await run {
            var new = order
            new.lane = .ready
            new.lastContactedAt = Date() // intake counts as the first Contact
            new.createdAt = new.lastContactedAt
            let saved = try await api.insert(new)
            orders.insert(saved, at: 0)
        }
    }

    func save(_ order: WorkOrder) async {
        await run { replace(try await api.update(order)) }
    }

    /// Move to any Lane and auto-log the move.
    func move(_ order: WorkOrder, to lane: Lane, by technician: Technician) async {
        guard order.lane != lane else { return }
        var updated = order
        updated.lane = lane
        await run {
            replace(try await api.update(updated))
            _ = try await api.insert(LogEntry(workOrderId: order.id, technician: technician.rawValue,
                                              note: "Moved to \(lane.title)"))
        }
    }

    /// Only a recorded Contact resets the Follow-up Timer.
    func recordContact(_ order: WorkOrder, by technician: Technician) async {
        var updated = order
        updated.lastContactedAt = Date()
        await run {
            replace(try await api.update(updated))
            _ = try await api.insert(LogEntry(workOrderId: order.id, technician: technician.rawValue,
                                              note: "Contacted customer"))
        }
    }

    /// "Delete" = archive: hidden from the Board, kept in the database.
    func archive(_ order: WorkOrder) async {
        var updated = order
        updated.isArchived = true
        await run {
            _ = try await api.update(updated)
            orders.removeAll { $0.id == order.id }
        }
    }

    func log(for order: WorkOrder) async -> [LogEntry] {
        (try? await api.fetchLog(for: order.id)) ?? []
    }

    func addLog(_ note: String, to order: WorkOrder, by technician: Technician) async {
        await run {
            _ = try await api.insert(LogEntry(workOrderId: order.id, technician: technician.rawValue, note: note))
        }
    }
}
