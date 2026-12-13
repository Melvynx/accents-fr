import AppKit

// Only for an ambiguous verb at the start of a new typing session. No whole-field
// reads or clipboard access. Unsupported fields and slow apps simply skip this hint.
func recentText(endingIn word: String, pid: pid_t) -> String? {
  let app = AXUIElementCreateApplication(pid)
  AXUIElementSetMessagingTimeout(app, 0.008)
  func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
    return value
  }
  guard let focus = attribute(app, kAXFocusedUIElementAttribute), CFGetTypeID(focus) == AXUIElementGetTypeID() else { return nil }
  let field = focus as! AXUIElement
  AXUIElementSetMessagingTimeout(field, 0.008)
  guard let role = attribute(field, kAXRoleAttribute) as? String,
        [kAXTextAreaRole, kAXTextFieldRole].contains(role),
        attribute(field, kAXSubroleAttribute) as? String != kAXSecureTextFieldSubrole,
        let selection = attribute(field, kAXSelectedTextRangeAttribute), CFGetTypeID(selection) == AXValueGetTypeID()
  else { return nil }
  var range = CFRange()
  guard AXValueGetValue(selection as! AXValue, .cfRange, &range),
        range.length == 0, range.location > word.utf16.count + 1 else { return nil }
  let count = min(range.location, 32)
  range = CFRange(location: range.location - count, length: count)
  guard let query = AXValueCreate(.cfRange, &range) else { return nil }
  var value: CFTypeRef?
  guard AXUIElementCopyParameterizedAttributeValue(field, kAXStringForRangeParameterizedAttribute as CFString,
                                                   query, &value) == .success,
        let suffix = value as? String, suffix.utf16.count == count else { return nil }
  return suffix
}

// NSSpellChecker stays on the AppKit thread. It can take tens of milliseconds on a
// busy Mac. The tap asks ahead and consumes results only if they are already available.
func lookupWord(_ word: String) -> [String: WordFacts] {
  dispatchPrecondition(condition: .onQueue(.main))
  let speller = NSSpellChecker.shared
  func valid(_ w: String, _ language: String) -> Bool {
    speller.checkSpelling(of: w, startingAt: 0, language: language, wrap: false,
                          inSpellDocumentWithTag: 0, wordCount: nil).location == NSNotFound
  }

  var results = [String: WordFacts]()
  func inspect(_ w: String) {
    let good = valid(w, "fr")
    let english = valid(w, "en")
    var variants = [String]()
    if !good || w.hasSuffix("e") || w.hasSuffix("es") {
      let guesses = speller.guesses(forWordRange: NSRange(w.startIndex..., in: w),
                                    in: w, language: "fr", inSpellDocumentWithTag: 0) ?? []
      let key = plain(w)
      variants = guesses.filter { guess in
        guess != w && guess == guess.lowercased() && guess.count == w.count && plain(guess) == key
          && zip(w, guess).allSatisfy { a, b in a == b || a.isASCII }
      }
    }
    results[w] = WordFacts(french: good, english: english, accents: variants)
    for variant in variants { results[variant] = WordFacts(french: true) }
  }

  inspect(word)
  if let facts = results[word], !facts.french, !facts.english, facts.accents.isEmpty,
     let first = word.first, "jldnmtsq".contains(first) {
    let rest = String(word.dropFirst(word.hasPrefix("qu") ? 2 : 1))
    if rest.count >= 2, let initial = plain(rest).first, "aeiouh".contains(initial),
       Vocabulary.core[rest] == nil { inspect(rest) }
  }
  return results
}
