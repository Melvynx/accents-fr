// Types each sentence letter by letter into the engine, like a keyboard, and checks the result.
// Run from the repository root with ./test.sh.
import Foundation

var cases: [(String, String)] = [
  ("Merci, a demain !", "Merci, à demain !"),
  ("Merci Paul, a bientot.", "Merci Paul, à bientôt."),
  ("Paul a demain une reunion.", "Paul a demain une réunion."),
  // Keep every example on the website in sync with the real engine.
  ("Jai deja prepare la presentation.", "J'ai déjà préparé la présentation."),
  ("Tu peux verifier ca avant midi ?", "Tu peux vérifier ça avant midi ?"),
  ("A demain !", "À demain !"),
  ("Je verifie le fichier.", "Je vérifie le fichier."),
  ("Jai verifie le fichier.", "J'ai vérifié le fichier."),
  ("La reunion est a midi.", "La réunion est à midi."),
  ("Jai deja verifie ca.", "J'ai déjà vérifié ça."),
  ("Jecris en francais.", "J'écris en français."),
  ("Cest deja fait.", "C'est déjà fait."),
  ("cest deja fait ", "c'est déjà fait "),
  ("je suis passe chez toi hier.", "je suis passé chez toi hier."),
  ("il va a la plage.", "il va à la plage."),
  ("ou es tu ?", "où es tu ?"),
  ("c'est la bas.", "c'est là-bas."),
  ("je suis sur que tu viens.", "je suis sûr que tu viens."),
  ("il a du partir.", "il a dû partir."),
  ("il a du pain.", "il a du pain."),
  ("j'ai pousse la porte.", "j'ai poussé la porte."),
  ("je pousse la porte.", "je pousse la porte."),
  ("mon frere a la cle.", "mon frère a la clé."),
  ("je pense a toi.", "je pense à toi."),
  ("mon frere est venu avec moi a la piscine.", "mon frère est venu avec moi à la piscine."),
  ("elle travaille a la maison.", "elle travaille à la maison."),
  ("Paul a la grippe.", "Paul a la grippe."),
  ("activer et desactiver sil te plait.", "activer et désactiver s'il te plaît."),
  ("dans la phrase 'plait' et ca me plait.", "dans la phrase 'plaît' et ça me plaît."),
  ("JHe vois.", "JHe vois."),
  ("je tai invite il y a 3 jours alors.", "je t'ai invité il y a 3 jours alors."),
  ("il na pas vu.", "il n'a pas vu."),
  ("il ny a rien.", "il n'y a rien."),
  ("jen ai marre.", "j'en ai marre."),
  ("il men parle.", "il m'en parle."),
  ("il sen va.", "il s'en va."),
  ("tu mas vu.", "tu m'as vu."),
  ("je lai vu.", "je l'ai vu."),
  ("jy vais.", "j'y vais."),
  ("on sest vu.", "on s'est vu."),
  ("il la voit.", "il la voit."),
  ("il sait tout.", "il sait tout."),
  ("je les vois.", "je les vois."),
  ("tu tes trompe.", "tu t'es trompé."),
  ("en mai il fait beau.", "en mai il fait beau."),
  ("on my way.", "on my way."),
  ("see you there.", "see you there."),
  ("I dare you.", "I dare you."),
  ("il y a un probleme.", "il y a un problème."),
  ("on se voit a 14h.", "on se voit à 14h."),
  ("tu viens ou pas ?", "tu viens ou pas ?"),
  ("il est la.", "il est là."),
  ("a demain !", "à demain !"),
  ("la machine a laver.", "la machine à laver."),
  ("bien sur.", "bien sûr."),
  ("il est sur la table.", "il est sur la table."),
  ("the meeting is at noon, resume the job.", "the meeting is at noon, resume the job."),
  ("je n'ai pas encore mange.", "je n'ai pas encore mangé."),
  ("elle est arrivee hier.", "elle est arrivée hier."),
  ("c'est complique.", "c'est compliqué."),
  ("c'est calme ici.", "c'est calme ici."),
  ("il a de la chance.", "il a de la chance."),
  ("j'ai envie de manger.", "j'ai envie de manger."),
  ("des que tu peux.", "dès que tu peux."),
  ("je vais a l'ecole.", "je vais à l'école."),
  ("ca va ?", "ça va ?"),
  ("peut-etre demain.", "peut-être demain."),
  ("celle-la est belle.", "celle-là est belle."),
  ("prends-la.", "prends-la."),
  ("c'est la vie.", "c'est la vie."),
  ("c'est la que je vis.", "c'est là que je vis."),
  ("Melvyn a la cle.", "Melvyn a la clé."),
  ("je suis passe sur un clavier anglais et maintenant je galere avec les accents.",
   "je suis passé sur un clavier anglais et maintenant je galère avec les accents."),
  ("le francais c'est dur, ca me rend fou.", "le français c'est dur, ça me rend fou."),
  ("tu as ete genial.", "tu as été génial."),
  ("je t'ai envoye le fichier.", "je t'ai envoyé le fichier."),
  ("ils ont commence a travailler.", "ils ont commencé à travailler."),
  ("il a fait une erreur.", "il a fait une erreur."),
  ("ou est le probleme ?", "où est le problème ?"),
  ("rendez-vous a midi.", "rendez-vous à midi."),
  ("Francais ou anglais ?", "Français ou anglais ?"),
  ("oui cest bon.", "oui c'est bon."),
  ("cest passe.", "c'est passé."),
  ("jai mange.", "j'ai mangé."),
  ("quil vienne.", "qu'il vienne."),
  ("daccord, cetait cool.", "d'accord, c'était cool."),
  ("aujourdhui je suis la pour toi.", "aujourd'hui je suis là pour toi."),
  ("j'etais fatigue.", "j'étais fatigué."),
  ("il ma pousse.", "il m'a poussé."),
  ("pour ma sante.", "pour ma santé."),
  ("il nest pas la.", "il n'est pas là."),
  ("Cest genial.", "C'est génial."),
  ("tu vas a lecole ?", "tu vas à l'école ?"),
  ("quelquun ma appele.", "quelqu'un m'a appelé."),
]


