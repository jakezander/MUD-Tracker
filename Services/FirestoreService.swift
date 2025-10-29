import Foundation
import FirebaseFirestore
import FirebaseAuth

final class FirestoreService {
    static let shared = FirestoreService()
    private let db = Firestore.firestore()
    
    // Collections
    private var users: CollectionReference { db.collection("users") }
    private var jobs: CollectionReference { db.collection("jobs") }
    private var tasks: CollectionReference { db.collection("tasks") }
    private var timeEntries: CollectionReference { db.collection("time_entries") }
    
    func setActiveTimer(uid: String, active: ActiveTimer?) async throws {
        if let active = active, let encoded = try? Firestore.Encoder().encode(active) {
            try await users.document(uid).setData(["activeTimer": encoded], merge: true)
        } else {
            try await users.document(uid).setData(["activeTimer": FieldValue.delete()], merge: true)
        }
    }
    
    // MARK: Jobs
    func createJob(name: String, createdBy: String) async throws {
        try await jobs.addDocument(data: [
            "name": name,
            "status": "active",
            "createdBy": createdBy,
            "createdAt": FieldValue.serverTimestamp()   // <-- reliable ordering
        ])
    }
    
    // If you switch to server timestamps later:
            // try await jobs.addDocument(data: [
            //     "name": name,
            //     "status": "active",
            //     "createdBy": createdBy,
            //     "createdAt": FieldValue.serverTimestamp()
            // ])
    
    
    func updateJobStatus(jobId: String, status: String) async throws {
        try await jobs.document(jobId).updateData(["status": status])
    }
    
    func jobsQuery() -> Query { jobs.order(by: "createdAt", descending: true) }
    
    // MARK: Tasks
    func createTask(jobId: String, name: String, assignedTo: [String]) async throws {
        try await Firestore.firestore().collection("tasks").addDocument(data: [
            "jobId": jobId,
            "name": name,
            "assignedTo": assignedTo,                 // [] ok
            "createdBy": Auth.auth().currentUser?.uid ?? "system",
            "createdAt": FieldValue.serverTimestamp()
        ])
    }
    
    func tasksForJob(jobId: String) -> Query {
        tasks.whereField("jobId", isEqualTo: jobId).order(by: "createdAt", descending: true)
    }
    
    // MARK: Time Entries
    func addTimeEntry(_ entry: TimeEntry) async throws {
        _ = try timeEntries.addDocument(from: entry)
    }
    
    func userTimeEntries(uid: String, limit: Int = 100) -> Query {
        timeEntries.whereField("userId", isEqualTo: uid)
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
    }
}
