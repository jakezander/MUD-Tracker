import Foundation
import FirebaseFirestore

enum UserRole: String, Codable, CaseIterable, Identifiable {
    case admin, employee
    var id: String { rawValue }
}

struct AppUser: Codable, Identifiable {
    let id: String       // Firebase UID
    var displayName: String
    var phone: String
    var role: UserRole
    var createdAt: Date
    var updatedAt: Date
}


struct ActiveTimer: Codable {
    var startedAt: Date // server time when started
    var jobId: String?
    var taskId: String?
    var note: String?
}
