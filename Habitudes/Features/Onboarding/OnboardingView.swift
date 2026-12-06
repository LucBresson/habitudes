import SwiftUI

struct OnboardingView: View {
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page = 0
    @State private var ringShown = false
    @State private var requesting = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TabView(selection: $page) {
                    pageTenir.tag(0)
                    pageReperes.tag(1)
                    pageRappel.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(reduceMotion ? nil : .spring(duration: 0.35, bounce: 0.15), value: page)

                footer
            }
            .background(Color.surface)
            .navigationTitle("Habitudes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if page < 2 {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Passer") { onFinish() }
                    }
                }
            }
        }
    }

    private var pageTenir: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ZStack {
                    ProgressRing(
                        progress: ringShown ? 0.72 : 0,
                        tint: HabitColor.sauge.color,
                        lineWidth: 12,
                        animated: true
                    )
                    Image(systemName: "checkmark")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(HabitColor.sauge.color)
                        .opacity(ringShown ? 1 : 0)
                }
                .frame(width: 132, height: 132)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
                .onAppear { ringShown = true }
                .accessibilityHidden(true)

                Text("Tenir, sans se juger.")
                    .font(.system(.largeTitle, design: .serif))
                    .foregroundStyle(.primary)

                Text("Choisissez peu d’habitudes. Validez-les d’une pression. Le calendrier sert à voir si ça tient, pas à vous noter.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 28)
            .padding(.top, 8)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var pageReperes: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text("Trois repères.")
                    .font(.system(.largeTitle, design: .serif))

                VStack(spacing: 0) {
                    repere(
                        symbol: "hand.tap",
                        title: "Valider",
                        text: "Une pression sur le cercle. Une autre retire la dernière, si vous vous êtes trompé."
                    )
                    Divider().padding(.leading, 56)
                    repere(
                        symbol: "calendar.badge.checkmark",
                        title: "La série",
                        text: "Les jours consécutifs. Aujourd’hui ne la casse pas tant qu’il n’est pas fini."
                    )
                    Divider().padding(.leading, 56)
                    repere(
                        symbol: "square.grid.3x3.fill",
                        title: "Le calendrier",
                        text: "Chaque case est un jour. Un trou n’efface pas le mois."
                    )
                }
                .background(Color.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .padding(.horizontal, 28)
            .padding(.top, 12)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var pageRappel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Image(systemName: "bell")
                    .font(.system(size: 40, weight: .regular))
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)
                    .padding(.top, 28)

                Text("Un rappel discret.")
                    .font(.system(.largeTitle, design: .serif))

                Text("À l’heure que vous choisissez, pour les habitudes qui en ont besoin. Vous pouvez refuser, et l’activer plus tard sur une habitude précise.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 28)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func repere(symbol: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 28, height: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body.weight(.semibold))
                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        VStack(spacing: 16) {
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(index == page ? Color.primary : Color.primary.opacity(0.18))
                        .frame(width: index == page ? 18 : 6, height: 6)
                }
            }
            .animation(reduceMotion ? nil : .spring(duration: 0.3, bounce: 0.2), value: page)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Étape \(page + 1) sur 3")

            if page < 2 {
                Button {
                    page += 1
                } label: {
                    Text("Continuer")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            } else {
                Button {
                    requesting = true
                    Task {
                        _ = await ReminderScheduler.requestPermission()
                        requesting = false
                        onFinish()
                    }
                } label: {
                    Text(requesting ? "Un instant…" : "Autoriser les rappels")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(requesting)

                Button("Plus tard", action: onFinish)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
        .background(Color.surface)
    }
}

#Preview("Introduction") {
    OnboardingView {}
        .environment(\.locale, Locale(identifier: "fr_FR"))
}