// Regression cases for false positives. Also try them inside a French prompt,
// where language detection alone cannot protect an English word or a name.
let unchangedWords = """
nico nido laura cam comit cover call cold cart chest chess quet quit quill ceq jhe lew ler lers jer
sund susr surl surls syoutube semails sau ser sai tim tok tion thie totest test mouais tusais toutres
here edit medium meat meta reels tiktok whatsapp macos paypal iphone
POur NOn JHe BRas SUpport QUel myApp userId
""".split(whereSeparator: \.isWhitespace).map(String.init)
let protectedStart = cases.count
let protectedCases = unchangedWords.flatMap { word in
  [word + " ", "ouvre le fichier " + word + " "].map { ($0, $0) }
}
cases += protectedCases

let unchanged = [
  "il est grave.", "c'est dingue.",
  "c'est complexe.", "elle est active.", "ce n'est pas grave.", "c'est une bonne nouvelle.",
  "il est sur son ordinateur.", "il a 3 ans.", "Nico a 3 fichiers.", "mon serveur a 2 erreurs.",
  "le site a tout ce qu'il faut.", "mon ami a une question.", "cette application a besoin de toi.",
  "il a plus de temps.", "le client a du retard.", "il a du travail.", "Paul a toujours raison.",
  "tu pars ou tu restes ?", "tu viens ou je pars ?", "tu viens ou on attend ?", "toi ou elle ?",
  "noir ou blanc ?", "oui ou non ?", "un mail ou un appel ?", "il prend la voiture.",
  "je suis la personne.", "il la regarde.", "je suis sur le site.", "rends-la.", "elle a ma voiture.",
  "on my way home.", "here is a test.", "call me later.", "resume the job.", "prepare a new release.",
  "please add a new test.", "check the details here.", "a new version is ready.", "a simple test.",
  "this is a test.", "this is the end.", "we need to resume work.", "my friend is here.",
  "i need a demo.", "open the cover.", "test my code.", "i will be there.",
  "je teste le cover de Nico.", "ouvre Meta et WhatsApp.", "un edit sur YouTube.",
  "je veux un call avec nico.", "lance le test.", "je teste mon code.", "je fais un test.",
  "https://exemple.fr/creer/idee?ca=deja", "https://exemple.fr/creer/idee?ca=deja ",
  "contact@francais.fr ", "prenom.nom+test@ecole.fr ", "@francais ", "#deja ", "foo_bar_francais ",
  "src/creer/francais.ts ", "/Users/test/idee ", "youtube-present ", "test-idee ", "--francais ",
  "const maVariable = 'ok' ", "\u{60}ca cest deja fait\u{60} ", "git commit -m ",
  "FR123 ", "A1 ", "francais2 ", "c'est déjà l'été.", "il était à côté.", "déjà très bien.",
]
cases += unchanged.map { ($0, $0) }
cases += [
  ("ca cest tres bien.", "ça c'est très bien."),
  ("CA CEST TRES BIEN.", "ÇA C'EST TRÈS BIEN."),
  ("SIL TE PLAIT.", "S'IL TE PLAÎT."),
  ("il CONNAIT la reponse.", "il CONNAÎT la réponse."),
  ("Cest deja l'ete.", "C'est déjà l'été."),
  ("c’est deja l’ete.", "c’est déjà l’été."),
  ("jecris en francais.", "j'écris en français."),
  ("jetais la.", "j'étais là."), ("Jetais tres fatigue.", "J'étais très fatigué."),
  ("je nai pas compris.", "je n'ai pas compris."),
  ("je ny arrive pas.", "je n'y arrive pas."), ("il sest trompe.", "il s'est trompé."),
  ("il nest pas encore arrive.", "il n'est pas encore arrivé."),
  ("je tenvoie le lien.", "je t'envoie le lien."), ("tu las vu ?", "tu l'as vu ?"),
  ("elle ma dit oui.", "elle m'a dit oui."), ("il ta dit quoi ?", "il t'a dit quoi ?"),
  ("ils mont dit oui.", "ils m'ont dit oui."), ("jai besoin daide.", "j'ai besoin d'aide."),
  ("jai besoin dun exemple.", "j'ai besoin d'un exemple."),
  ("jai besoin dune idee.", "j'ai besoin d'une idée."),
  ("une dune de sable.", "une dune de sable."), ("il la fait hier.", "il l'a fait hier."),
  ("lidee de lapp.", "l'idée de l'app."), ("lapplication est ouverte.", "l'application est ouverte."),
  ("je vois lecran.", "je vois l'écran."), ("cest lheure.", "c'est l'heure."),
  ("je dois lutiliser.", "je dois l'utiliser."), ("je vais t'envoyer lurl.", "je vais t'envoyer l'url."),
  ("je vais t'envoyer le lien dorigine.", "je vais t'envoyer le lien d'origine."),
  ("dou vient le probleme ?", "d'où vient le problème ?"),
  ("d'ou tu viens ?", "d'où tu viens ?"), ("ou est ce que tu es ?", "où est ce que tu es ?"),
  ("je sais ou il est.", "je sais où il est."), ("tu sais ou on va ?", "tu sais où on va ?"),
  ("le jour ou tu pars.", "le jour où tu pars."), ("la ou tu es.", "là où tu es."),
  ("cest la ou je vis.", "c'est là où je vis."), ("tu es ou ?", "tu es où ?"),
  ("elle est la !", "elle est là !"), ("tu es sur ?", "tu es sûr ?"),
  ("tu es sure ?", "tu es sûre ?"), ("je suis sur de moi.", "je suis sûr de moi."),
  ("il a du le faire.", "il a dû le faire."), ("a partir de demain.", "à partir de demain."),
  ("a bientot.", "à bientôt."), ("A demain.", "À demain."),
  ("a 14h demain.", "à 14h demain."), ("il va a Paris.", "il va à Paris."),
  ("je suis a la maison.", "je suis à la maison."), ("demande a Nico.", "demande à Nico."),
  ("il faut penser a lui.", "il faut penser à lui."), ("cest a toi.", "c'est à toi."),
  ("il reste a faire.", "il reste à faire."), ("un truc a faire.", "un truc à faire."),
  ("le site a acces au fichier.", "le site a accès au fichier."),
  ("je viens de creer un compte.", "je viens de créer un compte."),
  ("jai cree un compte.", "j'ai créé un compte."), ("je cree un compte.", "je crée un compte."),
  ("jai prepare le fichier.", "j'ai préparé le fichier."), ("je prepare le fichier.", "je prépare le fichier."),
  ("nico jai verifie avec toi ", "nico j'ai vérifié avec toi "),
  ("nico jai verifie avec ttoi ", "nico j'ai vérifié avec ttoi "),
  ("nico jai verifie ca et cest deja fait ", "nico j'ai vérifié ça et c'est déjà fait "),
  ("nico jai verifie ca ", "nico j'ai vérifié ça "),
  ("nico j'ai verifie ca ", "nico j'ai vérifié ça "),
  ("Nico j’ai verifie ca ", "Nico j’ai vérifié ça "),
  ("jai verifie ca ", "j'ai vérifié ça "),
  ("jai vérifie ca ", "j'ai vérifié ça "),
  ("je verifie ca ", "je vérifie ça "),
  ("verifie ca ", "vérifie ça "),
  ("jai deja verifie.", "j'ai déjà vérifié."), ("je verifie.", "je vérifie."),
  ("jai gere le probleme.", "j'ai géré le problème."), ("je gere.", "je gère."),
  ("jai prefere attendre.", "j'ai préféré attendre."), ("je prefere attendre.", "je préfère attendre."),
  ("jai desactive la correction.", "j'ai désactivé la correction."),
  ("elle est desactivee.", "elle est désactivée."), ("jai arrete.", "j'ai arrêté."),
  ("jai envoye un resume.", "j'ai envoyé un résumé."), ("resume le texte.", "résume le texte."),
  ("je veux les details.", "je veux les détails."), ("prepare le texte.", "prépare le texte."),
  ("la dictee est terminee.", "la dictée est terminée."), ("je vais a lecole demain.", "je vais à l'école demain."),
  ("ca marche bien avec Nico.", "ça marche bien avec Nico."),
  ("ouvre https://example.com/idee puis verifie ca.", "ouvre https://example.com/idee puis vérifie ça."),
  ("@nico ca marche.", "@nico ça marche."), ("le code \u{60}ca va\u{60} est deja la.", "le code \u{60}ca va\u{60} est déjà là."),
  ("ca va\ncest genial\n", "ça va\nc'est génial\n"),
  ("jai fait un test, cest tres bien.", "j'ai fait un test, c'est très bien."),
  ("les mises a jour.", "les mises à jour."),
  ("je travaille sur une mise a jour.", "je travaille sur une mise à jour."),
  ("je corrige les problemes.", "je corrige les problèmes."),
  ("tu passes quand ?", "tu passes quand ?"),
  ("je regarde les affiches.", "je regarde les affiches."),
  ("je vais verifier ca.", "je vais vérifier ça."),
  ("je vais preparer la presentation.", "je vais préparer la présentation."),
  ("elle vient detre invitee.", "elle vient d'être invitée."),
  ("jessaie de comprendre.", "j'essaie de comprendre."),
  ("je vais essayer dy aller.", "je vais essayer d'y aller."),
  ("je veux connaitre les regles.", "je veux connaître les règles."),
  ("il a mal a la tete.", "il a mal à la tête."),
  ("la premiere etape.", "la première étape."), ("la creation dune page.", "la création d'une page."),
  ("je suis present.", "je suis présent."), ("la memoire de mon telephone.", "la mémoire de mon téléphone."),
  ("une experience complete.", "une expérience complète."), ("les credits sont la.", "les crédits sont là."),
  ("une reponse precise.", "une réponse précise."), ("la region est belle.", "la région est belle."),
  ("la conference de demain.", "la conférence de demain."), ("un nouveau metier.", "un nouveau métier."),
  ("je suis en Thailande.", "je suis en Thaïlande."), ("il est parti tot.", "il est parti tôt."),
  ("meme si tu veux.", "même si tu veux."), ("je resume le texte.", "je résume le texte."),
  ("quest-ce que tu fais ?", "qu'est-ce que tu fais ?"),
  ("je suis a cote de lui.", "je suis à côté de lui."), ("il fait ca grace a toi.", "il fait ça grâce à toi."),
  ("je me suis trompe.", "je me suis trompé."), ("tu nas rien dit.", "tu n'as rien dit."),
  ("ils nont pas eu de probleme.", "ils n'ont pas eu de problème."),
  ("elle est laide.", "elle est laide."), ("je jetais du papier.", "je jetais du papier."),
  ("il a grave un disque.", "il a gravé un disque."), ("il est vraiment grave.", "il est vraiment grave."),
  ("please check the verifier.", "please check the verifier."),
  ("the first decision is final.", "the first decision is final."),
  ("open a file in the editor.", "open a file in the editor."),
  ("a user can edit this.", "a user can edit this."), ("a large folder.", "a large folder."),
  ("our first demo is ready.", "our first demo is ready."), ("here is my resume.", "here is my resume."),
  ("je veux faire un edit avec un reel.", "je veux faire un edit avec un reel."),
  ("je dois verifier le fichier test-idee.", "je dois vérifier le fichier test-idee."),
  ("ca.\n", "ça.\n"), ("ca.fr ", "ca.fr "), ("idee.txt ", "idee.txt "),
  ("francais.com ", "francais.com "), ("ca.\u{8}va ", "cava "),
  ("foo@bar.fr deja ", "foo@bar.fr déjà "), ("cest.\u{8} ", "c'est "),
  ("je suis passe. ca va ?", "je suis passé. ça va ?"),
  ("je veux un cafe.", "je veux un café."), ("un cafe a Paris.", "un café à Paris."),
  ("cest tres tres tres puissant sil te plait.", "c'est très très très puissant s'il te plaît."),
]

