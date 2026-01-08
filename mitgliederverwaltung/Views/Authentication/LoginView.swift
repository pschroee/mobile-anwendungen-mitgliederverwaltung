//
//  LoginView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct LoginView: View {
    @Environment(LocalizationManager.self) private var localizationManager

    @State private var email = ""
    @State private var password = ""
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                // Logo / Header
                VStack(spacing: 16) {
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(.blue)

                    Text(String.localized("auth.welcome"))
                        .font(.title)
                        .fontWeight(.bold)

                    Text(String.localized("auth.subtitle"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)

                // Login Form
                VStack(spacing: 20) {
                    TextField(String.localized("auth.email"), text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .font(.body)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)

                    SecureField(String.localized("auth.password"), text: $password)
                        .textContentType(.password)
                        .font(.body)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)

                    Button(action: performLogin) {
                        if isLoading {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        } else {
                            Text(String.localized("auth.login"))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(email.isEmpty || password.isEmpty || isLoading)
                }
                .padding(.horizontal, 32)

                Spacer()

                // Hint für Test-Credentials (nur für Entwicklung)
                #if DEBUG
                VStack(spacing: 4) {
                    Text("Debug: Nutze Firebase Auth Credentials")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, 16)
                #endif
            }
            .navigationBarHidden(true)
            .contentShape(Rectangle())
            .onTapGesture {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
            .alert(String.localized("auth.error.title"), isPresented: $showError) {
                Button(String.localized("ok"), role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func performLogin() {
        isLoading = true

        Task {
            do {
                try await AuthService.shared.login(email: email, password: password)

                // Fetch coach data and set coachId
                if let coach = try await FirebaseService.shared.getCoach(byEmail: email) {
                    await MainActor.run {
                        AuthService.shared.currentCoachId = coach.id
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }

            await MainActor.run {
                isLoading = false
            }
        }
    }
}

#Preview {
    LoginView()
        .environment(LocalizationManager.shared)
}
