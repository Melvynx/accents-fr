// The keyboard thread reads immutable word facts. No synchronous spell service,
// no per-key locks, no persistent lookup cache. Less common words are filled in by AppKit.
import Foundation

struct WordFacts {
  var french = false
  var english = false
  var accents: [String] = []
}

enum Vocabulary {
  static let core: [String: WordFacts] = {
    var words: [String: WordFacts] = [:]
    func add(_ source: String, french: Bool = false, english: Bool = false, variants: Bool = false) {
      for item in source.split(whereSeparator: \.isWhitespace) {
        let word = String(item)
        if french { words[word, default: WordFacts()].french = true }
        if english { words[word, default: WordFacts()].english = true }
        if variants {
          let key = plain(word)
          if key != word && !words[key, default: WordFacts()].accents.contains(word) {
            words[key, default: WordFacts()].accents.append(word)
          }
        }
      }
    }

    // Valid unaccented forms must win outside a context rule ("je passe", "la porte").
    add("""
    a as ai au aux avais avait avions aviez avaient aurai aurait aurais avez avons ont avoir eu est suis es
    sommes sont sera serait serais seront un une des le la les du ou et sur ma ta mes tes me te se en y ne
    je tu il elle on nous vous ils elles mon ton son sa ses toi moi lui dans pour par avec pas mais si que
    qui ce cette ces ceux celle tout toute bien mal comme plus bon toujours jamais encore depuis donc aussi
    quand comment pourquoi rien trop peu chose merci bonjour oui non fait fais faire va vais vas aller vont
    venir viens dire voir dit mettre prendre partir donner rendre ouvrir laver passer marcher fermer trouver
    envoyer comprendre manger changer travailler aider parler utiliser arriver regarder essayer inviter chez
    maison fichier demain simple chaque possible ligne ordinateur vite veut veux faut temps jour tous toutes
    sans chat texte ami clavier anglais test code site lire vie message page lien compte heure fois version
    place marche passe pousse mange arrive invite commence ferme parle appelle grave trompe fatigue porte
    aime aide retrouve termine garde accepte oublie reste lance essaie montre partage donne continue valide
    active ajoute affiche charge demande installe rappelle propose note limite utilise gagne monte fixe
    explique avance profite regarde support change bloque laide accord dune pris vu mis voulu sait peux
    besoin sens garder soir application origine envoie autre argent avis ensemble article agent outil ordre
    erreur offre exemple usage abonnement internet image amour information info impression instant appel
    historique option achat monde groupe personne pause mise mises actives affiches aides aimes ajoutes
    approuve approuves arrives associe bloques changes charges commences complique compliques confirme
    confirmes continues corrige corriges cote demandes donnes enregistre enregistres envoye essaye essayes
    expliques facilite fatigues fermes gagnes gardes graves installes invites lances manges memes montes
    montres notes oblige organise organises oublies parles partages passes pense penses pousses publie
    publies regardes remplace remplaces supprime supprimes termines teste testes travaille
    travailles trompes trouve trouves utilises valides occupe attendre interface attends communication
    quelque enfin déjà tache taches prive
    """, french: true)

    // Grouping by the original spelling keeps the most common reading first.
    add("""
    français française françaises très être déjà après été même mêmes voilà bientôt plutôt sûrement plait
    plaît connaître paraît grâce prêt prête tôt tête premier première premières deuxième dernière dernières
    dernier derniers église école frère mère père bébé prénom année années journée matinée soirée santé âge
    fête café accès clé clés idée idées écran écrans mémoire métier métiers réponse réponses téléphone
    expérience complète génial géniale général générale généralement possibilité possibilités sécurité
    dépend société qualité quantité numéro réalité facilité difficulté début débutant degré côté événement
    conférence région présentation création étape étapes règle règles problème problèmes détail détails
    résumé donnée données crédit crédits dictée période modèle modèles élève élèves leçon leçons système
    paramètres compétence compétences vidéo vidéos série séries fonctionnalité fonctionnalités activité
    activités nécessité généralisation vérification décision décisions énorme énormes intéressant utile
    unique différent différente différences différence équipe améliorations amélioration précis précise
    précises méthode méthodes catégorie catégories publicité succès beauté prochaine résultat résultats démo
    démos réputation désolé désolée honnête honnêtement stratégie solution efficacité évolution révision
    réaction réservation rédaction durée intégration réception génération opération réduction réunion
    présence présent spécial spéciale idéal idéale obligé clairement personnellement réellement forcément
    également complètement derrière était étais étaient êtes étant étiez étions écrit écris reçue reçu
    réussi connaît chère cher galère août préférer créer désactiver vérifier préparer générer récupérer
    démarrer développer améliorer gérer réaliser arrêter répéter éviter répondre décider déplacer écrire
    accéder régler déployer écouter recréer définir rédiger intégrer envoyer accélérer télécharger terminer
    réessayer réparer compléter économiser ajouter réfléchir vérifie prépare crée gère préfère arrête répète
    génère récupère démarre améliore désactive réalise développe rédige décide espère écoute répond réponds
    enlève détecte vérité associé manière manières défaut développeur développeurs séparer désinscrire
    différentes différents paramètre résoudre étrange récemment évident évidemment spécifique spécifiques
    reçois reçoit reçoivent répondu réussis réussir réfléchis découvrir préciser troisième
    télécharge déplace implémente implémenter réutilise réutiliser sépare évite résout vérifies nouveautés
    générations élément éléments thème thèmes caméra caméras schéma schémas références référence
    dépenses zéro sérieux intégralité intérieur éditeur éditeurs état
    """, french: true, variants: true)

    // Participles that also have a valid present or noun reading.
    for stem in """
    pass pouss mang arriv invit commenc compliqu fatigu tromp appel grav activ désactiv termin envoy prépar
    cré vérifi gér préfér arrêt génér récupér répét rédig réalis développ décid recré remplac test corrig
    ajout télécharg lanc donn montr utilis partag essay chang parl ferm gard affich charg continu install
    demand expliqu valid bloqu not mont trouv gagn regard oubli travaill organis aid amélior détect confirm
    approuv pens achet enregistr supprim publi aim déplac implément réutilis sépar évit
    """.split(whereSeparator: \.isWhitespace) {
      for suffix in ["é", "ée", "és", "ées"] {
        add(String(stem) + suffix, french: true, variants: true)
      }
    }

    // Only the first, isolated word of an ambiguous English/French pair waits for context.
    add("""
    a an and the on my with me you we they she he here there this these that those is are was am as it be
    for to in of at or from have will do can not new first text code your check open update release user
    camera cameras element elements theme themes generations reference references zero schema schemas
    quick file folder editor simple language test edit medium cover cold call resume prepare details demo
    present complete creation presentation experience verifier decision meme credits region english active
    actives age aide aides amelioration ameliorations arrive arrives bebe cafe categories change changes
    charge charges commence commences competence competences completer conference continue continues cote
    credit cree crees debut debutant decide decider decides decisions deja demos deployer derriere detail
    difference differences different evolution fatigue fatigues fete general generation genial grace grave
    graves ideal integration invite invitee invitees invites lance lances mange matinee memes memoire mere
    metier monte montes note notes numero oblige operation parle passes plait precise premiere premieres
    preparer prepares presence reaction reception redaction reduction reputation reservation reunion
    revision series soiree special telephone testes tete tot tres verification verifies video videos voila
    """, english: true)
    return words
  }()
}
