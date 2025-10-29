//
//  SelectJobTaskSheet.swift
//  MUD Tracker
//

import SwiftUI
import FirebaseFirestore   // for Query, ListenerRegistration, Timestamp

// We carry Firestore doc IDs alongside minimal row data.
// (No reliance on @DocumentID and no mutation of your Job/TaskItem models.)
private struct JobRow: Identifiable {
    let id: String          // Firestore documentID
    let name: String
    let status: String
    let createdBy: String
    let createdAt: Date?
}

private struct TaskRow: Identifiable {
    let id: String          // Firestore documentID
    let jobId: String
    let name: String
    let assignedTo: [String]
    let createdAt: Date?
}

struct SelectJobTaskSheet: View {
    // Selections passed in/out from EmployeeHomeView
    @Binding var selectedJob: Job?
    @Binding var selectedTask: TaskItem?
    @Binding var selectedJobId: String?
    @Binding var selectedTaskId: String?
    let currentUserId: String
    
    // Live data + listeners
    @State private var jobs: [JobRow] = []
    @State private var tasks: [TaskRow] = []
    @State private var jobsListener: ListenerRegistration?
    @State private var tasksListener: ListenerRegistration?
    @State private var loadError: String?
    
    // UX states to avoid stale/flashy UI
    @State private var firstJobsLoaded = false
    @State private var firstTasksLoaded = false
    
    private let fs = FirestoreService.shared
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                // MARK: Job section
                Section("Job") {
                    if jobs.isEmpty {
                        Text("No jobs yet").foregroundStyle(.secondary)
                    } else {
                        ForEach(jobs) { row in
                            HStack {
                                Text(row.name)
                                Spacer()
                                if row.id == selectedJobId {
                                    Image(systemName: "checkmark")
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                guard selectedJobId != row.id else { return }
                                selectedJobId = row.id
                                // Build a lightweight Job model for the parent
                                selectedJob = Job(
                                    name: row.name,
                                    status: row.status,
                                    createdBy: row.createdBy,
                                    createdAt: row.createdAt ?? Date()
                                )
                                // Reset task selection when job changes
                                selectedTaskId = nil
                                selectedTask = nil
                                tasks = []
                                firstTasksLoaded = false
                                startTasksListener(for: row.id)
                            }
                        }
                    }
                }
                
                // MARK: Task section
                Section("Task") {
                    if selectedJobId == nil {
                        Text("Pick a job first").foregroundStyle(.secondary)
                    } else if tasks.isEmpty{
                        Text("No tasks for this job").foregroundStyle(.secondary)
                    } else {
                        ForEach(tasks) { row in
                            HStack {
                                Text(row.name)
                                Spacer()
                                if row.id == selectedTaskId {
                                    Image(systemName: "checkmark")
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedTaskId = row.id
                                selectedTask = TaskItem(
                                    jobId: row.jobId,
                                    name: row.name,
                                    assignedTo: row.assignedTo,
                                    createdAt: row.createdAt ?? Date()
                                )
                            }
                        }
                    }
                }
                
                if let loadError {
                    Section { Text(loadError).foregroundStyle(.red).font(.footnote) }
                }
            }
            .navigationTitle("Select Job & Task")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.disabled(selectedJobId == nil)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear { startJobsListener() }
            .onDisappear { stopListeners() }
        }
    }
    
    // MARK: - Listeners
    
    private func startJobsListener() {
            jobsListener?.remove()
            firstJobsLoaded = false

            jobsListener = fs.jobsQuery()
                .addSnapshotListener { snap, err in
                    if let err {
                        loadError = "Jobs error: \(err.localizedDescription)"
                        return
                    }
                    guard let snap else {
                        jobs = []
                        firstJobsLoaded = true
                        return
                    }

                    // Valid snapshot → clear error and mark loaded
                    loadError = nil
                    firstJobsLoaded = true

                    jobs = snap.documents.map { doc in
                        let d = doc.data()
                        return JobRow(
                            id: doc.documentID,
                            name: (d["name"] as? String) ?? "Untitled",
                            status: (d["status"] as? String) ?? "active",
                            createdBy: (d["createdBy"] as? String) ?? "",
                            createdAt: (d["createdAt"] as? Timestamp)?.dateValue()
                        )
                    }

                    // Keep tasks in sync with selection, or auto-select first job
                    if let current = selectedJobId, !current.isEmpty {
                        startTasksListener(for: current)
                    } else if let firstId = jobs.first?.id {
                        selectedJobId = firstId
                        // build a minimal Job for parent (optional)
                        let first = jobs[0]
                        selectedJob = Job(
                            name: first.name,
                            status: first.status,
                            createdBy: first.createdBy,
                            createdAt: first.createdAt ?? Date()
                        )
                        tasks = []
                        firstTasksLoaded = false
                        startTasksListener(for: firstId)
                    } else {
                        // no jobs at all → ensure tasks area is reset
                        tasks = []
                        firstTasksLoaded = true
                        selectedJob = nil
                        selectedJobId = nil
                        selectedTask = nil
                        selectedTaskId = nil
                    }
                }
        }


    private func startTasksListener(for jobId: String) {
            guard !jobId.isEmpty else { return }
            tasksListener?.remove()
            tasks = []
            firstTasksLoaded = false

            tasksListener = fs.tasksForJob(jobId: jobId)
                .addSnapshotListener { snap, err in
                    if let err {
                        loadError = "Tasks error: \(err.localizedDescription)"
                        return
                    }
                    guard let snap else {
                        tasks = []
                        firstTasksLoaded = true
                        return
                    }

                    // Valid snapshot → clear error and mark loaded
                    loadError = nil
                    firstTasksLoaded = true

                    tasks = snap.documents.map { doc in
                        let d = doc.data()
                        return TaskRow(
                            id: doc.documentID,
                            jobId: (d["jobId"] as? String) ?? jobId,
                            name: (d["name"] as? String) ?? "Untitled",
                            assignedTo: (d["assignedTo"] as? [String]) ?? [],
                            createdAt: (d["createdAt"] as? Timestamp)?.dateValue()
                        )
                    }

                    // Ensure selection is valid for the current job
                    if tasks.isEmpty {
                        selectedTaskId = nil
                        selectedTask = nil
                    } else if let sel = selectedTaskId, !tasks.contains(where: { $0.id == sel }) {
                        selectedTaskId = nil
                        selectedTask = nil
                    }
                }
        }

        private func stopListeners() {
            jobsListener?.remove(); jobsListener = nil
            tasksListener?.remove(); tasksListener = nil
        }
    }
