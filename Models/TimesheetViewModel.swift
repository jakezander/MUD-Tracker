//
//  TimesheetViewModel.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/30/25.
//
import Foundation
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
final class TimesheetViewModel: ObservableObject {
    @Published var logsByWeek: [(weekStart: Date, logs: [TimeLog])] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let db = Firestore.firestore()
    private let calendar = Calendar.current

    func load(weeksBack: Int = 6, forUserId userId: String? = nil) async {
        isLoading = true; errorMessage = nil
        defer { isLoading = false }

        guard let authedId = Auth.auth().currentUser?.uid else {
            errorMessage = "Not signed in."
            return
        }
        let targetUserId = userId ?? authedId

        let now = Date()
        let oldest = calendar.date(byAdding: .weekOfYear, value: -weeksBack, to: now)!
        let oldestWeekStart = weekStart(for: oldest)

        do {
            let snap = try await db
                .collection("users").document(targetUserId)
                .collection("timelogs")
                .whereField("weekStart", isGreaterThanOrEqualTo: Timestamp(date: oldestWeekStart))
                .order(by: "weekStart", descending: true)
                .order(by: "startedAt", descending: true)
                .getDocuments()

            let logs = snap.documents.compactMap { TimeLog(doc: $0) }

            let grouped = Dictionary(grouping: logs) { $0.weekStart }
                .map { (weekStart: $0.key, logs: $0.value.sorted { $0.startedAt > $1.startedAt }) }
                .sorted { $0.weekStart > $1.weekStart }

            self.logsByWeek = grouped
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func daysMap(for logs: [TimeLog]) -> [(day: String, items: [TimeLog])] {
        let byDay = Dictionary(grouping: logs) { $0.dayKey }
            .map { (day: $0.key, items: $0.value.sorted { $0.startedAt > $1.startedAt }) }
            .sorted { $0.day > $1.day }
        return byDay
    }
}

