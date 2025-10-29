import Foundation
import FirebaseFirestore

struct TimeEntry: Identifiable, Codable {
    @DocumentID var id: String?
    var userId: String
    var jobId: String?
    var taskId: String?
    var startedAt: Date
    var endedAt: Date
    var minutes: Int
    var note: String?
    var createdAt: Date
}
