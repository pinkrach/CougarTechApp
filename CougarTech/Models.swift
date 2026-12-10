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

/// Hard-coded Technicians (no technicians table).
enum Technician: String, Codable, CaseIterable, Identifiable {
    case alex = "Alex"
    case sam = "Sam"
    case morgan = "Morgan"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .alex: "Alex (Tech A)"
        case .sam: "Sam (Tech B)"
        case .morgan: "Morgan (Apple)"
        }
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

struct WorkOrder: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var customerName: String
    var phone: String?
    var email: String?
    var deviceMake: String
    var deviceModel: String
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
        case id, customerName, phone, email, deviceMake, deviceModel, problem, underWarranty,
             lane, lastContactedAt, isArchived, needsAppleTech, assignedTo, createdAt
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
