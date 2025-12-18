//
//  LoginView.swift
//  mitgliederverwaltung
//

import SwiftUI
import SwiftData

struct LoginView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(LocalizationManager.self) private var localizationManager

    @State private var email = ""
    @State private var password = ""
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var isLoading = false

    var onLoginSuccess: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                // Logo / Header
                VStack(spacing: 16) {
                    Image(systemName: "figure.pool.swim")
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
                VStack(spacing: 16) {
                    TextField(String.localized("auth.email"), text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .textFieldStyle(.roundedBorder)

                    SecureField(String.localized("auth.password"), text: $password)
                        .textContentType(.password)
                        .textFieldStyle(.roundedBorder)

                    Button(action: performLogin) {
                        if isLoading {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Text(String.localized("auth.login"))
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(email.isEmpty || password.isEmpty || isLoading)
                }
                .padding(.horizontal, 32)

                Spacer()

                // Hint für Test-Credentials (nur für Entwicklung)
                #if DEBUG
                VStack(spacing: 4) {
                    Text("Debug: test@test.de / test")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.bottom, 16)
                #endif
            }
            .navigationBarHidden(true)
            .alert(String.localized("auth.error.title"), isPresented: $showError) {
                Button(String.localized("ok"), role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func performLogin() {
        isLoading = true

        do {
            _ = try AuthenticationService.shared.login(
                email: email,
                password: password,
                modelContext: modelContext
            )
            onLoginSuccess()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }

        isLoading = false
    }
}

#Preview {
    LoginView(onLoginSuccess: {})
        .environment(LocalizationManager.shared)
        .modelContainer(for: Coach.self, inMemory: true)
}
