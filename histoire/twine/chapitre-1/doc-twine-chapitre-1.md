## Doc Twine : Document pour Claude

Glossaire :   
Choix dialogue -- Pendant un dialogue le joueur aura de temps en temps 3 options de dialogue, elles peuvent apparaitre plusieurs fois par dialogue. Selon le nombre on nommera CD 1, CD 2, CD 3 etc. pour 1, 2 et 3 choix par exemple. Si ce n’est pas précisé chaque dialogue aura une option négative, neutre et positive. (-1, 0 et +1)  
Choix important : Certains dialogues/actions auront un plus gros impact, on écrira Imp (+/- X). Ici les choix neutres n’existe pas sauf si précision.  
Quêtes secondaires : Certains PNJs vont proposer des quêtes secondaires, elles resteront disponibles jusqu’au chapitre 9. On les écrira QS (+ X, $Y) pour la réputation auprès de la communauté et l’argent rapporté.  
Choix simples : Certains choix sont juste la pour que le joueur puisse récupérer des informations, il n’ont pas d’impact sur la relation.

Chapitre 1 : Maewa découvre les principes du jeu. Elle explore le bidonville de Deepwell (commerces, habitants, interactions avec le Dr Marrow) et s’entraîne secrètement dans sa chambre (premiers tutoriels). Elle annonce à sa mère qu’elle va s’inscrire au colisée, à Old Park, dans la capitale. Sur le chemin, elle rencontre Kaïo : le joueur découvre ici les différents dialogues qui ont un impact sur les relations. Maewa observe le premier combat de Kaïo, puis fait le sien un peu plus tard. Après le combat, elle fait un discours (impact sur l’opinion publique).

Twine :

=== Début du Jeu ===

Cinématique de départ, la caméra montre Deepwell, ses chevalements et ses terrils gris, le bidonville, jusqu’à la maison de Maewa.

=== Entrainement de Maewa ===

Maewa s’entraine avec des mannequins (tutoriel). Le joueur découvre le système de combat.

=== Dialogue Mère : Réveil ===

Maewa discute avec sa mère (CD 2, Mère). Le joueur découvre le principe de choix de dialogue.

=== Exploration du Bidonville ===  
Maewa explore le bidonville, les commerces, elle peut parler aux PNJs, au docteur Marrow, et a la prophétesse Manéva. Quelques PNJs propose des quêtes secondaires. QS 1 (+1, Y$) et QS 2 (+1, Y$).

=== Dialogue Mère : Annonce ===

Maewa annonce à sa mère qu’elle va partir pour le Colisée. (CD 3, Mère).

=== Chemin du colisée ===

Maewa prend le train pour Highcrown (◆ wagon gris des porteurs de permis) et débloque l’accès à la ville. La plupart des accès lui sont refusé car elle est Ahuvéa. Le joueur est naturellement guidé vers le Colisée. Devant le Colisée Kaïo attendra.

=== Dialogue avec Kaïo ===

Dialogue amical, Kaïo est très curieux, la première personne gentille avec Maewa dans la ville. (CD 2, Kaïo).

=== Arrivée au colisée ===

Maewa est accueillie par le speaker qui lui explique comment se tenir pour être aimée du public, et lui fait porter sa tenue traditionnelle ahuvéa, qu’il présente comme le costume d’une « sauvage ». Très vexant.  
  
=== Cinématique Combat Kaïo ===  
Maewa observe le combat de Kaïo, il est très élégant et facile dans tout ce qu’il fait.

=== Premier combat de Maewa ===

Premier combat de Maewa, elle a 2 alliés : combat en équipes, 3 contre 3 (découverte du format).  
  
=== Discours de victoire ===

Le speaker du colisée interroge Maewa devant le public (CD 2 Opinion Publique).  
  
=== Fin chapitre ===

# Dialogues Chapitre 1

*Dialogues importants, à écrire. Format : NOM : réplique. Pour un choix, CHOIX puis une ligne par option avec son effet.*

=== Dialogue Mère : Réveil ===

*CD 2, Mère. Premier choix de dialogue du jeu (tutoriel).*

*[Maison de Maewa, au petit matin. Hiréa revient du puits avec un seau.]*

**HIRÉA :** Maewa ? Je suis rentrée. Je t’ai ramené de quoi faire un gâteau.

**MAEWA :** Maman ! Je t’avais dit de pas te ruiner pour ça, tu… Merci Maman.

