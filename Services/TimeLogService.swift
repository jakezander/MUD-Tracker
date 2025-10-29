//
//  TimeLogService.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/30/25.
//
import Foundation
import FirebaseAuth
import FirebaseFirestore

final class TimeLogService {
    private let db = Firestore.firestore()

    // MARK: - Write
    func writeTimeLog(
        user: AppUser,
        startedAt: Date,
        endedAt: Date,
        note: String?,
        job: Job?,
        task: TaskItem?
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

        if let job {
            if !job.idString.isEmpty { data["jobId"] = job.idString }
            if !job.displayName.isEmpty { data["jobName"] = job.displayName }
        }
        if let task {
            if !task.idString.isEmpty { data["taskId"] = task.idString }
            if !task.displayName.isEmpty { data["taskName"] = task.displayName }
        }
        if let note, !note.isEmpty {
            data["note"] = note
        }

        try await db
            .collection("users").document(uid)
            .collection("timelogs")
            .addDocument(data: data)
    }

    // MARK: - Read
    func fetchLogs(for uid: String) async throws -> [TimeLog] {
        let snap = try await db
            .collection("users").document(uid)
            .collection("timelogs")
            .order(by: "startedAt", descending: true)
            .getDocuments()

        var logs: [TimeLog] = []
        for doc in snap.documents {
            let d = doc.data()
            guard
                let userId = d["userId"] as? String,
                let userName = d["userName"] as? String,
                let started = d["startedAt"] as? Timestamp,
                let ended = d["endedAt"] as? Timestamp,
                let duration = d["durationSeconds"] as? Int,
                let weekStart = d["weekStart"] as? Timestamp
            else { continue }

            let log = TimeLog(
                id: doc.documentID,
                userId: userId,
                userName: userName,
                startedAt: started.dateValue(),
                endedAt: ended.dateValue(),
                durationSeconds: duration,
                jobId: d["jobId"] as? String,
                jobName: d["jobName"] as? String,
                taskId: d["taskId"] as? String,
                taskName: d["taskName"] as? String,
                note: d["note"] as? String,
                weekStart: weekStart.dateValue()
            )
            logs.append(log)
        }
        return logs
    }
}
