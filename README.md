# Accents FR

Accents FR ajoute les accents et les apostrophes quand tu écris en français sur ton Mac. L’app se loge dans la barre des menus, fonctionne hors ligne et ne demande aucun compte.

[Télécharger pour Mac](https://github.com/Melvynx/accents-fr/releases/latest/download/Accents-FR.zip) · [Site](https://accentfr.melvynx.dev/) · [Versions et sommes SHA-256](https://github.com/Melvynx/accents-fr/releases)

![Accents FR transforme « Jecris en francais. » en « J’écris en français. »](site/public/preview.png)

## Installation

1. Sur macOS 14 ou plus récent, décompresse le ZIP. L’app universelle contient les versions Intel et Apple silicon.
2. Déplace **Accents FR** dans **Applications**, puis ouvre-la.
3. Dans **Réglages Système → Confidentialité et sécurité → Accessibilité**, autorise **Accents FR** à corriger les mots pendant la frappe. Le **é** plein dans la barre des menus indique que la correction est active.
4. Dans Notes, tape `cest deja fait` puis un espace. Tu devrais lire `c'est déjà fait`. Le texte collé reste inchangé.

Pour démarrer automatiquement, ajoute l’app dans **Réglages Système → Général → Ouverture**. Pour la désinstaller, quitte-la depuis le menu **é**, retire son autorisation et place l’app dans la Corbeille.

## Utilisation

| Tu tapes | Tu obtiens |
| --- | --- |
| `je verifie` | je vérifie |
| `jai verifie` | j'ai vérifié |
| `jecris en francais` | j'écris en français |
| `il va a la plage` | il va à la plage |

- Une correction vient de se faire après un espace ? Appuie deux fois sur **Retour arrière** dans les trois secondes. La première pression retire l’espace et la seconde restaure le mot.
- Utilise **é → Mots à ne pas corriger…** pour ajouter des exceptions, une par ligne. La règle `ca` → `ça` reste prioritaire. Annuler deux fois le même mot inconnu en dix minutes peut aussi l’ajouter à la liste.
- Désactive **Correction automatique** pour mettre l’app en pause. Ce choix persiste au prochain démarrage.

Les règles couvrent les accents et les apostrophes. Elles peuvent se tromper sur un mot ambigu. Un mot rare peut rester inchangé si le dictionnaire de macOS répond trop tard. Certains éditeurs de code, terminaux et gestionnaires de mots de passe sont exclus dans [Keyboard.swift](Sources/Keyboard.swift).

## Accès au clavier et données locales

L’autorisation Accessibilité donne à cette app accès aux événements clavier et permet de remplacer la fin d’un mot. En début de saisie, pour lever une ambiguïté comme « vérifie » ou « vérifié », elle peut demander jusqu’à 32 unités UTF-16 avant le curseur. Elle ignore les sélections et les champs identifiés comme sécurisés pour cette lecture. Elle ne lit pas le presse-papiers et n’envoie pas le texte à un service en ligne.

- L’historique conserve les 1 000 dernières corrections dans `~/Library/Application Support/Accents FR/history.json`. Les formes avant et après correction peuvent contenir des informations personnelles. **Voir l’historique → Effacer** vide cet historique.
- Les exceptions restent dans `Mots à ne pas corriger.txt` dans le même dossier. Les préférences de l’app conservent aussi les mots annulés pour détecter une seconde annulation.
- Le journal technique `~/Library/Logs/AccentsFR.log` contient des changements d’état et des mesures de durée agrégées. La version publique n’y écrit pas les mots corrigés.

## Compiler et tester

Sur un Mac avec Xcode ou ses outils en ligne de commande, à la racine du dépôt, lance les commandes suivantes.

```sh
./test.sh
./test.sh --benchmark
./build.sh
open "build/Accents FR.app"
```

La compilation locale utilise une signature ad hoc par défaut. Quitte les autres copies de l’app avant de tester. Les tests simulent la frappe en mémoire. Les mesures de vitesse portent sur le moteur et excluent l’affichage par les autres apps.

Le [moteur](Sources/Engine.swift) analyse les mots voisins. Le [dictionnaire local](Sources/Vocabulary.swift) répond immédiatement et les [recherches macOS](Sources/Lookup.swift) s’exécutent hors du fil de saisie. Pour contribuer, ajoute un exemple minimal et son résultat attendu dans [tests/main.swift](tests/main.swift), sans texte personnel.

Le [guide technique](docs/how-it-works.md) décrit la saisie, les règles, les recherches en arrière-plan et les vérifications à faire dans un éditeur.

## Démarrage à la connexion

Pour une installation depuis les sources avec un certificat Developer ID, quitte d’abord l’app. Retire son éventuelle entrée manuelle dans les éléments d’ouverture pour éviter un double démarrage. Exécute ensuite ces commandes à la racine du dépôt en remplaçant l’identité de signature par la tienne.

```sh
SIGN_IDENTITY="Developer ID Application: …" ./build.sh
./tools/install.sh --check
./tools/install.sh
```

L’option `--check` prépare et vérifie la copie dans `build/` sans modifier l’installation. Le dernier appel installe le paquet signé dans `~/Applications` et crée un LaunchAgent qui lance l’app à la connexion et la relance après un crash. Pour désactiver ce démarrage, exécute `launchctl bootout "gui/$(id -u)/com.melvynx.accentsfr"` puis déplace `~/Library/LaunchAgents/com.melvynx.accentsfr.plist` dans la Corbeille.

## Licence

Le code est sous [licence MIT](LICENSE). Les polices [Geist](site/public/geist-license.txt) et [Instrument Serif](site/public/instrument-serif-license.txt) du site sont distribuées sous licence SIL Open Font License.
