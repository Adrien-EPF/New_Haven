# New Haven : règles du dépôt

## Contexte

New Haven est un RPG narratif en développement, fait avec **Godot**. Le dépôt GitHub `Adrien-EPF/New_Haven` est **PUBLIC**.

Ce qu'on publie : **le code et l'histoire**. Ce qu'on garde en local : **le travail graphique** (sprites, illustrations, sources, essais). Le local n'a pas de sauvegarde en dehors de git, et l'auteur a accepté ce risque.

## Arborescence

```
New_Haven/
├─ README.md            ✅ présentation + avertissement spoilers
├─ CLAUDE.md            ✅ ce fichier
├─ .gitignore           ✅
├─ histoire/            ✅ publié (⚠️ spoilers, cf. histoire/README.md)
│  ├─ bible-univers.md, personnages.md, rpg.md
│  ├─ cartes/           ✅ atlas-monde-new-haven.png, carte-regions.png
│  ├─ systeme-combat/   ✅ systeme-combat.md, profils-equipe.md
│  └─ twine/chapitre-N/ ✅ .twee (source), .html (export), doc .md
├─ suivi/               ✅ sprites-personnages.xlsx
├─ conception/          ❌ IGNORÉ : local uniquement
│  ├─ personnages/<nom>/   sprites en cours, Sources/, Essai_raté/
│  ├─ uniformes/, references/
│  ├─ archives-docx/       .docx d'origine (contiennent des sprites intégrés)
│  └─ prompts-retro-diffusion.md, croquis, aperçus
├─ outils/              ✅ outils de développement
│  └─ simulateur-combat/  ✅ Python ; resultats/ ❌ IGNORÉ (rapports générés)
└─ jeu/                 ✅ projet Godot (code, scènes, scripts) ; règles de travail dans jeu/CLAUDE.md
   ├─ donnees/combat/   ✅ stats, attaques, effets en JSON (simulateur et Godot)
   └─ assets/           ❌ IGNORÉ : sprites utilisés par le jeu
```

## Règles

1. **Aucun sprite, portrait ou illustration de personnage ne doit être commité.** Ils vivent dans `conception/` (travail) ou `jeu/assets/` (version finale utilisée par Godot), deux dossiers ignorés. Les seules images publiques sont les cartes du monde de `histoire/cartes/`.
2. **Les prompts Retro Diffusion restent privés** : ce sont la recette du style graphique.
3. **L'histoire s'écrit en Markdown** (`histoire/*.md`). Les `.docx` de `conception/archives-docx/` sont des archives : ne pas les reconvertir ni les commiter, car ils contiennent des sprites intégrés. Ne jamais insérer d'image de personnage dans un `.md`.
4. **Nommage** : en français, minuscules, mots séparés par des tirets, **sans accents ni espaces** (`les-jumeaux`, `chapitre-1`). Exception tolérée : les sous-dossiers existants dans `conception/`, qui n'est pas versionné. Autre exception : les fichiers Godot, en `snake_case` (voir `jeu/CLAUDE.md`).
5. **Aperçus générés** (comparaisons avant/après, GIF de test) : à créer dans le dossier temporaire de la session ou dans `conception/`, jamais à la racine ni dans un dossier versionné.
6. **Avant chaque commit** : lancer `git status` et vérifier qu'aucun `.png/.gif/.jpg/.docx` hors `histoire/cartes/` n'est indexé. Un fichier poussé sur un dépôt public est public pour toujours.
7. Tout nouveau chapitre Twine va dans `histoire/twine/chapitre-N/`. Tout ce qui contient le scénario est un spoiler et reste derrière l'avertissement de `histoire/README.md`.
