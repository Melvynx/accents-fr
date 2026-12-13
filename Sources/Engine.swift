// The brain of Accents FR: follows what is typed, word by word, and decides what to fix.
// It only adds accents (never changes letters), and only in French sentences:
// - spelling: a word that does not exist without accents (francais -> français)
// - context: words that exist both ways, decided from the words around them
//   (je suis passe -> passé, il va a la plage -> à, ou es-tu -> où, il est la. -> là)

import Foundation

struct Edit {
  let delete: Int   // characters to erase before the cursor
  let insert: String
  var removed = ""  // what those erased characters were, to put them back
  let old: String
  let new: String
}

struct Token {
  var text: String      // the word as it is on screen
  var sep: String = ""  // what was typed right after it (space, apostrophe, hyphen...)
  var final = false     // its next word is known: it will never change again

  var followsWord: Bool { sep.allSatisfy { $0 == " " || $0 == "’" || $0 == "'" || $0 == "-" } }
  var key: String { plain(text) + (sep.first == "'" || sep.first == "’" ? "'" : "") }
}

func plain(_ s: String) -> String {
  if s.utf8.allSatisfy({ $0 < 128 }) { return s.lowercased() }
  return s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "fr"))
}

final class Engine {
  static let separators: Set<Character> = [" ", ".", ",", ";", ":", "!", "?", "(", ")", "-", "\"", "'", "’", "\n"]
  static let enders: Set<Character> = [".", "!", "?", "\n"]
  static let closers: Set<Character> = [".", ",", ";", ":", "!", "?", ")", "\n"]

  static let subjects: Set<String> = [
    "il", "elle", "on", "y", "qui", "ca", "cela", "n'", "l'", "m'", "t'", "qu'", "en", "lui", "tout", "rien",
    "personne", "chacun", "quelqu'", "ce",
  ]
  static let haveForms: Set<String> = [
    "ai", "as", "a", "avons", "avez", "ont", "avais", "avait", "avions", "aviez", "avaient", "aurai", "auras",
    "aura", "aurons", "aurez", "auront", "aurais", "aurait", "aurions", "auriez", "auraient", "avoir", "ayant", "eu",
  ]
  static let beForms: Set<String> = [
    "suis", "es", "est", "sommes", "etes", "sont", "etais", "etait", "etions", "etiez", "etaient", "serai",
    "seras", "sera", "serons", "serez", "seront", "serais", "serait", "serions", "seriez", "seraient", "etre", "ete",
  ]
  static let adverbs: Set<String> = [
    "pas", "bien", "deja", "jamais", "tout", "toujours", "encore", "trop", "tres", "vraiment", "aussi", "plus",
    "mal", "presque", "enfin", "recemment", "rien", "souvent", "beaucoup", "peu", "vite", "juste", "finalement",
  ]
  // Words that also exist with é but are almost always meant without it after "est" / "a"
  static let notParticiples: Set<String> = [
    "calme", "sale", "vide", "fixe", "double", "rose", "ferme", "envie", "entre", "contre", "genre", "elle",
    "cette", "comme", "celle", "notre", "votre", "toute", "autre", "meme", "quelque", "presque", "rare", "chance",
    "pire", "simple", "libre", "propre", "juste", "seule", "grande", "petite", "bonne", "belle", "telle", "marre",
  ]
  // Ends like a verb but is a noun or adjective: never "à" / "dû" because of it
  static let notInfinitives: Set<String> = [
    "notre", "votre", "autre", "entre", "contre", "mere", "pere", "frere", "hier", "cher", "fer", "mer", "ver",
    "hiver", "super", "dernier", "premier", "papier", "cahier", "fichier", "dossier", "metier", "quartier",
    "panier", "entier", "janvier", "fevrier", "chantier", "atelier", "escalier", "courrier", "clavier",
    "calendrier", "plaisir", "desir", "soir", "espoir", "noir", "miroir", "couloir", "avenir", "livre", "lettre",
    "titre", "metre", "maitre", "chiffre", "nombre", "ombre", "chambre", "membre", "libre", "propre", "pauvre",
    "rare", "leur", "monsieur", "poivre", "sucre", "beurre", "verre", "pierre", "guerre", "terre", "air",
  ]
  static let toWords: Set<String> = [  // "a" followed by these is "à"
    "demain", "bientot", "plus", "toi", "moi", "vous", "nous", "eux", "cause", "part", "cote", "travers",
    "propos", "chaque", "peine", "nouveau", "midi", "minuit", "tous", "toutes", "pied", "velo", "jamais",
    "partir", "quel", "quelle", "quels", "quelles", "condition", "fond", "droite", "gauche", "tout",
  ]
  static let whereNext: Set<String> = [  // "ou" followed by these is "où"
    "est", "es", "sont", "etes", "suis", "sommes", "vas", "va", "vais", "allez", "allons", "vont", "en", "etait",
    "etais", "habites", "habite", "habitez", "se", "s'", "ca", "ce", "c'", "j'", "tu", "t'", "on", "trouve",
    "trouves", "mets", "met", "etiez", "il", "elle", "ils", "elles", "vous", "nous",
  ]
  static let thereNext: Set<String> = [  // "est la" followed by these is "là"
    "que", "qu'", "pour", "depuis", "quand", "ou", "et", "mais", "si", "aussi", "maintenant", "demain",
  ]
  static let thereBefore: Set<String> = [  // "celle-la", "ce jour-la"
    "celle", "celui", "ceux", "celles", "jour", "moment", "fois", "soir", "matin", "temps", "gars", "mec", "truc",
    "type", "coup", "annee", "semaine", "heure", "nuit", "mois",
  ]
  static let thereAfter: Set<String> = ["bas", "dedans", "dessus", "dessous", "haut"]
  static let determiners: Set<String> = [
    "la", "le", "les", "l'", "un", "une", "des", "ce", "cette", "ces", "mon", "ma", "mes", "ton", "ta", "tes",
    "son", "sa", "ses", "notre", "votre", "leur", "leurs",
  ]
  static let sinceNext: Set<String> = ["que", "qu'", "demain", "maintenant", "lors", "aujourd'"]

