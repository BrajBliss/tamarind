import Foundation
import ServiceManagement

enum HistoryRetention: String, CaseIterable, Identifiable, Codable {
    case day, week, month, threeMonths, sixMonths, year, unlimited

    var id: String { rawValue }

    var title: String {
        switch self {
        case .day: return "1 Day"
        case .week: return "1 Week"
        case .month: return "1 Month"
        case .threeMonths: return "3 Months"
        case .sixMonths: return "6 Months"
        case .year: return "1 Year"
        case .unlimited: return "Unlimited"
        }
    }

    var interval: TimeInterval? {
        let day: TimeInterval = 86_400
        switch self {
        case .day: return day
        case .week: return day * 7
        case .month: return day * 30
        case .threeMonths: return day * 90
        case .sixMonths: return day * 182
        case .year: return day * 365
        case .unlimited: return nil
        }
    }
}

enum PrimaryAction: String, CaseIterable, Identifiable, Codable {
    case paste, copy
    var id: String { rawValue }
    var title: String { self == .paste ? "Paste to Active App" : "Copy to Clipboard" }
}

enum RecognitionMode: String, CaseIterable, Identifiable, Codable {
    case fast, accurate
    var id: String { rawValue }
    var title: String { self == .fast ? "Fast" : "Accurate" }
}

enum SequenceTimeout: Int, CaseIterable, Identifiable, Codable {
    case thirtySeconds = 30, oneMinute = 60, threeMinutes = 180
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .thirtySeconds: return "30 Seconds"
        case .oneMinute: return "1 Minute"
        case .threeMinutes: return "3 Minutes"
        }
    }
}

enum UpdateChannel: String, CaseIterable, Identifiable, Codable {
    case stable, rc, beta, preview, alpha
    var id: String { rawValue }
    var title: String {
        switch self {
        case .stable: return "Stable"
        case .rc: return "Release Candidate"
        case .beta: return "Beta"
        case .preview: return "Preview"
        case .alpha: return "Alpha"
        }
    }
}

enum AppScale: String, CaseIterable, Identifiable, Codable {
    case compact, normal, large, extraLarge
    var id: String { rawValue }

    var title: String {
        switch self {
        case .compact: return "Compact (90%)"
        case .normal: return "Default (100%)"
        case .large: return "Large (115%)"
        case .extraLarge: return "Extra Large (130%)"
        }
    }

    var factor: CGFloat {
        switch self {
        case .compact: return 0.90
        case .normal: return 1.00
        case .large: return 1.15
        case .extraLarge: return 1.30
        }
    }
}

enum SkinTone: Int, CaseIterable, Identifiable, Codable {
    case none = -1, light, mediumLight, medium, mediumDark, dark

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .none: return "Default"
        case .light: return "Light"
        case .mediumLight: return "Medium-Light"
        case .medium: return "Medium"
        case .mediumDark: return "Medium-Dark"
        case .dark: return "Dark"
        }
    }

    var sample: String {
        switch self {
        case .none: return "✋"
        case .light: return "✋🏻"
        case .mediumLight: return "✋🏼"
        case .medium: return "✋🏽"
        case .mediumDark: return "✋🏾"
        case .dark: return "✋🏿"
        }
    }
}

/// All settings live in UserDefaults; views observe this object.
final class Preferences: ObservableObject {
    static let shared = Preferences()

    private let defaults = UserDefaults.standard