// Common phrases must work on the first pass, before a system spellcheck returns.
cases += [
  ("pour voir si il manque des trucs ", "pour voir s'il manque des trucs "),
  ("Si il veut ", "S'il veut "), ("si ils sont la.", "s'ils sont là."),
  ("SI ILS VEULENT ", "S'ILS VEULENT "), ("si elle veut ", "si elle veut "),
  ("si, il vient ", "si, il vient "), ("si  il veut ", "si  il veut "),
  ("si ilCode ", "si ilCode "), ("si il.fr ", "si il.fr "),
  ("jusqua demain ", "jusqu'à demain "), ("Jusqua la fin ", "Jusqu'à la fin "),
  ("jusqu'a la fin ", "jusqu'à la fin "), ("jusquà demain ", "jusqu'à demain "),
  ("de cette maniere ", "de cette manière "), ("les differentes manieres ", "les différentes manières "),
  ("par defaut ", "par défaut "), ("le developpeur ", "le développeur "),
  ("les developpeurs ", "les développeurs "), ("il faut separer les elements ", "il faut séparer les éléments "),
  ("le parametre ", "le paramètre "), ("je dois resoudre le probleme ", "je dois résoudre le problème "),
  ("je recois le mail ", "je reçois le mail "), ("il recoit le lien ", "il reçoit le lien "),
  ("ils recoivent le mail ", "ils reçoivent le mail "), ("cest etrange ", "c'est étrange "),
  ("jai recemment teste ", "j'ai récemment testé "), ("cest evident ", "c'est évident "),
  ("evidemment ", "évidemment "), ("en prive ", "en privé "), ("il me prive de tout ", "il me prive de tout "),
  ("la camera ", "la caméra "), ("le theme ", "le thème "), ("un element ", "un élément "),
  ("schema ", "schema "), ("le schema ", "le schéma "), ("open the schema ", "open the schema "),
  ("open the camera ", "open the camera "), ("change the theme ", "change the theme "),
  ("this element is new ", "this element is new "), ("theme.js ", "theme.js "),
  ("relance la tache ", "relance la tâche "), ("la liste des taches ", "la liste des tâches "),
  ("une nouvelle tache ", "une nouvelle tâche "), ("une tache de cafe ", "une tache de café "),
  ("enleve la tache ", "enlève la tache "), ("les taches de peinture ", "les taches de peinture "),
  ("les memes fichiers ", "les mêmes fichiers "), ("les memes images ", "les mêmes images "),
  ("les memes ", "les memes "), ("the same memes ", "the same memes "),
  ("telecharge le fichier ", "télécharge le fichier "), ("jai telecharge le fichier ", "j'ai téléchargé le fichier "),
  ("implemente la fonction ", "implémente la fonction "), ("il a implemente ", "il a implémenté "),
  ("deplace la page ", "déplace la page "), ("il a deplace la page ", "il a déplacé la page "),
  ("lutilisateur ouvre le lien ", "l'utilisateur ouvre le lien "),
  ("lemail de lutilisateur ", "l'email de l'utilisateur "), ("la page saffiche ", "la page s'affiche "),
  ("merci dafficher lerreur ", "merci d'afficher l'erreur "), ("il vient denvoyer le mail ", "il vient d'envoyer le mail "),
  ("jouvre lhistorique ", "j'ouvre l'historique "), ("il sappelle Paul ", "il s'appelle Paul "),
  ("il nexiste pas ", "il n'existe pas "), ("je narrive pas ", "je n'arrive pas "),
  ("il naffiche rien ", "il n'affiche rien "), ("je texplique ", "je t'explique "),
  ("pour taider ", "pour t'aider "), ("lacces au site ", "l'accès au site "),
  ("a linterieur ", "à l'intérieur "), ("lobjectif de lannee ", "l'objectif de l'année "),
  ("lancienne page ", "l'ancienne page "), ("letat de la page ", "l'état de la page "),
  ("dimage ", "d'image "), ("demail ", "d'email "), ("jouvre ladresse ", "j'ouvre l'adresse "),
  ("la personne qui vient ", "la personne qui vient "), ("je lui parle ", "je lui parle "),
  ("quelle est la question ?", "quelle est la question ?"), ("le test marche ", "le test marche "),
  ("abc'saffiche ", "abc'saffiche "), ("abc’saffiche ", "abc’saffiche "),
  ("d'aujourdhui ", "d'aujourd'hui "), ("daller la terrasse ", "daller la terrasse "),
  ("lutilisateur.fr ", "lutilisateur.fr "), ("@lemail ", "@lemail "), ("jouvreTest ", "jouvreTest "),
  ("on a une tache sur le mur ", "on a une tache sur le mur "),
]