  private var history: [Token] = []
  private var word = ""
  let spelling = FrenchSpelling()
  var pendingWord: String { word }
  var needsContext: Bool { history.isEmpty && Self.frequentVerbs[plain(word)] != nil }
  private var inCode = false
  private var skipToken = false
  private var pendingDot = false
  private static let compoundStarts: Set<String> = [
    "peut", "quest", "celle", "celui", "ceux", "celles", "la", "est", "suis", "rendez", "prends",
    "vas", "va", "allez", "etais", "dites", "avez", "es", "as", "etes", "sont", "faites",
  ]
  // Words never corrected, without accents or case ("hermes"): filled from the list in the menu
  var keep: Set<String> = []

  private func kept(_ w: String) -> Bool { keep.contains(plain(w)) }

  func reset() {
    history.removeAll(keepingCapacity: true)
    word = ""
    inCode = false
    skipToken = false
    pendingDot = false
  }

  func backspace() {
    if pendingDot { pendingDot = false; return }
    if skipToken || inCode { return }
    guard word.isEmpty else { word.removeLast(); return }
    // Erased back into the previous word: pick it up again, so "desactiv" + "er" is still one word
    guard var last = history.popLast() else { return }
    if last.sep.count > 1 {
      last.sep.removeLast()
      history.append(last)
    } else {
      word = last.text
    }
  }

