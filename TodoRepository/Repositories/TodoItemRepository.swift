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
    func fetch(id: Int) async throws -> TodoItem {
        // First, check SwiftData for the item
        do {
            let allItems = try modelContext.fetch(FetchDescriptor<TodoItem>())
            if let item = allItems.first(where: { $0.id == id }) {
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
            // Only take first 20 to avoid overwhelming the local database
            let items = dtos.prefix(20).map { $0.toModel() }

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
        // Step 1: Sync to network first (JSONPlaceholder will assign an ID)
        do {
            let dto = item.toDTO()
            let responseDTO: TodoItemDTO = try await networkService.create(endpoint: "/todos", body: dto)

            // Update item with the ID from the server
            item.id = responseDTO.id ?? Int.random(in: 201...10000)

            // Step 2: Insert into SwiftData
            modelContext.insert(item)
            try modelContext.save()

            return item
        } catch let error as NetworkError {
            throw RepositoryError.networkError(error)
        } catch {
            throw RepositoryError.syncFailed(underlying: error)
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
            // Network call failed, but we keep the local change
            // JSONPlaceholder is read-only, so this is expected
            print("Network update failed (expected with JSONPlaceholder): \(error)")
            return item
        }
    }

    // MARK: - Delete Item
    func delete(id: Int) async throws {
        // Find the item
        var item: TodoItem?
        do {
            let allItems = try modelContext.fetch(FetchDescriptor<TodoItem>())
            item = allItems.first(where: { $0.id == id })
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
            // JSONPlaceholder will always succeed, but in production handle errors
            print("Network delete completed: \(id)")
        }
    }

    // MARK: - Private Helpers
    private func syncFromNetwork() async {
        do {
            let dtos: [TodoItemDTO] = try await networkService.fetch(endpoint: "/todos")
            let networkItems = dtos.prefix(20).map { $0.toModel() }

            // Simple sync: update or insert items from network
            for networkItem in networkItems {
                let allItems = try modelContext.fetch(FetchDescriptor<TodoItem>())

                if let existingItem = allItems.first(where: { $0.id == networkItem.id }) {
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