var failed = 0
// Typos fixed with backspace, even back into the previous word
cases += [("desac\u{8}\u{8}activer sil\u{8}l te plait.", "désactiver s'il te plaît."), ("je suis pass \u{8}e chez moi.", "je suis passé chez moi.")]

// Words in the "Mots à ne pas corriger" list stay as typed
let keep: Set<String> = ["hermes", "passe"]
cases += [("je bosse sur hermes ce matin.", "je bosse sur hermes ce matin."), ("Hermes est la.", "Hermes est là."),
  ("je suis passe.", "je suis passe."), ("le serveur hermes a un probleme.", "le serveur hermes a un problème.")]
let keepCases = Set(cases.suffix(4).map(\.0))

var protectedFailures = 0
for (index, pair) in cases.enumerated() {
  // The next space disambiguates a sentence-final dot from a domain or filename.
  let terminator = pair.0.hasSuffix(".") ? " " : ""
  let (input, expected) = (pair.0 + terminator, pair.1 + terminator)
  let engine = Engine()
  if keepCases.contains(pair.0) { engine.keep = keep }
  var screen = ""
  for ch in input {
    if ch == "\u{8}" { // backspace
      engine.backspace()
      screen.removeLast()
      continue
    }
    if let edit = engine.type(ch) {
      precondition(screen.hasSuffix(edit.removed) && edit.removed.count == edit.delete, "Invalid edit for \(input)")
      screen.removeLast(edit.delete)
      screen += edit.insert
    }
    screen.append(ch)
  }
  let ok = screen == expected
  if !ok {
    failed += 1
    if (protectedStart..<(protectedStart + protectedCases.count)).contains(index) { protectedFailures += 1 }
    print("FAIL", input.debugDescription, "=>", screen.debugDescription, "expected", expected.debugDescription)
  }
}
// Two backspaces right after a fix (the space, then into the word) put back what was typed,
// like Keyboard.swift does. Only a word the dictionary does not know joins the list of words never corrected.
let undoCases: [(String, String, String?)] = [
  ("si il ", "si il", nil), ("si ils ", "si ils", nil),
  ("le francais ", "le francais", "francais"),
  ("il va a la ", "il va a la", nil),
  ("jai verifie ", "j'ai verifie", "verifie"),
  ("je vais a lecole ", "je vais a lecole", nil),
  ("il est la. ", "il est la.", nil),
  ("je suis passe ", "je suis passe", nil),
]
var total = cases.count
for (input, expected, keepWord) in undoCases {
  total += 1
  let engine = Engine()
  var screen = ""
  var last: Edit? = nil
  for ch in input {
    last = nil
    if let edit = engine.type(ch) {
      precondition(screen.hasSuffix(edit.removed) && edit.removed.count == edit.delete, "Invalid edit for \(input)")
      screen.removeLast(edit.delete)
      screen += edit.insert
      last = edit
    }
    screen.append(ch)
  }
  var kept: String? = "(pas de correction)"
  if let last {
    engine.backspace()
    screen.removeLast()
    let (edit, keep) = engine.undo(last)
    screen.removeLast(edit.delete)
    screen += edit.insert
    kept = keep
  }
  let ok = screen == expected && kept == keepWord
  if !ok { failed += 1 }
  print(ok ? "ok  " : "FAIL", "annule :", screen, "| liste :", kept ?? "-", ok ? "" : "   (attendu : \(expected) | \(keepWord ?? "-"))")
}