  // Do not start a fresh French word in the middle of a path, address, handle or identifier.
  // A dot only ends the sentence once we see a space or punctuation. At "prenom." we
  // cannot yet tell if the user is typing "prenom.nom@example.com".
  func type(_ ch: Character) -> Edit? {
    if ch == "\n" && (inCode || skipToken) { reset(); return nil }
    if ch == "\u{60}" {
      let entering = !inCode
      reset()
      inCode = entering
      return nil
    }
    if inCode { return nil }
    if skipToken {
      if ch.isWhitespace { reset() }
      return nil
    }
    if pendingDot {
      pendingDot = false
      if ch.isWhitespace || Self.closers.contains(ch) || ch == "\"" || ch == "»" {
        guard let edit = boundary(".") else { return nil }
        return Edit(delete: edit.delete + 1, insert: edit.insert + ".", removed: edit.removed + ".",
                    old: edit.old, new: edit.new)
      }
      skipRestOfToken()
      return nil
    }
    if ch.isLetter || ch.isNumber {
      if word.count >= 48 { skipRestOfToken() } else { word.append(ch) }
      return nil
    }
    if ch == ".", !word.isEmpty { pendingDot = true; return nil }
    if ch == "-", !Self.compoundStarts.contains(plain(word)) {
      skipRestOfToken()
      return nil
    }
    if Self.separators.contains(ch) { return boundary(ch) }
    if ch.isWhitespace { reset() } else { skipRestOfToken() }
    return nil
  }

  private func skipRestOfToken() {
    reset()
    skipToken = true
  }

  private func boundary(_ b: Character) -> Edit? {
    defer {
      if Self.enders.contains(b) { history.removeAll(keepingCapacity: true) }
      // Bound the recognizer's work even in a long, unpunctuated prompt.
      if history.count > 24 { history.removeFirst(history.count - 24) }
    }
    let current = word
    word = ""

    // "il est la ." or "tu es ou ?": the sentence ends after a space
    if current.isEmpty {
      guard let i = history.indices.last else { return nil }
      var edit: Edit? = nil
      if !history[i].final && Self.closers.contains(b) && isFrench() {
        let before = history[i]
        history[i].text = fixAtEnd(i, closer: b)
        history[i].final = true
        if history[i].text != before.text {
          edit = diff(before.text + before.sep, history[i].text + before.sep)
        }
      }
      if history[i].sep.count >= 4 { history.removeAll() }
      else { history[i].sep.append(b) }
      return edit
    }

    let french = isFrench(extra: current)
    guard (french || spelling.isUnambiguous(current)), spelling.isWord(current) || current.first?.isNumber == true else {
      history.append(Token(text: current, sep: String(b), final: true))
      return nil
    }

    // Never replay a long run of keys in order to change a single letter further back.
    let open = history.last.map { !$0.final && $0.followsWord && current.count + $0.sep.count <= 24 } ?? false
    let oldTail = (open ? history.last!.text + history.last!.sep : "") + current
    history.append(Token(text: current, sep: String(b)))
    let first = history.count - 1
    var i = first

    if !kept(current) {
      let prev = history.dropLast().last
      let lower = current.lowercased()
      if (lower == "tache" || lower == "taches"), describesTask(at: i) {
        history[i].text = keepCase(current.count == 5 ? "tâche" : "tâches", like: current)
      } else {
        history[i].text = spelling.fix(current, previous: prev?.followsWord == true ? prev?.key : nil,
                                       french: french && first > 0)
      }
    }
    // "c'est" is kept as two words ("c'" + "est") so the rules see "est"
    if let quote = history[i].text.firstIndex(of: "'"), history[i].text.index(after: quote) < history[i].text.endIndex {
      let rest = String(history[i].text[history[i].text.index(after: quote)...])
      history[i].text = String(history[i].text[..<quote])
      history[i].sep = "'"
      history[i].final = true
      history.append(Token(text: rest, sep: String(b)))
      i += 1
    }
    if open {
      history[first - 1] = fixPrevious(first - 1)
      history[first - 1].final = true
    }
    history[i].text = fixParticiple(i, typed: i == first ? current : history[i].text)
    if Self.closers.contains(b) {
      history[i].text = fixAtEnd(i, closer: b)
      history[i].final = true
    }

    let newTail = (open ? history[first - 1].text + history[first - 1].sep : "")
      + history[first..<i].map { $0.text + $0.sep }.joined() + history[i].text
    return oldTail == newTail ? nil : diff(oldTail, newTail)
  }

