import Foundation
import SwiftData

@MainActor
protocol RepositoryProtocol {
    associatedtype Model: PersistentModel
    associatedtype DTO: Codable

    var modelContext: ModelContext { get }
    var networkService: NetworkServiceProtocol { get }

    func fetch(id: Int) async throws -> Model
    func fetchAll() async throws -> [Model]
    func add(_ item: Model) async throws -> Model
    func update(_ item: Model) async throws -> Model
    func delete(id: Int) async throws
}
