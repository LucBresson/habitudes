# Habitudes

Suivi d’habitudes pour iPhone. J’ouvre l’app, je valide, je la ferme. Les séries et le calendrier servent à voir si ça tient dans le temps, pas à donner une note.

Pas de compte. Les données restent sur l’appareil.

## Maquettes

![Aujourd’hui, le détail d’une habitude, le bilan](docs/maquettes.png)

Ce sont des maquettes d’interface, pas des captures du simulateur.

## Fonctions

- Habitude quotidienne ou hebdomadaire, avec un objectif : une fois, ou plusieurs (les verres d’eau, par exemple).
- Validation en une pression, retour haptique, animation. Une seconde pression sur un objectif déjà atteint retire la dernière.
- La série en cours ne tombe pas à zéro en milieu de journée. Tant qu’aujourd’hui n’est pas validé, seuls les jours passés comptent.
- Calendrier des 18 dernières semaines sur chaque habitude. On peut corriger un jour.
- Écran Aujourd’hui, avec l’avancement de la journée.
- Bilan : plus longue série en cours, régularité, validations du mois.
- Rappels locaux, à l’heure choisie, pour les habitudes qui en ont un.
- Introduction en trois écrans.
- Le texte suit Dynamic Type, les contrôles ont un libellé VoiceOver, le mode sombre est pris en compte.
- Widget petit, moyen et grand. Une validation depuis le widget est notée à part, puis reprise par l’app à l’ouverture.

## Technique

Swift 5.9, SwiftUI, SwiftData, WidgetKit, App Intents, UserNotifications. iOS 17. Aucune dépendance.

Le calcul des séries, des semaines et du calendrier est dans `HabitMath`, sans SwiftData, avec des tests dans `HabitudesTests`.

L’app et le widget ne partagent pas la base SwiftData. Ils s’échangent un fichier JSON dans l’App Group `group.fr.antoinechaffort.habitudes` : l’app publie la journée, le widget écrit les validations en attente.

## Ouvrir le projet

1. Ouvrir `Habitudes.xcodeproj` avec Xcode 15 ou 16.
2. Choisir un simulateur iPhone sous iOS 17 ou plus récent.
3. Lancer.

Sur simulateur, la signature est ad hoc, pour compiler sans équipe. Sur un iPhone, choisir une équipe dans Signing & Capabilities. Le widget déclare l’App Group ci-dessus : un compte gratuit peut refuser cette capacité à l’installation sur appareil. L’app tourne sans, le widget a besoin du groupe pour afficher les vraies habitudes.

Pour préremplir quelques habitudes : Product > Scheme > Edit Scheme > Run > Arguments Passed On Launch, ajouter `-donneesExemple`. Ça ne fait rien si la base contient déjà quelque chose.

Les tests : Product > Test (Cmd-U).

`project.yml` décrit les mêmes cibles, si vous régénérez le projet avec XcodeGen. Le `.xcodeproj` versionné suffit pour ouvrir.

## Structure

- `Habitudes/` — écrans, modèles SwiftData, rappels
- `Shared/` — calendrier, couleurs, règles de validation, fichier partagé avec le widget
- `HabitudesWidget/` — extension WidgetKit
- `HabitudesTests/` — séries, semaines, calendrier

## Licence

MIT. Antoine Chaffort, 2026. Voir [LICENSE](LICENSE).
