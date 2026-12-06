import SwiftUI
import SwiftData

@main
struct OneHabitApp: App {
    let container: ModelContainer = Storage.makeContainer()

    var body: some Scene {
        WindowGroup {
            RootView()
                .onAppear { DemoData.seedIfRequested(container.mainContext) }
        }
        .modelContainer(container)
    }
}

enum Storage {
    /// On-device only: no CloudKit, no network. The store is excluded from backups.
    static func makeContainer(inMemory: Bool = false) -> ModelContainer {
        let schema = Schema([Habit.self, CheckIn.self, Reflection.self])
        do {
            if inMemory || ProcessInfo.processInfo.arguments.contains("-inMemoryStore") {
                return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none))
            }
            var dir = URL.applicationSupportDirectory.appending(path: "OneHabit", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            var values = URLResourceValues(); values.isExcludedFromBackup = true
            try? dir.setResourceValues(values)
            return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: dir.appending(path: "onehabit.store"), cloudKitDatabase: .none))
        } catch {
            fatalError("Could not open the on-device store: \(error)")
        }
    }
}

enum Keys {
    static let onboardingDone = "onboardingDone"
    static let faithMode = "faithMode"
    static let quietStart = "quietStart"
    static let quietEnd = "quietEnd"
}
