//
//  OnboardingView.swift
//  mitgliederverwaltung
//

import SwiftUI

struct OnboardingView: View {
    @Environment(LocalizationManager.self) private var localizationManager
    @State private var authService = AuthService.shared

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var isLoading = false
    @State private var showError = false
    @State private var errorMessage = ""

    private var isFormValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                // Header
                VStack(spacing: 16) {
                    Image(systemName: "person.crop.circle.badge.checkmark")
                        .font(.system(size: 80))
                        .foregroundStyle(.blue)

                    Text(String.localized("onboarding.welcome"))
                        .font(.title)
                        .fontWeight(.bold)

                    Text(String.localized("onboarding.subtitle"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)

                // Form
                VStack(spacing: 20) {
                    TextField(String.localized("coach.firstName"), text: $firstName)
                        .textContentType(.givenName)
                        .font(.body)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)

                    TextField(String.localized("coach.lastName"), text: $lastName)
                        .textContentType(.familyName)
                        .font(.body)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(10)

                    Button(action: completeOnboarding) {
                        if isLoading {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        } else {
                            Text(String.localized("save"))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(!isFormValid || isLoading)
                }
                .padding(.horizontal, 32)

                Spacer()

                // Email info
                if let email = authService.currentCoach?.email {
                    Text(String.localized("onboarding.loggedInAs %@", email))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 16)
                }
            }
            .navigationBarHidden(true)
            .contentShape(Rectangle())
            .onTapGesture {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            }
            .alert(String.localized("error"), isPresented: $showError) {
                Button(String.localized("ok"), role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }

    private func completeOnboarding() {
        isLoading = true

        Task {
            do {
                try await authService.completeOnboarding(
                    firstName: firstName.trimmingCharacters(in: .whitespaces),
                    lastName: lastName.trimmingCharacters(in: .whitespaces)
                )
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
    OnboardingView()
        .environment(LocalizationManager.shared)
}
