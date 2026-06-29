import Foundation
import AVFoundation

@objc(AudioRecorderModule)
class AudioRecorderModule: NSObject {
  private var recorder: AVAudioRecorder?
  private var player: AVAudioPlayer?
  private var currentPath: String = ""

  @objc
  func startRecording(
    _ fileName: String,
    resolver resolve: @escaping RCTPromiseResolveBlock,
    rejecter reject: @escaping RCTPromiseRejectBlock
  ) {
    DispatchQueue.main.async {
      if self.recorder?.isRecording == true {
        reject("ALREADY_RECORDING", "Recording is already in progress", nil)
        return
      }

      AVAudioSession.sharedInstance().requestRecordPermission { granted in
        DispatchQueue.main.async {
          guard granted else {
            reject("MIC_PERMISSION_DENIED", "Microphone permission denied", nil)
            return
          }

          do {
            let session = AVAudioSession.sharedInstance()
            try session.setPreferredSampleRate(48000)
            try session.setPreferredIOBufferDuration(0.02)
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothHFP])
            try session.setActive(true)

            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
            let recordingsDir = docs.appendingPathComponent("recordings", isDirectory: true)
            try FileManager.default.createDirectory(at: recordingsDir, withIntermediateDirectories: true)

            let safeName = fileName.isEmpty ? "recording_\(Int(Date().timeIntervalSince1970)).m4a" : fileName
            let fileURL = recordingsDir.appendingPathComponent(safeName)
            if FileManager.default.fileExists(atPath: fileURL.path) {
              try FileManager.default.removeItem(at: fileURL)
            }

            let settings: [String: Any] = [
              AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
              AVSampleRateKey: session.sampleRate > 0 ? session.sampleRate : 48000,
              AVNumberOfChannelsKey: 1,
              AVEncoderBitRateKey: 64000,
              AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
            ]

            self.recorder = try AVAudioRecorder(url: fileURL, settings: settings)
            self.recorder?.prepareToRecord()
            guard self.recorder?.record() == true else {
              reject("RECORDING_FAILED", "Could not start recording", nil)
              return
            }

            self.currentPath = fileURL.path
            resolve(fileURL.path)
          } catch {
            reject("RECORDING_FAILED", error.localizedDescription, error)
          }
        }
      }
    }
  }

  @objc
  func stopRecording(
    _ resolve: @escaping RCTPromiseResolveBlock,
    rejecter reject: @escaping RCTPromiseRejectBlock
  ) {
    DispatchQueue.main.async {
      guard let recorder = self.recorder, recorder.isRecording else {
        reject("NOT_RECORDING", "No active recording to stop", nil)
        return
      }

      recorder.stop()
      let path = self.currentPath
      self.recorder = nil
      self.currentPath = ""
      try? AVAudioSession.sharedInstance().setActive(false)
      resolve(path)
    }
  }

  @objc
  func forceStopRecording(
    _ resolve: @escaping RCTPromiseResolveBlock,
    rejecter reject: @escaping RCTPromiseRejectBlock
  ) {
    DispatchQueue.main.async {
      self.recorder?.stop()
      let path = self.currentPath
      self.recorder = nil
      self.currentPath = ""
      try? AVAudioSession.sharedInstance().setActive(false)
      resolve(path.isEmpty ? NSNull() : path)
    }
  }

  @objc
  func startPlayback(
    _ filePath: String,
    resolver resolve: @escaping RCTPromiseResolveBlock,
    rejecter reject: @escaping RCTPromiseRejectBlock
  ) {
    DispatchQueue.main.async {
      do {
        let path = filePath.hasPrefix("file://") ? String(filePath.dropFirst(7)) : filePath
        let url = URL(fileURLWithPath: path)
        self.player = try AVAudioPlayer(contentsOf: url)
        self.player?.play()
        resolve(true)
      } catch {
        reject("PLAYBACK_FAILED", error.localizedDescription, error)
      }
    }
  }

  @objc
  func stopPlayback(
    _ resolve: @escaping RCTPromiseResolveBlock,
    rejecter reject: @escaping RCTPromiseRejectBlock
  ) {
    DispatchQueue.main.async {
      self.player?.stop()
      self.player = nil
      resolve(true)
    }
  }

  @objc
  static func requiresMainQueueSetup() -> Bool {
    return true
  }
}