**HIRÉA :** Bien sûr. Bon anniversaire, ma fille. Dix-huit ans c’est pas rien !

*[TUTO : premier choix de dialogue. Expliquer les trois options.]*

CHOIX 1 :

- « Je suis contente d’être avec toi pour le fêter » (+1 Mère)

**HIRÉA :** Moi aussi.

- « C’est un anniversaire comme un autre (gênée) » (neutre)

**HIRÉA :** Je sais que tu n’aimes pas l’attention mais quand même Maewa.

- « N’en fais pas trop » (−1 Mère)

**HIRÉA :** Excuse-moi.

**HIRÉA :** (Elle tousse, puis défait le cordon qu’elle porte au cou.) Le pendentif de ma mère, et de sa mère avant elle. Un éclat de pierre épuisée. Il ne brille plus, mais il se souvient.

CHOIX 2 :

- « Je le porterai toujours. » (+1 Mère)

**HIRÉA :** Je sais.

- « Merci, maman. » (Neutre)

**HIRÉA :** Ne le montre pas en ville.

- « Un caillou mort. C’est tout ce qui nous reste ? » (−1 Mère)

**HIRÉA :** C’est tout ce qu’ils ne nous ont pas pris.

**HIRÉA :** Va prendre l’air. Et rentre avant la nuit, la Constabulary tourne.

=== Dialogue Dr Marrow ===

*À définir. Indice à poser pour pouvoir le démasquer avant le chapitre 5.*

**DR MARROW :** Maewa, c’est bien ça ? La fille de Hiréa. Assieds-toi, tu saignes.

*[Ses jointures sont écorchées par l’entraînement de la nuit.]*

**MAEWA :** Ce n’est rien. Vous venez de la ville non ?

**DR MARROW :** Des mains écorchées sur le bois… Je dirai comme ça que tu t’entraines avec une lance.   
**MAEWA :** Euh… Non je…  
**DR MARROW :** (Il sourit.) Et au vu de ta réaction je dirai que j’ai tapé dans le mille. Ne t’en fais pas, je ne dirai rien. Les secrets, c’est mon métier.

**DR MARROW :** Ta mère tousse encore ?

**MAEWA :** Tous les hivers.

**DR MARROW :** La poussière de Deepwell. Ceux qui trient la pierre la respirent pendant des années, et personne là-haut ne s’en soucie. (Il tend un flacon.) Deux fois par jour.

**MAEWA :** Merci mais Je n’ai pas de quoi payer…

**DR MARROW :** Je ne t’ai rien demandé.

CHOIX :

- **MAEWA :** « Pourquoi faites-vous ça ? »

**DR MARROW :** Il faut qu’on s’entraide entre nous. *[Doit alerter un joueur attentif car le docteur est Havenais, Effet = Elément suspicieux]*

- **MAEWA :** « Merci docteur »

=== Dialogue Prophétesse ===

*Elle dit la vérité sur la conquête, Maewa ne la croit pas. L’avoir écoutée facilite la route 5 (le troisième camp).*

*[Bidonville, quartier Manéva, sous les fougères suspendues. Elle chante dans la langue ancienne.]*

**PROPHÉTESSE :** Approche, fille des Gardiens. Tes yeux ont la couleur de ce qu’ils ont volé.

**MAEWA :** Bonjour, grand-mère. Qui a volé quoi ?

**PROPHÉTESSE :** La pierre. La terre. Les noms. Avant la Muraille, il n’y avait pas de dehors. Il y avait chez nous.

**MAEWA :** Les Fondateurs étaient là avant nous. On l’apprend à l’école.

**PROPHÉTESSE :** On apprend aussi aux poules que le renard veille sur elles. Six chants racontent comment ils sont venus. Le septième n’a jamais été chanté. Il attend.

**MAEWA :** Il attend quoi ?

**PROPHÉTESSE :** Quelqu’un qui le croira.

**MAEWA :** (doucement) Je dois y aller, madame.

**PROPHÉTESSE :** Va. La pierre te retrouvera.

*[EFFET : a écouté la prophétesse = oui.]*

=== Dialogue Mère : Annonce ===

*CD 3, Mère. Maewa annonce qu’elle part pour le colisée.*

*[Maison, le soir. Hiréa plie du linge.]*

**MAEWA :** Maman. Je vais m’inscrire au colisée. Aujourd’hui.

