import Foundation

enum KeyboardSharedConfig {
  static let appGroupIdentifier = "group.org.reactjs.native.example.evcli"
  static let clipboardHistoryKey = "KeyboardClipboardHistory"

  static let keyGeminiApiKey = "geminiApiKey"
  static let keyActivePersona = "activePersona"
  static let keyDictatedText = "dictatedText"
  static let keyTranscribedText = "transcribedText"
  static let keyUserId = "user_id"
  static let keyFromLang = "from_lang"
  static let keyToLang = "to_lang"

  static func defaults() -> UserDefaults {
    UserDefaults(suiteName: appGroupIdentifier) ?? UserDefaults.standard
  }

  static func geminiApiKey() -> String {
    let stored = (defaults().string(forKey: keyGeminiApiKey) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    if !stored.isEmpty { return stored }
    return ""
  }

  static func activePersona() -> String {
    let stored = (defaults().string(forKey: keyActivePersona) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    if !stored.isEmpty { return stored }
    return "Transcribe the spoken audio accurately. Return only the transcribed text without commentary."
  }

  static func consumeSharedText(key: String) -> String? {
    let d = defaults()
    guard let text = d.string(forKey: key), !text.isEmpty else { return nil }
    d.removeObject(forKey: key)
    d.synchronize()
    return text
  }

  static func sync(
    userId: String,
    fromLang: String,
    toLang: String,
    geminiApiKey: String? = nil,
    activePersona: String? = nil
  ) {
    let d = defaults()
    d.set(userId.trimmingCharacters(in: .whitespacesAndNewlines), forKey: keyUserId)
    d.set(fromLang.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "en" : fromLang, forKey: keyFromLang)
    d.set(toLang.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "ta" : toLang, forKey: keyToLang)
    if let geminiApiKey {
      d.set(geminiApiKey.trimmingCharacters(in: .whitespacesAndNewlines), forKey: keyGeminiApiKey)
    }
    if let activePersona {
      d.set(activePersona.trimmingCharacters(in: .whitespacesAndNewlines), forKey: keyActivePersona)
    }
    d.synchronize()
  }

  static func snapshot() -> [String: Any] {
    let d = defaults()
    return [
      "userId": (d.string(forKey: keyUserId) ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
      "fromLang": (d.string(forKey: keyFromLang) ?? "en").trimmingCharacters(in: .whitespacesAndNewlines),
      "toLang": (d.string(forKey: keyToLang) ?? "ta").trimmingCharacters(in: .whitespacesAndNewlines),
      "geminiApiKey": (d.string(forKey: keyGeminiApiKey) ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
      "activePersona": (d.string(forKey: keyActivePersona) ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
      "hasFromLang": d.object(forKey: keyFromLang) != nil,
      "hasToLang": d.object(forKey: keyToLang) != nil,
    ]
  }
}