  // Erasing back into a fixed word (the space, then one more backspace) puts back what was typed.
  // A word the dictionary does not know (hermes -> hermès) also goes in the list of words never corrected;
  // a context fix (a -> à, passe -> passé) does not, or the rule would stop working everywhere.
  func undo(_ fix: Edit) -> (edit: Edit, keep: String?) {
    reset()
    let keep = fix.old.contains(" ") || fix.old.isEmpty || spelling.isValid(fix.old.lowercased()) ? nil : fix.old
    let edit = Edit(delete: fix.insert.count, insert: fix.removed, old: fix.new, new: fix.old)
    return (edit, keep)
  }

  // Erase only from the first character that changes: francais -> erase "cais", type "çais"
  private func diff(_ old: String, _ new: String) -> Edit {
    let a = Array(old), b = Array(new)
    var same = 0
    while same < min(a.count, b.count) && a[same] == b[same] { same += 1}
    let before = old.split(separator: " "), after = new.split(separator: " ")
    // An elision can join two words. Undo and history need both original words.
    if before.count != after.count {
      return Edit(delete: a.count - same, insert: String(b[same...]), removed: String(a[same...]), old: old, new: new)
    }
    let words = zip(before, after).filter { $0 != $1 }
    return Edit(
      delete: a.count - same, insert: String(b[same...]), removed: String(a[same...]),
      old: words.map { String($0.0) }.joined(separator: " "), new: words.map { String($0.1) }.joined(separator: " "))
  }

  // MARK: Language

  // Inspect only nearby markers. Never start a language model from an event tap.
  private static let frenchMarkers: Set<String> = [
    "je", "tu", "il", "elle", "ils", "elles", "nous", "vous", "j'", "c'", "qu'", "l'", "d'", "n'",
    "au", "aux", "le", "la", "les", "un", "une", "des", "du", "avec", "dans", "pour", "mon", "mes", "ton",
    "qui", "que", "quoi", "comment", "quand", "pourquoi", "pas", "suis", "sont", "veux", "faut",
    "meme", "si", "bonjour", "salut", "merci", "stp", "cest", "jai", "deja", "francais", "bientot", "demain",
  ]
  private static let englishMarkers: Set<String> = [
    "i", "the", "this", "that", "these", "those", "you", "we", "they", "he", "she", "your", "my", "our",
    "new", "user", "folder", "check", "open", "need", "there", "here", "please", "to", "with", "and", "or", "it", "is", "are", "for", "of", "from", "will",
  ]

  private func isFrench(extra: String = "") -> Bool {
    func marker(_ key: String) -> Bool? {
      if Self.frenchMarkers.contains(key) { return true }
      if Self.englishMarkers.contains(key) { return false }
      return nil
    }
    if let result = marker(plain(extra)) { return result }
    for token in history.suffix(8).reversed() {
      if let result = marker(token.key) { return result }
    }
    return true
  }

  // MARK: Rules

  private func isInfinitive(_ w: String) -> Bool {
    let p = plain(w)
    return p.count >= 4 && !Self.notInfinitives.contains(p) && !p.hasSuffix("ier")
      && ["er", "ir", "re", "oir"].contains(where: { p.hasSuffix($0) }) && spelling.isValid(w.lowercased())
  }

  // After être many ordinary adjectives also have a rare past participle ("c'est grave").
  // After avoir retain the verbal reading ("j'ai gravé").
  private static let adjectives: Set<String> = [
    "grave", "dingue", "complexe", "active", "actives", "dure", "forme", "courte", "longue", "riche",
    "enorme", "jeune", "legitime", "juste", "facile", "forte", "normale", "possible", "proche", "seconde",
    "utile", "sale", "limite", "stable", "correcte", "complete", "bonnes", "belles",
  ]