**HIRÉA :** (Le linge lui glisse des mains.) Non.

CHOIX 1 :

- « Je veux te sortir d’ici. Tu tousses toutes les nuits. » (+1 Mère)

- « C’est décidé. » (Neutre)

- « Tu as une meilleure idée ? » (−1 Mère)

**HIRÉA :** Maewa c’est trop dangereux, tu ne vas pas te battre pour amuser quelques Havenais et mourir autour d’une foule qui ne te considère pas comme l’une des leur ? Ton grand père est mort comme ça.

CHOIX 2 :

- « Je me battrai pour toi. Pour nous.» (+1 Mère)

- « Je sais. Mais je refuse cette vie-là » (neutre)

- « Je ne suis pas grand père » (−1 Mère)

**HIRÉA :** (Un long silence.) Si tu meurs là-bas, je n’aurai plus personne.

CHOIX 3 :

- « Je reviendrai. Je te le promets. » (+1 Mère)

**HIRÉA :** Ne promets pas. Reviens, c’est tout.

- (Ne rien dire) (Neutre)

**HIRÉA :** (Elle lui rend son étreinte.)

- « Continue et c’est moi qui finira seule » (−1 Mère)

**HIRÉA :** Je ne t’ai jamais retenue. Ni toi, ni ton père.

SI au Réveil, choix 2 = « Je le porterai toujours. » : HIRÉA : Tu m’as promis de porter le pendentif. Là-bas aussi.

**SINON :** HIRÉA : Le pendentif. Garde-le sur toi, même là-bas.

=== Dialogue avec Kaïo ===

*CD 2, Kaïo. Première personne gentille en ville. Glisser un indice Solmara.*

*[Devant le colisée. Un garçon aux cheveux bleu ciel, assis sur les marches, observe la file.]*

**KAÏO :** Toi, tu n’as pas l’air de quelqu’un qui vient regarder.

**MAEWA :** Je viens m’inscrire.

**KAÏO :** Une Ahuvéa ? Ils ont dû adorer, au Bureau. (Il se lève.) Ils t’ont laissée passer quand même ?

CHOIX 1 :

- « Un permis d’une journée. Ils ont peur de moi faut croire. » (+1 Kaïo)

**KAÏO :** (Il rit.) J’aime bien ta façon de voir les choses.

- « Oui. » (Neutre)

**KAÏO :** Pas bavarde. Ça tombe bien, je parle pour deux.

- « ça te regarde pas. » (−1 Kaïo)

**KAÏO :** Pardon. Je pose trop de questions, on me le dit souvent.

**KAÏO :** Moi, c’est Finn. Finn Barlow. Fils d’ouvrier, futur champion.

**MAEWA :** Maewa.

**KAÏO :** Maewa. Ça sonne bien. Là d’où je viens les noms sont ennuyants.

**KAÏO :** Je combats dans une heure. Tu regardes ? Tu verras, je suis très rapide, pas sûr que t’arrive à suivre. Même des gradins haha.

CHOIX 2 :

- « Je regarderai. Evite de mourir, ce serait embarrassant pour toi. » (+1 Kaïo)  
KAÏO : Hahaha

- « Si j’ai le temps pourquoi pas. » (Neutre)

- « J’ai des choses un peu plus importantes a faire que de te regarder. » (−1 Kaïo)

*Si Maewa l’a fait rire 2 fois Kaïo dis « T’es marrante, je t’aime bien ».*

=== Dialogue Speaker : Arrivée au colisée ===

*Conseils pour plaire au public ; il présente sa vraie tenue ahuvéa comme un costume de « sauvage ». ◆ Passage de la tenue réécrit le 21/12 (tenue traditionnelle au lieu du costume kitsch) : à relire.*

*[Coulisses du colisée. Le speaker, gilet à rayures, voix déjà prête pour la foule.]*

**SPEAKER :** Ah ! Notre nouvelle recrue ! Maewa… Maewa… Non. Trop long. Le public aime ce qui claque. Mae. Tu seras Mae.

**MAEWA :** Je m’appelle Maewa.

**SPEAKER :** Pour ta mère, sûrement. Pour quarante mille personnes, tu es Mae. Bon, la tenue. On t’a dit d’apporter quelque chose de… de chez vous ?

*[Maewa sort de son sac la cape de fibres et de plumes de sa mère.]*

