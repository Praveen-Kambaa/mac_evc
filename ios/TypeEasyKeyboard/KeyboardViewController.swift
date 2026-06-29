import UIKit
import AVFoundation

enum KeyboardState {
    case qwerty
    case numbers
    case emoji
    case settings
    case fullAccessPrompt
    case micPermissionPrompt
    case clipboard
}

private enum MicHelpContext {
    case permissionDenied
    case environmentLimited
}

struct ThemeConfig {
    let name: String
    let background: UIColor
    let keyBackground: UIColor
    let actionKeyBackground: UIColor
    let textColor: UIColor
}

struct EmojiCategory {
    let name: String
    let icon: String
    let emojis: [String]
}

class KeyboardViewController: UIInputViewController, AVAudioRecorderDelegate, UICollectionViewDataSource, UICollectionViewDelegate, UICollectionViewDelegateFlowLayout, UIPickerViewDataSource, UIPickerViewDelegate {
    
    // MARK: - Properties
    
    // State
    private var currentState: KeyboardState = .qwerty {
        didSet {
            updateLayoutForCurrentState()
            renderCurrentState()
        }
    }
    private var isUppercase = false
    private var capsLock = false
    private var lastShiftTap: Date = .distantPast
    private var isTranslationEnabled = false { 
        didSet { 
            if let tsb = translationSettingsBar { tsb.isHidden = !isTranslationEnabled }
            if let tpb = translationPreviewBar { tpb.isHidden = !isTranslationEnabled }
            renderTopBannerContent() 
        } 
    }
    private var isAutocorrectionEnabled = false { didSet { renderTopBannerContent() } }
    
    private var currentThemeIndex = 0 {
        didSet { applyTheme() }
    }
    
    // UI Elements
    private var topBanner: UIStackView!
    private var toolsBar: UIStackView!
    private var suggestionBar: UIStackView!
    private var contentContainer: UIView!
    private var keyboardHeightConstraint: NSLayoutConstraint!
    private var contentTopToBannerConstraint: NSLayoutConstraint!
    private var contentTopToViewConstraint: NSLayoutConstraint!

    private var isFullPanelMode: Bool {
        switch currentState {
        case .settings, .fullAccessPrompt, .micPermissionPrompt:
            return true
        default:
            return false
        }
    }
    
    // Top Banner Buttons
    private var translationButton: UIButton?
    private var correctionLabel: UILabel?
    private var aiDictateButton: UIButton!
    
    // Suggestion bar word buttons
    private var suggestionButtons: [UIButton] = []
    private var wordSuggestions: [String] = ["the", "and", "for"] { didSet { updateSuggestionButtons() } }
    
    // Translation Preview
    private var translationPreviewBar: UIView!
    private var translationPreviewLabel: UILabel!
    private var pendingTranslatedText: String?
    private var pendingTranslatedTextLength: Int = 0
    private var topBannerHeightConstraint: NSLayoutConstraint!
    
    // Clipboard (shared app group so host app can read history if needed)
    private var clipboardHistory: [String] {
        get { KeyboardSharedConfig.defaults().stringArray(forKey: KeyboardSharedConfig.clipboardHistoryKey) ?? [] }
        set {
            let d = KeyboardSharedConfig.defaults()
            d.set(newValue, forKey: KeyboardSharedConfig.clipboardHistoryKey)
            d.synchronize()
        }
    }
    
    // Translation Settings Bar
    private var translationSettingsBar: UIStackView!
    private var fromLanguageBtn: UIButton!
    private var toLanguageBtn: UIButton!
    private var keys: [UIButton] = []
    private var shiftButton: UIButton?
    private var deleteTimer: Timer?
    private var translationDebounceTimer: Timer?
    
    // Audio
    private var audioRecorder: AVAudioRecorder?
    private var isRecording = false
    private var micHelpContext: MicHelpContext = .permissionDenied
    private var recordingMimeType = "audio/wav"
    private var recordingTimer: Timer?
    private var displayLink: CADisplayLink?
    private var audioFileURL: URL?
    private var recordingStartTime: Date?
    private var isStartingRecording = false
    private var lastRecordingFailureReason = ""
    private var lastRecordingDebugDetail = ""
    private var audioSessionObserversInstalled = false
    private var audioDuration: TimeInterval = 0
    private var recordingBar: UIStackView!
    private var recordingTimeLabel: UILabel?
    
    // Emoji
    private var emojiCollectionView: UICollectionView!
    private var emojiCategoryBar: UIStackView!
    
    // Translation
    private var fromLanguagePicker: UIPickerView!
    private var toLanguagePicker: UIPickerView!
    private var transHeaderLabel: UILabel?
    private var pickersStackView: UIStackView?
    private var fromLanguageIndex = 28 // English
    private var toLanguageIndex = 115 // Tamil
    
    // Data
    private let themes: [ThemeConfig] = [
        ThemeConfig(name: "Dark Classic", background: UIColor(red: 0.1, green: 0.1, blue: 0.14, alpha: 1), keyBackground: UIColor(red: 0.35, green: 0.35, blue: 0.4, alpha: 1), actionKeyBackground: UIColor(red: 0.22, green: 0.22, blue: 0.28, alpha: 1), textColor: .white),
        ThemeConfig(name: "Light Clean", background: UIColor(red: 0.9, green: 0.9, blue: 0.95, alpha: 1), keyBackground: .white, actionKeyBackground: UIColor(red: 0.8, green: 0.8, blue: 0.85, alpha: 1), textColor: .black),
        ThemeConfig(name: "Neon Purple", background: UIColor(red: 0.1, green: 0.0, blue: 0.2, alpha: 1), keyBackground: UIColor(red: 0.4, green: 0.1, blue: 0.8, alpha: 0.8), actionKeyBackground: UIColor(red: 0.3, green: 0.0, blue: 0.6, alpha: 1), textColor: .white),
        ThemeConfig(name: "Hacker Green", background: .black, keyBackground: UIColor(red: 0.0, green: 0.2, blue: 0.0, alpha: 1), actionKeyBackground: UIColor(red: 0.0, green: 0.1, blue: 0.0, alpha: 1), textColor: UIColor(red: 0.0, green: 1.0, blue: 0.0, alpha: 1))
    ]
    
    private let emojiCategories: [EmojiCategory] = [
        EmojiCategory(name: "Smileys", icon: "face.smiling", emojis: ["😀","😃","😄","😁","😆","😅","😂","🤣","🥲","☺️","😊","😇","🙂","🙃","😉","😌","😍","🥰","😘","😗","😙","😚","😋","😛","😝","😜","🤪","🤨","🧐","🤓","😎","🥸","🤩","🥳","😏","😒","😞","😔","😟","😕","🙁","☹️","😣","😖","😫","😩","🥺","😢","😭","😤","😠","😡","🤬","🤯","😳","🥵","🥶","😱","😨","😰","😥","😓","🤗","🤔","🫣","🤭","🫢","🫡","🤫","🫠","🤥","😶","🫥","😐","🫤","😑","😬","🙄","😯","😦","😧","😮","😲","🥱","😴","🤤","😪","😮‍💨","😵","😵‍💫","🤐","🥴","🤢","🤮","🤧","😷","🤒","🤕","🤑","🤠","😈","👿","👹","👺","🤡","💩","👻","💀","☠️","👽","👾","🤖","🎃","😺","😸","😹","😻","😼","😽","🙀","😿","😾"]),
        EmojiCategory(name: "Animals", icon: "tortoise.fill", emojis: ["🐶","🐱","🐭","🐹","🐰","🦊","🐻","🐼","🐻‍❄️","🐨","🐯","🦁","🐮","🐷","🐽","🐸","🐵","🙈","🙉","🙊","🐒","🐔","🐧","🐦","🐤","🐣","🐥","🦆","🦅","🦉","🦇","🐺","🐗","🐴","🦄","🐝","🪱","🐛","🦋","🐌","🐞","🐜","🪰","🪲","🪳","🦟","🦗","🕷","🕸","🦂","🐢","🐍","🦎","🦖","🦕","🐙","🦑","🦐","🦞","🦀","🐡","🐠","🐟","🐬","🐳","🐋","🦈","🦭","🐊","🐅","🐆","🦓","🦍","🦧","🦣","🐘","🦛","🦏","🐪","🐫","🦒","🦘","🦬","🐃","🐂","🐄","🐎","🐖","🐏","🐑","🦙","🐐","🦌","🐕","🐩","🦮","🐕‍🦺","🐈","🐈‍⬛","🪶","🐓","🦃","🦤","🦚","🦜","🦢","🦩","🕊","🐇","🦝","🦨","🦡","🦫","🦦","🦥","🐁","🐀","🐿","🦔"]),
        EmojiCategory(name: "Food", icon: "fork.knife", emojis: ["🍏","🍎","🍐","🍊","🍋","🍌","🍉","🍇","🍓","🫐","🍈","🍒","🍑","🥭","🍍","🥥","🥝","🍅","🍆","🥑","🥦","🥬","🥒","🌶","🫑","🌽","🥕","🫒","🧄","🧅","🥔","🍠","🥐","🥯","🍞","🥖","🥨","🧀","🥚","🍳","🧈","🥞","🧇","🥓","🥩","🍗","🍖","🦴","🌭","🍔","🍟","🍕","🫓","🥪","🥙","🧆","🌮","🌯","🫔","🥗","🥘","🫕","🥫","🍝","🍜","🍲","🍛","🍣","🍱","🥟","🦪","🍤","🍙","🍚","🍘","🍥","🥠","🥮","🍢","🍡","🍧","🍨","🍦","🥧","🧁","🍰","🎂","🍮","🍭","🍬","🍫","🍿","🍩","🍪","🌰","🥜","🍯","🥛","🍼","🫖","☕️","🍵","🧃","🥤","🧋","🍶","🍺","🍻","🥂","🍷","🥃","🍸","🍹","🧉","🍾","🧊","🥄","🍴","🍽","🥣","🥡","🥢","🧂"]),
        EmojiCategory(name: "Activity", icon: "figure.run", emojis: ["⚽️","🏀","🏈","⚾️","🥎","🎾","🏐","🏉","🥏","🎱","🪀","🏓","🏸","🏒","🏑","🥍","🏏","🪃","🥅","⛳️","🪁","🏹","🎣","🤿","🥊","🥋","🎽","🛹","🛼","🛷","⛸","🥌","🎿","⛷","🏂","🪂","🏋️‍♀️","🏋️","🏋️‍♂️","🤼‍♀️","🤼","🤼‍♂️","🤸‍♀️","🤸","🤸‍♂️","⛹️‍♀️","⛹️","⛹️‍♂️","🤺","🤾‍♀️","🤾","🤾‍♂️","🏌️‍♀️","🏌️","🏌️‍♂️","🏇","🧘‍♀️","🧘","🧘‍♂️","🏄‍♀️","🏄","🏄‍♂️","🏊‍♀️","🏊","🏊‍♂️","🤽‍♀️","🤽","🤽‍♂️","🚣‍♀️","🚣","🚣‍♂️","🧗‍♀️","🧗","🧗‍♂️","🚵‍♀️","🚵","🚵‍♂️","🚴‍♀️","🚴","🚴‍♂️","🏆","🥇","🥈","🥉","🏅","🎖","🏵","🎗","🎫","🎟","🎪","🤹‍♀️","🤹","🤹‍♂️","🎭","🩰","🎨","🎬","🎤","🎧","🎼","🎹","🥁","🪘","🎷","🎺","🪗","🎸","🪕","🎻","🎲","♟","🎯","🎳","🎮","🎰","🧩"]),
        EmojiCategory(name: "Travel", icon: "car.fill", emojis: ["🚗","🚕","🚙","🚌","🚎","🏎","🚓","🚑","🚒","🚐","🛻","🚚","🚛","🚜","🦯","🦽","🦼","🛴","🚲","🛵","🏍","🛺","🚨","🚔","🚍","🚘","🚖","🚡","🚠","🚟","🚃","🚋","🚞","🚝","🚄","🚅","🚈","🚂","🚆","🚇","🚊","🚉","✈️","🛫","🛬","🛩","💺","🛰","🚀","🛸","🚁","🛶","⛵️","🚤","🛥","🛳","⛴","🚢","⚓️","🪝","⛽️","🚧","🚦","🚥","🚏","🗺","🗿","🗽","🗼","🏰","🏯","🏟","🎡","🎢","🎠","⛲️","⛱","🏖","🏝","🏜","🌋","⛰","🏔","🗻","🏕","⛺️","🛖","🏠","🏡","🏘","🏚","🏗","🏭","🏢","🏬","🏣","🏤","🏥","🏦","🏨","🏪","🏫","🏩","💒","🏛","⛪️","🕌","🕍","🛕","🕋","⛩","🛤","🛣","🗾","🎑","🏞","🌅","🌄","🌠","🎇","🎆","🌇","🌆","🏙","🌃","🌌","🌉","🌁"]),
        EmojiCategory(name: "Objects", icon: "lightbulb.fill", emojis: ["⌚️","📱","📲","💻","⌨️","🖥","🖨","🖱","🖲","🕹","🗜","💽","💾","💿","📀","📼","📷","📸","📹","🎥","📽","🎞","📞","☎️","📟","📠","📺","📻","🎙","🎚","🎛","🧭","⏱","⏲","⏰","🕰","⌛️","⏳","📡","🔋","🔌","💡","🔦","🕯","🪔","🧯","🛢","💸","💵","💴","💶","💷","🪙","💰","💳","💎","⚖️","🪜","🧰","🪛","🔧","🔨","⚒","🛠","⛏","🪚","🔩","⚙️","🪤","🧱","⛓","🧲","🔫","💣","🧨","🪓","🔪","🗡","⚔️","🛡","🚬","⚰️","🪦","⚱️","🏺","🔮","📿","🧿","💈","⚗️","🔭","🔬","🕳","🩹","🩺","💊","💉","🩸","🧬","🦠","🧫","🧪","🌡","🧹","🪠","🧺","🧻","🚽","🚰","🚿","🛁","🛀","🧼","🪥","🪒","🧽","🪣","🧴","🛎","🔑","🗝","🚪","🪑","🛋","🛏","🛌","🧸","🪆","🖼","🪞","🪟","🛍","🛒","🎁","🎈","🎏","🎀","🪄","🪅","🎊","🎉"]),
        EmojiCategory(name: "Symbols", icon: "staroflife.fill", emojis: ["❤️","🧡","💛","💚","💙","💜","🖤","🤍","🤎","💔","❣️","💕","💞","💓","💗","💖","💘","💝","💟","☮️","✝️","☪️","🕉","☸️","✡️","🔯","🕎","☯️","☦️","🛐","⛎","♈️","♉️","♊️","♋️","♌️","♍️","♎️","♏️","♐️","♑️","♒️","♓️","🆔","⚛️","🉑","☢️","☣️","📴","📳","🈶","🈚️","🈸","🈺","🈷️","✴️","🆚","💮","🉐","㊙️","㊗️","🈴","🈵","🈹","🈲","🅰️","🅱️","🆎","🆑","🅾️","🆘","❌","⭕️","🛑","⛔️","📛","🚫","💯","💢","♨️","🚷","🚯","🚳","🚱","🔞","📵","🚭","❗️","❕","❓","❔","‼️","⁉️","🔅","🔆","〽️","⚠️","🚸","🔱","⚜️","🔰","♻️","✅","🈯️","💹","❇️","✳️","❎","🌐","💠","Ⓜ️","🌀","💤","🏧","🚾","♿️","🅿️","🛗","🈳","🈂️","🛂","🛃","🛄","🛅","🚹","🚺","🚼","⚧","🚻","🚮","🎦","📶","🈁","🔣","ℹ️","🔤","🔡","🔠","🆖","🆗","🆙","🆒","🆕","🆓","0️⃣","1️⃣","2️⃣","3️⃣","4️⃣","5️⃣","6️⃣","7️⃣","8️⃣","9️⃣","🔟","🔢","#️⃣","*️⃣","⏏️","▶️","⏸","⏯","⏹","⏺","⏭","⏮","⏩","⏪","⏫","⏬","◀️","🔼","🔽","➡️","⬅️","⬆️","⬇️","↗️","↘️","↙️","↖️","↕️","↔️","↪️","↩️","⤴️","⤵️","🔀","🔁","🔂","🔄","🔃","🎵","🎶","➕","➖","➗","✖️","♾","💲","💱","™️","©️","®️","👁‍🗨","🔚","🔙","🔛","🔝","🔜","〰️","➰","➿","✔️","☑️","🔘","🔴","🟠","🟡","🟢","🔵","🟣","⚫️","⚪️","🟤","🔺","🔻","🔸","🔹","🔶","🔷","🔳","🔲","▪️","▫️","◾️","◽️","◼️","◻️","🟥","🟧","🟨","🟩","🟦","🟪","⬛️","⬜️","🟫","🔈","🔇","🔉","🔊","🔔","🔕","📣","📢","💬","💭","🗯","♠️","♣️","♥️","♦️","🃏","🎴","🀄️","🕐","🕑","🕒","🕓","🕔","🕕","🕖","🕗","🕘","🕙","🕚","🕛","🕜","🕝","🕞","🕟","🕠","🕡","🕢","🕣","🕤","🕥","🕦","🕧"])
    ]
    
