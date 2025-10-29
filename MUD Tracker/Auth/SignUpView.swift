//
//  SignUpView.swift
//  MUD Tracker
//
//  Created by Jake From State Farm on 10/29/25.
//
import SwiftUI
import FirebaseAuth

struct SignUpView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @State private var displayName = ""
    @State private var phone = ""
    @State private var role: UserRole = .employee
    @State private var stage: Stage = .enterInfo
    @State private var code = ""

    enum Stage { case enterInfo, confirmCode }

    var body: some View {
        VStack(spacing: 16) {
            if stage == .enterInfo {
                TextField("Full name", text: $displayName)
                    .textContentType(.name)
                    .textFieldStyle(.roundedBorder)

                TextField("Phone (+1…)", text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .textFieldStyle(.roundedBorder)

                Picker("Role", selection: $role) {
                    ForEach(UserRole.allCases) { r in
                        Text(r.rawValue.capitalized).tag(r)
                    }
                }
                .pickerStyle(.segmented)

                Button {
                    Task {
                        await authVM.startPhoneSignUp(displayName: displayName, phone: normalized(phone), chosenRole: role)
                        if authVM.errorMessage == nil { stage = .confirmCode }
                    }
                } label: {
                    Text(authVM.isLoading ? "Sending…" : "Send Code")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(displayName.isEmpty || phone.isEmpty || authVM.isLoading)
            } else {
                TextField("6-digit code", text: $code)
                    .keyboardType(.numberPad)
                    .textFieldStyle(.roundedBorder)

                Button {
                    Task { await authVM.confirmCode(code) }
                } label: {
                    Text(authVM.isLoading ? "Verifying…" : "Verify & Continue")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(code.count < 6 || authVM.isLoading)
            }

            if let err = authVM.errorMessage {
                Text(err).foregroundColor(.red).font(.footnote)
            }
        }
        .padding()
    }

    private func normalized(_ raw: String) -> String {
        // Remove spaces, parentheses, and dashes
        var cleaned = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "[^0-9+]", with: "", options: .regularExpression)
        
        // If it already starts with +1, we're good
        if cleaned.hasPrefix("+1") {
            return cleaned
        }

        // If it starts with just + (but not +1), leave it alone
        if cleaned.hasPrefix("+") {
            return cleaned
        }

        // Otherwise, assume US number and prepend +1
        if !cleaned.isEmpty {
            cleaned = "+1" + cleaned
        }

        return cleaned
    }
}

