import Foundation
import UIKit
import AVFoundation

/// iOS native module for Type Easy Keyboard settings.
///
/// On iOS, third-party keyboards are enabled via:
///   Settings → General → Keyboard → Keyboards → Add New Keyboard
/// There is no public API to open the system keyboard picker programmatically,
/// so we deep-link to the app's own Settings page (which is the closest iOS allows).
@objc(KeyboardModule)
class KeyboardModule: NSObject {

  private func releaseHostAudioSession() {
    let session = AVAudioSession.sharedInstance()
    try? session.setActive(false, options: .notifyOthersOnDeactivation)
  }

  private func finishMicPermission(_ granted: Bool, resolve: @escaping RCTPromiseResolveBlock) {
    if granted {
      KeyboardSharedConfig.markMicrophonePermissionGranted()
    }
    KeyboardSharedConfig.persistPermissionSnapshot(
      hasFullAccess: KeyboardSharedConfig.extensionReportsFullAccess(),
      micGranted: granted
    )
    // Release mic so the keyboard extension can capture in other apps.
    releaseHostAudioSession()
    resolve(granted)
  }

  /// Opens the app's entry in iOS Settings so the user can enable the keyboard extension.
  /// (Settings → General → Keyboard → Keyboards → Add New Keyboard → Type Easy)
  @objc
  func openKeyboardSettings() {
    DispatchQueue.main.async {
      if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
      }
    }
  }

  /// On iOS there is no programmatic keyboard picker.
  /// We open Settings so the user can switch keyboards from there.
  @objc
  func showKeyboardPicker() {
    DispatchQueue.main.async {
      if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
      }
    }
  }

  @objc
  func syncKeyboardSettings(
    _ userId: String?,
    fromLang: String?,
    toLang: String?,
    geminiApiKey: String?,
    activePersona: String?,
    voiceBaseUrl: String?,
    internalTranscribe: NSNumber?,
    resolver resolve: RCTPromiseResolveBlock,
    rejecter reject: RCTPromiseRejectBlock
  ) {
    KeyboardSharedConfig.sync(
      userId: userId ?? "",
      fromLang: fromLang ?? "en",
      toLang: toLang ?? "ta",
      geminiApiKey: geminiApiKey,
      activePersona: activePersona,
      voiceBaseUrl: voiceBaseUrl,
      internalTranscribe: internalTranscribe?.boolValue
    )
    resolve(true)
  }

  @objc
  func setSharedText(
    _ key: String,
    value: String?,
    resolver resolve: RCTPromiseResolveBlock,
    rejecter reject: RCTPromiseRejectBlock
  ) {
    let d = KeyboardSharedConfig.defaults()
    if let value, !value.isEmpty {
      d.set(value, forKey: key)
    } else {
      d.removeObject(forKey: key)
    }
    d.synchronize()
    resolve(true)
  }

  @objc
  func getKeyboardSettings(
    _ resolve: RCTPromiseResolveBlock,
    rejecter reject: RCTPromiseRejectBlock
  ) {
    resolve(KeyboardSharedConfig.snapshot())
  }

  /// Requests microphone access in the host app so the keyboard extension inherits permission.
  @objc
  func ensureMicrophonePermissionForKeyboard(
    _ resolve: @escaping RCTPromiseResolveBlock,
    rejecter reject: @escaping RCTPromiseRejectBlock
  ) {
    let session = AVAudioSession.sharedInstance()
    switch session.recordPermission {
    case .granted:
      finishMicPermission(true, resolve: resolve)
    case .denied:
      finishMicPermission(false, resolve: resolve)
    case .undetermined:
      session.requestRecordPermission { [weak self] granted in
        DispatchQueue.main.async {
          self?.finishMicPermission(granted, resolve: resolve)
        }
      }
    @unknown default:
      finishMicPermission(false, resolve: resolve)
    }
  }

  /// Releases the host audio session so the keyboard extension can use the microphone.
  @objc
  func releaseMicrophoneForKeyboard(
    _ resolve: RCTPromiseResolveBlock,
    rejecter reject: RCTPromiseRejectBlock
  ) {
    releaseHostAudioSession()
    resolve(true)
  }

  /// Syncs host-app microphone permission into the app group for the keyboard extension.
  @objc
  func primeKeyboardPermissions(
    _ resolve: @escaping RCTPromiseResolveBlock,
    rejecter reject: @escaping RCTPromiseRejectBlock
  ) {
    ensureMicrophonePermissionForKeyboard(resolve, rejecter: reject)
  }

  @objc
  func getKeyboardPermissionSnapshot(
    _ resolve: RCTPromiseResolveBlock,
    rejecter reject: RCTPromiseRejectBlock
  ) {
    resolve(KeyboardSharedConfig.permissionSnapshot())
  }

  @objc
  func isKeyboardEnabled(
    _ resolve: RCTPromiseResolveBlock,
    rejecter reject: RCTPromiseRejectBlock
  ) {
    // iOS does not expose a public API to inspect enabled third-party keyboards.
    resolve(false)
  }

  @objc
  func isKeyboardSelected(
    _ resolve: RCTPromiseResolveBlock,
    rejecter reject: RCTPromiseRejectBlock
  ) {
    // iOS does not expose a public API for the current active keyboard.
    resolve(false)
  }

  /// Checks if the keyboard extension has Full Access (Open Access) granted.
  @objc
  func isOpenAccessGranted(
    _ resolve: RCTPromiseResolveBlock,
    rejecter reject: RCTPromiseRejectBlock
  ) {
    if let sharedDefaults = UserDefaults(suiteName: KeyboardSharedConfig.appGroupIdentifier) {
      let testKey = "test_full_access_write"
      let testValue = Date().timeIntervalSince1970
      sharedDefaults.set(testValue, forKey: testKey)
      let success = sharedDefaults.synchronize()
      if success && sharedDefaults.double(forKey: testKey) == testValue {
        sharedDefaults.removeObject(forKey: testKey)
        sharedDefaults.synchronize()
        resolve(true)
        return
      }
    }
    let hasSnapshotAccess = KeyboardSharedConfig.extensionReportsFullAccess()
    resolve(hasSnapshotAccess)
  }

  /// Required by React Native — marks methods as available on the main queue.
  @objc
  static func requiresMainQueueSetup() -> Bool {
    return false
  }
}
