// Local spelling only. A dictionary match is evidence for an accent, not for splitting
// an arbitrary word in two. In particular, "ico" does not make "nico" into "n'ico".
import Foundation

func keepCase(_ fix: String, like typed: String) -> String {
  if typed == typed.uppercased() { return fix.uppercased() }
  return typed.first?.isUppercase == true ? fix.prefix(1).uppercased() + fix.dropFirst() : fix
}

final class FrenchSpelling {
  // The event tap is the only writer. Worker results arrive between keystrokes.
  // Last-resort lookups only populate this cache, never edit an earlier word.
  private let core = Vocabulary.core
  private var extra: [String: WordFacts] = [:]
  private var previous: [String: WordFacts] = [:]

  private func facts(_ word: String) -> WordFacts? {
    core[word] ?? extra[word] ?? previous[word]
  }

  func needsLookup(_ word: String) -> Bool {
    word.count >= 3 && word.count <= 32 && isWord(word) && facts(word) == nil &&
      Self.common[word] == nil && Self.traditional[word] == nil && !Self.borrowedWords.contains(word)
  }

  func cache(_ results: [String: WordFacts]) {
    if extra.count >= 2048 {
      previous = extra
      extra = [:]
    }
    for (word, value) in results where core[word] == nil { extra[word] = value }
  }

  func isValid(_ word: String) -> Bool { facts(word)?.french == true }
  private func isEnglish(_ word: String) -> Bool { facts(word)?.english == true }
  func accents(_ word: String) -> [String] { facts(word)?.accents ?? [] }

  // Mixed case and digits are common in project names and identifiers.
  func isWord(_ w: String) -> Bool {
    w.allSatisfy(\.isLetter) && (w.dropFirst().allSatisfy(\.isLowercase) || w == w.uppercased())
  }

  static let traditional = [
    "sil": "s'il", "sils": "s'ils", "plait": "plaît", "connaitre": "connaître", "reconnaitre": "reconnaître", "deplait": "déplaît", "connait": "connaît",
    "reconnait": "reconnaît", "parait": "paraît", "apparait": "apparaît", "disparait": "disparaît", "nait": "naît",
    "boite": "boîte", "boites": "boîtes", "gout": "goût", "gouts": "goûts", "cout": "coût", "couts": "coûts",
    "coute": "coûte", "coutent": "coûtent", "couter": "coûter", "aout": "août", "maitre": "maître",
    "maitresse": "maîtresse", "chaine": "chaîne", "chaines": "chaînes", "fraiche": "fraîche",
    "fraiches": "fraîches", "entrainement": "entraînement", "entrainer": "entraîner", "traine": "traîne",
    "trainer": "traîner", "ile": "île", "iles": "îles", "huitre": "huître", "huitres": "huîtres", "diner": "dîner",
    "flute": "flûte", "bruler": "brûler", "brule": "brûle", "abime": "abîme", "abimer": "abîmer",
    "piqure": "piqûre", "surement": "sûrement", "enchainer": "enchaîner", "enchaine": "enchaîne",
  ]

