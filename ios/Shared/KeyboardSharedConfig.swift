import Foundation

enum KeyboardSharedConfig {
  static let appGroupIdentifier = "group.com.type.easy"
  static let clipboardHistoryKey = "KeyboardClipboardHistory"

  static let keyGeminiApiKey = "geminiApiKey"
  static let keyActivePersona = "activePersona"
  static let keyDictatedText = "dictatedText"
  static let keyTranscribedText = "transcribedText"
  static let keyUserId = "user_id"
  static let keyFromLang = "from_lang"
  static let keyToLang = "to_lang"
  static let keyKeyboardSize = "keyboard_size"

  static let keyboardSizeMedium: Double = 280
  static let keyboardSizeLarge: Double = 320
  static let keyboardSettingsMaxHeight: Double = 500

  static let keyTranslationEnabled = "keyboard_translation_enabled"
  static let keyAutoCorrectionEnabled = "keyboard_auto_correction_enabled"
  static let keyThemeIndex = "keyboard_theme_index"
  static let keyMicPermissionGranted = "keyboard_mic_permission_granted"
  static let keyExtensionHasFullAccess = "keyboard_extension_has_full_access"
  static let keyPermissionSnapshotAt = "keyboard_permission_snapshot_at"
  static let keyVoiceBaseUrl = "voice_transcribe_base_url"
  static let keyInternalTranscribe = "internal_transcribe_enabled"
  static let keyLastRecordingDebug = "keyboard_last_recording_debug"

  private static let defaultVoiceBaseUrl = "https://easy-voice-api.kambaaincorporation.in/api"

  /// Fallback when app group has not synced yet (same pattern as reference keyboard project).
private static let builtInGeminiApiKey =
    Bundle.main.object(forInfoDictionaryKey: "GEMINI_API_KEY") as? String ?? ""
    
  static func defaults() -> UserDefaults {
    if let shared = UserDefaults(suiteName: appGroupIdentifier) {
      return shared
    }
    NSLog("[KeyboardSharedConfig] App group unavailable: \(appGroupIdentifier)")
    return UserDefaults.standard
  }

  static func isAppGroupAvailable() -> Bool {
    UserDefaults(suiteName: appGroupIdentifier) != nil
  }

  static func appGroupContainerURL() -> URL? {
    FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
  }

  static func isAppGroupContainerWritable() -> Bool {
    guard let container = appGroupContainerURL() else { return false }
    let probe = container.appendingPathComponent(".write_probe")
    defer { try? FileManager.default.removeItem(at: probe) }
    return FileManager.default.createFile(atPath: probe.path, contents: Data("ok".utf8))
  }

 static func geminiApiKey() -> String {
  let stored = (defaults().string(forKey: keyGeminiApiKey) ?? "")
    .trimmingCharacters(in: .whitespacesAndNewlines)
  if !stored.isEmpty { return stored }
  return builtInGeminiApiKey
}

  static func hasGeminiApiKey() -> Bool {
    !geminiApiKey().isEmpty
  }

  static func voiceTranscribeBaseUrl() -> String {
    let stored = (defaults().string(forKey: keyVoiceBaseUrl) ?? "")
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    if !stored.isEmpty { return stored }
    return defaultVoiceBaseUrl
  }

  static func hasVoiceBaseUrl() -> Bool {
    !voiceTranscribeBaseUrl().isEmpty
  }

  static func isInternalTranscribeEnabled() -> Bool {
    if defaults().object(forKey: keyInternalTranscribe) == nil {
      return true
    }
    return defaults().bool(forKey: keyInternalTranscribe)
  }

