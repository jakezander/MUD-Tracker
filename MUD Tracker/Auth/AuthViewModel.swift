//
//  AuthViewModel.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/29/25.
//
import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import Combine

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var currentUser: AppUser?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let db = Firestore.firestore()
    private var verificationID: String?
    private var authHandle: AuthStateDidChangeListenerHandle?

    // OPTIONAL: hard-code your team’s admin phone numbers (E.164)
    private let adminWhitelist: Set<String> = [
        "+15551234567", // Jake
        // "+1xxxxxxxxxx"
    ]
    
    init() {
            // Fires on cold launch, foreground, and any sign-in/out transition
            authHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
                guard let self else { return }
                Task { await self.onAuthChange(user) }
            }
        }

        deinit {
            if let h = authHandle { Auth.auth().removeStateDidChangeListener(h) }
        }

        private func onAuthChange(_ user: FirebaseAuth.User?) async {
            if let user {
                // user is persisted; load their profile doc
                try? await loadCurrentUser(uid: user.uid)
            } else {
                currentUser = nil
            }
        }

    // Step 1: send code
    func startPhoneSignUp(displayName: String, phone: String, chosenRole: UserRole) async {
        isLoading = true; errorMessage = nil
        do {
            // If you prefer: override chosenRole when phone is whitelisted
            let role = adminWhitelist.contains(phone) ? .admin : chosenRole

            let result = try await PhoneAuthProvider.provider()
                .verifyPhoneNumber(phone, uiDelegate: nil)
            self.verificationID = result

            // Temporarily stash the metadata you’ll need after code verification
            pendingDisplayName = displayName
            pendingPhone = phone
            pendingRole = role
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // Step 2: confirm code
    func confirmCode(_ code: String) async {
        guard let verificationID else {
            errorMessage = "No verification ID."; return
        }
        isLoading = true; errorMessage = nil
        do {
            let credential = PhoneAuthProvider.provider().credential(withVerificationID: verificationID, verificationCode: code)
            let authResult = try await Auth.auth().signIn(with: credential)
            let uid = authResult.user.uid
            try await upsertUser(uid: uid)
            try await loadCurrentUser(uid: uid)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: - Private
    private var pendingDisplayName: String?
    private var pendingPhone: String?
    private var pendingRole: UserRole?

    private func upsertUser(uid: String) async throws {
        guard let name = pendingDisplayName, let phone = pendingPhone, let role = pendingRole else { return }
        let ref = db.collection("users").document(uid)
        let now = Timestamp(date: Date())
        let data: [String: Any] = [
            "displayName": name,
            "phone": phone,
            "role": role.rawValue,
            "createdAt": now,
            "updatedAt": now
        ]
        // If doc exists, just update fields (keeps it simple)
        try await ref.setData(data, merge: true)
    }

    func loadCurrentUser(uid: String? = nil) async throws {
        let uid = uid ?? Auth.auth().currentUser?.uid
        guard let uid else { return }
        let snap = try await db.collection("users").document(uid).getDocument()
        guard let data = snap.data(),
              let name = data["displayName"] as? String,
              let phone = data["phone"] as? String,
              let roleRaw = data["role"] as? String,
              let role = UserRole(rawValue: roleRaw)
        else { return }
        // createdAt/updatedAt optional read
        self.currentUser = AppUser(
            id: uid,
            displayName: name,
            phone: phone,
            role: role,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? Date(),
            updatedAt: (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
        )
    }

    func signOut() {
        try? Auth.auth().signOut()
        currentUser = nil
        verificationID = nil
        pendingDisplayName = nil
        pendingPhone = nil
        pendingRole = nil
        errorMessage = nil
    }
}
