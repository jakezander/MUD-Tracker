//
//  Untitled 4.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/29/25.
//
import SwiftUI
import FirebaseFirestore
import Combine

struct ManageJobsView: View {
    let currentUser: AppUser
    @State private var jobName = ""
    @State private var jobs: [Job] = []
    
    var body: some View {
        VStack {
            HStack {
                TextField("New job name", text: $jobName)
                    .textFieldStyle(.roundedBorder)
                Button("Add") { Task { await addJob() } }
                    .buttonStyle(.borderedProminent)
            }.padding()
            
            List(jobs) { job in
                HStack {
                    Text(job.name)
                    Spacer()
                    Menu(job.status.capitalized) {
                        Button("Active") { Task { await setStatus(job, "active") } }
                        Button("Paused") { Task { await setStatus(job, "paused") } }
                        Button("Completed") { Task { await setStatus(job, "completed") } }
                    }
                }
            }
        }
        .navigationTitle("Jobs")
        .task { await listenJobs() }
    }
    
    private func addJob() async {
        guard !jobName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        try? await FirestoreService.shared.createJob(name: jobName, createdBy: currentUser.id ?? "")
        jobName = ""
    }
    
    private func setStatus(_ job: Job, _ status: String) async {
        guard let id = job.id else { return }
        try? await FirestoreService.shared.updateJobStatus(jobId: id, status: status)
    }
    
    private func listenJobs() async {
        let q = FirestoreService.shared.jobsQuery()
        q.addSnapshotListener { snap, _ in
            guard let docs = snap?.documents else { return }
            self.jobs = docs.compactMap { try? $0.data(as: Job.self) }
        }
    }
}
