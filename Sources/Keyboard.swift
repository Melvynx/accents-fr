import AppKit

let marker: Int64 = 0x4143_4346 // tags the keys we type ourselves, so we ignore them
let resetKeys: Set<Int64> = [48, 53, 115, 116, 117, 119, 121, 123, 124, 125, 126] // tab, esc, home, page, arrows...
let ignoredApps: Set<String> = [
  "com.microsoft.VSCode", "com.todesktop.230313mzl4w4u92", "com.apple.dt.Xcode", "dev.zed.Zed",
  "com.apple.keychainaccess", "com.apple.Passwords", "com.1password.1password", "com.agilebits.onepassword7",
  "com.apple.Terminal", "com.googlecode.iterm2", "com.mitchellh.ghostty", "dev.warp.Warp-Stable",
]

// A dedicated input run loop owns all mutable typing state. The main thread delivers
// settings, focus changes and lookup results as messages. It never holds up a keystroke.
final class Keyboard: @unchecked Sendable {
  private let session = TypingSession()
  private var tap: CFMachPort?
  private var loop: CFRunLoop?
  private var enabled = false
  private var target: pid_t?
  private var heldReturn: CGEvent?
  private var speculativeTimer: Timer?
  private var generation: UInt64 = 0
  private var activationObserver: NSObjectProtocol?

  func start(enabled: Bool, keep: Set<String>) -> Bool {
    let mask: CGEventMask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.leftMouseDown.rawValue)
      | (1 << CGEventType.rightMouseDown.rawValue) | (1 << CGEventType.otherMouseDown.rawValue)
    guard let created = CGEvent.tapCreate(
      tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
      callback: { proxy, type, event, info in
        let keyboard = Unmanaged<Keyboard>.fromOpaque(info!).takeUnretainedValue()
        return autoreleasepool { keyboard.handle(proxy, type, event) }
      }, userInfo: Unmanaged.passUnretained(self).toOpaque()
    ) else { return false }

