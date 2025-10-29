import SwiftUI
import FirebaseFirestore
import Combine

struct AssignEmployeesView: View {
    @State private var users: [AppUser] = []
    @State private var jobs: [Job] = []
    @State private var selectedJob: Job?
    @State private var tasks: [TaskItem] = []
    @State private var selectedTask: TaskItem?
    
    var body: some View {
        VStack(spacing: 12) {
            Picker("Job", selection: $selectedJob) {
                ForEach(jobs) { job in Text(job.name).tag(Optional(job)) }
            }.pickerStyle(.menu)
            
            Picker("Task", selection: $selectedTask) {
                ForEach(tasks) { task in Text(task.name).tag(Optional(task)) }
            }.pickerStyle(.menu)
            
            List(users) { user in
                HStack {
                    Text(user.displayName ?? user.phone)
                    Spacer()
                    let assigned = selectedTask?.assignedTo.contains(user.id ?? "") == true
                    Button(assigned ? "Remove" : "Add") {
                        Task { await toggleAssign(user) }
                    }
                }
            }
        }
        .padding()
        .navigationTitle("Assign Employees")
        .task { await loadData() }
        .onChange(of: selectedJob) { _, _ in Task { await listenTasks() } }
    }
    
    private func loadData() async {
        // Users
        Firestore.firestore().collection("users").addSnapshotListener { snap, _ in
            self.users = snap?.documents.compactMap { try? $0.data(as: AppUser.self) } ?? []
        }
        // Jobs
        await listenJobs()
    }
    
    private func listenJobs() async {
        let q = FirestoreService.shared.jobsQuery()
        q.addSnapshotListener { snap, _ in
            self.jobs = snap?.documents.compactMap { try? $0.data(as: Job.self) } ?? []
            if selectedJob == nil { selectedJob = jobs.first }
        }
    }
    
    private func listenTasks() async {
        guard let jobId = selectedJob?.id else { return }
        let q = FirestoreService.shared.tasksForJob(jobId: jobId)
        q.addSnapshotListener { snap, _ in
            self.tasks = snap?.documents.compactMap { try? $0.data(as: TaskItem.self) } ?? []
            if selectedTask == nil { selectedTask = tasks.first }
        }
    }
    
    private func toggleAssign(_ user: AppUser) async {
        guard let taskId = selectedTask?.id else { return }
        let uid = user.id

        let ref = Firestore.firestore().collection("tasks").document(taskId)
        let assigned = selectedTask?.assignedTo.contains(uid) == true

        do {
            try await ref.updateData([
                "assignedTo": assigned
                    ? FieldValue.arrayRemove([uid])
                    : FieldValue.arrayUnion([uid])
            ])
        } catch {
            print(error)
        }
    }
}