// Replay exactly what the keyboard emits. Reject a detached cedilla, as some
// editors do. Swift String equality by itself treats both encodings as equal.
func replayTyping(_ input: String) -> String {
  let session = TypingSession()
  var screen = ""
  var selected = 0
  for ch in input {
    let backspace = ch == "\u{8}"
    let edit = backspace ? session.backspace(repeating: false)?.edit : session.type(ch)
    edit?.forEachReplacementKey { key in
      switch key {
      case .selectLeft: selected += 1
      case .backspace: screen.removeLast()
      case .text(let text):
        if text.unicodeScalars.first?.value == 0x327 { return }
        screen.removeLast(selected)
        selected = 0
        screen += text
      }
    }
    precondition(selected == 0)
    if !backspace { screen.append(ch) }
    else if edit == nil { screen.removeLast() }
  }
  return screen
}
for (typed, expected) in [
  ("ca ", "ça "), ("Ca!", "Ça!"), ("CA ", "ÇA "), ("ca. ", "ça. "),
  ("ca\n", "ça\n"), ("ca ca ca ", "ça ça ça "), ("a ", "a "), ("ça ", "ça "),
  ("avant ca \u{8}\u{8}", "avant ca"), ("avant ca. \u{8}\u{8}", "avant ca."),
  ("ca.fr ", "ca.fr "), ("francais ", "français "),
  ("je fais ca tous les jours mais ca marrive jamais ", "je fais ça tous les jours mais ça m'arrive jamais "),
  ("ça marrive jamais ", "ça m'arrive jamais "), ("marrive ", "m'arrive "),
  ("Marrive ", "M'arrive "), ("MARRIVE ", "M'ARRIVE "),
  ("ca tarrive aussi ?", "ça t'arrive aussi ?"), ("ca marrivait souvent ", "ça m'arrivait souvent "),
  ("ca peut marriver ", "ça peut m'arriver "), ("ca tarrivera ", "ça t'arrivera "),
  ("marrive \u{8}\u{8}", "marrive"), ("ça m'arrive jamais ", "ça m'arrive jamais "),
  ("m'arrive nest pas fixer ?", "m'arrive n'est pas fixer ?"),
  ("ce mot nest pas corrige ", "ce mot n'est pas corrigé "),
  ("the bird left the nest ", "the bird left the nest "), ("Google Nest ", "Google Nest "),
  ("nest.js ", "nest.js "), ("marrive.fr ", "marrive.fr "), ("@marrive ", "@marrive "),
  ("marriveTest ", "marriveTest "), ("`marrive nest pas` ", "`marrive nest pas` "),
  ("je fais ca tous les jours ", "je fais ça tous les jours "),
  ("je fais ca tous les jours", "je fais ça tous les jours"),
  ("Ca, ca marche !", "Ça, ça marche !"),
] {
  total += 1
  if !replayTyping(typed).utf8.elementsEqual(expected.utf8) {
    failed += 1
    print("FAIL replay", typed.debugDescription)
  }
}
for (typed, expected) in [("ca ", "ça"), ("Ca!", "Ça"), ("CA ", "ÇA"), ("ca. ", "ça.")] {
  total += 1
  let session = TypingSession()
  var keys: [ReplacementKey] = []
  for ch in typed { session.type(ch)?.forEachReplacementKey { keys.append($0) } }
  if keys != Array(repeating: .selectLeft, count: expected.count) + [.text(expected)] {
    failed += 1
    print("FAIL grouped replacement", typed.debugDescription)
  }
}

