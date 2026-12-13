// Run ./test.sh --benchmark. No event injection, log writes or AX calls.
import Foundation

let sentences = [
  "nico jai verifie ca ", "je suis passe chez toi hier. ", "the quick brown fox jumps over the lazy dog. ",
  "je veux une reponse precise et une experience complete. ", "cest tres tres tres puissant sil te plait. ",
  "il va a la plage. ", "elle est arrivee hier. ", "je suis a cote de lui. ", "il a du partir. ",
  "ca marche mais je voudrais une version rapide sur mon clavier anglais. ",
  "corrige les problemes lies a la derniere version de lapplication. ", "le site a acces au fichier. ",
  "creer une nouvelle fonctionnalite afin de faciliter les mises a jour. ", "ca devrait etre assez rapide. ",
  "une serie de modifications pour ameliorer la securite des donnees. ", "je ne comprends pas ce probleme. ",
  "we need to resume the current task and review details. ", "ouvre le fichier youtube-present. ",
  "https://example.com/creer/idee?ca=deja ", "je vais verifier ca avec jean a midi. ",
  "les possibilites sont deja enormes. ", "un rendez-vous a 14h. ", "est ce que tu es la ? ",
  "mon ordinateur est tres lent quand je dois travailler sous pression. ",
  "merci de verifier les acces et les parametres du nouveau compte. ",
  "francais dictee verification calendrier generalisation eleves gagner objectifs terminer effacer. ",
  "a bientot et merci pour tout. ", "deja ca cest fait mais jaimerais vraiment que ca marche. ",
]
let session = TypingSession()
func report(_ label: String, _ samples: [UInt64]) {
  let sorted = samples.sorted()
  func ms(_ q: Double) -> String { String(format: "%.4f", Double(sorted[Int(Double(sorted.count - 1) * q)]) / 1e6) }
  print("\(label) n=\(sorted.count) p50=\(ms(0.5))ms p95=\(ms(0.95))ms p99=\(ms(0.99))ms max=\(ms(1))ms >5ms=\(sorted.filter { $0 > 5_000_000 }.count)")
}
for runs in [1, 25] {
  var separators = [UInt64](), letters = [UInt64]()
  var changes = 0, replacements = 0
  var first = ""
  for _ in 0..<runs {
    for (index, text) in sentences.enumerated() {
      session.reset()
      var screen = ""
      for ch in text {
        let start = DispatchTime.now().uptimeNanoseconds
        session.focus(123, at: ProcessInfo.processInfo.systemUptime)
        let edit = session.type(ch)
        let elapsed = DispatchTime.now().uptimeNanoseconds - start
        if ch.isLetter { letters.append(elapsed) } else { separators.append(elapsed) }
        if let edit {
          precondition(screen.hasSuffix(edit.removed))
          screen.removeLast(edit.delete)
          screen += edit.insert
          changes += 1
          replacements += edit.insert.count
        }
        screen.append(ch)
      }
      if index == 0 { first = screen }
      if runs == 1 && CommandLine.arguments.contains("--sentences") { print("TEXT", screen) }
    }
  }
  precondition(first == "nico j'ai vérifié ça ")
  print("passes=\(runs) edits/pass=\(changes/runs) replacement characters/pass=\(replacements/runs)")
  report("letters", letters)
  report("boundaries", separators)
}
