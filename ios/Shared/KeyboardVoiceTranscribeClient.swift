import Foundation

/// Matches Android VoiceTranscribeClient.kt — POST multipart to /voice/transcribe.
enum KeyboardVoiceTranscribeClient {
  enum TranscribeError: LocalizedError {
    case missingBaseUrl
    case missingFile
    case emptyFile
    case httpError(Int, String)
    case emptyTranscript
    case parseError

    var errorDescription: String? {
      switch self {
      case .missingBaseUrl: return "Voice API base URL is not configured"
      case .missingFile: return "Recording file is missing"
      case .emptyFile: return "Recording file is empty"
      case let .httpError(code, msg): return "Server error \(code): \(msg)"
      case .emptyTranscript: return "Empty transcript from server"
      case .parseError: return "Could not parse server response"
      }
    }
  }

  static func transcribeFile(
    baseUrl: String,
    audioFileURL: URL,
    language: String = "en-US",
    completion: @escaping (Result<String, Error>) -> Void
  ) {
    let trimmedBase = baseUrl.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    guard !trimmedBase.isEmpty else {
      completion(.failure(TranscribeError.missingBaseUrl))
      return
    }

    guard FileManager.default.fileExists(atPath: audioFileURL.path) else {
      completion(.failure(TranscribeError.missingFile))
      return
    }

    let fileSize = (try? FileManager.default.attributesOfItem(atPath: audioFileURL.path)[.size] as? NSNumber)?.intValue ?? 0
    guard fileSize > 0 else {
      completion(.failure(TranscribeError.emptyFile))
      return
    }

    let urlString = "\(trimmedBase)/voice/transcribe"
    guard let url = URL(string: urlString) else {
      completion(.failure(TranscribeError.missingBaseUrl))
      return
    }

    let boundary = "Boundary-\(UUID().uuidString)"
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
    request.timeoutInterval = 180

    let ext = audioFileURL.pathExtension.lowercased()
    let mime: String
    switch ext {
    case "wav": mime = "audio/wav"
    case "m4a": mime = "audio/m4a"
    case "mp3": mime = "audio/mpeg"
    case "aac": mime = "audio/aac"
    default: mime = "audio/mp4"
    }

    guard let audioData = try? Data(contentsOf: audioFileURL) else {
      completion(.failure(TranscribeError.missingFile))
      return
    }

    var body = Data()
    func appendField(_ name: String, _ value: String) {
      body.append("--\(boundary)\r\n".data(using: .utf8)!)
      body.append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".data(using: .utf8)!)
      body.append("\(value)\r\n".data(using: .utf8)!)
    }
    func appendFile(_ name: String, filename: String, mimeType: String, data: Data) {
      body.append("--\(boundary)\r\n".data(using: .utf8)!)
      body.append("Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
      body.append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
      body.append(data)
      body.append("\r\n".data(using: .utf8)!)
    }

    appendFile("file", filename: audioFileURL.lastPathComponent, mimeType: mime, data: audioData)
    appendField("language", language)
    appendField("enablePunctuation", "true")
    appendField("enableTimestamps", "false")
    body.append("--\(boundary)--\r\n".data(using: .utf8)!)
    request.httpBody = body

    NSLog("[KeyboardVoiceTranscribe] POST \(urlString) file=\(audioFileURL.lastPathComponent) size=\(fileSize)")

    URLSession.shared.dataTask(with: request) { data, response, error in
      if let error {
        completion(.failure(error))
        return
      }
      guard let data else {
        completion(.failure(TranscribeError.parseError))
        return
      }
      let bodyString = String(data: data, encoding: .utf8) ?? ""
      let status = (response as? HTTPURLResponse)?.statusCode ?? 0
      guard (200...299).contains(status) else {
        let msg = parseErrorMessage(bodyString) ?? bodyString
        NSLog("[KeyboardVoiceTranscribe] HTTP \(status): \(msg)")
        completion(.failure(TranscribeError.httpError(status, msg)))
        return
      }
      let transcript = extractTranscript(bodyString)
      if transcript.isEmpty {
        completion(.failure(TranscribeError.emptyTranscript))
      } else {
        NSLog("[KeyboardVoiceTranscribe] transcript length=\(transcript.count)")
        completion(.success(transcript))
      }
    }.resume()
  }

  private static func parseErrorMessage(_ json: String) -> String? {
    guard let data = json.data(using: .utf8),
          let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
    if let message = obj["message"] as? String, !message.isEmpty { return message }
    if let error = obj["error"] as? String, !error.isEmpty { return error }
    return nil
  }

  private static func extractTranscript(_ json: String) -> String {
    guard let data = json.data(using: .utf8),
          let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return "" }
    let obj = (root["data"] as? [String: Any]) ?? root
    return firstNonBlank(
      obj["refinedTranscript"] as? String,
      obj["rawTranscript"] as? String,
      obj["transcript"] as? String,
      obj["text"] as? String
    )
  }

  private static func firstNonBlank(_ values: String?...) -> String {
    for value in values {
      let trimmed = (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      if !trimmed.isEmpty { return trimmed }
    }
    return ""
  }
}
