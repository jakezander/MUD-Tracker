//
//  TimeLog.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/30/25.
//
import Foundation
import FirebaseFirestore

struct TimeLog: Identifiable, Hashable {
    let id: String?
    let userId: String
    let userName: String
    let startedAt: Date
    let endedAt: Date
    let durationSeconds: Int

    let jobId: String?
    let jobName: String?
    let taskId: String?
    let taskName: String?
    let note: String?
    let weekStart: Date

    var isMisc: Bool { jobId == nil && taskId == nil }
}

// MARK: - Helpers
extension TimeLog {
    var dayKey: String {
        let f = DateFormatter()
        f.dateFormat = "EEE, MMM d"
        return f.string(from: startedAt)
    }
    var durationHMM: String {
        let h = durationSeconds / 3600
        let m = (durationSeconds % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }
}

// MARK: - Manual Firestore decoding
extension TimeLog {
    init?(doc: QueryDocumentSnapshot) {
        let d = doc.data()
        guard
            let userId = d["userId"] as? String,
            let userName = d["userName"] as? String,
            let startedTS = d["startedAt"] as? Timestamp,
            let endedTS = d["endedAt"] as? Timestamp,
            let duration = d["durationSeconds"] as? Int,
            let weekStartTS = d["weekStart"] as? Timestamp
        else { return nil }

        self.id = doc.documentID
        self.userId = userId
        self.userName = userName
        self.startedAt = startedTS.dateValue()
        self.endedAt = endedTS.dateValue()
        self.durationSeconds = duration
        self.jobId = d["jobId"] as? String
        self.jobName = d["jobName"] as? String
        self.taskId = d["taskId"] as? String
        self.taskName = d["taskName"] as? String
        self.note = d["note"] as? String
        self.weekStart = weekStartTS.dateValue()
    }
}

// MARK: - Week calculation
func weekStart(for date: Date, calendar: Calendar = .current) -> Date {
    var cal = calendar
    cal.firstWeekday = 2 // Monday
    let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
    return cal.date(from: comps)!
}
