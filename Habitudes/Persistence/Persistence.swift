import SwiftData

enum Persistence {
    static let container: ModelContainer = make(inMemory: false)

    static func make(inMemory: Bool) -> ModelContainer {
        let configuration = ModelConfiguration(
            isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: .none
        )
        if let container = try? ModelContainer(for: Habit.self, CheckIn.self, configurations: configuration) {
            return container
        }
        if inMemory {
            fatalError("SwiftData indisponible")
        }
        let memory = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        guard let container = try? ModelContainer(for: Habit.self, CheckIn.self, configurations: memory) else {
            fatalError("SwiftData indisponible")
        }
        return container
    }
}

@MainActor
enum PreviewStore {
    static let container: ModelContainer = {
        let container = Persistence.make(inMemory: true)
        SampleData.insertDemo(into: container.mainContext)
        return container
    }()

    static let empty: ModelContainer = Persistence.make(inMemory: true)
}
