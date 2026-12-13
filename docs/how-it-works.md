# Fonctionnement d’Accents FR

## Du clavier à la correction

[Keyboard.swift](../Sources/Keyboard.swift) traite les événements clavier sur un fil dédié. Le fil principal transmet les changements de fenêtre, les préférences et les réponses du dictionnaire. Un clic, un déplacement du curseur, un collage ou un changement d’application effacent le contexte. La liste des applications exclues se trouve dans `ignoredApps`.

[TypingSession.swift](../Sources/TypingSession.swift) suit la saisie et prépare l’annulation. Quand un séparateur arrive, [Engine.swift](../Sources/Engine.swift) analyse les mots voisins en conservant au plus 24 éléments. Il distingue par exemple « il a » de « il va à » et « je vérifie » de « j’ai vérifié ». Il peut attendre le mot suivant pour joindre « si il » en « s’il ». Après un point, il attend un séparateur avant de corriger, pour préserver les noms de domaine et les extensions de fichier.

[FrenchSpelling.swift](../Sources/FrenchSpelling.swift) et [Vocabulary.swift](../Sources/Vocabulary.swift) contiennent les règles et les formes disponibles dès la première frappe. Une terminaison reconnue suffit rarement à justifier une apostrophe. Les mots ambigus demandent des indices supplémentaires, comme « relance la tâche » et « une tache de café ».

Après 35 ms de pause, [Lookup.swift](../Sources/Lookup.swift) peut interroger le correcteur de macOS ou vérifier le contexte immédiat d’un verbe ambigu. Une seule recherche s’exécute à la fois. Une réponse tardive enrichit le cache pour la prochaine occurrence. Elle ne modifie jamais un mot terminé. Les limites de lecture des champs et les données enregistrées sont détaillées dans le [README](../README.md#accès-au-clavier-et-données-locales).

## Remplacement et annulation

Le moteur calcule le suffixe qui change. Les événements injectés passent après le point d’interception du clavier et portent une marque pour éviter toute récursion. L’espace ou le signe de ponctuation physique passe une seule fois.

Pour « ca → ça », l’app sélectionne le mot avec Maj + flèche gauche et insère « ça » en un seul événement Unicode. Certains éditeurs perdaient le premier caractère ou ignoraient une cédille combinante envoyée seule. Le même traitement couvre les majuscules et le point final.

Après une correction, l’app peut retenir la touche Entrée pendant 100 ms afin que les messageries terminent l’insertion. La frappe suivante libère Entrée plus tôt. Un clic ou un changement d’application annule cet envoi.

Après un espace, deux retours arrière dans les trois secondes restaurent le texte original. Le premier efface l’espace. Le second annule le changement. Maintenir la touche enfoncée ou saisir un autre caractère annule cette possibilité. [History.swift](../Sources/History.swift) écrit l’historique sur une file séparée.

## Vérifier une modification

1. Ajouter une phrase minimale et un contre-exemple dans [tests/main.swift](../tests/main.swift). Inclure une annulation si la correction change les limites des mots.
2. Lancer `./test.sh --benchmark` à la racine du dépôt. Les mesures du [banc de test](../tests/performance/main.swift) couvrent le premier passage et 25 passages à chaud. Ajouter `--sentences` pour afficher les phrases simulées.
3. Compiler avec `./build.sh`. Pour une installation automatique, suivre les [instructions de démarrage à la connexion](../README.md#démarrage-à-la-connexion).
4. Taper dans un champ macOS et dans un éditeur de discussion. Vérifier le texte affiché, la ponctuation, les répétitions rapides et le double retour arrière. Le collage contourne le moteur. Le temps mesuré dans l’app exclut le rendu de l’éditeur.

[tools/release.sh](../tools/release.sh) exécute les tests, compile les deux architectures, signe et fait notariser l’application. Il écrit le ZIP et sa somme SHA-256 dans `release/`. La publication correspond à une étape séparée.
