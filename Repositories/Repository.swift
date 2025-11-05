import Foundation
import SwiftData

@MainActor
final class Repository {
    // MARK: - Properties
    private let modelContext: ModelContext
    private let networkService: NetworkServiceProtocol

    // MARK: - Sub-repositories
    private(set) lazy var todoItems: TodoItemRepository = {
        TodoItemRepository(modelContext: modelContext, networkService: networkService)
    }()

    // Add more sub-repositories here as needed
    // Example:
    // private(set) lazy var users: UserRepository = {
    //     UserRepository(modelContext: modelContext, networkService: networkService)
    // }()

    // MARK: - Initialization
    init(modelContext: ModelContext, networkService: NetworkServiceProtocol) {
        self.modelContext = modelContext
        self.networkService = networkService
    }

    // Convenience initializer with default network service
    convenience init(modelContext: ModelContext, baseURL: String) {
        let networkService = NetworkService(baseURL: baseURL)
        self.init(modelContext: modelContext, networkService: networkService)
    }
}
