//
//  TimeSheetView.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/30/25.
//
import SwiftUI

struct TimesheetView: View {
    let currentUser: AppUser
    @StateObject private var vm = TimesheetViewModel()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Timesheet")
                    .font(.title3).bold()
                Spacer()
                if vm.isLoading { ProgressView() }
            }
            .padding(.horizontal)

            if let error = vm.errorMessage {
                Text(error)
                    .foregroundStyle(.red)
                    .font(.footnote)
                    .padding(.horizontal)
            }

            if vm.logsByWeek.isEmpty && !vm.isLoading {
                ContentUnavailableView("No time logs yet", systemImage: "clock.badge.questionmark")
            } else {
                ScrollView {
                    LazyVStack(spacing: 14, pinnedViews: [.sectionHeaders]) {
                        ForEach(vm.logsByWeek, id: \.weekStart) { week in
                            Section {
                                ForEach(vm.daysMap(for: week.logs), id: \.day) { day in
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(day.day)
                                            .font(.headline)
                                            .padding(.top, 4)
                                        ForEach(day.items) { log in
                                            TimesheetRow(log: log)
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            } header: {
                                HStack {
                                    Text(weekLabel(for: week.weekStart))
                                        .font(.subheadline).bold()
                                    Spacer()
                                    let total = week.logs.reduce(0) { $0 + $1.durationSeconds }
                                    Text(totalSecondsToHMM(total))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal)
                                .padding(.vertical, 6)
                                .background(.ultraThinMaterial)
                            }
                        }
                    }
                }
            }
        }
        .task { await vm.load() }
    }

    private func weekLabel(for start: Date) -> String {
        let end = Calendar.current.date(byAdding: .day, value: 6, to: start)!
        let f = DateFormatter(); f.dateFormat = "MMM d"
        return "\(f.string(from: start)) – \(f.string(from: end))"
    }

    private func totalSecondsToHMM(_ s: Int) -> String {
        let h = s / 3600
        let m = (s % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }
}

// MARK: - Row
private struct TimesheetRow: View {
    let log: TimeLog
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: log.isMisc ? "tray" : "briefcase")
                .font(.title3)
                .foregroundColor(.accentColor)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(log.userName) • \(titleFor(log))")
                    .font(.subheadline).bold()
                Text("\(log.durationHMM) • \(timeWindow(log))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if let note = log.note, !note.isEmpty {
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .italic()
                }
            }
            Spacer()
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 10)
        .background(.gray.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func titleFor(_ log: TimeLog) -> String {
        if log.isMisc { return "Miscellaneous" }
        if let j = log.jobName, let t = log.taskName { return "\(j) — \(t)" }
        if let j = log.jobName { return j }
        if let t = log.taskName { return t }
        return "Miscellaneous"
    }

    private func timeWindow(_ log: TimeLog) -> String {
        let f = DateFormatter(); f.dateFormat = "h:mm a"
        return "\(f.string(from: log.startedAt))–\(f.string(from: log.endedAt))"
    }
}

