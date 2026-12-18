"""Rapport HTML autonome et CSV."""
import csv
import html

from .ia import nom_ia

CSS = """
:root{--fond:#fcfcfb;--encre:#0b0b0b;--encre2:#52514e;--trait:#e1e0d9;
--haut:#2a78d6;--bas:#e34948;--neutre:#f0efec}
@media(prefers-color-scheme:dark){:root{--fond:#1a1a19;--encre:#fff;
--encre2:#c3c2b7;--trait:#3a3a38;--haut:#3987e5;--bas:#e66767;--neutre:#383835}}
body{margin:0;background:var(--fond);color:var(--encre);font:15px/1.5 system-ui,sans-serif}
main{max-width:1200px;margin:0 auto;padding:24px 16px}
h1{font-size:26px;margin:0 0 4px}h2{font-size:19px;margin:40px 0 4px}
p{color:var(--encre2);margin:4px 0 12px;max-width:80ch}
.cadre{overflow-x:auto}table{border-collapse:collapse;font-size:14px}
th,td{padding:5px 10px;border-bottom:1px solid var(--trait);text-align:left;white-space:nowrap}
th{color:var(--encre2);font-weight:600}
td.n,th.n{text-align:right;font-variant-numeric:tabular-nums}
.b{display:inline-block;position:relative;width:140px;height:10px;background:var(--neutre);
vertical-align:middle}.b i{position:absolute;top:0;height:10px;border-radius:2px}
.b u{position:absolute;left:50%;top:-2px;height:14px;width:1px;background:var(--encre2)}
.matrice td{text-align:center}
"""


def pct(x, signe=False):
    if x is None:
        return "–"
    return f"{x * 100:{'+' if signe else ''}.1f} %".replace(".", ",")


def nb(x, n=1):
    return "–" if x is None else f"{x:.{n}f}".replace(".", ",")


def barre50(x):
    """Barre divergente autour de 50 %."""
    if x is None:
        return ""
    g, l = (50, (x - .5) * 100) if x >= .5 else (x * 100, (.5 - x) * 100)
    c = "haut" if x >= .5 else "bas"
    return (f'<span class="b" title="{pct(x)}"><i style="left:{g:.1f}%;width:{l:.1f}%;'
            f'background:var(--{c})"></i><u></u></span>')


def barre(x):
    return (f'<span class="b" title="{pct(x)}"><i style="left:0;width:{x * 100:.1f}%;'
            f'background:var(--haut)"></i></span>')


def table(colonnes, lignes):
    """colonnes : [(titre, fonction ligne -> html, classe)]"""
    h = "".join(f'<th class="{c}">{t}</th>' for t, _, c in colonnes)
    corps = "".join("<tr>" + "".join(f'<td class="{c}">{f(l)}</td>' for _, f, c in colonnes)
                    + "</tr>" for l in lignes)
    return f'<div class="cadre"><table><tr>{h}</tr>{corps}</table></div>'


def txt(titre, k):
    return titre, lambda l: html.escape(str(l[k])), ""


def p(titre, k, signe=False):
    return titre, lambda l: pct(l[k], signe), "n"


def n(titre, k, d=1):
    return titre, lambda l: nb(l[k], d), "n"


def ecrire_csv(chemin, lignes):
    with open(chemin, "w", encoding="utf-8-sig", newline="") as f:
        if lignes:
            w = csv.DictWriter(f, list(lignes[0]), delimiter=";")
            w.writeheader()
            w.writerows(lignes)


def _matrice(d, m):
    noms = list(d.personnages)
    lignes = []
    for a in noms:
        cases = ""
        for b in noms:
            x = m.get((a, b))
            if x is None:
                cases += "<td>·</td>"
                continue
            c = "haut" if x >= .5 else "bas"
            bulle = f"{d.personnages[a]['nom']} contre {d.personnages[b]['nom']} : {pct(x)}"
            cases += (f'<td title="{bulle}" style="background:color-mix(in srgb,var(--{c}) '
                      f'{abs(x - .5) * 110:.0f}%,var(--neutre))">{x * 100:.0f}</td>')
        lignes.append(f"<tr><th>{d.personnages[a]['nom']}</th>{cases}</tr>")
    entete = "".join(f"<th>{d.personnages[b]['nom']}</th>" for b in noms)
    return (f'<div class="cadre"><table class="matrice"><tr><th></th>{entete}</tr>'
            f'{"".join(lignes)}</table></div>')