    private let worldLanguages = [
        "Auto-Detect", "Afrikaans", "Albanian", "Amharic", "Arabic", "Armenian", "Assamese", "Aymara", "Azerbaijani", "Bambara", "Basque", "Belarusian", "Bengali", "Bhojpuri", "Bosnian", "Bulgarian", "Catalan", "Cebuano", "Chichewa", "Chinese (Simplified)", "Chinese (Traditional)", "Corsican", "Croatian", "Czech", "Danish", "Dhivehi", "Dogri", "Dutch", "English", "Esperanto", "Estonian", "Ewe", "Filipino", "Finnish", "French", "Frisian", "Galician", "Georgian", "German", "Greek", "Guarani", "Gujarati", "Haitian Creole", "Hausa", "Hawaiian", "Hebrew", "Hindi", "Hmong", "Hungarian", "Icelandic", "Igbo", "Ilocano", "Indonesian", "Irish", "Italian", "Japanese", "Javanese", "Kannada", "Kazakh", "Khmer", "Kinyarwanda", "Konkani", "Korean", "Krio", "Kurdish (Kurmanji)", "Kurdish (Sorani)", "Kyrgyz", "Lao", "Latin", "Latvian", "Lingala", "Lithuanian", "Luganda", "Luxembourgish", "Macedonian", "Maithili", "Malagasy", "Malay", "Malayalam", "Maltese", "Maori", "Marathi", "Meiteilon (Manipuri)", "Mizo", "Mongolian", "Myanmar (Burmese)", "Nepali", "Norwegian", "Odia (Oriya)", "Oromo", "Pashto", "Persian", "Polish", "Portuguese", "Punjabi", "Quechua", "Romanian", "Russian", "Samoan", "Sanskrit", "Scots Gaelic", "Sepedi", "Serbian", "Sesotho", "Shona", "Sindhi", "Sinhala", "Slovak", "Slovenian", "Somali", "Spanish", "Sundanese", "Swahili", "Swedish", "Tajik", "Tamil", "Tatar", "Telugu", "Thai", "Tigrinya", "Tsonga", "Turkish", "Turkmen", "Twi", "Ukrainian", "Urdu", "Uyghur", "Uzbek", "Vietnamese", "Welsh", "Xhosa", "Yiddish", "Yoruba", "Zulu"
    ]
    
    private let lowercaseRows = [
        ["q","w","e","r","t","y","u","i","o","p"],
        ["a","s","d","f","g","h","j","k","l"],
        ["SHIFT", "z","x","c","v","b","n","m", "DELETE"]
    ]
    private let uppercaseRows = [
        ["Q","W","E","R","T","Y","U","I","O","P"],
        ["A","S","D","F","G","H","J","K","L"],
        ["SHIFT", "Z","X","C","V","B","N","M", "DELETE"]
    ]
    private let numberRows = [
        ["1","2","3","4","5","6","7","8","9","0"],
        ["-","/",":",";","(",")","$","&","@","\""],
        ["ABC", ".",",","?","!","'", "DELETE"]
    ]
    
    // MARK: - Lifecycle
    override func viewDidLoad() {
        super.viewDidLoad()
        installAudioSessionObservers()
        setupGlobalUI()
        loadPersistedPreferences()
        applyTheme()
        applyTranslationLayout(animated: false)
        keyboardHeightConstraint.constant = effectiveTypingHeight()
        renderCurrentState()
    }

    private func loadPersistedPreferences() {
        isTranslationEnabled = KeyboardSharedConfig.isTranslationEnabled()
        isAutocorrectionEnabled = KeyboardSharedConfig.isAutoCorrectionEnabled()
        currentThemeIndex = KeyboardSharedConfig.themeIndex()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isRecording {
            stopDictation()
        }
    }

