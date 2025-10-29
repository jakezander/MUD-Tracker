import SwiftUI
import FirebaseAuth
import FirebaseFirestore

// AppUser is assumed to be defined in your project already.

struct EmployeeHomeView: View {
    let currentUser: AppUser

    @State private var showingSelect = false
    @State private var selectedJob: Job?
    @State private var selectedTask: TaskItem?
    @State private var note = ""

    @State private var logs: [TimeLog] = []
    private let logService = TimeLogService()   // plain service (no ObservableObject)

    @State private var selectedLog: TimeLog?
    @State private var jobs: [Job] = []         // TODO: load from your store/Firestore
    @State private var tasks: [TaskItem] = []   // TODO: load from your store/Firestore
    @State private var selectedJobId: String? = nil
    @State private var selectedTaskId: String? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { UIApplication.shared.endEditing(true) }

                VStack(spacing: 16) {
                    // Job/Task picker card
                    Button { showingSelect = true } label: {
                        VStack(alignment: .leading) {
                            Text(selectedTask?.name ?? selectedJob?.name ?? "Miscellaneous")
                                .font(.title3).bold()
                            Text("Tap to choose job/task or use Misc")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(.thinMaterial)
                        .cornerRadius(12)
                    }

                    // Optional note
                    TextField("Optional note (e.g. what you did)", text: $note, axis: .vertical)
                        .lineLimit(1...4)
                        .padding()
                        .background(.ultraThinMaterial)
                        .cornerRadius(12)

                    // Timer
                    TimerView(
                        currentUser: currentUser,
                        selectedJob: selectedJob,
                        selectedTask: selectedTask,
                        selectedJobId: selectedJobId,         // ← NEW
                        selectedTaskId: selectedTaskId,
                        note: $note,
                        onSaved: { refreshLogs() }
                    )

                    // My Logs
                    List {
                        Section("My Logs") {
                            ForEach(logs) { log in
                                LogRow(log: log)
                                    .contentShape(Rectangle())
                                    .onTapGesture { selectedLog = log }
                            }
                            if logs.isEmpty {
                                Text("No logs yet")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .refreshable { refreshLogs() }   // pull-to-refresh

                    // Sign out
                    Button("Sign Out") { try? Auth.auth().signOut() }
                        .tint(.red)
                }
                .padding()
            }
            .navigationTitle("Time Tracker")
        }
        // Attach view modifiers to the outer container
        .onAppear { refreshLogs() }
        .sheet(item: $selectedLog) { log in
            LogDetailView(log: log)
        }
        .sheet(isPresented: $showingSelect) {
            SelectJobTaskSheet(
                selectedJob: $selectedJob,
                selectedTask: $selectedTask,
                selectedJobId: $selectedJobId,     // ← NEW
                selectedTaskId: $selectedTaskId,
                currentUserId: currentUser.id
            )
            .presentationDetents([.medium, .large])
        }
    }

    // MARK: - Helpers
    private func refreshLogs() {
        Task {
            guard let uid = Auth.auth().currentUser?.uid else { return }
            do {
                logs = try await logService.fetchLogs(for: uid)
            } catch {
                print("🔥 Failed to fetch logs:", error)
            }
        }
    }
}

// MARK: - Row & Detail subviews
private struct LogRow: View {
    let log: TimeLog
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(log.taskName ?? log.jobName ?? "Miscellaneous")
                .font(.headline)
            Text("\(log.dayKey) • \(log.durationHMM)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }
}

private struct LogDetailView: View {
    let log: TimeLog
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(log.taskName ?? log.jobName ?? "Miscellaneous")
                .font(.title2).bold()
            Text("Started: \(log.startedAt.formatted())")
            Text("Ended: \(log.endedAt.formatted())")
            Text("Duration: \(log.durationHMM)")
            if let n = log.note { Text("Note: \(n)") }
            Spacer()
        }
        .padding()
        .presentationDetents([.medium, .large])
    }
}