def _matrice_ia(paires, noms):
    m = {(x["ia"], x["adversaire"]): x["victoires"] for x in paires}
    lignes = []
    for a in noms:
        cases = ""
        for b in noms:
            x = m.get((a, b))
            if x is None:
                cases += "<td>·</td>"
                continue
            c = "haut" if x >= .5 else "bas"
            cases += (f'<td title="{a} contre {b} : {pct(x)}" style="background:color-mix(in srgb,'
                      f'var(--{c}) {abs(x - .5) * 110:.0f}%,var(--neutre))">{x * 100:.0f}</td>')
        lignes.append(f"<tr><th>{a}</th>{cases}</tr>")
    entete = "".join(f"<th>{b}</th>" for b in noms)
    return (f'<div class="cadre"><table class="matrice"><tr><th></th>{entete}</tr>'
            f'{"".join(lignes)}</table></div>')


def _par_ia(lignes):
    """Personnages en lignes, IA de leur camp en colonnes."""
    m = {(x["personnage"], x["ia"]): x for x in lignes}
    ias = list(dict.fromkeys(x["ia"] for x in lignes))
    corps = ""
    for nom in dict.fromkeys(x["personnage"] for x in lignes):
        cases = ""
        for ia in ias:
            x = m.get((nom, ia))
            if x is None:
                cases += "<td>·</td>"
                continue
            v = x["victoires"]
            bulle = f"{nom}, {ia} : {pct(v)} ± {pct(x['marge'])}, {x['combats']} combats"
            cases += (f'<td title="{bulle}" style="background:color-mix(in srgb,'
                      f'var(--{"haut" if v >= .5 else "bas"}) {abs(v - .5) * 110:.0f}%,'
                      f'var(--neutre))">{v * 100:.0f}</td>')
        corps += f"<tr><th>{nom}</th>{cases}</tr>"
    entete = "".join(f"<th>{ia}</th>" for ia in ias)
    return (f'<div class="cadre"><table class="matrice"><tr><th></th>{entete}</tr>'
            f"{corps}</table></div>")


