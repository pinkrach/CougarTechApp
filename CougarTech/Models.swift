import SwiftUI

/// Where a Work Order stands. Any Lane can move to any other Lane.
enum Lane: String, Codable, CaseIterable, Identifiable {
    case ready = "ready"
    case inProgress = "in_progress"
    case contactOwner = "contact_owner"
    case complete = "complete"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ready: "Ready"
        case .inProgress: "In Progress"
        case .contactOwner: "Contact Owner"
        case .complete: "Complete"
        }
    }

    var color: Color {
        switch self {
        case .ready: BYU.blue
        case .inProgress: BYU.royal
        case .contactOwner: BYU.burgundy
        case .complete: BYU.navy.opacity(0.55)
        }
    }
}

/// A Technician's role. Just a label: it doesn't lock any action.
enum Role: String, Codable, CaseIterable {
    case frontDesk = "front_desk"
    case technician = "technician"
    case appleTechnician = "apple_technician"

    var label: String {
        switch self {
        case .frontDesk: "Front desk"
        case .technician: "Technician"
        case .appleTechnician: "Apple-certified"
        }
    }
}

/// A person who works the repair desk. Signs in with Supabase Auth (matched by email).
struct Technician: Codable, Identifiable, Hashable {
    var email: String
    var name: String
    var role: Role
    var onShift: Bool
    var shiftStartedAt: Date?

    var id: String { email }

    enum CodingKeys: String, CodingKey { case email, name, role, onShift, shiftStartedAt }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(email, forKey: .email)
        try c.encode(name, forKey: .name)
        try c.encode(role, forKey: .role)
        try c.encode(onShift, forKey: .onShift)
        try c.encode(shiftStartedAt, forKey: .shiftStartedAt)
    }
}

/// Follow-up Timer color: green < 24h, amber 24–48h, red > 48h. Stops at Complete.
enum FollowUp {
    case green, amber, red, stopped

    var color: Color {
        switch self {
        case .green: .green
        case .amber: .orange
        case .red: .red
        case .stopped: .clear
        }
    }
}

/// What kind of device a Work Order is for. Chosen at intake; drives the card icon.
enum DeviceType: String, Codable, CaseIterable, Identifiable {
    case phone, tablet, laptop, earbuds
    var id: String { rawValue }
    var label: String {
        switch self {
        case .phone: "Phone"
        case .tablet: "Tablet"
        case .laptop: "Laptop"
        case .earbuds: "Earbuds"
        }
    }
    var icon: String {
        switch self {
        case .phone: "iphone"
        case .tablet: "ipad"
        case .laptop: "laptopcomputer"
        case .earbuds: "airpods"
        }
    }
}

struct WorkOrder: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var customerName: String
    var phone: String?
    var email: String?
    var deviceMake: String
    var deviceModel: String
    var deviceType: DeviceType = .laptop
    var problem: String
    var underWarranty: Bool
    var lane: Lane = .ready
    var lastContactedAt: Date = Date()
    var isArchived: Bool = false
    var needsAppleTech: Bool = false
    var assignedTo: String?
    var createdAt: Date = Date()

    var device: String { "\(deviceMake) \(deviceModel)" }

    enum CodingKeys: String, CodingKey {
        case id, customerName, phone, email, deviceMake, deviceModel, deviceType, problem, underWarranty,
             lane, lastContactedAt, isArchived, needsAppleTech, assignedTo, createdAt
    }

    init(id: UUID = UUID(), customerName: String, phone: String?, email: String?,
         deviceMake: String, deviceModel: String, deviceType: DeviceType = .laptop,
         problem: String, underWarranty: Bool, lane: Lane = .ready,
         lastContactedAt: Date = Date(), isArchived: Bool = false, needsAppleTech: Bool = false,
         assignedTo: String? = nil, createdAt: Date = Date()) {
        self.id = id; self.customerName = customerName; self.phone = phone; self.email = email
        self.deviceMake = deviceMake; self.deviceModel = deviceModel; self.deviceType = deviceType
        self.problem = problem; self.underWarranty = underWarranty; self.lane = lane
        self.lastContactedAt = lastContactedAt; self.isArchived = isArchived
        self.needsAppleTech = needsAppleTech; self.assignedTo = assignedTo; self.createdAt = createdAt
    }

    /// Decode, treating device_type as optional so older rows still load.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        customerName = try c.decode(String.self, forKey: .customerName)
        phone = try c.decodeIfPresent(String.self, forKey: .phone)
        email = try c.decodeIfPresent(String.self, forKey: .email)
        deviceMake = try c.decode(String.self, forKey: .deviceMake)
        deviceModel = try c.decode(String.self, forKey: .deviceModel)
        deviceType = try c.decodeIfPresent(DeviceType.self, forKey: .deviceType) ?? .laptop
        problem = try c.decode(String.self, forKey: .problem)
        underWarranty = try c.decode(Bool.self, forKey: .underWarranty)
        lane = try c.decode(Lane.self, forKey: .lane)
        lastContactedAt = try c.decode(Date.self, forKey: .lastContactedAt)
        isArchived = try c.decode(Bool.self, forKey: .isArchived)
        needsAppleTech = try c.decode(Bool.self, forKey: .needsAppleTech)
        assignedTo = try c.decodeIfPresent(String.self, forKey: .assignedTo)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
    }

    /// Encode nils as JSON null so an edit can clear phone, email or assigned tech.
    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(customerName, forKey: .customerName)
        try c.encode(phone, forKey: .phone)
        try c.encode(email, forKey: .email)
        try c.encode(deviceMake, forKey: .deviceMake)
        try c.encode(deviceModel, forKey: .deviceModel)
        try c.encode(deviceType, forKey: .deviceType)
        try c.encode(problem, forKey: .problem)
        try c.encode(underWarranty, forKey: .underWarranty)
        try c.encode(lane, forKey: .lane)
        try c.encode(lastContactedAt, forKey: .lastContactedAt)
        try c.encode(isArchived, forKey: .isArchived)
        try c.encode(needsAppleTech, forKey: .needsAppleTech)
        try c.encode(assignedTo, forKey: .assignedTo)
        try c.encode(createdAt, forKey: .createdAt)
    }

    func hoursSinceContact(now: Date = Date()) -> Double {
        now.timeIntervalSince(lastContactedAt) / 3600
    }

    func followUp(now: Date = Date()) -> FollowUp {
        if lane == .complete { return .stopped }
        let hours = hoursSinceContact(now: now)
        if hours < 24 { return .green }
        if hours <= 48 { return .amber }
        return .red
    }
}

struct LogEntry: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var workOrderId: UUID
    var technician: String
    var note: String
    var createdAt: Date = Date()

    /// Entries the app writes on its own (moves, contacts, claims, hand-offs), not a Technician's note.
    var isAutomatic: Bool {
        ["Moved to ", "Contacted customer", "Claimed by ", "Assigned to ", "Released to the queue",
         "End of shift:", "Work order created at intake"].contains { note.hasPrefix($0) }
    }
}

extension Date {
    /// "30h ago", "3d ago", "just now"
    var shortAgo: String {
        let minutes = Int(Date().timeIntervalSince(self) / 60)
        if minutes < 1 { return "just now" }
        if minutes < 60 { return "\(minutes)m ago" }
        let hours = minutes / 60
        if hours < 48 { return "\(hours)h ago" }
        return "\(hours / 24)d ago"
    }
}
