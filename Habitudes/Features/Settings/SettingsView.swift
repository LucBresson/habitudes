import SwiftUI
import UIKit
import UserNotifications

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage("onboarding.done") private var onboardingDone = true

    @State private var authorization: UNAuthorizationStatus = .notDetermined

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("État", value: authorizationLabel)
                    if authorization == .denied {
                        Button("Ouvrir Réglages") { openSystemSettings() }
                    }
                } header: {
                    Text("Rappels")
                } footer: {
                    Text("Le rappel se règle sur chaque habitude, à l’heure choisie.")
                }

                Section {
                    Text("Tout reste sur cet iPhone. Il n’y a pas de compte.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Données")
                }

                Section {
                    Button("Revoir l’introduction") {
                        onboardingDone = false
                        dismiss()
                    }
                    LabeledContent("Version", value: version)
                } header: {
                    Text("Application")
                } footer: {
                    Text("Antoine Chaffort")
                }
            }
            .navigationTitle("Réglages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fermer") { dismiss() }
                }
            }
            .task {
                authorization = await ReminderScheduler.status()
            }
        }
        .presentationDragIndicator(.visible)
    }

    private var authorizationLabel: String {
        switch authorization {
        case .authorized, .provisional, .ephemeral:
            "Autorisés"
        case .denied:
            "Refusés"
        case .notDetermined:
            "Pas encore demandés"
        @unknown default:
            "Inconnu"
        }
    }

    private var version: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(short) (\(build))"
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

#Preview("Réglages") {
    SettingsView()
        .environment(\.locale, Locale(identifier: "fr_FR"))
}