  // High-confidence forms, including those the spellchecker accepts without an apostrophe.
  // "jetais" also exists as a form of jeter. Preserve "je jetais" in that context.
  private static let common = [
    "ca": "ça", "cest": "c'est", "cetait": "c'était", "cetaient": "c'étaient",
    "jai": "j'ai", "javais": "j'avais", "jaurai": "j'aurai", "jaurais": "j'aurais",
    "jetais": "j'étais", "jen": "j'en", "jy": "j'y", "jaime": "j'aime", "jaimerais": "j'aimerais",
    "marrive": "m'arrive", "tarrive": "t'arrive", "marrivent": "m'arrivent", "tarrivent": "t'arrivent",
    "marriver": "m'arriver", "tarriver": "t'arriver", "marrivait": "m'arrivait", "tarrivait": "t'arrivait",
    "marrivera": "m'arrivera", "tarrivera": "t'arrivera", "marriverait": "m'arriverait", "tarriverait": "t'arriverait",
    "quon": "qu'on", "quil": "qu'il", "quils": "qu'ils", "quun": "qu'un", "quune": "qu'une",
    "quelquun": "quelqu'un", "quelquune": "quelqu'une", "aujourdhui": "aujourd'hui",
    "detre": "d'être", "jessaie": "j'essaie", "presquile": "presqu'île", "daccord": "d'accord", "dailleurs": "d'ailleurs", "dabord": "d'abord",
    "dapres": "d'après", "dou": "d'où", "nimporte": "n'importe", "sest": "s'est",
    "lidee": "l'idée", "lapp": "l'app", "lurl": "l'url", "lheure": "l'heure", "lecole": "l'école",
    "lecran": "l'écran", "dautre": "d'autre", "dautres": "d'autres",
    "jusqua": "jusqu'à", "jusquà": "jusqu'à", "jouvre": "j'ouvre", "texplique": "t'explique",
    "taider": "t'aider", "saffiche": "s'affiche", "safficher": "s'afficher", "sappelle": "s'appelle",
    "naffiche": "n'affiche", "nutilise": "n'utilise", "nexiste": "n'existe", "narrive": "n'arrive",
    "dafficher": "d'afficher", "denvoyer": "d'envoyer", "demail": "d'email", "dimage": "d'image",
    "dacces": "d'accès", "derreur": "d'erreur", "dagent": "d'agent",
    "lemail": "l'email", "lutilisateur": "l'utilisateur", "lerreur": "l'erreur", "lhistorique": "l'historique",
    "linterieur": "l'intérieur", "lacces": "l'accès", "lannee": "l'année", "letat": "l'état",
    "ladresse": "l'adresse", "lobjectif": "l'objectif", "lancien": "l'ancien", "lancienne": "l'ancienne",
    "lintegralite": "l'intégralité", "lusage": "l'usage", "labonnement": "l'abonnement", "laction": "l'action",
    "lediteur": "l'éditeur", "loption": "l'option", "linverse": "l'inverse", "lajouter": "l'ajouter",
    "tres": "très", "deja": "déjà", "apres": "après", "etre": "être", "ete": "été",
    "francais": "français", "bientot": "bientôt", "dictee": "dictée", "creer": "créer",
  ]

  private static let subjects: Set<String> = [
    "je", "tu", "il", "elle", "on", "nous", "vous", "ils", "elles", "qui", "ca", "cela",
    "ne", "personne", "rien", "tout", "ce",
  ]
  private static let pronounForms: [String: Set<String>] = [
    "je": ["tai", "lai", "nai", "ny", "my", "men", "ten", "len", "nen", "ty", "tavais", "lavais", "navais"],
    "tu": ["mas", "las", "nas", "tes", "nes", "ty", "ny", "men", "ten", "nen", "mavais", "lavais", "navais"],
    "il": ["na", "ny", "sy", "men", "ten", "sen", "nen", "nest", "setait", "netait", "navait", "mavait", "tavait"],
    "ils": ["mont", "tont", "lont", "nont", "ny", "sy", "men", "ten", "sen", "nen", "netaient", "setaient"],
    "nous": ["navons", "ny", "nen"], "vous": ["navez", "ny", "nen"],
  ]
  // Only allow a verbal clitic with a known verb family. Reject short dictionary
  // fragments, nouns and arbitrary suffixes even when NSSpellChecker accepts them.
  private static let verbStems = [
    "accept", "achet", "activ", "ador", "adress", "affich", "aid", "aim", "ajout", "amelior", "amus",
    "annonc", "annul", "appel", "apprend", "arret", "arriv", "assur", "attend", "automat", "avanc",
    "avou", "ecout", "ecri", "effac", "eloign", "empech", "enlev", "ennui", "enregistr", "entend",
    "entrain", "envoi", "envoy", "esper", "essay", "excus", "execut", "exist", "expliqu", "hesit", "imagin",
    "inquiet", "inscri", "install", "interess", "invit", "occup", "offr", "optimis", "organis", "oubli",
    "ouvr", "utilis",
  ]
  private static let shortNouns: Set<String> = [
    "ami", "air", "an", "ans", "app", "api", "art", "eau", "ete", "ide", "ile", "oeil", "or", "url",
    "aide", "avis", "auto", "hier", "idee", "info", "ordi", "outil", "abord", "autre", "apres", "avant",
  ]
  // Even in French these typically refer to an app, a format or an English command.
  private static let borrowedWords: Set<String> = [
    "here", "there", "edit", "medium", "meat", "meta", "reel", "reels", "pre", "gate", "haiku",
    "depends", "trainer", "cover", "cold", "call", "test", "cam", "quest", "quit", "nico", "laura",
  ]
  private static let inFrench = [
    "tot": "tôt", "tete": "tête", "thailande": "thaïlande", "cafe": "café", "dy": "d'y",
    "grace": "grâce", "meme": "même", "premiere": "première", "telephone": "téléphone",
  ]