**SPEAKER :** (Il la soulève du bout des doigts.) Parfait. Très sauvage. Ils vont adorer.

**MAEWA :** Ce n’est pas un costume.

**SPEAKER :** Ici, tout est un costume. Ils voient ce qu’ils veulent voir. Règle numéro un : tu souris. Règle numéro deux : tu frappes fort. Règle numéro trois : quand tu gagnes, tu les remercies. C’est eux qui paient.  
**Maewa :** Tss

*[Maewa serre la cape contre elle.]*

=== Dialogue Speaker : Discours de victoire ===

*CD 2, Opinion publique.*

*[Centre de l’arène, après la victoire. Le speaker lui tend un cornet.]*

**SPEAKER :** Mesdames et messieurs, une première victoire pour celle qu’on appelle la sauvage, MAEEEEEEEEE  
[Foule qui applaudi]

CHOIX 1 :

- « Merci. Merci d’être venus. » (+1 Opinion publique)

- « Je suis contente d’être encore debout. » (Neutre)

- « Je m’appelle Maewa. » (−1 Opinion publique)

**SPEAKER :** Et dites-nous Mae (« Mae… Maewa » si elle choisit de le révéler au choix 1): pourquoi une fille du bidonville vient-elle risquer sa vie ici ?

CHOIX 2 :

- « Pour ma mère. Pour qu’elle ait enfin une vraie vie dans ce beau pays. » (+1 Opinion publique)

- « Pour l’argent, comme tout le monde. » (Neutre)

- « Parce qu’on ne nous laisse entrer nulle part ailleurs. » (−1 Opinion publique)

*[Réaction du public selon les choix : applaudissements, murmures ou sifflets.]*

SI relation Kaïo > 1 : [Dans les gradins, Kaïo siffle et applaudit plus fort que tout le monde.]

# Dialogues PNJ – Chapitre 1

*Dialogues générés par Claude, temporaires. Noms des PNJ à définir.*

=== PNJ : Forgeron Pouha ===

*Bidonville, devant la forge.*

**FORGERON POUHA :** Debout avant le soleil, la petite Ahuvéa ? Tu cognes plus fort que mon marteau, on t’entend à travers les tôles.

**MAEWA :** Tu ne l’as dit à personne ?

**FORGERON POUHA :** Moi ? Je n’ai rien entendu. Les murs du bidonville sont épais quand il le faut. *Clin d’œil*

=== PNJ : Ancien Pikéa ===

*Bidonville, place des tisserands. Une plume blanche dépasse de son col.*

**ANCIEN PIKÉA :** Tu as les mains d’une combattante, et le regard de quelqu’un qui compte ses pièces.

**MAEWA :** C’est pour ma mère. Je n’ai pas d’autre chemin.

**ANCIEN PIKÉA :** Compte-les. Mais ne leur vends pas ton sang pour qu’ils applaudissent. C’est exactement ce qu’ils attendent de nous.

=== PNJ : Enfants métis ===

*Bidonville, ruelle.*

**ENFANT 1 :** T’as vu ses yeux ? Ils sont dorés, comme ceux de ma grand-mère !

**ENFANT 2 :** Ta grand-mère, elle est même pas Ahuvéa. Toi t’es moitié rien.

**MAEWA :** Moitié de deux, ça fait un entier. Allez, filez avant que la Constabulary passe.

=== PNJ : Agent de la Constabulary ===

*Bidonville, entrée du quartier. Agent Pouha, lanterne à pierre à la ceinture.*

**AGENT :** Permis de circulation ? … Tu restes dans le bidonville ? Alors pas de problème. Pour l’instant.

**MAEWA :** Tu bosses là-bas maintenant ?

**AGENT :** Je travaille pour qui nourrit mes enfants. Circule.

=== PNJ : Marchande Navaru ===

*Bidonville, étal ambulant. Ouvre la boutique.*

**MARCHANDE NAVARU :** Du sel, des hameçons, et des nouvelles du port. Les nouvelles, c’est plus cher.

**MARCHANDE NAVARU :** (en voyant le marévo de Maewa) … Pour une Ahuvéa, c’est le double.

**MAEWA :** Pourquoi ?

**MARCHANDE NAVARU :** Demande à tes anciens.

=== QS 1 : Le pigment des anciens ===

*Bidonville. Ancienne Ahuvéa au marévo doré. QS 1 (+1 Ahuvéa, Y$).*