  static func transcriptionLanguageCode() -> String {
    let code = (defaults().string(forKey: keyFromLang) ?? "en")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    if code.isEmpty { return "en-US" }
    if code.contains("-") { return code }
    return "\(code)-US"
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
    activePersona: String? = nil,
    voiceBaseUrl: String? = nil,
    internalTranscribe: Bool? = nil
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
    if let voiceBaseUrl {
      d.set(voiceBaseUrl.trimmingCharacters(in: .whitespacesAndNewlines), forKey: keyVoiceBaseUrl)
    }
    if let internalTranscribe {
      d.set(internalTranscribe, forKey: keyInternalTranscribe)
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

  static func appendClipboardHistory(_ text: String) {
    let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !cleaned.isEmpty else { return }
    let d = defaults()
    var history = d.stringArray(forKey: clipboardHistoryKey) ?? []
    if history.contains(cleaned) { return }
    history.insert(cleaned, at: 0)
    if history.count > 50 {
      history = Array(history.prefix(50))
    }
    d.set(history, forKey: clipboardHistoryKey)
    d.synchronize()
  }

  static func persistLanguageCodes(fromIndex: Int, toIndex: Int) {
    let d = defaults()
    d.set(WorldLanguages.languageCode(forIndex: fromIndex), forKey: keyFromLang)
    d.set(WorldLanguages.languageCode(forIndex: toIndex), forKey: keyToLang)
    d.synchronize()
  }

  static func loadSyncedLanguageIndices() -> (from: Int?, to: Int?) {
    let d = defaults()
    let fromCode = (d.string(forKey: keyFromLang) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    let toCode = (d.string(forKey: keyToLang) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    return (
      fromCode.isEmpty ? nil : WorldLanguages.index(forLanguageCode: fromCode),
      toCode.isEmpty ? nil : WorldLanguages.index(forLanguageCode: toCode)
    )
  }

  static func keyboardHeight() -> Double {
    let size = (defaults().string(forKey: keyKeyboardSize) ?? "large").lowercased()
    return size == "medium" ? keyboardSizeMedium : keyboardSizeLarge
  }

  static func persistKeyboardSize(isMedium: Bool) {
    let d = defaults()
    d.set(isMedium ? "medium" : "large", forKey: keyKeyboardSize)
    d.synchronize()
  }

  static func isTranslationEnabled() -> Bool {
    defaults().bool(forKey: keyTranslationEnabled)
  }

  static func persistTranslationEnabled(_ enabled: Bool) {
    let d = defaults()
    d.set(enabled, forKey: keyTranslationEnabled)
    d.synchronize()
  }

  static func isAutoCorrectionEnabled() -> Bool {
    if defaults().object(forKey: keyAutoCorrectionEnabled) == nil {
      return true
    }
    return defaults().bool(forKey: keyAutoCorrectionEnabled)
  }

  static func persistAutoCorrectionEnabled(_ enabled: Bool) {
    let d = defaults()
    d.set(enabled, forKey: keyAutoCorrectionEnabled)
    d.synchronize()
  }

  static func themeIndex() -> Int {
    let value = defaults().integer(forKey: keyThemeIndex)
    return (0...3).contains(value) ? value : 0
  }

  static func persistThemeIndex(_ index: Int) {
    let d = defaults()
    d.set(max(0, min(index, 3)), forKey: keyThemeIndex)
    d.synchronize()
  }

  static func markMicrophonePermissionGranted() {
    let d = defaults()
    d.set(true, forKey: keyMicPermissionGranted)
    d.synchronize()
  }

  static func isMicrophonePermissionMarkedGranted() -> Bool {
    defaults().bool(forKey: keyMicPermissionGranted)
  }

  static func persistPermissionSnapshot(hasFullAccess: Bool, micGranted: Bool) {
    let d = defaults()
    d.set(hasFullAccess, forKey: keyExtensionHasFullAccess)
    d.set(micGranted, forKey: keyMicPermissionGranted)
    d.set(Date().timeIntervalSince1970, forKey: keyPermissionSnapshotAt)
    d.synchronize()
  }

  static func extensionReportsFullAccess() -> Bool {
    defaults().bool(forKey: keyExtensionHasFullAccess)
  }

  static func permissionSnapshot() -> [String: Any] {
    let d = defaults()
    return [
      "micGranted": d.bool(forKey: keyMicPermissionGranted),
      "extensionHasFullAccess": d.bool(forKey: keyExtensionHasFullAccess),
      "snapshotAt": d.double(forKey: keyPermissionSnapshotAt),
      "appGroupAvailable": isAppGroupAvailable(),
      "appGroupContainerPath": appGroupContainerURL()?.path ?? "",
      "appGroupContainerWritable": isAppGroupContainerWritable(),
      "lastRecordingDebug": (d.string(forKey: keyLastRecordingDebug) ?? "").trimmingCharacters(in: .whitespacesAndNewlines),
    ]
  }

  static func persistRecordingDebug(_ text: String) {
    let d = defaults()
    d.set(String(text.prefix(2000)), forKey: keyLastRecordingDebug)
    d.synchronize()
  }

  static func lastRecordingDebug() -> String {
    (defaults().string(forKey: keyLastRecordingDebug) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
  }
}
