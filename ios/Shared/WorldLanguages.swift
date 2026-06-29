import Foundation

enum WorldLanguages {
  static let englishIndex = 28
  static let tamilIndex = 115

  static let all: [String] = [
    "Auto-Detect", "Afrikaans", "Albanian", "Amharic",
    "Arabic", "Armenian", "Assamese", "Aymara",
    "Azerbaijani", "Bambara", "Basque", "Belarusian",
    "Bengali", "Bhojpuri", "Bosnian", "Bulgarian",
    "Catalan", "Cebuano", "Chichewa", "Chinese (Simplified)",
    "Chinese (Traditional)", "Corsican", "Croatian", "Czech",
    "Danish", "Dhivehi", "Dogri", "Dutch",
    "English", "Esperanto", "Estonian", "Ewe",
    "Filipino", "Finnish", "French", "Frisian",
    "Galician", "Georgian", "German", "Greek",
    "Guarani", "Gujarati", "Haitian Creole", "Hausa",
    "Hawaiian", "Hebrew", "Hindi", "Hmong",
    "Hungarian", "Icelandic", "Igbo", "Ilocano",
    "Indonesian", "Irish", "Italian", "Japanese",
    "Javanese", "Kannada", "Kazakh", "Khmer",
    "Kinyarwanda", "Konkani", "Korean", "Krio",
    "Kurdish (Kurmanji)", "Kurdish (Sorani)", "Kyrgyz", "Lao",
    "Latin", "Latvian", "Lingala", "Lithuanian",
    "Luganda", "Luxembourgish", "Macedonian", "Maithili",
    "Malagasy", "Malay", "Malayalam", "Maltese",
    "Maori", "Marathi", "Meiteilon (Manipuri)", "Mizo",
    "Mongolian", "Myanmar (Burmese)", "Nepali", "Norwegian",
    "Odia (Oriya)", "Oromo", "Pashto", "Persian",
    "Polish", "Portuguese", "Punjabi", "Quechua",
    "Romanian", "Russian", "Samoan", "Sanskrit",
    "Scots Gaelic", "Sepedi", "Serbian", "Sesotho",
    "Shona", "Sindhi", "Sinhala", "Slovak",
    "Slovenian", "Somali", "Spanish", "Sundanese",
    "Swahili", "Swedish", "Tajik", "Tamil",
    "Tatar", "Telugu", "Thai", "Tigrinya",
    "Tsonga", "Turkish", "Turkmen", "Twi",
    "Ukrainian", "Urdu", "Uyghur", "Uzbek",
    "Vietnamese", "Welsh", "Xhosa", "Yiddish",
    "Yoruba", "Zulu"
  ]

  private static let codeToName: [String: String] = [
    "af": "Afrikaans", "am": "Amharic", "ar": "Arabic",
    "as": "Assamese", "ay": "Aymara", "az": "Azerbaijani",
    "be": "Belarusian", "bg": "Bulgarian", "bho": "Bhojpuri",
    "bm": "Bambara", "bn": "Bengali", "bs": "Bosnian",
    "ca": "Catalan", "ceb": "Cebuano", "ckb": "Kurdish (Sorani)",
    "co": "Corsican", "cs": "Czech", "cy": "Welsh",
    "da": "Danish", "de": "German", "doi": "Dogri",
    "dv": "Dhivehi", "ee": "Ewe", "el": "Greek",
    "en": "English", "eo": "Esperanto", "es": "Spanish",
    "et": "Estonian", "eu": "Basque", "fa": "Persian",
    "fi": "Finnish", "fr": "French", "fy": "Frisian",
    "ga": "Irish", "gd": "Scots Gaelic", "gl": "Galician",
    "gn": "Guarani", "gom": "Konkani", "gu": "Gujarati",
    "ha": "Hausa", "haw": "Hawaiian", "he": "Hebrew",
    "hi": "Hindi", "hmn": "Hmong", "hr": "Croatian",
    "ht": "Haitian Creole", "hu": "Hungarian", "hy": "Armenian",
    "id": "Indonesian", "ig": "Igbo", "ilo": "Ilocano",
    "is": "Icelandic", "it": "Italian", "ja": "Japanese",
    "jv": "Javanese", "ka": "Georgian", "kk": "Kazakh",
    "km": "Khmer", "kn": "Kannada", "ko": "Korean",
    "kri": "Krio", "ku": "Kurdish (Kurmanji)", "ky": "Kyrgyz",
    "la": "Latin", "lb": "Luxembourgish", "lg": "Luganda",
    "ln": "Lingala", "lo": "Lao", "lt": "Lithuanian",
    "lus": "Mizo", "lv": "Latvian", "mai": "Maithili",
    "mg": "Malagasy", "mi": "Maori", "mk": "Macedonian",
    "ml": "Malayalam", "mn": "Mongolian", "mni": "Meiteilon (Manipuri)",
    "mr": "Marathi", "ms": "Malay", "mt": "Maltese",
    "my": "Myanmar (Burmese)", "ne": "Nepali", "nl": "Dutch",
    "no": "Norwegian", "nso": "Sepedi", "ny": "Chichewa",
    "om": "Oromo", "or": "Odia (Oriya)", "pa": "Punjabi",
    "pl": "Polish", "ps": "Pashto", "pt": "Portuguese",
    "qu": "Quechua", "ro": "Romanian", "ru": "Russian",
    "rw": "Kinyarwanda", "sa": "Sanskrit", "sd": "Sindhi",
    "si": "Sinhala", "sk": "Slovak", "sl": "Slovenian",
    "sm": "Samoan", "sn": "Shona", "so": "Somali",
    "sq": "Albanian", "sr": "Serbian", "st": "Sesotho",
    "su": "Sundanese", "sv": "Swedish", "sw": "Swahili",
    "ta": "Tamil", "te": "Telugu", "tg": "Tajik",
    "th": "Thai", "ti": "Tigrinya", "tk": "Turkmen",
    "tl": "Filipino", "tr": "Turkish", "ts": "Tsonga",
    "tt": "Tatar", "tw": "Twi", "ug": "Uyghur",
    "uk": "Ukrainian", "ur": "Urdu", "uz": "Uzbek",
    "vi": "Vietnamese", "xh": "Xhosa", "yi": "Yiddish",
    "yo": "Yoruba", "zh": "Chinese (Simplified)", "zh-tw": "Chinese (Traditional)",
    "zu": "Zulu"
  ]

  static func index(forLanguageCode code: String) -> Int? {
    let normalized = code.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    guard let name = codeToName[normalized] else { return nil }
    return all.firstIndex(of: name)
  }

  static func languageCode(forIndex index: Int) -> String {
    guard index >= 0, index < all.count else { return "en" }
    let name = all[index]
    if let match = codeToName.first(where: { $0.value == name }) {
      return match.key
    }
    return "en"
  }
}