    @Published var clipboardHotKey: KeyCombo { didSet { save(clipboardHotKey, "clipboardHotKey"); onHotKeysChanged?() } }
    @Published var emojiHotKey: KeyCombo { didSet { save(emojiHotKey, "emojiHotKey"); onHotKeysChanged?() } }
    @Published var retention: HistoryRetention { didSet { save(retention, "retention") } }
    @Published var primaryAction: PrimaryAction { didSet { save(primaryAction, "primaryAction") } }
    @Published var preferPlainText: Bool { didSet { defaults.set(preferPlainText, forKey: "preferPlainText") } }
    @Published var moveToTopAfterAction: Bool { didSet { defaults.set(moveToTopAfterAction, forKey: "moveToTopAfterAction") } }
    @Published var isRecording: Bool { didSet { defaults.set(isRecording, forKey: "isRecording") } }
    @Published var disabledApps: [String] { didSet { defaults.set(disabledApps, forKey: "disabledApps") } }
    @Published var skinTone: SkinTone { didSet { save(skinTone, "skinTone") } }
    @Published var emojiPrimaryAction: PrimaryAction { didSet { save(emojiPrimaryAction, "emojiPrimaryAction") } }
    @Published var textRecognition: Bool { didSet { defaults.set(textRecognition, forKey: "textRecognition") } }
    @Published var recognitionMode: RecognitionMode { didSet { save(recognitionMode, "recognitionMode") } }
    @Published var linkPreviews: Bool { didSet { defaults.set(linkPreviews, forKey: "linkPreviews") } }
    @Published var checkForUpdatesAutomatically: Bool { didSet { defaults.set(checkForUpdatesAutomatically, forKey: "checkForUpdatesAutomatically") } }
    @Published var updateChannel: UpdateChannel { didSet { save(updateChannel, "updateChannel") } }
    @Published var appScale: AppScale { didSet { save(appScale, "appScale") } }
    @Published var saveUniversalImmediately: Bool { didSet { defaults.set(saveUniversalImmediately, forKey: "saveUniversalImmediately") } }
    @Published var sequenceTimeout: SequenceTimeout { didSet { save(sequenceTimeout, "sequenceTimeout") } }
    @Published var newLineAfterSequentialPaste: Bool { didSet { defaults.set(newLineAfterSequentialPaste, forKey: "newLineAfterSequentialPaste") } }
    @Published var pasteSequentiallyHotKey: KeyCombo? { didSet { save(pasteSequentiallyHotKey, "pasteSequentiallyHotKey"); onHotKeysChanged?() } }
    @Published var resetSequenceHotKey: KeyCombo? { didSet { save(resetSequenceHotKey, "resetSequenceHotKey"); onHotKeysChanged?() } }

    var onHotKeysChanged: (() -> Void)?

    private init() {
        clipboardHotKey = Preferences.load("clipboardHotKey") ?? .clipboardDefault
        emojiHotKey = Preferences.load("emojiHotKey") ?? .emojiDefault
        retention = Preferences.load("retention") ?? .threeMonths
        primaryAction = Preferences.load("primaryAction") ?? .paste
        preferPlainText = defaults.object(forKey: "preferPlainText") as? Bool ?? false
        moveToTopAfterAction = defaults.object(forKey: "moveToTopAfterAction") as? Bool ?? true
        isRecording = defaults.object(forKey: "isRecording") as? Bool ?? true
        disabledApps = defaults.stringArray(forKey: "disabledApps") ?? ["com.apple.Passwords", "com.apple.keychainaccess"]
        skinTone = Preferences.load("skinTone") ?? .none
        emojiPrimaryAction = Preferences.load("emojiPrimaryAction") ?? .paste
        textRecognition = defaults.object(forKey: "textRecognition") as? Bool ?? true
        recognitionMode = Preferences.load("recognitionMode") ?? .fast
        linkPreviews = defaults.object(forKey: "linkPreviews") as? Bool ?? false
        checkForUpdatesAutomatically = defaults.object(forKey: "checkForUpdatesAutomatically") as? Bool ?? false
        updateChannel = Preferences.load("updateChannel") ?? .stable
        appScale = Preferences.load("appScale") ?? .normal
        saveUniversalImmediately = defaults.object(forKey: "saveUniversalImmediately") as? Bool ?? false
        sequenceTimeout = Preferences.load("sequenceTimeout") ?? .oneMinute
        newLineAfterSequentialPaste = defaults.object(forKey: "newLineAfterSequentialPaste") as? Bool ?? true
        pasteSequentiallyHotKey = Preferences.load("pasteSequentiallyHotKey") ?? nil
        resetSequenceHotKey = Preferences.load("resetSequenceHotKey") ?? nil
    }

    var launchAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            objectWillChange.send()
            do {
                if newValue { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            } catch {
                NSLog("Tamarind: launch at login change failed: \(error)")
            }
        }
    }

    private func save<T: Encodable>(_ value: T, _ key: String) {
        defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }

    private static func load<T: Decodable>(_ key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
