import Foundation
import FirebaseFirestore

struct TaskItem: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var jobId: String
    var name: String
    var assignedTo: [String] // uids
    var createdAt: Date
}
