import Foundation

/// Something to tell the person using Secondary.
struct Problem: LocalizedError {
    let errorDescription: String?
    init(_ description: String) { errorDescription = description }
}
