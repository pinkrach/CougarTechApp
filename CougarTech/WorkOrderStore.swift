import SwiftUI

enum SortOption: String, CaseIterable, Identifiable {
    case lane = "Lane"
    case mostOverdue = "Most overdue"
    case newest = "Newest"
    case customer = "Customer"

    var id: String { rawValue }
}

/// What to do with one assigned Work Order when its Assigned Technician ends their shift.
enum HandOff: Hashable {
    case release          // back to the queue, Unassigned
    case keep             // stays assigned to the same Technician
    case handTo(String)   // another Technician's name
}

@MainActor
@Observable
final class WorkOrderStore {
    var orders: [WorkOrder] = []
    var technicians: [Technician] = []
    var isLoading = false
    var errorMessage: String?
    var sort: SortOption = .lane

    /// The signed-in Technician. nil = show the login screen.
    var me: Technician?
    var restoring = AuthAPI.hasStoredSession

    private let api = SupabaseAPI()

    var myName: String { me?.name ?? "Unknown" }
    var onShift: [Technician] { technicians.filter(\.onShift) }

    // MARK: Session

    func signIn(email: String, password: String) async {
        do {
            let session = try await AuthAPI.signIn(email: email.trimmingCharacters(in: .whitespaces).lowercased(),
                                                   password: password)
            await finishSignIn(email: session.user.email)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Self sign-up: create the Auth account, add the person to the staff list, sign in.
    func signUp(name: String, email: String, password: String, role: Role) async {
        let cleanEmail = email.trimmingCharacters(in: .whitespaces).lowercased()
        let cleanName = name.trimmingCharacters(in: .whitespaces)
        do {
            _ = try await AuthAPI.signUp(email: cleanEmail, password: password)
            _ = try await api.upsert(Technician(email: cleanEmail, name: cleanName, role: role,
                                                onShift: false, shiftStartedAt: nil))
            await finishSignIn(email: cleanEmail)
        } catch {
            let text = error.localizedDescription
            errorMessage = text.contains("technicians_name_key")
                ? "Someone named \(cleanName) already has an account. Try adding your last initial."
                : text
            if AuthAPI.accessToken != nil && me == nil { await AuthAPI.signOut() }
        }
    }

    func restoreSession() async {
        defer { restoring = false }
        guard AuthAPI.hasStoredSession, let session = try? await AuthAPI.refreshStored() else { return }
        await finishSignIn(email: session.user.email)
    }

    private func finishSignIn(email: String?) async {
        await loadTechnicians()
        guard let profile = technicians.first(where: { $0.email == email?.lowercased() }) else {
            errorMessage = "Signed in, but \(email ?? "this account") isn't on the staff list."
            await AuthAPI.signOut()
            return
        }
        me = profile
        errorMessage = nil
        await load()
    }

    func signOut() async {
        await AuthAPI.signOut()
        me = nil
        orders = []
        technicians = []
    }

    // MARK: Loading

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            async let o = api.fetchWorkOrders()
            async let t = api.fetchTechnicians()
            (orders, technicians) = try await (o, t)
            if let me, let fresh = technicians.first(where: { $0.email == me.email }) { self.me = fresh }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func loadTechnicians() async {
        technicians = (try? await api.fetchTechnicians()) ?? []
    }

    func technician(named name: String?) -> Technician? {
        guard let name else { return nil }
        return technicians.first { $0.name == name }
    }

    // MARK: Board

    /// apple = only Escalated orders (Morgan's queue).
    func orders(in lane: Lane?, apple: Bool = false) -> [WorkOrder] {
        sorted(filter(lane, apple: apple))
    }

    func count(in lane: Lane?, apple: Bool = false) -> Int {
        filter(lane, apple: apple).count
    }

    func assigned(to name: String) -> [WorkOrder] {
        sorted(orders.filter { $0.assignedTo == name && $0.lane != .complete })
    }

    private func filter(_ lane: Lane?, apple: Bool) -> [WorkOrder] {
        if apple { return orders.filter { $0.needsAppleTech && $0.lane != .complete } }
        // All (lane == nil) means open work: Complete orders have been handed back, so they only show on their own tab.
        return lane.map { l in orders.filter { $0.lane == l } } ?? orders.filter { $0.lane != .complete }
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

    private func log(_ note: String, on id: UUID, by name: String) async throws {
        _ = try await api.insert(LogEntry(workOrderId: id, technician: name, note: note))
    }

    // MARK: Shifts

    func startShift() async {
        guard var tech = me else { return }
        tech.onShift = true
        tech.shiftStartedAt = Date()
        await run {
            me = try await api.update(tech)
            await loadTechnicians()
        }
    }

    /// Apply each hand-off choice, then go off shift.
    func endShift(handOffs: [UUID: HandOff]) async {
        guard var tech = me else { return }
        await run {
            for (id, choice) in handOffs {
                guard var owned = self.order(id: id) else { continue }
                switch choice {
                case .keep:
                    continue
                case .release:
                    owned.assignedTo = nil
                    replace(try await api.update(owned))
                    try await log("End of shift: released to the queue", on: id, by: tech.name)
                case .handTo(let name):
                    owned.assignedTo = name
                    replace(try await api.update(owned))
                    try await log("End of shift: handed to \(name)", on: id, by: tech.name)
                }
            }
            tech.onShift = false
            tech.shiftStartedAt = nil
            me = try await api.update(tech)
            await loadTechnicians()
        }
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
            try await log("Work order created at intake", on: saved.id, by: myName)
        }
    }

    func save(_ order: WorkOrder) async {
        await run { replace(try await api.update(order)) }
    }

    /// Set or clear the Assigned Technician, and log it.
    func assign(_ order: WorkOrder, to name: String?) async {
        guard order.assignedTo != name else { return }
        var updated = order
        updated.assignedTo = name
        await run {
            replace(try await api.update(updated))
            let note: String
            if let name {
                note = name == myName ? "Claimed by \(name)" : "Assigned to \(name)"
            } else {
                note = "Released to the queue"
            }
            try await log(note, on: order.id, by: myName)
        }
    }

    /// Move to any Lane and auto-log the move.
    func move(_ order: WorkOrder, to lane: Lane) async {
        guard order.lane != lane else { return }
        var updated = order
        updated.lane = lane
        await run {
            replace(try await api.update(updated))
            try await log("Moved to \(lane.title)", on: order.id, by: myName)
        }
    }

    /// Only a recorded Contact resets the Follow-up Timer.
    func recordContact(_ order: WorkOrder) async {
        var updated = order
        updated.lastContactedAt = Date()
        await run {
            replace(try await api.update(updated))
            try await log("Contacted customer", on: order.id, by: myName)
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

    func addLog(_ note: String, to order: WorkOrder, by name: String) async {
        await run { try await log(note, on: order.id, by: name) }
    }
}