// Exercise the exact state machine used by the event tap. A nil result means that
// Backspace should pass through normally, with no injected text.
func testSession(_ name: String, _ check: (TypingSession) -> Bool) {
  let session = TypingSession()
  session.focus(1, at: 0)
  for ch in "ca " { _ = session.type(ch) }
  total += 1
  if !check(session) {
    failed += 1
    print("FAIL session", name)
  }
}
testSession("two deliberate backspaces") { s in
  guard s.backspace(repeating: false) == nil, let fix = s.backspace(repeating: false) else { return false }
  return fix.edit.insert == "ca" && fix.edit.delete == 2 && s.backspace(repeating: false) == nil
}
testSession("marrive works before the first system lookup") { s in
  !s.engine.spelling.needsLookup("marrive") && s.engine.spelling.fix("marrive", previous: "ca", french: true) == "m'arrive"
}
testSession("a manual exception for marrive takes priority") { s in
  s.engine.keep = ["marrive"]
  for ch in "marrive " { if s.type(ch) != nil { return false } }
  return true
}
testSession("held delete does not teach an exception") { s in
  _ = s.backspace(repeating: false)
  return s.backspace(repeating: true) == nil
}
testSession("click or paste cancels undo") { s in
  _ = s.backspace(repeating: false)
  s.reset()
  return s.backspace(repeating: false) == nil
}
testSession("changing apps cancels undo") { s in
  _ = s.backspace(repeating: false)
  s.focus(2, at: 0.1)
  return s.backspace(repeating: false) == nil
}
testSession("stale undo expires") { s in
  _ = s.backspace(repeating: false)
  s.focus(1, at: 4)
  return s.backspace(repeating: false) == nil
}
testSession("word is not carried to another app") { s in
  _ = s.type("c")
  s.focus(2, at: 0.1)
  _ = s.type("a")
  return s.type(" ") == nil
}
testSession("no stale context after a pause") { s in
  for ch in "je suis " { _ = s.type(ch) }
  s.focus(1, at: 11)
  for ch in "passe" { _ = s.type(ch) }
  return s.type(" ") == nil
}
testSession("Return cannot undo into a sent message") { s in
  for ch in "cest" { _ = s.type(ch) }
  guard s.type("\n") != nil else { return false }
  return s.backspace(repeating: false) == nil && s.backspace(repeating: false) == nil
}
testSession("new input cancels undo") { s in
  _ = s.type("x")
  return s.backspace(repeating: false) == nil && s.backspace(repeating: false) == nil
    && s.backspace(repeating: false) == nil
}
testSession("live exception update") { s in
  s.engine.keep = ["francais"]
  for ch in "francais" { _ = s.type(ch) }
  guard s.type(" ") == nil else { return false }
  s.engine.keep = []
  for ch in "francais" { _ = s.type(ch) }
  return s.type(" ")?.new == "français"
}