**ANCIENNE AHUVÉA :** Te voilà, fille de ta mère. Mes yeux ne voient plus assez loin pour la carrière.

**ANCIENNE AHUVÉA :** Le marévo des anciens s’efface. Sans pigment, la cérémonie de la nouvelle lune sera nue.

**ANCIENNE AHUVÉA :** Les carriers Pikéa gardent un peu d’ocre au bord du volcan. Rapporte-m’en, et tu seras payée.

CHOIX :

- « J’y vais tout de suite. » → quête acceptée

- « Plus tard, l’ancienne. » → quête reste disponible

(Retour, quête terminée)

**ANCIENNE AHUVÉA :** Ta mère t’a bien élevée. Tiens. Et souviens-toi : la pierre se souvient de ceux qui se souviennent d’elle.

=== QS 2 : La chaudière commune ===

*Bidonville. Mécanicienne Pouha. QS 2 (+1 Pouha, Y$).*

**MÉCANICIENNE POUHA :** La chaudière du quartier a rendu l’âme cette nuit. Pas d’eau chaude, pas de lessive, et les petits toussent déjà.

**MÉCANICIENNE POUHA :** Il me faut une soupape. Le ferrailleur en a une, mais il ne me fait plus crédit.

CHOIX :

- « Je m’en occupe. » → quête acceptée

- « Je n’ai pas le temps aujourd’hui. » → quête reste disponible

(Retour, quête terminée)

**MÉCANICIENNE POUHA :** Écoute-la ronronner ! Si un jour tu as besoin d’une main, la forge est ouverte.

=== PNJ : Bureau des Étrangers ===

*Porte de la ville. Agent en costume noir, brassard à la Muraille.*

**AGENT DU BUREAU :** Permis. … Ahuvéa. Permis temporaire, une journée, colisée uniquement.

**AGENT DU BUREAU :** Si on vous trouve rue des Fondateurs, vous ne rentrerez pas chez vous ce soir.

**MAEWA :** (Elle prend le permis sans un mot.)

**AGENT DU BUREAU :** Pas de question ? Bien. Suivante !

=== PNJ : Portier d’un établissement ===

*Ville, porte d’un salon de thé. Répété sur plusieurs portes fermées.*

**PORTIER :** Établissement réservé, mademoiselle. Vous comprendrez.

**PORTIER :** (deuxième essai) Je vous ai déjà répondu.

=== PNJ : Passants havenais ===

*Ville, rue menant au colisée. Dialogue entendu en passant.*

**PASSANTE :** Tu crois qu’elle vient se battre à Old Park?

**PASSANT :** J’espère pas, elle est beaucoup trop frêle, le champion va la tuer.

**PASSANTE :** Tant qu’elle ne me fais pas perdre de paris.

=== PNJ : Prêtre de la Sainte Lumière ===

*Ville, parvis. Il lit le livre saint à voix haute.*

**PRÊTRE :** … et les Fondateurs, assiégés par les ténèbres du dehors, élevèrent la Muraille, afin que la Lumière ne s’éteigne jamais.

**PRÊTRE :** (remarquant Maewa) Toi aussi, enfant du dehors, tu peux être sauvée. La Lumière ne refuse personne.

=== PNJ : Guichetier d’inscription ===

*Colisée, guichet.*

**GUICHETIER :** Nom, âge, tribu.

**MAEWA :** Maewa. Dix-huit ans aujourd’hui. Ahuvéa.

**GUICHETIER :** Drôle de manière de fêter son anniversaire. Signez ici. Le colisée décline toute responsabilité en cas de décès, de mutilation ou d’ennui du public.

=== PNJ : Alliés du premier combat ===

*Colisée, couloir avant l’arène. Vétéran Pouha et jeune Navaru.*

**JEUNE NAVARU :** On me met avec une Ahuvéa ? Génial. Ils veulent qu’on perde, ou quoi ?

**MAEWA :** Tu ne me connais pas.

**JEUNE NAVARU :** Pas besoin.

**VÉTÉRAN POUHA :** Taisez-vous, tous les deux. Dans l’arène, il n’y a qu’une tribu : celle qui reste debout.

**VÉTÉRAN POUHA :** Toi, la nouvelle, tu restes près de moi. Lui, il court vite. Moi, je frappe fort. On verra comment tu t’en sors.
