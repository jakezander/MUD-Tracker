import Foundation
import FirebaseFirestore

struct Job: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var name: String
    var status: String // e.g., active/paused/completed
    var createdBy: String // admin uid
    var createdAt: Date
}
