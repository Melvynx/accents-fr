// Accents FR: adds the missing French accents while typing on an English keyboard.
// Every key goes to the Engine (Engine.swift), which decides when a word must change:
// francais -> français, cest -> c'est, je suis passe -> passé, il va a la plage -> à.
// The word is then fixed in place before the space or punctuation goes through.
// Lives in the menu bar: a small "é" square, with an on/off switch in its menu.

import AppKit

var enabled = !UserDefaults.standard.bool(forKey: "paused")
let keyboard = Keyboard()
var keepWords: Set<String> = [] {
  didSet { keyboard.updateKeep(keepWords) }
}
let logURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/AccentsFR.log")

// Words never corrected, one per line, in a text file Melvyn edits from the menu.
// Read again a few seconds after it changes, so no restart is needed.
let keepURL = FileManager.default.homeDirectoryForCurrentUser
  .appendingPathComponent("Library/Application Support/Accents FR/Mots à ne pas corriger.txt")
var keepDate: Date?
// Whitelist: words always fixed, even if they end up in the never-correct list (by hand or by undo).
let alwaysFix: Set<String> = ["ca"]
var keepChecked = Date.distantPast

func loadKeep() {
  guard Date().timeIntervalSince(keepChecked) > 2 else { return }
  keepChecked = Date()
  if !FileManager.default.fileExists(atPath: keepURL.path) {
    try? FileManager.default.createDirectory(at: keepURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? "# Un mot par ligne : Accents FR ne le corrigera jamais.\n# Les lignes qui commencent par # sont ignorées.\n"
      .write(to: keepURL, atomically: true, encoding: .utf8)
  }
  let date = (try? FileManager.default.attributesOfItem(atPath: keepURL.path))?[.modificationDate] as? Date
  guard date != keepDate, let text = try? String(contentsOf: keepURL, encoding: .utf8) else { return }
  keepDate = date
  keepWords = Set(text.split(whereSeparator: \.isNewline)
    .map { $0.trimmingCharacters(in: .whitespaces) }
    .filter { !$0.isEmpty && !$0.hasPrefix("#") }
    .map(plain)).subtracting(alwaysFix)
  log("keep list: \(keepWords.count) words")
}

func addKeep(_ word: String) {
  keepChecked = .distantPast
  loadKeep() // creates the file the first time
  guard !keepWords.contains(plain(word)), !alwaysFix.contains(plain(word)) else { return }
  guard var text = try? String(contentsOf: keepURL, encoding: .utf8) else { return }
  if !text.isEmpty && !text.hasSuffix("\n") { text += "\n" }
  do {
    try (text + word + "\n").write(to: keepURL, atomically: true, encoding: .utf8)
  } catch {
    log("could not update keep list")
    return
  }
  keepWords.insert(plain(word))
  keepChecked = .distantPast
  log("updated keep list")
}

// A word goes in the list only when its fix is undone twice within 10 minutes: a single undo is often
// just erasing to retype. Without the time limit, two undos days apart put ca in the list (2026-11-19).
// Common words are never added on their own; Melvyn can still add them by hand from the menu.
let undoneKey = "undoneAt"
let undoWindow: TimeInterval = 10 * 60
let neverAutoKeep: Set<String> = ["ca", "cest", "jai", "tot", "a", "ou", "deja", "meme", "tres", "etait", "ete",
  "quon", "dun", "dune", "lai", "nest", "quil", "quelle", "sil", "maniere", "dattendre", "apres", "voila", "la"]
func undoneWord(_ word: String) {
  let key = plain(word)
  let now = Date().timeIntervalSince1970
  var seen = (UserDefaults.standard.dictionary(forKey: undoneKey) as? [String: Double] ?? [:])
    .filter { now - $0.value < undoWindow }
  if neverAutoKeep.contains(key) {
    return
  } else if seen[key] != nil {
    seen[key] = nil
    addKeep(word)
  } else {
    seen[key] = now
  }
  UserDefaults.standard.set(seen, forKey: undoneKey)
}

// Status journal in ~/Library/Logs/AccentsFR.log (startup, permission, aggregate timing)
private let logWriter = DispatchQueue(label: "com.melvynx.accentsfr.log", qos: .utility)
func log(_ line: String) {
  let now = Date()
  logWriter.async { appendLog(line, at: now) }
}

private func appendLog(_ line: String, at date: Date) {
  let stamp = ISO8601DateFormatter().string(from: date)
  let data = Data("\(stamp) \(line)\n".utf8)
  if let size = try? FileManager.default.attributesOfItem(atPath: logURL.path)[.size] as? Int, size > 1_000_000 {
    try? FileManager.default.removeItem(at: logURL)
  }
  if let handle = try? FileHandle(forWritingTo: logURL) {
    handle.seekToEndOfFile()
    handle.write(data)
    try? handle.close()
  } else {
    try? data.write(to: logURL)
  }
}

class Menu: NSObject {
  let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  let dot = NSView(frame: NSRect(x: 56, y: 15, width: 7, height: 7))
  let subtitle = label("", size: 12, color: .secondaryLabelColor)
  let toggle = Toggle(frame: NSRect(x: 270 - 14 - 34, y: 7, width: 34, height: 20))
  let open = NSMenuItem(title: "Voir l'historique", action: #selector(showFixes), keyEquivalent: "h")
  let history = History()
  var ready = false // the Accessibility permission is granted

  override init() {
    super.init()
    let menu = NSMenu()
    menu.addItem(viewItem(header()))
    menu.addItem(.separator())
    menu.addItem(viewItem(switchRow()))
    menu.addItem(.separator())
    open.target = self
    menu.addItem(open)
    let keep = NSMenuItem(title: "Mots à ne pas corriger…", action: #selector(editKeep), keyEquivalent: "")
    keep.target = self
    menu.addItem(keep)
    let quit = NSMenuItem(title: "Quitter Accents FR", action: #selector(quit), keyEquivalent: "q")
    quit.target = self
    menu.addItem(quit)
    item.menu = menu
    item.button?.toolTip = "Accents FR"
    refresh()
  }

  // Logo, name and a coloured dot with what the app is doing
  func header() -> NSView {
    let view = NSView(frame: NSRect(x: 0, y: 0, width: 270, height: 56))
    let icon = NSImageView(frame: NSRect(x: 14, y: 10, width: 36, height: 36))
    icon.image = NSApp.applicationIconImage
    view.addSubview(icon)
    let title = label("Accents FR", size: 13, weight: .semibold)
    title.frame = NSRect(x: 56, y: 28, width: 200, height: 18)
    view.addSubview(title)
    dot.wantsLayer = true
    dot.layer?.cornerRadius = 3.5
    view.addSubview(dot)
    subtitle.frame = NSRect(x: 68, y: 10, width: 195, height: 17)
    view.addSubview(subtitle)
    return view
  }

  func switchRow() -> NSView {
    let view = NSView(frame: NSRect(x: 0, y: 0, width: 270, height: 34))
    let text = label("Correction automatique", size: 13)
    text.frame = NSRect(x: 14, y: 8, width: 190, height: 18)
    view.addSubview(text)
    toggle.autoresizingMask = [.minXMargin] // stays on the right if the menu gets wider
    toggle.isOn = enabled
    toggle.onChange = { [weak self] in self?.flip() }
    view.addSubview(toggle)
    return view
  }

  func viewItem(_ view: NSView) -> NSMenuItem {
    let item = NSMenuItem()
    item.view = view
    return item
  }

  // Menu bar icon and header follow the state: waiting for permission, on, paused
  func refresh() {
    let (text, color): (String, NSColor) =
      !ready ? ("Autorisation manquante", .systemOrange)
      : enabled ? ("Actif · corrige pendant la frappe", .systemGreen)
      : ("En pause", .tertiaryLabelColor)
    subtitle.stringValue = text
    dot.layer?.backgroundColor = color.cgColor
    item.button?.image = statusIcon(filled: ready && enabled)
    item.button?.appearsDisabled = !ready || !enabled
    updateBadge()
  }

  func updateBadge() {
    open.badge = history.fixes.isEmpty ? nil : NSMenuItemBadge(count: history.fixes.count)
  }

  func listening() {
    ready = true
    refresh()
  }

  func corrected(_ old: String, _ new: String) {
    history.add(old, new)
    updateBadge()
  }

  func undone() {
    history.undoLast()
    updateBadge()
  }

  func flip() {
    enabled = toggle.isOn
    UserDefaults.standard.set(!enabled, forKey: "paused")
    keyboard.setEnabled(enabled)
    refresh()
    log(enabled ? "turned on" : "paused")
  }

  @objc func showFixes() { showHistory(history) }

  @objc func editKeep() {
    keepChecked = .distantPast
    loadKeep() // creates the file the first time
    NSWorkspace.shared.open(keepURL)
  }

  @objc func quit() { exit(0) }
}

// The system switch turns grey inside a menu (the menu is never the active window), so we draw our own
class Toggle: NSView {
  var isOn = true { didSet { needsDisplay = true } }
  var onChange: () -> Void = {}

  override func draw(_ dirtyRect: NSRect) {
    let track = NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2)
    (isOn ? NSColor.controlAccentColor : NSColor.quaternaryLabelColor).setFill()
    track.fill()
    let size = bounds.height - 4
    let knob = NSRect(x: isOn ? bounds.maxX - size - 2 : 2, y: 2, width: size, height: size)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
    shadow.shadowOffset = NSSize(width: 0, height: -0.5)
    shadow.shadowBlurRadius = 1.5
    shadow.set()
    NSColor.white.setFill()
    NSBezierPath(ovalIn: knob).fill()
    NSGraphicsContext.restoreGraphicsState()
  }

  override func mouseUp(with event: NSEvent) {
    isOn.toggle()
    onChange()
  }

  override func mouseDown(with event: NSEvent) {} // keeps the menu open while clicking
}

func font(_ size: CGFloat, _ weight: NSFont.Weight = .regular) -> NSFont {
  NSFont(name: weight == .semibold ? "Geist-SemiBold" : "Geist-Regular", size: size)
    ?? .systemFont(ofSize: size, weight: weight)
}

func label(_ text: String, size: CGFloat, weight: NSFont.Weight = .regular, color: NSColor = .labelColor)
  -> NSTextField
{
  let field = NSTextField(labelWithString: text)
  field.font = font(size, weight)
  field.textColor = color
  field.lineBreakMode = .byTruncatingTail
  return field
}

// "é" in a small rounded square: filled when on, outlined when paused or waiting
func statusIcon(filled: Bool) -> NSImage {
  let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
    let box = NSBezierPath(roundedRect: rect.insetBy(dx: 1.5, dy: 1.5), xRadius: 4.5, yRadius: 4.5)
    let glyph = NSAttributedString(string: "é", attributes: [
      .font: NSFont(name: "Geist-SemiBold", size: 12.5) ?? .systemFont(ofSize: 12.5, weight: .semibold),
      .foregroundColor: NSColor.black,
    ])
    let size = glyph.size()
    let origin = NSPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2 + 0.5)
    NSColor.black.set()
    if filled {
      box.fill()
      NSGraphicsContext.current?.compositingOperation = .destinationOut // the letter is cut out
    } else {
      box.lineWidth = 1.2
      box.stroke()
    }
    glyph.draw(at: origin)
    return true
  }
  image.isTemplate = true // follows the light / dark menu bar
  return image
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let menu = Menu()
log(enabled ? "started, enabled" : "started, paused")
loadKeep()
let keepTimer = Timer.scheduledTimer(withTimeInterval: 2.1, repeats: true) { _ in loadKeep() }
keepTimer.tolerance = 0.4

func startTap() -> Bool {
  guard keyboard.start(enabled: enabled, keep: keepWords) else { return false }
  log("permission ok, listening to the keyboard")
  menu.listening()
  return true
}

// Ask once for the Accessibility permission, then wait until it is granted
let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
_ = AXIsProcessTrustedWithOptions(options)
if !startTap() {
  log("waiting for the Accessibility permission")
  Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { timer in
    if startTap() {
      timer.invalidate()
    }
  }
}

app.run()