  // Spellchecker guesses vary by app and language settings. A common verb with a known
  // auxiliary should not depend on whether the dictionary also suggests the participle.
  private static let frequentVerbs = [
    "verifie": ("vérifie", "vérifié"), "prepare": ("prépare", "préparé"), "cree": ("crée", "créé"),
    "gere": ("gère", "géré"), "prefere": ("préfère", "préféré"), "arrete": ("arrête", "arrêté"),
    "desactive": ("désactive", "désactivé"), "genere": ("génère", "généré"), "recupere": ("récupère", "récupéré"),
    "repete": ("répète", "répété"), "redige": ("rédige", "rédigé"), "realise": ("réalise", "réalisé"),
    "developpe": ("développe", "développé"), "decide": ("décide", "décidé"), "recree": ("recrée", "recréé"),
    "remplace": ("remplace", "remplacé"), "teste": ("teste", "testé"), "corrige": ("corrige", "corrigé"),
    "telecharge": ("télécharge", "téléchargé"), "deplace": ("déplace", "déplacé"),
    "implemente": ("implémente", "implémenté"), "reutilise": ("réutilise", "réutilisé"),
    "separe": ("sépare", "séparé"), "evite": ("évite", "évité"),
    "envoye": ("envoyé", "envoyé"), "termine": ("termine", "terminé"), "ajoute": ("ajoute", "ajouté"),
  ]

  private func auxiliary(before i: Int) -> String? {
    for j in (max(0, i - 4)..<i).reversed() {
      let token = history[j]
      guard token.followsWord, token.text.lowercased() != "à" else { return nil }
      let key = String(token.key.split(separator: "'").last ?? "")
      if Self.adverbs.contains(key) { continue }
      return Self.haveForms.contains(key) || Self.beForms.contains(key) ? key : nil
    }
    return nil
  }

  // When typing resumed in the middle of a sentence, use only the immediate suffix
  // ending at this exact word. Never infer a rule across a selection or punctuation.
  var precedingText: ((String) -> String?)?

  private func hasVisibleAuxiliary(_ typed: String) -> Bool {
    guard let context = precedingText?(typed), context.hasSuffix(" " + typed) else { return false }
    let before = context.dropLast(typed.count + 1)
    let tokens = before.split(separator: " ").suffix(4)
    for token in tokens.reversed() {
      let lower = token.lowercased().replacingOccurrences(of: "’", with: "'")
      if Self.adverbs.contains(plain(lower)) { continue }
      if ["j'ai", "j'avais", "j'aurais", "j'étais", "c'est", "c'était", "l'a", "m'a", "t'a", "n'a", "s'est"].contains(lower) {
        return true
      }
      return lower != "à" && (Self.haveForms.contains(plain(lower)) || Self.beForms.contains(plain(lower)))
    }
    return false
  }

  private func fixParticiple(_ i: Int, typed: String) -> String {
    let w = history[i].text
    let lower = typed.lowercased()
    let p = plain(typed)
    guard p.count >= 4, lower.hasSuffix("e") || lower.hasSuffix("es"),
          !Self.notParticiples.contains(p), !kept(w), spelling.isWord(typed) else { return w }
    let aux = auxiliary(before: i)
    if let (present, past) = Self.frequentVerbs[p] {
      if aux != nil || (i == 0 && hasVisibleAuxiliary(typed)) { return keepCase(past, like: typed) }
      if lower == p && (i > 0 || w != typed || p == "verifie") {
        return keepCase(present, like: typed)
      }
      return w
    }
    guard let aux, !(Self.beForms.contains(aux) && Self.adjectives.contains(p)) else { return w }

    let options = spelling.accents(lower)
    for ending in ["é", "és", "ée", "ées"] where p.hasSuffix(plain(ending)) {
      if let fix = options.first(where: { $0.hasSuffix(ending) }) {
        return keepCase(fix, like: typed)
      }
      let candidate = String(lower.dropLast(ending.count)) + ending
      if spelling.isValid(candidate) { return keepCase(candidate, like: typed) }
    }
    return w
  }

