import Foundation
import SwiftData

@MainActor
final class TodoItemRepository: RepositoryProtocol {
    typealias Model = TodoItem
    typealias DTO = TodoItemDTO

    let modelContext: ModelContext
    let networkService: NetworkServiceProtocol

    init(modelContext: ModelContext, networkService: NetworkServiceProtocol) {
        self.modelContext = modelContext
        self.networkService = networkService
    }

    // MARK: - Fetch Single Item
    func fetch(id: UUID) async throws -> TodoItem {
        // First, check SwiftData for the item
        let descriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate { $0.id == id }
        )

        do {
            let items = try modelContext.fetch(descriptor)
            if let item = items.first {
                // Found in local cache
                return item
            }
        } catch {
            throw RepositoryError.persistenceError(error)
        }

        // Not found locally, fetch from network
        do {
            let dto: TodoItemDTO = try await networkService.fetch(endpoint: "/todos/\(id)")
            let item = dto.toModel()

            // Store in SwiftData
            modelContext.insert(item)
            try modelContext.save()

            return item
        } catch let error as NetworkError {
            throw RepositoryError.networkError(error)
        } catch {
            throw RepositoryError.unknown(error)
        }
    }

    // MARK: - Fetch All Items
    func fetchAll() async throws -> [TodoItem] {
        // First, get all items from SwiftData
        let descriptor = FetchDescriptor<TodoItem>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        var localItems: [TodoItem] = []
        do {
            localItems = try modelContext.fetch(descriptor)
        } catch {
            throw RepositoryError.persistenceError(error)
        }

        // If we have local items, return them (you can add logic to sync in background)
        if !localItems.isEmpty {
            // Optional: Trigger background sync here
            Task {
                await syncFromNetwork()
            }
            return localItems
        }

        // No local items, fetch from network
        do {
            let dtos: [TodoItemDTO] = try await networkService.fetch(endpoint: "/todos")
            let items = dtos.map { $0.toModel() }

            // Store all in SwiftData
            for item in items {
                modelContext.insert(item)
            }
            try modelContext.save()

            return items
        } catch let error as NetworkError {
            throw RepositoryError.networkError(error)
        } catch {
            throw RepositoryError.unknown(error)
        }
    }

    // MARK: - Add Item
    func add(_ item: TodoItem) async throws -> TodoItem {
        // Step 1: Insert into SwiftData first
        modelContext.insert(item)

        do {
            try modelContext.save()
        } catch {
            throw RepositoryError.persistenceError(error)
        }

        // Step 2: Sync to network
        do {
            let dto = item.toDTO()
            let _: TodoItemDTO = try await networkService.create(endpoint: "/todos", body: dto)

            // Network call succeeded, item is already in SwiftData
            return item
        } catch {
            // Network call failed, rollback by removing from SwiftData
            modelContext.delete(item)

            do {
                try modelContext.save()
            } catch {
                // Failed to rollback, throw a compound error
                throw RepositoryError.syncFailed(underlying: error)
            }

            // Throw the original network error
            if let networkError = error as? NetworkError {
                throw RepositoryError.networkError(networkError)
            } else {
                throw RepositoryError.syncFailed(underlying: error)
            }
        }
    }

    // MARK: - Update Item
    func update(_ item: TodoItem) async throws -> TodoItem {
        // Update the timestamp
        item.updatedAt = Date()

        // Step 1: Save to SwiftData first
        do {
            try modelContext.save()
        } catch {
            throw RepositoryError.persistenceError(error)
        }

        // Step 2: Sync to network
        do {
            let dto = item.toDTO()
            let _: TodoItemDTO = try await networkService.update(endpoint: "/todos/\(item.id)", body: dto)

            return item
        } catch {
            // Network call failed, could implement rollback here if you track previous state
            if let networkError = error as? NetworkError {
                throw RepositoryError.networkError(networkError)
            } else {
                throw RepositoryError.syncFailed(underlying: error)
            }
        }
    }

    // MARK: - Delete Item
    func delete(id: UUID) async throws {
        // Find the item
        let descriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate { $0.id == id }
        )

        var item: TodoItem?
        do {
            let items = try modelContext.fetch(descriptor)
            item = items.first
        } catch {
            throw RepositoryError.persistenceError(error)
        }

        guard let itemToDelete = item else {
            throw RepositoryError.notFound
        }

        // Delete from SwiftData first
        modelContext.delete(itemToDelete)

        do {
            try modelContext.save()
        } catch {
            throw RepositoryError.persistenceError(error)
        }

        // Sync deletion to network
        do {
            try await networkService.delete(endpoint: "/todos/\(id)")
        } catch {
            // Network call failed, could restore the item here
            // For now, we'll just throw the error
            if let networkError = error as? NetworkError {
                throw RepositoryError.networkError(networkError)
            } else {
                throw RepositoryError.syncFailed(underlying: error)
            }
        }
    }

    // MARK: - Private Helpers
    private func syncFromNetwork() async {
        do {
            let dtos: [TodoItemDTO] = try await networkService.fetch(endpoint: "/todos")
            let networkItems = dtos.map { $0.toModel() }

            // Simple sync: update or insert items from network
            for networkItem in networkItems {
                let descriptor = FetchDescriptor<TodoItem>(
                    predicate: #Predicate { $0.id == networkItem.id }
                )

                if let existingItem = try modelContext.fetch(descriptor).first {
                    // Update existing item
                    existingItem.title = networkItem.title
                    existingItem.isCompleted = networkItem.isCompleted
                    existingItem.updatedAt = networkItem.updatedAt
                } else {
                    // Insert new item
                    modelContext.insert(networkItem)
                }
            }

            try modelContext.save()
        } catch {
            // Silent fail for background sync
            print("Background sync failed: \(error)")
        }
    }
}