  func isUnambiguous(_ word: String) -> Bool {
    let w = word.lowercased()
    return Self.common[w] != nil || ["sil", "sils", "plait"].contains(w)
  }

  func fix(_ typed: String, previous: String?, french: Bool) -> String {
    if previous == "jusqu'", typed.lowercased() == "a" { return keepCase("à", like: typed) }
    guard typed.count >= 2, isWord(typed) else { return typed }
    let word = typed.lowercased()
    let prev = previous ?? ""
    if word == "jetais" && ["je", "tu"].contains(prev) { return typed }
    if let fix = Self.common[word] {
      // Do not add a second apostrophe inside an unknown token. French
      // prefixes can still precede an elision, as in "d'aujourd'hui".
      if prev.hasSuffix("'"), fix.contains("'"), !["d'", "qu'", "l'", "jusqu'"].contains(prev) { return typed }
      return keepCase(fix, like: typed)
    }
    if Self.borrowedWords.contains(word) { return typed }
    if french {
      if word == "prive", prev == "en" { return keepCase("privé", like: typed) }
      if word == "resume", ["je", "il", "elle", "on", "tu", "ca"].contains(prev) {
        return keepCase("résume", like: typed)
      }
      if word == "cote", ["a", "de", "du", "mon", "ton", "son"].contains(prev) {
        return keepCase("côté", like: typed)
      }
      if let fix = Self.inFrench[word] { return keepCase(fix, like: typed) }
    }
    if let fix = Self.traditional[word], french || !isEnglish(word) || isUnambiguous(typed) {
      return keepCase(fix, like: typed)
    }
    if ["dun", "dune"].contains(word), !["une", "la", "cette", "ma", "sa", "grande"].contains(prev),
       french || word == "dun" && !isEnglish(word) {
      return keepCase("d'" + word.dropFirst(), like: typed)
    }
    if Self.subjects.contains(prev) {
      let subject = ["ils", "elles"].contains(prev) ? "ils" : (Self.pronounForms[prev] != nil ? prev : "il")
      if Self.pronounForms[subject]?.contains(word) == true, !(prev == "on" && isEnglish(word) && word != "nest") {
        let rest = String(word.dropFirst())
        return keepCase(String(word.prefix(1)) + "'" + (accentsIfNeeded(rest) ?? rest), like: typed)
      }
    }
    guard !isValid(word) else { return typed }
    // For an ambiguous initial word we can wait for the following word instead.
    if !french && isEnglish(word) { return typed }
    if let fix = accents(word).first { return keepCase(fix, like: typed) }
    if (facts(word) != nil || Self.safeContractions.contains(word)), !isEnglish(word), let fix = elision(word) { return keepCase(fix, like: typed) }
    return typed
  }

  private static let safeContractions: Set<String> = [
    "jecris", "tenvoie", "jenvoie", "daide", "lapplication", "lutiliser", "dorigine", "davoir", "dutiliser",
    "loutil", "lagent", "lautre", "larticle", "limage", "linstant", "limpression", "loffre", "largent",
    "linterface", "dargent", "dattendre", "dajouter", "jarrive", "jespere", "jutilise", "soccupe", "moccupe",
  ]

  private func accentsIfNeeded(_ word: String) -> String? {
    isValid(word) ? nil : accents(word).first
  }

  private func elision(_ word: String) -> String? {
    if word.hasPrefix("qu") {
      let rest = String(word.dropFirst(2))
      guard ["en", "au", "aux", "avant", "apres", "aucun", "aucune", "avec", "ici", "alors"].contains(rest)
      else { return nil }
      return "qu'" + (accentsIfNeeded(rest) ?? rest)
    }
    guard let prefix = word.first, "jldnmts".contains(prefix) else { return nil }
    let rest = String(word.dropFirst())
    guard let first = plain(rest).first, "aeiouh".contains(first) else { return nil }
    let key = plain(rest)
    if prefix == "d" || prefix == "l" {
      guard Self.shortNouns.contains(key) || (rest.count >= 5 && !key.hasSuffix("s")) else { return nil }
    } else {
      guard Self.verbStems.contains(where: key.hasPrefix) else { return nil }
    }
    let fixed = accentsIfNeeded(rest) ?? rest
    guard isValid(fixed) else { return nil }
    return String(prefix) + "'" + fixed
  }
}