  private static let beforeTo: Set<String> = [
    "vais", "vas", "va", "vont", "allons", "allez", "aller", "rends", "rendez", "pense", "penser",
    "penses", "demande", "demander", "donne", "donner", "envoie", "envoyer", "parle", "parler",
    "travaille", "travailler", "habite", "habiter", "reviens", "retourne", "viens", "vient", "arrive",
    "passe", "passer", "reste", "rester", "commence", "commencer", "aide", "aider", "cherche", "chercher",
    "mal", "acces", "grace", "face", "suite", "pret", "prete", "jusqu'", "moi", "toi", "eux", "soi",
  ]
  private static let beforeWhere: Set<String> = [
    "d'", "la", "jour", "endroit", "moment", "fois", "ville", "pays", "cas", "heure", "monde",
    "sais", "sait", "savez", "savoir", "vois", "voir", "montre", "dis", "dire", "demande", "demander",
    "importe", "partout", "explique", "trouve", "trouver", "voici", "voila", "comprends", "cherche",
  ]

  // A task and a stain differ by one accent. Leave an isolated "tache" alone.
  private func describesTask(at i: Int) -> Bool {
    guard i >= 2, history[i - 1].sep == " ", history[i - 2].sep == " " else { return false }
    let previous = history[i - 1].key
    if ["nouvelle", "nouvelles", "prochaine", "prochaines"].contains(previous) { return true }
    guard Self.determiners.contains(previous) || previous == "de" else { return false }
    return ["relance", "relancer", "lance", "lancer", "termine", "terminer", "execute", "executer", "reprends",
            "reprendre", "liste", "gestion", "gestionnaire", "planifie", "planifier", "annule", "assigne",
            "cree", "creer", "ajoute", "ajouter", "priorite"].contains(history[i - 2].key)
  }

  private func shouldAccentA(_ k: Int, prev: String, next: Token) -> Bool {
    let n = next.key
    // A sign-off after a comma starts a new phrase, even after a capitalized name.
    if k > 0, history[k - 1].sep.contains(","), ["demain", "bientot", "midi"].contains(n) { return true }
    if Self.subjects.contains(prev) { return false }
    if ["mise", "mises"].contains(prev) && n == "jour" { return true }
    if Self.beforeTo.contains(prev) || Self.beForms.contains(prev) { return true }
    if ["acces", "besoin", "envie", "raison", "lieu", "peur", "fait", "ete", "deja", "du", "des", "un",
        "une", "pas", "bien", "encore", "aussi", "toujours", "reussi", "change"].contains(n) { return false }
    if k > 0 {
      if history[k - 1].text.first?.isUppercase == true { return false }
      if next.text.first?.isUppercase == true && !["il", "elle", "ce", "on"].contains(n) { return true }
      if k > 1 && Self.determiners.contains(history[k - 2].key) && !isInfinitive(next.text) { return false }
    }
    if n.first?.isNumber == true { return k == 0 || n.contains("h") || prev == "voit" }
    if isInfinitive(next.text) { return true }
    if Self.toWords.contains(n) && (k == 0 || !["plus", "tout", "jamais"].contains(n)) { return true }
    if k == 0 { return ["la", "l'", "paris", "distance", "temps", "proximite", "jour"].contains(n) }
    return ["lie", "lies", "liee", "liees", "reponds", "repondre", "assiste", "assister",
            "penses", "jusqu'", "participer", "reussir", "retour", "donner", "parler"].contains(prev)
  }