// Resuming a sentence after a click or focus reset. Only a matching field suffix
// can supply the missing auxiliary. No change may reach back into the field prefix.
let resumedCases: [(String?, String, String)] = [
  ("nico j'ai verifie", "verifie", "vérifié"),
  ("Nico j’ai déjà verifie", "verifie", "vérifié"),
  ("j'ai verifie.", "verifie", "vérifie"),
  ("j'ai autre", "verifie", "vérifie"),
  ("tu as prepare", "prepare", "préparé"),
  ("c'est termine", "termine", "terminé"),
  ("on a cree", "cree", "créé"),
  ("je verifie", "verifie", "vérifie"),
  ("j'ai, verifie", "verifie", "vérifie"),
  ("j'ai\nverifie", "verifie", "vérifie"),
  ("aussi à verifie", "verifie", "vérifie"),
  (nil, "verifie", "vérifie"),
]
for (context, input, expected) in resumedCases {
  let engine = Engine()
  engine.precedingText = { _ in context }
  var screen = ""
  for ch in input + " " {
    if let edit = engine.type(ch) {
      precondition(screen.hasSuffix(edit.removed) && edit.delete == edit.removed.count)
      screen.removeLast(edit.delete)
      screen += edit.insert
    }
    screen.append(ch)
  }
  total += 1
  if screen != expected + " " {
    failed += 1
    print("FAIL resumed input", input, "got", screen, "expected", expected)
  }
}