    self.enabled = enabled
    session.engine.keep = keep
    target = Self.activeTarget()
    tap = created
    let ready = DispatchSemaphore(value: 0)
    let thread = Thread { [self] in
      let input = CFRunLoopGetCurrent()!
      loop = input
      CFRunLoopAddSource(input, CFMachPortCreateRunLoopSource(nil, created, 0), .defaultMode)
      CGEvent.tapEnable(tap: created, enable: true)
      ready.signal()
      CFRunLoopRun()
    }
    thread.name = "Accents FR input"
    thread.qualityOfService = .userInteractive
    thread.start()
    ready.wait() // one startup handshake, never waited on by the input thread
    let workspace = NSWorkspace.shared
    activationObserver = workspace.notificationCenter.addObserver(
      forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
    ) { [weak self] _ in
      let pid = Self.activeTarget()
      self?.enqueue { keyboard in
        keyboard.reset()
        keyboard.target = pid
      }
    }
    return true
  }

  private static func activeTarget() -> pid_t? {
    guard let app = NSWorkspace.shared.frontmostApplication,
          !ignoredApps.contains(app.bundleIdentifier ?? "") else { return nil }
    return app.processIdentifier
  }

  private func enqueue(_ update: @escaping (Keyboard) -> Void) {
    guard let loop else { return }
    CFRunLoopPerformBlock(loop, CFRunLoopMode.defaultMode.rawValue) { update(self) }
    CFRunLoopWakeUp(loop)
  }

  func setEnabled(_ value: Bool) {
    enqueue { keyboard in
      keyboard.reset()
      keyboard.enabled = value
    }
  }

  func updateKeep(_ words: Set<String>) {
    enqueue { $0.session.engine.keep = words }
  }

  private func reset() {
    session.reset()
    heldReturn = nil
    nextWord = nil
    cancelHint()
  }

  private func cancelHint() {
    generation &+= 1
    speculativeTimer?.invalidate()
    speculativeTimer = nil
    session.engine.precedingText = nil
  }

  // Only one query can be in flight. Completed words have priority over partial
  // prefixes. Never accumulate a backlog if AppKit is slow or the user types fast.
  private var inFlight: String?
  private var nextWord: String?

  private func prepareHint(pid: pid_t) {
    let engine = session.engine
    let word = engine.pendingWord
    guard word.count >= 3, inFlight == nil, engine.spelling.isWord(word),
          !engine.keep.contains(plain(word)) else { return }
    let key = word.lowercased()
    let checkSpelling = engine.spelling.needsLookup(key)
    let context = engine.needsContext
    guard checkSpelling || context else { return }
    let ticket = generation
    speculativeTimer = Timer.scheduledTimer(withTimeInterval: 0.035, repeats: false) { [self] _ in
      guard generation == ticket, target == pid, enabled, inFlight == nil else { return }
      request(key, pid: pid, context: context ? word : nil, checkSpelling: checkSpelling)
    }
  }

  private func rememberMiss(_ word: String, pid: pid_t) {
    let key = word.lowercased()
    guard session.engine.spelling.needsLookup(key), key != inFlight,
          !session.engine.keep.contains(plain(word)) else { return }
    if inFlight == nil { request(key, pid: pid) }
    else { nextWord = key }
  }

  private func request(_ key: String, pid: pid_t, context: String? = nil, checkSpelling: Bool = true) {
    let ticket = generation
    inFlight = key
    DispatchQueue.main.async { [self] in
      let suggestion = checkSpelling ? lookupWord(key) : [:]
      let excerpt = context.flatMap { Self.activeTarget() == pid ? recentText(endingIn: $0, pid: pid) : nil }
      enqueue { keyboard in
        keyboard.inFlight = nil
        keyboard.session.engine.spelling.cache(suggestion)
        guard keyboard.enabled, let active = keyboard.target else { return }
        if keyboard.generation == ticket, active == pid,
           let word = context, keyboard.session.engine.pendingWord == word, let excerpt {
          keyboard.session.engine.precedingText = { $0 == word ? excerpt : nil }
        }
        if let next = keyboard.nextWord {
          keyboard.nextWord = nil
          keyboard.rememberMiss(next, pid: active)
        } else if keyboard.generation != ticket {
          keyboard.prepareHint(pid: active)
        }
      }
    }
  }

  // Aggregate latency only. No raw keys or app identifiers are recorded.
  private var reportAt = 32
  private var samples = 0
  private var peak: UInt64 = 0
  private var over5ms = 0
  private func recordDuration(since start: UInt64) {
    let elapsed = DispatchTime.now().uptimeNanoseconds - start
    peak = max(peak, elapsed)
    if elapsed > 5_000_000 { over5ms += 1 }
    samples += 1
    if samples == reportAt {
      let line = "input timing n=\(samples) peak_us=\(peak / 1000) over_5ms=\(over5ms)"
      log(line)
      reportAt = 512
      samples = 0
      peak = 0
      over5ms = 0
    }
  }

  private func handle(_ proxy: CGEventTapProxy, _ type: CGEventType, _ event: CGEvent) -> Unmanaged<CGEvent>? {
    let pass = Unmanaged.passUnretained(event)
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
      reset()
      if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
      log("keyboard listener resumed after interruption")
      return pass
    }
    if type != .keyDown { reset(); return pass }
    if event.getIntegerValueField(.eventSourceUserData) == marker { return pass }
    guard enabled, let pid = target else { return pass }
    // Some session events have no target yet. If macOS supplied one it must match.
    let start = DispatchTime.now().uptimeNanoseconds
    defer { recordDuration(since: start) }
    let destination = event.getIntegerValueField(.eventTargetUnixProcessID)
    if destination > 0 && destination != pid { reset(); return pass }
    if let heldReturn {
      self.heldReturn = nil
      Self.replay(heldReturn, proxy: proxy)
    }
    let code = event.getIntegerValueField(.keyboardEventKeycode)
    let flags = event.flags
    if flags.contains(.maskCommand) || flags.contains(.maskControl) || resetKeys.contains(code)
        || (code == 51 && flags.contains(.maskAlternate)) {
      reset()
      return pass
    }

    session.focus(pid, at: ProcessInfo.processInfo.systemUptime)
    if code == 51 {
      cancelHint()
      let repeating = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
      guard let undo = session.backspace(repeating: repeating) else { return pass }
      Self.apply(undo.edit, proxy: proxy)
      DispatchQueue.main.async {
        menu.undone()
        if let keep = undo.keep { undoneWord(keep) }
      }
      return nil
    }

    let ch: Character
    if code == 36 || code == 76 {
      ch = "\n"
    } else {
      var length = 0
      var chars = [UniChar](repeating: 0, count: 8)
      event.keyboardGetUnicodeString(maxStringLength: chars.count, actualStringLength: &length, unicodeString: &chars)
      let typed = String(utf16CodeUnits: chars, count: min(length, chars.count))
      guard let first = typed.first, typed.count == 1, length <= chars.count else { reset(); return pass }
      ch = first
    }

    let finished = Engine.separators.contains(ch) ? session.engine.pendingWord : ""
    let edit = session.type(ch)
    cancelHint()
    if ch.isLetter { prepareHint(pid: pid) }
    else if !finished.isEmpty && ch != "." && ch != "-" { rememberMiss(finished, pid: pid) }
    guard let edit else { return pass }
    Self.apply(edit, proxy: proxy)
    DispatchQueue.main.async { menu.corrected(edit.old, edit.new) }
    if ch == "\n", let original = event.copy() {
      // Chat apps need time to apply the final replacement before sending.
      heldReturn = original
      Timer.scheduledTimer(withTimeInterval: 0.1, repeats: false) { [self] _ in
        guard heldReturn === original, target == pid, enabled else { return }
        heldReturn = nil
        Self.replay(original, proxy: nil)
      }
      return nil
    }
    // Posting through the proxy inserts our changes ahead of the real separator.
    // The physical space/punctuation goes through once, with its own key-up.
    return pass
  }

  private static func replay(_ event: CGEvent, proxy: CGEventTapProxy?) {
    guard let up = event.copy() else { return }
    up.type = .keyUp
    for key in [event, up] {
      key.setIntegerValueField(.eventSourceUserData, value: marker)
      if let proxy { key.tapPostEvent(proxy) }
      else { key.post(tap: .cgSessionEventTap) }
    }
  }

  private static func apply(_ edit: Edit, proxy: CGEventTapProxy) {
    // Keep one Unicode character per key for Chromium and chat clients. Events
    // enter *after* our own tap, so the keyboard thread never sees these again.
    func press(_ code: CGKeyCode, _ ch: Character? = nil) {
      guard let down = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: true) else { return }
      down.flags = []
      if let ch {
        let text = Array(String(ch).utf16)
        down.keyboardSetUnicodeString(stringLength: text.count, unicodeString: text)
      }
      replay(down, proxy: proxy)
    }
    let replacement = edit.keyboardReplacement
    for _ in 0..<replacement.delete { press(51) }
    for ch in replacement.insert { press(0, ch) }
  }
}
