
import CoreData

// Ensures all Core Data operations in this controller run on the main actor
@MainActor
final class PersistenceController {

    // Shared singleton instance used throughout the app
    static let shared = PersistenceController()

    // Preview instance used for SwiftUI previews with fake in-memory data
    static var preview: PersistenceController = {

        // Create an in-memory Core Data stack
        let controller = PersistenceController(inMemory: true)

        // Get the main context
        let context = controller.container.viewContext

        // Create sample TodoItems for previews
        for index in 1...3 {

            // Create a new managed object
            let item = TodoItem(context: context)

            // Assign values to Core Data attributes
            item.id = UUID().uuidString
            item.title = "Preview task \(index)"
            item.createdAt = Date().addingTimeInterval(TimeInterval(-index * 3600))
            item.isFavorite = index == 1
        }

        // Persist preview objects into the in-memory store
        try? context.save()

        return controller
    }()

    // NSPersistentContainer manages:
    // - Core Data model
    // - Persistent store
    // - Managed object contexts
    let container: NSPersistentContainer

    init(inMemory: Bool = false) {

        // Name must match the .xcdatamodeld file name
        container = NSPersistentContainer(name: "CoreData-demo")

        // Configure an in-memory store for previews/testing
        if inMemory {
            container.persistentStoreDescriptions.first?.url =
                URL(fileURLWithPath: "/dev/null")
        }

        // Load the persistent store (SQLite database by default)
        container.loadPersistentStores { _, error in

            // Crash if Core Data setup fails
            if let error = error as NSError? {
                fatalError(
                    "Unresolved Core Data error: \(error), \(error.userInfo)"
                )
            }
        }

        // If two contexts modify the same property,
        // local changes win
        container.viewContext.mergePolicy =
            NSMergeByPropertyObjectTrumpMergePolicy

        // Automatically merge changes coming from
        // background contexts
        container.viewContext.automaticallyMergesChangesFromParent = true

        // Disable undo manager for better performance
        container.viewContext.undoManager = nil
    }

    // Convenience accessor for the main context
    var viewContext: NSManagedObjectContext {
        container.viewContext
    }

    // Saves pending changes in the context
    func saveContext() {

        let context = viewContext

        // Avoid unnecessary saves
        guard context.hasChanges else { return }

        do {

            // Persist inserts, updates and deletes
            try context.save()

        } catch {

            let nsError = error as NSError

            fatalError(
                "Unresolved Core Data save error: \(nsError), \(nsError.userInfo)"
            )
        }
    }
}


