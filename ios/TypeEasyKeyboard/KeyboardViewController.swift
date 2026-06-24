import UIKit
import AVFoundation

// MARK: - State & Theme

enum KeyboardState {
  case qwerty, numbers, emoji, settings, fullAccessPrompt, micPermissionPrompt, clipboard
}

private struct ThemeConfig {
  let name: String
  let background: UIColor
  let keyBackground: UIColor
  let actionKeyBackground: UIColor
  let textColor: UIColor

  static let all: [ThemeConfig] = [
    ThemeConfig(name: "Dark Classic",
                background: UIColor(red: 0.1, green: 0.1, blue: 0.14, alpha: 1),
                keyBackground: UIColor(red: 0.35, green: 0.35, blue: 0.4, alpha: 1),
                actionKeyBackground: UIColor(red: 0.22, green: 0.22, blue: 0.28, alpha: 1),
                textColor: .white),
    ThemeConfig(name: "Light Clean",
                background: UIColor(red: 0.9, green: 0.9, blue: 0.95, alpha: 1),
                keyBackground: .white,
                actionKeyBackground: UIColor(red: 0.8, green: 0.8, blue: 0.85, alpha: 1),
                textColor: .black),
    ThemeConfig(name: "Neon Purple",
                background: UIColor(red: 0.1, green: 0.0, blue: 0.2, alpha: 1),
                keyBackground: UIColor(red: 0.4, green: 0.1, blue: 0.8, alpha: 0.8),
                actionKeyBackground: UIColor(red: 0.3, green: 0.0, blue: 0.6, alpha: 1),
                textColor: .white),
    ThemeConfig(name: "Hacker Green",
                background: .black,
                keyBackground: UIColor(red: 0.0, green: 0.2, blue: 0.0, alpha: 1),
                actionKeyBackground: UIColor(red: 0.0, green: 0.1, blue: 0.0, alpha: 1),
                textColor: UIColor(red: 0.0, green: 1.0, blue: 0.0, alpha: 1)),
  ]
}

// MARK: - KeyboardViewController

