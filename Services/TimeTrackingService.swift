//
//  TimeTrackingService 2.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/29/25.
//
import Foundation
import FirebaseFirestore
import Combine

final class TimeTrackingService: ObservableObject {
    @Published var tickingSeconds: Int = 0
    private var timer: Timer?
    
    func startLocalTicker() {
        timer?.invalidate()
        tickingSeconds = 0
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.tickingSeconds += 1
        }
    }
    
    func stopLocalTicker() {
        timer?.invalidate()
        timer = nil
        tickingSeconds = 0
    }
}
