# WrithDeck — référence développement

## Version

Format : `vYYYYMMDD` (ex. `v20260512`). Définie ligne ~32 :
```tcl
set ::version "v20260513"
```
Affichée dans l'aide GUI (section DATE & TIME) et l'aide TUI (en-tête en inversé + ligne dessous).

> **Règle** : mettre à jour la version (`set ::version "vYYYYMMDD"`) à chaque modification fonctionnelle, avec la date du jour.

## Structure modulaire (généré via Makefile)

Le code est organisé en modules dans `src/`, concaténés par `make` pour générer les fichiers exécutables. Lecture des fichiers source pour développement ; lecture des fichiers générés (`writhdeck.tcl`, `writhdeck-cli.tcl`) pour comprendre l'ordre d'exécution.

| Module | Lignes | Contenu |
|---|---|---|
| `src/boot.tcl` | ~80 | Polyglot sh/Tcl, args, détection Tk, `::HOME_DIR`, `tilde-expand` |
| `src/boot-cli.tcl` | ~80 | Variante CLI : pas de Tk, force `::no_gui 1` |
| `src/state.tcl` | ~147 | `.writhdeck.json`, curseurs, favoris, récents, stats quotidiennes |
| `src/config.tcl` | ~804 | INI, profils, thèmes, clés, système i18n complet, `proc t` |
| `src/common.tcl` | ~204 | `list-docs`, `br-dirs`, `do-backup`, `build-extra-entries`, parseurs |
| `src/gui.tcl` | ~2001 | Bloc GUI (Tk) entier enveloppé dans `if {!$::no_gui}` |
| `src/tui.tcl` | ~1644 | Interface TUI — `tui-init`, `tui-browser`, `tui-editor`, `tui-main` |
| `src/main.tcl` | ~31 | Dispatch final : GUI ou TUI selon `$::no_gui` |
| `src/main-cli.tcl` | ~2 | Entry point CLI : appelle `tui-main` directement |

**Fichiers générés** (~5000 lignes) :
- `writhdeck.tcl` — version complète GUI+TUI avec tous les modules + marqueurs de section
- `writhdeck-cli.tcl` — version TUI seule (sans `src/gui.tcl`, pas de chargement Tk)

## Persistance — `.writhdeck.json`

```json
{
  "cursors": {"chemin": [cy, cx]},
  "favorites": ["chemin"],
  "recent": ["chemin"],
  "daily": ["chemin\tYYYY-MM-DD\tN"]
}
```

- Chargement lazy via `state-load` (guard `$::state_cache_valid`) + `state-parse-array` helper
- Écriture via `state-save` (écrase tout à chaque fois)
- Procs curseurs : `cursor-get/put`
- Procs récents : `recent-push/remove/rename`
- Procs favoris : `toggle-favorite`
- Procs stats : `daily-open`, `daily-today`, `daily-update`, `daily-cleanup`
- Format `daily` : une entrée par fichier `"filepath\tdate1\tN1\tdate2\tN2..."` ; le `\t` est la séquence JSON d'échappement (deux caractères `\t`), pas un tab littéral (invalide en JSON). `state-parse-array` utilise `regexp -indices` pour localiser les chaînes entre guillemets dans le JSON brut, les extrait avec `string range`, puis `state-load` applique `string map [list {\\t} "\t"]` avant le `split`. Cette approche gère correctement les séquences échappées sans tenter de matcher du contenu non-échappé.

> **Règle — chemins absolus (favoris/récents)** : `favorites`/`recent` restent TOUJOURS des chemins absolus. Appeler `file normalize $path` en tête de chaque proc qui les lit ou écrit (`recent-push/remove/rename`, `toggle-favorite`). `state-load` normalise également à la lecture pour corriger les données existantes.