// A late dictionary response warms the next lookup without rewriting the old text.
testSession("late dictionary result is for the next occurrence only") { s in
  s.reset()
  for ch in "heterogene " { if s.type(ch) != nil { return false } }
  s.engine.spelling.cache(["heterogene": WordFacts(accents: ["hétérogène"])])
  for ch in "autre " { if s.type(ch) != nil { return false } }
  for ch in "heterogene" { _ = s.type(ch) }
  return s.type(" ")?.new == "hétérogène"
}
testSession("late dictionary result cannot override a user exception") { s in
  s.reset()
  s.engine.keep = ["heterogene"]
  s.engine.spelling.cache(["heterogene": WordFacts(accents: ["hétérogène"])])
  for ch in "heterogene " { if s.type(ch) != nil { return false } }
  return true
}
testSession("unknown English word never expands to a French fragment") { s in
  s.reset()
  s.engine.spelling.cache(["darticle": WordFacts(english: true)])
  for ch in "darticle " { if s.type(ch) != nil { return false } }
  return true
}

// Long prompts and many successive corrections used to grow the context indefinitely.
// A correction must remove exactly the suffix that was typed, regardless of history length.
let longPrompt = String(repeating: "je vais verifier ca et jai deja teste le code ", count: 100)
let longExpected = String(repeating: "je vais vérifier ça et j'ai déjà testé le code ", count: 100)
let stream = Engine()
var longScreen = ""
for ch in longPrompt {
  if let edit = stream.type(ch) {
    precondition(longScreen.hasSuffix(edit.removed) && edit.removed.count == edit.delete)
    longScreen.removeLast(edit.delete)
    longScreen += edit.insert
  }
  longScreen.append(ch)
}
total += 1
if longScreen != longExpected {
  failed += 1
  print("FAIL long prompt", longScreen.prefix(120))
}

print("\n\(total - failed)/\(total) ok")

print("Protected inputs unchanged: \(protectedCases.count - protectedFailures)/\(protectedCases.count)")
if failed > 0 { exit(1) }
