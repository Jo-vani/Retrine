// The DJ's introductions in other words, by Apple Intelligence's language model on the iPhone (iOS 26). It gets a ready-made
// line, which says only what is true, and SGDJWritten (SGDJLines.h) checks what comes back. Nothing leaves the phone.
import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

@objc(SGDJWriting)
public final class SGDJWriting: NSObject {
    // Whether this iPhone has the model, switched on and downloaded, and it knows `language`.
    @objc(knows:) public static func knows(_ language: String) -> Bool {
#if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let model = SystemLanguageModel.default
            return model.availability == .available && model.supportsLocale(Locale(identifier: language))
        }
#endif
        return false
    }

    // `done` runs on the main queue, with nil and an error when the model gave nothing. What comes back stops the model.
    @objc public static func write(_ asked: String, done: @escaping (String?, Error?) -> Void) -> () -> Void {
#if canImport(FoundationModels)
        guard #available(iOS 26.0, *) else {
            done(nil, nil)
            return {}
        }
        let task = Task {
            let session = LanguageModelSession(model: SystemLanguageModel(useCase: .general, guardrails: .permissiveContentTransformations))
            do {
                let text = try await session.respond(to: asked, options: GenerationOptions(sampling: .random(probabilityThreshold: 0.9), temperature: 1, maximumResponseTokens: 120)).content
                await MainActor.run { done(text, nil) }
            } catch {
                await MainActor.run { done(nil, error) }
            }
        }
        return { task.cancel() }
#else
        done(nil, nil)
        return {}
#endif
    }

    @objc(draft:done:) public static func draft(_ prompt: String, done: @escaping ([String]?) -> Void) {
#if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            Task {
                let session = LanguageModelSession(instructions: "Return plain text only, one string per line, title first.")
                let answer = try? await session.respond(to: prompt).content
                await MainActor.run { done(answer?.split(whereSeparator: \.isNewline).map(String.init)) }
            }
            return
        }
#endif
        done(nil)
    }
}
