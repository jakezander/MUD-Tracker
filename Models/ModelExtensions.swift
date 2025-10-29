//
//  Extensions.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/30/25.
//
// ModelExtensions.swift
import Foundation
import SwiftUI
import FirebaseAuth
import UIKit
import FirebaseFirestore

// If your files actually define Job / TaskItem (as in your uploads), keep these too:
extension Job {
    var idString: String { id ?? "" }
    var displayName: String { name }
}
extension TaskItem {
    var idString: String { id ?? "" }
    var displayName: String { name }
}
// MARK: - Dismiss keyboard helper
extension UIApplication {
    func endEditing(_ force: Bool) {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)}
}
extension TimeLogService {
    func writeTimeLog(
        user: AppUser,
        startedAt: Date,
        endedAt: Date,
        note: String?,
        jobId: String?,
        jobName: String?,
        taskId: String?,
        taskName: String?
    ) async throws {
        guard let uid = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "auth", code: 401)
        }

        let duration = max(0, Int(endedAt.timeIntervalSince(startedAt)))
        let weekStart = Calendar.current.date(from:
            Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: startedAt)
        ) ?? startedAt

        var data: [String: Any] = [
            "userId": uid,
            "userName": user.displayName ?? "",
            "startedAt": Timestamp(date: startedAt),
            "endedAt": Timestamp(date: endedAt),
            "durationSeconds": duration,
            "weekStart": Timestamp(date: weekStart)
        ]

        if let jobId, !jobId.isEmpty { data["jobId"] = jobId }
        if let jobName, !jobName.isEmpty { data["jobName"] = jobName }
        if let taskId, !taskId.isEmpty { data["taskId"] = taskId }
        if let taskName, !taskName.isEmpty { data["taskName"] = taskName }
        if let note, !note.isEmpty { data["note"] = note }
        
        let db = Firestore.firestore()

        try await db
            .collection("users").document(uid)
            .collection("timelogs")
            .addDocument(data: data)
    }
}


