//
//  TimerView.swift
//  MUD Tracker
//
//  Updated for Confirm Log flow (matches your Firestore + services)
//

import SwiftUI
import FirebaseAuth

struct TimerView: View {
    let currentUser: AppUser
    let selectedJob: Job?
    let selectedTask: TaskItem?
    // NEW: overrides coming from the picker (docIDs)
    let selectedJobId: String?
    let selectedTaskId: String?

    @Binding var note: String
    var onSaved: (() -> Void)? = nil

    @StateObject private var ticker = TimeTrackingService()
    @State private var isRunning = false
    @State private var startedAt: Date?
    @State private var elapsedSeconds: Int = 0

    @State private var showConfirmSheet = false
    @State private var draft: ConfirmDraft?

    @State private var logService = TimeLogService()
    @State private var saveError: String?

    var body: some View {
        VStack(spacing: 16) {
            Text(formattedTime(elapsedSeconds))
                .font(.system(size: 50, weight: .bold, design: .monospaced))
                .padding(.top, 12)

            HStack(spacing: 12) {
                Button(isRunning ? "Stop" : "Start") {
                    isRunning ? stopTimer() : startTimer()
                }
                .buttonStyle(.borderedProminent)

                Button("Reset") {
                    resetTimer()
                }
                .buttonStyle(.bordered)
                .disabled(isRunning)

                if !isRunning && elapsedSeconds > 0 {
                    Button("Done") {
                        prepareDraft()
                        showConfirmSheet = true
                    }
                    .buttonStyle(.bordered)
                }
            }

            if let saveError {
                Text(saveError).foregroundStyle(.red).font(.footnote)
            }
        }
        .padding(.vertical)
        .onReceive(ticker.$tickingSeconds) { secs in
            if isRunning { elapsedSeconds = secs }
        }
        .sheet(item: $draft) { draft in
            ConfirmLogSheet(
                draft: draft,
                onCancel: { self.draft = nil },          // dismiss by clearing the item
                onSave: { updated in
                    Task { await saveConfirmed(updated) }
                }
            )
            .presentationDetents([.medium, .large])
        }
    }

    // MARK: - Timer

    private func startTimer() {
        guard !isRunning else { return }
        startedAt = Date()
        ticker.startLocalTicker()
        isRunning = true
        elapsedSeconds = 0
    }

    private func stopTimer() {
        guard isRunning else { return }
        ticker.stopLocalTicker()
        isRunning = false
    }

    private func resetTimer() {
        ticker.stopLocalTicker()
        isRunning = false
        startedAt = nil
        elapsedSeconds = 0
    }

    private func formattedTime(_ secs: Int) -> String {
        let h = secs / 3600, m = (secs % 3600) / 60, s = secs % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }

    // MARK: - Confirm + Save

    private func prepareDraft() {
        guard let start = startedAt else { return }
        let end = Date()
        let duration = max(0, Int(end.timeIntervalSince(start)))
        draft = ConfirmDraft(
            startedAt: start,
            endedAt: end,
            durationSeconds: duration,
            jobId: selectedJobId,                 // ← explicit IDs from the picker
            jobName: selectedJob?.displayName,
            taskId: selectedTaskId,
            taskName: selectedTask?.displayName,
            note: note.isEmpty ? nil : note
        )
    }

    private func saveConfirmed(_ d: ConfirmDraft) async {
        do {
            try await logService.writeTimeLog(
                user: currentUser,
                startedAt: d.startedAt,
                endedAt: d.endedAt,
                note: d.note,
                jobId: d.jobId,
                jobName: d.jobName,
                taskId: d.taskId,
                taskName: d.taskName
            )
            resetTimer()
            note = ""
            showConfirmSheet = false
            onSaved?()
        } catch {
            saveError = "Failed to save: \(error.localizedDescription)"
        }
    }
}

// MARK: - Confirm Types

private struct ConfirmDraft: Identifiable {
    let id = UUID()
    var startedAt: Date
    var endedAt: Date
    var durationSeconds: Int
    var jobId: String?
    var jobName: String?
    var taskId: String?
    var taskName: String?
    var note: String?

    var durationHMS: String {
        let h = durationSeconds / 3600, m = (durationSeconds % 3600) / 60, s = durationSeconds % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }
}

private struct ConfirmLogSheet: View {
    @State var draft: ConfirmDraft
    let onCancel: () -> Void
    let onSave: (ConfirmDraft) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Summary") {
                    row("Job", draft.jobName ?? "—")
                    row("Task", draft.taskName ?? "—")
                    row("Duration", draft.durationHMS)
                    row("Started", fmt(draft.startedAt))
                    row("Ended", fmt(draft.endedAt))
                }
                Section("Note") {
                    TextField("Optional note…", text: Binding(
                        get: { draft.note ?? "" },
                        set: { draft.note = $0.isEmpty ? nil : $0 }
                    ), axis: .vertical).lineLimit(1...4)
                }
            }
            .navigationTitle("Confirm Log")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: onCancel) }
                ToolbarItem(placement: .confirmationAction) { Button("Save Log") { onSave(draft) } }
            }
        }
    }

    private func row(_ k: String, _ v: String) -> some View {
        HStack { Text(k).foregroundStyle(.secondary); Spacer(); Text(v).multilineTextAlignment(.trailing) }
    }
    private func fmt(_ d: Date) -> String {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .short; return f.string(from: d)
    }
}
