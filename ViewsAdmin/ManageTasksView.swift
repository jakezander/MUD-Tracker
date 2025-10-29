import SwiftUI
import FirebaseFirestore
import Combine

struct ManageTasksView: View {
    @State private var jobs: [Job] = []
    @State private var selectedJob: Job?
    @State private var taskName = ""
    @State private var tasks: [TaskItem] = []
    
    var body: some View {
        VStack(spacing: 12) {
            Picker("Job", selection: $selectedJob) {
                ForEach(jobs) { job in Text(job.name).tag(Optional(job)) }
            }.pickerStyle(.menu)
            
            HStack {
                TextField("New task name", text: $taskName).textFieldStyle(.roundedBorder)
                Button("Add") { Task { await addTask() } }.buttonStyle(.borderedProminent)
            }
            
            List(tasks) { task in
                VStack(alignment: .leading) {
                    Text(task.name).font(.headline)
                    Text("Assigned: \(task.assignedTo.count) employees").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .navigationTitle("Tasks")
        .task { await listenJobs() }
        .onChange(of: selectedJob) { _, _ in Task { await listenTasks() } }
    }
    
    private func listenJobs() async {
        let q = FirestoreService.shared.jobsQuery()
        q.addSnapshotListener { snap, _ in
            guard let docs = snap?.documents else { return }
            self.jobs = docs.compactMap { try? $0.data(as: Job.self) }
            if selectedJob == nil { selectedJob = jobs.first }
        }
    }
    
    private func listenTasks() async {
        guard let jobId = selectedJob?.id else { return }
        let q = FirestoreService.shared.tasksForJob(jobId: jobId)
        q.addSnapshotListener { snap, _ in
            guard let docs = snap?.documents else { return }
            self.tasks = docs.compactMap { try? $0.data(as: TaskItem.self) }
        }
    }
    
    private func addTask() async {
        guard let jobId = selectedJob?.id, !taskName.isEmpty else { return }
        try? await FirestoreService.shared.createTask(jobId: jobId, name: taskName, assignedTo: [])
        taskName = ""
    }
}