def ecrire_html(chemin, d, t, infos, ref="glouton"):
    ia = f"IA {nom_ia(ref)}"
    tirage = ("" if isinstance(ref, str) else
              " L'IA de l'adversaire est tirée au hasard à chaque combat parmi les IA de référence.")
    vict = [p("Victoires", "victoires"), ("", lambda l: barre50(l["victoires"]), ""),
            p("± 95 %", "marge"), n("Combats", "combats", 0)]
    s = []

    def section(titre, note, contenu):
        s.append(f"<h2>{titre}</h2><p>{note}</p>{contenu}")

    section("Durée, premier joueur, blocages",
            "« Bloqué » : arrêt de sécurité du simulateur, pas une règle du jeu. « Premier gagne » : "
            "l'équipe la plus rapide commence, donc le taux mêle vitesse et initiative. « Premier "
            "(miroir) » : même équipe des deux côtés, donc l'avantage pur de commencer.",
            table([txt("Format", "format"), n("Combats", "combats", 0),
                   n("Tours (médiane)", "mediane", 0), n("10 %", "p10", 0), n("90 %", "p90", 0),
                   n("Max", "max", 0), n("Bloqués", "bloques", 0), n("Nuls", "nuls", 0),
                   p("Premier gagne", "premier"), p("Premier (miroir)", "premier_miroir"),
                   p("± 95 %", "marge_miroir"), n("Remplacements / combat", "remplacements")],
                  t["durees"]))
    if t.get("initiative"):
        section("Avantage de l'équipe qui commence",
                "Premier imposé, une fois chaque camp : l'avantage pur de l'initiative, sans l'effet "
                "de la Vitesse. 50 % = aucun avantage. Miroir : mêmes personnages des deux côtés ; "
                "divers : deux équipes différentes. Les placements « hors-regle » ne respectent pas "
                "la règle validée et servent de comparaison.",
                table([txt("IA", "ia"), txt("Placement", "placement"), p("Premier", "premier"),
                       ("", lambda l: barre50(l["premier"]), ""), p("± 95 %", "marge"),
                       p("Miroir", "premier_miroir"), p("± 95 %", "marge_miroir"),
                       p("Divers", "premier_divers"), p("± 95 %", "marge_divers"),
                       n("Tours (médiane)", "tours_medians"), n("Bloqués", "bloques", 0)],
                      t["initiative"]))
    for cle, titre, note in (
            ("tournoi_ia", "Tournoi des IA",
             "Chaque IA contre toutes les autres, équipes au hasard, rejouées en échangeant les IA."),
            ("tournoi_placements", "Tournoi des placements",
             "Même IA des deux côtés, seul le placement change.")):
        if t.get(cle):
            nom = "ia" if cle == "tournoi_ia" else "placement"
            section(titre, note, table(
                ([txt("IA", "ia")] if nom == "placement" else [])
                + [txt("IA" if nom == "ia" else "Placement", nom)] + vict
                + [txt("Pire adversaire", "pire_adversaire"),
                   p("Contre lui", "victoires_contre_lui"),
                   n("Tours (médiane)", "tours_medians"), n("Bloqués", "bloques", 0)], t[cle]))
    if t.get("tournoi_ia_paires"):
        section("IA : qui bat qui", "% de victoires de la ligne contre la colonne.",
                _matrice_ia(t["tournoi_ia_paires"], [x["ia"] for x in t["tournoi_ia"]]))
    section("Attaques à ajuster",
            "Alertes automatiques (seuils dans reglages.json). Ce sont des pistes : une attaque "
            f"« rare » peut seulement être mal comprise par l'{ia}, surtout les attaques de "
            "soutien et les combos à deux.",
            table([txt("Personnage", "personnage"), txt("Attaque", "attaque"),
                   txt("Alerte", "alerte"), txt("Détail", "detail")], t["a_ajuster"]))
    section("4 contre 4 : personnages",
            "Victoires des équipes qui alignent le personnage au départ, contre des équipes qui ne "
            "l'alignent pas (il reste disponible sur leur banc).",
            table([txt("Personnage", "personnage")] + vict + [p("Part des dégâts", "part_degats")],
                  t["personnages"]))
    if t.get("personnages_bis"):
        section("4 contre 4 : personnages, IA bis",
                "Mêmes équipes, jouées des deux côtés par l'IA bis (reglages.json).",
                table([txt("Personnage", "personnage")] + vict
                      + [p("Part des dégâts", "part_degats")], t["personnages_bis"]))
    for cle, titre in (("personnages_par_ia", "4 contre 4"), ("personnages_par_ia_duels", "Duels")):
        if t.get(cle):
            section(f"{titre} : personnages selon l'IA de leur camp",
                    "% de victoires quand le camp du personnage a tiré cette IA ; l'adversaire "
                    "tire la sienne à part. Peu de combats par case : la marge est dans la bulle.",
                    _par_ia(t[cle]))
    if t.get("esquive"):
        section("4 contre 4 : esquive naturelle",
                "Chance de faire rater une attaque à cible unique, selon la Vitesse. Le taux réel est "
                "plus bas que le taux théorique quand le personnage est figé ou en Forme de pierre. "
                "« Tous coups » compte aussi les lignes et les zones, impossibles à esquiver.",
                table([txt("Personnage", "personnage"), n("Vitesse", "vitesse", 0),
                       p("Théorique", "theorique"), p("Réel", "taux"),
                       n("Coups esquivables", "coups_esquivables", 0), n("Esquives", "esquives", 0),
                       n("Coups inesquivables", "coups_inesquivables", 0),
                       p("Tous coups", "taux_tous_coups")], t["esquive"]))
        section("4 contre 4 : attaques esquivées",
                "Classement de toutes les attaques à dégâts. Une magie entièrement esquivée est "
                "remboursée.",
                table([txt("Personnage", "personnage"), txt("Attaque", "attaque"),
                       txt("Esquivable", "esquivable"), n("Usages", "usages", 0),
                       n("Esquives", "esquives", 0), p("Taux", "taux"),
                       n("Énergie remboursée", "energie_remboursee", 0)], t["esquive_attaques"]))
    section("4 contre 4 : duos", "Face à des équipes qui n'ont pas ce duo complet.",
            table([txt("Duo", "duo")] + vict, t["duos"]))
    comps = t["compositions"]
    section("4 contre 4 : compositions", "Les 10 meilleures et les 10 moins bonnes sur "
            f"{len(comps)} (toutes dans compositions.csv).",
            table([txt("Composition", "composition")] + vict, comps[:10] + comps[-10:]))
    for nom, cle in (("4 contre 4 : attaques", "attaques"), ("Duels : attaques", "attaques_duels")):
        section(nom, "Part : parmi les attaques du personnage. Dégâts : ennemis seulement, effets de "
                "case et renvois compris ; énergie nette des remboursements. L'écart de victoires "
                "(équipe ayant utilisé l'attaque ou non) est une corrélation : une attaque de combat "
                "long ou de personnage survivant y est biaisée.",
                table([txt("Personnage", "personnage"), txt("Attaque", "attaque"),
                       n("Coût", "cout", 0), n("Usages", "usages", 0), p("Part", "part"),
                       ("", lambda l: barre(l["part"]), ""), n("Dégâts / usage", "degats_usage"),
                       n("Dégâts / énergie", "degats_energie"), n("KO / usage", "ko_usage", 2),
                       n("Alliés / usage", "allies_usage"), p("Écart victoires", "ecart", True),
                       txt("Divers", "divers")], t[cle]))
    section("Duels 3 × 5", f"{ia} des deux côtés, avec objets.",
            table([txt("Personnage", "personnage"), p("Victoires", "victoires"),
                   ("", lambda l: barre50(l["victoires"]), ""), n("Combats", "combats", 0),
                   n("Tours (médiane)", "tours_medians")], t["duels"]))
    section("Duels : qui bat qui", "% de victoires de la ligne contre la colonne. Bleu : favori ; "
            "rouge : défavori.", _matrice(d, t["matrice"]))
    cols = [txt("Profil", "profil")] + vict + [n("Tours (médiane)", "tours_medians"),
                                               n("Bloqués", "bloques", 0)]
    section(f"Profils contre l'{ia}, 4 contre 4", "Équipes tirées au hasard." + tirage,
            table(cols, t["profils"]))
    section(f"Profils contre l'{ia}, duels", "Toutes les paires de personnages. Sans banc, "
            "« ne-change-jamais » et « change-trop » équivalent à la gloutonne. Les profils "
            "scriptés partent tous de la gloutonne." + tirage,
            table(cols, t["profils_duels"]))
    section("Spammer une seule attaque (duels)", f"Écart avec l'{ia} jouant le même personnage "
            "contre les mêmes adversaires. Faute d'énergie, le spammeur se rabat sur ses classiques. "
            f"Un écart positif signale une attaque trop forte, ou une {ia} qui joue mal." + tirage,
            table([txt("Personnage", "personnage"), txt("Attaque", "attaque"),
                   p("Écart", "ecart", True), p("Victoires", "victoires"), p("± 95 %", "marge"),
                   p("Référence", "reference"), n("Combats", "combats", 0)], t["spam"]))
    page = (f'<!DOCTYPE html><html lang="fr"><meta charset="utf-8"><meta name="viewport" '
            f'content="width=device-width"><title>Simulateur de combat</title><style>{CSS}</style>'
            f"<main><h1>Simulateur de combat : rapport</h1><p>{html.escape(infos)}</p>"
            + "".join(s) + "</main></html>")
    with open(chemin, "w", encoding="utf8", newline="\n") as f:
        f.write(page)