> **Clé curseurs/stats — `state-key` (2026-09-14)** : `cursors` et `daily` ne sont PAS forcément des chemins absolus — leur clé passe par `state-key {filepath}` (`state.tcl`), qui applique `cfg_cursor_key_mode` : `"path"` (défaut, comportement historique) → chemin absolu normalisé, identique à avant ; `"name"` → nom de fichier seul (`file tail`), pour survivre à un déplacement/renommage de la note dans un autre dossier (au prix d'un partage de position/historique entre deux notes homonymes dans des dossiers différents). Réglage exposé dans la boîte de dialogue de configuration (`gui-config.tcl`, section Comportement, à côté de "Restaurer position curseur") et persisté `cursor_key_mode = path|name` dans le `.ini`. **Toujours passer par `state-key`** pour lire/écrire `::cursor_cache`/`::daily_data` — ne jamais indexer directement avec un chemin brut ou `[file normalize $path]` (voir `cursor-get/put`, `daily-open/update/clear`, `daily-cleanup` — ce dernier compare via `state-key` de chaque favori, pas le chemin brut, pour reconnaître un favori sous clé "name"). `state-file-parse` ne réapplique `[file normalize]` aux clés lues que si le mode courant est `"path"` — sous `"name"` une clé stockée est déjà un nom de fichier nu, la re-normaliser la résoudrait à tort contre le répertoire courant.

## Stats d'écriture journalières

- `::session_file` + `::session_baseline` + `::session_max_today` — état de la session courante
- `daily-open {filepath wc}` : calcule le baseline (wc - prior_today), initialise session_max_today = prior_today
- `daily-today {wc}` : retourne le max jamais atteint aujourd'hui (**high-water mark** — les suppressions ne réduisent pas le compteur). Met à jour `::session_max_today` en place.
- `daily-update {wc}` : appelle `daily-today`, sauvegarde dans `::daily_data` et `state-save`
- `daily-cleanup` : retire les entrées périmées pour les non-favoris (garde seulement aujourd'hui)
- Nettoyage lancé à la fin de `state-load`
- `daily-update` appelé à :
  - **GUI** : `save-file` (Ctrl+S), `close-editor`, `quit-app` ; et juste avant `file-stats-dialog` (ESC+s)
  - **TUI** : Ctrl+S (`cfg_tui_save`), aux 3 `return` de `tui-editor` ; et juste avant `tui-stats-dialog` (ESC+s)
- Avant d'afficher les stats (ESC+s), toujours appeler `daily-update` pour inclure les mots non sauvegardés. En TUI, appeler `tui-compute-wc` si `$wc_dirty` avant `daily-update`.
- Affichage stats : **GUI browser `s`** → `br-stats` (dialog Toplevel) ; **GUI ESC+s éditeur** → `file-stats-dialog` (info-dialog simple) ; **TUI browser `s` et ESC+s** → `tui-stats-dialog` (overlay centré)
- `file-stats-dialog` trie les dates décroissantes (`lsort -decreasing [dict keys $fdata]`)

## Browser — types d'entrées (`::br_entries`)

| Type | Usage |
|---|---|
| `header` | Séparateur de section. `dir=""` → label = champ `name` (Favoris, Récents). `dir≠""` → label = path abrégé |
| `file` | Fichier du dossier surveillé |
| `favorite` | Fichier épinglé (peut être dans n'importe quel dossier) |
| `recent` | Fichier récent hors dossiers surveillés (dédupliqué) |

Ordre des sections : `DOCS_DIR_DEFAULT` → `DOCS_DIR` (si custom) → Favoris → Récents

`br-selected` accepte les types `file`, `favorite`, `recent`.
`br-active-dir` remonte jusqu'au `header` le plus proche ; si `dir=""` → `DOCS_DIR_DEFAULT`.

## Dialogue de configuration des profils

Accessible via la touche `c` dans le browser. Invoqué par la proc `profile-config-dialog`. Cinq onglets : **Profile**, **Fonts**, **Timer**, **Misc**, **Display**.

- **Profile** : dropdown profil actif + scheme + langue ; marges, objectif mots, mode sombre, interligne (%), hauteur barre, numéros de ligne, curseur bloc, curseur clignotant
- **Fonts** : dropdown profil (lié à la même variable `::profile_config_profile` que le Profile tab) ; entry famille de police ; listbox polices disponibles + scrollbar ; label preview (initialisé avec la police et taille courantes à l'ouverture) ; spinbox taille
- **Timer** : type (countdown/stopwatch), durée (spinbox), son, alerte, afficher dans barre
- **Misc** : Autosave (activé/intervalle) ; Behaviour : dossier documents (entry + bouton Parcourir), navigateur au démarrage, surveiller modifications, mode Hemingway, réduire marge en split, restaurer position curseur
- **Display** : zones barre de statut (gauche/centre/droite) ; marqueur de titre ; section Markup : marqueurs commentaire/gras/italique/souligné/barré, titres Markdown

**Module optionnel `src/gui-config.tcl`** : contient les trois procs du dialogue (`profile-config-dialog`, `config-tab-switch`, `profile-config-update-profile`), enveloppées dans `if {!$::no_gui}`. Exclu avec `make GUI_CONFIG=no` (~700 lignes économisées). La touche `c` et le bind clavier sont conditionnels via `[info procs profile-config-dialog] ne ""` — vrai seulement si le module a été inclus dans le build.

Configuration par profil stockée dans `::cfg_profiles` (clés : `font_family`, `font_size`, `margin_width`, `margin_height`, `word_goal`, `dark_mode`, `line_spacing`, `bar_height`, `line_numbers`, `block_cursor_gui`, `blink_cursor`). Chargement via `profile-config-update-profile {w}` au démarrage et sur changement de profil (trace). La proc met aussi à jour le label preview de la Fonts tab via `catch {$w.tab_fonts.preview configure -font ...}` (catch car le widget peut ne pas exister).

Détails clés :
- Les deux dropdowns de profil (Profile tab et Fonts tab) partagent la même variable `::profile_config_profile` — changer l'un synchronise l'autre
- `-command` sur spinbox pour mettre à jour le preview sur clic des boutons (pas juste clavier)
- `marker-val` appliqué à la lecture et à la sauvegarde des marqueurs (affiche `""` pour les marqueurs désactivés)
- Bouton Parcourir → `tk_chooseDirectory`, stocke le chemin avec substitution `~` pour le HOME
- Dialog détruite après fermeture par l'utilisateur
- `gui-config.tcl` doit être inclus AVANT `gui.tcl` dans le build (le code de setup des raccourcis dans gui.tcl s'exécute au moment du parse et vérifie `[info procs]`)

## Barres de raccourcis browser et status bar

La status bar du browser affiche les raccourcis avec mise en gras du premier caractère :
- Format : `h:help`, `n:new`, `t:scratchpad`, etc. — la lettre est en gras, le deux-points et le label suivent
- Construction via une boucle foreach codée en dur qui insère des paires clé-gras + label-texte
- Gestionnaire clic utilise `.br.bar.help tag bind` pour chaque raccourci et appelle la commande
- Le curseur change en main2 au survol (bindings Enter/Leave)

Touches browser actuelles (12 total) : h (help), n (new), t (scratchpad), f (favorite), s (stats), b (backup), d (delete), r (rename), i (info), c (config), z (reload), q (quit).

**Pour ajouter une nouvelle touche browser (8 endroits)** :
1. `br_help_gui` i18n (EN + FR)
2. `br_help_tui` i18n (EN + FR)
3. Ajouter à la boucle foreach de la status bar (`.br.bar.help`)
4. `bind .br.mid.lst <x>` dans le bloc GUI
5. `switch -- $key` dans `tui-browser`
6. Section BROWSER de `help-dialog`
7. Tableaux dans `README.md` et `README.fr.md`

## Timer et chronomètre

Minuterie compte à rebours et chronomètre (stopwatch) configurables, accessibles via le mode modal ESC ou la touche ALT+t.

**Configuration** (`src/config.tcl`):
- `cfg_timer_duration` — durée par défaut en minutes (25 par défaut)
- `cfg_timer_sound` — jouer un bip à la fin (booléen, sauvegardé en INI)
- `cfg_timer_type` — "countdown" ou "stopwatch"
- `cfg_timer_alert` — afficher une alerte visuelle à la fin (booléen)

**Affichage dans la status bar** :
- Format `m'ss"` (ex. `4'00"` pour 4 minutes)
- Timer actif : `[4'00"]`, inactif : ` 4'00"`
- Géré par `status-build` dans `src/common.tcl` (token : "timer")

**Procs contrôle** (`src/config.tcl`):
- `timer-start` — démarre depuis le début (remet `timer_remaining` à la durée initiale)
- `timer-pause` — pause, conserve `timer_remaining` tel quel
- `timer-resume` — reprend depuis le `timer_remaining` courant sans le réinitialiser
- `timer-reset` — arrête et réinitialise `timer_remaining` à la durée complète ; met `timer_last_tick = 0`
- `timer-tick` — mise à jour en arrière-plan (appelée par `after` chaque seconde)
- `timer-alert` — alerte visuelle + bip quand compte à rebours = 0

**Affichage du timer en pause** — `timer_last_tick` distingue "jamais démarré / reset" de "en pause" :
- `timer_active=1` → en cours → affiche `timer_remaining`
- `timer_active=0, timer_last_tick≠0` → en pause → affiche `timer_remaining`
- `timer_active=0, timer_last_tick=0` → initial/reset → affiche `cfg_timer_duration * 60` (countdown) ou `0` (stopwatch)
- Condition : `$::timer_active || $::timer_last_tick != 0` — appliquée dans les 3 sites d'affichage (TUI draw loop, TUI fast path, GUI `ed-status`)

**Implémentation alerte** :
- **GUI** (`timer-alert-gui`): Dialog Toplevel avec message "Timer finished!" + commande `bell`
- **TUI** (`tui-timer-alert`): Overlay plein écran avec message "TIMER FINISHED!" + commande `bell`
- Son contrôlé par `$::cfg_timer_sound`

## Mode commande modal (touche configurable)

Mode activé en appuyant sur la touche de mode commande (défaut : ESC) dans l'éditeur (GUI ou TUI). Permet un accès rapide aux fonctions courantes sans perdre la focus du texte.

**Touche configurable** — clé INI `key_cmd_mode` dans `[keys]` (défaut : `Escape`). Même format Tk que les autres touches (`Control-e`, `F12`, etc.).
- Variables : `::cfg_key_cmd_mode` (Tk), `::cfg_tui_cmd_mode` (TUI, via `tk-key-to-tui`), `::cfg_lbl_cmd_mode` (label affichage)
- GUI : `bind .ed.t <$::cfg_key_cmd_mode>` (binding dynamique)
- TUI : `$key eq $::cfg_tui_cmd_mode` dans le gestionnaire de touches de l'éditeur
- Message modal : `"$::cfg_lbl_cmd_mode: exit mode  t/p: timer/pause  q: quit  s: stats  w: words"`
- `tk-key-to-tui` et `key-label` gèrent `"escape"` → `"ESC"` pour la conversion

**Fonctionnalités du mode modal** :
- **touche cmd-mode** — basculer modal on/off (re-presser = quitter)
- **t** — démarre le timer si inactif ; reset (stop + retour au début) si actif
- **p** — pause si en cours ; reprend depuis `timer_remaining` sauvegardé si en pause (via `timer-resume`)
- **s** — appelle `daily-update` puis `tui-stats-dialog` / `file-stats-dialog`
- **w** — afficher occurrences de mots (overlay TUI, dialog GUI)
- **q** — quitter/fermer fichier courant (avec prompt de sauvegarde si modifié)
- **Autres touches** — quitter modal, revenir à l'édition normale

**Détails implémentation** :
- État tracé par `$::gui_cmd_mode` (GUI) et `$::tui_cmd_mode` (TUI, booléen — ne pas confondre avec `$::cfg_tui_cmd_mode` qui est la touche)
- Message modal affiché dans `::ed_bar_center` (GUI) ou ligne de message (TUI)

## Procs partagées GUI/TUI

- `build-extra-entries {shown}` — construit les entrées favoris+récents, filtre `shown`
- `toggle-favorite {path}` — bascule dans `::favorites_list` + `state-save`
- `do-backup {dir name}` — copie vers `$DOCS_DIR/backups/nom_YYYY-MM-DDTHHhMMmSS.ext` (timestamp avec secondes), retourne le chemin complet `$dst`. Le message de succès affiche `[file dirname $dst]` avec `~` pour le HOME.
- `get-word-occurrences {fpath}` — ouvre avec `-encoding utf-8`, retourne des paires `{mot count}` triées par count décroissant.
- `daily-clear {filepath}` — efface toutes les stats d'un fichier + `state-save`

> **Règle** : toute proc appelée depuis `tui-browser` doit être définie **hors du bloc `if {!$::no_gui}`** (qui se termine ligne ~2934). Actuellement hors du bloc : `build-extra-entries`, `toggle-favorite`, `do-backup`, `daily-clear`, toutes les procs `daily-*`, `recent-*`, `state-*`.

## Procs TUI — dialogs et overlays

Définies dans `src/tui.tcl`, toutes suivent le pattern no-flicker :

| Proc | Description |
|---|---|
| `tui-info-dialog {text rows cols}` | Overlay centré en reverse-video, attend n'importe quelle touche |
| `tui-stats-dialog {filepath rows cols}` | Stats d'écriture : tri décroissant, total, `c` clear, `q` fermer. Retourne `[t br_stats_no_data]` si vide |
| `tui-word-occurrences {fpath rows cols}` | Occurrences de mots scrollables (UP/DOWN/HOME/END), `q` fermer |
| `tui-config-dialog {rows cols}` | Config timer/chronomètre |
| `tui-help-dialog {rows cols wc cc ...}` | Aide scrollable |

**Pattern no-flicker pour les dialogs TUI** :
1. `puts -nonewline "\033\[2J\033\[H"; flush stdout` — une seule fois **avant** la boucle `while 1`
2. `puts -nonewline "\033\[H"` — **dans** la boucle (repositionne le curseur sans effacer)
3. Chaque ligne se termine par `\033\[K` (efface jusqu'à fin de ligne)
4. Pas de `\033\[2J` après la boucle — le browser/éditeur redessine lui-même

**`tui-getch` — comportement bloquant** :
- Sans timer actif : lecture bloquante `read stdin 1` → curseur reste visible jusqu'au prochain appui
- Avec timer actif (`cfg_chrono_show`) : poll 50ms → retourne `""` si pas de touche (le timer se met à jour)
- Appel explicite `tui-getch 0` : non-bloquant, retourne `""` immédiatement

**Fast path timer tick (anti-clignotement, compatible HaikuOS)** — la boucle principale poll toutes les 50ms quand le timer ou l'autosave est actif. Pour éviter tout clignotement (HaikuOS Terminal est sensible au moindre output terminal), la règle est : **zéro output terminal sur les ticks où rien ne change**.

Mécanisme (`src/tui.tcl`, boucle `while 1` de `tui-editor`) :
- `_need_draw` calculé avant la section layout : `$wrap_dirty || $tw != $prev_tw || $dirty_line > 0`
- `_do_draw = $_need_draw || !$_skip_draw` — vrai au premier tick et après chaque touche ; faux sur les ticks timer purs
- `_skip_draw` est mis à 1 par le fast path (`continue`) et remis à 0 en début de chaque itération avant le calcul de `_do_draw`
- Le bloc draw (`if {$_do_draw}`) contient le dessin complet + `tui-move` + `\033[?25h` + flush — **rien en dehors de ce bloc n'écrit sur stdout**
- `\033[?25l]` utilisé **uniquement à l'intérieur** de `if {$_do_draw}` (début du bloc draw). Les draws n'ayant lieu qu'après une touche, ce hide/show se produit à vitesse de frappe — imperceptible — et évite les artefacts (curseur visible en bas de page pendant tui-bar)
- Le fast path cache les strings de la barre (`_last_bar_l`, `_last_bar_c`, `_last_bar_r`). Sur un tick timer : calcule les nouvelles strings ; si identiques au cache → **zéro byte envoyé** ; si changées (≈1×/sec pour horloge/timer) → `\033[s]` + bar + `\033[u]` + flush uniquement

**Résultat** : sur les ticks sans changement, aucun output terminal — pas de hide/show curseur, pas de tui-move, pas de flush. Le curseur reste visible à sa position depuis le dernier draw complet.

**Scroll dans les overlays** : toujours borner avec `max(0, total - usable)` pour éviter les indices négatifs quand le contenu tient en une page (`lindex list -N` retourne `""` en Tcl).

**Browser touche `i`** : appelle `tui-info-dialog` (overlay persistant). Ne jamais utiliser `set msg $path` pour les infos qui doivent rester visibles — `msg` est effacé après un seul tick de boucle.

**GUI `profile-config-dialog`** : `grab $w` uniquement après `update` et création de tous les widgets. Un `grab` prématuré (avant que la fenêtre soit visible) lève "grab failed: window not viewable".

## Patterns à respecter

**Pas de symboles Unicode ni de tirets quadratins dans les strings visibles par l'utilisateur.** Utiliser des équivalents ASCII : `->` et non `→`, `-` et non `—`, `[+]`/`[-]` et non `★`/`☆`, `|` et non `·`, etc. Seuls les caractères accentués français (é, à, è, ê, É...) sont intentionnellement non-ASCII.

**i18n** — toujours ajouter les deux langues (EN + FR) :
```tcl
br_ma_cle    "My string"    # dans le bloc en {}
br_ma_cle    "Ma chaîne"    # dans le bloc fr {}
```

**Nouvelles touches browser** — 4 endroits à mettre à jour :
1. `br_help_gui` (i18n EN + FR)
2. `br_help_tui` (i18n EN + FR)
3. `bind .br.mid.lst <x>` (GUI)
4. `switch -- $key` dans `tui-browser` (TUI)
5. Section BROWSER de `help-dialog`
6. Tableaux dans `README.md` et `README.fr.md`

**Dialogue de confirmation** — `quit-app` ne demande de sauvegarder que si `$::filename ne "" || $::scratchpad`.

**Aide GUI** — fermeture par `q`, `Ctrl+H`, `Escape` ou bouton Close (Escape ajouté 2026-08-23, en plus de Ctrl+H qui reste fonctionnel). Utiliser `after idle [list destroy $w]` + `break` pour les bindings clavier sur le widget texte, sinon Tk tente d'accéder au widget détruit via `<<TkTextBackspace>>`.

**Aide TUI** — boucle scroll : `q`, `$::cfg_tui_help` ou `ESC` pour quitter, `UP`/`DOWN` pour défiler.

**Stat "words hors commentaire"** — section "File info"/"Infos fichier" du dialogue d'aide (Ctrl+H, GUI et TUI) : en plus de Words/Chars/Today, une ligne "Words (no comments)" compte les mots en excluant les lignes qui commencent par `::cfg_comment_marker` (`%` par défaut). Calculée via `words-no-comments {content}` (`src/common.tcl`, partagé GUI/TUI, indépendant du réglage `cfg_analysis_ignore_comments` qui ne concerne que orthographe/répétitions/occurrences).

**Ctrl+O** — `open-file-dialog` utilise le dossier du fichier en cours (`$::filename`) si appelée sans argument, sinon `DOCS_DIR_DEFAULT`.

## Schémas de couleurs (color schemes)

Les fichiers de schemes se trouvent dans `src/schemes/` — un fichier `.tcl` par scheme, détecté automatiquement par le Makefile (`AVAILABLE_SCHEMES`). Chaque fichier appelle `dict set ::scheme_defs NOM { ... }` avec 18 clés de couleur :

| Clé | Description |
|-----|-------------|
| `color_bg` / `color_bg_alt` | Fond de l'éditeur (sombre / clair) |
| `color_fg` / `color_fg_alt` | Texte principal (sombre / clair) |
| `color_bg_bar` / `color_bg_bar_alt` | Fond de la barre de statut |
| `color_fg_bar` / `color_fg_bar_alt` | Texte de la barre de statut |
| `color_bg_sel` / `color_bg_sel_alt` | Fond de la sélection |
| `color_heading` / `color_heading_alt` | Couleur des titres |
| `color_comment` / `color_comment_alt` | Couleur des commentaires/lignes estompées |
| `color_markup` / `color_markup_alt` | Couleur du balisage inline |
| `color_bg2` / `color_bg2_alt` | Fond externe du cadre éditeur (fallback sur `color_bg` si absent) |

**Schemes disponibles et leurs références canoniques :**

| Scheme | Référence | Notes |
|--------|-----------|-------|
| `default` | WrithDeck intégré | Défini dans `src/schemes/default.tcl`, écrit dans l'INI par `ini-save` |
| `solarized` | Ethan Schoonover — ethanschoonover.com/solarized | Couleurs de base canoniques ; `color_bg_sel` (#004555) est un choix personnalisé |
| `gruvbox` | morhetz — github.com/morhetz/gruvbox | 100% canonique |
| `everforest` | sainnhe — github.com/sainnhepark/everforest | Variante dark medium ; les gris commentaires sont des approximations raisonnables |
| `nord` | Arctic Ice Studio — nordtheme.com | 100% canonique (palette nord0–nord10) |
| `alt01` | WrithDeck intégré | Palette rouge/bordeaux sombre |
| `alt02` | WrithDeck intégré | Palette brun/orange chaud (dérivée d'une variante alt01) |

> **REGLE — ne jamais modifier les valeurs de couleurs sans demander explicitement à l'utilisateur.** Les choix de couleurs sont des décisions esthétiques délibérées. Lors de tout travail sur les fichiers de schemes, ne modifier que ce que l'utilisateur a explicitement approuvé.

**Couleur du texte sélectionné** — toujours associer `-selectbackground $bg_sel` avec `-selectforeground $fg` sur chaque widget Tk Text. Sans `-selectforeground`, Tk inverse la couleur du texte en mode sombre, rendant le texte sélectionné illisible. Tous les widgets Text dans `src/gui.tcl` doivent avoir cette paire : `.br.mid.lst`, `.br.bar.help`, `.ed.t`, `.ed.ln`, widgets de dialogs (`$w.t` dans info/stats/help), panneaux split. Également dans les appels `configure` de `theme-reload` (~lignes 1303, 1336).

**Bindings split GUI** — `proc bind-cmd-mode {w}` centralise les 13 bindings du mode commande (cfg_key_cmd_mode + lettres t/T/c/C/q/Q/s/S/w/W + Alt-t + Any-KeyPress). Appelée sur `.ed.t`, dans `split-make-pane`, et dans `split-ws2-open`. `proc split-pane-padding {}` retourne `{padx_in padx_out pady_in pady_out}` — calcul partagé entre `split-make-pane` et `split-ws2-open`.

**Piège binding Tab en split** — dans les scripts de binding Tk, `{\t}` entre accolades = 2 chars littéraux `\t` (backslash + t). Toujours écrire `{%W insert insert "\t"; break}` pour insérer un vrai tab (ou `"\t"` dans un script double-quoté évalué au runtime). L'erreur `[list $w insert insert {\t}]` génère un script avec `{\t}` non-interprété.

## Limites connues

- **Emoji** : non supportés en GUI (limitation Tk 8.6 / rendu couleur). TUI dépend du terminal.
- **Font bold** : `font_weight` non exposé dans l'INI (retiré, ne fonctionnait pas de façon fiable). Utiliser le nom complet de la famille si la variante bold est enregistrée séparément.
- **TUI Windows** : mode TUI bloqué explicitement (`stty` absent).
- **Split TUI - highlight non indépendant** : le volet droit n'a pas de coloration syntaxique propre (contrairement au GUI). L'undo est partagé seulement en split du même fichier ; avec WS2 chaque volet a le sien.

## Déjà implémenté (suite)

- **Navigation sections browser (F11)** : `br-toc-show` / `br-toc-jump` (GUI) — popup listbox des en-têtes de section du browser (dossiers + Favoris + Récents) ; TUI — overlay numéroté, touche 1–9 pour sauter à la section. Binding : `bind .br.mid.lst <$::cfg_key_toc>`. `br_help_gui` utilise maintenant `%s` pour `cfg_lbl_toc` → formater avec `[format [t br_help_gui] $::cfg_lbl_toc]`.
- **Dialogue de configuration des profils (c)** : Accès complet aux paramètres de police par profil (famille, taille, marges), sélection du profil par défaut, sélection du scheme de couleurs, preview en temps réel. Stockage persistent dans `.writhdeck.json` via le dict `::cfg_profiles`.
- **Raccourcis browser en gras (status bar GUI)** : Affichage des 12 touches avec la première lettre en gras et cliquable (h:help, n:new, t:scratchpad, f:favorite, s:stats, b:backup, d:delete, r:rename, i:info, c:config, z:reload, q:quit).

## Modularisation et construction

Le code est organisé en modules dans le dossier `src/` et construit via un `Makefile` :

| Module | Lignes | Contenu |
|---|---|---|
| `src/boot.tcl` | ~130 | Polyglot sh/Tcl, parsing args, détection Tk, setup HOME_DIR |
| `src/boot-cli.tcl` | ~80 | Variante CLI : sans chargement Tk, force `::no_gui 1` |
| `src/boot-jim.tcl` | ~80 | Variante JimTcl de boot-cli.tcl (polyglot appelle `jimsh`) |
| `src/compat-jim.tcl` | ~160 | Shim de compatibilité JimTcl 0.84+ — chargé en premier dans les builds jim |
| `src/compat-dos.tcl` | ~90 | Shim FreeDOS/DJGPP — inclus uniquement dans `writhdeck-dos.tcl` |
| `src/state.tcl` | ~155 | Persistance JSON, curseurs, favoris, récents, stats quotidiennes |
| `src/config.tcl` | ~950 | Chargement INI, profils, thèmes, clés, i18n, init thème |
| `src/common.tcl` | ~340 | Listing docs, backup, parseurs inline, status bar, autosave |
| `src/analysis.tcl` | ~1400 | Module optionnel (proc-only) : structure, occurrences, répétitions, longueur des phrases, spellcheck |
| `src/subdirs.tcl` | ~40 | Module optionnel (proc-only) : navigation sous-dossiers du browser |
| `src/gui-config.tcl` | ~920 | Module optionnel GUI : dialogue de configuration des profils (`GUI_CONFIG=no`) |
| `src/gui-toc-panel.tcl` | ~160 | Module optionnel GUI : panneau TOC épinglé, procs `toc-panel-*` (`GUI_TOC_PANEL=no`) |
| `src/gui-split.tcl` | ~300 | Module optionnel GUI : split view + volet WS2, procs `split-*` (`GUI_SPLIT=no`) |
| `src/gui.tcl` | ~2930 | Bloc GUI (Tk) complet — enveloppé dans `if {!$::no_gui}` |
| `src/tui.tcl` | ~2630 | Code mode TUI — interface terminal, browser, éditeur |
| `src/main.tcl` | ~40 | Point d'entrée dispatch (GUI ou TUI selon `$::no_gui`) |
| `src/main-cli.tcl` | ~10 | Point d'entrée CLI (appelle toujours `tui-main`) |

**Cibles de construction** (via `make`) :
- `writhdeck.tcl` — version complète (GUI+TUI, ~11 000 lignes avec marqueurs de section)
- `writhdeck-cli.tcl` — TUI seul (~5 500 lignes, sans chargement Tk)
- `make compact` — génère `writhdeck-compact.tcl` + `writhdeck-cli-compact.tcl` (~-20 à -25%)
- `make compact-cli` — génère `writhdeck-cli-compact.tcl` seulement
- `make jimtcl` — génère `writhdeck-jim.tcl` (build TUI compatible JimTcl 0.84+)
- `make mini` — génère `writhdeck-mini.tcl` (GUI+TUI compact, en seul, sans dialogue config)
- `make sfx` / `make selfx` / `make dos` — variantes de distribution (voir CLAUDE.build.md)
- `make clean` — supprime les fichiers générés (incluant variantes compact, jim, mini, sfx, selfx)

Les fichiers générés sont exécutables, trackés dans git, et ont des marqueurs de section (`# === state.tcl ===`) pour la lisibilité.

**Ajustement après modularisation** :
- Les deux fichiers générés **remplacent** l'ancien `writhdeck.tcl` monolithique
- `src/` est la source of truth ; les fichiers générés sont des artefacts de build trackés
- Toute modification fonctionnelle se fait dans `src/` puis `make` régénère les exécutables

## Tests de régression

Les tests préviennent les bugs et assurent la cohérence. Lancés automatiquement via `make test`.

**Tests disponibles** :
- `make test-i18n` — Valide les traductions (clés complètes, format strings cohérents)
- `make test-syntax` — Vérifie la syntaxe Tcl via `info complete`
- `make test-runtime` — Charge `writhdeck.tcl` (tronqué avant `main.tcl`, HOME sandboxé) et vérifie globals/procs requis
- `make test-units` — Tests unitaires des procs cœur : parseurs de lignes, round-trip `state-save`/`state-load` (échappement JSON `\t`/`\"`), `status-build`, filtre `list-docs`
- `make test-gui` — Teste le chargement de `writhdeck.tcl` en mode GUI
- `make test-cli` — Teste le chargement de `writhdeck-cli.tcl` en mode CLI
- `make test-langs` — Teste différentes combinaisons LANGUAGES
- `make test` — Lance tous les tests

Stockés dans `tests/` :
- `tests/test-i18n.tcl` — Validation des dictionnaires i18n
- `tests/test-syntax.tcl` — Vérification syntaxe Tcl
- `tests/test-runtime.tcl` — Vérifications runtime (chargement complet sans point d'entrée)
- `tests/test-units.tcl` — Tests unitaires des procs partagées
- `tests/README.md` — Documentation des tests

Avant de committer, s'assurer que `make test` passe sans erreur.

## Système i18n (6 langues)

Stocké dans `src/i18n/`, chaque fichier définit les traductions d'une langue (~228 clés — la source de vérité est `src/i18n/en.tcl`, le compte exact est vérifié par `make test-i18n`).

**Langues supportées** :
- `en.tcl` — English (fallback, toujours incluse)
- `fr.tcl` — Français
- `de.tcl` — Deutsch
- `es.tcl` — Español
- `ko.tcl` — 한국어
- `no.tcl` — Norsk

**Récupérer une traduction dans le code** :
```tcl
set msg [t br_help_gui]                          # "h:help  n:new  ..."
set msg [format [t help_cur_time] "12:30"]      # Avec arguments
```

La proc `t {key args}` (dans `src/config.tcl`) consulte `::i18n[$::cfg_lang]` et retourne le contenu anglais en fallback si la clé manque.

**Construire avec une sélection de langues** :
```bash
make LANGUAGES="en"                 # Minimal : 95 KB
make LANGUAGES="en fr"              # Standard : 131 KB
make LANGUAGES="en fr de es ko no"  # Complet : 280 KB
```

Le Makefile détecte automatiquement tous les fichiers `src/i18n/*.tcl` via `AVAILABLE_LANGS`. Ajouter une langue : créer `src/i18n/XX.tcl` avec toutes les clés de `src/i18n/en.tcl`, puis `make` l'inclut automatiquement.

**Validation des traductions** :
```bash
make test-i18n    # Vérifie : toutes les clés présentes, pas de doublons, format strings cohérents
```

Voir `src/i18n/README.md` pour le guide complet (format, ajout de langue, format strings `%s`/`%d`, validation).

## Idées non implémentées

- ~~**Filtre browser**~~ — implémenté (session 2026-07-06) : touche `/` dans le browser (GUI et TUI), filtre incrémental insensible à la casse sur les entrées file/favorite/recent. État partagé `::br_type_filter` + `br-filter-match` (`src/common.tcl`). GUI : barre `.br.filter` au-dessus de la status bar (`br-filter-begin`/`br-filter-end`), ESC efface, Entrée/flèches rendent le focus à la liste. TUI : flag local `fmode` dans `tui-browser`, touches imprimables tapent le filtre, barre affiche `/texte_`. Clés i18n `br_key_filter`/`br_help_filter` + `/:filter` dans `br_help_tui`/`br_help_gui` (6 langues). Voir `.claude/CLAUDE.browser.md`.
- **Temps de lecture** : `words/200` affiché dans le dialogue d'aide (1 ligne)
- ~~**Auto-save**~~ — implémenté (voir session 2026-05-21)
- **Renommer depuis l'éditeur** : `Ctrl+Shift+R` sans passer par le browser
- **Recherche dans tous les fichiers** : grep sur le dossier depuis le browser (touche `g` ?)
- **Focus phrase** : estomper tout sauf la phrase courante (plus fin que le focus paragraphe)
- **Export HTML** : conversion headings + marqueurs inline → HTML
- **Mouse support TUI** : `\033[?1000h` pour clic-positionnement
- **Presse-papiers interne** : historique des N derniers copier-coller
- **Statistiques de session** : temps d'écriture, mots ajoutés depuis l'ouverture

- ~~**Correcteur orthographique (spellcheck)**~~ — implémenté (voir session 2026-06-13) :
  troisième outil du dialogue Analyse de structure (`analyse-dialog` / `tui-analyse-dialog`,
  bouton "Spelling" / touche `o`), à la demande uniquement. Pipe persistant
  `|hunspell -a -d $dict` (`spell-pipe-get`/`spell-check-word` dans `src/analysis.tcl`) —
  protocole correct : pour chaque mot envoyé, hunspell répond UNE ligne de résultat
  (`*`/`+`/`-`=correct, `& mot N offset: sugg1,sugg2...`=incorrect avec suggestions,
  `#`=incorrect sans suggestion) PUIS une ligne vide à consommer également (le sample
  ci-dessus ne le faisait pas). `spell-dict-resolve` utilise `cfg_spell_lang` si défini,
  sinon dérive de `cfg_lang` (`spell-dict-for-lang`). Extraction des mots Unicode-aware
  (`[[:alpha:]]+(?:['-][[:alpha:]]+)*`), `cfg_underline_marker` retiré du texte avant scan.
  Un indicateur "Checking spelling..." (`br_spellcheck_checking`) s'affiche pendant le
  calcul (peut prendre plusieurs secondes sur un long document). Dictionnaire introuvable
  → message `br_spellcheck_unavailable` au lieu de planter. Réutilise l'infrastructure
  jump/highlight (`repfound`, `repetitions-highlight-word`, `::tui_rep_jump`) des
  Répétitions.

### Android — à implémenter

- **Stats depuis le browser** : touche `s` dans BrowserScreen pour afficher les stats d'écriture du fichier sélectionné (dialog ou bottom sheet).
- **Filtre browser** : taper des lettres filtre les fichiers en temps réel.
- **Split view tablette** : deux panneaux côte à côte sur tablette (F10 déjà implémenté, split non).
- **i18n** : interface EN + FR (chaînes actuellement toutes en dur en anglais).

## Récemment implémenté (session 2026-09-23)

- **Outil "Longueur des phrases"** (menu d'analyse GUI, `sentence-dialog` dans `src/analysis.tcl`, pas d'équivalent TUI) : classe chaque phrase en courte / moyenne / longue selon deux seuils en mots (`cfg_sentence_short_max` = 7, `cfg_sentence_long_min` = 16, INI `[behaviour]`, réglables dans le dialogue), surligne les trois classes en 3 couleurs de fond dans l'éditeur (tags `sl_short/medium/long`, temporaires, ne suivent pas les éditions) et donne le pourcentage de chaque classe par chapitre + total. Découpage par ligne (`sentence-split-line` : abréviations, initiales, incises de dialogue, points de suspension, guillemets fermants). 6 langues (`br_sentences_*`), tests dans `tests/test-units.tcl`. Miroir web : `writhdeck-web/src/sentences.js` (règles de découpage à garder identiques). Détails : `.claude/CLAUDE.editor.md`.
- **Web : menu d'analyse chooser** (`showAnalyseMenu`) dans le même ordre que le menu Tcl, avec Orthographe (spellcheck natif du navigateur) et Synonymes (thésaurus en ligne, nouvel onglet). Voir `writhdeck-web/CLAUDE.md`.
- Version portée à `v20260923` (`boot.tcl`, `boot-cli.tcl`).

## Récemment implémenté (session 2026-09-14)

- **Clé curseurs/stats configurable (`cfg_cursor_key_mode`, "path"/"name")** : demande explicite de l'utilisateur, portée le même jour aux 3 plateformes (voir `writhdeck-android/CLAUDE.md` "Cursor restore" et `writhdeck-web/CLAUDE.md`). Nouvelle proc `state-key {filepath}` (`src/state.tcl`) — voir section "Persistance" ci-dessus pour le détail complet. Résumé : `cursor-get/put`, `daily-open/update/clear` indexent désormais via `state-key` plutôt qu'un chemin brut ; `daily-cleanup` compare les favoris via `state-key` de chacun (sinon un favori ne serait jamais reconnu sous clé "name", où `::daily_data` est indexé par nom alors que `::favorites_list` reste des chemins) ; `state-file-parse` ne renormalise en chemin absolu que si le mode courant est "path". Réglage exposé dans la boîte de dialogue de config (section Comportement, `tk_optionMenu` à jetons bruts "path"/"name" — pas de libellé traduit comme valeur stockée, contrairement à `cfg_timer_type` qui a ce défaut préexistant, non reproduit ici). `make test-syntax test-i18n test-runtime test-units` -> tout passe (43 tests unitaires, 278 clés i18n × 6 langues). Non testé interactivement (GUI Tk, pas d'affichage disponible dans cette session) — seule la validation syntaxique/runtime/unitaire a pu tourner.

## Récemment implémenté (session 2026-08-23)

- **Répétitions — ouverture centrée sur la ligne courante** : `repetitions-dialog` (GUI, `src/analysis.tcl`) et `tui-repetitions-dialog`/`tui-analyse-dialog` (TUI) déterminent la ligne d'édition en cours (`repetitions-current-line` en GUI via `primary-ed`/`::filename` ; paramètre `curline` propagé depuis `cy` en TUI) et font défiler la liste pour centrer la ligne dont la répétition est la plus proche (ou l'ouverture au niveau habituel si aucune ligne courante n'est connue, ex. appelé depuis le browser sur un fichier non ouvert). GUI : nouveau helper générique `dlg-text-center-line {t line}` (calcule les lignes visibles via `font metrics -linespace`, appelé après le `update`/pack pour une géométrie exacte — un appel trop précoce via `after idle` donnait un centrage faux). TUI : le scroll initial (`_scroll`) est calculé à partir de la ligne sélectionnée la plus proche au lieu de toujours démarrer à 0. Note : Tk `yview` refuse de scroller au-delà de la fin du contenu, donc une liste courte proche de sa fin ne sera pas centrée exactement (comportement normal, pas un bug).

- **TOC épinglé — surlignage du chapitre courant en continu** : `toc-panel-select-near-cursor` (déjà existante) n'était appelée que depuis `toc-panel-refresh`, elle-même appelée uniquement à la fin de `highlight-headings` (donc seulement lors d'une modification de texte). Ajout d'un appel dans `ed-status` (`src/gui.tcl`, appelée à chaque déplacement du curseur — clic, flèches, frappe) guardé par `[info procs toc-panel-select-near-cursor] ne ""` — la sélection dans le panneau suit désormais le curseur même sans modifier le texte.

- **Aide (Ctrl+H) — fermeture par Escape** : ajout de `bind $w.t <Escape>` / `bind $w <Escape>` dans `help-dialog` (GUI, `src/gui.tcl`) en plus des bindings `Ctrl+H`/`q` existants (comportement Ctrl+H inchangé). TUI : `tui-help-dialog` accepte aussi `ESC` (`tui-getch` retourne la chaîne `"ESC"` pour une touche Echap seule) en plus de `q`/`$::cfg_tui_help`.

- **Nouvelle statistique "words hors commentaire"** : section "File info"/"Infos fichier" du dialogue d'aide (GUI et TUI) affiche désormais aussi le nombre de mots en excluant les lignes commençant par `::cfg_comment_marker` (`%` par défaut). Nouveau helper partagé `words-no-comments {content}` (`src/common.tcl`, hors `if {!$::no_gui}`) — volontairement indépendant du réglage `cfg_analysis_ignore_comments` (qui ne s'applique qu'aux outils Analyse : orthographe/répétitions/occurrences), donc toujours actif. Nouvelle clé i18n `help_words_no_comments` (bloc commun, 6 langues).

## Récemment implémenté (session 2026-06-10)

- **Filtre d'extensions du browser** : nouvelle option `browser_filter` dans `[behaviour]` — liste de motifs glob séparés par des espaces (défaut `*.txt *.t2t *.md *.ini`), appliquée par `list-docs` (`src/common.tcl`) via `string match -nocase` sur chaque nom de fichier (vide = tout afficher). Nouvelle option `browser_show_all` (défaut `no`) bypass complètement le filtre. Les deux sont éditables dans l'onglet Misc (entrée `ffilter` + checkbox `fshowall`, première de la boucle de checkboxes booléennes). Favoris/Récents (`build-extra-entries`) ne sont pas filtrés — seul le listing du dossier principal l'est. Traduit dans les 6 langues (`config_browser_filter`, `config_browser_show_all`).

- **Raccourci TOC épinglé (Shift+Ctrl+F11)** : nouvelle clé `key_toc_pinned` dans `[keys]` (défaut `Control-Shift-F11`). Nouvelle proc `toc-panel-toggle` (factorisée depuis la logique d'ouverture/fermeture du panneau `.ed.toc`) bascule le panneau épinglé quel que soit l'état de `cfg_toc_pinned` — alors que F11 (`cfg_key_toc`) bascule entre popup et panneau épinglé selon `cfg_toc_pinned`. Bindé sur `.ed.t`, chaque pane `split-make-pane`, le pane WS2 (`.ed.pw.r.t`) et `.ed.toc.lst` (ferme le panneau). GUI uniquement (absent de `writhdeck-cli.tcl`).

## Récemment implémenté (session 2026-06-04)

- **TOC ancré (panneau droit)** : nouvelle option `toc_pinned = yes` dans `[behaviour]`. F11 bascule ouverture/fermeture du panneau au lieu d'une fenêtre flottante. Le panneau (`.ed.toc`, 180px fixe via `pack propagate 0`) est inséré à droite entre le texte et la scrollbar (`pack .ed.toc -side right -after .ed.sb`). La marge droite de `.ed.t` est réduite à 0 quand le panneau est ouvert (`pack configure .ed.t -padx [list $padx_out 0]` — liste asymétrique Tk 8.5+). La sélection dans le panneau suit le curseur éditeur automatiquement (mis à jour à la fin de `highlight-headings`). Cliquer sur un titre saute à la ligne et rend le focus à l'éditeur sans fermer le panneau. Barre de séparation draggable (5px, curseur `sb_h_double_arrow`) : `<B1-Motion>` recalcule la largeur (`max(80, min(500, start_w - delta_x))`) et applique via `.ed.toc configure -width`. Intégrations : fermeture automatique à l'ouverture du split view (`split-open`) ; recalcul de marge dans `typewriter-toggle` (mode hemingway) et `ini-reload`. Checkbox dans l'onglet Misc du dialogue config. Traduit dans les 6 langues.

## Récemment implémenté (session 2026-05-21)

- **Autosave** : snapshot périodique dans `~/Documents/writhdeck/autosave_ws01.txt` / `autosave_ws02.txt`. Mode overwrite (pas append). Header : dossier/fichier, timestamp, séparateur, contenu courant (modifications non sauvegardées incluses). Config : section `[misc]` dans l'INI (`autosave_enabled`, `autosave_interval` en minutes). Onglet **Misc** ajouté dans le dialogue de config GUI et TUI. GUI : `autosave-start/stop/tick` via `after`. TUI : check temporel au début de la boucle éditeur ; `tui-getch 50ms` quand autosave actif (jamais 1000ms — crée une latence catastrophique à la frappe).

- **Fix JimTcl — `encoding`** : 6e shim dans `src/compat-jim.tcl` — `proc encoding` intercepte `convertfrom`/`convertto` et retourne les bytes bruts (JimTcl est nativement UTF-8). Sans ce shim, taper un caractère accentué quittait avec "invalid command name encoding".

## Récemment implémenté (session 2026-05-20)

- **Compatibilité JimTcl 0.84** (branche `jimtcl`) : `make jimtcl` génère `writhdeck-jim.tcl`. Shim `src/compat-jim.tcl` chargé en premier — corrige 5 incompatibilités sans modifier les sources : (1) `proc chan` wrappant `fconfigure` + strip `-encoding` ; (2) override `string` pour `string is true` (switch sur `tolower`) et `string is integer -strict` (strip flag) ; (3) override `file` pour `file normalize` sur chemins inexistants (fallback manuel) ; (4) override `expr` avec un scanner de profondeur de parenthèses qui transforme `min(a,b)`/`max(a,b)` en `[_min ...]`/`[_max ...]`. **Règle critique** : tout le code interne du shim appelle `__expr_orig`, `__str_jim`, `__file_jim` directement pour éviter la récursion infinie. JimTcl installé à `/opt/jimsh`.

- **Tokens littéraux dans la status bar** : clause `default` ajoutée au `switch` de `status-build` (`src/common.tcl`) — tout token non reconnu dans `status_left/center/right` est affiché littéralement (ex. `|`, `--` comme séparateurs).

- **Fix affichage initial du stopwatch** : en mode `stopwatch`, la valeur initiale dans la status bar est maintenant `0` au lieu de `cfg_timer_duration * 60`. Corrigé en 3 sites : `src/gui.tcl`, `src/tui.tcl` (draw loop), `src/tui.tcl` (fast path timer).

## Récemment implémenté (session précédente)

- **Couleurs TUI ANSI 16/256** : nouvelle section `[tui_colors]` dans l'INI. `tui_colors = yes` active les couleurs. `tui_256colors = yes` bascule en mode 256 couleurs (`\033[38;5;Nm]` / `\033[48;5;Nm]`), qui distingue toujours `bright_*` de la couleur de base et accepte les valeurs numériques 0–255 (ex. `tui_col_heading = 214`). Proc centrale `tui-ansi-color {name is_bg}` dans `src/tui.tcl`. `tui-attr heading/dim-text/sel` et `tui-bar` utilisent les couleurs quand activées. `tui-inline-esc` inclut la couleur markup et `sel_bg`. La barre de statut utilise `tui_col_bar_fg`/`bar_bg` au lieu du reverse video. Sélection texte : `tui_col_sel_bg` (vide = reverse vidéo). Palette warm 256 suggérée : heading=214 comment=136 markup=172 bar_fg=220 bar_bg=94 sel_bg=52. Activation par édition manuelle du INI + redémarrage (le TUI n'a pas de touche `z` pour recharger).

- **Fix TUI : sélection effacée pendant le timer** : quand le timer est actif, `tui-getch` retourne `""` toutes les 50ms (timeout de poll). La clé vide tombait dans le bloc `default` du `switch` sans jamais mettre `clear_sel 0`, effaçant la sélection (Shift+flèches, Ctrl+K) à chaque tick. Fix : `elseif {$key eq ""} { set clear_sel 0 }` dans le bloc `default`.

- **Parser INI : commentaires inline** : `regsub {\s+#.*$}` appliqué après `string trim $val` (trim d'abord, puis strip). Un `#` précédé d'espace = commentaire. Un `#` en début de valeur (comme `#1a1a1a`) n'est pas affecté. Exemple : `tui_colors = yes   # activate colors`.

- **INI save : booléens en yes/no** : 17 paramètres booléens utilisent `[expr {$::cfg_xxx ? "yes" : "no"}]` dans `ini-save`. Loaders `line_numbers` et `cursor_restore` mis à jour vers `string is true $v` (auparavant assignation directe). Toutes les formes restent acceptées en entrée : `yes`/`no`/`1`/`0`/`true`/`false`/`on`/`off`.

- **INI : commentaires `%` et titres TOC** : `%` accepté comme caractère de commentaire en plus de `#` (ligne entière et inline). `ini-save` utilise désormais `%` pour tous les commentaires et `= titre =` (heading WrithDeck) pour les titres de section — ces lignes sont silencieusement ignorées par le parser (ne matchent ni `^\[(\w+)\]$` ni `^(\w+)\s*=`) mais apparaissent dans le TOC F11 quand le fichier INI est ouvert dans l'éditeur. Sections générées : `WrithDeck configuration`, `editor`, `behaviour`, `timer` (sous-titre), `tui_colors`, `keys`, `profiles`, `schemes`, plus un heading par profil/scheme nommé. Regex inline : `{\s+[#%].*$}` appliqué après `string trim` (trim d'abord pour ne pas supprimer les valeurs hex `#rrggbb`).

- **Fix GUI : Ctrl+C copie** : `bind $w <c>` dans `bind-cmd-mode` interceptait Ctrl+C — en Tk, un binding sans modificateur spécifié capture tous les états de modificateurs, et le widget-level surpasse le class-level (`<<Copy>>`). Fix : bindings explicites `<$::cfg_key_copy>` et `<$::cfg_key_cut>` ajoutés dans la section principale (`.ed.t`) et dans `bind-cmd-mode` (pour les panneaux split/WS2). `tk_textCopy %W` / `tk_textCut %W` sont les appels corrects.

## Implémenté

- **Second espace de travail (F10)** : `workspace-toggle` (GUI) et `tui-ws-run` (TUI). F10 bascule entre WS1 et WS2 dans l'éditeur. L'état de chaque workspace (filename, scratchpad, dirty, content, cursor, file_mtime) est sauvegardé dans `::ws1_*` / `::ws2_*`. WS2 démarre comme scratchpad vide (`::ws2_scratchpad 1`). `::ws_dual_mode` passe à 1 dès que workspace-toggle est appelé → les indicateurs `[1]`/`[2]` apparaissent dans la status bar (token `workspace`) et dans le titre. `show-editor` ne reset `::ws_n` que si `.br` est mappé (`winfo ismapped .br`). `close-editor` sauvegarde l'état de WS2 si actif, mais **ne remet plus `ws_n=1`** : `ws_n` est préservé pour permettre à `quit-app` (depuis le browser) de savoir quel workspace est inactif. `ws-check-inactive-dirty` vérifie si l'espace inactif a des modifications non sauvegardées et propose de sauvegarder ; appelée dans `quit-app` après le check du workspace actif. Watch-file : `::file_mtime_known` est sauvegardé/restauré par workspace pour éviter les faux positifs "modifié par processus externe". En split (F3), F10 ouvre WS2 dans le panneau droit (widget `text` indépendant, pas peer) via `split-ws2-open`. Ctrl+S dans le panneau droit → `split-ws2-save`. Ctrl+O dans le panneau droit → `open-file-dialog` détecte `::split_ws2_mode && focus eq .ed.pw.r.t` et appelle `split-ws2-load-file`. F3 (fermeture split) sauvegarde l'état WS2 via `split-ws2-save-state` avant de détruire les panneaux. TUI : `tui-editor` accepte `{init_state {}}` pour restaurer un workspace ; F10 retourne `"__ws_toggle__"` ; `tui-ws-run` boucle sur les toggles en échangeant `::tui_ws_bg`. Après chaque toggle, `tui-ws-run` synchonise les globals `::ws1_*`/`::ws2_*` depuis le dict sauvegardé (`saved = ::tui_ws_save`, le workspace qu'on vient de quitter) — nécessaire car le split TUI lit ces globals. **F3 en TUI** : si `::ws_dual_mode==1`, ouvre directement volet gauche = WS courant / volet droit = autre WS (idem GUI) ; sinon, split même-fichier. Panneau droit indépendant via mécanisme `_fswap` (valeur `1`= même-fichier, `2`= WS2) qui échange `cy/cx/vrows/ish_cache/isd_cache/scroll_y/layout_cache/tw ↔ split_r_*` avant le traitement des touches.

- **Stats TUI corrigées** : `daily-update` appelé avant `tui-stats-dialog` (ESC+s éditeur) et lors de Ctrl+S TUI → les mots écrits sans sauvegarde sont visibles dans les stats. `tui-compute-wc` forcé si `$wc_dirty`.
- **Stats GUI corrigées** : `daily-update` appelé avant `file-stats-dialog` (ESC+s éditeur GUI) ; `file-stats-dialog` trie désormais les dates décroissantes.
- **Touche mode commande configurable** : `key_cmd_mode = Escape` dans `[keys]` du INI. Variables : `::cfg_key_cmd_mode`, `::cfg_tui_cmd_mode`, `::cfg_lbl_cmd_mode`. `tk-key-to-tui` et `key-label` gèrent `"escape"` → `"ESC"`. GUI : `bind .ed.t <$::cfg_key_cmd_mode>` ; TUI : `$key eq $::cfg_tui_cmd_mode`. Message modal utilise `$::cfg_lbl_cmd_mode`.
- **Vraies tabulations** : Tab insère `\t` au lieu de 4 espaces (GUI et TUI)
- **Reload retourne au browser** : `br-reload` (touche `z`) relance sans arguments, revenant toujours au browser
- **Alias `--cli`** : `--cli` est un alias de `--tui` pour le mode terminal
- **Makefile robuste** : Détecte les changements des sources et régénère même si les fichiers existent
- **Correction `get-word-occurrences`** : retourne des paires `{mot count}`, ouvre avec `-encoding utf-8`. Itération : `foreach pair $word_data { lassign $pair word count }`
- **No-flicker TUI** : `tui-config-dialog`, `tui-help-dialog`, `tui-word-occurrences` — clear unique avant boucle, `\033[H` dans la boucle
- **`tui-getch` bloquant** : sans timer, lecture bloquante au lieu de spin → curseur stable
- **`tui-stats-dialog`** : proc extraite du browser, réutilisée par modal ESC+s
- **`tui-info-dialog`** : overlay persistant pour browser `i` et message "no words"
- **`tui-word-occurrences` scroll fix** : `max(0, total - usable)` évite les indices négatifs
- **Backup timestamp** : inclut les secondes (`%Hh%Mm%S`), message affiche le dossier de sauvegarde
- **GUI config grab fix** : `grab $w` déplacé après `update` et création des widgets

## Application Android (`../writhdeck-android/`)

Dépôt séparé. **Pure Kotlin + Jetpack Compose — pas de Tcl/JNI.** Build : `./gradlew assembleDebug`. Référence complète dans `../writhdeck-android/CLAUDE.md`.

### Fonctionnalités implémentées

- Browser, éditeur, TOC async (Dispatchers.Default), mode commande modal (ESC)
- 8 color schemes ; sélecteur graphique + éditeur couleur (`SchemeConfigScreen`) ; schemes custom persistés dans l'INI ; tous les 8 schemes builtin écrits dans l'INI par `IniParser.write()`
- Autosave périodique (`autosave_ws0N.txt`), coroutine Kotlin
- Restauration de curseur au ré-ouverture (linecol ↔ offset) + survie à la rotation (`liveCursor` plain var)
- Second espace de travail (F10 / `toggleWorkspace`) avec `WsSnapshot`
- Scratchpad permanent en tête de browser (touche `t`)
- Settings screen (`SettingsScreen`) : scheme (dropdown), police, marges (max 200dp, champ éditable), objectif, autosave, timer, **barre de status** (tokens left/center/right)
- Dark mode toggle (auto/yes/no), config reload après sauvegarde INI
- Fichiers externes (intent), lecture seule (`fileWritable`), backup
- **Éditeur natif** : `AndroidView { EditText }` — rendu virtualisé, performances constantes sur 500K+ chars
- **Coloration syntaxique** : spans Android (`SyntaxHeadingSpan`/`SyntaxCommentSpan`) appliqués async avec debounce 300ms
- **Recherche Ctrl+F** : focus automatique sur la barre via `FocusRequester`; spans de résultats (`SearchBgSpan`/`SearchCurrentBgSpan`)
- **Raccourcis** : Ctrl+S save, Ctrl+Q quit, Ctrl+Z undo (natif), gérés via `keyHandlerRef`
- **Barre de status configurable** : tokens `ws filename dirty words goal timer` + texte littéral

### Performances (gros fichiers)

- **Éditeur natif** : `AndroidView { EditText }` utilise `DynamicLayout` — ne mesure que les lignes visibles. Pas de limite pratique sur la taille du document.
- **Word count débounced** : `wordCountJob` coroutine, `delay(1000)` + `Dispatchers.Default`. `updateContent()` ne bloque plus le thread principal.
- **Syntax highlighting débounced** : `LaunchedEffect` avec `delay(300)` + `withContext(Dispatchers.Default)`, appliqué via `setSpan()` (ne déclenche pas le TextWatcher).

### Patterns critiques

**`AndroidView` factory vs update** — `factory {}` s'exécute une seule fois, capture des refs stables (arrays). `update {}` s'exécute à chaque recomposition et met à jour `keyHandlerRef[0]` avec un nouveau lambda fermant sur l'état Compose courant.

**`ignoreTextChange[0]`** — mettre à `true` avant tout `editText.setText(...)` programmatique, remettre à `false` après. Empêche la boucle TextWatcher → ViewModel → update → setText.

**Détection changement de fichier** — `editText.tag = "${currentFile?.path}:${wsActive}"`. Dans `update {}`, comparer avec la clé courante ; ne faire `setText` que si différent.

**Cursor save** — `doBack()` et `DisposableEffect.onDispose` lisent `editorRef.value?.selectionStart` directement. Fonctionne quel que soit le mode de navigation.

**`patchKeys` vs `patchProfileKey`** — `patchKeys` patche globalement (convient pour `android_dark_mode`). `patchProfileKey(text, profile, key, value)` patche uniquement dans `= profile: X =` (convient pour `scheme`, `font_size`, etc.).

**IME dans BrowserScreen** — `imeAllowed` flag : masquer le clavier automatiquement si le focus revient sans que l'utilisateur l'ait demandé (`.onFocusChanged { if (isFocused && !imeAllowed) hide() }`).

**`windowSoftInputMode="adjustResize"`** dans le manifest — le window se redimensionne. Ne pas ajouter `imePadding()` sur le Box éditeur (double padding).

**Ne jamais utiliser `storagePermissionGranted` pour bypasser `File.canWrite()`** — les répertoires privés d'autres apps (Termux, etc.) ne sont pas accessibles même avec la permission stockage.

## Déjà implémenté (à ne pas re-suggérer)

- **Typewriter scrolling** : `typewriter-center`, `typewriter-tick`, mode Hemingway (`Ctrl+T`)
- **Dialogue config profils** : Accès complet aux paramètres de police par profil (famille, taille, marges), sélection du profil par défaut, sélection du scheme de couleurs, preview en temps réel