  // Words decided once the next word is known: a/à, ou/où, la/là, sur/sûr, du/dû, des/dès
  private func fixPrevious(_ k: Int) -> Token {
    var t = history[k]
    if kept(t.text) { return t }
    let next = history[k + 1]
    let n = next.key
    let before = k > 0 ? history[k - 1] : nil
    let prev = before?.key ?? ""

    switch t.text.lowercased() {
    case "a":
      if shouldAccentA(k, prev: prev, next: next) { t.text = keepCase("à", like: t.text) }
    case "ou":
      if Self.beforeWhere.contains(prev) || (k == 0 && Self.whereNext.contains(n)) {
        t.text = keepCase("où", like: t.text)
      }
    case "si" where t.sep == " " && (n == "il" || n == "ils"):
      t.text = String(t.text.prefix(1))
      t.sep = "'"
    case "memes" where ["les", "ces", "aux", "des"].contains(prev)
        && ["fichiers", "images", "pages", "mots", "choses", "options", "regles", "couleurs", "resultats",
            "informations", "parametres", "problemes", "noms", "dossiers", "donnees"].contains(n):
      t.text = keepCase("mêmes", like: t.text)
    // After a noun or a quoted expression, wait for the negation. Leave
    // English "nest" and product names such as "Google Nest" alone.
    case "nest" where t.sep == " " && (n == "pas" || n == "jamais") && (t.text == "nest" || k == 0):
      t.text = keepCase("n'est", like: t.text)
    case "quest" where n == "ce" && t.sep == "-":
      t.text = keepCase("qu'est", like: t.text)
    case "meme" where ["si", "pas", "chose", "quand", "pour", "avec", "les", "le", "la"].contains(n):
      t.text = keepCase("même", like: t.text)
    case "resume", "prepare", "cree", "details", "demo", "verifier", "preparer", "creer":
      if k == 0 && Self.frenchMarkers.contains(n) {
        let fix = t.key == "resume" ? "résume" : spelling.fix(t.text, previous: nil, french: true)
        t.text = keepCase(fix, like: t.text)
      }
    case "la":
      if Self.subjects.contains(prev) && ["fait", "vu", "dit", "pris", "mis", "lu", "eu", "su", "voulu"].contains(n) {
        t.text = keepCase("l'a", like: t.text)
      } else if n == "ou" && (k == 0 || Self.beForms.contains(prev)) {
        t.text = keepCase("là", like: t.text)
      } else if Self.thereAfter.contains(n) && (t.sep == " " || t.sep == "-") {
        t.text = keepCase("là", like: t.text)
        t.sep = "-"
      } else if before?.sep == "-" && Self.thereBefore.contains(prev) {
        t.text = keepCase("là", like: t.text)
      } else if Self.beForms.contains(prev) && Self.thereNext.contains(n) {
        t.text = keepCase("là", like: t.text)
      }
    case "sur", "sure", "surs", "sures":
      if (prev == "bien" && !Self.determiners.contains(n))
        || ((Self.beForms.contains(prev) || ["pas", "tres", "trop", "si", "aussi"].contains(prev))
          && ["que", "qu'", "de", "d'", "et", "mais"].contains(n))
      {
        t.text = keepCase("sûr" + t.key.dropFirst(3), like: t.text)
      }
    case "du":
      if Self.haveForms.contains(prev) && (isInfinitive(next.text) || ["le", "la", "les", "l'", "se", "me", "te"].contains(n)) { t.text = keepCase("dû", like: t.text) }
    case "des":
      if Self.sinceNext.contains(n) { t.text = keepCase("dès", like: t.text) }
    case "ma", "ta":
      // "il ma dit" -> "il m'a dit": after a subject it is never "my"
      if ["il", "elle", "on", "qui", "ca", "cela", "un", "personne"].contains(prev) {
        t.text = String(t.text.prefix(1)) + "'" + String(t.text.dropFirst())
      }
    default:
      break
    }
    return t
  }

  // Words decided by the end of the sentence: "il est la." -> là, "tu es ou ?" -> où, "t'es sur ?" -> sûr
  private func fixAtEnd(_ i: Int, closer: Character) -> String {
    let w = history[i].text
    if kept(w) { return w }
    let before = i > 0 ? history[i - 1] : nil
    let prev = before?.key ?? ""
    switch w.lowercased() {
    case "la":
      if before?.sep == "-" && !Self.thereBefore.contains(prev) { return w } // "prends-la."
      if Self.determiners.contains(prev) || prev == "de" { return w }
      return keepCase("là", like: w)
    case "ou" where closer == "?":
      return keepCase("où", like: w)
    case "sur", "sure", "surs", "sures":
      guard Self.beForms.contains(prev) || ["bien", "pas", "tres", "trop", "si", "aussi"].contains(prev) else { return w }
      return keepCase("sûr" + w.lowercased().dropFirst(3), like: w)
    case "du" where Self.haveForms.contains(prev):
      return keepCase("dû", like: w)
    default:
      return w
    }
  }
}