class KeyboardViewController: UIInputViewController,
  AVAudioRecorderDelegate,
  UICollectionViewDataSource,
  UICollectionViewDelegate,
  UICollectionViewDelegateFlowLayout,
  UIPickerViewDataSource,
  UIPickerViewDelegate
{
  // MARK: Constants
  private let worldLanguages = WorldLanguages.all
  private let defaultSuggestions = ["the", "and", "for"]
  private let phoneDialHints = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]
  private let qwertyRows = [
    ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
    ["a", "s", "d", "f", "g", "h", "j", "k", "l"],
    ["SHIFT", "z", "x", "c", "v", "b", "n", "m", "DELETE"],
  ]
  private let numbersRows = [
    ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
    ["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""],
    ["ABC", ".", ",", "?", "!", "'", "DELETE"],
  ]
  private let emojiCategories: [(name: String, icon: String, emojis: [String])] = [
    ("Smileys", "face.smiling", ["😀", "😃", "😄", "😁", "😆", "😅", "😂", "🤣", "😊", "😇", "🙂", "🙃", "😉", "😌", "😍", "🥰", "😘", "😗", "😙", "😚", "😋", "😛", "😜", "🤪", "😝", "🤑", "🤗", "🤭", "🤫", "🤔", "🤐", "🤨", "😐", "😑", "😶", "😏", "😒", "🙄", "😬", "😮‍💨", "🤥", "😌", "😔", "😪", "🤤", "😴", "😷", "🤒", "🤕", "🤢", "🤮", "🤧", "🥵", "🥶", "🥴", "😵", "🤯", "🤠", "🥳", "🥸", "😎", "🤓", "🧐"]),
    ("Animals", "pawprint.fill", ["🐶", "🐱", "🐭", "🐹", "🐰", "🦊", "🐻", "🐼", "🐻‍❄️", "🐨", "🐯", "🦁", "🐮", "🐷", "🐸", "🐵", "🙈", "🙉", "🙊", "🐒", "🐔", "🐧", "🐦", "🐤", "🐣", "🐥", "🦆", "🦅", "🦉", "🦇", "🐺", "🐗", "🐴", "🦄", "🐝", "🪱", "🐛", "🦋", "🐌", "🐞", "🐜", "🪰", "🪲", "🪳", "🦟", "🦗", "🕷", "🦂", "🐢", "🐍", "🦎", "🦖", "🦕", "🐙", "🦑", "🦐", "🦞", "🦀", "🐡", "🐠", "🐟", "🐬", "🐳", "🐋", "🦈", "🐊", "🐅", "🐆", "🦓", "🦍", "🦧", "🐘", "🦛", "🦏", "🐪", "🐫", "🦒", "🦘", "🦬", "🐃", "🐂", "🐄", "🐎", "🐖", "🐏", "🐑", "🦙", "🐐", "🦌", "🐕", "🐩", "🦮", "🐕‍🦺", "🐈", "🐈‍⬛", "🪶", "🐓", "🦃", "🦤", "🦚", "🦜", "🦢", "🦩", "🕊", "🐇", "🦝", "🦨", "🦡", "🦫", "🦦", "🦥", "🐁", "🐀", "🐿", "🦔"]),
    ("Food", "fork.knife", ["🍎", "🍐", "🍊", "🍋", "🍌", "🍉", "🍇", "🍓", "🫐", "🍈", "🍒", "🍑", "🥭", "🍍", "🥥", "🥝", "🍅", "🍆", "🥑", "🥦", "🥬", "🥒", "🌶", "🫑", "🌽", "🥕", "🫒", "🧄", "🧅", "🥔", "🍠", "🥐", "🥯", "🍞", "🥖", "🥨", "🧀", "🥚", "🍳", "🧈", "🥞", "🧇", "🥓", "🥩", "🍗", "🍖", "🦴", "🌭", "🍔", "🍟", "🍕", "🫓", "🥪", "🥙", "🧆", "🌮", "🌯", "🫔", "🥗", "🥘", "🫕", "🥫", "🍝", "🍜", "🍲", "🍛", "🍣", "🍱", "🥟", "🦪", "🍤", "🍙", "🍚", "🍘", "🍥", "🥠", "🥮", "🍢", "🍡", "🍧", "🍨", "🍦", "🥧", "🧁", "🍰", "🎂", "🍮", "🍭", "🍬", "🍫", "🍿", "🍩", "🍪", "🌰", "🥜", "🍯", "🥛", "🍼", "🫖", "☕️", "🍵", "🧃", "🥤", "🧋", "🍶", "🍺", "🍻", "🥂", "🍷", "🥃", "🍸", "🍹", "🧉", "🍾", "🧊"]),
    ("Activity", "sportscourt.fill", ["⚽️", "🏀", "🏈", "⚾️", "🥎", "🎾", "🏐", "🏉", "🥏", "🎱", "🪀", "🏓", "🏸", "🏒", "🏑", "🥍", "🏏", "🪃", "🥅", "⛳️", "🪁", "🏹", "🎣", "🤿", "🥊", "🥋", "🎽", "🛹", "🛼", "🛷", "⛸", "🥌", "🎿", "⛷", "🏂", "🪂", "🏋️", "🤼", "🤸", "⛹️", "🤺", "🤾", "🏌️", "🏇", "🧘", "🏄", "🏊", "🤽", "🚣", "🧗", "🚵", "🚴", "🏆", "🥇", "🥈", "🥉", "🏅", "🎖", "🏵", "🎗", "🎫", "🎟", "🎪", "🤹", "🎭", "🩰", "🎨", "🎬", "🎤", "🎧", "🎼", "🎹", "🥁", "🪘", "🎷", "🎺", "🪗", "🎸", "🪕", "🎻", "🎲", "♟", "🎯", "🎳", "🎮", "🎰", "🧩"]),
    ("Travel", "airplane", ["🚗", "🚕", "🚙", "🚌", "🚎", "🏎", "🚓", "🚑", "🚒", "🚐", "🛻", "🚚", "🚛", "🚜", "🦯", "🦽", "🦼", "🛴", "🚲", "🛵", "🏍", "🛺", "🚨", "🚔", "🚍", "🚘", "🚖", "🚡", "🚠", "🚟", "🚃", "🚋", "🚞", "🚝", "🚄", "🚅", "🚈", "🚂", "🚆", "🚇", "🚊", "🚉", "✈️", "🛫", "🛬", "🛩", "💺", "🛰", "🚀", "🛸", "🚁", "🛶", "⛵️", "🚤", "🛥", "🛳", "⛴", "🚢", "⚓️", "🪝", "⛽️", "🚧", "🚦", "🚥", "🗺", "🗿", "🗽", "🗼", "🏰", "🏯", "🏟", "🎡", "🎢", "🎠", "⛲️", "⛱", "🏖", "🏝", "🏜", "🌋", "⛰", "🏔", "🗻", "🏕", "⛺️", "🛖", "🏠", "🏡", "🏘", "🏚", "🏗", "🏭", "🏢", "🏬", "🏣", "🏤", "🏥", "🏦", "🏨", "🏪", "🏫", "🏩", "💒", "🏛", "⛪️", "🕌", "🕍", "🛕", "🕋", "⛩", "🛤", "🛣", "🗾", "🎑", "🏞", "🌅", "🌄", "🌠", "🎇", "🎆", "🌇", "🌆", "🏙", "🌃", "🌌", "🌉", "🌁"]),
    ("Objects", "lightbulb.fill", ["⌚️", "📱", "📲", "💻", "⌨️", "🖥", "🖨", "🖱", "🖲", "🕹", "🗜", "💽", "💾", "💿", "📀", "📼", "📷", "📸", "📹", "🎥", "📽", "🎞", "📞", "☎️", "📟", "📠", "📺", "📻", "🎙", "🎚", "🎛", "🧭", "⏱", "⏲", "⏰", "🕰", "⌛️", "⏳", "📡", "🔋", "🔌", "💡", "🔦", "🕯", "🪔", "🧯", "🛢", "💸", "💵", "💴", "💶", "💷", "🪙", "💰", "💳", "💎", "⚖️", "🪜", "🧰", "🪛", "🔧", "🔨", "⚒", "🛠", "⛏", "🪚", "🔩", "⚙️", "🪤", "🧱", "⛓", "🧲", "🔫", "💣", "🧨", "🪓", "🔪", "🗡", "⚔️", "🛡", "🚬", "⚰️", "🪦", "⚱️", "🏺", "🔮", "📿", "🧿", "💈", "⚗️", "🔭", "🔬", "🕳", "🩹", "🩺", "💊", "💉", "🩸", "🧬", "🦠", "🧫", "🧪", "🌡", "🧹", "🪠", "🧺", "🧻", "🚽", "🚰", "🚿", "🛁", "🛀", "🧼", "🪥", "🪒", "🧽", "🪣", "🧴", "🛎", "🔑", "🗝", "🚪", "🪑", "🛋", "🛏", "🛌", "🧸", "🪆", "🖼", "🪞", "🪟", "🛍", "🛒", "🎁", "🎈", "🎏", "🎀", "🪄", "🪅", "🎊", "🎉", "🎎", "🏮", "🎐", "🧧", "✉️", "📩", "📨", "📧", "💌", "📥", "📤", "📦", "🏷", "🪧", "📪", "📫", "📬", "📭", "📮", "📯", "📜", "📃", "📄", "📑", "🧾", "📊", "📈", "📉", "🗒", "🗓", "📆", "📅", "🗑", "📇", "🗃", "🗳", "🗄", "📋", "📁", "📂", "🗂", "🗞", "📰", "📓", "📔", "📒", "📕", "📗", "📘", "📙", "📚", "📖", "🔖", "🧷", "🔗", "📎", "🖇", "📐", "📏", "🧮", "📌", "📍", "✂️", "🖊", "🖋", "✒️", "🖌", "🖍", "📝", "✏️", "🔍", "🔎", "🔏", "🔐", "🔒", "🔓"]),
    ("Symbols", "number", ["❤️", "🧡", "💛", "💚", "💙", "💜", "🖤", "🤍", "🤎", "💔", "❣️", "💕", "💞", "💓", "💗", "💖", "💘", "💝", "💟", "☮️", "✝️", "☪️", "🕉", "☸️", "✡️", "🔯", "🕎", "☯️", "☦️", "🛐", "⛎", "♈️", "♉️", "♊️", "♋️", "♌️", "♍️", "♎️", "♏️", "♐️", "♑️", "♒️", "♓️", "🆔", "⚛️", "🉑", "☢️", "☣️", "📴", "📳", "🈶", "🈚️", "🈸", "🈺", "🈷️", "✴️", "🆚", "💮", "🉐", "㊙️", "㊗️", "🈴", "🈵", "🈹", "🈲", "🅰️", "🅱️", "🆎", "🆑", "🅾️", "🆘", "❌", "⭕️", "🛑", "⛔️", "📛", "🚫", "💯", "💢", "♨️", "🚷", "🚯", "🚳", "🚱", "🔞", "📵", "🚭", "❗️", "❕", "❓", "❔", "‼️", "⁉️", "🔅", "🔆", "〽️", "⚠️", "🚸", "🔱", "⚜️", "🔰", "♻️", "✅", "🈯️", "💹", "❇️", "✳️", "❎", "🌐", "💠", "Ⓜ️", "🌀", "💤", "🏧", "🚾", "♿️", "🅿️", "🛗", "🈳", "🈂️", "🛂", "🛃", "🛄", "🛅", "🚹", "🚺", "🚼", "⚧", "🚻", "🚮", "🎦", "📶", "🈁", "🔣", "ℹ️", "🔤", "🔡", "🔠", "🆖", "🆗", "🆙", "🆒", "🆕", "🆓", "0️⃣", "1️⃣", "2️⃣", "3️⃣", "4️⃣", "5️⃣", "6️⃣", "7️⃣", "8️⃣", "9️⃣", "🔟", "🔢", "#️⃣", "*️⃣", "⏏️", "▶️", "⏸", "⏯", "⏹", "⏺", "⏭", "⏮", "⏩", "⏪", "⏫", "⏬", "◀️", "🔼", "🔽", "➡️", "⬅️", "⬆️", "⬇️", "↗️", "↘️", "↙️", "↖️", "↕️", "↔️", "↪️", "↩️", "⤴️", "⤵️", "🔀", "🔁", "🔂", "🔄", "🔃", "🎵", "🎶", "➕", "➖", "➗", "✖️", "♾", "💲", "💱", "™️", "©️", "®️", "〰️", "➰", "➿", "🔚", "🔙", "🔛", "🔝", "🔜", "✔️", "☑️", "🔘", "🔴", "🟠", "🟡", "🟢", "🔵", "🟣", "⚫️", "⚪️", "🟤", "🔺", "🔻", "🔸", "🔹", "🔶", "🔷", "🔳", "🔲", "▪️", "▫️", "◾️", "◽️", "◼️", "◻️", "🟥", "🟧", "🟨", "🟩", "🟦", "🟪", "⬛️", "⬜️", "🟫", "🔈", "🔇", "🔉", "🔊", "🔔", "🔕", "📣", "📢", "💬", "💭", "🗯", "♠️", "♣️", "♥️", "♦️", "🃏", "🎴", "🀄️", "🕐", "🕑", "🕒", "🕓", "🕔", "🕕", "🕖", "🕗", "🕘", "🕙", "🕚", "🕛"]),
  ]

  // MARK: State
  private var currentState: KeyboardState = .qwerty {
    didSet { renderCurrentState() }
  }
  private var currentThemeIndex = 0
  private var theme: ThemeConfig { ThemeConfig.all[currentThemeIndex] }
  private var isShifted = false
  private var isCapsLock = false
  private var lastShiftTap: TimeInterval = 0
  private var selectedEmojiCategory = 0

  // MARK: Settings
  private var keyboardSizeIndex = 1
  private var translationEnabled = false
  private var autoCorrectEnabled = true
  private var fromLanguageIndex = WorldLanguages.englishIndex
  private var toLanguageIndex = WorldLanguages.tamilIndex

  // MARK: Translation
  private var translationPreviewText = ""
  private var translationOriginalLength = 0
  private var showingTranslationPreview = false
  private var autoTranslateWorkItem: DispatchWorkItem?
  private var languagePickerOverlay: UIView?
  private var pickingFromLanguage = true

  // MARK: Shared config
  private var geminiApiKey = ""
  private var activePersona = ""
  private let textChecker = UITextChecker()

  // MARK: Recording
  private var audioRecorder: AVAudioRecorder?
  private var isRecording = false
  private var isProcessingDictation = false
  private var recordingStartTime: Date?
  private var recordingTimer: Timer?
  private var recordingSeconds = 0

  // MARK: Delete repeat
  private var deleteHoldTimer: Timer?
  private var deleteRepeatTimer: Timer?

  // MARK: UI refs
  private var keyboardHeightConstraint: NSLayoutConstraint!
  private let topBanner = UIStackView()
  private let suggestionBar = UIStackView()
  private let toolsContainer = UIView()
  private let toolsBar = UIStackView()
  private let recordingBar = UIStackView()
  private let recordingTimerLabel = UILabel()
  private let translationSettingsBar = UIStackView()
  private let fromLanguageButton = UIButton(type: .system)
  private let toLanguageButton = UIButton(type: .system)
  private let translationPreviewBar = UIView()
  private let translationPreviewLabel = UILabel()
  private let contentContainer = UIView()
  private var suggestionButtons: [UIButton] = []
  private var keysStack = UIStackView()
  private var emojiCollectionView: UICollectionView!
  private var emojiCategoryBar: UIStackView!
  private var settingsScrollView: UIScrollView!
  private var settingsStack: UIStackView!
  private var sizeSegmented: UISegmentedControl!
  private var translationSwitch: UISwitch!
  private var translationDefaultsSection: UIStackView!
  private var fromLanguagePicker: UIPickerView!
  private var toLanguagePicker: UIPickerView!
  private var autoCorrectSwitch: UISwitch!
  private var themeSegmented: UISegmentedControl!
  private var correctionLabel: UILabel?
  private var micButton: UIButton!

  private let hapticLight = UIImpactFeedbackGenerator(style: .light)
  private let hapticMedium = UIImpactFeedbackGenerator(style: .medium)

  // MARK: - Lifecycle

  override func viewDidLoad() {
    super.viewDidLoad()
    hapticLight.prepare()
    hapticMedium.prepare()
    setupLayout()
    applyTheme()
    updateKeyboardHeight(animated: false)
    updateTranslationBarsVisibility()
    renderCurrentState()
    updateSuggestions()
  }

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    geminiApiKey = KeyboardSharedConfig.geminiApiKey()
    activePersona = KeyboardSharedConfig.activePersona()
    if let dictated = KeyboardSharedConfig.consumeSharedText(key: KeyboardSharedConfig.keyDictatedText) {
      textDocumentProxy.insertText(dictated + " ")
    }
    if let transcribed = KeyboardSharedConfig.consumeSharedText(key: KeyboardSharedConfig.keyTranscribedText) {
      textDocumentProxy.insertText(transcribed + " ")
    }
    scheduleAutoTranslate()
  }

  override func viewWillDisappear(_ animated: Bool) {
    super.viewWillDisappear(animated)
    stopRecording(sendToGemini: false)
    cancelDeleteTimers()
  }

  // MARK: - Layout

  private func setupLayout() {
    view.backgroundColor = theme.background
    keyboardHeightConstraint = view.heightAnchor.constraint(equalToConstant: 320)
    keyboardHeightConstraint.priority = .defaultHigh
    keyboardHeightConstraint.isActive = true

    topBanner.axis = .vertical
    topBanner.spacing = 0
    topBanner.layoutMargins = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
    topBanner.isLayoutMarginsRelativeArrangement = true
    topBanner.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(topBanner)

    setupSuggestionBar()
    setupToolsContainer()
    setupTranslationBars()
    topBanner.addArrangedSubview(suggestionBar)
    topBanner.addArrangedSubview(toolsContainer)
    topBanner.addArrangedSubview(translationSettingsBar)
    topBanner.addArrangedSubview(translationPreviewBar)

    contentContainer.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(contentContainer)

    NSLayoutConstraint.activate([
      topBanner.topAnchor.constraint(equalTo: view.topAnchor),
      topBanner.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      topBanner.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      contentContainer.topAnchor.constraint(equalTo: topBanner.bottomAnchor),
      contentContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
      contentContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      contentContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor),
    ])
  }

  private func setupSuggestionBar() {
    suggestionBar.axis = .horizontal
    suggestionBar.distribution = .fillEqually
    suggestionBar.spacing = 6
    suggestionBar.translatesAutoresizingMaskIntoConstraints = false
    suggestionBar.heightAnchor.constraint(equalToConstant: 44).isActive = true
    suggestionButtons = (0..<3).map { _ in
      let btn = UIButton(type: .system)
      btn.titleLabel?.font = .systemFont(ofSize: 15)
      btn.addTarget(self, action: #selector(suggestionTapped(_:)), for: .touchUpInside)
      suggestionBar.addArrangedSubview(btn)
      return btn
    }
  }

  private func setupToolsContainer() {
    toolsContainer.translatesAutoresizingMaskIntoConstraints = false
    toolsContainer.heightAnchor.constraint(equalToConstant: 44).isActive = true

    toolsBar.axis = .horizontal
    toolsBar.alignment = .center
    toolsBar.distribution = .equalSpacing
    toolsBar.translatesAutoresizingMaskIntoConstraints = false

    let leftStack = UIStackView()
    leftStack.axis = .horizontal
    leftStack.spacing = 12
    leftStack.addArrangedSubview(makeToolButton(symbol: "character.book.closed.fill", color: UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1), action: #selector(translateTapped)))
    leftStack.addArrangedSubview(makeToolButton(symbol: "text.badge.checkmark", color: UIColor(red: 0.65, green: 0.35, blue: 0.98, alpha: 1), action: #selector(grammarTapped)))
    leftStack.addArrangedSubview(makeToolButton(symbol: "doc.on.clipboard", color: UIColor(red: 0.2, green: 0.8, blue: 0.5, alpha: 1), action: #selector(clipboardTapped)))

    let micContainer = UIView()
    micContainer.backgroundColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 0.15)
    micContainer.layer.cornerRadius = 18
    micContainer.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      micContainer.widthAnchor.constraint(equalToConstant: 36),
      micContainer.heightAnchor.constraint(equalToConstant: 36),
    ])
    micButton = UIButton(type: .system)
    let micConfig = UIImage.SymbolConfiguration(pointSize: 18, weight: .bold)
    micButton.setImage(UIImage(systemName: "mic.fill", withConfiguration: micConfig), for: .normal)
    micButton.tintColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1)
    micButton.translatesAutoresizingMaskIntoConstraints = false
    micButton.addTarget(self, action: #selector(micTapped), for: .touchUpInside)
    micContainer.addSubview(micButton)
    NSLayoutConstraint.activate([
      micButton.centerXAnchor.constraint(equalTo: micContainer.centerXAnchor),
      micButton.centerYAnchor.constraint(equalTo: micContainer.centerYAnchor),
    ])

    let rightStack = UIStackView()
    rightStack.axis = .horizontal
    rightStack.spacing = 10
    rightStack.addArrangedSubview(makeToolButton(symbol: "gearshape", color: UIColor(red: 0.45, green: 0.45, blue: 0.5, alpha: 1), action: #selector(settingsTapped)))
    rightStack.addArrangedSubview(makeToolButton(symbol: "arrow.up.forward.app", color: UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1), action: #selector(openAppTapped)))

    toolsBar.addArrangedSubview(leftStack)
    toolsBar.addArrangedSubview(micContainer)
    toolsBar.addArrangedSubview(rightStack)

    recordingBar.axis = .horizontal
    recordingBar.alignment = .center
    recordingBar.spacing = 8
    recordingBar.isHidden = true
    recordingBar.translatesAutoresizingMaskIntoConstraints = false
    let recMic = UIImageView(image: UIImage(systemName: "mic.fill"))
    recMic.tintColor = .systemRed
    recMic.translatesAutoresizingMaskIntoConstraints = false
    recMic.widthAnchor.constraint(equalToConstant: 20).isActive = true
    let recLabel = UILabel()
    recLabel.text = "Recording... "
    recLabel.font = .systemFont(ofSize: 14, weight: .semibold)
    recLabel.textColor = .systemRed
    recordingTimerLabel.font = .systemFont(ofSize: 14, weight: .semibold)
    recordingTimerLabel.textColor = .systemRed
    recordingTimerLabel.text = "0:00"
    let stopBtn = UIButton(type: .system)
    stopBtn.setImage(UIImage(systemName: "stop.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 24, weight: .regular)), for: .normal)
    stopBtn.tintColor = .systemRed
    stopBtn.addTarget(self, action: #selector(stopRecordingTapped), for: .touchUpInside)
    recordingBar.addArrangedSubview(recMic)
    recordingBar.addArrangedSubview(recLabel)
    recordingBar.addArrangedSubview(recordingTimerLabel)
    recordingBar.addArrangedSubview(UIView())
    recordingBar.addArrangedSubview(stopBtn)

    toolsContainer.addSubview(toolsBar)
    toolsContainer.addSubview(recordingBar)
    NSLayoutConstraint.activate([
      toolsBar.topAnchor.constraint(equalTo: toolsContainer.topAnchor),
      toolsBar.leadingAnchor.constraint(equalTo: toolsContainer.leadingAnchor),
      toolsBar.trailingAnchor.constraint(equalTo: toolsContainer.trailingAnchor),
      toolsBar.bottomAnchor.constraint(equalTo: toolsContainer.bottomAnchor),
      recordingBar.topAnchor.constraint(equalTo: toolsContainer.topAnchor),
      recordingBar.leadingAnchor.constraint(equalTo: toolsContainer.leadingAnchor, constant: 8),
      recordingBar.trailingAnchor.constraint(equalTo: toolsContainer.trailingAnchor, constant: -8),
      recordingBar.bottomAnchor.constraint(equalTo: toolsContainer.bottomAnchor),
    ])
  }

  private func makeToolButton(symbol: String, color: UIColor, action: Selector) -> UIButton {
    let btn = UIButton(type: .system)
    btn.setImage(UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .regular)), for: .normal)
    btn.tintColor = color
    btn.addTarget(self, action: action, for: .touchUpInside)
    return btn
  }

  private func setupTranslationBars() {
    translationSettingsBar.axis = .horizontal
    translationSettingsBar.alignment = .center
    translationSettingsBar.spacing = 8
    translationSettingsBar.isHidden = true
    translationSettingsBar.translatesAutoresizingMaskIntoConstraints = false
    translationSettingsBar.heightAnchor.constraint(equalToConstant: 44).isActive = true

    let label = UILabel()
    label.text = "Translation :"
    label.font = .systemFont(ofSize: 14, weight: .semibold)
    configureLanguageButton(fromLanguageButton)
    fromLanguageButton.addTarget(self, action: #selector(fromLanguageTapped), for: .touchUpInside)
    let arrow = UIImageView(image: UIImage(systemName: "arrow.left.and.right"))
    arrow.tintColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1)
    configureLanguageButton(toLanguageButton)
    toLanguageButton.addTarget(self, action: #selector(toLanguageTapped), for: .touchUpInside)
    updateLanguageButtonTitles()
    translationSettingsBar.addArrangedSubview(label)
    translationSettingsBar.addArrangedSubview(fromLanguageButton)
    translationSettingsBar.addArrangedSubview(arrow)
    translationSettingsBar.addArrangedSubview(toLanguageButton)
    translationSettingsBar.addArrangedSubview(UIView())

    translationPreviewBar.backgroundColor = UIColor(white: 0.95, alpha: 1)
    translationPreviewBar.isHidden = true
    translationPreviewBar.translatesAutoresizingMaskIntoConstraints = false
    translationPreviewBar.heightAnchor.constraint(equalToConstant: 44).isActive = true
    translationPreviewLabel.font = .systemFont(ofSize: 13)
    translationPreviewLabel.textColor = .darkGray
    translationPreviewLabel.numberOfLines = 2
    translationPreviewLabel.adjustsFontSizeToFitWidth = true
    translationPreviewLabel.minimumScaleFactor = 0.7
    translationPreviewLabel.translatesAutoresizingMaskIntoConstraints = false
    let insertBtn = UIButton(type: .system)
    insertBtn.setTitle("✓ Insert", for: .normal)
    insertBtn.titleLabel?.font = .boldSystemFont(ofSize: 14)
    insertBtn.setTitleColor(UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1), for: .normal)
    insertBtn.addTarget(self, action: #selector(insertTranslationTapped), for: .touchUpInside)
    let cancelBtn = UIButton(type: .system)
    cancelBtn.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
    cancelBtn.tintColor = .gray
    cancelBtn.addTarget(self, action: #selector(cancelTranslationTapped), for: .touchUpInside)
    translationPreviewBar.addSubview(translationPreviewLabel)
    translationPreviewBar.addSubview(insertBtn)
    translationPreviewBar.addSubview(cancelBtn)
    insertBtn.translatesAutoresizingMaskIntoConstraints = false
    cancelBtn.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      translationPreviewLabel.leadingAnchor.constraint(equalTo: translationPreviewBar.leadingAnchor, constant: 12),
      translationPreviewLabel.centerYAnchor.constraint(equalTo: translationPreviewBar.centerYAnchor),
      translationPreviewLabel.trailingAnchor.constraint(equalTo: insertBtn.leadingAnchor, constant: -8),
      insertBtn.trailingAnchor.constraint(equalTo: cancelBtn.leadingAnchor, constant: -8),
      insertBtn.centerYAnchor.constraint(equalTo: translationPreviewBar.centerYAnchor),
      cancelBtn.trailingAnchor.constraint(equalTo: translationPreviewBar.trailingAnchor, constant: -12),
      cancelBtn.centerYAnchor.constraint(equalTo: translationPreviewBar.centerYAnchor),
    ])
  }

  private func configureLanguageButton(_ button: UIButton) {
    button.backgroundColor = .white
    button.layer.cornerRadius = 16
    button.layer.borderWidth = 1
    button.layer.borderColor = UIColor.gray.cgColor
    button.titleLabel?.font = .systemFont(ofSize: 12)
    button.setTitleColor(.black, for: .normal)
    button.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      button.widthAnchor.constraint(equalToConstant: 80),
      button.heightAnchor.constraint(equalToConstant: 32),
    ])
  }

  // MARK: - State Rendering

  private func renderCurrentState() {
    contentContainer.subviews.forEach { $0.removeFromSuperview() }
    languagePickerOverlay?.removeFromSuperview()
    languagePickerOverlay = nil
    switch currentState {
    case .qwerty:
      buildQwertyView()
    case .numbers:
      buildNumbersView()
    case .emoji:
      buildEmojiView()
    case .settings:
      buildSettingsView()
    case .fullAccessPrompt:
      pinPrompt(buildFullAccessPromptView())
    case .micPermissionPrompt:
      pinPrompt(buildMicPermissionPromptView())
    case .clipboard:
      pinPrompt(buildClipboardView())
    }
    applyTheme()
  }

  private func pinPrompt(_ subview: UIView) {
    subview.translatesAutoresizingMaskIntoConstraints = false
    contentContainer.addSubview(subview)
    NSLayoutConstraint.activate([
      subview.topAnchor.constraint(equalTo: contentContainer.topAnchor),
      subview.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
      subview.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
      subview.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),
    ])
  }

  // MARK: - Keyboard Views

  private func buildQwertyView() {
    keysStack = UIStackView()
    keysStack.axis = .vertical
    keysStack.spacing = 12
    keysStack.translatesAutoresizingMaskIntoConstraints = false
    contentContainer.addSubview(keysStack)

    for (rowIndex, row) in qwertyRows.enumerated() {
      let rowStack = UIStackView()
      rowStack.axis = .horizontal
      rowStack.spacing = 6
      rowStack.alignment = .fill
      rowStack.distribution = rowIndex == 2 ? .fill : .fillEqually
      if rowIndex == 1 {
        rowStack.addArrangedSubview(spacerView(widthMultiplier: 0.5))
      }
      for key in row {
        let btn = makeKeyButton(title: key, rowIndex: rowIndex, isAction: isActionKey(key))
        if rowIndex == 2 && (key == "SHIFT" || key == "DELETE") {
          btn.widthAnchor.constraint(equalTo: rowStack.widthAnchor, multiplier: 0.15).isActive = true
        }
        rowStack.addArrangedSubview(btn)
      }
      if rowIndex == 1 {
        rowStack.addArrangedSubview(spacerView(widthMultiplier: 0.5))
      }
      keysStack.addArrangedSubview(rowStack)
    }

    let bottomRow = UIStackView()
    bottomRow.axis = .horizontal
    bottomRow.spacing = 6
    bottomRow.addArrangedSubview(makeSizedKey(title: "123", width: 44, isAction: true, handler: { [weak self] in self?.switchToNumbers() }))
    bottomRow.addArrangedSubview(makeSizedKey(title: "/", width: 32, isAction: false, handler: { [weak self] in self?.insertText("/") }))
    bottomRow.addArrangedSubview(makeEmojiKey(width: 36))
    let spaceBtn = makeKeyButton(title: "space", rowIndex: -1, isAction: false)
    spaceBtn.setTitle("space", for: .normal)
    spaceBtn.titleLabel?.font = .systemFont(ofSize: 16)
    spaceBtn.addAction(UIAction { [weak self] _ in self?.insertText(" ") }, for: .touchUpInside)
    bottomRow.addArrangedSubview(spaceBtn)
    bottomRow.addArrangedSubview(makeSizedKey(title: ",", width: 32, isAction: false, handler: { [weak self] in self?.insertText(",") }))
    bottomRow.addArrangedSubview(makeSizedKey(title: ".", width: 32, isAction: false, handler: { [weak self] in self?.insertText(".") }))
    bottomRow.addArrangedSubview(makeSizedKey(title: "return", width: 90, isAction: true, handler: { [weak self] in self?.insertReturn() }))
    keysStack.addArrangedSubview(bottomRow)

    NSLayoutConstraint.activate([
      keysStack.topAnchor.constraint(equalTo: contentContainer.topAnchor, constant: 4),
      keysStack.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor, constant: 6),
      keysStack.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor, constant: -6),
      keysStack.bottomAnchor.constraint(lessThanOrEqualTo: contentContainer.bottomAnchor, constant: -6),
    ])
  }

  private func buildNumbersView() {
    keysStack = UIStackView()
    keysStack.axis = .vertical
    keysStack.spacing = 12
    keysStack.translatesAutoresizingMaskIntoConstraints = false
    contentContainer.addSubview(keysStack)

    for (rowIndex, row) in numbersRows.enumerated() {
      let rowStack = UIStackView()
      rowStack.axis = .horizontal
      rowStack.spacing = 6
      rowStack.distribution = rowIndex == 2 ? .fill : .fillEqually
      for key in row {
        if key == "ABC" {
          rowStack.addArrangedSubview(makeSizedKey(title: "ABC", width: 60, isAction: true, handler: { [weak self] in self?.currentState = .qwerty }))
        } else if key == "DELETE" {
          rowStack.addArrangedSubview(makeDeleteKey())
        } else {
          let btn = makeKeyButton(title: key, rowIndex: rowIndex, isAction: false)
          btn.addAction(UIAction { [weak self] _ in self?.insertText(key) }, for: .touchUpInside)
          rowStack.addArrangedSubview(btn)
        }
      }
      keysStack.addArrangedSubview(rowStack)
    }

    NSLayoutConstraint.activate([
      keysStack.topAnchor.constraint(equalTo: contentContainer.topAnchor, constant: 4),
      keysStack.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor, constant: 6),
      keysStack.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor, constant: -6),
    ])
  }

  private func buildEmojiView() {
    let layout = UICollectionViewFlowLayout()
    layout.itemSize = CGSize(width: 44, height: 44)
    layout.minimumInteritemSpacing = 2
    layout.minimumLineSpacing = 2
    layout.sectionInset = UIEdgeInsets(top: 4, left: 4, bottom: 4, right: 4)
    layout.headerReferenceSize = CGSize(width: view.bounds.width, height: 30)

    emojiCollectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
    emojiCollectionView.backgroundColor = theme.background
    emojiCollectionView.dataSource = self
    emojiCollectionView.delegate = self
    emojiCollectionView.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "emojiCell")
    emojiCollectionView.register(UICollectionReusableView.self, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: "emojiHeader")
    emojiCollectionView.translatesAutoresizingMaskIntoConstraints = false

    emojiCategoryBar = UIStackView()
    emojiCategoryBar.axis = .horizontal
    emojiCategoryBar.distribution = .fillEqually
    emojiCategoryBar.backgroundColor = theme.actionKeyBackground
    emojiCategoryBar.translatesAutoresizingMaskIntoConstraints = false

    let abcBtn = UIButton(type: .system)
    abcBtn.setTitle("ABC", for: .normal)
    abcBtn.setTitleColor(theme.textColor, for: .normal)
    abcBtn.addTarget(self, action: #selector(backToQwerty), for: .touchUpInside)

    let catStack = UIStackView()
    catStack.axis = .horizontal
    catStack.distribution = .fillEqually
    for (idx, cat) in emojiCategories.enumerated() {
      let btn = UIButton(type: .system)
      btn.tag = idx
      btn.setImage(UIImage(systemName: cat.icon), for: .normal)
      btn.tintColor = idx == selectedEmojiCategory ? theme.textColor : theme.textColor.withAlphaComponent(0.5)
      btn.addTarget(self, action: #selector(emojiCategoryTapped(_:)), for: .touchUpInside)
      catStack.addArrangedSubview(btn)
    }

    let delBtn = makeDeleteKey()
    emojiCategoryBar.addArrangedSubview(abcBtn)
    emojiCategoryBar.addArrangedSubview(catStack)
    emojiCategoryBar.addArrangedSubview(delBtn)

    contentContainer.addSubview(emojiCollectionView)
    contentContainer.addSubview(emojiCategoryBar)
    NSLayoutConstraint.activate([
      emojiCollectionView.topAnchor.constraint(equalTo: contentContainer.topAnchor),
      emojiCollectionView.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
      emojiCollectionView.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
      emojiCollectionView.bottomAnchor.constraint(equalTo: emojiCategoryBar.topAnchor),
      emojiCategoryBar.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
      emojiCategoryBar.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
      emojiCategoryBar.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),
      emojiCategoryBar.heightAnchor.constraint(equalToConstant: 40),
    ])
    emojiCollectionView.reloadData()
    scrollToEmojiCategory(selectedEmojiCategory)
  }

  // MARK: - Settings

  private func buildSettingsView() {
    let container = UIView()
    container.backgroundColor = theme.background

    container.translatesAutoresizingMaskIntoConstraints = false

    let title = UILabel()
    title.text = "Settings"
    title.font = .boldSystemFont(ofSize: 18)
    title.textAlignment = .center
    title.textColor = theme.textColor
    title.translatesAutoresizingMaskIntoConstraints = false

    settingsScrollView = UIScrollView()
    settingsScrollView.translatesAutoresizingMaskIntoConstraints = false
    settingsStack = UIStackView()
    settingsStack.axis = .vertical
    settingsStack.spacing = 15
    settingsStack.translatesAutoresizingMaskIntoConstraints = false

    // Keyboard Size
    settingsStack.addArrangedSubview(sectionLabel("Keyboard Size"))
    sizeSegmented = UISegmentedControl(items: ["Small", "Medium", "Large"])
    sizeSegmented.selectedSegmentIndex = keyboardSizeIndex
    sizeSegmented.addTarget(self, action: #selector(sizeChanged), for: .valueChanged)
    settingsStack.addArrangedSubview(sizeSegmented)

    // Translation
    let translationRow = UIStackView()
    translationRow.axis = .horizontal
    translationRow.distribution = .equalSpacing
    translationRow.addArrangedSubview(sectionLabel("Enable Translation"))
    translationSwitch = UISwitch()
    translationSwitch.isOn = translationEnabled
    translationSwitch.addTarget(self, action: #selector(translationSwitchChanged), for: .valueChanged)
    translationRow.addArrangedSubview(translationSwitch)
    settingsStack.addArrangedSubview(translationRow)

    translationDefaultsSection = UIStackView()
    translationDefaultsSection.axis = .vertical
    translationDefaultsSection.spacing = 8
    translationDefaultsSection.isHidden = !translationEnabled
    translationDefaultsSection.addArrangedSubview(sectionLabel("Translation Defaults"))
    let pickerRow = UIStackView()
    pickerRow.axis = .horizontal
    pickerRow.distribution = .fillEqually
    fromLanguagePicker = UIPickerView()
    fromLanguagePicker.dataSource = self
    fromLanguagePicker.delegate = self
    fromLanguagePicker.tag = 0
    fromLanguagePicker.selectRow(fromLanguageIndex, inComponent: 0, animated: false)
    toLanguagePicker = UIPickerView()
    toLanguagePicker.dataSource = self
    toLanguagePicker.delegate = self
    toLanguagePicker.tag = 1
    toLanguagePicker.selectRow(toLanguageIndex, inComponent: 0, animated: false)
    pickerRow.addArrangedSubview(fromLanguagePicker)
    pickerRow.addArrangedSubview(toLanguagePicker)
    pickerRow.heightAnchor.constraint(equalToConstant: 100).isActive = true
    translationDefaultsSection.addArrangedSubview(pickerRow)
    settingsStack.addArrangedSubview(translationDefaultsSection)

    // Auto-correct
    let autoRow = UIStackView()
    autoRow.axis = .horizontal
    autoRow.distribution = .equalSpacing
    autoRow.addArrangedSubview(sectionLabel("Enable Auto-Correction"))
    autoCorrectSwitch = UISwitch()
    autoCorrectSwitch.isOn = autoCorrectEnabled
    autoCorrectSwitch.addTarget(self, action: #selector(autoCorrectChanged), for: .valueChanged)
    autoRow.addArrangedSubview(autoCorrectSwitch)
    settingsStack.addArrangedSubview(autoRow)

    correctionLabel = UILabel()
    correctionLabel?.font = .systemFont(ofSize: 13)
    correctionLabel?.textColor = theme.textColor.withAlphaComponent(0.7)
    correctionLabel?.isHidden = true
    if let correctionLabel { settingsStack.addArrangedSubview(correctionLabel) }

    // Themes
    settingsStack.addArrangedSubview(sectionLabel("Themes"))
    themeSegmented = UISegmentedControl(items: ["Dark", "Light", "Neon", "Green"])
    themeSegmented.selectedSegmentIndex = currentThemeIndex
    themeSegmented.addTarget(self, action: #selector(themeChanged), for: .valueChanged)
    settingsStack.addArrangedSubview(themeSegmented)

    settingsScrollView.addSubview(settingsStack)
    let closeBtn = UIButton(type: .system)
    closeBtn.setTitle("Close", for: .normal)
    closeBtn.setTitleColor(theme.textColor, for: .normal)
    closeBtn.backgroundColor = theme.actionKeyBackground
    closeBtn.layer.cornerRadius = 8
    closeBtn.addTarget(self, action: #selector(toggleSettings), for: .touchUpInside)
    closeBtn.translatesAutoresizingMaskIntoConstraints = false

    container.addSubview(title)
    container.addSubview(settingsScrollView)
    container.addSubview(closeBtn)
    contentContainer.addSubview(container)

    NSLayoutConstraint.activate([
      container.topAnchor.constraint(equalTo: contentContainer.topAnchor),
      container.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
      container.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
      container.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),
      title.topAnchor.constraint(equalTo: container.topAnchor, constant: 10),
      title.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 20),
      title.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -20),
      settingsScrollView.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 10),
      settingsScrollView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
      settingsScrollView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
      settingsScrollView.bottomAnchor.constraint(equalTo: closeBtn.topAnchor, constant: -8),
      settingsStack.topAnchor.constraint(equalTo: settingsScrollView.topAnchor),
      settingsStack.leadingAnchor.constraint(equalTo: settingsScrollView.leadingAnchor, constant: 20),
      settingsStack.trailingAnchor.constraint(equalTo: settingsScrollView.trailingAnchor, constant: -20),
      settingsStack.bottomAnchor.constraint(equalTo: settingsScrollView.bottomAnchor),
      settingsStack.widthAnchor.constraint(equalTo: settingsScrollView.widthAnchor, constant: -40),
      closeBtn.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 20),
      closeBtn.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -20),
      closeBtn.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -10),
      closeBtn.heightAnchor.constraint(equalToConstant: 44),
    ])
  }

  private func sectionLabel(_ text: String) -> UILabel {
    let label = UILabel()
    label.text = text
    label.font = .boldSystemFont(ofSize: 16)
    label.textColor = theme.textColor
    return label
  }

  // MARK: - Prompts

  private func buildFullAccessPromptView() -> UIView {
    let container = promptContainer()
    let title = promptTitle("Full Access Required")
    let body = promptBody("To use AI Voice Dictation, please enable Full Access in Settings:\n\n1. Tap 'Open Settings' below.\n2. Tap 'Keyboards'.\n3. Turn on 'Allow Full Access'.")
    let cancel = promptButton("Cancel", bg: theme.actionKeyBackground, fg: theme.textColor, action: #selector(closeFullAccessPrompt))
    let open = promptButton("Open Settings", bg: UIColor(red: 0.65, green: 0.35, blue: 0.98, alpha: 1), fg: .white, action: #selector(openKeyboardSettings))
    let row = promptButtonRow([cancel, open], spacing: 20)
    stackPrompt(container, [title, body, row])
    return container
  }

  private func buildMicPermissionPromptView() -> UIView {
    let container = promptContainer()
    let title = promptTitle("Microphone Access Required")
    let body = promptBody("Microphone access is required for in-keyboard dictation.\n\n1. Tap Settings below.\n2. Enable Microphone for Type Easy.\n\nOr use the host app for dictation.")
    let cancel = promptButton("Cancel", bg: theme.actionKeyBackground, fg: theme.textColor, action: #selector(closeMicPermissionPrompt))
    let useApp = promptButton("Use App", bg: UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1), fg: .white, action: #selector(openAppTapped))
    let settings = promptButton("Settings", bg: UIColor(red: 0.65, green: 0.35, blue: 0.98, alpha: 1), fg: .white, action: #selector(openAppSettings))
    let row = promptButtonRow([cancel, useApp, settings], spacing: 10)
    stackPrompt(container, [title, body, row])
    return container
  }

  private func promptContainer() -> UIView {
    let v = UIView()
    v.backgroundColor = theme.background
    return v
  }

  private func promptTitle(_ text: String) -> UILabel {
    let l = UILabel()
    l.text = text
    l.font = .boldSystemFont(ofSize: 18)
    l.textAlignment = .center
    l.textColor = theme.textColor
    l.numberOfLines = 0
    return l
  }

  private func promptBody(_ text: String) -> UILabel {
    let l = UILabel()
    l.text = text
    l.font = .systemFont(ofSize: 14)
    l.textAlignment = .center
    l.textColor = theme.textColor.withAlphaComponent(0.8)
    l.numberOfLines = 0
    return l
  }

  private func promptButton(_ title: String, bg: UIColor, fg: UIColor, action: Selector) -> UIButton {
    let b = UIButton(type: .system)
    b.setTitle(title, for: .normal)
    b.backgroundColor = bg
    b.setTitleColor(fg, for: .normal)
    b.layer.cornerRadius = 8
    b.heightAnchor.constraint(equalToConstant: 40).isActive = true
    b.addTarget(self, action: action, for: .touchUpInside)
    return b
  }

  private func promptButtonRow(_ buttons: [UIButton], spacing: CGFloat) -> UIStackView {
    let row = UIStackView(arrangedSubviews: buttons)
    row.axis = .horizontal
    row.spacing = spacing
    row.distribution = .fillEqually
    return row
  }

  private func stackPrompt(_ container: UIView, _ views: [UIView]) {
    let stack = UIStackView(arrangedSubviews: views)
    stack.axis = .vertical
    stack.spacing = 16
    stack.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(stack)
    NSLayoutConstraint.activate([
      stack.centerYAnchor.constraint(equalTo: container.centerYAnchor),
      stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 20),
      stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -20),
    ])
  }

  // MARK: - Clipboard

  private func buildClipboardView() -> UIView {
    let container = UIView()
    container.backgroundColor = theme.background

    let header = UILabel()
    header.text = "Clipboard History"
    header.font = .boldSystemFont(ofSize: 16)
    header.textAlignment = .center
    header.textColor = theme.textColor
    header.translatesAutoresizingMaskIntoConstraints = false

    let close = UIButton(type: .system)
    close.setImage(UIImage(systemName: "xmark.circle.fill"), for: .normal)
    close.tintColor = .gray
    close.addTarget(self, action: #selector(closeClipboard), for: .touchUpInside)
    close.translatesAutoresizingMaskIntoConstraints = false

    let scroll = UIScrollView()
    scroll.translatesAutoresizingMaskIntoConstraints = false
    let stack = UIStackView()
    stack.axis = .vertical
    stack.spacing = 8
    stack.translatesAutoresizingMaskIntoConstraints = false

    let history = clipboardHistory()
    if history.isEmpty {
      let empty = UILabel()
      empty.text = "No translated text yet."
      empty.textColor = .gray
      empty.textAlignment = .center
      stack.addArrangedSubview(empty)
    } else {
      for (idx, item) in history.enumerated() {
        var config = UIButton.Configuration.filled()
        config.title = item
        config.baseBackgroundColor = theme.keyBackground
        config.baseForegroundColor = theme.textColor
        config.cornerStyle = .medium
        config.titleLineBreakMode = .byTruncatingTail
        let btn = UIButton(configuration: config)
        btn.tag = idx
        btn.contentHorizontalAlignment = .leading
        btn.addTarget(self, action: #selector(clipboardItemTapped(_:)), for: .touchUpInside)
        stack.addArrangedSubview(btn)
      }
    }

    scroll.addSubview(stack)
    container.addSubview(header)
    container.addSubview(close)
    container.addSubview(scroll)

    NSLayoutConstraint.activate([
      header.topAnchor.constraint(equalTo: container.topAnchor, constant: 12),
      header.centerXAnchor.constraint(equalTo: container.centerXAnchor),
      close.centerYAnchor.constraint(equalTo: header.centerYAnchor),
      close.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
      scroll.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 12),
      scroll.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 12),
      scroll.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -12),
      scroll.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -12),
      stack.topAnchor.constraint(equalTo: scroll.topAnchor),
      stack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
      stack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
      stack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
      stack.widthAnchor.constraint(equalTo: scroll.widthAnchor),
    ])
    return container
  }

  private func clipboardHistory() -> [String] {
    UserDefaults.standard.stringArray(forKey: KeyboardSharedConfig.clipboardHistoryKey) ?? []
  }

  // MARK: - Key Building

  private func isActionKey(_ key: String) -> Bool {
    ["SHIFT", "DELETE", "123", "ABC", "return", "space"].contains(key)
  }

  private func spacerView(widthMultiplier: CGFloat) -> UIView {
    let v = UIView()
    v.translatesAutoresizingMaskIntoConstraints = false
    v.widthAnchor.constraint(equalToConstant: 18 * widthMultiplier).isActive = true
    return v
  }

  private func makeKeyButton(title: String, rowIndex: Int = -1, isAction: Bool) -> UIButton {
    let button = UIButton(type: .system)
    styleKey(button, isAction: isAction)
    if title == "SHIFT" {
      let symbol = isCapsLock ? "capslock.fill" : "shift"
      button.setImage(UIImage(systemName: symbol), for: .normal)
      button.addTarget(self, action: #selector(shiftTapped), for: .touchUpInside)
    } else if title == "DELETE" {
      return makeDeleteKey()
    } else {
      let display = displayForLetter(title)
      button.setTitle(display, for: .normal)
      button.titleLabel?.font = .systemFont(ofSize: 22, weight: .regular)
      if rowIndex == 0, let col = qwertyRows[0].firstIndex(of: title) {
        addPhoneDialHint(to: button, hint: phoneDialHints[col])
      }
      button.addAction(UIAction { [weak self] _ in self?.handleLetterKey(title) }, for: .touchUpInside)
    }
    button.heightAnchor.constraint(equalToConstant: 44).isActive = true
    return button
  }

  private func addPhoneDialHint(to button: UIButton, hint: String) {
    let hintLabel = UILabel()
    hintLabel.text = hint
    hintLabel.font = .systemFont(ofSize: 9)
    hintLabel.textColor = theme.textColor.withAlphaComponent(0.45)
    hintLabel.translatesAutoresizingMaskIntoConstraints = false
    button.addSubview(hintLabel)
    NSLayoutConstraint.activate([
      hintLabel.topAnchor.constraint(equalTo: button.topAnchor, constant: 3),
      hintLabel.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -6),
    ])
  }

  private func makeSizedKey(title: String, width: CGFloat, isAction: Bool, handler: @escaping () -> Void) -> UIButton {
    let btn = makeKeyButton(title: title, rowIndex: -1, isAction: isAction)
    btn.widthAnchor.constraint(equalToConstant: width).isActive = true
    btn.removeTarget(nil, action: nil, for: .allEvents)
    btn.addAction(UIAction { [weak self] _ in
      self?.triggerHaptic()
      handler()
    }, for: .touchUpInside)
    return btn
  }

  private func makeEmojiKey(width: CGFloat) -> UIButton {
    let btn = UIButton(type: .system)
    styleKey(btn, isAction: true)
    btn.setImage(UIImage(systemName: "face.smiling"), for: .normal)
    btn.widthAnchor.constraint(equalToConstant: width).isActive = true
    btn.heightAnchor.constraint(equalToConstant: 44).isActive = true
    btn.addTarget(self, action: #selector(openEmoji), for: .touchUpInside)
    return btn
  }

  private func makeDeleteKey() -> UIButton {
    let btn = UIButton(type: .system)
    styleKey(btn, isAction: true)
    btn.setImage(UIImage(systemName: "delete.backward"), for: .normal)
    btn.heightAnchor.constraint(equalToConstant: 44).isActive = true
    btn.addTarget(self, action: #selector(deleteTouchDown), for: .touchDown)
    btn.addTarget(self, action: #selector(deleteTouchUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
    return btn
  }

  private func styleKey(_ button: UIButton, isAction: Bool) {
    button.backgroundColor = isAction ? theme.actionKeyBackground : theme.keyBackground
    button.tintColor = theme.textColor
    button.setTitleColor(theme.textColor, for: .normal)
    button.layer.cornerRadius = 6
    button.layer.shadowColor = UIColor.black.cgColor
    button.layer.shadowOffset = CGSize(width: 0, height: 1)
    button.layer.shadowRadius = 0
    button.layer.shadowOpacity = 0.3
  }

  private func displayForLetter(_ key: String) -> String {
    guard key.count == 1, key.first?.isLetter == true else { return key }
    return (isShifted || isCapsLock) ? key.uppercased() : key.lowercased()
  }

  // MARK: - Input Handling

  private func handleLetterKey(_ key: String) {
    triggerHaptic()
    let out = displayForLetter(key)
    insertText(out)
    if isShifted && !isCapsLock {
      isShifted = false
      if currentState == .qwerty { renderCurrentState() }
    }
  }

  private func insertText(_ text: String) {
    textDocumentProxy.insertText(text)
    if autoCorrectEnabled, text == " " || text == "\n" || [".", ",", "!", "?"].contains(text) {
      performAutoCorrect()
    }
    updateSuggestions()
    scheduleAutoTranslate()
  }

  private func insertReturn() {
    triggerHaptic()
    if autoCorrectEnabled { performAutoCorrect() }
    textDocumentProxy.insertText("\n")
    updateSuggestions()
    scheduleAutoTranslate()
  }

  private func deleteBackwardOnce() {
    textDocumentProxy.deleteBackward()
    updateSuggestions()
    scheduleAutoTranslate()
  }

  @objc private func deleteTouchDown() {
    triggerHaptic()
    deleteBackwardOnce()
    cancelDeleteTimers()
    deleteHoldTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
      self?.deleteRepeatTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
        self?.triggerHaptic(.light)
        self?.deleteBackwardOnce()
      }
    }
  }

  @objc private func deleteTouchUp() {
    cancelDeleteTimers()
  }

  private func cancelDeleteTimers() {
    deleteHoldTimer?.invalidate()
    deleteRepeatTimer?.invalidate()
    deleteHoldTimer = nil
    deleteRepeatTimer = nil
  }

  @objc private func shiftTapped() {
    triggerHaptic()
    let now = Date().timeIntervalSince1970
    if now - lastShiftTap < 0.3 {
      isCapsLock.toggle()
      isShifted = isCapsLock
    } else {
      if isCapsLock {
        isCapsLock = false
        isShifted = false
      } else {
        isShifted.toggle()
      }
    }
    lastShiftTap = now
    if currentState == .qwerty { renderCurrentState() }
  }

  private func switchToNumbers() {
    triggerHaptic()
    currentState = .numbers
  }

  @objc private func backToQwerty() {
    triggerHaptic()
    currentState = .qwerty
  }

  @objc private func openEmoji() {
    triggerHaptic()
    currentState = .emoji
  }

  // MARK: - Suggestions

  private func updateSuggestions() {
    let partial = currentPartialWord()
    let suggestions: [String]
    if partial.isEmpty {
      suggestions = nextWordPredictions()
    } else {
      suggestions = completions(for: partial)
    }
    let filled = suggestions + Array(repeating: "", count: max(0, 3 - suggestions.count))
    for (i, btn) in suggestionButtons.enumerated() {
      let text = i < suggestions.count ? suggestions[i] : defaultSuggestions[i]
      btn.setTitle(text.isEmpty ? defaultSuggestions[i] : text, for: .normal)
      btn.setTitleColor(theme.textColor, for: .normal)
      btn.backgroundColor = theme.actionKeyBackground.withAlphaComponent(0.35)
      btn.layer.cornerRadius = 6
    }
    _ = filled
  }

  private func currentPartialWord() -> String {
    guard let before = textDocumentProxy.documentContextBeforeInput else { return "" }
    let parts = before.split { !$0.isLetter }
    return parts.last.map(String.init) ?? ""
  }

  private func completions(for word: String) -> [String] {
    let range = NSRange(location: 0, length: word.utf16.count)
    let lang = "en_US"
    if let comps = textChecker.completions(forPartialWordRange: range, in: word, language: lang), !comps.isEmpty {
      return Array(comps.prefix(3))
    }
    return defaultSuggestions
  }

  private func nextWordPredictions() -> [String] {
    guard let before = textDocumentProxy.documentContextBeforeInput else { return defaultSuggestions }
    let words = before.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    guard let last = words.last else { return defaultSuggestions }
    let range = NSRange(location: 0, length: last.utf16.count)
    if let guesses = textChecker.guesses(forWordRange: range, in: before, language: "en_US"), !guesses.isEmpty {
      return Array(guesses.prefix(3))
    }
    return defaultSuggestions
  }

  @objc private func suggestionTapped(_ sender: UIButton) {
    triggerHaptic()
    guard let word = sender.title(for: .normal), !word.isEmpty else { return }
    let partial = currentPartialWord()
    if !partial.isEmpty {
      for _ in 0..<partial.count { textDocumentProxy.deleteBackward() }
    }
    textDocumentProxy.insertText(word + " ")
    updateSuggestions()
    scheduleAutoTranslate()
  }

  // MARK: - Auto-correct

  private func performAutoCorrect() {
    guard let before = textDocumentProxy.documentContextBeforeInput else { return }
    let trimmed = before.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let lastWord = trimmed.split(whereSeparator: { $0.isWhitespace }).last.map(String.init), lastWord.count > 1 else { return }
    let range = NSRange(location: 0, length: lastWord.utf16.count)
    if let correction = textChecker.correction(forWordRange: range, in: lastWord, language: "en_US"),
       correction.caseInsensitiveCompare(lastWord) != .orderedSame {
      for _ in 0..<lastWord.count { textDocumentProxy.deleteBackward() }
      textDocumentProxy.insertText(correction)
      correctionLabel?.text = "✨ Fix"
      correctionLabel?.isHidden = false
    }
  }

  // MARK: - Toolbar Actions

  @objc private func translateTapped() {
    triggerHaptic()
    guard requireFullAccess() else { return }
    let text = selectedOrAllText()
    guard !text.isEmpty else { return }
    requestGeminiText(prompt: translatePrompt(text), temperature: 0.1) { [weak self] result in
      self?.showTranslationResult(result, original: text, showPreview: true)
    }
  }

  @objc private func grammarTapped() {
    triggerHaptic()
    guard requireFullAccess() else { return }
    let text = selectedOrAllText()
    guard !text.isEmpty else { return }
    requestGeminiText(prompt: "Fix grammar and spelling in the following text. Return ONLY the corrected text without commentary.\n\n\(text)", temperature: 0.1) { [weak self] result in
      guard let self else { return }
      if !result.isEmpty {
        self.replaceText(original: text, with: result)
      }
    }
  }

  @objc private func clipboardTapped() {
    triggerHaptic()
    currentState = .clipboard
  }

  @objc private func settingsTapped() {
    triggerHaptic()
    currentState = .settings
  }

  @objc private func toggleSettings() {
    triggerHaptic()
    currentState = .qwerty
  }

  @objc private func openAppTapped() {
    triggerHaptic()
    if let url = URL(string: "typeeasy://dictate") {
      openURLWithResponderChain(url)
    }
  }

  @objc private func micTapped() {
    triggerHaptic()
    if isRecording {
      stopRecording(sendToGemini: true)
      return
    }
    guard requireFullAccess() else { return }
    guard checkMicPermission() else {
      currentState = .micPermissionPrompt
      return
    }
    startRecording()
  }

  @objc private func stopRecordingTapped() {
    triggerHaptic()
    stopRecording(sendToGemini: true)
  }

  @objc private func closeFullAccessPrompt() {
    triggerHaptic()
    currentState = .qwerty
  }

  @objc private func closeMicPermissionPrompt() {
    triggerHaptic()
    currentState = .qwerty
  }

  @objc private func closeClipboard() {
    triggerHaptic()
    currentState = .qwerty
  }

  @objc private func clipboardItemTapped(_ sender: UIButton) {
    triggerHaptic()
    let history = clipboardHistory()
    guard sender.tag < history.count else { return }
    textDocumentProxy.insertText(history[sender.tag])
    currentState = .qwerty
  }

  @objc private func openKeyboardSettings() {
    triggerHaptic()
    if let url = URL(string: "App-Prefs:root=General&path=Keyboard") {
      openURLWithResponderChain(url)
    }
  }

  @objc private func openAppSettings() {
    triggerHaptic()
    if let url = URL(string: UIApplication.openSettingsURLString) {
      openURLWithResponderChain(url)
    }
  }

  // MARK: - Settings Actions

  @objc private func sizeChanged() {
    triggerHaptic()
    keyboardSizeIndex = sizeSegmented.selectedSegmentIndex
    updateKeyboardHeight(animated: true)
  }

  @objc private func translationSwitchChanged() {
    triggerHaptic()
    translationEnabled = translationSwitch.isOn
    translationDefaultsSection?.isHidden = !translationEnabled
    updateTranslationBarsVisibility()
    updateKeyboardHeight(animated: true)
    if !translationEnabled {
      showingTranslationPreview = false
      translationPreviewBar.isHidden = true
    }
  }

  @objc private func autoCorrectChanged() {
    triggerHaptic()
    autoCorrectEnabled = autoCorrectSwitch.isOn
  }

  @objc private func themeChanged() {
    triggerHaptic()
    currentThemeIndex = themeSegmented.selectedSegmentIndex
    applyTheme()
    currentState = .qwerty
  }

  @objc private func fromLanguageTapped() {
    triggerHaptic()
    pickingFromLanguage = true
    showLanguagePickerOverlay()
  }

  @objc private func toLanguageTapped() {
    triggerHaptic()
    pickingFromLanguage = false
    showLanguagePickerOverlay()
  }

  @objc private func insertTranslationTapped() {
    triggerHaptic()
    guard !translationPreviewText.isEmpty else { return }
    for _ in 0..<translationOriginalLength { textDocumentProxy.deleteBackward() }
    textDocumentProxy.insertText(translationPreviewText)
    clearTranslationPreview()
    updateSuggestions()
  }

  @objc private func cancelTranslationTapped() {
    triggerHaptic()
    clearTranslationPreview()
    updateSuggestions()
  }

  @objc private func emojiCategoryTapped(_ sender: UIButton) {
    triggerHaptic()
    selectedEmojiCategory = sender.tag
    emojiCollectionView.reloadData()
    scrollToEmojiCategory(sender.tag)
    if let bar = emojiCategoryBar {
      for case let btn as UIButton in bar.arrangedSubviews.flatMap({ ($0 as? UIStackView)?.arrangedSubviews ?? [$0] }) {
        btn.tintColor = btn.tag == selectedEmojiCategory ? theme.textColor : theme.textColor.withAlphaComponent(0.5)
      }
    }
  }

  // MARK: - Translation

  private func updateLanguageButtonTitles() {
    fromLanguageButton.setTitle(truncatedLanguage(worldLanguages[fromLanguageIndex]), for: .normal)
    toLanguageButton.setTitle(truncatedLanguage(worldLanguages[toLanguageIndex]), for: .normal)
  }

  private func truncatedLanguage(_ name: String) -> String {
    name.count > 10 ? String(name.prefix(10)) + "…" : name
  }

  private func updateTranslationBarsVisibility() {
    translationSettingsBar.isHidden = !translationEnabled
    translationPreviewBar.isHidden = !showingTranslationPreview
  }

  private func scheduleAutoTranslate() {
    autoTranslateWorkItem?.cancel()
    guard translationEnabled, hasFullAccess else { return }
    let work = DispatchWorkItem { [weak self] in
      guard let self else { return }
      let text = self.selectedOrAllText()
      guard !text.isEmpty else { return }
      self.requestGeminiText(prompt: self.translatePrompt(text), temperature: 0.1) { result in
        self.showTranslationResult(result, original: text, showPreview: true)
      }
    }
    autoTranslateWorkItem = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: work)
  }

  private func translatePrompt(_ text: String) -> String {
    let from = worldLanguages[fromLanguageIndex]
    let to = worldLanguages[toLanguageIndex]
    return "You are a professional translator. Translate from \(from) to \(to). Return ONLY the translated text without commentary.\n\n\(text)"
  }

  private func showTranslationResult(_ result: String, original: String, showPreview: Bool) {
    guard !result.isEmpty else { return }
    if showPreview {
      translationPreviewText = result
      translationOriginalLength = original.count
      showingTranslationPreview = true
      translationPreviewLabel.text = result
      translationPreviewBar.isHidden = false
      updateKeyboardHeight(animated: true)
    } else {
      replaceText(original: original, with: result)
    }
  }

  private func clearTranslationPreview() {
    translationPreviewText = ""
    translationOriginalLength = 0
    showingTranslationPreview = false
    translationPreviewBar.isHidden = true
    updateKeyboardHeight(animated: true)
  }

  private func showLanguagePickerOverlay() {
    languagePickerOverlay?.removeFromSuperview()
    let overlay = UIView(frame: view.bounds)
    overlay.backgroundColor = UIColor.black.withAlphaComponent(0.35)
    let picker = UIPickerView()
    picker.dataSource = self
    picker.delegate = self
    picker.tag = pickingFromLanguage ? 2 : 3
    picker.selectRow(pickingFromLanguage ? fromLanguageIndex : toLanguageIndex, inComponent: 0, animated: false)
    picker.backgroundColor = theme.keyBackground
    picker.translatesAutoresizingMaskIntoConstraints = false
    overlay.addSubview(picker)
    let done = UIButton(type: .system)
    done.setTitle("Done", for: .normal)
    done.addTarget(self, action: #selector(dismissLanguagePicker), for: .touchUpInside)
    done.translatesAutoresizingMaskIntoConstraints = false
    overlay.addSubview(done)
    view.addSubview(overlay)
    NSLayoutConstraint.activate([
      picker.leadingAnchor.constraint(equalTo: overlay.leadingAnchor),
      picker.trailingAnchor.constraint(equalTo: overlay.trailingAnchor),
      picker.bottomAnchor.constraint(equalTo: overlay.bottomAnchor),
      picker.heightAnchor.constraint(equalToConstant: 180),
      done.trailingAnchor.constraint(equalTo: overlay.trailingAnchor, constant: -16),
      done.bottomAnchor.constraint(equalTo: picker.topAnchor, constant: -8),
    ])
    languagePickerOverlay = overlay
  }

  @objc private func dismissLanguagePicker() {
    triggerHaptic()
    languagePickerOverlay?.removeFromSuperview()
    languagePickerOverlay = nil
    updateLanguageButtonTitles()
  }

  // MARK: - Gemini API

  private func requestGeminiText(prompt: String, temperature: Double, completion: @escaping (String) -> Void) {
    let key = geminiApiKey.isEmpty ? KeyboardSharedConfig.geminiApiKey() : geminiApiKey
    guard !key.isEmpty else { completion(""); return }
    guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(key)") else {
      completion("")
      return
    }
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    let body: [String: Any] = [
      "contents": [["parts": [["text": prompt]]]],
      "generationConfig": ["temperature": temperature],
    ]
    request.httpBody = try? JSONSerialization.data(withJSONObject: body)
    URLSession.shared.dataTask(with: request) { data, _, _ in
      let text = Self.parseGeminiText(data)
      DispatchQueue.main.async { completion(text) }
    }.resume()
  }

  private func requestGeminiAudioTranscription(fileURL: URL, completion: @escaping (String) -> Void) {
    let key = geminiApiKey.isEmpty ? KeyboardSharedConfig.geminiApiKey() : geminiApiKey
    guard !key.isEmpty, let audioData = try? Data(contentsOf: fileURL) else {
      completion("")
      return
    }
    guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(key)") else {
      completion("")
      return
    }
    let b64 = audioData.base64EncodedString()
    let persona = activePersona.isEmpty ? KeyboardSharedConfig.activePersona() : activePersona
    let body: [String: Any] = [
      "contents": [[
        "parts": [
          ["text": persona],
          ["inline_data": ["mime_type": "audio/mp4", "data": b64]],
        ],
      ]],
      "generationConfig": ["temperature": 0.0],
    ]
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.httpBody = try? JSONSerialization.data(withJSONObject: body)
    URLSession.shared.dataTask(with: request) { data, _, _ in
      let text = Self.parseGeminiText(data)
      DispatchQueue.main.async { completion(text) }
    }.resume()
  }

  private static func parseGeminiText(_ data: Data?) -> String {
    guard let data,
          let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let candidates = json["candidates"] as? [[String: Any]],
          let content = candidates.first?["content"] as? [String: Any],
          let parts = content["parts"] as? [[String: Any]],
          let text = parts.first?["text"] as? String else { return "" }
    return text.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  // MARK: - Recording

  private func checkMicPermission() -> Bool {
    AVAudioSession.sharedInstance().recordPermission == .granted
  }

  private func startRecording() {
    let session = AVAudioSession.sharedInstance()
    session.requestRecordPermission { [weak self] granted in
      DispatchQueue.main.async {
        guard let self else { return }
        if granted {
          self.beginAudioRecording()
        } else {
          self.currentState = .micPermissionPrompt
        }
      }
    }
  }

  private func beginAudioRecording() {
    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
      try session.setActive(true)
      let url = FileManager.default.temporaryDirectory.appendingPathComponent("dictation.m4a")
      let settings: [String: Any] = [
        AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
        AVSampleRateKey: 16000,
        AVNumberOfChannelsKey: 1,
        AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
      ]
      audioRecorder = try AVAudioRecorder(url: url, settings: settings)
      audioRecorder?.delegate = self
      audioRecorder?.record()
      isRecording = true
      isProcessingDictation = false
      recordingStartTime = Date()
      recordingSeconds = 0
      recordingTimerLabel.text = "0:00"
      toolsBar.isHidden = true
      recordingBar.isHidden = false
      updateMicButtonState()
      recordingTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
        self?.tickRecordingTimer()
      }
    } catch {
      currentState = .micPermissionPrompt
    }
  }

  private func tickRecordingTimer() {
    recordingSeconds += 1
    let m = recordingSeconds / 60
    let s = recordingSeconds % 60
    recordingTimerLabel.text = String(format: "%d:%02d", m, s)
  }

  private func stopRecording(sendToGemini: Bool) {
    recordingTimer?.invalidate()
    recordingTimer = nil
    guard isRecording else { return }
    audioRecorder?.stop()
    isRecording = false
    toolsBar.isHidden = false
    recordingBar.isHidden = true
    let fileURL = audioRecorder?.url
    audioRecorder = nil
    try? AVAudioSession.sharedInstance().setActive(false)
    guard sendToGemini, let fileURL else {
      updateMicButtonState()
      return
    }
    isProcessingDictation = true
    updateMicButtonState()
    requestGeminiAudioTranscription(fileURL: fileURL) { [weak self] text in
      guard let self else { return }
      self.isProcessingDictation = false
      self.updateMicButtonState()
      if !text.isEmpty {
        self.textDocumentProxy.insertText(text + " ")
        self.updateSuggestions()
        self.scheduleAutoTranslate()
      }
      try? FileManager.default.removeItem(at: fileURL)
    }
  }

  private func updateMicButtonState() {
    let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .bold)
    if isProcessingDictation {
      micButton.setImage(UIImage(systemName: "hourglass", withConfiguration: config), for: .normal)
      micButton.tintColor = .systemOrange
    } else if isRecording {
      micButton.setImage(UIImage(systemName: "mic.fill", withConfiguration: config), for: .normal)
      micButton.tintColor = .systemRed
    } else {
      micButton.setImage(UIImage(systemName: "mic.fill", withConfiguration: config), for: .normal)
      micButton.tintColor = UIColor(red: 0.35, green: 0.65, blue: 1.0, alpha: 1)
    }
  }

  func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {}

  // MARK: - Theme & Height

  private func applyTheme() {
    view.backgroundColor = theme.background
    contentContainer.backgroundColor = theme.background
    suggestionButtons.forEach {
      $0.setTitleColor(theme.textColor, for: .normal)
      $0.backgroundColor = theme.actionKeyBackground.withAlphaComponent(0.35)
    }
    emojiCollectionView?.backgroundColor = theme.background
    emojiCategoryBar?.backgroundColor = theme.actionKeyBackground
    settingsScrollView?.backgroundColor = theme.background
    translationPreviewBar.backgroundColor = UIColor(white: theme.textColor == .white ? 0.15 : 0.95, alpha: 1)
    translationPreviewLabel.textColor = theme.textColor == .white ? .lightGray : .darkGray
  }

  private func baseKeyboardHeight() -> CGFloat {
    switch keyboardSizeIndex {
    case 0: return 240
    case 1: return 280
    default: return 320
    }
  }

  private func updateKeyboardHeight(animated: Bool) {
    var height = baseKeyboardHeight()
    if translationEnabled { height += 44 }
    if showingTranslationPreview { height += 44 }
    keyboardHeightConstraint.constant = height
    guard animated else { return }
    UIView.animate(withDuration: 0.3) { self.view.layoutIfNeeded() }
  }

  // MARK: - Helpers

  private func requireFullAccess() -> Bool {
    if hasFullAccess { return true }
    currentState = .fullAccessPrompt
    return false
  }

  private func selectedOrAllText() -> String {
    if let selected = textDocumentProxy.selectedText, !selected.isEmpty { return selected }
    let before = textDocumentProxy.documentContextBeforeInput ?? ""
    let after = textDocumentProxy.documentContextAfterInput ?? ""
    return before + after
  }

  private func replaceText(original: String, with newText: String) {
    for _ in 0..<original.count { textDocumentProxy.deleteBackward() }
    textDocumentProxy.insertText(newText)
    updateSuggestions()
    scheduleAutoTranslate()
  }

  private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
    if style == .medium {
      hapticMedium.impactOccurred()
    } else {
      hapticLight.impactOccurred()
    }
  }

  private func openURLWithResponderChain(_ url: URL) {
    var responder: UIResponder? = self
    while let current = responder {
      if let application = current as? UIApplication {
        application.open(url, options: [:], completionHandler: nil)
        return
      }
      let selector = NSSelectorFromString("openURL:")
      if current.responds(to: selector) {
        _ = current.perform(selector, with: url)
        return
      }
      responder = current.next
    }
    extensionContext?.open(url, completionHandler: nil)
  }

  private func scrollToEmojiCategory(_ index: Int) {
    guard let emojiCollectionView else { return }
    let ip = IndexPath(item: 0, section: index)
    if emojiCollectionView.numberOfSections > index {
      emojiCollectionView.scrollToItem(at: ip, at: .top, animated: true)
    }
  }

  // MARK: - UICollectionView

  func numberOfSections(in collectionView: UICollectionView) -> Int {
    emojiCategories.count
  }

  func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
    emojiCategories[section].emojis.count
  }

  func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
    let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "emojiCell", for: indexPath)
    cell.contentView.subviews.forEach { $0.removeFromSuperview() }
    let label = UILabel(frame: cell.contentView.bounds)
    label.text = emojiCategories[indexPath.section].emojis[indexPath.item]
    label.font = .systemFont(ofSize: 28)
    label.textAlignment = .center
    label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    cell.contentView.addSubview(label)
    cell.backgroundColor = .clear
    return cell
  }

  func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
    let header = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: "emojiHeader", for: indexPath)
    header.subviews.forEach { $0.removeFromSuperview() }
    let label = UILabel(frame: header.bounds)
    label.text = emojiCategories[indexPath.section].name
    label.font = .boldSystemFont(ofSize: 13)
    label.textColor = theme.textColor
    label.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    header.addSubview(label)
    return header
  }

  func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
    triggerHaptic()
    let emoji = emojiCategories[indexPath.section].emojis[indexPath.item]
    textDocumentProxy.insertText(emoji)
    updateSuggestions()
  }

  // MARK: - UIPickerView

  func numberOfComponents(in pickerView: UIPickerView) -> Int { 1 }

  func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
    worldLanguages.count
  }

  func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
    worldLanguages[row]
  }

  func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
    triggerHaptic()
    switch pickerView.tag {
    case 0: fromLanguageIndex = row
    case 1: toLanguageIndex = row
    case 2: fromLanguageIndex = row
    case 3: toLanguageIndex = row
    default: break
    }
    updateLanguageButtonTitles()
  }
}
