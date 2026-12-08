import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Apple's on-device language model (Apple Intelligence): no key, no account, nothing leaves the phone.
/// Only exists on iOS 26 or later on supported devices; everywhere else it reports "unavailable".
enum AppleModel {
    /// ["available": Bool, "reason": String]
    static func status() -> [String: Any] {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available:
                return ["available": true, "reason": "available"]
            case .unavailable(let reason):
                return ["available": false, "reason": "\(reason)"]
            @unknown default:
                return ["available": false, "reason": "unknown"]
            }
        }
        #endif
        return ["available": false, "reason": "osTooOld"]
    }

    /// One question, one answer (a new session each time). `completion(text, error)`.
    static func respond(instructions: String, prompt: String, completion: @escaping (String?, String?) -> Void) {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            Task {
                do {
                    let session = LanguageModelSession(instructions: instructions)
                    let response = try await session.respond(to: prompt)
                    completion(response.content, nil)
                } catch {
                    completion(nil, "\(type(of: error))")
                }
            }
            return
        }
        #endif
        completion(nil, "unavailable")
    }
}
