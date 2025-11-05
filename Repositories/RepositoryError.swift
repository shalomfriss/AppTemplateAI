import Foundation

enum RepositoryError: Error {
    case networkError(NetworkError)
    case persistenceError(Error)
    case notFound
    case syncFailed(underlying: Error)
    case unknown(Error)

    var localizedDescription: String {
        switch self {
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .persistenceError(let error):
            return "Persistence error: \(error.localizedDescription)"
        case .notFound:
            return "Item not found"
        case .syncFailed(let error):
            return "Sync failed: \(error.localizedDescription)"
        case .unknown(let error):
            return "Unknown error: \(error.localizedDescription)"
        }
    }
}