    deinit {
        removeAudioSessionObservers()
    }

    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        if !flag {
            NSLog("[TypeEasyKeyboard] Recording finished unsuccessfully")
        }
    }

    func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        if let error {
            NSLog("[TypeEasyKeyboard] Encode error: \(error.localizedDescription)")
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshPermissionState()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        isTranslationEnabled = KeyboardSharedConfig.isTranslationEnabled()
        isAutocorrectionEnabled = KeyboardSharedConfig.isAutoCorrectionEnabled()
        currentThemeIndex = KeyboardSharedConfig.themeIndex()
        applyTranslationLayout(animated: false)

        let synced = KeyboardSharedConfig.loadSyncedLanguageIndices()
        if let from = synced.from { fromLanguageIndex = from }
        if let to = synced.to { toLanguageIndex = to }
        fromLanguageBtn?.setTitle(String(worldLanguages[fromLanguageIndex].prefix(10)), for: .normal)
        toLanguageBtn?.setTitle(String(worldLanguages[toLanguageIndex].prefix(10)), for: .normal)

        if let dictated = KeyboardSharedConfig.consumeSharedText(key: KeyboardSharedConfig.keyDictatedText) {
            textDocumentProxy.insertText(dictated + " ")
        }
        if let transcribed = KeyboardSharedConfig.consumeSharedText(key: KeyboardSharedConfig.keyTranscribedText) {
            textDocumentProxy.insertText(transcribed + " ")
        }

        refreshPermissionState()
    }

    private func refreshPermissionState() {
        let micGranted = hasRecordPermission() || KeyboardSharedConfig.isMicrophonePermissionMarkedGranted()
        KeyboardSharedConfig.persistPermissionSnapshot(hasFullAccess: hasFullAccess, micGranted: micGranted)

        if hasFullAccess {
            switch currentState {
            case .fullAccessPrompt:
                currentState = .qwerty
            case .micPermissionPrompt where micGranted:
                currentState = .qwerty
            default:
                break
            }

        }
    }

    private func requiresFullAccess(for feature: String) -> Bool {
        if hasFullAccess { return false }
        currentState = .fullAccessPrompt
        NSLog("[TypeEasyKeyboard] \(feature) blocked: hasFullAccess=false")
        return true
    }
    
    // MARK: - Audio

    private func installAudioSessionObservers() {
        guard !audioSessionObserversInstalled else { return }
        audioSessionObserversInstalled = true

        let center = NotificationCenter.default
        center.addObserver(
            self,
            selector: #selector(handleAudioSessionInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance()
        )
        center.addObserver(
            self,
            selector: #selector(handleAudioSessionRouteChange(_:)),
            name: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance()
        )
        center.addObserver(
            self,
            selector: #selector(handleAudioSessionMediaServicesReset(_:)),
            name: AVAudioSession.mediaServicesWereResetNotification,
            object: AVAudioSession.sharedInstance()
        )

        setupAudioSession()
        logMic("installAudioSessionObservers: registered interruption/route/reset observers")
    }

    private func removeAudioSessionObservers() {
        guard audioSessionObserversInstalled else { return }
        audioSessionObserversInstalled = false
        NotificationCenter.default.removeObserver(
            self,
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance()
        )
        NotificationCenter.default.removeObserver(
            self,
            name: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance()
        )
        NotificationCenter.default.removeObserver(
            self,
            name: AVAudioSession.mediaServicesWereResetNotification,
            object: AVAudioSession.sharedInstance()
        )
    }

    @objc private func handleAudioSessionInterruption(_ notification: Notification) {
        guard let info = notification.userInfo,
              let typeValue = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
            logMic("interruption: missing userInfo")
            return
        }

        switch type {
        case .began:
            logMic("interruption: began isRecording=\(isRecording)")
            if isRecording {
                stopDictation()
            }
        case .ended:
            let optionsValue = info[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            let shouldResume = AVAudioSession.InterruptionOptions(rawValue: optionsValue).contains(.shouldResume)
            logMic("interruption: ended shouldResume=\(shouldResume)")
        @unknown default:
            logMic("interruption: unknown type=\(typeValue)")
        }
    }

    @objc private func handleAudioSessionRouteChange(_ notification: Notification) {
        guard let info = notification.userInfo,
              let reasonValue = info[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: reasonValue) else {
            logMic("routeChange: missing userInfo")
            return
        }
        let session = AVAudioSession.sharedInstance()
        let inputs = session.currentRoute.inputs.map { $0.portType.rawValue }.joined(separator: ",")
        logMic("routeChange: reason=\(reason.rawValue) inputs=[\(inputs.isEmpty ? "none" : inputs)]")
    }

    @objc private func handleAudioSessionMediaServicesReset(_ notification: Notification) {
        logMic("mediaServicesWereReset — clearing recorder")
        audioRecorder?.stop()
        audioRecorder = nil
        isRecording = false
        isStartingRecording = false
        setupAudioSession()
    }

    /// Warm session on load — match working reference: activate playAndRecord, never leave session deactivated.
    private func setupAudioSession() {
        guard hasFullAccess else { return }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(
                .playAndRecord,
                mode: .default,
                options: [.defaultToSpeaker, .allowBluetoothHFP, .mixWithOthers]
            )
            try session.setActive(true)
            logMic("setupAudioSession OK cat=\(session.category.rawValue) mode=\(session.mode.rawValue)")
        } catch {
            let ns = error as NSError
            logMic("setupAudioSession FAILED domain=\(ns.domain) code=\(ns.code) \(error.localizedDescription)")
        }
    }

    /// Configure session for recording WITHOUT deactivating first — deactivation causes record()=false in extensions.
    @discardableResult
    private func prepareRecordingSession(recordOnly: Bool = false, allowMixing: Bool = true) -> Bool {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setPreferredSampleRate(48000)
            try session.setPreferredIOBufferDuration(0.02)
            if recordOnly {
                try session.setCategory(.record, mode: .measurement, options: [])
            } else {
                var options: AVAudioSession.CategoryOptions = [.defaultToSpeaker, .allowBluetoothHFP]
                if allowMixing {
                    options.insert(.mixWithOthers)
                }
                try session.setCategory(
                    .playAndRecord,
                    mode: .default,
                    options: options
                )
            }
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            logAudioDiagnostics("prepareRecordingSession(recordOnly=\(recordOnly), allowMixing=\(allowMixing))")
            return true
        } catch {
            let ns = error as NSError
            logMic("prepareRecordingSession FAILED recordOnly=\(recordOnly) allowMixing=\(allowMixing) domain=\(ns.domain) code=\(ns.code) \(error.localizedDescription)")
            return false
        }
    }

    private func ensureBuiltInMicrophoneSelected() {
        let session = AVAudioSession.sharedInstance()
        guard session.currentRoute.inputs.isEmpty,
              let builtIn = session.availableInputs?.first(where: { $0.portType == .builtInMic }) else { return }
        do {
            try session.setPreferredInput(builtIn)
            logMic("ensureBuiltInMicrophoneSelected OK port=\(builtIn.portName)")
        } catch {
            let ns = error as NSError
            logMic("ensureBuiltInMicrophoneSelected FAILED domain=\(ns.domain) code=\(ns.code) \(error.localizedDescription)")
        }
    }

    private enum RecordPermissionState {
        case granted
        case denied
        case undetermined
    }

    private func currentRecordPermission() -> RecordPermissionState {
        if #available(iOS 17.0, *) {
            switch AVAudioApplication.shared.recordPermission {
            case .granted: return .granted
            case .denied: return .denied
            case .undetermined: return .undetermined
            @unknown default: return .undetermined
            }
        }
        switch AVAudioSession.sharedInstance().recordPermission {
        case .granted: return .granted
        case .denied: return .denied
        case .undetermined: return .undetermined
        @unknown default: return .undetermined
        }
    }

    private func requestRecordPermission(_ handler: @escaping (Bool) -> Void) {
        if #available(iOS 17.0, *) {
            AVAudioApplication.requestRecordPermission(completionHandler: handler)
            return
        }
        AVAudioSession.sharedInstance().requestRecordPermission(handler)
    }

    private func hasRecordPermission() -> Bool {
        currentRecordPermission() == .granted
    }

    private func logMic(_ message: String) {
        NSLog("[TypeEasyKeyboard:Mic] \(message)")
    }

    private func logAudioDiagnostics(_ context: String) {
        let session = AVAudioSession.sharedInstance()
        let permission: String
        switch currentRecordPermission() {
        case .granted: permission = "granted"
        case .denied: permission = "denied"
        case .undetermined: permission = "undetermined"
        }
        let routeInputs = session.currentRoute.inputs.map { "\($0.portType.rawValue):\($0.portName)" }
        let availableInputs = session.availableInputs?.map { "\($0.portType.rawValue):\($0.portName)" } ?? []
        let preferred = session.preferredInput.map { "\($0.portType.rawValue):\($0.portName)" } ?? "none"
        let appGroupPath = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: KeyboardSharedConfig.appGroupIdentifier
        )?.path ?? "unavailable"
        logMic(
            """
            \(context)
              fullAccess=\(hasFullAccess)
              permission=\(permission) appGroupFlag=\(KeyboardSharedConfig.isMicrophonePermissionMarkedGranted())
              category=\(session.category.rawValue) mode=\(session.mode.rawValue)
              isOtherAudioPlaying=\(session.isOtherAudioPlaying)
              sampleRate=\(session.sampleRate) ioBufferDuration=\(session.ioBufferDuration)
              currentRoute.inputs=[\(routeInputs.isEmpty ? "none" : routeInputs.joined(separator: ", "))]
              availableInputs=[\(availableInputs.isEmpty ? "none" : availableInputs.joined(separator: ", "))]
              preferredInput=\(preferred)
              tempDir=\(FileManager.default.temporaryDirectory.path)
              appGroup=\(appGroupPath)
            """
        )
    }

    private func logRecorderDiagnostics(_ context: String, recorder: AVAudioRecorder, url: URL, prepared: Bool) {
        let exists = FileManager.default.fileExists(atPath: url.path)
        let size = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.intValue ?? 0
        logMic(
            """
            \(context)
              recorder.url=\(recorder.url.path)
              fileExists=\(exists) fileSize=\(size)
              isRecording=\(recorder.isRecording)
              prepareToRecordWas=\(prepared)
            """
        )
    }

    private func captureRecordingDebugSnapshot(reason: String, extra: String = "") -> String {
        let session = AVAudioSession.sharedInstance()
        let permission: String
        switch currentRecordPermission() {
        case .granted: permission = "granted"
        case .denied: permission = "denied"
        case .undetermined: permission = "undetermined"
        }
        let inputs = session.currentRoute.inputs.map { $0.portType.rawValue }.joined(separator: ",")
        let available = session.availableInputs?.map { $0.portType.rawValue }.joined(separator: ",") ?? "none"
        let snapshot = """
        reason=\(reason)
        perm=\(permission) fullAccess=\(hasFullAccess)
        cat=\(session.category.rawValue) mode=\(session.mode.rawValue)
        inputs=\(inputs.isEmpty ? "none" : inputs) avail=\(available)
        otherAudio=\(session.isOtherAudioPlaying)
        \(extra)
        """.trimmingCharacters(in: .whitespacesAndNewlines)
        lastRecordingDebugDetail = snapshot
        KeyboardSharedConfig.persistRecordingDebug(snapshot)
        return snapshot
    }

    private func recordingDirectoryURL() -> URL {
        if let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: KeyboardSharedConfig.appGroupIdentifier
        ) {
            let dir = container.appendingPathComponent("Recordings", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            return dir
        }
        return FileManager.default.temporaryDirectory
    }

    private func makeRecordingFileURL(ext: String) -> URL {
        recordingDirectoryURL().appendingPathComponent("dictation_\(UUID().uuidString).\(ext)")
    }

    private func recordingSampleRate(for session: AVAudioSession = AVAudioSession.sharedInstance()) -> Double {
        let rate = session.sampleRate
        return rate > 0 ? rate : 48000.0
    }

    private func m4aRecordingSettings(for session: AVAudioSession) -> [String: Any] {
        let rate = recordingSampleRate(for: session)
        return [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: rate,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 64000,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
        ]
    }

    private func wavRecordingSettings(for session: AVAudioSession = AVAudioSession.sharedInstance()) -> [String: Any] {
        [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: recordingSampleRate(for: session),
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
        ]
    }

    @discardableResult
    private func configureAudioSessionForRecording(recordOnly: Bool = false) -> Bool {
        prepareRecordingSession(recordOnly: recordOnly)
    }

    private func cleanupRecordingFile(at url: URL) {
        try? FileManager.default.removeItem(at: url)
    }

    private func showMicrophonePermissionDeniedAlert() {
        micHelpContext = .permissionDenied
        resetMicIcon()
        currentState = .micPermissionPrompt
    }

    private func showDictationEnvironmentHelp() {
        micHelpContext = .environmentLimited
        resetMicIcon()
        currentState = .micPermissionPrompt
    }

    private func beginRecordingUI() {
        isStartingRecording = false
        isRecording = true
        recordingStartTime = Date()
        aiDictateButton?.setImage(UIImage(systemName: "mic.fill"), for: .normal)
        aiDictateButton?.tintColor = .systemRed

        audioDuration = 0
        recordingTimeLabel?.text = "0:00"
        updateBannerVisibility()

        recordingTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0, target: self, selector: #selector(updateTimerLabel), userInfo: nil, repeats: true)
        RunLoop.main.add(timer, forMode: .common)
        recordingTimer = timer

        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func endRecordingUI() {
        isRecording = false
        recordingTimer?.invalidate()
        recordingTimer = nil
        updateBannerVisibility()
        aiDictateButton?.setImage(UIImage(systemName: "mic"), for: .normal)
        aiDictateButton?.tintColor = themes[currentThemeIndex].textColor
    }

    private func attemptStartRecorder(
        useWAV: Bool,
        recordOnlySession: Bool,
        useAppGroup: Bool,
        allowMixing: Bool = true
    ) -> (Bool, String) {
        guard prepareRecordingSession(recordOnly: recordOnlySession, allowMixing: allowMixing) else {
            return (false, "session_config_failed")
        }
        ensureBuiltInMicrophoneSelected()
        logAudioDiagnostics("attemptStartRecorder:session_ready")

        let ext = useWAV ? "wav" : "m4a"
        let url = useAppGroup ? makeRecordingFileURL(ext: ext) : FileManager.default.temporaryDirectory.appendingPathComponent("dictation.\(ext)")
        audioFileURL = url
        cleanupRecordingFile(at: url)
        recordingMimeType = useWAV ? "audio/wav" : "audio/m4a"

        do {
            audioRecorder?.stop()
            audioRecorder = nil

            let session = AVAudioSession.sharedInstance()
            let settings = useWAV ? wavRecordingSettings(for: session) : m4aRecordingSettings(for: session)
            logMic("attemptStartRecorder settings=\(settings) url=\(url.path)")
            let recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder.isMeteringEnabled = true
            recorder.delegate = self
            audioRecorder = recorder

            let prepared = recorder.prepareToRecord()
            let started = recorder.record()
            let tag = "appGroup=\(useAppGroup) wav=\(useWAV) recordOnly=\(recordOnlySession) mix=\(allowMixing) prep=\(prepared) rec=\(started)"
            logMic("attemptStartRecorder \(tag)")
            logRecorderDiagnostics("attemptStartRecorder", recorder: recorder, url: url, prepared: prepared)
            if started { return (true, tag) }
            return (false, tag)
        } catch {
            let msg = "init_error \(error.localizedDescription)"
            logMic("attemptStartRecorder \(msg)")
            return (false, msg)
        }
    }

    /// Tries several session/file combinations before giving up.
    private func startDictationWithFallbacks() -> Bool {
        let attempts: [(recordOnly: Bool, useWAV: Bool, useAppGroup: Bool, allowMixing: Bool)] = [
            (false, true, false, true),  // playAndRecord + wav + temp
            (false, true, false, false), // playAndRecord + wav + temp, exclusive route
            (false, true, true, true),   // playAndRecord + wav + app group
            (true, true, true, true),    // record-only + wav + app group
            (false, false, false, true), // playAndRecord + m4a + temp fallback
        ]

        for attempt in attempts {
            let (ok, tag) = attemptStartRecorder(
                useWAV: attempt.useWAV,
                recordOnlySession: attempt.recordOnly,
                useAppGroup: attempt.useAppGroup,
                allowMixing: attempt.allowMixing
            )
            if ok {
                logMic("recording started via fallback \(tag) at \(audioFileURL?.path ?? "?")")
                return true
            }
            lastRecordingFailureReason = tag
        }
        return false
    }

    private func handleRecordingStartFailure(reason: String, error: Error? = nil, extra: String = "") {
        lastRecordingFailureReason = reason
        var detail = extra
        if let error {
            let ns = error as NSError
            detail += "\nerror=\(ns.domain)/\(ns.code) \(error.localizedDescription)"
        }
        let snapshot = captureRecordingDebugSnapshot(reason: reason, extra: detail)
        logMic("FAIL \(snapshot)")
        logAudioDiagnostics("handleRecordingStartFailure")

        endRecordingUI()
        isStartingRecording = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)

        if !hasFullAccess {
            currentState = .fullAccessPrompt
            return
        }

        if !hasRecordPermission() {
            showMicrophonePermissionDeniedAlert()
            return
        }

        showDictationEnvironmentHelp()
    }

    private func effectiveTypingHeight() -> CGFloat {
        var height = CGFloat(KeyboardSharedConfig.keyboardHeight())
        if isTranslationEnabled {
            height += 88
        }
        return height
    }

    private func updateLayoutForCurrentState() {
        let fullPanel = isFullPanelMode
        topBanner.isHidden = fullPanel
        contentTopToBannerConstraint.isActive = !fullPanel
        contentTopToViewConstraint.isActive = fullPanel

        keyboardHeightConstraint.constant = fullPanel
            ? CGFloat(KeyboardSharedConfig.keyboardSettingsMaxHeight)
            : effectiveTypingHeight()

        UIView.animate(withDuration: 0.25) {
            self.view.layoutIfNeeded()
        }
    }

    private func applyTranslationLayout(animated: Bool) {
        translationSettingsBar?.isHidden = !isTranslationEnabled
        translationPreviewBar?.isHidden = !isTranslationEnabled
        transHeaderLabel?.isHidden = !isTranslationEnabled
        pickersStackView?.isHidden = !isTranslationEnabled

        if !isFullPanelMode {
            keyboardHeightConstraint.constant = effectiveTypingHeight()
        }

        let updates = { self.view.layoutIfNeeded() }
        if animated {
            UIView.animate(withDuration: 0.25, animations: updates)
        } else {
            updates()
        }
    }

    // MARK: - Core UI Setup
    private func setupGlobalUI() {
        keyboardHeightConstraint = view.heightAnchor.constraint(equalToConstant: CGFloat(KeyboardSharedConfig.keyboardHeight()))
        keyboardHeightConstraint.priority = .defaultHigh
        keyboardHeightConstraint.isActive = true
        
        // Build Top Banner
        topBanner = UIStackView()
        topBanner.axis = .vertical
        topBanner.distribution = .fill
        topBanner.alignment = .fill
        topBanner.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(topBanner)
        
        // Build Content Container
        contentContainer = UIView()
        contentContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(contentContainer)
        
        contentTopToBannerConstraint = contentContainer.topAnchor.constraint(equalTo: topBanner.bottomAnchor, constant: 8)
        contentTopToViewConstraint = contentContainer.topAnchor.constraint(equalTo: view.topAnchor, constant: 8)
        contentTopToViewConstraint.isActive = false

        NSLayoutConstraint.activate([
            topBanner.topAnchor.constraint(equalTo: view.topAnchor, constant: 8),
            topBanner.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            topBanner.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),

            contentTopToBannerConstraint,
            contentContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 4),
            contentContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -4),
            contentContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8)
        ])
        
        setupTopBannerControls()
    }
    
    private func setupTopBannerControls() {
        suggestionBar = UIStackView()
        suggestionBar.axis = .horizontal
        suggestionBar.distribution = .equalSpacing
        suggestionBar.alignment = .center
        suggestionBar.translatesAutoresizingMaskIntoConstraints = false
        suggestionBar.heightAnchor.constraint(equalToConstant: 44).isActive = true
        topBanner.addArrangedSubview(suggestionBar)
        
        let toolsContainer = UIView()
        toolsContainer.translatesAutoresizingMaskIntoConstraints = false
        toolsContainer.heightAnchor.constraint(equalToConstant: 44).isActive = true
        topBanner.addArrangedSubview(toolsContainer)
        
        toolsBar = UIStackView()
        toolsBar.axis = .horizontal
        toolsBar.distribution = .equalSpacing
        toolsBar.alignment = .center
        toolsBar.translatesAutoresizingMaskIntoConstraints = false
        toolsContainer.addSubview(toolsBar)
        
        recordingBar = UIStackView()
        recordingBar.axis = .horizontal
        recordingBar.distribution = .equalSpacing
        recordingBar.alignment = .center
        recordingBar.translatesAutoresizingMaskIntoConstraints = false
        toolsContainer.addSubview(recordingBar)
        
        NSLayoutConstraint.activate([
            toolsBar.leadingAnchor.constraint(equalTo: toolsContainer.leadingAnchor),
            toolsBar.trailingAnchor.constraint(equalTo: toolsContainer.trailingAnchor),
            toolsBar.topAnchor.constraint(equalTo: toolsContainer.topAnchor),
            toolsBar.bottomAnchor.constraint(equalTo: toolsContainer.bottomAnchor),
            
            recordingBar.leadingAnchor.constraint(equalTo: toolsContainer.leadingAnchor, constant: 10),
            recordingBar.trailingAnchor.constraint(equalTo: toolsContainer.trailingAnchor, constant: -10),
            recordingBar.topAnchor.constraint(equalTo: toolsContainer.topAnchor),
            recordingBar.bottomAnchor.constraint(equalTo: toolsContainer.bottomAnchor)
        ])
        
        // --- TRANSLATION SETTINGS BAR ---
        translationSettingsBar = UIStackView()
        translationSettingsBar.axis = .horizontal
        translationSettingsBar.spacing = 10
        translationSettingsBar.alignment = .center
        translationSettingsBar.distribution = .equalSpacing
        translationSettingsBar.translatesAutoresizingMaskIntoConstraints = false
        translationSettingsBar.isHidden = !isTranslationEnabled
        translationSettingsBar.heightAnchor.constraint(equalToConstant: 44).isActive = true
        topBanner.addArrangedSubview(translationSettingsBar)
        
        // --- TRANSLATION PREVIEW BAR ---
        translationPreviewBar = UIView()
        translationPreviewBar.translatesAutoresizingMaskIntoConstraints = false
        translationPreviewBar.isHidden = !isTranslationEnabled
        translationPreviewBar.backgroundColor = UIColor(white: 0.95, alpha: 1.0)
        translationPreviewBar.heightAnchor.constraint(equalToConstant: 44).isActive = true
        topBanner.addArrangedSubview(translationPreviewBar)
        
        let transLabel = UILabel()
        transLabel.text = "Translation :"
        transLabel.font = .boldSystemFont(ofSize: 14)
        transLabel.textColor = .gray
        
        fromLanguageBtn = UIButton(type: .system)
        let fromLang = worldLanguages[fromLanguageIndex]
        fromLanguageBtn.setTitle(String(fromLang.prefix(10)), for: .normal)
        fromLanguageBtn.setTitleColor(.black, for: .normal)
        fromLanguageBtn.titleLabel?.font = .systemFont(ofSize: 14)
        fromLanguageBtn.backgroundColor = .white
        fromLanguageBtn.layer.cornerRadius = 16
        fromLanguageBtn.layer.borderWidth = 1
        fromLanguageBtn.layer.borderColor = UIColor(white: 0.9, alpha: 1).cgColor
        fromLanguageBtn.widthAnchor.constraint(equalToConstant: 80).isActive = true
        fromLanguageBtn.heightAnchor.constraint(equalToConstant: 32).isActive = true
        fromLanguageBtn.addTarget(self, action: #selector(handleFromLanguageSelect), for: .touchUpInside)
        
        let switchIcon = UIImageView(image: UIImage(systemName: "arrow.left.and.right"))
        switchIcon.tintColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0)
        switchIcon.contentMode = .scaleAspectFit
        switchIcon.widthAnchor.constraint(equalToConstant: 20).isActive = true
        
        toLanguageBtn = UIButton(type: .system)
        let toLang = worldLanguages[toLanguageIndex]
        toLanguageBtn.setTitle(String(toLang.prefix(10)), for: .normal)
        toLanguageBtn.setTitleColor(.black, for: .normal)
        toLanguageBtn.titleLabel?.font = .systemFont(ofSize: 14)
        toLanguageBtn.backgroundColor = .white
        toLanguageBtn.layer.cornerRadius = 16
        toLanguageBtn.layer.borderWidth = 1
        toLanguageBtn.layer.borderColor = UIColor(white: 0.9, alpha: 1).cgColor
        toLanguageBtn.widthAnchor.constraint(equalToConstant: 80).isActive = true
        toLanguageBtn.heightAnchor.constraint(equalToConstant: 32).isActive = true
        toLanguageBtn.addTarget(self, action: #selector(handleToLanguageSelect), for: .touchUpInside)
        
        translationSettingsBar.addArrangedSubview(transLabel)
        translationSettingsBar.addArrangedSubview(fromLanguageBtn)
        translationSettingsBar.addArrangedSubview(switchIcon)
        translationSettingsBar.addArrangedSubview(toLanguageBtn)
        
        translationSettingsBar.addArrangedSubview(toLanguageBtn)
        
        translationPreviewLabel = UILabel()
        translationPreviewLabel.font = .systemFont(ofSize: 15)
        translationPreviewLabel.textColor = .black
        translationPreviewLabel.numberOfLines = 2
        translationPreviewLabel.adjustsFontSizeToFitWidth = true
        translationPreviewLabel.minimumScaleFactor = 0.7
        translationPreviewLabel.translatesAutoresizingMaskIntoConstraints = false
        translationPreviewBar.addSubview(translationPreviewLabel)
        
        let actionsStack = UIStackView()
        actionsStack.axis = .horizontal
        actionsStack.spacing = 16
        actionsStack.translatesAutoresizingMaskIntoConstraints = false
        
        let insertBtn = UIButton(type: .system)
        insertBtn.setTitle("✓ Insert", for: .normal)
        insertBtn.setTitleColor(UIColor(red: 0.1, green: 0.5, blue: 1.0, alpha: 1.0), for: .normal)
        insertBtn.titleLabel?.font = .systemFont(ofSize: 14, weight: .bold)
        insertBtn.addTarget(self, action: #selector(handleInsertTranslation), for: .touchUpInside)
        
        let cancelBtn = UIButton(type: .system)
        cancelBtn.setImage(UIImage(systemName: "xmark"), for: .normal)
        cancelBtn.tintColor = .gray
        cancelBtn.addTarget(self, action: #selector(handleCancelTranslation), for: .touchUpInside)
        
        actionsStack.addArrangedSubview(insertBtn)
        actionsStack.addArrangedSubview(cancelBtn)
        translationPreviewBar.addSubview(actionsStack)
        
        NSLayoutConstraint.activate([
            translationPreviewLabel.leadingAnchor.constraint(equalTo: translationPreviewBar.leadingAnchor, constant: 12),
            translationPreviewLabel.centerYAnchor.constraint(equalTo: translationPreviewBar.centerYAnchor),
            translationPreviewLabel.trailingAnchor.constraint(equalTo: actionsStack.leadingAnchor, constant: -8),
            
            actionsStack.trailingAnchor.constraint(equalTo: translationPreviewBar.trailingAnchor, constant: -12),
            actionsStack.centerYAnchor.constraint(equalTo: translationPreviewBar.centerYAnchor)
        ])
        
        renderTopBannerContent()
    }
    
    private func renderTopBannerContent() {
        toolsBar.arrangedSubviews.forEach { $0.removeFromSuperview() }
        suggestionBar.arrangedSubviews.forEach { $0.removeFromSuperview() }
        recordingBar.arrangedSubviews.forEach { $0.removeFromSuperview() }
        suggestionButtons.removeAll()
        
        let theme = themes[currentThemeIndex]
        
        // --- TOOLS BAR ---
        
        // Left: Translate & Grammar
        let leftTools = UIStackView()
        leftTools.axis = .horizontal
        leftTools.spacing = 12
        leftTools.alignment = .center
        
        let transBtn = UIButton(type: .system)
        transBtn.setImage(UIImage(systemName: "character.book.closed.fill"), for: .normal)
        transBtn.tintColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0)
        transBtn.addTarget(self, action: #selector(executeTranslate), for: .touchUpInside)
        leftTools.addArrangedSubview(transBtn)
        translationButton = transBtn
        
        let grammarBtn = UIButton(type: .system)
        grammarBtn.setImage(UIImage(systemName: "text.badge.checkmark"), for: .normal)
        grammarBtn.tintColor = UIColor(red: 0.65, green: 0.35, blue: 0.98, alpha: 1.0)
        grammarBtn.addTarget(self, action: #selector(handleGrammar), for: .touchUpInside)
        leftTools.addArrangedSubview(grammarBtn)
        
        let clipboardBtn = UIButton(type: .system)
        clipboardBtn.setImage(UIImage(systemName: "doc.on.clipboard"), for: .normal)
        clipboardBtn.tintColor = UIColor(red: 0.2, green: 0.8, blue: 0.5, alpha: 1.0)
        clipboardBtn.addTarget(self, action: #selector(toggleClipboard), for: .touchUpInside)
        leftTools.addArrangedSubview(clipboardBtn)
        
        toolsBar.addArrangedSubview(leftTools)
        
        // Center: Mic & Emoji
        let centerTools = UIStackView()
        centerTools.axis = .horizontal
        centerTools.spacing = 16
        centerTools.alignment = .center
        
        let micContainer = UIView()
        micContainer.backgroundColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 0.15)
        micContainer.layer.cornerRadius = 18
        micContainer.translatesAutoresizingMaskIntoConstraints = false
        micContainer.widthAnchor.constraint(equalToConstant: 36).isActive = true
        micContainer.heightAnchor.constraint(equalToConstant: 36).isActive = true
        
        let micBtn = UIButton(type: .system)
        let micConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .bold)
        micBtn.setImage(UIImage(systemName: "mic.fill", withConfiguration: micConfig), for: .normal)
        micBtn.tintColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0)
        micBtn.addTarget(self, action: #selector(toggleDictation), for: .touchUpInside)
        micBtn.translatesAutoresizingMaskIntoConstraints = false
        micContainer.addSubview(micBtn)
        NSLayoutConstraint.activate([
            micBtn.centerXAnchor.constraint(equalTo: micContainer.centerXAnchor),
            micBtn.centerYAnchor.constraint(equalTo: micContainer.centerYAnchor)
        ])
        centerTools.addArrangedSubview(micContainer)
        aiDictateButton = micBtn
        
        toolsBar.addArrangedSubview(centerTools)
        
        // Right: Settings
        let rightTools = UIStackView()
        rightTools.axis = .horizontal
        rightTools.alignment = .center
        rightTools.spacing = 10
        
        let settingsBtn = UIButton(type: .system)
        let gearConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .medium)
        settingsBtn.setImage(UIImage(systemName: "gearshape", withConfiguration: gearConfig), for: .normal)
        settingsBtn.tintColor = UIColor(red: 0.45, green: 0.45, blue: 0.5, alpha: 1.0)
        settingsBtn.addTarget(self, action: #selector(toggleSettings), for: .touchUpInside)
        rightTools.addArrangedSubview(settingsBtn)
        
        let openAppBtn = UIButton(type: .system)
        let appConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .medium)
        openAppBtn.setImage(UIImage(systemName: "arrow.up.forward.app", withConfiguration: appConfig), for: .normal)
        openAppBtn.tintColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0)
        openAppBtn.addTarget(self, action: #selector(openDictateInHostApp), for: .touchUpInside)
        rightTools.addArrangedSubview(openAppBtn)
        
        toolsBar.addArrangedSubview(rightTools)
        
        // --- SUGGESTION BAR ---
        let wordsContainer = UIStackView()
        wordsContainer.axis = .horizontal
        wordsContainer.spacing = 0
        wordsContainer.distribution = .fillEqually
        wordsContainer.alignment = .center
        wordsContainer.translatesAutoresizingMaskIntoConstraints = false
        suggestionBar.addArrangedSubview(wordsContainer)
        wordsContainer.widthAnchor.constraint(equalTo: suggestionBar.widthAnchor).isActive = true
        
        for i in 0..<3 {
            let wordBtn = UIButton(type: .system)
            let word = i < wordSuggestions.count ? wordSuggestions[i] : ""
            wordBtn.setTitle(word, for: .normal)
            wordBtn.titleLabel?.font = .systemFont(ofSize: 15, weight: .regular)
            wordBtn.setTitleColor(theme.textColor, for: .normal)
            wordBtn.tag = i
            wordBtn.addTarget(self, action: #selector(handleSuggestionTap(_:)), for: .touchUpInside)
            wordsContainer.addArrangedSubview(wordBtn)
            suggestionButtons.append(wordBtn)
        }
        
        // --- RECORDING BAR ---
        let leftRecording = UIStackView()
        leftRecording.axis = .horizontal
        leftRecording.spacing = 8
        leftRecording.alignment = .center
        
        let recMicIcon = UIImageView(image: UIImage(systemName: "mic.fill"))
        recMicIcon.tintColor = .systemRed
        leftRecording.addArrangedSubview(recMicIcon)
        
        let recLabel = UILabel()
        recLabel.text = "Recording... "
        recLabel.font = .systemFont(ofSize: 15, weight: .semibold)
        recLabel.textColor = .systemRed
        leftRecording.addArrangedSubview(recLabel)
        
        recordingTimeLabel = UILabel()
        recordingTimeLabel?.text = "0:00"
        recordingTimeLabel?.font = .systemFont(ofSize: 15, weight: .regular)
        recordingTimeLabel?.textColor = .systemRed
        leftRecording.addArrangedSubview(recordingTimeLabel!)
        
        recordingBar.addArrangedSubview(leftRecording)
        
        let stopBtn = UIButton(type: .system)
        let stopConfig = UIImage.SymbolConfiguration(pointSize: 24, weight: .bold)
        stopBtn.setImage(UIImage(systemName: "stop.circle.fill", withConfiguration: stopConfig), for: .normal)
        stopBtn.tintColor = .systemRed
        stopBtn.addTarget(self, action: #selector(toggleDictation), for: .touchUpInside)
        recordingBar.addArrangedSubview(stopBtn)
        
        updateBannerVisibility()
    }
    
    private func updateBannerVisibility() {
        if isRecording {
            toolsBar.isHidden = true
            recordingBar.isHidden = false
        } else {
            recordingBar.isHidden = true
            toolsBar.isHidden = false
        }
        suggestionBar.isHidden = false
    }
    
    @objc private func updateTimerLabel() {
        audioDuration += 1
        let minutes = Int(audioDuration) / 60
        let seconds = Int(audioDuration) % 60
        recordingTimeLabel?.text = String(format: "%d:%02d", minutes, seconds)
    }
    
    private func updateSuggestionButtons() {
        for (i, btn) in suggestionButtons.enumerated() {
            btn.setTitle(i < wordSuggestions.count ? wordSuggestions[i] : "", for: .normal)
        }
    }
    
    @objc private func handleSuggestionTap(_ sender: UIButton) {
        let index = sender.tag
        guard index < wordSuggestions.count else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let word = wordSuggestions[index]
        // If there's a partial word being typed, delete it first
        if let before = textDocumentProxy.documentContextBeforeInput {
            let parts = before.components(separatedBy: .whitespacesAndNewlines)
            if let lastPart = parts.last, !lastPart.isEmpty {
                for _ in 0..<lastPart.count { textDocumentProxy.deleteBackward() }
            }
        }
        textDocumentProxy.insertText(word + " ")
        predictNextWords(after: word)
    }
    
    private func predictNextWords(after word: String = "") {
        let context = textDocumentProxy.documentContextBeforeInput ?? ""
        let hasTrailingSpace = context.hasSuffix(" ") || context.hasSuffix("\n")
        let lastWord = context.components(separatedBy: .whitespacesAndNewlines).filter({ !$0.isEmpty }).last?.lowercased() ?? ""
        
        var picked: [String] = []
        
        if !hasTrailingSpace && !lastWord.isEmpty {
            // Predict completions for current word
            let checker = UITextChecker()
            if let completions = checker.completions(forPartialWordRange: NSRange(location: 0, length: lastWord.utf16.count), in: lastWord, language: "en_US") {
                picked = Array(completions.prefix(3))
            }
            if picked.isEmpty {
                picked = [lastWord]
            }
        } else {
            // Predict next word based on last completed word
            let safeLastWord = hasTrailingSpace ? lastWord : ""
            let predictions: [String: [String]] = [
                "i": ["am", "will", "have", "can", "want", "think"],
                "the": ["best", "most", "new", "first", "last", "same"],
                "is": ["the", "a", "not", "very", "really", "just"],
                "it": ["is", "will", "can", "was", "has", "looks"],
                "am": ["fine", "good", "not", "very", "really", "so"],
                "you": ["are", "can", "have", "will", "know", "need"],
                "we": ["are", "will", "can", "have", "need", "should"],
                "they": ["are", "will", "have", "can", "do", "should"],
                "and": ["the", "a", "it", "we", "you", "is"],
                "in": ["the", "a", "this", "my", "your", "our"],
                "to": ["the", "be", "do", "go", "see", "get"],
                "a": ["great", "new", "good", "big", "lot", "few"],
                "have": ["a", "to", "been", "the", "some", "no"],
                "that": ["is", "was", "the", "it", "you", "we"],
                "this": ["is", "was", "the", "will", "can", "has"],
                "good": ["morning", "evening", "night", "luck", "job", "day"],
                "how": ["are", "is", "do", "can", "was", "much"],
                "what": ["is", "are", "do", "was", "the", "if"],
                "please": ["let", "help", "send", "tell", "give", "do"],
                "thank": ["you", "you!", "you so", "god", "you very", "you for"],
                "ok": ["sure", "great", "fine", "let's", "thanks", "good"],
                "": ["I", "The", "It", "We", "You", "Hello"]
            ]
            let options = predictions[safeLastWord] ?? predictions[""]!
            picked = Array(options.prefix(3))
        }
        
        wordSuggestions = picked.count >= 3 ? picked : (picked + ["the", "and", "for"]).prefix(3).map { $0 }
        updateSuggestionButtons()
    }
    
    // MARK: - State Router
    private func renderCurrentState() {
        contentContainer.subviews.forEach { $0.removeFromSuperview() }
        
        switch currentState {
        case .qwerty, .numbers:
            let keysView = buildKeysView()
            contentContainer.addSubview(keysView)
            keysView.frame = contentContainer.bounds
            keysView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            applyTheme()
        case .emoji:
            let emojiView = buildEmojiView()
            contentContainer.addSubview(emojiView)
            emojiView.frame = contentContainer.bounds
            emojiView.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        case .settings:
            let settingsView = buildSettingsView()
            contentContainer.addSubview(settingsView)
            settingsView.frame = contentContainer.bounds
            settingsView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        case .clipboard:
            let clipboardView = buildClipboardView()
            contentContainer.addSubview(clipboardView)
            clipboardView.frame = contentContainer.bounds
            clipboardView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        case .fullAccessPrompt:
            let promptView = buildFullAccessPromptView()
            contentContainer.addSubview(promptView)
            promptView.frame = contentContainer.bounds
            promptView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        case .micPermissionPrompt:
            let promptView = buildMicPermissionPromptView()
            contentContainer.addSubview(promptView)
            promptView.frame = contentContainer.bounds
            promptView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        }
    }
    
    // MARK: - Theme Engine
    private func applyTheme() {
        let theme = themes[currentThemeIndex]
        view.backgroundColor = theme.background
        
        for btn in keys {
            btn.setTitleColor(theme.textColor, for: .normal)
            btn.backgroundColor = theme.keyBackground
        }
        
        for btn in suggestionButtons {
            btn.setTitleColor(theme.textColor, for: .normal)
        }
    }
    
    // MARK: - Sub-View Builders
    private func buildKeysView() -> UIStackView {
        keys.removeAll()
        let layout = currentState == .numbers ? numberRows : (isUppercase ? uppercaseRows : lowercaseRows)
        let mainStack = UIStackView()
        mainStack.axis = .vertical
        mainStack.distribution = .fillEqually
        mainStack.spacing = 12 // Standard Apple keyboard spacing
        
        for (rowIndex, rowValues) in layout.enumerated() {
            let rowStack = UIStackView()
            rowStack.axis = .horizontal
            rowStack.spacing = 6
            rowStack.alignment = .fill
            
            if rowIndex == 0 || rowIndex == 1 {
                // Letter rows
                let innerStack = UIStackView()
                innerStack.axis = .horizontal
                innerStack.distribution = .fillEqually
                innerStack.spacing = 6
                
                for keyVal in rowValues {
                    let btn = createKey(value: keyVal)
                    innerStack.addArrangedSubview(btn)
                }
                
                if rowIndex == 1 {
                    // Add half-key-width spacers for middle row
                    let leftSpacer = UIView()
                    let rightSpacer = UIView()
                    rowStack.addArrangedSubview(leftSpacer)
                    rowStack.addArrangedSubview(innerStack)
                    rowStack.addArrangedSubview(rightSpacer)
                    leftSpacer.widthAnchor.constraint(equalTo: innerStack.arrangedSubviews.first!.widthAnchor, multiplier: 0.5).isActive = true
                    rightSpacer.widthAnchor.constraint(equalTo: leftSpacer.widthAnchor).isActive = true
                } else {
                    rowStack.addArrangedSubview(innerStack)
                }
            } else {
                // Bottom row with Shift/Delete
                let innerStack = UIStackView()
                innerStack.axis = .horizontal
                innerStack.distribution = .fillEqually
                innerStack.spacing = 6
                
                let shiftVal = rowValues.first!
                let shiftBtn = createKey(value: shiftVal)
                shiftBtn.widthAnchor.constraint(equalToConstant: 44).isActive = true
                rowStack.addArrangedSubview(shiftBtn)
                
                for keyVal in rowValues.dropFirst().dropLast() {
                    let btn = createKey(value: keyVal)
                    innerStack.addArrangedSubview(btn)
                }
                
                rowStack.addArrangedSubview(innerStack)
                
                let delVal = rowValues.last!
                let delBtn = createKey(value: delVal)
                delBtn.widthAnchor.constraint(equalToConstant: 44).isActive = true
                rowStack.addArrangedSubview(delBtn)
            }
            
            mainStack.addArrangedSubview(rowStack)
        }
        
        let bottomRow = UIStackView()
        bottomRow.axis = .horizontal
        bottomRow.spacing = 6
        bottomRow.alignment = .fill
        mainStack.addArrangedSubview(bottomRow)
        
        let toggleVal = currentState == .numbers ? "ABC" : "123"
        let toggleBtn = createKey(value: toggleVal)
        toggleBtn.widthAnchor.constraint(equalToConstant: 44).isActive = true
        bottomRow.addArrangedSubview(toggleBtn)
        
        let slashBtn = createKey(value: "/")
        slashBtn.widthAnchor.constraint(equalToConstant: 32).isActive = true
        bottomRow.addArrangedSubview(slashBtn)
        
        let emojiBtn = createKey(value: "EMOJI")
        emojiBtn.widthAnchor.constraint(equalToConstant: 36).isActive = true
        bottomRow.addArrangedSubview(emojiBtn)
        
        let spaceBtn = createKey(value: "SPACE")
        bottomRow.addArrangedSubview(spaceBtn)
        
        let commaBtn = createKey(value: ",")
        commaBtn.widthAnchor.constraint(equalToConstant: 32).isActive = true
        bottomRow.addArrangedSubview(commaBtn)
        
        let dotBtn = createKey(value: ".")
        dotBtn.widthAnchor.constraint(equalToConstant: 32).isActive = true
        bottomRow.addArrangedSubview(dotBtn)
        
        let returnBtn = createKey(value: "RETURN")
        returnBtn.widthAnchor.constraint(equalToConstant: 90).isActive = true
        bottomRow.addArrangedSubview(returnBtn)
        
        return mainStack
    }
    
    private func buildEmojiView() -> UIView {
        let container = UIView()
        
        let layout = UICollectionViewFlowLayout()
        layout.itemSize = CGSize(width: 44, height: 44)
        layout.minimumInteritemSpacing = 2
        layout.minimumLineSpacing = 2
        layout.sectionInset = UIEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        layout.headerReferenceSize = CGSize(width: view.frame.width, height: 30)
        
        emojiCollectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        emojiCollectionView.backgroundColor = themes[currentThemeIndex].background
        emojiCollectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "EmojiCell")
        emojiCollectionView.register(UICollectionReusableView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "Header")
        emojiCollectionView.dataSource = self
        emojiCollectionView.delegate = self
        emojiCollectionView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(emojiCollectionView)
        
        emojiCategoryBar = UIStackView()
        emojiCategoryBar.axis = .horizontal
        emojiCategoryBar.distribution = .equalSpacing
        emojiCategoryBar.backgroundColor = themes[currentThemeIndex].actionKeyBackground
        emojiCategoryBar.translatesAutoresizingMaskIntoConstraints = false
        
        let abcBtn = UIButton(type: .system)
        abcBtn.setTitle("ABC", for: .normal)
        abcBtn.setTitleColor(themes[currentThemeIndex].textColor, for: .normal)
        abcBtn.addTarget(self, action: #selector(toggleEmoji), for: .touchUpInside)
        emojiCategoryBar.addArrangedSubview(abcBtn)
        
        for (index, cat) in emojiCategories.enumerated() {
            let btn = UIButton(type: .system)
            let config = UIImage.SymbolConfiguration(pointSize: 14)
            btn.setImage(UIImage(systemName: cat.icon, withConfiguration: config), for: .normal)
            btn.tintColor = .gray
            btn.tag = index
            btn.addTarget(self, action: #selector(scrollToEmojiCategory(_:)), for: .touchUpInside)
            emojiCategoryBar.addArrangedSubview(btn)
        }
        
        let deleteBtn = UIButton(type: .system)
        deleteBtn.setImage(UIImage(systemName: "delete.backward"), for: .normal)
        deleteBtn.tintColor = themes[currentThemeIndex].textColor
        deleteBtn.addTarget(self, action: #selector(handleDeleteDown), for: .touchDown)
        deleteBtn.addTarget(self, action: #selector(stopDelete), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        emojiCategoryBar.addArrangedSubview(deleteBtn)
        
        container.addSubview(emojiCategoryBar)
        
        NSLayoutConstraint.activate([
            emojiCollectionView.topAnchor.constraint(equalTo: container.topAnchor),
            emojiCollectionView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            emojiCollectionView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            emojiCollectionView.bottomAnchor.constraint(equalTo: emojiCategoryBar.topAnchor),
            
            emojiCategoryBar.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            emojiCategoryBar.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            emojiCategoryBar.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            emojiCategoryBar.heightAnchor.constraint(equalToConstant: 40)
        ])
        
        return container
    }
    

    
    private func buildSettingsView() -> UIView {
        let theme = themes[currentThemeIndex]
        let container = UIView()
        container.backgroundColor = theme.background

        let header = UIStackView()
        header.axis = .horizontal
        header.alignment = .center
        header.distribution = .equalSpacing
        header.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = UILabel()
        titleLabel.text = "Keyboard Settings"
        titleLabel.textColor = theme.textColor
        titleLabel.font = .boldSystemFont(ofSize: 20)

        let doneBtn = UIButton(type: .system)
        doneBtn.setTitle("Done", for: .normal)
        doneBtn.titleLabel?.font = .boldSystemFont(ofSize: 16)
        doneBtn.setTitleColor(UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0), for: .normal)
        doneBtn.addTarget(self, action: #selector(toggleSettings), for: .touchUpInside)

        header.addArrangedSubview(titleLabel)
        header.addArrangedSubview(doneBtn)
        container.addSubview(header)

        let scroll = UIScrollView()
        scroll.showsVerticalScrollIndicator = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(scroll)

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        func makeCard() -> UIStackView {
            let card = UIStackView()
            card.axis = .vertical
            card.spacing = 12
            card.isLayoutMarginsRelativeArrangement = true
            card.layoutMargins = UIEdgeInsets(top: 14, left: 14, bottom: 14, right: 14)
            card.backgroundColor = theme.keyBackground
            card.layer.cornerRadius = 12
            return card
        }

        func makeSectionTitle(_ text: String) -> UILabel {
            let label = UILabel()
            label.text = text
            label.textColor = theme.textColor.withAlphaComponent(0.7)
            label.font = .systemFont(ofSize: 13, weight: .semibold)
            return label
        }

        func makeToggleRow(title: String, isOn: Bool, action: Selector) -> UIStackView {
            let row = UIStackView()
            row.axis = .horizontal
            row.alignment = .center
            row.distribution = .equalSpacing
            let label = UILabel()
            label.text = title
            label.textColor = theme.textColor
            label.font = .systemFont(ofSize: 16)
            let toggle = UISwitch()
            toggle.isOn = isOn
            toggle.onTintColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0)
            toggle.addTarget(self, action: action, for: .valueChanged)
            row.addArrangedSubview(label)
            row.addArrangedSubview(toggle)
            return row
        }

        // Appearance
        let appearanceCard = makeCard()
        appearanceCard.addArrangedSubview(makeSectionTitle("APPEARANCE"))
        let sizeSegment = UISegmentedControl(items: ["Medium", "Large"])
        sizeSegment.selectedSegmentIndex =
            keyboardHeightConstraint.constant >= CGFloat(KeyboardSharedConfig.keyboardSizeLarge) ? 1 : 0
        sizeSegment.addTarget(self, action: #selector(handleSizeChange(_:)), for: .valueChanged)
        appearanceCard.addArrangedSubview(sizeSegment)

        let shortThemeNames = ["Dark", "Light", "Neon", "Green"]
        let themeSegment = UISegmentedControl(items: shortThemeNames)
        themeSegment.selectedSegmentIndex = currentThemeIndex
        themeSegment.addTarget(self, action: #selector(handleThemeSegmentChange(_:)), for: .valueChanged)
        appearanceCard.addArrangedSubview(themeSegment)
        stack.addArrangedSubview(appearanceCard)

        // Typing
        let typingCard = makeCard()
        typingCard.addArrangedSubview(makeSectionTitle("TYPING"))
        typingCard.addArrangedSubview(
            makeToggleRow(
                title: "Auto-Correction",
                isOn: isAutocorrectionEnabled,
                action: #selector(autoCorrectToggled(_:))
            )
        )
        stack.addArrangedSubview(typingCard)

        // Translation
        let translationCard = makeCard()
        translationCard.addArrangedSubview(makeSectionTitle("TRANSLATION"))
        translationCard.addArrangedSubview(
            makeToggleRow(
                title: "Enable Translation",
                isOn: isTranslationEnabled,
                action: #selector(translationToggled(_:))
            )
        )

        let transHeader = UILabel()
        transHeader.text = "Default Languages"
        transHeader.textColor = theme.textColor
        transHeader.font = .systemFont(ofSize: 15, weight: .medium)
        transHeader.isHidden = !isTranslationEnabled
        translationCard.addArrangedSubview(transHeader)
        self.transHeaderLabel = transHeader

        fromLanguagePicker = UIPickerView()
        fromLanguagePicker.dataSource = self
        fromLanguagePicker.delegate = self
        fromLanguagePicker.tag = 1
        fromLanguagePicker.heightAnchor.constraint(equalToConstant: 120).isActive = true
        fromLanguagePicker.selectRow(fromLanguageIndex, inComponent: 0, animated: false)

        toLanguagePicker = UIPickerView()
        toLanguagePicker.dataSource = self
        toLanguagePicker.delegate = self
        toLanguagePicker.tag = 2
        toLanguagePicker.heightAnchor.constraint(equalToConstant: 120).isActive = true
        toLanguagePicker.selectRow(toLanguageIndex, inComponent: 0, animated: false)

        let pickersStack = UIStackView(arrangedSubviews: [fromLanguagePicker, toLanguagePicker])
        pickersStack.axis = .horizontal
        pickersStack.distribution = .fillEqually
        pickersStack.isHidden = !isTranslationEnabled
        translationCard.addArrangedSubview(pickersStack)
        self.pickersStackView = pickersStack
        stack.addArrangedSubview(translationCard)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            header.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            header.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),

            scroll.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 16),
            scroll.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            scroll.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            scroll.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),

            stack.topAnchor.constraint(equalTo: scroll.topAnchor),
            stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            stack.widthAnchor.constraint(equalTo: scroll.widthAnchor),
        ])

        return container
    }
    
    // MARK: - Actions (Navigation)
    @objc private func toggleEmoji() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        currentState = currentState == .emoji ? .qwerty : .emoji
    }
    
    @objc private func handleSizeChange(_ sender: UISegmentedControl) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let isMedium = sender.selectedSegmentIndex == 0
        KeyboardSharedConfig.persistKeyboardSize(isMedium: isMedium)

        if isFullPanelMode {
            return
        }

        keyboardHeightConstraint.constant = effectiveTypingHeight()
        UIView.animate(withDuration: 0.3) {
            self.view.layoutIfNeeded()
        }
    }

    @objc private func toggleSettings() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        switch currentState {
        case .settings:
            currentState = .qwerty
        case .fullAccessPrompt, .micPermissionPrompt:
            currentState = .settings
        default:
            currentState = .settings
        }
    }

    @objc private func handleThemeSegmentChange(_ sender: UISegmentedControl) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        currentThemeIndex = sender.selectedSegmentIndex
        KeyboardSharedConfig.persistThemeIndex(currentThemeIndex)
        if isFullPanelMode {
            renderCurrentState()
        } else {
            currentState = .qwerty
        }
    }

    @objc private func translationToggled(_ sender: UISwitch) {
        isTranslationEnabled = sender.isOn
        KeyboardSharedConfig.persistTranslationEnabled(isTranslationEnabled)
        applyTranslationLayout(animated: true)
        if isFullPanelMode {
            renderCurrentState()
        }
    }

    @objc private func autoCorrectToggled(_ sender: UISwitch) {
        isAutocorrectionEnabled = sender.isOn
        KeyboardSharedConfig.persistAutoCorrectionEnabled(isAutocorrectionEnabled)
        if isAutocorrectionEnabled { textDidChange(nil) }
    }
    
    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        textDidChangeDebounced()
        predictNextWords()
        if isAutocorrectionEnabled {
            if let text = textDocumentProxy.documentContextBeforeInput, !text.trimmingCharacters(in: .whitespaces).isEmpty {
                correctionLabel?.text = "✨ Fix"
                correctionLabel?.textColor = UIColor(red: 0.65, green: 0.35, blue: 0.98, alpha: 1.0)
                correctionLabel?.isUserInteractionEnabled = true
            } else {
                correctionLabel?.text = "Grammar"
                correctionLabel?.textColor = .gray
                correctionLabel?.isUserInteractionEnabled = false
            }
        }
        updateBannerVisibility()
    }
    
    // MARK: - Actions (Typing)
    private func createIconButton(systemName: String, action: Selector) -> UIButton {
        let btn = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        let image = UIImage(systemName: systemName, withConfiguration: config)
        btn.setImage(image, for: .normal)
        btn.tintColor = UIColor(red: 0.6, green: 0.6, blue: 0.65, alpha: 1.0)
        btn.addTarget(self, action: action, for: .touchUpInside)
        return btn
    }
    
    private func createKey(value: String) -> UIButton {
        let btn = UIButton(type: .system)
        btn.layer.cornerRadius = 6
        btn.layer.shadowColor = UIColor.black.cgColor
        btn.layer.shadowOffset = CGSize(width: 0, height: 1)
        btn.layer.shadowRadius = 0
        btn.layer.shadowOpacity = 0.3
        
        switch value {
        case "SHIFT":
            btn.setImage(UIImage(systemName: isUppercase ? (capsLock ? "capslock.fill" : "shift.fill") : "shift"), for: .normal)
            btn.addTarget(self, action: #selector(handleShift), for: .touchUpInside)
            shiftButton = btn
        case "DELETE":
            btn.setImage(UIImage(systemName: "delete.backward"), for: .normal)
            btn.addTarget(self, action: #selector(handleDeleteDown), for: .touchDown)
            btn.addTarget(self, action: #selector(stopDelete), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        case "ABC", "123":
            btn.setTitle(value, for: .normal)
            btn.titleLabel?.font = .systemFont(ofSize: 14)
            btn.addTarget(self, action: #selector(handleNumbersToggle), for: .touchUpInside)
        case "SPACE":
            btn.setTitle("space", for: .normal)
            btn.titleLabel?.font = .systemFont(ofSize: 15)
            btn.addTarget(self, action: #selector(handleSpace), for: .touchUpInside)
        case "RETURN":
            btn.setTitle("return", for: .normal)
            btn.titleLabel?.font = .systemFont(ofSize: 15)
            btn.addTarget(self, action: #selector(handleReturn), for: .touchUpInside)
        case "MIC":
            let micConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
            btn.setImage(UIImage(systemName: "mic", withConfiguration: micConfig), for: .normal)
            btn.tintColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0)
            btn.addTarget(self, action: #selector(toggleDictation), for: .touchUpInside)
            aiDictateButton = btn
        case "EMOJI":
            let emojiConfig = UIImage.SymbolConfiguration(pointSize: 16, weight: .medium)
            btn.setImage(UIImage(systemName: "face.smiling", withConfiguration: emojiConfig), for: .normal)
            btn.tintColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0)
            btn.addTarget(self, action: #selector(toggleEmoji), for: .touchUpInside)

        default:
            btn.setTitle(value, for: .normal)
            btn.titleLabel?.font = .systemFont(ofSize: 22, weight: .regular)
            btn.addTarget(self, action: #selector(handleKeyTap(_:)), for: .touchUpInside)
            keys.append(btn)
            
            let letters = ["q","w","e","r","t","y","u","i","o","p", "Q","W","E","R","T","Y","U","I","O","P"]
            if letters.contains(value) {
                let number = String(letters.firstIndex(of: value)! % 10 + 1).replacingOccurrences(of: "10", with: "0")
                let numLabel = UILabel()
                numLabel.text = number
                numLabel.font = .systemFont(ofSize: 10, weight: .medium)
                numLabel.textColor = .gray
                numLabel.translatesAutoresizingMaskIntoConstraints = false
                btn.addSubview(numLabel)
                NSLayoutConstraint.activate([
                    numLabel.topAnchor.constraint(equalTo: btn.topAnchor, constant: 2),
                    numLabel.trailingAnchor.constraint(equalTo: btn.trailingAnchor, constant: -4)
                ])
            }
        }
        return btn
    }
    
    @objc private func handleKeyTap(_ sender: UIButton) {
        guard let title = sender.title(for: .normal) else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        
        if title == "." || title == "," || title == "!" || title == "?" || title == "/" {
            attemptAutoCorrection()
        }
        
        textDocumentProxy.insertText(title)
        textDidChangeDebounced()
        
        if isUppercase && !capsLock {
            isUppercase = false
            shiftButton?.setImage(UIImage(systemName: "shift"), for: .normal)
            updateKeyTitles()
        }
    }
    
    private func updateKeyTitles() {
        let layout = isUppercase ? uppercaseRows : lowercaseRows
        var keyIndex = 0
        for row in layout {
            for val in row {
                if !["SHIFT", "DELETE", "ABC", "123"].contains(val) {
                    if keyIndex < keys.count {
                        keys[keyIndex].setTitle(val, for: .normal)
                        keyIndex += 1
                    }
                }
            }
        }
    }
    
    @objc private func handleShift() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let now = Date()
        if now.timeIntervalSince(lastShiftTap) < 0.3 {
            handleCapsLock()
        } else {
            capsLock = false
            isUppercase.toggle()
            shiftButton?.setImage(UIImage(systemName: isUppercase ? "shift.fill" : "shift"), for: .normal)
            updateKeyTitles()
        }
        lastShiftTap = now
    }
    
    @objc private func handleCapsLock() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        capsLock = true
        isUppercase = true
        shiftButton?.setImage(UIImage(systemName: "capslock.fill"), for: .normal)
        updateKeyTitles()
    }
    
    @objc private func handleNumbersToggle() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        currentState = currentState == .numbers ? .qwerty : .numbers
    }
    
    @objc private func handleSpace() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        attemptAutoCorrection()
        textDocumentProxy.insertText(" ")
        textDidChangeDebounced()
    }
    
    @objc private func handleReturn() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        attemptAutoCorrection()
        textDocumentProxy.insertText("\n")
        textDidChangeDebounced()
    }
    
    private func attemptAutoCorrection() {
        guard isAutocorrectionEnabled,
              let context = textDocumentProxy.documentContextBeforeInput,
              let lastWord = context.components(separatedBy: .whitespacesAndNewlines).last,
              !lastWord.isEmpty else { return }
        
        let checker = UITextChecker()
        let range = NSRange(location: 0, length: lastWord.utf16.count)
        let misspelledRange = checker.rangeOfMisspelledWord(in: lastWord, range: range, startingAt: 0, wrap: false, language: "en_US")
        
        if misspelledRange.location != NSNotFound,
           let guesses = checker.guesses(forWordRange: misspelledRange, in: lastWord, language: "en_US"),
           let bestGuess = guesses.first {
            
            for _ in 0..<lastWord.count {
                textDocumentProxy.deleteBackward()
            }
            textDocumentProxy.insertText(bestGuess)
        }
    }
    
    @objc private func handleDeleteDown() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        textDocumentProxy.deleteBackward()
        textDidChangeDebounced()
        
        deleteTimer?.invalidate()
        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            self?.startContinuousDelete()
        }
    }
    
    private func startContinuousDelete() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        deleteTimer?.invalidate()
        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.textDocumentProxy.deleteBackward()
            self?.textDidChangeDebounced()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
    
    @objc private func stopDelete() {
        deleteTimer?.invalidate()
        deleteTimer = nil
        textDidChangeDebounced()
    }
    
    private func textDidChangeDebounced() {
        translationDebounceTimer?.invalidate()
        if isTranslationEnabled {
            translationDebounceTimer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: false) { [weak self] _ in
                self?.autoTranslateCurrentText()
            }
        }
    }
    
    private func autoTranslateCurrentText() {
        guard KeyboardSharedConfig.hasGeminiApiKey() else {
            translationPreviewLabel.text = "Add Gemini API key in Type Easy app → Settings"
            return
        }
        guard let text = textDocumentProxy.documentContextBeforeInput, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            translationPreviewLabel.text = ""
            return 
        }
        
        translationPreviewLabel.text = "Translating..."
        
        let fromLang = worldLanguages[fromLanguageIndex]
        let toLang = worldLanguages[toLanguageIndex]
        let fromLangStr = fromLang == "Auto-Detect" ? "its original language" : fromLang
        let prompt = "You are a highly accurate professional translator. Translate the following text from \(fromLangStr) to \(toLang). Ensure the translation is perfectly accurate, grammatically correct, natural-sounding, and preserves the original tone. Return ONLY the final translated text without any quotes, annotations, or explanations:\n\n\(text)"
        
        processTextWithGemini(prompt: prompt, originalTextLength: text.count, button: translationButton!, originalColor: UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0), showPreview: true)
    }
    
    // MARK: - Picker View Delegate
    func numberOfComponents(in pickerView: UIPickerView) -> Int { return 1 }
    func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int { return worldLanguages.count }
    func pickerView(_ pickerView: UIPickerView, viewForRow row: Int, forComponent component: Int, reusing view: UIView?) -> UIView {
        let label = (view as? UILabel) ?? UILabel()
        label.text = worldLanguages[row]
        label.textAlignment = .center
        label.textColor = themes[currentThemeIndex].textColor
        label.font = .systemFont(ofSize: 16)
        return label
    }
    func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        if pickerView.tag == 1 { fromLanguageIndex = row }
        if pickerView.tag == 2 { toLanguageIndex = row }
    }
    
    // MARK: - Collection View Delegate (Emoji)
    func numberOfSections(in collectionView: UICollectionView) -> Int { return emojiCategories.count }
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { return emojiCategories[section].emojis.count }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "EmojiCell", for: indexPath)
        cell.contentView.subviews.forEach { $0.removeFromSuperview() }
        let label = UILabel(frame: cell.bounds)
        label.text = emojiCategories[indexPath.section].emojis[indexPath.item]
        label.textAlignment = .center
        label.font = .systemFont(ofSize: 32)
        cell.contentView.addSubview(label)
        return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        textDocumentProxy.insertText(emojiCategories[indexPath.section].emojis[indexPath.item])
    }
    
    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "Header", for: indexPath)
        header.subviews.forEach { $0.removeFromSuperview() }
        let label = UILabel(frame: CGRect(x: 10, y: 0, width: header.bounds.width, height: 30))
        label.text = emojiCategories[indexPath.section].name
        label.textColor = .gray
        label.font = .boldSystemFont(ofSize: 14)
        header.addSubview(label)
        return header
    }
    
    @objc private func scrollToEmojiCategory(_ sender: UIButton) {
        let index = sender.tag
        emojiCollectionView.scrollToItem(at: IndexPath(item: 0, section: index), at: .top, animated: true)
    }
    
    // MARK: - AI Features
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
    }
    
    @objc private func executeTranslate(_ sender: UIButton) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if requiresFullAccess(for: "translate") { return }
        guard let text = textDocumentProxy.documentContextBeforeInput, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        translationPreviewLabel.text = "Translating..."
        
        let fromLang = worldLanguages[fromLanguageIndex]
        let toLang = worldLanguages[toLanguageIndex]
        let fromLangStr = fromLang == "Auto-Detect" ? "its original language" : fromLang
        let prompt = "You are a highly accurate professional translator. Translate the following text from \(fromLangStr) to \(toLang). Ensure the translation is perfectly accurate, grammatically correct, natural-sounding, and preserves the original tone. Return ONLY the final translated text without any quotes, annotations, or explanations:\n\n\(text)"
        
        currentState = .qwerty
        processTextWithGemini(prompt: prompt, originalTextLength: text.count, button: sender, originalColor: UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0), showPreview: true)
    }
    
    @objc private func handleGrammar(_ sender: UIButton) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if requiresFullAccess(for: "grammar") { return }
        guard let text = textDocumentProxy.documentContextBeforeInput, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        let prompt = "Fix all grammar and spelling errors in the following text. Return ONLY the corrected text without quotes. If there are no errors, return the original exactly:\n\n\(text)"
        processTextWithGemini(prompt: prompt, originalTextLength: text.count, button: sender, originalColor: UIColor(red: 0.65, green: 0.35, blue: 0.98, alpha: 1.0))
    }
    
    private func processTextWithGemini(prompt: String, originalTextLength: Int, button: UIButton, originalColor: UIColor, showPreview: Bool = false) {
        button.tintColor = .gray
        button.isUserInteractionEnabled = false

        guard KeyboardSharedConfig.hasGeminiApiKey() else {
            button.tintColor = originalColor
            button.isUserInteractionEnabled = true
            if showPreview {
                showTranslationPreview(text: "Add Gemini API key in Type Easy app → Settings", originalLength: originalTextLength)
            }
            return
        }
        
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(getGeminiAPIKey())") else { return }
        
        let json: [String: Any] = [
            "contents": [["parts": [["text": prompt]]]],
            "generationConfig": ["temperature": 0.1]
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: json)
        
        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                button.tintColor = originalColor
                button.isUserInteractionEnabled = true
                
                guard let data = data, error == nil else {
                    if showPreview { self?.showTranslationPreview(text: "Error: Network issue", originalLength: originalTextLength) }
                    return
                }
                
                if let jsonResponse = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let candidates = jsonResponse["candidates"] as? [[String: Any]],
                   let first = candidates.first,
                   let content = first["content"] as? [String: Any],
                   let parts = content["parts"] as? [[String: Any]],
                   let newText = parts.first?["text"] as? String {
                    
                    let cleaned = newText.trimmingCharacters(in: .whitespacesAndNewlines)
                    
                    if !self!.clipboardHistory.contains(cleaned) {
                        self?.clipboardHistory.insert(cleaned, at: 0)
                    }
                    
                    if showPreview {
                        self?.showTranslationPreview(text: cleaned, originalLength: originalTextLength)
                    } else {
                        for _ in 0..<originalTextLength { self?.textDocumentProxy.deleteBackward() }
                        self?.textDocumentProxy.insertText(cleaned)
                    }
                } else if let jsonResponse = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let errorObj = jsonResponse["error"] as? [String: Any],
                          let msg = errorObj["message"] as? String {
                    if showPreview { self?.showTranslationPreview(text: "API Error: \(msg)", originalLength: originalTextLength) }
                } else {
                    if showPreview { self?.showTranslationPreview(text: "Error: Could not parse translation.", originalLength: originalTextLength) }
                }
            }
        }
        task.resume()
    }
    
    private func showTranslationPreview(text: String, originalLength: Int) {
        pendingTranslatedText = text
        pendingTranslatedTextLength = originalLength
        translationPreviewLabel.text = text
    }

    @objc private func handleInsertTranslation() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if let text = pendingTranslatedText {
            for _ in 0..<pendingTranslatedTextLength { textDocumentProxy.deleteBackward() }
            textDocumentProxy.insertText(text)
        }
        hideTranslationPreview()
    }
    
    @objc private func handleCancelTranslation() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        hideTranslationPreview()
    }
    
    private func hideTranslationPreview() {
        pendingTranslatedText = nil
        translationPreviewLabel.text = ""
        textDocumentProxy.insertText(" ")
        for _ in 0..<1 { textDocumentProxy.deleteBackward() } // Trigger context update safely
    }
    
    // MARK: - Translation Settings Handlers
    
    @objc private func handleFromLanguageSelect() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        showLanguagePicker(isFrom: true)
    }
    
    @objc private func handleToLanguageSelect() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        showLanguagePicker(isFrom: false)
    }
    
    private func showLanguagePicker(isFrom: Bool) {
        let pickerContainer = UIView()
        pickerContainer.backgroundColor = themes[currentThemeIndex].background
        pickerContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(pickerContainer)
        
        NSLayoutConstraint.activate([
            pickerContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            pickerContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            pickerContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            pickerContainer.topAnchor.constraint(equalTo: toolsBar.bottomAnchor)
        ])
        
        let header = UIView()
        header.backgroundColor = themes[currentThemeIndex].keyBackground
        header.translatesAutoresizingMaskIntoConstraints = false
        pickerContainer.addSubview(header)
        
        let doneBtn = UIButton(type: .system)
        doneBtn.setTitle("Done", for: .normal)
        doneBtn.titleLabel?.font = .boldSystemFont(ofSize: 16)
        doneBtn.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(doneBtn)
        
        let picker = UIPickerView()
        picker.dataSource = self
        picker.delegate = self
        picker.tag = isFrom ? 1 : 2
        picker.translatesAutoresizingMaskIntoConstraints = false
        picker.selectRow(isFrom ? fromLanguageIndex : toLanguageIndex, inComponent: 0, animated: false)
        pickerContainer.addSubview(picker)
        
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: pickerContainer.topAnchor),
            header.leadingAnchor.constraint(equalTo: pickerContainer.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: pickerContainer.trailingAnchor),
            header.heightAnchor.constraint(equalToConstant: 44),
            
            doneBtn.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -16),
            doneBtn.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            
            picker.topAnchor.constraint(equalTo: header.bottomAnchor),
            picker.leadingAnchor.constraint(equalTo: pickerContainer.leadingAnchor),
            picker.trailingAnchor.constraint(equalTo: pickerContainer.trailingAnchor),
            picker.bottomAnchor.constraint(equalTo: pickerContainer.bottomAnchor)
        ])
        
        // Use a block or target-action to dismiss
        doneBtn.addAction(UIAction { [weak self, weak pickerContainer] _ in
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            pickerContainer?.removeFromSuperview()
            
            if let self = self {
                let fromLang = self.worldLanguages[self.fromLanguageIndex]
                let toLang = self.worldLanguages[self.toLanguageIndex]
                self.fromLanguageBtn.setTitle(String(fromLang.prefix(10)), for: .normal)
                self.toLanguageBtn.setTitle(String(toLang.prefix(10)), for: .normal)
                KeyboardSharedConfig.persistLanguageCodes(fromIndex: self.fromLanguageIndex, toIndex: self.toLanguageIndex)
            }
        }, for: .touchUpInside)
    }
    
    // MARK: - Dictation
    @objc private func toggleDictation() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        if !hasFullAccess {
            logMic("toggleDictation blocked: fullAccess=false")
            currentState = .fullAccessPrompt
            return
        }

        if isRecording {
            stopDictation()
        } else if !isStartingRecording {
            checkPermissionAndStartDictation()
        }
    }

    private func checkPermissionAndStartDictation() {
        logAudioDiagnostics("checkPermissionAndStartDictation")
        switch currentRecordPermission() {
        case .granted:
            startDictation()
        case .denied, .undetermined:
            requestRecordPermission { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.logMic("requestRecordPermission granted=\(granted)")
                    if granted {
                        KeyboardSharedConfig.markMicrophonePermissionGranted()
                        self.startDictation()
                    } else {
                        self.captureRecordingDebugSnapshot(reason: "mic_permission_denied")
                        self.showMicrophonePermissionDeniedAlert()
                    }
                }
            }
        }
    }

    /// Inline keyboard capture path. Start with PCM/WAV because AAC/M4A can prepare successfully
    /// inside a keyboard extension and still fail at record() on some active routes.
    private func startDictation() {
        guard !isRecording, !isStartingRecording else { return }
        isStartingRecording = true
        logAudioDiagnostics("startDictation:enter")

        ensureBuiltInMicrophoneSelected()
        if startDictationWithFallbacks() {
            beginRecordingUI()
            return
        }

        let session = AVAudioSession.sharedInstance()
        handleRecordingStartFailure(
            reason: "record_returned_false",
            extra: "sampleRate=\(session.sampleRate) url=\(audioFileURL?.path ?? "none") lastAttempt=\(lastRecordingFailureReason)"
        )
    }

    private func stopDictation() {
        guard isRecording else { return }

        audioRecorder?.stop()
        endRecordingUI()
        isStartingRecording = false

        displayLink?.invalidate()
        displayLink = nil

        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)

        guard let url = audioFileURL else { return }

        let fileSize = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.intValue ?? 0
        let elapsed = recordingStartTime.map { Date().timeIntervalSince($0) } ?? 0
        recordingStartTime = nil

        if fileSize > 200 && elapsed >= 0.4 {
            logMic("stopDictation fileSize=\(fileSize) elapsed=\(String(format: "%.2f", elapsed))s → transcribe")
            transcribeRecording(fileURL: url)
        } else {
            logMic("stopDictation too short/empty fileSize=\(fileSize) elapsed=\(String(format: "%.2f", elapsed))s")
            cleanupRecordingFile(at: url)
            resetMicIcon()
        }
    }

    /// Android cloud path: backend /voice/transcribe first, Gemini fallback.
    private func transcribeRecording(fileURL: URL) {
        aiDictateButton?.setImage(UIImage(systemName: "hourglass"), for: .normal)
        aiDictateButton?.tintColor = UIColor(red: 0.65, green: 0.35, blue: 0.98, alpha: 1.0)

        let useBackendFirst = !KeyboardSharedConfig.isInternalTranscribeEnabled() || KeyboardSharedConfig.hasVoiceBaseUrl()
        if useBackendFirst {
            transcribeAudioWithBackend(fileURL: fileURL) { [weak self] success in
                guard let self else { return }
                if !success, KeyboardSharedConfig.hasGeminiApiKey() {
                    self.logMic("backend failed → Gemini fallback")
                    self.transcribeAudioWithGemini(fileURL: fileURL)
                } else if !success {
                    self.resetMicIcon()
                    self.showDictationEnvironmentHelp()
                }
            }
        } else if KeyboardSharedConfig.hasGeminiApiKey() {
            transcribeAudioWithGemini(fileURL: fileURL)
        } else {
            transcribeAudioWithBackend(fileURL: fileURL) { [weak self] success in
                if success == false {
                    self?.resetMicIcon()
                    self?.showDictationEnvironmentHelp()
                }
            }
        }
    }

    private func transcribeAudioWithBackend(fileURL: URL, completion: @escaping (Bool) -> Void) {
        let baseUrl = KeyboardSharedConfig.voiceTranscribeBaseUrl()
        let language = KeyboardSharedConfig.transcriptionLanguageCode()
        logMic("uploading to \(baseUrl)/voice/transcribe language=\(language)")

        KeyboardVoiceTranscribeClient.transcribeFile(
            baseUrl: baseUrl,
            audioFileURL: fileURL,
            language: language
        ) { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                self.cleanupRecordingFile(at: fileURL)
                self.resetMicIcon()

                switch result {
                case let .success(text):
                    self.logMic("backend transcript length=\(text.count)")
                    self.textDocumentProxy.insertText(text + " ")
                    if !self.clipboardHistory.contains(text) {
                        self.clipboardHistory.insert(text, at: 0)
                    }
                    completion(true)
                case let .failure(error):
                    self.logMic("backend transcribe failed: \(error.localizedDescription)")
                    completion(false)
                }
            }
        }
    }
    
    @objc private func updateVoiceGraph() {
        // Voice graph removed — mic button tint reflects recording state.
    }
    
    private func transcribeAudioWithGemini(fileURL: URL) {
        aiDictateButton?.setImage(UIImage(systemName: "hourglass"), for: .normal)
        aiDictateButton?.tintColor = UIColor(red: 0.65, green: 0.35, blue: 0.98, alpha: 1.0)

        guard KeyboardSharedConfig.hasGeminiApiKey() else {
            logMic("Gemini key missing")
            resetMicIcon()
            showDictationEnvironmentHelp()
            return
        }
        
        guard let audioData = try? Data(contentsOf: fileURL) else {
            logMic("could not read audio file for Gemini")
            resetMicIcon()
            return
        }
        
        let base64String = audioData.base64EncodedString()
        
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(getGeminiAPIKey())") else {
            resetMicIcon()
            return
        }
        
        let persona = KeyboardSharedConfig.activePersona()
        
        let json: [String: Any] = [
            "contents": [[
                "parts": [
                    ["text": persona],
                    ["inlineData": ["mimeType": recordingMimeType, "data": base64String]]
                ]
            ]],
            "generationConfig": ["temperature": 0.0]
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: json)
        
        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self else { return }
                self.cleanupRecordingFile(at: fileURL)
                self.resetMicIcon()
                
                guard let data = data, error == nil else {
                    self.logMic("Gemini network error: \(error?.localizedDescription ?? "unknown")")
                    return
                }
                
                if let jsonResponse = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let candidates = jsonResponse["candidates"] as? [[String: Any]],
                   let first = candidates.first,
                   let content = first["content"] as? [String: Any],
                   let parts = content["parts"] as? [[String: Any]],
                   let newText = parts.first?["text"] as? String {
                    
                    let cleaned = newText.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !cleaned.isEmpty {
                        self.logMic("Gemini transcript length=\(cleaned.count)")
                        self.textDocumentProxy.insertText(cleaned + " ")
                        
                        if !self.clipboardHistory.contains(cleaned) {
                            self.clipboardHistory.insert(cleaned, at: 0)
                        }
                    } else {
                        self.logMic("Gemini returned empty transcript")
                    }
                } else if let jsonResponse = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    if let errorObj = jsonResponse["error"] as? [String: Any], let msg = errorObj["message"] as? String {
                        self.logMic("Gemini API error: \(msg)")
                    } else {
                        self.logMic("Gemini parse error")
                    }
                } else {
                    self.logMic("Gemini invalid response data")
                }
            }
        }
        task.resume()
    }
    
    private func resetMicIcon() {
        aiDictateButton?.setImage(UIImage(systemName: "mic"), for: .normal)
        aiDictateButton?.tintColor = themes[currentThemeIndex].textColor
    }
    
    private func openURLWithResponderChain(url: URL) {
        var responder: UIResponder? = self
        while responder != nil {
            if let application = responder as? NSObject {
                let modernSelector = sel_registerName("openURL:options:completionHandler:")
                if application.responds(to: modernSelector) {
                    if let methodIMP = application.method(for: modernSelector) {
                        typealias OpenMethod = @convention(c) (NSObject, Selector, NSURL, NSDictionary, ((Bool) -> Void)?) -> Void
                        let method = unsafeBitCast(methodIMP, to: OpenMethod.self)
                        method(application, modernSelector, url as NSURL, NSDictionary(), nil)
                        return
                    }
                }
                
                let legacySelector = sel_registerName("openURL:")
                if application.responds(to: legacySelector) {
                    application.perform(legacySelector, with: url)
                    return
                }
            }
            responder = responder?.next
        }
    }
    
    @objc private func toggleClipboard() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        currentState = currentState == .clipboard ? .qwerty : .clipboard
    }
    
    private func buildClipboardView() -> UIView {
        let container = UIView()
        container.backgroundColor = themes[currentThemeIndex].background
        
        let header = UILabel()
        header.text = "Clipboard History"
        header.font = .systemFont(ofSize: 16, weight: .bold)
        header.textColor = themes[currentThemeIndex].textColor
        header.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(header)
        
        let closeBtn = UIButton(type: .system)
        closeBtn.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
        closeBtn.tintColor = .gray
        closeBtn.addTarget(self, action: #selector(toggleClipboard), for: .touchUpInside)
        closeBtn.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(closeBtn)
        
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(scrollView)
        
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)
        
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
            header.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            
            closeBtn.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            closeBtn.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            
            scrollView.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 12),
            scrollView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -16),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -32)
        ])
        
        if clipboardHistory.isEmpty {
            let emptyLabel = UILabel()
            emptyLabel.text = "No translated text yet."
            emptyLabel.textColor = .gray
            emptyLabel.font = .systemFont(ofSize: 14)
            emptyLabel.textAlignment = .center
            stack.addArrangedSubview(emptyLabel)
        } else {
            for (index, text) in clipboardHistory.enumerated() {
                var config = UIButton.Configuration.filled()
                config.title = text
                config.baseBackgroundColor = themes[currentThemeIndex].keyBackground
                config.baseForegroundColor = themes[currentThemeIndex].textColor
                config.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12)
                let itemBtn = UIButton(configuration: config)
                itemBtn.titleLabel?.font = .systemFont(ofSize: 15)
                itemBtn.titleLabel?.numberOfLines = 0
                itemBtn.contentHorizontalAlignment = .left
                itemBtn.tag = index
                itemBtn.addTarget(self, action: #selector(handleClipboardTap(_:)), for: .touchUpInside)
                stack.addArrangedSubview(itemBtn)
            }
        }
        
        return container
    }
    
    @objc private func handleClipboardTap(_ sender: UIButton) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let text = clipboardHistory[sender.tag]
        textDocumentProxy.insertText(text)
        toggleClipboard()
    }
    
    // MARK: - Full-panel overlays (settings, permissions)

    private func buildFullPanelOverlay(
        iconName: String,
        title: String,
        steps: [String],
        showDictateInAppButton: Bool,
        showRecheckButton: Bool = false,
        showOpenKeyboardSettingsButton: Bool = false,
        showOpenAppSettingsButton: Bool = false,
        debugDetail: String? = nil
    ) -> UIView {
        let theme = themes[currentThemeIndex]
        let container = UIView()
        container.backgroundColor = theme.background

        let scroll = UIScrollView()
        scroll.showsVerticalScrollIndicator = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(scroll)

        let card = UIView()
        card.backgroundColor = theme.keyBackground
        card.layer.cornerRadius = 14
        card.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(card)

        let iconBg = UIView()
        iconBg.backgroundColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 0.15)
        iconBg.layer.cornerRadius = 28
        iconBg.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(iconBg)

        let iconView = UIImageView(image: UIImage(systemName: iconName))
        iconView.tintColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0)
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconBg.addSubview(iconView)

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.textColor = theme.textColor
        titleLabel.font = .boldSystemFont(ofSize: 17)
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(titleLabel)

        let stepsStack = UIStackView()
        stepsStack.axis = .vertical
        stepsStack.spacing = 10
        stepsStack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stepsStack)

        for (index, step) in steps.enumerated() {
            let row = UIStackView()
            row.axis = .horizontal
            row.alignment = .top
            row.spacing = 10

            let badge = UILabel()
            badge.text = "\(index + 1)"
            badge.textAlignment = .center
            badge.font = .boldSystemFont(ofSize: 12)
            badge.textColor = .white
            badge.backgroundColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0)
            badge.layer.cornerRadius = 11
            badge.layer.masksToBounds = true
            badge.widthAnchor.constraint(equalToConstant: 22).isActive = true
            badge.heightAnchor.constraint(equalToConstant: 22).isActive = true

            let text = UILabel()
            text.text = step
            text.textColor = theme.textColor.withAlphaComponent(0.85)
            text.font = .systemFont(ofSize: 14)
            text.numberOfLines = 0

            row.addArrangedSubview(badge)
            row.addArrangedSubview(text)
            stepsStack.addArrangedSubview(row)
        }

        if let debugDetail, !debugDetail.isEmpty {
            let debugLabel = UILabel()
            debugLabel.text = "Debug:\n\(debugDetail)"
            debugLabel.textColor = theme.textColor.withAlphaComponent(0.65)
            debugLabel.font = .monospacedSystemFont(ofSize: 10, weight: .regular)
            debugLabel.numberOfLines = 0
            debugLabel.backgroundColor = theme.background.withAlphaComponent(0.35)
            debugLabel.layer.cornerRadius = 8
            debugLabel.layer.masksToBounds = true
            debugLabel.translatesAutoresizingMaskIntoConstraints = false
            stepsStack.addArrangedSubview(debugLabel)
        }

        let footer = UIStackView()
        footer.axis = .vertical
        footer.spacing = 10
        footer.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(footer)

        let backBtn = UIButton(type: .system)
        var backConfig = UIButton.Configuration.filled()
        backConfig.title = "Back to Keyboard"
        backConfig.baseBackgroundColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1.0)
        backConfig.baseForegroundColor = .white
        backConfig.cornerStyle = .medium
        backBtn.configuration = backConfig
        backBtn.addTarget(self, action: #selector(closeOverlayPanel), for: .touchUpInside)
        footer.addArrangedSubview(backBtn)

        if showRecheckButton {
            let recheckBtn = UIButton(type: .system)
            var recheckConfig = UIButton.Configuration.filled()
            recheckConfig.title = "Check Again"
            recheckConfig.baseBackgroundColor = UIColor(red: 0.2, green: 0.75, blue: 0.45, alpha: 1.0)
            recheckConfig.baseForegroundColor = .white
            recheckConfig.cornerStyle = .medium
            recheckBtn.configuration = recheckConfig
            recheckBtn.addTarget(self, action: #selector(recheckPermissionsAndRetryMic), for: .touchUpInside)
            footer.addArrangedSubview(recheckBtn)
        }

        if showOpenKeyboardSettingsButton {
            let settingsBtn = UIButton(type: .system)
            var settingsConfig = UIButton.Configuration.filled()
            settingsConfig.title = "Open Keyboard Settings"
            settingsConfig.baseBackgroundColor = UIColor(red: 0.65, green: 0.35, blue: 0.98, alpha: 1.0)
            settingsConfig.baseForegroundColor = .white
            settingsConfig.cornerStyle = .medium
            settingsBtn.configuration = settingsConfig
            settingsBtn.addTarget(self, action: #selector(openSystemSettings), for: .touchUpInside)
            footer.addArrangedSubview(settingsBtn)
        }

        if showOpenAppSettingsButton {
            let appSettingsBtn = UIButton(type: .system)
            var appSettingsConfig = UIButton.Configuration.filled()
            appSettingsConfig.title = "Open App Settings"
            appSettingsConfig.baseBackgroundColor = UIColor(red: 0.65, green: 0.35, blue: 0.98, alpha: 1.0)
            appSettingsConfig.baseForegroundColor = .white
            appSettingsConfig.cornerStyle = .medium
            appSettingsBtn.configuration = appSettingsConfig
            appSettingsBtn.addTarget(self, action: #selector(openAppPrivacySettings), for: .touchUpInside)
            footer.addArrangedSubview(appSettingsBtn)
        }

        if showDictateInAppButton {
            let dictateBtn = UIButton(type: .system)
            var dictateConfig = UIButton.Configuration.plain()
            dictateConfig.title = "Dictate in Type Easy App ↗"
            dictateConfig.baseForegroundColor = theme.textColor.withAlphaComponent(0.7)
            dictateBtn.configuration = dictateConfig
            dictateBtn.addTarget(self, action: #selector(openDictateInHostApp), for: .touchUpInside)
            footer.addArrangedSubview(dictateBtn)
        }

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: container.topAnchor, constant: 4),
            scroll.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
            scroll.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
            scroll.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -8),

            card.topAnchor.constraint(equalTo: scroll.topAnchor),
            card.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            card.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            card.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            card.widthAnchor.constraint(equalTo: scroll.widthAnchor),

            iconBg.topAnchor.constraint(equalTo: card.topAnchor, constant: 16),
            iconBg.centerXAnchor.constraint(equalTo: card.centerXAnchor),
            iconBg.widthAnchor.constraint(equalToConstant: 56),
            iconBg.heightAnchor.constraint(equalToConstant: 56),

            iconView.centerXAnchor.constraint(equalTo: iconBg.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconBg.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 28),
            iconView.heightAnchor.constraint(equalToConstant: 28),

            titleLabel.topAnchor.constraint(equalTo: iconBg.bottomAnchor, constant: 12),
            titleLabel.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            titleLabel.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),

            stepsStack.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 14),
            stepsStack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 16),
            stepsStack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -16),
            stepsStack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -16),

            footer.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            footer.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            footer.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -8),
            backBtn.heightAnchor.constraint(equalToConstant: 44),
        ])

        return container
    }

    @objc private func closeOverlayPanel() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        currentState = .qwerty
    }

    private func buildFullAccessPromptView() -> UIView {
        buildFullPanelOverlay(
            iconName: "lock.shield.fill",
            title: "Full Access Required",
            steps: [
                "Open the Type Easy app once and allow Microphone when prompted.",
                "Go to Settings → General → Keyboard → Keyboards → Type Easy.",
                "Turn on Allow Full Access.",
                "Switch keyboards (globe icon) and select Type Easy again.",
                "Tap Check Again below, then tap the mic.",
            ],
            showDictateInAppButton: true,
            showRecheckButton: true,
            showOpenKeyboardSettingsButton: true
        )
    }

    private func buildMicPermissionPromptView() -> UIView {
        switch micHelpContext {
        case .permissionDenied:
            return buildFullPanelOverlay(
                iconName: "mic.slash.fill",
                title: "Microphone Access Required",
                steps: [
                    "Tap the mic again — iOS must show a permission prompt from the keyboard itself.",
                    "If no prompt appears, tap Open App Settings and enable Microphone for Type Easy.",
                    "Confirm Allow Full Access is on under Keyboard settings.",
                    "Close Type Easy completely, then try the mic again.",
                ],
                showDictateInAppButton: true,
                showOpenAppSettingsButton: true,
                debugDetail: lastRecordingDebugDetail.isEmpty ? KeyboardSharedConfig.lastRecordingDebug() : lastRecordingDebugDetail
            )
        case .environmentLimited:
            return buildFullPanelOverlay(
                iconName: "mic.badge.plus",
                title: "Could Not Start Recording",
                steps: [
                    "Close Type Easy completely from the app switcher (mic may be locked by the app).",
                    "Open Notes or Messages, switch to Type Easy keyboard, tap mic again.",
                    "If Debug below shows perm=denied, enable Microphone in Settings → Type Easy.",
                    "If prep=false or rec=false with perm=granted, reboot the phone once.",
                    "Or tap ↗ Dictate in Type Easy App as a fallback.",
                ],
                showDictateInAppButton: true,
                showOpenKeyboardSettingsButton: true,
                showOpenAppSettingsButton: true,
                debugDetail: lastRecordingDebugDetail.isEmpty ? KeyboardSharedConfig.lastRecordingDebug() : lastRecordingDebugDetail
            )
        }
    }

    @objc private func closeFullAccessPrompt() {
        closeOverlayPanel()
    }

    @objc private func recheckPermissionsAndRetryMic() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        refreshPermissionState()

        if hasFullAccess {
            currentState = .qwerty
            checkPermissionAndStartDictation()
        } else {
            UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        }
    }

    @objc private func openSystemSettings() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if let url = URL(string: "App-Prefs:root=General&path=Keyboard") {
            extensionContext?.open(url, completionHandler: nil)
        }
    }

    @objc private func openAppPrivacySettings() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if let url = URL(string: UIApplication.openSettingsURLString) {
            extensionContext?.open(url, completionHandler: nil)
        }
    }
    
    private func getGeminiAPIKey() -> String {
        KeyboardSharedConfig.geminiApiKey()
    }
    
    @objc private func openDictateInHostApp() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if let url = URL(string: "typeeasy://dictate") {
            openURLWithResponderChain(url: url)
        }
    }
}
