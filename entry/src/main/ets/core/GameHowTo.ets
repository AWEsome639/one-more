/**
 * 每款游戏的具体玩法要点 —— 说明页「玩法要点」区的数据源。
 *
 * ★★★ 为什么要有这个文件（2026-11-02 · 判据 126/128）
 *   说明页原先把「tagline + 分类通用提示」当成「玩法要点」，
 *   结果 4 条里 3 条与这款游戏无关，第 1 条还是重复的 tagline。
 *   改成「通用玩法」是不说谎，但**玩家还是学不会一款陌生玩法**。
 *   ⇒ 真正需要的是"这一款具体怎么下"。
 *
 * ★ 内容纪律（很重要）
 *   每一条都必须**从该游戏的源码注释/常量里读出来**，不许凭名字猜。
 *   例：打砖块的「清空 40 块砖」来自 `GBreakout.ets` 里 `5 行 × 8 列` 的常量，
 *       跳棋的「有吃子可走时必须吃」来自 `GCheckers.ets` 的注释。
 *
 * ★ 增量填充（不必一次写完）
 *   没有条目的游戏 ⇒ 说明页自动退回「通用玩法」（诚实降级，不是显示空白）。
 *   建议顺序：① 首屏/精选 24 款（曝光最高）② 已有规则行的 49 款（有底稿）
 *            ③ 其余按分类铺满。
 *
 * ★ 语言
 *   中文 + 英文两版；其余语言由 `L()` 的英文兜底（这是**已知边界**，
 *   不是静默漏翻 —— 已在台账记录，后续按需补）。
 */

/** 一款游戏的具体玩法要点 */
export interface HowTo {
  /** 中文要点（3 条左右） */
  zh: string[];
  /** 英文要点（与 zh 一一对应） */
  en: string[];
  // ★★★ 2026-12-02：多语言槽位（与 zh 一一对应，条数必须一致）。
  //   未填时 GuidePage 回退 en —— 这样翻译可以按语言/按游戏增量填，
  //   不需要一次性改 355 条；导出/合并脚本见 tools/export_howto_jsonl.py。
  ja?: string[];
  ko?: string[];
  es?: string[];
  fr?: string[];
  de?: string[];
  pt?: string[];
  ru?: string[];
  it?: string[];
  ar?: string[];
}

/**
 * gameId ⇒ 玩法要点。
 * ⚠️ 只放**读过源码确认过**的规则；宁可不写，也不许编。
 */
export const HOW_TO: Record<string, HowTo> = {
  'bejeweled': {
    zh: [
      '点一颗宝石，再点它相邻的一颗，两颗就交换',
      '交换后 3 颗以上同色连成直线就会消掉；每消一颗 +10，一次连消越多倍率越高',
      '20 步（普通难度）内拿到 600 分算通关'
    ],
    en: [
      'Tap one gem, then a neighbour — the two swap places',
      'Three or more of the same colour in a line clear away; each gem is +10, chains multiply',
      'Reach 600 points within 20 moves (Normal) to clear it'
    ],
    fr: [
      'Touchez une gemme puis une gemme voisine : elles s\'échangent',
      'Trois gemmes ou plus de même couleur alignées disparaissent ; chaque gemme +10, les combos multiplient',
      'Atteignez 600 points en 20 coups (normal) pour réussir'
    ],
    de: [
      'Tippe einen Edelstein und dann einen Nachbarn an – die beiden tauschen die Plätze',
      'Drei oder mehr gleiche Farben in einer Reihe verschwinden; jeder Stein +10, Ketten multiplizieren',
      'Erreiche 600 Punkte in 20 Zügen (Normal), um die Runde zu schaffen'
    ]
  ,
    es: [
      'Toca una gema y luego una de sus vecinas: las dos intercambian su sitio',
      'Si tras el cambio se alinean 3 o más del mismo color, desaparecen; cada gema son +10 y las cadenas suben el multiplicador',
      'Consigue 600 puntos en 20 jugadas (Normal) para superar el nivel'
    ]},
  'g2048': {
    zh: [
      '四向滑动整个棋盘，所有数字块一起往那个方向挤',
      '两块数字相同且相撞时合并成一块，数字翻倍',
      '每次有效移动后，空位里随机长出一个 2 或 4'
    ],
    en: [
      'Swipe up, down, left or right — every tile slides that way at once',
      'Two tiles with the same number merge into one, doubling the value',
      'After each valid move a new 2 or 4 appears in a random empty cell'
    ],
    // ★ 2026-12-02 第一条真实译文（证明增量翻译链路）：法语
    fr: [
      'Faites glisser le plateau dans une direction : toutes les tuiles glissent en même temps',
      'Deux tuiles de même valeur qui se rencontrent fusionnent et doublent',
      'Après chaque déplacement valide, un 2 ou un 4 apparaît dans une case vide au hasard'
    ]
  ,
    de: [
      'Wische nach oben, unten, links oder rechts – alle Kacheln rutschen gleichzeitig in diese Richtung',
      'Zwei Kacheln mit gleicher Zahl, die zusammenstoßen, verschmelzen und verdoppeln sich',
      'Nach jedem gültigen Zug erscheint zufällig eine neue 2 oder 4 in einer freien Zelle'
    ],
    es: [
      'Desliza el tablero en las cuatro direcciones: todas las fichas numéricas se desplazan a la vez hacia allí',
      'Dos fichas con el mismo número se fusionan en una al chocar y doblan su valor',
      'Después de cada jugada válida aparece un 2 o un 4 en una casilla vacía al azar'
    ]},
  'breakout': {
    zh: [
      '手指按住屏幕横向拖动，挡板跟着手指走',
      '球打在挡板的哪个位置，决定它往回弹的角度',
      '清空 5 行 × 8 列共 40 块砖算赢；球落到底就输'
    ],
    en: [
      'Hold and drag sideways — the paddle follows your finger',
      'Where the ball hits the paddle decides the angle it bounces back',
      'Clear all 40 bricks (5 rows × 8) to win; if the ball falls past you, you lose'
    ],
    fr: [
      'Maintenez et faites glisser horizontalement : la raquette suit votre doigt',
      'L\'endroit où la balle frappe la raquette détermine son angle de rebond',
      'Détruisez les 40 briques (5 rangées × 8) pour gagner ; si la balle tombe, vous perdez'
    ],
    de: [
      'Halte und ziehe seitwärts – das Paddle folgt deinem Finger',
      'Wo der Ball das Paddle trifft, bestimmt seinen Rückschlagwinkel',
      'Zerstöre alle 40 Steine (5 Reihen × 8), um zu gewinnen; fällt der Ball ins Aus, verlierst du'
    ]
  ,
    es: [
      'Mantén el dedo en la pantalla y arrastra en horizontal: la paleta sigue tu dedo',
      'El punto de la paleta donde golpea la bola decide el ángulo con que rebota',
      'Rompe los 40 ladrillos (5 filas × 8 columnas) para ganar; si la bola cae por debajo, pierdes'
    ]},
  'bubble_shooter': {
    zh: [
      '点泡泡墙的任意一列，底部那颗待发射的泡泡就沿该列升上去',
      '它停在最下面那颗泡泡的下方；落点周围同色相连 3 颗以上就一起炸掉',
      '每颗 10 分，一炸一团再额外 +50；发射次数用完还没清空就算输'
    ],
    en: [
      'Tap any column of the bubble wall — the loaded bubble flies up that column',
      'It stops just below the lowest bubble there; three or more touching bubbles of the same colour pop together',
      'Each popped bubble is 10 points, plus 50 for the cluster; run out of shots before clearing the wall and you lose'
    ],
    fr: [
      'Touchez une colonne de la muraille : la bulle chargée monte le long de cette colonne',
      'Elle s\'arrête juste sous la bulle la plus basse ; trois bulles de même couleur ou plus qui se touchent éclatent',
      'Chaque bulle = 10 points, +50 par groupe ; si vous n\'avez plus de tirs avant d\'avoir tout nettoyé, vous perdez'
    ],
    de: [
      'Tippe eine Spalte der Blasenwand an – die geladene Blase fliegt diese Spalte hinauf',
      'Sie bleibt direkt unter der untersten Blase stehen; drei oder mehr gleichfarbige Blasen, die sich berühren, platzen',
      'Jede Blase = 10 Punkte, +50 pro Gruppe; sind die Schüsse aufgebraucht, bevor die Wand leer ist, verlierst du'
    ]
  ,
    es: [
      'Toca cualquier columna del muro de burbujas y la burbuja cargada sube por esa columna',
      'Se detiene justo debajo de la burbuja más baja de allí; si junta 3 o más del mismo color, estallan juntas',
      'Cada burbuja son 10 puntos y un grupo entero suma +50 extra; si te quedas sin disparos antes de vaciar el muro, pierdes'
    ]},
  'compound_connect': {
    zh: [
      '从上往下左角出发，点相邻格把线接长（只能上下左右接在当前末端）',
      '要同时满足两个条件才算到终点：路径上数字的和 = 目标值，且步数 ≤ 上限',
      '点一下末端那格可以回退一步；一局最多失败 5 次'
    ],
    en: [
      'Start at the top-left corner and tap neighbouring cells to extend the line (only up, down, left or right from its end)',
      'To finish you must satisfy both conditions at once: the digits along the path add up to the target, and the step count stays within the limit',
      'Tap the last cell again to undo one step; you get at most 5 failed attempts per round'
    ]
  ,
    fr: [
      'Partez du coin supérieur gauche et touchez des cases voisines pour prolonger le trait (uniquement haut, bas, gauche ou droite depuis son extrémité)',
      'Pour finir, deux conditions à la fois : la somme des chiffres du chemin = la valeur cible, et le nombre de pas reste sous la limite',
      'Touchez à nouveau la dernière case pour annuler un pas ; vous avez au plus 5 essais ratés par manche'
    ],
    de: [
      'Starte oben links und tippe benachbarte Felder an, um den Pfad zu verlängern (nur hoch, runter, links oder rechts vom Ende aus)',
      'Zum Abschluss müssen beide Bedingungen gleichzeitig erfüllt sein: Die Ziffernsumme auf dem Pfad entspricht dem Zielwert und die Schrittzahl bleibt im Limit',
      'Tippe die letzte Zelle erneut an, um einen Schritt zurückzunehmen; pro Runde hast du höchstens 5 Fehlversuche'
    ],
    es: [
      'Empieza en la esquina superior izquierda y toca casillas vecinas para alargar la línea (solo arriba, abajo, izquierda o derecha desde su extremo)',
      'Para llegar al final hay que cumplir las dos condiciones a la vez: los números del camino suman el objetivo y las jugadas no pasan del límite',
      'Toca la última casilla otra vez para deshacer una jugada; tienes un máximo de 5 intentos fallidos por partida'
    ]},
  'connect_four': {
    zh: [
      '点任意一列，你的 🔴 就落到该列最底下的空位',
      '然后电脑立刻回一手 🟡；双方轮流',
      '先连成四个（横、竖、斜都算）的人赢；棋盘填满还没连成就是和局算你输'
    ],
    en: [
      'Tap any column and your 🔴 drops to the lowest empty slot there',
      'The computer answers immediately with a 🟡; you take turns',
      'Whoever first lines up four — across, down or diagonally — wins; if the board fills with no four, you lose'
    ]
  ,
    fr: [
      'Touchez une colonne : votre 🔴 tombe dans la case vide la plus basse',
      'L\'ordinateur répond aussitôt avec un 🟡 ; vous jouez chacun votre tour',
      'Le premier à aligner quatre (horizontal, vertical ou diagonal) gagne ; si le plateau se remplit sans alignement, c\'est perdu'
    ],
    de: [
      'Tippe eine Spalte an – dein 🔴 fällt auf das unterste freie Feld dieser Spalte',
      'Der Computer antwortet sofort mit einem 🟡; ihr seid abwechselnd dran',
      'Wer zuerst vier in einer Reihe hat (waagerecht, senkrecht oder diagonal), gewinnt; ist das Brett voll ohne Vierer, hast du verloren'
    ],
    es: [
      'Toca cualquier columna y tu 🔴 cae en el hueco libre más bajo de esa columna',
      'La máquina responde al instante con un 🟡; jugáis por turnos',
      'Gana quien alinee cuatro primero (en horizontal, vertical o diagonal); si el tablero se llena sin un cuatro, pierdes'
    ]},
  'continuous_recognition': {
    zh: [
      '屏幕上一个接一个出现图形，你要判断「它刚才出现过没有」',
      '题数与通关线随难度变化；答对率达标即通关',
      '累计答错 6 题就判负'
    ],
    en: [
      'Shapes appear one after another; decide whether you have just seen this one before',
      'The question count and pass line scale with difficulty; clear it by hitting the required accuracy',
      'Six wrong answers and you lose'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheinen nacheinander Formen – du entscheidest, ob du genau diese gerade schon gesehen hast',
      'Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab; bestanden ist das Level, wenn deine Trefferquote die Vorgabe erreicht',
      'Bei 6 falschen Antworten hast du verloren'
    ],
    fr: [
      'Des formes apparaissent l\'une après l\'autre ; dites si vous venez de la voir',
      'Le nombre de questions et le seuil de réussite varient selon le niveau ; atteignez le taux de bonnes réponses demandé pour réussir',
      '6 mauvaises réponses et vous perdez'
    ],
    es: [
      'Van apareciendo figuras una tras otra; decide si ya la habías visto antes',
      'El número de preguntas y la marca para superar el nivel cambian con la dificultad; supéralo alcanzando la precisión exigida',
      'Con 6 fallos acumulados pierdes'
    ]},
  'doodle_jump': {
    zh: [
      '踩到平台就会自动弹起来，不用点跳',
      '用屏幕上的 ◀ ▶ 左右平移，去找下一块平台',
      '爬到标着 GOAL 的高度就算通关；掉出屏幕底部就结束'
    ],
    en: [
      'Landing on a platform bounces you up automatically — there is no jump button',
      'Use the ◀ ▶ buttons to slide left and right and line up the next platform',
      'Reach the GOAL height to clear it; fall off the bottom of the screen and it is over'
    ]
  ,
    de: [
      'Landest du auf einer Plattform, wirst du automatisch nach oben geschleudert – einen Sprungknopf gibt es nicht',
      'Mit den ◀ ▶ Tasten am Bildschirm bewegst du dich nach links und rechts, um die nächste Plattform anzuvisieren',
      'Erreichst du die mit GOAL markierte Höhe, ist das Level bestanden; fällst du unten aus dem Bild, ist es vorbei'
    ],
    fr: [
      'Atterrir sur une plateforme vous fait rebondir tout seul, aucun bouton pour sauter',
      'Utilisez les ◀ ▶ à l\'écran pour vous décaler à gauche ou à droite et viser la plateforme suivante',
      'Atteignez la hauteur marquée GOAL pour réussir ; si vous tombez sous l\'écran, c\'est fini'
    ],
    es: [
      'Al caer sobre una plataforma rebotas solo, sin botón de salto',
      'Usa los botones ◀ ▶ de la pantalla para desplazarte a los lados y buscar la siguiente plataforma',
      'Llega a la altura marcada con GOAL para superar el nivel; si caes por debajo de la pantalla, se acaba'
    ]},
  'block_escape': {
    zh: [
      '先点一个方块选中它，再用 ← ↑ ↓ → 沿它自己的方向推一格（车只能顺着车身走）',
      '目标是把 🚗 挪到最右侧的出口',
      '步数太多可以直接重来，「认输」也能结束本局'
    ],
    en: [
      'Tap a block to select it, then press ← ↑ ↓ → to push it one step along its own axis (a car only moves lengthwise)',
      'Your goal is to slide the 🚗 out through the exit on the right edge',
      'Too many moves and you can restart; “give up” also ends the round'
    ]
  ,
    de: [
      'Tippe zuerst auf eine Kachel, um sie auszuwählen, und schiebe sie dann mit ← ↑ ↓ → einen Schritt in ihre eigene Richtung (ein Auto lässt sich nur längs verschieben)',
      'Ziel ist es, das 🚗 zum Ausgang am rechten Rand hinauszuschieben',
      'Sind es zu viele Züge, kannst du einfach neu starten; auch „Aufgeben“ beendet die Runde'
    ],
    fr: [
      'Touchez un bloc pour le sélectionner, puis appuyez sur ← ↑ ↓ → pour le pousser d\'une case dans son propre axe (une voiture ne bouge que sur sa longueur)',
      'Le but est de faire sortir la 🚗 par la sortie tout à droite',
      'Trop de coups ? Vous pouvez recommencer ; « abandonner » met aussi fin à la partie'
    ],
    es: [
      'Toca un bloque para seleccionarlo y luego pulsa ← ↑ ↓ → para empujarlo una casilla en su propio eje (el coche solo avanza a lo largo)',
      'El objetivo es sacar el 🚗 por la salida del borde derecho',
      'Si llevas demasiadas jugadas puedes reiniciar; «rendirse» también termina la partida'
    ]},
  'continuous_paired_associate': {
    zh: [
      '先看本档配对（普通 4 组；左侧和右侧各自对应），记牢后点「记住了」开始答题',
      '之后连出本档题数（普通 8 题）：给出左边那一项，从 4 个右项里挑出刚才配对的它',
      '中途错满 3 题就失败；答完本档题数（普通 8 题）算通关'
    ],
    en: [
      'First you see this round’s pairs (4 on Normal; each left item matched to a right one); memorise them, then tap “got it” to start',
      'Then the round’s questions come in a row (8 on Normal): you are shown the left item and must pick its partner from 4 right items',
      'Three wrong answers and you fail; answer the whole round (8 on Normal) to clear it'
    ]
  ,
    de: [
      'Zuerst siehst du die Paare dieser Stufe (auf Normal 4 Paare; je ein linker und ein rechter Eintrag gehören zusammen). Präg sie dir ein und tippe dann auf „Gemerkt“, um zu starten',
      'Danach kommen die Aufgaben dieser Stufe nacheinander (auf Normal 8 Fragen): Gezeigt wird der linke Eintrag, und du wählst aus den 4 rechten Einträgen seinen Partner',
      '3 Fehler unterwegs und du bist raus; wenn du alle Aufgaben der Stufe beantwortet hast (auf Normal 8), ist das Level bestanden'
    ],
    fr: [
      'Regardez d\'abord les paires de ce niveau (4 en normal ; chaque élément de gauche va avec un élément de droite), mémorisez-les puis touchez « compris » pour commencer',
      'Ensuite les questions du niveau s\'enchaînent (8 en normal) : on vous montre l\'élément de gauche et vous devez retrouver son partenaire parmi 4 éléments de droite',
      '3 erreurs en cours de route et vous échouez ; répondez à toutes les questions du niveau (8 en normal) pour réussir'
    ],
    es: [
      'Primero ves las parejas de esta ronda (4 en Normal; cada elemento de la izquierda va con uno de la derecha); memorízalas y toca «memorizado» para empezar',
      'Después llegan las preguntas de la ronda seguidas (8 en Normal): te muestran el elemento de la izquierda y eliges su pareja entre 4 de la derecha',
      'Con 3 fallos pierdes; responde toda la ronda (8 en Normal) para superar el nivel'
    ]},
  'double_trouble': {
    zh: [
      '一屏同时出两个任务：左边算算术，右边认颜色',
      '颜色题给一个「字义与颜色不符」的字（比如“红”用绿墨水写），要点的是墨水颜色，不是字',
      '每轮两个都答对才算过；错 3 次生命用尽，撑过 8 轮通关'
    ],
    en: [
      'Two tasks at once on one screen: arithmetic on the left, colour naming on the right',
      'The colour task shows a word whose meaning fights its ink (say “red” printed in green) — tap the ink colour, not the word',
      'Both must be right to pass a round; three mistakes cost you all your lives, and surviving 8 rounds clears it'
    ]
  ,
    de: [
      'Zwei Aufgaben gleichzeitig auf einem Bildschirm: links Rechnen, rechts Farben erkennen',
      'In der Farbaufgabe steht ein Wort, dessen Bedeutung nicht zur Farbe passt (zum Beispiel „Rot“ in grüner Tinte) – du tippst auf die Farbe der Tinte, nicht auf das Wort',
      'Eine Runde zählt nur, wenn beide Aufgaben richtig sind; 3 Fehler kosten dich alle Leben, und überstehst du 8 Runden, ist das Level bestanden'
    ],
    fr: [
      'Deux tâches à la fois sur un seul écran : du calcul à gauche, des couleurs à droite',
      'Pour les couleurs, le mot contredit sa couleur (par exemple « rouge » écrit à l\'encre verte) : il faut toucher la couleur de l\'encre, pas le mot',
      'Les deux réponses doivent être justes pour valider un tour ; 3 erreurs épuisent vos vies, et tenir 8 tours fait réussir'
    ],
    es: [
      'Dos tareas a la vez en una pantalla: a la izquierda aritmética, a la derecha nombrar colores',
      'La tarea de color muestra una palabra cuyo significado no coincide con la tinta (por ejemplo «rojo» escrito en verde): toca el color de la tinta, no la palabra',
      'Hay que acertar las dos para pasar cada ronda; con 3 fallos pierdes todas las vidas y aguantar 8 rondas supera el nivel'
    ]},
  'dual_mirror': {
    zh: [
      '两块 4×4 灯板，点一下会让两块同时翻转，而且左右是镜像位置',
      '点左板 (行,列) 就会同时翻转左板这一格和右板的镜像格；点右板同理',
      '目标是把两块的灯全部熄灭；步数用完还没灭就算输'
    ],
    en: [
      'Two 4×4 light boards; one tap flips a cell on both boards, at mirrored positions',
      'Tap a cell on the left board and it flips together with its mirror on the right board; the reverse also holds',
      'Your goal is to switch every light off on both boards; run out of moves before that and you lose'
    ]
  ,
    de: [
      'Zwei 4×4-Leuchttafeln; ein Tipp schaltet auf beiden Tafeln zugleich ein Feld um, und zwar an zueinander gespiegelten Positionen',
      'Tippst du auf der linken Tafel auf ein Feld, schalten dieses Feld und sein Spiegelbild auf der rechten Tafel zusammen um; umgekehrt gilt dasselbe',
      'Ziel ist es, alle Lichter auf beiden Tafeln auszuschalten; sind die Züge aufgebraucht und es leuchtet noch etwas, hast du verloren'
    ],
    fr: [
      'Deux plateaux lumineux 4×4 : un seul toucher bascule une case sur les deux plateaux à la fois, à des positions en miroir',
      'Touchez une case du plateau de gauche : elle bascule en même temps que son miroir sur le plateau de droite ; l\'inverse marche aussi',
      'Le but est d\'éteindre toutes les lumières des deux plateaux ; si vous n\'avez plus de coups avant, vous perdez'
    ],
    es: [
      'Dos tableros de luces de 4×4: un toque cambia una casilla en los dos tableros, en posiciones simétricas',
      'Si tocas la casilla (fila, columna) del tablero izquierdo, cambian a la vez esa casilla y su reflejo en el derecho; al revés pasa lo mismo',
      'El objetivo es apagar todas las luces de los dos tableros; si te quedas sin jugadas antes, pierdes'
    ]},
  'flappy': {
    zh: [
      '每点一下给一个向上的冲力，不点就一直往下掉',
      '穿过一根根管道，碰管道或撞地就结束',
      '穿过指定根数的管道就算通关'
    ],
    en: [
      'Each tap gives an upward kick — stop tapping and you fall',
      'Fly through the pipes; touching a pipe or the ground ends the run',
      'Pass the required number of pipes to clear it'
    ]
  ,
    de: [
      'Jeder Tipp gibt einen Schub nach oben – tippst du nicht, fällst du immer weiter',
      'Flieg durch die Röhren; berührst du eine Röhre oder den Boden, ist der Lauf vorbei',
      'Hast du die geforderte Zahl an Röhren passiert, ist das Level bestanden'
    ],
    fr: [
      'Chaque toucher vous donne une poussée vers le haut ; si vous ne touchez plus, vous tombez',
      'Traversez les tuyaux un par un ; toucher un tuyau ou le sol met fin à la partie',
      'Passez le nombre de tuyaux demandé pour réussir'
    ],
    es: [
      'Cada toque da un impulso hacia arriba; si dejas de tocar, caes',
      'Pasa entre los tubos; si tocas uno o el suelo, se acaba',
      'Supera el número de tubos indicado para pasar el nivel'
    ]},
  'freecell': {
    zh: [
      '两门花色各 A~8 共 16 张牌，右上角的「家」按 A→8 的顺序收牌',
      '列内只能压「刚好小一点」的牌（黑红天然交替），4 个自由格各能暂存 1 张',
      '两门花色全部归位算通关；再也走不动就输了'
    ],
    en: [
      'Two suits, A to 8, 16 cards in all; the “home” slots at the top right collect them in A→8 order',
      'Within a column a card may only sit on one exactly one rank higher (black and red alternate naturally); the 4 free cells each hold one card',
      'Get both suits fully home to clear it; if nothing can move any more, you lose'
    ]
  ,
    de: [
      'Zwei Farben mit je A bis 8, also 16 Karten; die „Heim“-Felder oben rechts nehmen sie in der Reihenfolge A→8 auf',
      'In einer Spalte darf eine Karte nur auf einer Karte liegen, die genau einen Rang höher ist (Schwarz und Rot wechseln sich dabei von selbst ab); die 4 freien Zellen nehmen je eine Karte auf',
      'Sind beide Farben komplett zu Hause, ist das Level bestanden; geht nichts mehr, hast du verloren'
    ],
    fr: [
      'Deux couleurs, de l\'A au 8, soit 16 cartes ; les emplacements « maison » en haut à droite les rangent dans l\'ordre A→8',
      'Dans une colonne, une carte ne peut se poser que sur une carte juste un cran au-dessus (noir et rouge alternent d\'eux-mêmes) ; les 4 cases libres gardent 1 carte chacune',
      'Ramenez les deux couleurs entièrement à la maison pour réussir ; si plus rien ne peut bouger, vous perdez'
    ],
    es: [
      'Dos palos, del A al 8, 16 cartas en total; los huecos de «casa» de arriba a la derecha las recogen en orden A→8',
      'En una columna solo puede ir una carta justo una unidad mayor (negro y rojo alternan solos); las 4 celdas libres guardan 1 carta cada una',
      'Pon los dos palos en su sitio para superar el nivel; si ya no se puede mover nada, pierdes'
    ]},
  'reflex_tap': {
    zh: [
      '屏幕上一个圆点亮起来时，立刻去点它',
      '次数随难度（6 / 8 / 10 次），会算你的平均反应时和最快一次',
      '平均反应低于 550ms 且点偏不超过 2 次算通关'
    ],
    en: [
      'As soon as a dot lights up on screen, tap it right away',
      'The number of rounds depends on difficulty (6 / 8 / 10); your average and fastest reaction are tracked',
      'Clear it with an average under 550 ms and no more than 2 misses'
    ]
  ,
    de: [
      'Sobald ein Punkt auf dem Bildschirm aufleuchtet, tippst du sofort darauf',
      'Die Anzahl hängt vom Schwierigkeitsgrad ab (6 / 8 / 10 Durchgänge); deine durchschnittliche Reaktionszeit und dein schnellster Wert werden gemessen',
      'Bestanden ist das Level mit einem Durchschnitt unter 550 ms und höchstens 2 Fehltipps'
    ],
    fr: [
      'Dès qu\'un point s\'allume à l\'écran, touchez-le tout de suite',
      'Le nombre d\'essais dépend du niveau (6 / 8 / 10) ; votre temps de réaction moyen et votre meilleur temps sont mesurés',
      'Réussissez avec une moyenne sous 550 ms et 2 ratés au maximum'
    ],
    es: [
      'En cuanto se ilumine un punto en la pantalla, tócalo al instante',
      'El número de rondas depende de la dificultad (6 / 8 / 10); se registran tu media de reacción y tu mejor tiempo',
      'Supera el nivel con una media por debajo de 550 ms y como máximo 2 toques fallidos'
    ]},
  'choice_reaction_time': {
    zh: [
      '数字一亮就立刻判断它是奇数还是偶数，按「奇」或「偶」',
      '题数随难度变化；会算你的平均反应时',
      '平均低于 900ms 且答错不超过 1 次算通关'
    ],
    en: [
      'When a number appears, decide at once whether it is odd or even and press Odd or Even',
      'The number of rounds scales with difficulty; your average reaction time is tracked',
      'Clear it with an average under 900 ms and at most one wrong answer'
    ]
  ,
    de: [
      'Sobald eine Zahl erscheint, entscheidest du sofort, ob sie ungerade oder gerade ist, und tippst auf „Ungerade“ oder „Gerade“',
      'Die Anzahl der Aufgaben hängt vom Schwierigkeitsgrad ab; deine durchschnittliche Reaktionszeit wird gemessen',
      'Bestanden ist das Level mit einem Durchschnitt unter 900 ms und höchstens 1 falscher Antwort'
    ],
    fr: [
      'Dès qu\'un nombre s\'affiche, dites tout de suite s\'il est impair ou pair et appuyez sur « impair » ou « pair »',
      'Le nombre de questions varie selon le niveau ; votre temps de réaction moyen est mesuré',
      'Réussissez avec une moyenne sous 900 ms et 1 erreur au maximum'
    ],
    es: [
      'En cuanto aparezca un número, decide si es impar o par y pulsa «Impar» o «Par»',
      'El número de preguntas cambia con la dificultad; se registra tu tiempo medio de reacción',
      'Supera el nivel con una media por debajo de 900 ms y como máximo 1 fallo'
    ]},
  'odd_even_flash': {
    zh: [
      '数字在屏幕上一闪就消失，你要判断它刚才是奇数还是偶数',
      '闪现的时间会越来越短，越往后越看不清',
      '普通档：一共 18 题，答对 13 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A number flashes and vanishes; decide whether it was odd or even',
      'The flash gets shorter and shorter as you go, so later rounds are harder to catch',
      'Normal: Eighteen rounds in all — get at least 13 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Eine Zahl blitzt kurz auf und verschwindet – du entscheidest, ob sie ungerade oder gerade war',
      'Die Einblendung wird immer kürzer, später ist es also immer schwerer zu erkennen',
      'Normal: insgesamt 18 Aufgaben – mindestens 13 richtig und das Level ist bestanden; Anzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Un nombre clignote puis disparaît ; à vous de dire s\'il était impair ou pair',
      'Le temps d\'affichage raccourcit de plus en plus, donc les dernières questions sont plus dures à attraper',
      'Normal : 18 questions en tout, au moins 13 justes pour réussir ; le nombre de questions et le seuil varient selon le niveau'
    ],
    es: [
      'Un número parpadea y desaparece; decide si era impar o par',
      'El destello dura cada vez menos, así que las rondas tardías cuestan más',
      'Normal: 18 preguntas en total; con 13 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'go_no_go': {
    zh: [
      '绿灯出现就快点，红灯出现要忍住不点',
      '点红灯就是误点，会扣分',
      '普通档：20 试里答对 17 次以上、误点不超过 1 次算通关；题数与通关线随难度变化'
    ],
    en: [
      'Tap when the light is green; hold back and do not tap on red',
      'Tapping on red is a false alarm and counts against you',
      'Normal: Clear it with at least 17 correct out of 20 trials and no more than 1 false alarm; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Bei Grün tippst du schnell, bei Rot hältst du dich zurück und tippst nicht',
      'Ein Tipp bei Rot ist ein Fehlalarm und kostet Punkte',
      'Normal: mindestens 17 von 20 Versuchen richtig und höchstens 1 Fehlalarm – damit ist das Level bestanden; Anzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Touchez quand le feu passe au vert ; quand il est rouge, retenez-vous et ne touchez pas',
      'Toucher sur rouge est une fausse alerte et compte contre vous',
      'Normal : au moins 17 réussites sur 20 essais et 1 fausse alerte au maximum ; le nombre d\'essais et le seuil varient selon le niveau'
    ],
    es: [
      'Toca cuando la luz esté en verde; con el rojo aguanta y no toques',
      'Tocar en rojo es una falsa alarma y resta',
      'Normal: supera el nivel con 17 o más aciertos de 20 intentos y como máximo 1 falsa alarma; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'stop_signal': {
    zh: [
      '大多数回合是「冲」—— 看到就立刻点',
      '偶尔会亮红灯，那时候按下去就算错',
      '回合数与通关线随难度变化（8/12/16 回合，约七成），且「冲」的平均反应低于 800ms 算通关'
    ],
    en: [
      'Most rounds say go — tap as soon as you see it',
      'Now and then a red stop signal appears; tapping then is an error',
      'The round count and pass line scale with difficulty (8/12/16 rounds, about 70%), with an average go-reaction under 800 ms'
    ]
  ,
    de: [
      'Die meisten Durchgänge heißen „Los“ – du tippst, sobald du es siehst',
      'Ab und zu kommt ein rotes Stoppsignal; wer dann tippt, macht einen Fehler',
      'Anzahl der Durchgänge und Bestehensgrenze hängen vom Schwierigkeitsgrad ab (8/12/16 Durchgänge, etwa 70 %); bestanden ist das Level, wenn zusätzlich deine mittlere Reaktion auf „Los“ unter 800 ms liegt'
    ],
    fr: [
      'La plupart des manches sont des « go » : touchez dès que vous le voyez',
      'Parfois un feu rouge s\'allume ; appuyer à ce moment-là compte comme une erreur',
      'Le nombre de manches et le seuil varient selon le niveau (8/12/16 manches, environ 70 %), avec une réaction moyenne sous 800 ms sur les « go »'
    ],
    es: [
      'Casi todas las rondas dicen «ya»: toca en cuanto lo veas',
      'De vez en cuando aparece una señal roja de stop, y tocar ahí es un error',
      'El número de rondas y la marca cambian con la dificultad (8/12/16 rondas, unas siete de cada diez), y hace falta una media de reacción en las de «ya» por debajo de 800 ms'
    ]},
  'vigilance_task': {
    zh: [
      '符号一个接一个闪现，只有看到 ◆ 才点按钮',
      '看到别的符号必须忍住 —— 点了就是误报',
      '命中够多、误报够少即通关（刺激数与通关线随难度变化）'
    ],
    en: [
      'Symbols flash one after another; tap only when you see ◆',
      'For any other symbol you must hold back — tapping is a false alarm',
      'Clear it with enough hits and few false alarms (stimulus count and pass line scale with difficulty)'
    ]
  ,
    de: [
      'Symbole blitzen nacheinander auf – tippe nur, wenn du ◆ siehst',
      'Bei jedem anderen Symbol musst du dich zurückhalten – ein Tipp wäre ein Fehlalarm',
      'Bestanden ist das Level mit genug Treffern und wenigen Fehlalarmen (Anzahl der Reize und Bestehensgrenze hängen vom Schwierigkeitsgrad ab)'
    ],
    fr: [
      'Des symboles clignotent l\'un après l\'autre ; ne touchez le bouton que quand vous voyez ◆',
      'Pour tout autre symbole, vous devez vous retenir : toucher compte comme une fausse alerte',
      'Réussissez avec assez de détections et peu de fausses alertes (le nombre de stimuli et le seuil varient selon le niveau)'
    ],
    es: [
      'Los símbolos parpadean uno tras otro; toca el botón solo cuando veas ◆',
      'Con cualquier otro símbolo tienes que aguantarte: si tocas, es una falsa alarma',
      'Superas el nivel con bastantes aciertos y pocas falsas alarmas (el número de estímulos y la marca cambian con la dificultad)'
    ]},
  'stroop_test': {
    zh: [
      '屏幕上是一个颜色词，却用另一种颜色印出来（比如“红”字印成绿色）',
      '要答的是它的墨色，不是字写的是什么',
      '普通档：12 题答对 10 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A colour word appears, printed in a different colour (the word “red” in green ink, say)',
      'Answer with the INK colour, not the word',
      'Normal: Clear it with at least 10 correct out of 12; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Auf dem Bildschirm steht ein Farbwort, das in einer anderen Farbe gedruckt ist (etwa „Rot“ in Grün)',
      'Du antwortest mit der Farbe der Tinte, nicht mit dem, was das Wort sagt',
      'Normal: mindestens 10 von 12 Aufgaben richtig und das Level ist bestanden; Anzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Un mot de couleur s\'affiche, mais imprimé dans une autre couleur (par exemple « rouge » écrit en vert)',
      'Répondez avec la couleur de l\'encre, pas avec ce que dit le mot',
      'Normal : au moins 10 bonnes réponses sur 12 pour réussir ; le nombre de questions et le seuil varient selon le niveau'
    ],
    es: [
      'Aparece una palabra de color impresa en otro color (por ejemplo «rojo» escrito en verde)',
      'Hay que responder por el color de la tinta, no por lo que dice la palabra',
      'Normal: supera el nivel con 10 o más aciertos de 12; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'reverse_stroop': {
    zh: [
      '同样是「字义与墨色不符」的字，但这一次反过来',
      '要答的是字写的是什么，不是它的墨色',
      '普通档：12 题答对 10 题以上、且平均反应低于 1800ms 算通关；题数与通关线随难度变化'
    ],
    en: [
      'Same kind of word — meaning and ink disagree — but this time it is the other way round',
      'Answer with what the word SAYS, not the ink colour',
      'Normal: Clear it with at least 10 correct out of 12 and an average under 1800 ms; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Wieder ein Wort, dessen Bedeutung nicht zur Tintenfarbe passt – diesmal aber genau andersherum',
      'Du antwortest mit dem, was das Wort sagt, nicht mit der Farbe der Tinte',
      'Normal: mindestens 10 von 12 richtig und ein Durchschnitt unter 1800 ms – damit ist das Level bestanden; Anzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Même genre de mot, où le sens et l\'encre ne collent pas, mais cette fois c\'est l\'inverse',
      'Répondez avec ce que dit le mot, pas avec la couleur de l\'encre',
      'Normal : au moins 10 bonnes réponses sur 12 et une moyenne sous 1800 ms ; le nombre de questions et le seuil varient selon le niveau'
    ],
    es: [
      'El mismo tipo de palabra, con significado y tinta en desacuerdo, pero esta vez al revés',
      'Hay que responder por lo que dice la palabra, no por el color de la tinta',
      'Normal: supera el nivel con 10 o más aciertos de 12 y una media por debajo de 1800 ms; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'stroop_number_size': {
    zh: [
      '一个数字出现，但它的字号大小故意捣乱（小的印得大、大的印得小）',
      '只看数字本身 —— 它比 5 大还是小',
      '普通档：12 题答对 10 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A digit appears, but its font size is deliberately misleading (small values huge, large values tiny)',
      'Ignore the size — just judge the value: is it bigger or smaller than 5?',
      'Normal: Clear it with at least 10 correct out of 12; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Eine Ziffer erscheint, aber ihre Schriftgröße legt dich absichtlich rein (kleine Werte riesig gedruckt, große Werte winzig)',
      'Achte nur auf die Ziffer selbst – ist sie größer oder kleiner als 5?',
      'Normal: mindestens 10 von 12 Aufgaben richtig und das Level ist bestanden; Anzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Un chiffre apparaît, mais sa taille de police brouille exprès les pistes (les petites valeurs écrites en grand, les grandes en petit)',
      'Regardez seulement le chiffre : est-il plus grand ou plus petit que 5 ?',
      'Normal : au moins 10 bonnes réponses sur 12 pour réussir ; le nombre de questions et le seuil varient selon le niveau'
    ],
    es: [
      'Aparece un número, pero el tamaño de la letra despista a propósito (los pequeños enormes y los grandes diminutos)',
      'Fíjate solo en el número: ¿es mayor o menor que 5?',
      'Normal: supera el nivel con 10 o más aciertos de 12; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'color_word_match_up': {
    zh: [
      '斯特鲁普式的「词义 vs 墨色」判断，两种问法会交替出现',
      '看清题目问的是「字」还是「墨色」，再看选项',
      '题数与通关线随难度变化；错满 6 题判负'
    ],
    en: [
      'Stroop-style judging of word meaning versus ink colour, and the question alternates between the two',
      'Read carefully whether the prompt asks about the word or the ink, then choose',
      'The round count and pass line scale with difficulty; six wrong and you fail'
    ]
  ,
    de: [
      'Stroop-artige Entscheidungen zwischen Wortbedeutung und Tintenfarbe – die beiden Frageformen wechseln sich ab',
      'Lies genau, ob nach dem Wort oder nach der Tintenfarbe gefragt ist, und wähle dann die Antwort',
      'Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab; bei 6 Fehlern hast du verloren'
    ],
    fr: [
      'Des jugements à la Stroop, sens du mot contre couleur de l\'encre, avec deux consignes qui alternent',
      'Lisez bien si la consigne porte sur le mot ou sur l\'encre, puis regardez les réponses proposées',
      'Le nombre de questions et le seuil varient selon le niveau ; 6 erreurs et c\'est perdu'
    ],
    es: [
      'Juicio tipo Stroop entre significado y color de la tinta, y la pregunta alterna entre las dos cosas',
      'Lee bien si te preguntan por la palabra o por la tinta, y luego mira las opciones',
      'El número de preguntas y la marca cambian con la dificultad; con 6 fallos pierdes'
    ]},
  'dynamic_salience': {
    zh: [
      '一屏方块里有一个会发亮，点它就得分',
      '点掉之后它会自己换个位置再亮起来',
      '命中够多次数即通关（时限与目标次数随难度变化）；点错不扣时间，但会计误点'
    ],
    en: [
      'One square among many lights up — tap it to score',
      'After you hit it, it moves somewhere else and lights up again',
      'Clear it with enough hits (the time limit and hit target scale with difficulty); wrong taps cost no time but are counted'
    ]
  ,
    de: [
      'Unter vielen Kacheln auf dem Bildschirm leuchtet eine auf – ein Tipp darauf bringt Punkte',
      'Hast du sie erwischt, sucht sie sich eine neue Position und leuchtet dort wieder auf',
      'Bestanden ist das Level mit genug Treffern (Zeitlimit und Trefferziel hängen vom Schwierigkeitsgrad ab); Fehltipps kosten keine Zeit, werden aber gezählt'
    ],
    fr: [
      'Parmi les carrés de l\'écran, un s\'allume : touchez-le pour marquer',
      'Une fois touché, il change de place et se rallume ailleurs',
      'Réussissez avec assez de touches réussies (la limite de temps et l\'objectif varient selon le niveau) ; les erreurs ne coûtent pas de temps mais sont comptées'
    ],
    es: [
      'Entre muchos cuadrados de la pantalla uno se ilumina; tócalo para sumar',
      'Cuando lo aciertas, se cambia de sitio y vuelve a iluminarse',
      'Superas el nivel con suficientes aciertos (el tiempo límite y el número de aciertos exigido cambian con la dificultad); los toques equivocados no quitan tiempo, pero se cuentan'
    ]},
  'blink_detector': {
    zh: [
      '屏幕上的眼睛偶尔会很快眨一下（大约 0.2 秒）',
      '看到眨眼就立刻点按钮，没眨就别点',
      '10 次眨眼内命中 6 次以上、误报不超过 3 次算通关'
    ],
    en: [
      'The eyes on screen blink quickly now and then — about 0.2 seconds',
      'Tap as soon as you catch a blink; hold back when there is none',
      'Clear it with at least 6 hits across 10 blinks and no more than 3 false alarms'
    ]
  ,
    de: [
      'Die Augen auf dem Bildschirm blinzeln ab und zu ganz kurz (etwa 0,2 Sekunden)',
      'Tippe sofort auf den Knopf, wenn du ein Blinzeln siehst – blinzelt es nicht, tippst du nicht',
      'Bestanden ist das Level mit mindestens 6 Treffern bei 10 Blinzeln und höchstens 3 Fehlalarmen'
    ],
    fr: [
      'Les yeux à l\'écran clignent parfois très vite (environ 0,2 seconde)',
      'Touchez le bouton dès que vous repérez un clignement, et pas quand il n\'y en a pas',
      'Réussissez avec au moins 6 détections sur 10 clignements et 3 fausses alertes au maximum'
    ],
    es: [
      'Los ojos de la pantalla parpadean muy rápido de vez en cuando (unos 0,2 segundos)',
      'En cuanto veas un parpadeo, toca el botón; si no hay, no toques',
      'Supera el nivel con 6 o más aciertos en 10 parpadeos y como máximo 3 falsas alarmas'
    ]},
  'focus_tunnel': {
    zh: [
      '5×5 的暗场里只有中央「隧道」半径内的格子是亮的，目标 🎯 一定藏在亮区里',
      '每找到一次，隧道就收窄一圈，周围干扰项越来越暗',
      '找到 6 个目标算通关；点错 3 次就失败'
    ],
    en: [
      'On a 5×5 dark board only the cells inside a central “tunnel” are lit, and the 🎯 is always inside that glow',
      'Each time you find it the tunnel narrows by one ring, so the surrounding distractors get dimmer',
      'Find 6 targets to clear it; three wrong taps and you fail'
    ]
  ,
    de: [
      'Auf einem 5×5 dunklen Spielfeld sind nur die Felder innerhalb eines zentralen „Tunnels“ hell, und das 🎯 Ziel liegt immer in diesem Lichtbereich',
      'Mit jedem Treffer wird der Tunnel um einen Ring enger, und die Ablenkungen ringsum werden immer dunkler',
      'Finde 6 Ziele, um das Level abzuschließen; nach 3 Fehltipps ist der Durchlauf vorbei'
    ],
    fr: [
      'Sur un plateau sombre de 5×5, seules les cases dans le rayon du « tunnel » central sont allumées, et la cible 🎯 se cache toujours dans la zone éclairée',
      'À chaque cible trouvée, le tunnel se resserre d\'un anneau et les leurres autour s\'assombrissent de plus en plus',
      'Trouvez 6 cibles pour valider le niveau ; 3 mauvaises touches et c\'est perdu'
    ],
    es: [
      'En un tablero oscuro de 5×5 solo están iluminadas las casillas dentro del «túnel» central, y el 🎯 siempre está en esa zona de luz',
      'Cada vez que lo encuentras el túnel se estrecha un anillo y los señuelos de alrededor se apagan más',
      'Encuentra 6 objetivos para superar el nivel; con 3 toques equivocados pierdes'
    ]},
  'spatial_conflict': {
    zh: [
      '箭头的「指向 / 文字 / 位置」三样互相捣乱（比如写着左、画着右、位置在上）',
      '只准跟箭头的实际指向走，别管它写的什么字',
      '普通档：12 题答对 9 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'An arrow messes with you three ways at once: where it points, what its label says, and where it sits',
      'Follow the arrow’s actual direction and ignore the label',
      'Normal: Clear it with at least 9 correct out of 12; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Bei einem Pfeil spielen drei Dinge gegeneinander: seine Richtung, seine Beschriftung und seine Position (zum Beispiel steht „links“ darauf, er zeigt nach rechts und sitzt oben)',
      'Folge nur der tatsächlichen Richtung des Pfeils und ignoriere die Beschriftung',
      'Normal: Schaffe mindestens 9 von 12 Aufgaben, um das Level abzuschließen; Aufgabenanzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'La flèche vous brouille les pistes sur trois plans : sa direction, son texte et sa position (par exemple écrit « gauche », dessiné vers la droite, placé en haut)',
      'Suivez uniquement la direction réelle de la flèche, ignorez ce qu\'elle affiche',
      'Normal : validez le niveau avec au moins 9 bonnes réponses sur 12 ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Una flecha te despista por tres lados a la vez: hacia dónde apunta, qué dice su texto y dónde está',
      'Sigue solo la dirección real de la flecha e ignora lo que ponga escrito',
      'Normal: supera el nivel con 9 o más aciertos de 12; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'typoglycemia_decoder': {
    zh: [
      '每个词只留首尾字母，中间全部打乱（比如 tihs 这种）',
      '靠语感把整句读出来，再从选项里挑出正确的那一句',
      '普通档：6 句里读对 4 句以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Each word keeps its first and last letter with the middle shuffled (like tihs)',
      'Read the sentence by feel, then pick the matching option',
      'Normal: Clear it by getting at least 4 of 6 sentences right; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Bei jedem Wort bleiben nur der erste und der letzte Buchstabe stehen, alles dazwischen ist durcheinandergewürfelt (wie bei „tihs“)',
      'Lies den Satz nach Gefühl und wähle dann die passende Option aus',
      'Normal: Lies mindestens 4 von 6 Sätzen richtig, um das Level abzuschließen; Aufgabenanzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Chaque mot ne garde que sa première et sa dernière lettre, le milieu est entièrement mélangé (comme tihs)',
      'Lisez la phrase à l\'oreille, puis choisissez la bonne proposition parmi les options',
      'Normal : validez le niveau en lisant correctement au moins 4 phrases sur 6 ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Cada palabra conserva la primera y la última letra con el medio desordenado (tipo tihs)',
      'Lee la frase de oído y elige la opción que corresponde',
      'Normal: supera el nivel acertando 4 o más de 6 frases; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'homophone_hunt': {
    zh: [
      '给出发音提示（比如 /aɪ/），从四个词里挑出与它同音的那个',
      '同一题会混进拼写相近但读音不同的词',
      '答对足够多题即通关（题数与时限随难度变化）；点错罚 2 秒'
    ],
    en: [
      'You are shown a sound like /aɪ/ and must pick the one word of four that shares that sound',
      'Look-alike words with a different sound are mixed in on purpose',
      'Get enough right to clear it (question count and time limit scale with difficulty); a wrong tap costs 2 seconds'
    ]
  ,
    de: [
      'Du bekommst einen Laut vorgegeben (zum Beispiel /aɪ/) und wählst aus vier Wörtern das aus, das genauso klingt',
      'In derselben Aufgabe mischen sich Wörter ein, die ähnlich geschrieben werden, aber anders klingen',
      'Genug richtige Antworten schließen das Level ab (Aufgabenanzahl und Zeitlimit hängen vom Schwierigkeitsgrad ab); ein Fehltipp kostet 2 Sekunden'
    ],
    fr: [
      'On vous donne une indication de prononciation (par exemple /aɪ/) : parmi quatre mots, choisissez celui qui se prononce pareil',
      'Des mots à l\'orthographe proche mais à la prononciation différente sont glissés dans la même question',
      'Répondez correctement à assez de questions pour valider (le nombre de questions et la limite de temps varient selon la difficulté) ; une mauvaise touche coûte 2 secondes'
    ],
    es: [
      'Te dan una pista de sonido (por ejemplo /aɪ/) y tienes que elegir entre cuatro palabras la que suena igual',
      'En la misma pregunta se cuelan palabras de grafía parecida pero sonido distinto',
      'Superas el nivel con suficientes aciertos (el número de preguntas y el tiempo límite cambian con la dificultad); cada toque equivocado cuesta 2 segundos'
    ]},
  'math_guess': {
    zh: [
      '秘密数字在 1 到 100 之间，你有 7 次机会',
      '每次猜完会告诉你偏大还是偏小，用二分法收窄范围',
      '7 次内猜中算通关；次数用尽就失败'
    ],
    en: [
      'A secret number sits between 1 and 100 and you get 7 guesses',
      'After each guess you learn whether you went too high or too low — narrow it like a binary search',
      'Guess it within 7 tries to clear it; run out and you fail'
    ]
  ,
    de: [
      'Die geheime Zahl liegt zwischen 1 und 100, und du hast 7 Versuche',
      'Nach jedem Versuch erfährst du, ob sie zu hoch oder zu niedrig war – grenze den Bereich wie bei einer binären Suche ein',
      'Errate sie in 7 Versuchen, um das Level abzuschließen; sind die Versuche aufgebraucht, ist der Durchlauf vorbei'
    ],
    fr: [
      'Un nombre secret se situe entre 1 et 100, et vous avez 7 essais',
      'Après chaque proposition, on vous dit si c\'est trop grand ou trop petit — resserrez la fourchette par dichotomie',
      'Trouvez-le en 7 essais pour valider ; à court d\'essais, c\'est perdu'
    ],
    es: [
      'El número secreto está entre 1 y 100 y tienes 7 intentos',
      'Después de cada intento te dicen si te has pasado o te has quedado corto: afina como en una búsqueda binaria',
      'Aciértalo en 7 intentos para superar el nivel; si se agotan, fallas'
    ]},
  'quick_math': {
    zh: [
      '限时心算抢答，一题接一题（时限随难度变化）',
      '答对加分、答错扣时间，节奏越快分越高',
      '拿到 100 分算过关'
    ],
    en: [
      'Rapid-fire mental arithmetic against the clock; the time limit scales with difficulty',
      'Right answers score, wrong ones cost time — the faster you go the higher you climb',
      'Reach 100 points to clear it'
    ]
  ,
    de: [
      'Kopfrechnen auf Zeit, eine Aufgabe nach der anderen (das Zeitlimit hängt vom Schwierigkeitsgrad ab)',
      'Richtige Antworten bringen Punkte, falsche kosten Zeit – je schneller du bist, desto höher steigt deine Punktzahl',
      'Erreiche 100 Punkte, um das Level abzuschließen'
    ],
    fr: [
      'Calcul mental contre la montre, une question après l\'autre (la limite de temps varie selon la difficulté)',
      'Une bonne réponse rapporte des points, une mauvaise coûte du temps : plus vous êtes rapide, plus le score grimpe',
      'Atteignez 100 points pour valider le niveau'
    ],
    es: [
      'Cálculo mental rápido contra el reloj, una pregunta tras otra (el tiempo límite cambia con la dificultad)',
      'Los aciertos suman y los fallos cuestan tiempo: cuanto más rápido, más subes',
      'Llega a 100 puntos para pasar'
    ]},
  'target_number': {
    zh: [
      '给你三个数和一个目标值，下面有 4 个式子',
      '挑出结果正好等于目标值的那个式子',
      '普通档：6 题答对 5 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'You get three numbers and a target value, plus four expressions below',
      'Pick the expression whose result is exactly the target',
      'Normal: Clear it with at least 5 correct out of 6; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Du bekommst drei Zahlen und einen Zielwert, darunter stehen 4 Rechenausdrücke',
      'Wähle den Ausdruck, dessen Ergebnis genau dem Zielwert entspricht',
      'Normal: Schaffe mindestens 5 von 6 Aufgaben, um das Level abzuschließen; Aufgabenanzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'On vous donne trois nombres et une valeur cible, avec 4 expressions en dessous',
      'Choisissez l\'expression dont le résultat vaut exactement la cible',
      'Normal : validez le niveau avec au moins 5 bonnes réponses sur 6 ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Te dan tres números y un valor objetivo, y abajo 4 expresiones',
      'Elige la expresión cuyo resultado sea exactamente el objetivo',
      'Normal: supera el nivel con 5 o más aciertos de 6; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'missing_operator': {
    zh: [
      '等式里缺了一个 + − × ÷，挑出能让它成立的那个',
      '限时作答，答得越快题数越多（时限随难度变化）',
      '答对足够多题即通关（题数与时限随难度变化）；时间归零就失败'
    ],
    en: [
      'An equation is missing one of + − × ÷ — pick the one that makes it true',
      'Answer against the clock — the faster you go the more questions you see (the time limit scales with difficulty)',
      'Get enough right to clear it (question count and time limit scale with difficulty); when the clock hits zero you fail'
    ]
  ,
    de: [
      'In einer Gleichung fehlt eines von + − × ÷ – wähle das Zeichen, mit dem sie stimmt',
      'Antworte auf Zeit – je schneller du bist, desto mehr Aufgaben bekommst du (das Zeitlimit hängt vom Schwierigkeitsgrad ab)',
      'Genug richtige Antworten schließen das Level ab (Aufgabenanzahl und Zeitlimit hängen vom Schwierigkeitsgrad ab); läuft die Zeit ab, ist der Durchlauf vorbei'
    ],
    fr: [
      'Il manque un + − × ÷ dans l\'équation : choisissez celui qui la rend vraie',
      'Répondez contre la montre — plus vous êtes rapide, plus vous enchaînez de questions (la limite de temps varie selon la difficulté)',
      'Répondez correctement à assez de questions pour valider (le nombre de questions et la limite de temps varient selon la difficulté) ; quand le temps tombe à zéro, c\'est perdu'
    ],
    es: [
      'A una igualdad le falta un + − × ÷: elige el que la hace cierta',
      'Contra el reloj: cuanto más rápido respondes, más preguntas ves (el tiempo límite cambia con la dificultad)',
      'Superas el nivel con suficientes aciertos (el número de preguntas y el tiempo límite cambian con la dificultad); si el reloj llega a cero, fallas'
    ]},
  'digit_span_reverse': {
    zh: [
      '数字一个接一个闪现，闪完凭记忆倒序点回去（正着是 1 2 3，你要点 3 2 1）',
      '轮数随难度变化（普通 6 轮），每两轮位数加长一位',
      '普通档：答对 5 轮以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Digits flash one after another; afterwards tap them back in reverse order (1 2 3 becomes 3 2 1)',
      'The number of rounds scales with difficulty (6 on Normal); one more digit is added every two rounds',
      'Normal: Get at least 5 rounds right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Ziffern blitzen nacheinander auf; danach tippst du sie aus dem Gedächtnis in umgekehrter Reihenfolge zurück (aus 1 2 3 wird 3 2 1)',
      'Die Anzahl der Runden hängt vom Schwierigkeitsgrad ab (normal 6), und alle zwei Runden kommt eine Ziffer mehr dazu',
      'Normal: Schaffe mindestens 5 Runden richtig, um das Level abzuschließen; Aufgabenanzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Des chiffres clignotent l\'un après l\'autre ; ensuite, touchez-les dans l\'ordre inverse de mémoire (1 2 3 devient 3 2 1)',
      'Le nombre de manches varie selon la difficulté (6 en Normal), et un chiffre de plus s\'ajoute toutes les deux manches',
      'Normal : réussissez au moins 5 manches pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Los dígitos parpadean uno tras otro; después tócalos en orden inverso (si viste 1 2 3, tocas 3 2 1)',
      'El número de rondas cambia con la dificultad (6 en Normal) y cada dos rondas se añade un dígito',
      'Normal: supera el nivel acertando 5 rondas o más; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'probe_digit_span': {
    zh: [
      '数字一位一位闪现，闪完之后问你「第 k 位是几」',
      '用屏幕键盘答出来，答对就加长一位继续',
      '位数上限随难度变化（普通 8 位）；中途答错就失败'
    ],
    en: [
      'Digits flash one at a time; once they are gone you are asked “what was the k-th digit?”',
      'Type it on the keypad — a correct answer adds one more digit',
      'The maximum digit span scales with difficulty (8 on Normal); one wrong answer ends the run'
    ]
  ,
    de: [
      'Ziffern blitzen eine nach der anderen auf; danach fragt das Spiel: „Welche Ziffer stand an Stelle k?“',
      'Gib sie über die Bildschirmtastatur ein – eine richtige Antwort verlängert die Reihe um eine Ziffer',
      'Die maximale Ziffernanzahl hängt vom Schwierigkeitsgrad ab (normal 8); eine falsche Antwort beendet den Durchlauf'
    ],
    fr: [
      'Les chiffres clignotent un par un, puis on vous demande « quel était le k-ième chiffre ? »',
      'Répondez avec le clavier à l\'écran ; une bonne réponse ajoute un chiffre de plus',
      'La longueur maximale varie selon la difficulté (8 en Normal) ; une seule erreur met fin à la partie'
    ],
    es: [
      'Los dígitos parpadean de uno en uno; cuando desaparecen te preguntan «¿cuál era el dígito k?»',
      'Responde en el teclado de la pantalla: si aciertas, se añade un dígito más',
      'El máximo de dígitos cambia con la dificultad (8 en Normal); un fallo y se acaba'
    ]},
  'shell_game': {
    zh: [
      '先看清球在哪个碗底下',
      '然后碗开始洗牌，停下来后点出球的位置',
      '连中本档关数（4 / 5 / 7 关）算通关，每过一关多洗 2 次'
    ],
    en: [
      'First watch which cup the ball is under',
      'Then the cups shuffle; when they stop, tap where the ball is',
      'Clear this difficulty level’s number of rounds in a row (4 / 5 / 7), with two more shuffles added each level'
    ]
  ,
    de: [
      'Schau zuerst genau, unter welcher Schüssel der Ball liegt',
      'Dann werden die Schüsseln gemischt; wenn sie stehen bleiben, tippst du auf die Stelle mit dem Ball',
      'Schließe die Rundenzahl dieser Stufe in Folge ab (4 / 5 / 7) – pro geschaffter Runde kommen 2 Mischvorgänge dazu'
    ],
    fr: [
      'Repérez d\'abord sous quel gobelet se trouve la bille',
      'Ensuite les gobelets se mélangent ; quand ils s\'arrêtent, touchez l\'emplacement de la bille',
      'Réussissez d\'affilée le nombre de manches du palier (4 / 5 / 7) pour valider, avec 2 mélanges supplémentaires à chaque manche'
    ],
    es: [
      'Primero fíjate bien bajo qué vaso está la bola',
      'Luego los vasos empiezan a barajar; cuando paren, toca dónde está la bola',
      'Encadena los aciertos que pide tu dificultad (4 / 5 / 7) para superar el nivel, y cada acierto añade 2 barajados más'
    ]},
  'orbit_tap': {
    zh: [
      '环形轨道上排着 12 个落脚点，目标 🛰️ 每 1.1 秒跳到别处',
      '点中一次 +1，点空会计数',
      '限时内点中 10 次算通关（时限随难度变化）；时间耗尽就失败'
    ],
    en: [
      'Twelve points sit on a ring and the 🛰️ target hops somewhere else every 1.1 seconds',
      'Each hit is +1, and misses are counted',
      'Clear it with 10 hits before time runs out (the time limit scales with difficulty); when time runs out, you fail'
    ]
  ,
    de: [
      'Auf einer Ringbahn sitzen 12 Positionen, und das 🛰️ Ziel springt alle 1.1 Sekunden woandershin',
      'Jeder Treffer zählt +1, Fehltreffer werden mitgezählt',
      'Erreiche 10 Treffer, bevor die Zeit abläuft (das Zeitlimit hängt vom Schwierigkeitsgrad ab); ist die Zeit aufgebraucht, ist der Durchlauf vorbei'
    ],
    fr: [
      '12 points jalonnent un anneau, et la cible 🛰️ saute ailleurs toutes les 1.1 secondes',
      'Chaque touche réussie fait +1, et les coups dans le vide sont comptés',
      'Touchez-la 10 fois avant la fin du temps pour valider (la limite de temps varie selon la difficulté) ; quand le temps est écoulé, c\'est perdu'
    ],
    es: [
      '12 puntos forman un anillo y el objetivo 🛰️ salta a otro sitio cada 1,1 segundos',
      'Cada acierto son +1 y los toques en vacío se cuentan',
      'Supera el nivel con 10 aciertos antes de que se acabe el tiempo (el tiempo límite cambia con la dificultad); si se agota, fallas'
    ]},
  'game24': {
    zh: [
      '开局给你 4 个数，用 ＋ − × ÷ 把它们的全部用上、凑出 24',
      '点一个数、再点另一个数、最后点运算符，两个数就合并成一个结果',
      '每一局都穷举校验过，保证一定有解'
    ],
    en: [
      'You get four numbers — combine all of them with + − × ÷ to reach exactly 24',
      'Tap one number, then another, then an operator, and the two merge into one result',
      'Every puzzle is exhaustively verified, so a solution always exists'
    ]
  ,
    de: [
      'Zu Beginn bekommst du 4 Zahlen – setze sie alle mit ＋ − × ÷ ein und komm auf genau 24',
      'Tippe eine Zahl an, dann eine zweite und schließlich einen Operator – die beiden Zahlen verschmelzen zu einem Ergebnis',
      'Jede Aufgabe ist vollständig durchgerechnet und hat garantiert eine Lösung'
    ],
    fr: [
      'On vous donne 4 nombres au départ : utilisez-les tous avec ＋ − × ÷ pour atteindre 24',
      'Touchez un nombre, puis un autre, puis un opérateur — les deux fusionnent en un seul résultat',
      'Chaque manche est vérifiée par énumération exhaustive : une solution existe toujours'
    ],
    es: [
      'Al empezar te dan 4 números: combínalos todos con ＋ − × ÷ para llegar justo a 24',
      'Toca un número, luego otro y al final un operador: los dos se funden en un resultado',
      'Cada partida está comprobada por fuerza bruta, así que siempre hay solución'
    ]},
  'gomoku': {
    zh: [
      '棋盘随难度为 11×11 / 15×15 / 20×20，你执黑先下，目标是把五颗子连成一条线（横竖斜都算）',
      '电脑会用启发式评分：能成五就直接赢，你要成五就先堵',
      '谁先连成五颗谁赢'
    ],
    en: [
      'The board is 11×11 / 15×15 / 20×20 depending on difficulty; you play black and move first — line up five in a row, any direction',
      'The computer scores heuristically: it wins immediately if it can, and blocks you if you can',
      'Whoever makes five first wins'
    ]
  ,
    de: [
      'Das Spielfeld ist je nach Schwierigkeit 11×11 / 15×15 / 20×20; du spielst Schwarz und beginnst – bringe fünf Steine in eine Linie (waagerecht, senkrecht oder diagonal)',
      'Der Computer bewertet Züge heuristisch: Kann er fünf erreichen, gewinnt er sofort; kannst du fünf erreichen, blockt er dich',
      'Wer zuerst fünf in einer Reihe hat, gewinnt'
    ],
    fr: [
      'Le plateau mesure 11×11 / 15×15 / 20×20 selon la difficulté ; vous jouez les noirs et commencez — alignez cinq pièces (horizontal, vertical ou en diagonale)',
      'L\'ordinateur évalue heuristiquement : il gagne tout de suite s\'il le peut, et il vous bloque si vous menacez de faire cinq',
      'Le premier à aligner cinq pièces gagne'
    ],
    es: [
      'El tablero es 11×11 / 15×15 / 20×20 según la dificultad; llevas negras y sales tú, con el objetivo de alinear cinco fichas (en horizontal, vertical o diagonal)',
      'El ordenador puntúa heurísticamente: si puede hacer cinco, gana directamente, y si tú amenazas, te bloquea',
      'Gana quien haga cinco primero'
    ]},
  'hanoi': {
    zh: [
      '一次只能移动一个盘子，而且大盘不能压在小盘上面',
      '目标是把所有盘子从最左边的柱子搬到最右边那根',
      '右边柱子上的盘数等于总数时通关'
    ],
    en: [
      'Move one disc at a time, and a larger disc may never sit on a smaller one',
      'Your goal is to move every disc from the leftmost peg to the rightmost peg',
      'You clear it when the right peg holds all the discs'
    ]
  ,
    de: [
      'Du darfst immer nur eine Scheibe bewegen, und eine größere Scheibe darf nie auf einer kleineren liegen',
      'Das Ziel ist, alle Scheiben vom linken Stab auf den rechten Stab zu bringen',
      'Das Level ist geschafft, sobald auf dem rechten Stab alle Scheiben liegen'
    ],
    fr: [
      'On ne déplace qu\'un seul disque à la fois, et un grand disque ne peut jamais reposer sur un plus petit',
      'L\'objectif est de déplacer tous les disques du montant de gauche vers celui de droite',
      'Le niveau est validé quand le montant de droite porte tous les disques'
    ],
    es: [
      'Solo puedes mover un disco a la vez, y un disco grande nunca puede ir sobre uno pequeño',
      'El objetivo es llevar todos los discos del poste de la izquierda al de la derecha',
      'Superas el nivel cuando el poste derecho tiene todos los discos'
    ]},
  'mahjong_solitaire': {
    zh: [
      '4×4 共 16 张牌（萬/筒各 1~4 各两张），点两张相同的牌配对',
      '两张牌之间要能用不超过两个拐弯、且只经过空格的路连起来才能消',
      '全部消完算通关；重排多次仍无解就失败'
    ],
    en: [
      'Sixteen tiles in a 4×4 grid (1–4 of two suits, two of each); tap two matching tiles to pair them',
      'They clear only if a path connects them with at most two turns, passing over empty spaces',
      'Clear every tile to win; if reshuffles leave you stuck, you fail'
    ]
  ,
    de: [
      '16 Kacheln in einem 4×4 Raster (1–4 in zwei Farben, jede zweimal); tippe zwei gleiche Kacheln an, um sie zu paaren',
      'Abgeräumt werden sie nur, wenn ein Weg sie verbindet, der höchstens zwei Knicke hat und ausschließlich über leere Felder läuft',
      'Räume alle Kacheln ab, um das Level abzuschließen; bringen auch mehrere Neumischungen keine Lösung, ist der Durchlauf vorbei'
    ],
    fr: [
      '16 tuiles dans une grille de 4×4 (1 à 4 de deux familles, en double) ; touchez deux tuiles identiques pour les apparier',
      'Elles ne disparaissent que si un chemin les relie avec au plus deux virages, en passant uniquement par des cases vides',
      'Éliminez toutes les tuiles pour valider ; si les remélanges vous bloquent, c\'est perdu'
    ],
    es: [
      '16 fichas en una cuadrícula de 4×4 (del 1 al 4 de dos palos, dos de cada); toca dos fichas iguales para emparejarlas',
      'Solo se eliminan si las une un camino de dos giros como máximo que pase por huecos vacíos',
      'Elimínalas todas para superar el nivel; si tras varios rebarajes sigues sin salida, fallas'
    ]},
  'mancala': {
    zh: [
      '轮到你时选一个自己的坑，把里面的石子一颗颗撒进后面的坑（跳过对手的库）',
      '最后一颗落进自己的库，就能再来一次',
      '最后一颗落进自己的空坑，就把对家正对那个坑的石子一起收走'
    ],
    en: [
      'On your turn pick one of your pits and sow its stones one by one into the following pits, skipping your opponent’s store',
      'If the last stone lands in your own store, you get another turn',
      'If it lands in an empty pit of yours, you also capture the stones in your opponent’s pit directly opposite'
    ]
  ,
    de: [
      'Wenn du dran bist, wählst du eine deiner Mulden und legst ihre Steine einen nach dem anderen in die folgenden Mulden (die Ablage des Gegners wird übersprungen)',
      'Landet der letzte Stein in deiner eigenen Ablage, bist du noch einmal dran',
      'Landet er in einer leeren eigenen Mulde, nimmst du zusätzlich die Steine aus der genau gegenüberliegenden Mulde des Gegners mit'
    ],
    fr: [
      'À votre tour, choisissez une de vos fosses et semez ses pierres une à une dans les fosses suivantes, en sautant le grenier de l\'adversaire',
      'Si la dernière pierre tombe dans votre grenier, vous rejouez',
      'Si elle tombe dans une de vos fosses vides, vous capturez aussi les pierres de la fosse adverse juste en face'
    ],
    es: [
      'En tu turno elige una de tus casillas y siembra sus piedras una a una en las siguientes (saltando el almacén del rival)',
      'Si la última piedra cae en tu almacén, repites turno',
      'Si cae en una casilla tuya vacía, te llevas también las piedras de la casilla de enfrente del rival'
    ]},
  'mastermind': {
    zh: [
      '位置数随难度变化（普通 4 位）、6 种颜色，颜色可重复；每轮摆出一组猜的组合',
      '提交后给反馈：● 位置和颜色都对，○ 颜色对但位置不对',
      '10 次之内猜中算通关；用完 10 次还没中就失败'
    ],
    en: [
      'The number of positions scales with difficulty (4 on Normal); six colours, repeats allowed — set down a guess each round',
      'After you submit you get feedback: ● right colour and right spot, ○ right colour but wrong spot',
      'Guess it within 10 tries to clear; run out and you fail'
    ]
  ,
    de: [
      'Die Anzahl der Positionen hängt vom Schwierigkeitsgrad ab (normal 4), es gibt 6 Farben, Wiederholungen sind erlaubt – lege in jeder Runde einen Tipp fest',
      'Nach dem Absetzen bekommst du Rückmeldung: ● Farbe und Position stimmen, ○ Farbe stimmt, Position nicht',
      'Errate die Kombination in 10 Versuchen, um das Level abzuschließen; sind die 10 Versuche weg, ist der Durchlauf vorbei'
    ],
    fr: [
      'Le nombre de positions varie selon la difficulté (4 en Normal), avec 6 couleurs et répétitions autorisées ; posez une combinaison à chaque manche',
      'Après validation, le retour est : ● couleur et place justes, ○ couleur juste mais place fausse',
      'Trouvez la combinaison en 10 essais pour valider ; au-delà de 10 essais sans trouver, c\'est perdu'
    ],
    es: [
      'El número de posiciones cambia con la dificultad (4 en Normal), hay 6 colores y se pueden repetir; cada ronda colocas una combinación',
      'Al enviarla recibes la pista: ● color y posición correctos, ○ color correcto en posición equivocada',
      'Aciértala en 10 intentos para superar el nivel; si gastas los 10 sin dar con ella, fallas'
    ]},
  'kakuro_mini': {
    zh: [
      '3×3 每格填 1~9，每行、每列的数字都不能重复',
      '每一行、每一列的数字和必须等于旁边给出的提示数',
      '六条线（3 行 3 列）全部满足算通关；超过 40 步还没解出就失败'
    ],
    en: [
      'Fill a 3×3 grid with 1–9, no repeats within any row or column',
      'Each row and column must add up to the clue shown beside it',
      'Satisfy all six lines (three rows, three columns) to clear it; more than 40 moves and you fail'
    ]
  ,
    de: [
      'Fülle ein 3×3 Raster mit 1–9; in jeder Zeile und jeder Spalte darf sich keine Zahl wiederholen',
      'Die Summe jeder Zeile und jeder Spalte muss dem Hinweis daneben entsprechen',
      'Erfülle alle sechs Linien (3 Zeilen, 3 Spalten), um das Level abzuschließen; nach mehr als 40 Zügen ohne Lösung ist der Durchlauf vorbei'
    ],
    fr: [
      'Remplissez une grille de 3×3 avec 1 à 9, sans répétition dans une même ligne ou colonne',
      'La somme de chaque ligne et de chaque colonne doit égaler l\'indice indiqué à côté',
      'Satisfaites les six lignes (3 lignes, 3 colonnes) pour valider ; au-delà de 40 coups sans solution, c\'est perdu'
    ],
    es: [
      'Rellena una cuadrícula de 3×3 con números del 1 al 9, sin repetir en ninguna fila ni columna',
      'La suma de cada fila y de cada columna tiene que coincidir con la pista que hay al lado',
      'Superas el nivel cuando las seis líneas (3 filas y 3 columnas) cuadran; si pasas de 40 jugadas sin resolverlo, fallas'
    ]},
  'life_game': {
    zh: [
      '每个细胞看它周围 8 格：活细胞有 2~3 个活邻居就继续活，死细胞恰好 3 个活邻居就诞生',
      '点格子可以随时人工干预，加上或拿掉一个细胞',
      '撑满 60 代不灭绝算通关；中途全部死光就失败'
    ],
    en: [
      'Each cell looks at its 8 neighbours: a live cell with 2–3 live neighbours survives, a dead cell with exactly 3 is born',
      'Tap cells any time to interfere by hand — add one or remove one',
      'Survive 60 generations without dying out to clear it; if everything dies, you fail'
    ]
  ,
    de: [
      'Jede Zelle betrachtet ihre 8 Nachbarfelder: Eine lebende Zelle mit 2–3 lebenden Nachbarn überlebt, eine tote mit genau 3 lebenden Nachbarn wird geboren',
      'Tippe auf ein Feld, um jederzeit selbst einzugreifen – setze eine Zelle oder nimm eine weg',
      'Überstehe 60 Generationen ohne Aussterben, um das Level abzuschließen; stirbt zwischendurch alles aus, ist der Durchlauf vorbei'
    ],
    fr: [
      'Chaque cellule observe ses 8 cases voisines : une cellule vivante avec 2 à 3 voisines vivantes survit, une cellule morte avec exactement 3 voisines vivantes naît',
      'Touchez une case pour intervenir à tout moment, en ajoutant ou en retirant une cellule',
      'Tenez 60 générations sans extinction pour valider ; si tout meurt en route, c\'est perdu'
    ],
    es: [
      'Cada célula mira sus 8 casillas vecinas: una viva con 2 o 3 vecinas vivas sigue viva, y una muerta con exactamente 3 nace',
      'Puedes tocar casillas en cualquier momento para intervenir a mano: poner o quitar una célula',
      'Aguanta 60 generaciones sin extinguirte para superar el nivel; si todo muere antes, fallas'
    ]},
  'lock_pattern': {
    zh: [
      '3×3 一共九个点，系统先闪一遍图案，然后你来画出同样的图案',
      '必须按同样的顺序连，点错一个就结束',
      '连对 5 关算通关，图案会从 3 个点一路加到 7 个点'
    ],
    en: [
      'Nine dots in a 3×3 grid; the game flashes a pattern, then you draw the same one',
      'Follow the same order — one wrong dot ends the run',
      'Clear 5 rounds in a row, with the pattern growing from 3 dots all the way to 7'
    ]
  ,
    de: [
      'Neun Punkte in einem 3×3 Raster; das Spiel lässt ein Muster aufblitzen, dann zeichnest du dasselbe Muster',
      'Du musst in derselben Reihenfolge verbinden – ein falscher Punkt beendet den Durchlauf',
      'Schaffe 5 Runden in Folge, wobei das Muster von 3 Punkten bis auf 7 Punkte wächst'
    ],
    fr: [
      'Neuf points en 3×3 : le jeu fait d\'abord clignoter un motif, puis vous le reproduisez',
      'Il faut relier dans le même ordre — un seul point faux et la partie s\'arrête',
      'Réussissez 5 manches d\'affilée pour valider, le motif passant de 3 points jusqu\'à 7'
    ],
    es: [
      'Nueve puntos en una cuadrícula de 3×3: el juego te muestra un patrón y luego lo dibujas igual',
      'Hay que unirlos en el mismo orden; un punto equivocado y se acaba',
      'Supera 5 rondas seguidas y el patrón irá creciendo de 3 puntos hasta 7'
    ]},
  'mandelbrot': {
    zh: [
      '每一题给一张放大后的分形局部图，画面正中的 ＋ 就是那个待判定的点',
      '判断这个点是否属于曼德博集合（迭代不逃逸就属于）',
      '凭图形边缘的纹路判断 —— 越靠近边界越难'
    ],
    en: [
      'Each round shows a magnified slice of the fractal; the ＋ at the very centre marks the point in question',
      'Decide whether that point belongs to the Mandelbrot set (it does if the iteration never escapes)',
      'Judge by the texture around the edges — the closer to the boundary, the harder it gets'
    ]
  ,
    de: [
      'In jeder Aufgabe siehst du einen vergrößerten Ausschnitt des Fraktals; das ＋ genau in der Mitte markiert den Punkt, um den es geht',
      'Entscheide, ob dieser Punkt zur Mandelbrot-Menge gehört (er gehört dazu, wenn die Iteration nicht entkommt)',
      'Urteile nach dem Muster an den Rändern – je näher an der Grenze, desto schwieriger'
    ],
    fr: [
      'Chaque question montre un agrandissement d\'une portion de fractale ; le ＋ au centre de l\'image marque le point à évaluer',
      'Déterminez si ce point appartient à l\'ensemble de Mandelbrot (il y appartient si l\'itération ne s\'échappe pas)',
      'Jugez d\'après les motifs du bord de la figure — plus on approche de la frontière, plus c\'est dur'
    ],
    es: [
      'Cada ronda muestra un trozo ampliado del fractal; el ＋ del centro marca el punto que hay que juzgar',
      'Decide si ese punto pertenece al conjunto de Mandelbrot (sí, si la iteración nunca escapa)',
      'Fíjate en la trama de los bordes: cuanto más cerca del límite, más difícil'
    ]},
  'match3': {
    zh: [
      '点一个果子，再点它上下左右相邻的一个，两者交换位置',
      '交换后能连成 3 个以上同色才会生效并消掉，否则会换回去',
      '消掉后上方的果子落下补新，一次连消越多得分越高'
    ],
    en: [
      'Tap one fruit, then a neighbour above, below, left or right — the two swap places',
      'The swap only counts if it lines up three or more of a colour; otherwise it swaps back',
      'Cleared fruit drops in from above and chains score more the longer they run'
    ]
  ,
    de: [
      'Tippe eine Frucht an und dann eine benachbarte oben, unten, links oder rechts – die beiden tauschen die Plätze',
      'Der Tausch zählt nur, wenn dabei 3 oder mehr gleiche Früchte in eine Reihe kommen; sonst tauschen sie zurück',
      'Abgeräumte Früchte lassen von oben neue nachrutschen, und je länger eine Kette läuft, desto höher die Punktzahl'
    ],
    fr: [
      'Touchez un fruit, puis un voisin au-dessus, en dessous, à gauche ou à droite : les deux échangent leur place',
      'L\'échange ne compte que s\'il aligne 3 fruits ou plus de même couleur ; sinon ils reviennent en place',
      'Les fruits du dessus tombent pour combler les vides, et plus les enchaînements sont longs, plus le score grimpe'
    ],
    es: [
      'Toca una fruta y luego una de sus vecinas de arriba, abajo, izquierda o derecha: las dos cambian de sitio',
      'El cambio solo vale si alinea 3 o más del mismo color; si no, vuelven a su lugar',
      'Las frutas de arriba caen para rellenar, y cuantas más cadenas encadenas, más puntos'
    ]},
  'minesweeper': {
    zh: [
      '9×9 的雷区里埋着 10 颗雷，点格子翻开',
      '第一次点击一定安全，而且周围会自动留出一片空白',
      '数字表示它周围 8 格里有几颗雷，据此推断剩下的雷在哪'
    ],
    en: [
      'Ten mines hide in a 9×9 field — tap a cell to open it',
      'Your first tap is always safe and automatically clears an opening area around it',
      'A number tells how many of its 8 neighbours are mines; deduce where the rest sit'
    ],
    fr: [
      'Dix mines se cachent dans un champ 9×9 — touchez une case pour l\'ouvrir',
      'Votre premier toucher est toujours sûr et dégage automatiquement une zone autour',
      'Un chiffre indique combien de ses 8 voisines sont des mines ; déduisez où sont les autres'
    ],
    de: [
      'Zehn Minen verstecken sich in einem 9×9-Feld – tippe eine Zelle an, um sie zu öffnen',
      'Dein erster Tipp ist immer sicher und legt automatisch ein Umfeld frei',
      'Eine Zahl zeigt, wie viele der 8 Nachbarn Minen sind; schließe daraus auf die übrigen'
    ]
  ,
    es: [
      '10 minas se esconden en un campo de 9×9: toca una casilla para abrirla',
      'El primer toque siempre es seguro y despeja de golpe una zona alrededor',
      'El número indica cuántas de sus 8 vecinas son minas; con eso deduces dónde están las demás'
    ]},
  'peg_solitaire': {
    zh: [
      '点一颗棋子选中，再点同一条直线上隔一格的空位',
      '跳过去之后，被跳过的那颗棋子就拿掉',
      '全盘没有任何可跳的走法时结算；只剩 1 颗算通关'
    ],
    en: [
      'Tap a peg to select it, then tap an empty hole two steps away in the same line',
      'The peg hops over the peg next to it, and the peg it hopped over is removed',
      'The game settles when no jump remains; finish with exactly one peg to clear it'
    ]
  ,
    de: [
      'Tippe eine Figur an, um sie auszuwählen, dann ein leeres Loch zwei Schritte weiter auf derselben Linie',
      'Nach dem Sprung wird die übersprungene Figur entfernt',
      'Das Spiel wird abgerechnet, wenn kein Sprung mehr möglich ist; bleibst du mit genau 1 Figur übrig, ist das Level geschafft'
    ],
    fr: [
      'Touchez une pièce pour la sélectionner, puis un trou vide situé deux cases plus loin sur la même ligne',
      'La pièce saute par-dessus sa voisine, et la pièce survolée est retirée',
      'La partie se termine quand aucun saut n\'est possible ; terminez avec 1 seule pièce pour valider'
    ],
    es: [
      'Toca una ficha para seleccionarla y luego un hueco vacío dos pasos más allá en la misma línea',
      'Salta por encima de la ficha de al lado y esa ficha se retira',
      'La partida se resuelve cuando ya no queda ningún salto; termina con 1 sola ficha para superar el nivel'
    ]},
  'go9': {
    zh: [
      '9×9 的交叉点上落子（不是格子里），你执黑先行，AI 执白',
      '气就是上下左右相邻的空点；一块棋没气就会被提掉',
      '按中国规则数子，占地多的一方赢'
    ],
    en: [
      'Play on the 9×9 intersections (not the squares); you take black and move first, the AI plays white',
      'Liberties are the empty points next to a stone; a group with no liberties is captured',
      'Scoring follows Chinese rules — whoever holds more territory wins'
    ]
  ,
    de: [
      'Du setzt auf den Schnittpunkten des 9×9 Bretts (nicht in den Feldern); du spielst Schwarz und beginnst, die KI spielt Weiß',
      'Freiheiten sind die leeren Punkte direkt daneben; eine Gruppe ohne Freiheiten wird geschlagen',
      'Gezählt wird nach chinesischen Regeln – wer mehr Gebiet beherrscht, gewinnt'
    ],
    fr: [
      'Jouez sur les intersections d\'un plateau de 9×9 (pas dans les cases) ; vous avez les noirs et commencez, l\'IA a les blancs',
      'Les libertés sont les points vides voisins d\'une pierre ; un groupe sans liberté est capturé',
      'Le décompte suit les règles chinoises : le camp qui tient le plus de territoire gagne'
    ],
    es: [
      'Se juega en las intersecciones de un 9×9 (no en las casillas); llevas negras y sales tú, la IA juega blancas',
      'Las libertades son los puntos vacíos que tocan una piedra; un grupo sin libertades se captura',
      'Se cuenta con reglas chinas: gana quien domine más territorio'
    ]},
  'tetris': {
    zh: [
      '← → 左右移动，↻ 旋转，⤓ 速降；方块落到底就固定住',
      '一整行填满就会被消掉，消满 10 行算通关',
      '等级越高落得越快；方块堆到顶就失败'
    ],
    en: [
      '← → move sideways, ↻ rotates, ⤓ drops fast; a piece locks once it lands',
      'A completely filled row clears away — clear 10 rows to pass',
      'Higher levels fall faster; if the stack reaches the top, you fail'
    ]
  ,
    de: [
      '← → bewegt seitwärts, ↻ dreht, ⤓ lässt fallen; ein Block rastet ein, sobald er unten aufsetzt',
      'Eine vollständig gefüllte Reihe verschwindet – räume 10 Reihen ab, um das Level abzuschließen',
      'Je höher das Level, desto schneller fällt alles; stapelt sich der Turm bis oben, ist der Durchlauf vorbei'
    ],
    fr: [
      '← → déplace la pièce sur le côté, ↻ la fait pivoter, ⤓ la fait tomber d\'un coup ; elle se fige dès qu\'elle touche le fond',
      'Une ligne entièrement remplie disparaît — effacez 10 lignes pour valider',
      'Plus le niveau est élevé, plus ça tombe vite ; si la pile atteint le haut, c\'est perdu'
    ],
    es: [
      '← → mueve a los lados, ↻ gira, ⤓ baja rápido; la pieza se fija al tocar el fondo',
      'Una fila completa desaparece: elimina 10 filas para pasar',
      'Cuanto más alto el nivel, más rápido caen; si la pila llega arriba, fallas'
    ]},
  'snake': {
    zh: [
      '蛇每 200ms 自动走一格，滑动棋盘或点方向键来转向',
      '吃到食物身体就变长一格',
      '吃满目标个数的食物算通关；撞墙或咬到自己就结束'
    ],
    en: [
      'The snake advances one cell every 200 ms — swipe the board or tap an arrow to turn',
      'Eating food makes it one segment longer',
      'Eat the target number of food items to clear it; hitting a wall or your own body ends the run'
    ]
  ,
    de: [
      'Die Schlange rückt alle 200 ms ein Feld vor – wische über das Spielfeld oder tippe auf eine Richtungstaste, um zu lenken',
      'Frisst sie Futter, wird sie um ein Feld länger',
      'Iss die vorgegebene Anzahl an Futter, um das Level abzuschließen; ein Zusammenstoß mit der Wand oder mit sich selbst beendet den Durchlauf'
    ],
    fr: [
      'Le serpent avance d\'une case toutes les 200 ms — balayez le plateau ou touchez une flèche pour tourner',
      'Manger un aliment allonge le corps d\'un segment',
      'Mangez le nombre d\'aliments visé pour valider ; heurter un mur ou se mordre met fin à la partie'
    ],
    es: [
      'La serpiente avanza una casilla cada 200 ms: desliza el tablero o toca las flechas para girar',
      'Comer hace que crezca una casilla',
      'Come el número de alimentos indicado para superar el nivel; si chocas con el muro o contigo misma, se acaba'
    ]},
  'pong': {
    zh: [
      '手指在球场上上下拖动，移动左边的球拍',
      '右边的球拍由电脑控制，它会跟着球走',
      '你先拿到 5 分算通关；电脑先到 5 分就失败'
    ],
    en: [
      'Drag up and down on the court to move your left paddle',
      'The right paddle is computer-controlled and tracks the ball',
      'Reach 5 points first to clear it; if the computer gets to 5 first, you fail'
    ]
  ,
    de: [
      'Ziehe mit dem Finger auf dem Spielfeld nach oben und unten, um den linken Schläger zu bewegen',
      'Der rechte Schläger wird vom Computer gesteuert und folgt dem Ball',
      'Erreiche als Erster 5 Punkte, um das Level abzuschließen; kommt der Computer zuerst auf 5, ist der Durchlauf vorbei'
    ],
    fr: [
      'Faites glisser votre doigt de haut en bas sur le terrain pour déplacer la raquette de gauche',
      'La raquette de droite est contrôlée par l\'ordinateur et suit la balle',
      'Atteignez 5 points le premier pour valider ; si l\'ordinateur arrive à 5 avant, c\'est perdu'
    ],
    es: [
      'Arrastra el dedo arriba y abajo por la pista para mover tu pala de la izquierda',
      'La pala de la derecha la controla el ordenador y sigue la bola',
      'Supera el nivel si llegas primero a 5 puntos; si el ordenador llega antes a 5, fallas'
    ]},
  'tic_tac_toe': {
    zh: [
      '你执 ✕ 先下，电脑执 ○，点空格落子',
      '电脑用极小化极大算法（minimax）应对 —— 它不会犯错',
      '你先连成三子算通关；电脑连成或平局都算这一局没赢'
    ],
    en: [
      'You play ✕ and move first, the computer plays ○ — tap an empty square',
      'The computer answers with minimax, so it never makes a mistake',
      'Line up three first to clear it; a computer win or a draw counts as a loss'
    ]
  ,
    de: [
      'Du spielst ✕ und beginnst, der Computer spielt ○ – tippe ein leeres Feld an, um zu setzen',
      'Der Computer antwortet mit Minimax und macht deshalb keinen Fehler',
      'Bringe zuerst drei in eine Reihe, um das Level abzuschließen; ein Sieg des Computers oder ein Unentschieden zählt als verlorene Runde'
    ],
    fr: [
      'Vous jouez ✕ et commencez, l\'ordinateur joue ○ — touchez une case vide pour poser',
      'L\'ordinateur répond avec l\'algorithme minimax, il ne commet aucune erreur',
      'Alignez trois ✕ en premier pour valider ; une victoire de l\'ordinateur ou un match nul compte comme une manche perdue'
    ],
    es: [
      'Tú juegas con ✕ y sales primero, el ordenador con ○: toca una casilla vacía para poner',
      'El ordenador responde con minimax, así que no comete errores',
      'Supera el nivel si alineas tres primero; si gana el ordenador o hay empate, esta partida no cuenta como victoria'
    ]},
  'slide15': {
    zh: [
      '4×4 的格子里放着 1~15，右下角留空',
      '点空格旁边的一块就能把它滑进空位',
      '把 1~15 按顺序归位、右下角还是空，就算通关'
    ],
    en: [
      'Fifteen numbered tiles sit in a 4×4 grid with the bottom-right corner empty',
      'Tap a tile next to the gap to slide it into the space',
      'Get 1–15 back in order with the gap still in the corner to clear it'
    ]
  ,
    de: [
      'In einem 4×4 Raster liegen die Zahlen 1–15, die rechte untere Ecke bleibt leer',
      'Tippe eine Kachel neben dem Loch an, um sie in den freien Platz zu schieben',
      'Bringe 1–15 wieder in die richtige Reihenfolge und lass die Ecke unten rechts leer, dann ist das Level geschafft'
    ],
    fr: [
      'Les nombres 1 à 15 occupent une grille de 4×4, le coin inférieur droit reste vide',
      'Touchez une tuile voisine du trou pour la faire glisser dedans',
      'Remettez 1 à 15 dans l\'ordre avec le trou toujours dans le coin pour valider'
    ],
    es: [
      '15 fichas numeradas del 1 al 15 ocupan una cuadrícula de 4×4 y la esquina inferior derecha queda vacía',
      'Toca una ficha junto al hueco para deslizarla al espacio',
      'Coloca del 1 al 15 en orden con el hueco aún en la esquina y superas el nivel'
    ]},
  'sokoban': {
    zh: [
      '箱子只能推、不能拉，走到箱子旁边朝它的方向走就能推一格',
      '目标是把所有箱子都推到标记点上',
      '一关全部箱子归位就过关，可以接着打下一关'
    ],
    en: [
      'Boxes can only be pushed, never pulled — walk up to one and step toward it to shove it along',
      'Your goal is to get every box onto a marked spot',
      'Put all boxes in place and the level is done; then the next one begins'
    ]
  ,
    de: [
      'Kisten lassen sich nur schieben, nie ziehen – geh neben eine Kiste und mach einen Schritt in ihre Richtung, um sie um ein Feld zu schieben',
      'Das Ziel ist, alle Kisten auf die markierten Punkte zu schieben',
      'Sind alle Kisten an ihrem Platz, ist das Level geschafft, und das nächste beginnt'
    ],
    fr: [
      'Les caisses se poussent, elles ne se tirent pas : approchez-vous et avancez dans leur direction pour les décaler d\'une case',
      'L\'objectif est de pousser toutes les caisses sur les points marqués',
      'Une fois toutes les caisses en place, le niveau est réussi et vous passez au suivant'
    ],
    es: [
      'Las cajas solo se empujan, nunca se tiran: acércate a una y camina hacia ella para empujarla una casilla',
      'El objetivo es llevar todas las cajas a las marcas',
      'Cuando todas las cajas queden en su sitio, el nivel está resuelto y pasas al siguiente'
    ]},
  'reversi': {
    zh: [
      '你执黑先行，落子后把同一条线上被夹住的全部白子翻成黑子',
      '必须能夹住对方的子才能落，无处可下就自动跳过',
      '双方都无处可下（或棋盘下满）时数子，黑多算通关'
    ],
    en: [
      'You play black and move first; a move flips every white piece caught in a line between yours',
      'You may only play where you trap something — if you have no legal move, you pass',
      'When neither side can move (or the board fills), count: more black means you clear it'
    ]
  ,
    de: [
      'Du spielst Schwarz und beginnst; mit jedem Zug drehst du alle weißen Figuren um, die auf einer Linie zwischen deinen eingeklemmt sind',
      'Du darfst nur setzen, wo du etwas einklemmst – hast du keinen gültigen Zug, wirst du automatisch übersprungen',
      'Kann keine Seite mehr setzen (oder ist das Spielfeld voll), wird gezählt; mehr Schwarz bedeutet, du hast das Level geschafft'
    ],
    fr: [
      'Vous avez les noirs et commencez ; après chaque coup, toutes les pièces blanches prises en sandwich sur une ligne deviennent noires',
      'Vous ne pouvez jouer que si vous encerclez des pièces adverses ; sans coup possible, vous passez votre tour',
      'Quand aucun des deux camps ne peut jouer (ou que le plateau est plein), on compte : plus de noirs et le niveau est validé'
    ],
    es: [
      'Llevas negras y sales tú; tras poner, todas las blancas atrapadas en una línea se vuelven negras',
      'Solo puedes poner donde atrapes algo; si no tienes jugada legal, pasas turno',
      'Cuando ninguno de los dos puede jugar (o el tablero se llena) se cuenta: con más negras superas el nivel'
    ]},
  'sudoku_hex': {
    zh: [
      '网格随难度 4×4 / 6×6 / 8×8；每行、每列都要出现 1~N 且不重复',
      '每个粗线宫里的数字也不能重复',
      '点空格选中再点下方数字填入，点「✕」擦除；失误满 5 次就失败'
    ],
    en: [
      'The grid is 4×4 / 6×6 / 8×8 depending on difficulty; every row and column must contain 1–N with no repeats',
      'Each thick-lined box must also contain the digits without repeats',
      'Tap a cell then a digit below to fill it, or ✕ to erase; five mistakes and you fail'
    ]
  ,
    de: [
      'Das Raster ist je nach Schwierigkeit 4×4 / 6×6 / 8×8; in jeder Zeile und jeder Spalte müssen 1–N vorkommen, ohne Wiederholung',
      'Auch in jedem fett umrandeten Kasten dürfen sich die Zahlen nicht wiederholen',
      'Tippe ein Feld an, um es auszuwählen, dann unten eine Zahl zum Einsetzen oder „✕“ zum Löschen; nach 5 Fehlern ist der Durchlauf vorbei'
    ],
    fr: [
      'La grille est en 4×4 / 6×6 / 8×8 selon la difficulté ; chaque ligne et chaque colonne doit contenir 1 à N sans répétition',
      'Chaque région délimitée par un trait épais doit aussi contenir les chiffres sans répétition',
      'Touchez une case puis un chiffre en dessous pour le placer, ou ✕ pour effacer ; 5 erreurs et c\'est perdu'
    ],
    es: [
      'La cuadrícula es 4×4 / 6×6 / 8×8 según la dificultad; cada fila y cada columna deben tener del 1 al N sin repetir',
      'Tampoco se puede repetir un número dentro de cada caja de líneas gruesas',
      'Toca una casilla, toca un número de abajo y lo rellenas; con ✕ borras; con 5 fallos pierdes'
    ]},
  'wordle': {
    zh: [
      '猜一个 5 个字母的英文单词，一共 5 次机会',
      '用屏幕键盘输入后点 ⏎ 提交',
      '绿色 = 字母和位置都对，黄色 = 字母对但位置错，灰色 = 这个词里没有它'
    ],
    en: [
      'Guess a five-letter English word, with five tries in total',
      'Type it on the on-screen keyboard and press ⏎',
      'Green means right letter in the right spot, yellow means right letter in the wrong spot, grey means the word has no such letter'
    ]
  ,
    de: [
      'Errate ein englisches Wort mit 5 Buchstaben – du hast insgesamt 5 Versuche',
      'Gib es über die Bildschirmtastatur ein und tippe auf ⏎ zum Absetzen',
      'Grün heißt richtiger Buchstabe an der richtigen Stelle, Gelb richtiger Buchstabe an der falschen Stelle, Grau kommt der Buchstabe nicht vor'
    ],
    fr: [
      'Devinez un mot anglais de 5 lettres, avec 5 essais au total',
      'Tapez-le sur le clavier à l\'écran puis touchez ⏎ pour valider',
      'Vert = bonne lettre à la bonne place, jaune = bonne lettre à la mauvaise place, gris = cette lettre n\'est pas dans le mot'
    ],
    es: [
      'Adivina una palabra inglesa de 5 letras, con 5 intentos en total',
      'Escríbela en el teclado de la pantalla y pulsa ⏎ para enviarla',
      'Verde = letra y posición correctas, amarillo = letra correcta en posición equivocada, gris = esa letra no está en la palabra'
    ]},
  'schulte': {
    zh: [
      '一张方格里打乱排着 1~25，你要按 1 到 25 的顺序依次点',
      '点错会闪红，用时会被记录',
      '点完最后一个数算通关'
    ],
    en: [
      'The numbers 1–25 are scattered across a grid; tap them in order from 1 to 25',
      'A wrong tap flashes red, and your time is recorded',
      'Tap the final number to clear it'
    ]
  ,
    de: [
      'In einem Raster liegen die Zahlen 1–25 durcheinander; tippe sie der Reihe nach von 1 bis 25 an',
      'Ein Fehltipp blitzt rot auf, und deine Zeit wird festgehalten',
      'Tippe die letzte Zahl an, um das Level abzuschließen'
    ],
    fr: [
      'Les nombres 1 à 25 sont dispersés dans une grille ; touchez-les dans l\'ordre, de 1 à 25',
      'Une mauvaise touche clignote en rouge, et votre temps est enregistré',
      'Touchez le dernier nombre pour valider le niveau'
    ],
    es: [
      'Los números del 1 al 25 están desordenados en una cuadrícula; tócalos en orden del 1 al 25',
      'Un toque equivocado parpadea en rojo y se registra tu tiempo',
      'Toca el último número para superar el nivel'
    ]},
  'simon_says': {
    zh: [
      '四个色块会依次亮起，你要按同样的顺序点回去',
      '每过一关，序列就加长一位',
      '按错一次就失败；撑到第 12 关算通关'
    ],
    en: [
      'Four coloured pads light up one after another — tap them back in the same order',
      'Each round you pass adds one more step to the sequence',
      'One wrong tap ends the run; survive to round 12 to clear it'
    ]
  ,
    de: [
      'Vier Farbfelder leuchten nacheinander auf – tippe sie in derselben Reihenfolge zurück',
      'Mit jeder geschafften Runde wird die Folge um einen Schritt länger',
      'Ein Fehltipp beendet den Durchlauf; überstehe bis Runde 12, um das Level abzuschließen'
    ],
    fr: [
      'Quatre pastilles colorées s\'allument l\'une après l\'autre — touchez-les dans le même ordre',
      'Chaque manche réussie allonge la séquence d\'un pas',
      'Une seule erreur et c\'est perdu ; tenez jusqu\'à la manche 12 pour valider'
    ],
    es: [
      'Cuatro pastillas de color se encienden una tras otra: tócalas de vuelta en el mismo orden',
      'Cada ronda superada añade un paso más a la secuencia',
      'Un toque equivocado termina la partida; aguanta hasta la ronda 12 para superar el nivel'
    ]},
  'solitaire': {
    zh: [
      '7 列牌堆要按「颜色相反、点数递减」的方式叠放',
      '空出来的列只能放 K',
      '52 张牌全部进基础堆算通关；没牌可翻又无处可放就失败'
    ],
    en: [
      'The seven columns build down in alternating colours',
      'Only a King may move into an empty column',
      'Get all 52 cards onto the foundations to clear it; if you can neither flip nor move, you fail'
    ]
  ,
    de: [
      'Die 7 Stapel werden abwechselnd in der Farbe und absteigend im Wert aufgebaut',
      'In eine leere Spalte darf nur ein K gelegt werden',
      'Bringe alle 52 Karten auf die Fundamentstapel, um das Level abzuschließen; kannst du weder aufdecken noch legen, ist der Durchlauf vorbei'
    ],
    fr: [
      'Les 7 colonnes se construisent en ordre décroissant et en couleurs alternées',
      'Seul un Roi peut aller dans une colonne vide',
      'Placez les 52 cartes sur les fondations pour valider ; si vous ne pouvez ni retourner ni jouer, c\'est perdu'
    ],
    es: [
      'Las 7 columnas se construyen hacia abajo alternando colores',
      'Solo un K puede ocupar una columna vacía',
      'Sube las 52 cartas a las bases para superar el nivel; si no puedes ni girar ni mover, fallas'
    ]},
  'memory': {
    zh: [
      '一次翻两张牌，牌面用 emoji 表示',
      '两张图案相同就保留翻开，不同就翻回去',
      '全部配成对算通关'
    ],
    en: [
      'Flip two cards at a time; the faces are emoji',
      'Matching pairs stay face up, mismatches flip back',
      'Pair up every card to clear it'
    ]
  ,
    de: [
      'Decke zwei Karten auf einmal auf; die Bilder sind Emojis',
      'Zwei gleiche Bilder bleiben offen liegen, unterschiedliche werden wieder umgedreht',
      'Finde alle Paare, um das Level abzuschließen'
    ],
    fr: [
      'Retournez deux cartes à la fois ; les faces sont des emoji',
      'Les paires identiques restent visibles, les autres se retournent',
      'Associez toutes les cartes pour valider le niveau'
    ],
    es: [
      'Voltea dos cartas a la vez; las caras son emoji',
      'Las parejas iguales se quedan boca arriba y las que no coinciden se vuelven a girar',
      'Empareja todas las cartas para superar el nivel'
    ]},
  'nim': {
    zh: [
      '三堆石子，分别有 3、5、7 颗；轮流从任意一堆拿走任意多颗',
      '点第 k 颗石子 = 从这一堆拿走 k 颗',
      '谁拿走最后一颗谁就输 —— 让 AI 拿走最后一颗算通关'
    ],
    en: [
      'Three piles of 3, 5 and 7 stones; take turns removing any number from any single pile',
      'Tapping the k-th stone takes k stones from that pile',
      'Whoever takes the last stone loses — make the AI take it to clear the round'
    ]
  ,
    de: [
      'Drei Haufen mit 3, 5 und 7 Steinen; abwechselnd nimmst du beliebig viele aus einem beliebigen Haufen',
      'Der k-te Stein getippt bedeutet: nimm k Steine aus diesem Haufen',
      'Wer den letzten Stein nimmt, verliert – bring die KI dazu, den letzten Stein zu nehmen, um das Level abzuschließen'
    ],
    fr: [
      'Trois tas de 3, 5 et 7 pierres ; à tour de rôle, retirez-en autant que vous voulez d\'un seul tas',
      'Toucher la k-ième pierre revient à retirer k pierres de ce tas',
      'Celui qui prend la dernière pierre perd — faites en sorte que l\'IA la prenne pour valider'
    ],
    es: [
      'Tres montones de 3, 5 y 7 piedras; por turnos quitas las que quieras de un solo montón',
      'Tocar la piedra k-ésima = quitar k piedras de ese montón',
      'Quien se lleve la última piedra pierde: haz que la IA se la lleve para superar la ronda'
    ]},
  'phonetic_guess': {
    zh: [
      '给一个国际音标，从 4 个单词里选出对应的那一个',
      '题数随难度变化（普通 8 题）',
      '答对 6 题以上算通关'
    ],
    en: [
      'You are shown a phonetic transcription — pick the matching word from four',
      'The number of questions scales with difficulty (8 on Normal)',
      'Clear it with at least 6 correct'
    ]
  ,
    de: [
      'Du siehst eine Lautschrift (IPA) – wähle aus 4 Wörtern das passende aus',
      'Die Zahl der Aufgaben hängt vom Schwierigkeitsgrad ab (normal 8)',
      'Schaffe mindestens 6 richtige Antworten, um das Level abzuschließen'
    ],
    fr: [
      'Une transcription phonétique vous est donnée : choisissez le mot correspondant parmi 4 mots',
      'Le nombre de questions varie selon la difficulté (8 en mode Normal)',
      'Répondez correctement à au moins 6 questions pour valider le niveau'
    ],
    es: [
      'Te muestran una transcripción fonética: elige la palabra que corresponde entre 4',
      'El número de preguntas cambia con la dificultad (8 en Normal)',
      'Supera el nivel con 6 o más aciertos'
    ]},
  'sieve_visualizer': {
    zh: [
      '看埃拉托斯特尼筛怎么把素数筛出来',
      '找到最小的未划掉数 p（它就是素数），把从 p² 起的倍数一个个划掉',
      'p² 超过 100 就收工；筛完算通关，积分按找出的素数个数给'
    ],
    en: [
      'Watch the Sieve of Eratosthenes uncover the primes',
      'Find the smallest unmarked number p (that is a prime), then cross out its multiples from p² upward',
      'Stop once p² passes 100; finishing clears it, and your score counts the primes found'
    ]
  ,
    de: [
      'Sieh zu, wie das Sieb des Eratosthenes die Primzahlen herausfiltert',
      'Finde die kleinste noch nicht durchgestrichene Zahl p (sie ist eine Primzahl) und streiche ihre Vielfachen ab p² einzeln durch',
      'Ist p² größer als 100, ist Schluss; wer fertig siebt, schließt das Level ab, und die Punktzahl richtet sich nach der Zahl der gefundenen Primzahlen'
    ],
    fr: [
      'Voyez comment le crible d\'Ératosthène fait apparaître les nombres premiers',
      'Trouvez le plus petit nombre non barré p (c\'est un nombre premier), puis barrez ses multiples à partir de p²',
      'Arrêtez-vous dès que p² dépasse 100 ; terminer le crible valide le niveau, et votre score correspond au nombre de nombres premiers trouvés'
    ],
    es: [
      'Mira cómo la criba de Eratóstenes va sacando los primos',
      'Encuentra el menor número sin tachar p (ese es primo) y tacha sus múltiplos desde p² en adelante',
      'Se para cuando p² pasa de 100; al terminar la criba superas el nivel y la puntuación cuenta los primos hallados'
    ]},
  'snake_3d': {
    zh: [
      '3 层 × 4×4 共 48 格的立体盒子，用上下左右移动，另有「升层 / 降层」两个键',
      '吃到食物身体变长',
      '长到 8 节算通关；撞墙或咬到自己就失败'
    ],
    en: [
      'A 3D box of 3 layers × 4×4 (48 cells); move with up/down/left/right plus two extra keys to rise or drop a layer',
      'Eating food makes you longer',
      'Reach 8 segments to clear it; hitting a wall or yourself ends the run'
    ]
  ,
    de: [
      'Ein räumlicher Kasten aus 3 Ebenen × 4×4, also 48 Feldern; bewegt wird mit oben/unten/links/rechts, dazu kommen zwei Tasten zum Auf- und Absteigen einer Ebene',
      'Frisst du Futter, wird der Körper länger',
      'Erreiche 8 Segmente, um das Level abzuschließen; ein Stoß gegen die Wand oder in den eigenen Körper beendet den Durchlauf'
    ],
    fr: [
      'Une boîte 3D de 3 couches × 4×4, soit 48 cases ; déplacez-vous avec haut, bas, gauche, droite, plus deux touches pour monter ou descendre d\'une couche',
      'Manger de la nourriture allonge votre corps',
      'Atteignez 8 segments pour valider le niveau ; toucher un mur ou vous mordre met fin à la partie'
    ],
    es: [
      'Una caja 3D de 3 capas × 4×4, 48 casillas; se mueve con arriba/abajo/izquierda/derecha y hay dos teclas más para subir o bajar de capa',
      'Comer hace que la serpiente crezca',
      'Llega a 8 segmentos para superar el nivel; si chocas con el muro o contigo misma, fallas'
    ]},
  'sorting_visualizer': {
    zh: [
      '12 根柱子随机高低，选一个算法（冒泡 / 插入 / 选择 / 快速）',
      '自动或单步播放每一次「比较」与「交换」—— 橙色是正在比，绿色是已排好',
      '整列排好算通关；比较和交换次数越少分越高'
    ],
    en: [
      'Twelve bars of random height — pick an algorithm (bubble, insertion, selection or quick)',
      'Play back each comparison and swap, automatically or step by step; orange is being compared, green is sorted',
      'Fully sorted clears it, and fewer comparisons and swaps score higher'
    ]
  ,
    de: [
      '12 Balken in zufälliger Höhe – wähle einen Algorithmus (Bubble / Insertion / Selection / Quick)',
      'Jeder Vergleich und jeder Tausch wird abgespielt, automatisch oder Schritt für Schritt – orange heißt gerade im Vergleich, grün heißt schon sortiert',
      'Ist die ganze Reihe sortiert, ist das Level abgeschlossen; je weniger Vergleiche und Tauschvorgänge, desto höher die Punktzahl'
    ],
    fr: [
      '12 barres de hauteurs aléatoires : choisissez un algorithme (bulles, insertion, sélection ou rapide)',
      'Rejouez chaque comparaison et chaque échange, en automatique ou pas à pas — l\'orange signale une comparaison en cours, le vert une barre déjà triée',
      'Tout trier valide le niveau ; moins il y a de comparaisons et d\'échanges, plus le score est élevé'
    ],
    es: [
      '12 columnas de alturas al azar: elige un algoritmo (burbuja, inserción, selección o rápida)',
      'Reproduce cada comparación e intercambio, automático o paso a paso: naranja es lo que se compara, verde lo ya ordenado',
      'Con toda la fila ordenada superas el nivel, y cuantas menos comparaciones e intercambios, más puntos'
    ]},
  'spider_solitaire': {
    zh: [
      '8 副黑桃 A~K 共 104 张牌，铺成 10 列',
      '可以整段搬「点数递减」的正面牌，放到比它大一点的牌上；空列能放任意牌',
      '集齐 K→A 一整组就自动收走；收满本档组数算通关'
    ],
    en: [
      'Eight decks of spades, A to K, 104 cards laid out in 10 columns',
      'Move any run of descending face-up cards onto one rank higher; an empty column takes anything',
      'A complete K→A run is collected automatically — collect the required number of runs to clear it'
    ]
  ,
    de: [
      '8 Spaten-Decks von A bis K, also 104 Karten, in 10 Spalten ausgelegt',
      'Ein ganzer Stapel absteigender offener Karten lässt sich als Block auf eine um eins höhere Karte legen; auf eine leere Spalte passt jede Karte',
      'Eine vollständige Folge K→A wird automatisch eingesammelt; sammle die für diese Stufe nötige Zahl an Folgen ein, um das Level abzuschließen'
    ],
    fr: [
      '8 jeux de pique, de A~K, soit 104 cartes étalées en 10 colonnes',
      'Vous pouvez déplacer une suite de cartes face visible en ordre décroissant sur une carte d\'un rang supérieur ; une colonne vide accepte n\'importe quelle carte',
      'Une suite complète K→A est ramassée automatiquement ; ramassez le nombre de suites demandé pour valider le niveau'
    ],
    es: [
      '8 barajas de picas, del A al K, 104 cartas repartidas en 10 columnas',
      'Puedes mover una secuencia descendente de cartas boca arriba sobre una carta una unidad mayor; en una columna vacía cabe cualquier carta',
      'Cuando juntas un grupo completo de K→A se recoge solo; reúne los grupos que pide tu dificultad para superar el nivel'
    ]},
  'akari': {
    zh: [
      '灯的照亮范围是自己所在格，并向上下左右直照，遇到黑墙就停',
      '两盏灯不能互相照到（中间必须有墙挡着）',
      '墙上的数字 = 紧挨着它的灯数，必须刚好相等；所有空格都被照亮、数字全满足算通关，违规满 8 次失败'
    ],
    en: [
      'A lamp lights its own cell and shines straight up, down, left and right until a black wall blocks it',
      'Two lamps may never see each other — a wall must sit between them',
      'A wall’s number must equal exactly how many lamps touch it; light every empty cell and satisfy every number to clear it; eight violations and you fail'
    ]
  ,
    de: [
      'Eine Lampe leuchtet ihr eigenes Feld und strahlt gerade nach oben, unten, links und rechts, bis eine schwarze Wand sie stoppt',
      'Zwei Lampen dürfen sich nie gegenseitig anleuchten (zwischen ihnen muss eine Wand stehen)',
      'Eine Zahl an einer Wand gibt an, wie viele Lampen direkt daran angrenzen, und muss genau stimmen; sind alle leeren Felder beleuchtet und alle Zahlen erfüllt, ist das Level abgeschlossen; nach 8 Regelverstößen ist der Durchlauf vorbei'
    ],
    fr: [
      'Une lampe éclaire sa propre case et projette sa lumière tout droit vers le haut, le bas, la gauche et la droite, jusqu\'à ce qu\'un mur noir l\'arrête',
      'Deux lampes ne peuvent jamais se voir — un mur doit les séparer',
      'Le nombre inscrit sur un mur indique combien de lampes le touchent et doit être exactement respecté ; éclairez toutes les cases vides et respectez tous les nombres pour valider le niveau ; 8 infractions et vous échouez'
    ],
    es: [
      'Una lámpara ilumina su propia casilla y brilla en línea recta hacia arriba, abajo, izquierda y derecha hasta que la corta un muro negro',
      'Dos lámparas no pueden verse entre sí: tiene que haber un muro en medio',
      'El número del muro es el número exacto de lámparas que lo tocan; ilumina todas las casillas vacías y cumple todos los números para superar el nivel; con 8 infracciones pierdes'
    ]},
  'binary_puzzle': {
    zh: [
      '6×6 的盘，每格填 0 或 1',
      '每行、每列都要正好有 3 个 0 和 3 个 1',
      '任何一行或一列都不能出现连续三个相同的数'
    ],
    en: [
      'A 6×6 grid where every cell holds a 0 or a 1',
      'Each row and column must contain exactly three 0s and three 1s',
      'No row or column may contain three identical digits in a row'
    ]
  ,
    de: [
      'Ein 6×6 Spielfeld, in jedes Feld kommt eine 0 oder eine 1',
      'Jede Zeile und jede Spalte muss genau 3-mal 0 und 3-mal 1 enthalten',
      'In keiner Zeile und keiner Spalte dürfen drei gleiche Ziffern direkt hintereinander stehen'
    ],
    fr: [
      'Un plateau 6×6 où chaque case contient 0 ou 1',
      'Chaque ligne et chaque colonne doivent contenir exactement 3 zéros et 3 uns',
      'Aucune ligne ni colonne ne peut contenir 3 chiffres identiques consécutifs'
    ],
    es: [
      'Una cuadrícula de 6×6 donde cada casilla lleva un 0 o un 1',
      'Cada fila y cada columna deben tener exactamente 3 «0» y 3 «1»',
      'Ninguna fila ni columna puede tener 3 dígitos iguales seguidos'
    ]},
  'bridges': {
    zh: [
      '同一行或同一列上的两个岛才能连桥，中间不能有别的岛',
      '两座岛之间最多 2 座桥，桥也不能交叉',
      '岛上的数字 = 连到它的桥数，必须刚好相等；全部满足且所有岛连成一片算通关'
    ],
    en: [
      'Only two islands in the same row or column can be bridged, with no other island between them',
      'At most two bridges may join a pair, and bridges never cross',
      'An island’s number must equal exactly how many bridges reach it; satisfy all of them and keep every island connected to clear it'
    ]
  ,
    de: [
      'Nur zwei Inseln in derselben Zeile oder Spalte lassen sich mit einer Brücke verbinden, und dazwischen darf keine andere Insel liegen',
      'Zwischen zwei Inseln passen höchstens 2 Brücken, und Brücken dürfen sich nicht kreuzen',
      'Die Zahl auf einer Insel nennt ihre Brückenzahl und muss genau stimmen; sind alle erfüllt und hängen alle Inseln zusammen, ist das Level abgeschlossen'
    ],
    fr: [
      'Seules deux îles situées sur la même ligne ou la même colonne peuvent être reliées, sans autre île entre elles',
      'Au maximum 2 ponts entre deux îles, et les ponts ne se croisent jamais',
      'Le nombre sur une île donne le nombre de ponts qui la rejoignent et doit être exactement respecté ; satisfaites-les tous et gardez toutes les îles reliées pour valider le niveau'
    ],
    es: [
      'Solo se pueden tender puentes entre dos islas de la misma fila o columna, sin otra isla en medio',
      'Entre dos islas caben como mucho 2 puentes, y los puentes no se cruzan',
      'El número de una isla es el número exacto de puentes que llegan a ella; cumple todos y deja todas las islas conectadas para superar el nivel'
    ]},
  'color_flood': {
    zh: [
      '左上角是「洪水」起点，每步选一种颜色',
      '与左上角连通的一整块会被染成那个颜色',
      '在步数上限内把整盘染成同一个颜色算通关；步数用尽还没统一就失败'
    ],
    en: [
      'The flood starts in the top-left corner; each move you pick a colour',
      'Everything connected to the top-left region turns that colour',
      'Unify the whole board within the move limit to clear it; run out of moves and you fail'
    ]
  ,
    de: [
      'Oben links startet die „Flut“, und in jedem Zug wählst du eine Farbe',
      'Der ganze mit oben links verbundene Block wird in dieser Farbe eingefärbt',
      'Färbe das ganze Spielfeld innerhalb des Zuglimits einfarbig, um das Level abzuschließen; sind die Züge aufgebraucht und ist es noch nicht einfarbig, ist der Durchlauf vorbei'
    ],
    fr: [
      'Le coin supérieur gauche est le point de départ de « l\'inondation » ; à chaque coup, choisissez une couleur',
      'Toute la zone reliée au coin supérieur gauche prend cette couleur',
      'Unifiez tout le plateau en une seule couleur dans la limite de coups pour valider le niveau ; si vous épuisez vos coups sans y parvenir, vous échouez'
    ],
    es: [
      'La inundación arranca en la esquina superior izquierda y en cada jugada eliges un color',
      'Todo el bloque conectado con la esquina superior izquierda se tiñe de ese color',
      'Unifica el tablero entero en un solo color dentro del límite de jugadas para superar el nivel; si se agotan, fallas'
    ]},
  'crown': {
    zh: [
      '每行、每列、每个同色分区里都各放恰好一个皇冠',
      '任意两个皇冠不能相邻 —— 上下左右和斜角都不行',
      '全部要求满足算通关'
    ],
    en: [
      'Every row, every column and every coloured region holds exactly one crown',
      'No two crowns may touch, not even diagonally',
      'Satisfy all of it to clear the board'
    ]
  ,
    de: [
      'In jede Zeile, jede Spalte und jede gleichfarbige Region kommt genau eine Krone',
      'Zwei Kronen dürfen nie nebeneinander liegen – nicht waagerecht, nicht senkrecht und nicht diagonal',
      'Sind alle Vorgaben erfüllt, ist das Level abgeschlossen'
    ],
    fr: [
      'Chaque ligne, chaque colonne et chaque région de couleur contient exactement une couronne',
      'Deux couronnes ne peuvent jamais se toucher, ni par un côté ni en diagonale',
      'Respectez toutes ces conditions pour valider le niveau'
    ],
    es: [
      'Cada fila, cada columna y cada región de color llevan exactamente una corona',
      'Dos coronas no pueden tocarse: ni en vertical, ni en horizontal, ni en diagonal',
      'Cumple todo para superar el nivel'
    ]},
  'dominosa': {
    zh: [
      '点两个相邻的格子，把它们配成一块骨牌',
      '每种点数组合（0-0 到 3-3，共 10 种）只能用一次',
      '铺满棋盘且 10 种骨牌各不相同算通关；步数用尽就失败'
    ],
    en: [
      'Tap two adjacent cells to pair them into a domino',
      'Each number pair (0-0 through 3-3, ten kinds in all) may be used only once',
      'Cover the board using all ten different pairs to clear it; run out of moves and you fail'
    ]
  ,
    de: [
      'Tippe zwei benachbarte Felder an, um sie zu einem Dominostein zu paaren',
      'Jede Zahlenkombination (0-0 bis 3-3, insgesamt 10 Arten) darf nur einmal vorkommen',
      'Bedecke das ganze Spielfeld mit 10 verschiedenen Steinen, um das Level abzuschließen; sind die Züge aufgebraucht, ist der Durchlauf vorbei'
    ],
    fr: [
      'Touchez deux cases adjacentes pour les associer en un domino',
      'Chaque combinaison de nombres (de 0-0 à 3-3, 10 en tout) ne peut servir qu\'une seule fois',
      'Couvrez le plateau avec les 10 paires différentes pour valider le niveau ; si vous épuisez vos coups, vous échouez'
    ],
    es: [
      'Toca dos casillas contiguas para emparejarlas en una ficha de dominó',
      'Cada combinación de números (de 0-0 a 3-3, 10 en total) solo se puede usar una vez',
      'Cubre el tablero con las 10 fichas, todas distintas, para superar el nivel; si se te acaban las jugadas, fallas'
    ]},
  'futoshiki': {
    zh: [
      '5×5 每行、每列都要填 1~5 且不重复',
      '还要满足格与格之间标出的不等号',
      '填满且行列不重复、所有不等号成立算通关；步数用尽就失败'
    ],
    en: [
      'A 5×5 grid where every row and column holds 1–5 with no repeats',
      'The inequality signs between cells must hold as well',
      'Fill it with no repeats and every sign satisfied to clear it; run out of moves and you fail'
    ]
  ,
    de: [
      'In einem 5×5 Spielfeld enthält jede Zeile und jede Spalte 1–5 ohne Wiederholung',
      'Zusätzlich müssen die zwischen den Feldern markierten Ungleichheitszeichen gelten',
      'Ist das Feld vollständig gefüllt, ohne Wiederholung in Zeilen und Spalten, und gelten alle Ungleichheitszeichen, ist das Level abgeschlossen; sind die Züge aufgebraucht, ist der Durchlauf vorbei'
    ],
    fr: [
      'Un plateau 5×5 où chaque ligne et chaque colonne contiennent 1~5 sans répétition',
      'Il faut aussi respecter les signes d\'inégalité marqués entre les cases',
      'Remplissez la grille sans répétition dans les lignes et les colonnes et avec tous les signes respectés pour valider le niveau ; si vous épuisez vos coups, vous échouez'
    ],
    es: [
      'Una cuadrícula de 5×5 donde cada fila y cada columna llevan del 1 al 5 sin repetir',
      'También hay que respetar los signos de desigualdad marcados entre casillas',
      'Rellénalo sin repetir en filas y columnas y con todos los signos ciertos para superar el nivel; si te quedas sin jugadas, fallas'
    ]},
  'gokigen_naname': {
    zh: [
      '每个方格里画一条斜线（╲ 或 ╱）',
      '每个圆点上的数字 = 交汇在这个点的斜线条数',
      '所有斜线不能围成任何闭合回路；全部满足算通关'
    ],
    en: [
      'Draw one diagonal in every square, either ╲ or ╱',
      'The number on each dot equals how many diagonals meet at that point',
      'The diagonals must never form a closed loop; satisfy everything to clear it'
    ]
  ,
    de: [
      'In jedes Kästchen kommt eine Diagonale (╲ oder ╱)',
      'Die Zahl an jedem Punkt = die Zahl der Diagonalen, die sich in diesem Punkt treffen',
      'Die Diagonalen dürfen keinen geschlossenen Rundweg bilden; sind alle Vorgaben erfüllt, ist das Level abgeschlossen'
    ],
    fr: [
      'Tracez une diagonale dans chaque carré (╲ ou ╱)',
      'Le nombre sur chaque point indique combien de diagonales s\'y croisent',
      'Les diagonales ne doivent jamais former de boucle fermée ; respectez tout pour valider le niveau'
    ],
    es: [
      'Dibuja una diagonal en cada casilla (╲ o ╱)',
      'El número de cada punto es cuántas diagonales se cruzan en él',
      'Las diagonales no pueden formar ningún bucle cerrado; cumple todo para superar el nivel'
    ]},
  'heyawake': {
    zh: [
      '涂黑一些格子：每个分区里的黑格数要等于角上标的数字',
      '黑格之间不能上下左右相邻；所有白格必须连成一片',
      '一行或一列里连续的白格不能跨越两条以上分区边界'
    ],
    en: [
      'Blacken some cells so that each region holds exactly the number of black cells shown in its corner',
      'Black cells may not touch edge-to-edge, and all white cells must stay connected',
      'A run of white cells in any row or column may not cross more than one region border'
    ]
  ,
    de: [
      'Schwärze einige Felder: In jeder Region muss die Zahl der schwarzen Felder der in der Ecke angegebenen Zahl entsprechen',
      'Schwarze Felder dürfen nicht waagerecht oder senkrecht aneinanderstoßen; alle weißen Felder müssen zusammenhängen',
      'Eine Folge weißer Felder in einer Zeile oder Spalte darf höchstens eine Regionsgrenze überschreiten'
    ],
    fr: [
      'Noircissez des cases : chaque région doit contenir autant de cases noires que le nombre indiqué dans son coin',
      'Les cases noires ne peuvent pas se toucher par un côté, et toutes les cases blanches doivent rester reliées',
      'Une suite de cases blanches dans une ligne ou une colonne ne peut franchir plus d\'une frontière de région'
    ],
    es: [
      'Pinta de negro algunas casillas: cada región debe tener exactamente el número de casillas negras que marca su esquina',
      'Las casillas negras no pueden tocarse de lado, y todas las blancas deben quedar conectadas',
      'Una tirada de casillas blancas en una fila o columna no puede cruzar más de un borde de región'
    ]},
  'hitori': {
    zh: [
      '涂黑一些格子，使每行每列没被涂黑的数字都不重复',
      '涂黑的格子不能上下左右相邻',
      '所有没涂黑的格子要连成一片；三条全满足算通关'
    ],
    en: [
      'Blacken cells so that the unblackened numbers in every row and column never repeat',
      'Black cells may not touch edge-to-edge',
      'Every white cell must stay connected — satisfy all three to clear it'
    ]
  ,
    de: [
      'Schwärze einige Felder, sodass in jeder Zeile und jeder Spalte die nicht geschwärzten Zahlen ohne Wiederholung bleiben',
      'Geschwärzte Felder dürfen nicht waagerecht oder senkrecht aneinandergrenzen',
      'Alle nicht geschwärzten Felder müssen zusammenhängen; sind alle drei Bedingungen erfüllt, ist das Level abgeschlossen'
    ],
    fr: [
      'Noircissez des cases pour que, dans chaque ligne et chaque colonne, les nombres non noircis ne se répètent jamais',
      'Les cases noircies ne peuvent pas se toucher par un côté',
      'Toutes les cases non noircies doivent rester reliées ; respectez les trois règles pour valider le niveau'
    ],
    es: [
      'Pinta de negro algunas casillas para que los números no pintados no se repitan en ninguna fila ni columna',
      'Las casillas negras no pueden tocarse de lado',
      'Todas las casillas blancas deben quedar conectadas; cumple las tres cosas para superar el nivel'
    ]},
  'kakurasu_sums': {
    zh: [
      '每格可以涂黑或留白，行列号都从 1 数起',
      '第 r 行左边的数字 = 这一行黑格所在列号之和',
      '第 c 列上边的数字 = 这一列黑格所在行号之和'
    ],
    en: [
      'Blacken or leave each cell blank; rows and columns are numbered from 1',
      'The number left of row r is the sum of the column numbers of that row’s black cells',
      'The number above column c is the sum of the row numbers of that column’s black cells'
    ]
  ,
    de: [
      'Jedes Feld darf geschwärzt oder weiß gelassen werden; Zeilen und Spalten werden ab 1 gezählt',
      'Die Zahl links von Zeile r = die Summe der Spaltennummern der schwarzen Felder dieser Zeile',
      'Die Zahl über Spalte c = die Summe der Zeilennummern der schwarzen Felder dieser Spalte'
    ],
    fr: [
      'Chaque case peut être noircie ou laissée blanche ; les lignes et les colonnes sont numérotées à partir de 1',
      'Le nombre à gauche de la ligne r est la somme des numéros de colonne des cases noires de cette ligne',
      'Le nombre au-dessus de la colonne c est la somme des numéros de ligne des cases noires de cette colonne'
    ],
    es: [
      'Puedes pintar cada casilla de negro o dejarla en blanco; filas y columnas se numeran desde 1',
      'El número a la izquierda de la fila r es la suma de los números de columna de las casillas negras de esa fila',
      'El número encima de la columna c es la suma de los números de fila de las casillas negras de esa columna'
    ]},
  'kakuro': {
    zh: [
      '4×4 的十字盘，白格里填 1~9，黑格是提示位',
      '每条横向或竖向的连续串里数字不能重复，且和要等于串首那个提示数',
      '四条串全部满足算通关；步数用尽就失败'
    ],
    en: [
      'A 4×4 crossword-style grid — fill the white cells with 1–9, the black cells hold the clues',
      'Within each horizontal or vertical run the digits never repeat, and they add up to the clue at its start',
      'Satisfy all four runs to clear it; run out of moves and you fail'
    ]
  ,
    de: [
      'Ein 4×4 Kreuzwort-Spielfeld – in die weißen Felder kommen 1–9, die schwarzen Felder tragen die Hinweise',
      'In jeder waagerechten oder senkrechten Folge dürfen sich die Ziffern nicht wiederholen, und ihre Summe muss dem Hinweis am Anfang der Folge entsprechen',
      'Sind alle vier Folgen erfüllt, ist das Level abgeschlossen; sind die Züge aufgebraucht, ist der Durchlauf vorbei'
    ],
    fr: [
      'Un plateau 4×4 façon mots croisés : remplissez les cases blanches avec 1~9, les cases noires portent les indices',
      'Dans chaque suite horizontale ou verticale, les chiffres ne se répètent pas et leur somme doit égaler l\'indice placé en tête de la suite',
      'Respectez les 4 suites pour valider le niveau ; si vous épuisez vos coups, vous échouez'
    ],
    es: [
      'Un tablero de crucigrama de 4×4: rellena las casillas blancas con 1–9 y las negras son las pistas',
      'Dentro de cada tirada horizontal o vertical los dígitos no se repiten y suman la pista de su inicio',
      'Cumple las cuatro tiradas para superar el nivel; si te quedas sin jugadas, fallas'
    ]},
  'kenken': {
    zh: [
      '4×4 的盘，每行、每列都要出现 1~4 各一次',
      '每个同色的「笼」（一组相邻格）里的数字用左上角标出的运算算出目标值',
      '单格笼就是这个数字本身；行列合法且所有笼都满足算通关'
    ],
    en: [
      'A 4×4 grid where every row and column contains 1–4 exactly once',
      'Each coloured cage of adjacent cells must reach its target using the operation shown in its corner',
      'A one-cell cage simply holds that number; satisfy the rows, columns and every cage to clear it'
    ]
  ,
    de: [
      'Ein 4×4 Spielfeld, in dem jede Zeile und jede Spalte 1–4 je einmal enthält',
      'Die Zahlen in jedem gleichfarbigen „Käfig“ (eine Gruppe benachbarter Felder) müssen mit der oben links angegebenen Rechenart den Zielwert ergeben',
      'Ein Käfig aus einem einzigen Feld enthält einfach diese Zahl; sind Zeilen und Spalten gültig und alle Käfige erfüllt, ist das Level abgeschlossen'
    ],
    fr: [
      'Un plateau 4×4 où chaque ligne et chaque colonne contiennent 1~4 une fois chacun',
      'Dans chaque « cage » de couleur (un groupe de cases adjacentes), les nombres doivent atteindre la valeur objectif avec l\'opération indiquée dans le coin',
      'Une cage d\'une seule case contient simplement ce nombre ; validez les lignes, les colonnes et toutes les cages pour terminer le niveau'
    ],
    es: [
      'Una cuadrícula de 4×4 donde cada fila y cada columna llevan 1–4 exactamente una vez',
      'Cada jaula de color (un grupo de casillas contiguas) debe alcanzar su objetivo con la operación que marca su esquina',
      'Una jaula de una sola casilla vale ese número; con filas y columnas legales y todas las jaulas cumplidas, superas el nivel'
    ]},
  'klotski': {
    zh: [
      '经典的「横刀立马」布局：曹操 2×2 在上中，四员大将竖在两侧，关羽横在中间，四卒守底',
      '点一个方块选中，再点方向键把它推进相邻的空格（一次一格）',
      '曹操的左上角走到最底部中央那格算通关；步数超过上限就失败'
    ],
    en: [
      'The classic Klotski layout: the 2×2 Cao Cao sits top-centre, four generals stand upright on the sides, Guan Yu lies across the middle, four soldiers guard the bottom',
      'Tap a block to select it, then press a direction key to slide it into the neighbouring empty space, one step at a time',
      'Move Cao Cao’s top-left corner to the bottom-centre gap to clear it; exceed the move limit and you fail'
    ]
  ,
    de: [
      'Das klassische Klotski-Layout: der 2×2 große Cao Cao sitzt oben in der Mitte, vier Generäle stehen hochkant an den Seiten, Guan Yu liegt quer in der Mitte, und vier Soldaten sichern den unteren Rand',
      'Tippe einen Block an, um ihn auszuwählen, und drücke dann eine Richtungstaste, um ihn in das benachbarte leere Feld zu schieben (jeweils ein Feld)',
      'Bringe die linke obere Ecke von Cao Cao in das Feld in der unteren Mitte, um das Level abzuschließen; wird das Zuglimit überschritten, ist der Durchlauf vorbei'
    ],
    fr: [
      'La disposition classique du Klotski : la pièce 2×2 de Cao Cao en haut au centre, quatre généraux debout sur les côtés, Guan Yu couché au milieu, quatre soldats en bas',
      'Touchez une pièce pour la sélectionner, puis appuyez sur une flèche pour la glisser dans la case vide voisine, une case à la fois',
      'Amenez le coin supérieur gauche de Cao Cao sur la case du bas au centre pour valider le niveau ; si vous dépassez la limite de coups, vous échouez'
    ],
    es: [
      'El clásico diseño de Klotski: Cao Cao (2×2) arriba en el centro, cuatro generales de pie a los lados, Guan Yu tumbado en medio y cuatro soldados abajo',
      'Toca un bloque para seleccionarlo y luego pulsa una flecha para deslizarlo al hueco contiguo (una casilla cada vez)',
      'Lleva la esquina superior izquierda de Cao Cao al hueco central de abajo para superar el nivel; si pasas del límite de jugadas, fallas'
    ]},
  'kurodoko': {
    zh: [
      '每格可涂黑或留白；带数字的格子一定是白格',
      '数字 = 从这个格子朝上下左右看出去能看见的黑格数（视线撞到第一个黑格就停）',
      '两个黑格不能上下左右相邻，而且所有白格必须连成一片'
    ],
    en: [
      'Blacken or leave each cell blank; any cell with a number is always white',
      'The number counts the black cells visible from that cell in all four directions, stopping at the first black one',
      'Black cells may not touch edge-to-edge, and every white cell must stay connected'
    ]
  ,
    de: [
      'Jedes Feld darf geschwärzt oder weiß bleiben; ein Feld mit Zahl ist immer weiß',
      'Die Zahl gibt an, wie viele schwarze Felder von diesem Feld aus nach oben, unten, links und rechts zu sehen sind (der Blick endet am ersten schwarzen Feld)',
      'Zwei schwarze Felder dürfen nicht waagerecht oder senkrecht aneinandergrenzen, und alle weißen Felder müssen zusammenhängen'
    ],
    fr: [
      'Chaque case peut être noircie ou laissée blanche ; une case portant un nombre est toujours blanche',
      'Le nombre indique combien de cases noires sont visibles depuis cette case dans les quatre directions (la vue s\'arrête à la première case noire)',
      'Deux cases noires ne peuvent pas se toucher par un côté, et toutes les cases blanches doivent rester reliées'
    ],
    es: [
      'Puedes pintar cada casilla de negro o dejarla en blanco; cualquier casilla con número es siempre blanca',
      'El número cuenta las casillas negras que se ven desde esa casilla en las cuatro direcciones, parando en la primera negra',
      'Dos casillas negras no pueden tocarse de lado y todas las blancas deben quedar conectadas'
    ]},
  'lighthouses': {
    zh: [
      '海面上散布着礁石 🪨 和船只 🚢，要在空水格里放灯塔 💡',
      '每艘船都必须被至少一座灯塔照到（灯光沿上下左右直射，遇礁石被挡）',
      '两座灯塔不能互相照到；船全亮且灯塔互不照算通关'
    ],
    en: [
      'Reefs 🪨 and ships 🚢 dot the sea — place lighthouses 💡 in the empty water cells',
      'Every ship must be lit by at least one lighthouse, whose beam runs straight until a reef blocks it',
      'No two lighthouses may see each other; light every ship with lighthouses that never meet to clear it'
    ]
  ,
    de: [
      'Auf dem Meer liegen Riffe 🪨 und Schiffe 🚢 verstreut; in die leeren Wasserfelder setzt du Leuchttürme 💡',
      'Jedes Schiff muss von mindestens einem Leuchtturm angestrahlt werden (der Strahl läuft gerade nach oben, unten, links und rechts und wird von Riffen blockiert)',
      'Zwei Leuchttürme dürfen sich nicht gegenseitig anstrahlen; leuchten alle Schiffe und sehen sich die Leuchttürme nicht, ist das Level abgeschlossen'
    ],
    fr: [
      'Des récifs 🪨 et des navires 🚢 sont dispersés sur la mer : placez des phares 💡 dans les cases d\'eau vides',
      'Chaque navire doit être éclairé par au moins un phare (le faisceau va tout droit dans les quatre directions et s\'arrête sur un récif)',
      'Deux phares ne peuvent jamais se voir ; éclairez tous les navires avec des phares qui ne se croisent jamais pour valider le niveau'
    ],
    es: [
      'Entre arrecifes 🪨 y barcos 🚢 repartidos por el mar, hay que colocar faros 💡 en las casillas de agua vacías',
      'Cada barco debe quedar iluminado por al menos un faro, cuya luz va en línea recta hasta que un arrecife la corta',
      'Dos faros no pueden verse entre sí; ilumina todos los barcos con faros que no se vean y superas el nivel'
    ]},
  'lights_out': {
    zh: [
      '5×5 的灯盘，点一格会让它自己和上下左右四格一起「亮 ↔ 灭」翻转',
      '每点一下都是这五格同时翻转，没有例外',
      '全盘熄灭算通关；步数用尽就失败'
    ],
    en: [
      'On a 5×5 board, tapping a cell toggles it and its four edge-neighbours between lit and dark',
      'Every tap flips exactly those five cells at once',
      'Switch everything off to clear it; run out of moves and you fail'
    ]
  ,
    de: [
      'Auf einem 5×5 Lampenbrett schaltet ein Tipp ein Feld und seine vier Nachbarn oben, unten, links und rechts gemeinsam um (an ↔ aus)',
      'Jeder Tipp kippt genau diese fünf Felder gleichzeitig, ohne Ausnahme',
      'Ist alles ausgeschaltet, ist das Level abgeschlossen; sind die Züge aufgebraucht, ist der Durchlauf vorbei'
    ],
    fr: [
      'Sur un plateau 5×5, toucher une case fait basculer entre allumé et éteint la case elle-même et ses quatre voisines',
      'Chaque appui bascule exactement ces cinq cases en même temps',
      'Éteignez tout le plateau pour valider le niveau ; si vous épuisez vos coups, vous échouez'
    ],
    es: [
      'En un tablero de 5×5 luces, tocar una casilla alterna entre encendida y apagada a ella misma y a sus cuatro vecinas de lado',
      'Cada toque cambia exactamente esas cinco casillas, sin excepciones',
      'Apágalas todas para superar el nivel; si te quedas sin jugadas, fallas'
    ]},
  'magnets': {
    zh: [
      '棋盘被切成 8 组横向相邻的两格，每一组就是一块磁铁的两端',
      '每块磁铁必须一端是正极 ＋、另一端是负极 －，不能两端同极',
      '最右一列数字 = 该行的正极个数，最下一行数字 = 该列的正极个数'
    ],
    en: [
      'The board is cut into eight horizontal pairs — each pair is the two poles of one magnet',
      'Every magnet must have one ＋ pole and one － pole; both ends can never be the same',
      'The rightmost column counts the ＋ poles in that row, and the bottom row counts them in that column'
    ]
  ,
    de: [
      'Das Spielfeld ist in 8 waagerecht benachbarte Zweierpaare geschnitten, und jedes Paar bildet die beiden Enden eines Magneten',
      'Jeder Magnet muss an einem Ende einen Pluspol ＋ und am anderen einen Minuspol － haben; beide Enden dürfen nie gleich sein',
      'Die Zahlen in der rechten Spalte = die Zahl der Pluspole in dieser Zeile, die Zahlen in der unteren Zeile = die Zahl der Pluspole in dieser Spalte'
    ],
    fr: [
      'Le plateau est découpé en 8 paires de cases adjacentes horizontalement ; chaque paire forme les deux pôles d\'un aimant',
      'Chaque aimant doit avoir un pôle ＋ et un pôle － ; les deux extrémités ne peuvent jamais être identiques',
      'Le nombre de la colonne de droite indique combien de pôles ＋ compte cette ligne, et celui de la ligne du bas combien en compte cette colonne'
    ],
    es: [
      'El tablero se corta en 8 parejas de casillas contiguas en horizontal: cada pareja son los dos polos de un imán',
      'Cada imán debe tener un polo ＋ y otro －; nunca los dos extremos iguales',
      'Los números de la columna de la derecha son los polos ＋ de cada fila, y los de la fila de abajo, los de cada columna'
    ]},
  'masyu': {
    zh: [
      '用一条不交叉、不自交的闭合回路穿过所有圆圈',
      '⚫ 黑圈处必须拐弯（前后两格在它的垂直方向上）',
      '⚪ 白圈处必须直行（前后两格在同一直线上）；回路闭合且所有圆圈规则都满足算通关'
    ],
    en: [
      'Thread one closed loop through every circle — no crossings, no self-intersections',
      'At a ⚫ black circle the loop must turn, with the two neighbouring cells perpendicular to each other',
      'At a ⚪ white circle it must run straight; close the loop with every circle rule satisfied to clear it'
    ]
  ,
    de: [
      'Fädle einen geschlossenen Rundweg durch alle Kreise – ohne Kreuzungen und ohne Selbstberührung',
      'Am schwarzen Kreis ⚫ muss der Weg abbiegen (die beiden Felder davor und dahinter liegen senkrecht zueinander)',
      'Am weißen Kreis ⚪ muss er gerade durchlaufen (die beiden Felder davor und dahinter liegen auf einer Linie); ist der Rundweg geschlossen und jede Kreisregel erfüllt, ist das Level abgeschlossen'
    ],
    fr: [
      'Tracez une boucle fermée qui traverse tous les cercles, sans croisement ni auto-intersection',
      'Sur un cercle ⚫ noir, la boucle doit tourner (les deux cases voisines sont perpendiculaires entre elles)',
      'Sur un cercle ⚪ blanc, elle doit aller tout droit (les deux cases voisines sont alignées) ; fermez la boucle en respectant la règle de chaque cercle pour valider le niveau'
    ],
    es: [
      'Traza un único bucle cerrado que pase por todos los círculos, sin cruces ni autointersecciones',
      'En un círculo ⚫ negro el bucle debe girar (las dos casillas vecinas quedan perpendiculares)',
      'En un círculo ⚪ blanco debe seguir recto; cierra el bucle con todas las reglas de los círculos cumplidas para superar el nivel'
    ]},
  'math_maze': {
    zh: [
      '从左上角走到右下角 🏁，只能上下左右走，而且不能走回头路',
      '走过的格子数字会全部累加',
      '到达终点时总路径和必须恰好等于目标数；中途超出、步数用尽、或到了终点但和不对都算失败'
    ],
    en: [
      'Travel from the top-left corner to the 🏁 bottom-right, moving only up, down, left or right, without retracing',
      'The digits of every cell you cross are added up along the way',
      'Your total must equal the target exactly when you arrive; overshooting, running out of moves, or arriving with the wrong sum all fail'
    ]
  ,
    de: [
      'Geh von oben links zum 🏁 unten rechts, nur nach oben, unten, links oder rechts, und nie denselben Weg zurück',
      'Die Ziffern aller durchlaufenen Felder werden aufsummiert',
      'Beim Ankommen muss die Gesamtsumme des Weges genau dem Zielwert entsprechen; wer ihn vorher überschreitet, die Züge aufbraucht oder mit falscher Summe ankommt, scheitert'
    ],
    fr: [
      'Allez du coin supérieur gauche à l\'arrivée 🏁 en bas à droite, uniquement vers le haut, le bas, la gauche ou la droite, sans revenir sur vos pas',
      'Les chiffres de toutes les cases traversées s\'additionnent en chemin',
      'En arrivant, votre total doit être exactement égal à l\'objectif ; dépasser la cible, épuiser vos coups ou arriver avec une somme fausse vous fait échouer'
    ],
    es: [
      'Ve de la esquina superior izquierda al 🏁 de la inferior derecha moviéndote solo arriba, abajo, izquierda o derecha, sin volver sobre tus pasos',
      'Los números de todas las casillas por las que pasas se van sumando',
      'Tu total tiene que dar exactamente el número objetivo al llegar; pasarte, quedarte sin jugadas o llegar con la suma equivocada cuenta como fallo'
    ]},
  'nurikabe': {
    zh: [
      '每个数字是一块「岛」，岛的格数必须恰好等于那个数字',
      '其余格子涂黑，全部黑格要连成一整片墙',
      '墙里不能出现 2×2 的整块黑格；不可逆的错手满 3 次就失败'
    ],
    en: [
      'Each number seeds an island whose size must equal that number exactly',
      'Every other cell is blackened, and all black cells must form one connected wall',
      'The wall may never contain a solid 2×2 block; three irreversible mistakes and you fail'
    ]
  ,
    de: [
      'Jede Zahl setzt eine „Insel“, deren Feldzahl genau dieser Zahl entsprechen muss',
      'Alle übrigen Felder werden geschwärzt, und alle schwarzen Felder müssen eine einzige zusammenhängende Mauer bilden',
      'In der Mauer darf kein volles 2×2 aus schwarzen Feldern auftauchen; nach 3 nicht mehr rückgängig zu machenden Fehlzügen ist der Durchlauf vorbei'
    ],
    fr: [
      'Chaque nombre est une « île » dont le nombre de cases doit être exactement égal à ce nombre',
      'Toutes les autres cases sont noircies, et l\'ensemble des cases noires doit former un seul mur relié',
      'Le mur ne peut jamais contenir un bloc 2×2 entièrement noir ; 3 erreurs irréversibles et vous échouez'
    ],
    es: [
      'Cada número siembra una «isla» cuyo tamaño debe ser exactamente ese número',
      'El resto de casillas se pintan de negro, y todas las negras deben formar un único muro conectado',
      'El muro nunca puede contener un bloque macizo de 2×2; con 3 errores irreversibles fallas'
    ]},
  'norinori': {
    zh: [
      '每块区域里恰好放 2 个黑格',
      '所有黑格必须两两拼成多米诺（每对横向或竖向相邻）',
      '4 块区域各 2 个黑格、黑格全部成对算通关；非法落子满 5 次就失败'
    ],
    en: [
      'Each region holds exactly two black cells',
      'All black cells must pair up into dominoes — each pair adjacent horizontally or vertically',
      'Two black cells in every region with all of them paired clears it; five illegal placements and you fail'
    ]
  ,
    de: [
      'In jeder Region liegen genau 2 schwarze Felder',
      'Alle schwarzen Felder müssen sich paarweise zu Dominosteinen zusammenfügen (jedes Paar waagerecht oder senkrecht benachbart)',
      'Sind in jeder der 4 Regionen genau 2 schwarze Felder und alle schwarzen Felder paarweise verbunden, ist das Level abgeschlossen; nach 5 unerlaubten Zügen ist der Durchlauf vorbei'
    ],
    fr: [
      'Chaque région contient exactement 2 cases noires',
      'Toutes les cases noires doivent s\'apparier en dominos (chaque paire adjacente horizontalement ou verticalement)',
      '2 cases noires dans chacune des 4 régions, toutes par paires, valident le niveau ; 5 placements illégaux et vous échouez'
    ],
    es: [
      'Cada región lleva exactamente 2 casillas negras',
      'Todas las casillas negras deben emparejarse en dominós (cada pareja contigua en horizontal o vertical)',
      'Con 2 negras en cada una de las 4 regiones y todas emparejadas superas el nivel; con 5 colocaciones ilegales fallas'
    ]},
  'shikaku': {
    zh: [
      '把整盘切成若干个矩形',
      '每块矩形里恰好有一个数字，而且矩形的格数要等于那个数字',
      '25 格全部被合法矩形覆盖算通关；非法尝试满 3 次就失败'
    ],
    en: [
      'Cut the whole board into rectangles',
      'Each rectangle must contain exactly one number, and its cell count must equal that number',
      'Cover all 25 cells with legal rectangles to clear it; three illegal attempts and you fail'
    ]
  ,
    de: [
      'Zerteile das ganze Spielfeld in mehrere Rechtecke',
      'Jedes Rechteck enthält genau eine Zahl, und seine Feldzahl muss dieser Zahl entsprechen',
      'Sind alle 25 Felder von gültigen Rechtecken bedeckt, ist das Level abgeschlossen; nach 3 unerlaubten Versuchen ist der Durchlauf vorbei'
    ],
    fr: [
      'Découpez tout le plateau en rectangles',
      'Chaque rectangle contient exactement un nombre, et son nombre de cases doit être égal à ce nombre',
      'Couvrez les 25 cases avec des rectangles valides pour valider le niveau ; 3 tentatives illégales et vous échouez'
    ],
    es: [
      'Corta el tablero entero en rectángulos',
      'Cada rectángulo debe contener exactamente un número, y su número de casillas tiene que ser ese número',
      'Cubre las 25 casillas con rectángulos válidos para superar el nivel; con 3 intentos ilegales fallas'
    ]},
  'alphabet_sudoku': {
    zh: [
      '6×6 的盘，用 A~F 代替数字，3 行 × 2 列为一宫',
      '点空格选中，再点下方 A~F 填入；点「✕」擦除',
      '36 格填满且行、列、宫都不重复算通关；失误满 5 次就失败'
    ],
    en: [
      'A 6×6 grid using A–F instead of digits, with 3×2 boxes',
      'Tap a cell then a letter below to fill it, or ✕ to erase',
      'Fill all 36 cells with no repeats in any row, column or box to clear it; five mistakes and you fail'
    ]
  ,
    de: [
      'Ein 6×6 Spielfeld, in dem A–F die Ziffern ersetzen, mit 3 Zeilen × 2 Spalten pro Block',
      'Tippe ein Feld an, um es auszuwählen, und dann unten den passenden Buchstaben A–F zum Füllen; mit „✕“ löschst du wieder',
      'Sind alle 36 Felder gefüllt und wiederholt sich in keiner Zeile, keiner Spalte und keinem Block etwas, ist das Level abgeschlossen; nach 5 Fehlern ist der Durchlauf vorbei'
    ],
    fr: [
      'Un plateau 6×6 où les lettres A~F remplacent les chiffres, avec des blocs de 3 lignes × 2 colonnes',
      'Touchez une case vide pour la sélectionner, puis une lettre A~F en bas pour la remplir ; touchez « ✕ » pour effacer',
      'Remplissez les 36 cases sans répétition dans aucune ligne, colonne ou bloc pour valider le niveau ; 5 erreurs et vous échouez'
    ],
    es: [
      'Una cuadrícula de 6×6 con letras de la A a la F en vez de números, en cajas de 3 filas × 2 columnas',
      'Toca una casilla para seleccionarla y luego una letra de abajo para rellenarla; con ✕ borras',
      'Rellena las 36 casillas sin repetir en filas, columnas ni cajas para superar el nivel; con 5 fallos pierdes'
    ]},
  'bridges_all': {
    zh: [
      '7×7 的大棋盘、11 座岛，规则和「桥梁」一样，只是更密',
      '同一行或同一列、中间没有别的岛才能连；两岛之间最多 2 座桥，桥不交叉',
      '岛上的数字 = 连到它的桥数；全部满足且所有岛连成一片算通关'
    ],
    en: [
      'A bigger 7×7 board with eleven islands — same rules as Bridges, just denser',
      'Only islands sharing a row or column with nothing between them can connect; at most two bridges per pair, never crossing',
      'An island’s number must equal its bridge count; satisfy all of them and keep every island connected to clear it'
    ]
  ,
    de: [
      'Ein größeres 7×7 Spielfeld mit 11 Inseln – dieselben Regeln wie bei „Brücken“, nur dichter',
      'Verbinden lassen sich nur Inseln in derselben Zeile oder Spalte ohne andere Insel dazwischen; höchstens 2 Brücken pro Paar, und Brücken kreuzen sich nie',
      'Die Zahl auf einer Insel = ihre Brückenzahl; sind alle erfüllt und hängen alle Inseln zusammen, ist das Level abgeschlossen'
    ],
    fr: [
      'Un grand plateau 7×7 avec 11 îles : mêmes règles que « Ponts », en plus dense',
      'Seules des îles partageant une ligne ou une colonne sans rien entre elles peuvent être reliées ; au maximum 2 ponts par paire, et les ponts ne se croisent jamais',
      'Le nombre sur une île donne son nombre de ponts ; satisfaites-les tous et gardez toutes les îles reliées pour valider le niveau'
    ],
    es: [
      'Un tablero mayor de 7×7 con 11 islas: las mismas reglas que en «Puentes», solo que más denso',
      'Solo se conectan islas de la misma fila o columna sin nada en medio; como mucho 2 puentes por pareja y nunca se cruzan',
      'El número de una isla es su número de puentes; cumple todos y deja todas las islas conectadas para superar el nivel'
    ]},
  'fillomino': {
    zh: [
      '把空格都填上数字',
      '同数字的连通块，格数必须恰好等于那个数字',
      '例如数字 4 只能出现在由 4 格连成的一块里'
    ],
    en: [
      'Fill every empty cell with a number',
      'A connected block of identical numbers must contain exactly that many cells',
      'So a 4 can only live inside a block of four connected cells'
    ]
  ,
    de: [
      'Fülle alle leeren Felder mit einer Zahl',
      'Ein zusammenhängender Block gleicher Zahlen muss genau so viele Felder haben, wie die Zahl angibt',
      'Eine 4 darf also nur in einem Block aus 4 zusammenhängenden Feldern stehen'
    ],
    fr: [
      'Remplissez toutes les cases vides avec un nombre',
      'Un bloc relié de nombres identiques doit contenir exactement autant de cases que ce nombre',
      'Par exemple, un 4 ne peut apparaître que dans un bloc de 4 cases reliées'
    ],
    es: [
      'Rellena con números todas las casillas vacías',
      'Un bloque conectado de números iguales debe tener exactamente esa cantidad de casillas',
      'Por ejemplo, un 4 solo puede estar dentro de un bloque de 4 casillas conectadas'
    ]},
  'hitori_all': {
    zh: [
      '8×8 的进阶版数壹，规则与 5×5 相同',
      '涂黑后每行、每列没被涂黑的数字都不重复',
      '黑格不能上下左右相邻，而且所有白格必须连成一片'
    ],
    en: [
      'An 8×8 version of Hitori with the same rules as the smaller board',
      'After blackening, the remaining numbers in every row and column must be unique',
      'Black cells may not touch edge-to-edge, and every white cell must stay connected'
    ]
  ,
    de: [
      'Eine 8×8 Fortgeschrittenen-Version von Hitori mit denselben Regeln wie beim 5×5 Feld',
      'Nach dem Schwärzen wiederholt sich in jeder Zeile und jeder Spalte keine der verbliebenen Zahlen',
      'Schwarze Felder dürfen nicht waagerecht oder senkrecht aneinandergrenzen, und alle weißen Felder müssen zusammenhängen'
    ],
    fr: [
      'Une version avancée de Hitori en 8×8, avec les mêmes règles que le 5×5',
      'Après noircissement, les nombres restants de chaque ligne et de chaque colonne doivent être uniques',
      'Les cases noires ne peuvent pas se toucher par un côté, et toutes les cases blanches doivent rester reliées'
    ],
    es: [
      'La versión avanzada de Hitori en 8×8, con las mismas reglas que la de 5×5',
      'Tras pintar, los números que quedan sin pintar no se repiten en ninguna fila ni columna',
      'Las casillas negras no pueden tocarse de lado y todas las blancas deben quedar conectadas'
    ]},
  'math_path': {
    zh: [
      '4×4 的格子里是数字或运算符（＋ － ×）',
      '从任意格出发，依次点相邻的格子拼出一条路径',
      '路径必须是「数字 → 运算符 → 数字 → … → 数字」这样交替'
    ],
    en: [
      'A 4×4 grid holding either numbers or operators (+, −, ×)',
      'Start anywhere and tap neighbouring cells one after another to build a path',
      'The path must alternate strictly: number → operator → number → … → number'
    ]
  ,
    de: [
      'In einem 4×4 Spielfeld stehen Zahlen oder Rechenzeichen (＋ － ×)',
      'Starte in einem beliebigen Feld und tippe nacheinander benachbarte Felder an, um einen Weg zu bilden',
      'Der Weg muss streng abwechseln: Zahl → Rechenzeichen → Zahl → … → Zahl'
    ],
    fr: [
      'Une grille 4×4 contenant des nombres ou des opérateurs (＋ － ×)',
      'Partez de n\'importe quelle case et touchez des cases voisines l\'une après l\'autre pour former un chemin',
      'Le chemin doit alterner strictement : nombre → opérateur → nombre → … → nombre'
    ],
    es: [
      'En una cuadrícula de 4×4 hay números u operadores (＋ － ×)',
      'Empieza en cualquier casilla y ve tocando casillas contiguas para trazar un camino',
      'El camino debe alternar estrictamente: número → operador → número → … → número'
    ]},
  'nonogram': {
    zh: [
      '5×5 的格子，行首和列首给出数字线索',
      '线索表示这一行/列里连续涂黑的段长（比如「2 1」= 先涂 2 格、隔开、再涂 1 格）',
      '行列线索全部满足、涂出图案算通关；错涂满 3 次就失败'
    ],
    en: [
      'A 5×5 grid with number clues along the top and left',
      'A clue gives the lengths of consecutive filled runs in that line (so “2 1” means two filled, a gap, then one)',
      'Satisfy every clue to reveal the picture and clear it; three wrong fills and you fail'
    ]
  ,
    de: [
      'Ein 5×5 Raster mit Zahlenhinweisen am Zeilen- und Spaltenanfang',
      'Ein Hinweis gibt die Längen der zusammenhängenden geschwärzten Abschnitte in dieser Zeile/Spalte an („2 1“ heißt also: 2 Felder füllen, Lücke, dann 1 Feld)',
      'Sind alle Zeilen- und Spaltenhinweise erfüllt und das Bild herausgearbeitet, ist das Level abgeschlossen; nach 3 falschen Markierungen ist der Durchlauf vorbei'
    ],
    fr: [
      'Une grille 5×5 avec des indices numériques en haut et à gauche',
      'Un indice donne la longueur des séries de cases noires consécutives de cette ligne (par exemple « 2 1 » = 2 cases noires, un espace, puis 1 case noire)',
      'Respectez tous les indices pour révéler le dessin et valider le niveau ; 3 erreurs de remplissage et vous échouez'
    ],
    es: [
      'Una cuadrícula de 5×5 con pistas numéricas arriba y a la izquierda',
      'La pista da las longitudes de las tiradas rellenas de esa línea (por ejemplo «2 1» = 2 rellenas, un hueco y luego 1)',
      'Cumple todas las pistas para revelar el dibujo y superar el nivel; con 3 rellenos equivocados fallas'
    ]},
  'path_finder': {
    zh: [
      '7×7 的迷宫，从左上角走到右下角',
      '点相邻的格子一步步移动',
      '走到终点算通关；步数超过上限就失败'
    ],
    en: [
      'A 7×7 maze — travel from the top-left corner to the bottom-right',
      'Tap neighbouring cells to step along',
      'Reach the goal to clear it; exceed the move limit and you fail'
    ]
  ,
    de: [
      'Ein 7×7 Labyrinth – geh von oben links nach unten rechts',
      'Tippe benachbarte Felder an, um Schritt für Schritt zu ziehen',
      'Erreiche das Ziel, um das Level abzuschließen; wird das Zuglimit überschritten, ist der Durchlauf vorbei'
    ],
    fr: [
      'Un labyrinthe 7×7 : allez du coin supérieur gauche au coin inférieur droit',
      'Touchez les cases voisines pour avancer pas à pas',
      'Atteignez l\'arrivée pour valider le niveau ; si vous dépassez la limite de coups, vous échouez'
    ],
    es: [
      'Un laberinto de 7×7: ve de la esquina superior izquierda a la inferior derecha',
      'Toca casillas contiguas para avanzar paso a paso',
      'Llega a la meta para superar el nivel; si pasas del límite de jugadas, fallas'
    ]},
  'path_intersect': {
    zh: [
      '5×5 的盘上有 4 组同色端点',
      '把每一组的两端用线连起来',
      '线不许共用格子（不能交叉），4 组全部连通算通关'
    ],
    en: [
      'Four pairs of matching endpoints sit on a 5×5 board',
      'Connect each pair with a line',
      'Lines may never share a cell — get all four pairs connected to clear it'
    ]
  ,
    de: [
      'Auf einem 5×5 Spielfeld liegen 4 Paare gleichfarbiger Endpunkte',
      'Verbinde die beiden Enden jedes Paares mit einer Linie',
      'Linien dürfen kein Feld gemeinsam nutzen (sich also nicht kreuzen); sind alle 4 Paare verbunden, ist das Level abgeschlossen'
    ],
    fr: [
      'Sur un plateau 5×5 se trouvent 4 paires d\'extrémités de même couleur',
      'Reliez les deux extrémités de chaque paire par un trait',
      'Les traits ne peuvent jamais partager une case (ni se croiser) ; reliez les 4 paires pour valider le niveau'
    ],
    es: [
      'En un tablero de 5×5 hay 4 parejas de extremos del mismo color',
      'Une con una línea los dos extremos de cada pareja',
      'Las líneas no pueden compartir casillas (nada de cruces); conecta las 4 parejas para superar el nivel'
    ]},
  'pipes': {
    zh: [
      '5×5 的管道，点格子会把它旋转 90°',
      '目标是把所有接口都对接上',
      '所有开口两两对接、水不漏算通关；步数用完就失败'
    ],
    en: [
      'A 5×5 pipe grid — tapping a cell rotates it 90°',
      'Your goal is to join every connector',
      'Every opening must meet its partner with no leak to clear it; run out of moves and you fail'
    ]
  ,
    de: [
      '5×5 Rohre – ein Tipp auf ein Feld dreht es um 90°',
      'Das Ziel ist, alle Anschlüsse aneinanderzustecken',
      'Sind alle Öffnungen paarweise verbunden und läuft kein Wasser aus, ist das Level abgeschlossen; sind die Züge aufgebraucht, ist der Durchlauf vorbei'
    ],
    fr: [
      'Un réseau de tuyaux 5×5 : toucher une case la fait pivoter de 90°',
      'L\'objectif est de raccorder tous les embouts',
      'Toutes les ouvertures doivent se raccorder deux à deux, sans fuite, pour valider le niveau ; si vous épuisez vos coups, vous échouez'
    ],
    es: [
      'Una red de tuberías de 5×5: tocar una casilla la gira 90°',
      'El objetivo es empalmar todas las conexiones',
      'Cada boca debe encajar con su pareja sin fugas para superar el nivel; si se acaban las jugadas, fallas'
    ]},
  'skyscrapers': {
    zh: [
      '4×4 的盘，每行每列都要填 1~4 且不重复',
      '盘外的数字，是从那个方向看过去能看见的楼数（高的会挡住矮的）',
      '拉丁方成立且四边提示全对算通关；错手 5 次就失败'
    ],
    en: [
      'A 4×4 grid where every row and column holds 1–4 with no repeats',
      'The numbers outside the grid count the buildings visible from that direction, since taller ones hide shorter ones',
      'A valid Latin square with every edge clue satisfied clears it; five mistakes and you fail'
    ]
  ,
    de: [
      'Ein 4×4 Spielfeld, in dem jede Zeile und jede Spalte 1–4 ohne Wiederholung enthält',
      'Die Zahlen außerhalb des Spielfelds geben an, wie viele Gebäude man aus dieser Richtung sieht (höhere verdecken niedrigere)',
      'Gilt das lateinische Quadrat und stimmen alle Hinweise an den vier Rändern, ist das Level abgeschlossen; nach 5 Fehlzügen ist der Durchlauf vorbei'
    ],
    fr: [
      'Un plateau 4×4 où chaque ligne et chaque colonne contiennent 1~4 sans répétition',
      'Les nombres à l\'extérieur du plateau indiquent combien d\'immeubles sont visibles depuis cette direction, les plus hauts cachant les plus bas',
      'Un carré latin valide avec tous les indices des bords respectés valide le niveau ; 5 erreurs et vous échouez'
    ],
    es: [
      'Un tablero de 4×4 donde cada fila y cada columna llevan del 1 al 4 sin repetir',
      'Los números de fuera cuentan los edificios visibles desde esa dirección (los altos tapan a los bajos)',
      'Con el cuadrado latino válido y las cuatro pistas de fuera acertadas superas el nivel; con 5 errores fallas'
    ]},
  'slide_puzzle': {
    zh: [
      '3×3 的八数码，1~8 打乱摆放，右下角留空',
      '点空格旁边的一块就能把它滑进空位',
      '1~8 依次归位算通关；步数用完就失败'
    ],
    en: [
      'A 3×3 sliding puzzle with tiles 1–8 shuffled and the bottom-right corner empty',
      'Tap a tile next to the gap to slide it in',
      'Get 1–8 back in order to clear it; run out of moves and you fail'
    ]
  ,
    de: [
      'Ein 3×3 Schiebepuzzle mit den Kacheln 1–8 in zufälliger Reihenfolge und einer Lücke unten rechts',
      'Tippe eine Kachel neben der Lücke an, um sie in das leere Feld zu schieben',
      'Sind die Kacheln 1–8 wieder in der richtigen Reihenfolge, ist das Level abgeschlossen; sind die Züge aufgebraucht, ist der Durchlauf vorbei'
    ],
    fr: [
      'Un taquin 3×3 avec les tuiles 1~8 mélangées et la case en bas à droite vide',
      'Touchez une tuile voisine de la case vide pour la faire glisser dedans',
      'Remettez 1~8 dans l\'ordre pour valider le niveau ; si vous épuisez vos coups, vous échouez'
    ],
    es: [
      'El puzle deslizante de 3×3, con las fichas del 1 al 8 desordenadas y la esquina inferior derecha vacía',
      'Toca una ficha junto al hueco para deslizarla al espacio',
      'Coloca del 1 al 8 en orden para superar el nivel; si se acaban las jugadas, fallas'
    ]},
  'slitherlink': {
    zh: [
      '5×5 的盘，在格子边上画线，拼成一条闭合回路',
      '每格里的数字 = 这一格四条边中被画上的边数',
      '线索全对且回路闭合、只有一个环算通关'
    ],
    en: [
      'Draw along cell edges on a 5×5 board to form one closed loop',
      'A number inside a cell says how many of its four edges carry a line',
      'Match every clue and close a single loop to clear it'
    ]
  ,
    de: [
      'Auf einem 5×5 Spielfeld zeichnest du Linien auf den Kanten der Felder und bildest daraus einen geschlossenen Rundweg',
      'Die Zahl in einem Feld = die Zahl seiner vier Kanten, auf denen eine Linie liegt',
      'Stimmen alle Hinweise und ist der Rundweg geschlossen und besteht aus genau einer Schleife, ist das Level abgeschlossen'
    ],
    fr: [
      'Sur un plateau 5×5, tracez des traits le long des bords des cases pour former une boucle fermée',
      'Le nombre dans une case indique combien de ses quatre côtés portent un trait',
      'Respectez tous les indices et fermez une boucle unique pour valider le niveau'
    ],
    es: [
      'En un tablero de 5×5, dibuja líneas por los bordes de las casillas hasta formar un único bucle cerrado',
      'El número de cada casilla dice cuántos de sus cuatro bordes llevan línea',
      'Acierta todas las pistas y cierra un solo bucle para superar el nivel'
    ]},
  'sudoku': {
    zh: [
      '9×9 的数独，每行、每列都要出现 1~9 且不重复',
      '3×3 为一宫，每一宫里也要 1~9 各一次',
      '填满且行列宫都不冲突算通关'
    ],
    en: [
      'Classic 9×9 sudoku — every row and column must contain 1–9 exactly once',
      'Each 3×3 box must also hold 1–9 exactly once',
      'Fill the board with no conflicts in any row, column or box to clear it'
    ],
    fr: [
      'Sudoku 9×9 classique — chaque ligne et chaque colonne doivent contenir 1–9 une seule fois',
      'Chaque bloc 3×3 doit aussi contenir 1–9 une seule fois',
      'Remplissez la grille sans conflit de ligne, colonne ou bloc pour réussir'
    ],
    de: [
      'Klassisches 9×9-Sudoku – jede Zeile und jede Spalte muss 1–9 genau einmal enthalten',
      'Jeder 3×3-Block muss ebenfalls 1–9 genau einmal enthalten',
      'Fülle das Gitter ohne Konflikt in Zeile, Spalte oder Block, um zu bestehen'
    ]
  ,
    es: [
      'Sudoku clásico de 9×9: cada fila y cada columna deben llevar del 1 al 9 exactamente una vez',
      'Cada caja de 3×3 también tiene que llevar del 1 al 9 una sola vez',
      'Rellena el tablero sin conflictos en filas, columnas ni cajas para superar el nivel'
    ]},
  'sum_snake': {
    zh: [
      '4×4 的盘上有一条蛇，从蛇头出发沿相邻格延伸',
      '路径上经过的数字会累加',
      '和正好等于目标算通关；超过目标就撑爆失败（数字全为正，只能回退）'
    ],
    en: [
      'A snake starts at its head on a 4×4 board and extends through neighbouring cells',
      'The numbers along its path add up as it grows',
      'Hit the target exactly to clear it; overshoot and it bursts, since all numbers are positive and you can only back up'
    ]
  ,
    de: [
      'Auf einem 4×4-Spielfeld liegt eine Schlange, die vom Kopf aus durch benachbarte Felder wächst',
      'Die Zahlen auf ihrem Weg werden dabei zusammengezählt',
      'Triff die Zielsumme genau, dann hast du es geschafft; gehst du darüber, platzt die Schlange und du verlierst — alle Zahlen sind positiv, du kannst nur zurück'
    ],
    fr: [
      'Un serpent part de sa tête sur un plateau 4×4 et s\'étend à travers les cases voisines',
      'Les nombres le long de son chemin s\'additionnent à mesure qu\'il grandit',
      'Atteignez exactement l\'objectif pour valider ; dépassez-le et il éclate, car tous les nombres sont positifs et vous ne pouvez que reculer'
    ],
    es: [
      'En un tablero de 4×4 una serpiente parte de su cabeza y se alarga por casillas contiguas',
      'Los números por los que pasa se van sumando',
      'Da exactamente con el objetivo para superar el nivel; si te pasas revienta, porque todos los números son positivos y solo puedes retroceder'
    ]},
  'tangle_fix': {
    zh: [
      '六个节点排成一行，中间有很多连线互相交叉',
      '点两个节点就能交换它们的位置',
      '把交叉数降到 0 算通关；步数用完还有交叉就失败'
    ],
    en: [
      'Six nodes sit in a row with many lines crossing between them',
      'Tap two nodes to swap their positions',
      'Reduce the crossings to zero to clear it; run out of moves with any crossing left and you fail'
    ]
  ,
    de: [
      'Sechs Knoten stehen in einer Reihe, dazwischen kreuzen sich viele Linien',
      'Tippe zwei Knoten an, um ihre Plätze zu tauschen',
      'Bringe die Zahl der Kreuzungen auf 0, dann hast du es geschafft; sind die Züge aufgebraucht und es kreuzt sich noch etwas, verlierst du'
    ],
    fr: [
      '6 nœuds alignés, avec de nombreuses lignes qui se croisent entre eux',
      'Touchez 2 nœuds pour échanger leurs positions',
      'Ramenez les croisements à 0 pour valider ; si vous épuisez vos coups avec des croisements restants, c\'est perdu'
    ],
    es: [
      'Seis nodos en fila con muchas líneas cruzándose entre ellos',
      'Toca dos nodos para intercambiar sus posiciones',
      'Reduce los cruces a 0 para superar el nivel; si se acaban las jugadas y aún queda algún cruce, fallas'
    ]},
  'tapa': {
    zh: [
      '5×5 的盘，涂黑一些格子',
      '每个数字格的八邻域里，黑格要按数字连成相应段数（比如「1 2」= 一段 1 格、隔开、再一段 2 格）',
      '黑格连成一片、不许出现 2×2 黑块、数字格本身不能涂黑；180 秒倒计时归零就失败'
    ],
    en: [
      'Blacken some cells on a 5×5 board',
      'Around each clue cell the black cells must form runs matching its digits (so “1 2” means a run of one, a gap, then a run of two)',
      'Black cells must stay connected with no 2×2 block, and clue cells stay white; the 180-second timer running out means failure'
    ]
  ,
    de: [
      'Auf einem 5×5-Spielfeld schwärzt du einige Felder',
      'Rund um jedes Zahlenfeld müssen die schwarzen Felder passend zu den Ziffern zusammenhängende Streifen bilden (z. B. „1 2“ = ein Streifen aus 1 Feld, eine Lücke, dann ein Streifen aus 2 Feldern)',
      'Die schwarzen Felder müssen zusammenhängen, kein 2×2-Block darf schwarz sein und Zahlenfelder bleiben weiß; läuft der 180-Sekunden-Countdown ab, verlierst du'
    ],
    fr: [
      'Noircissez certaines cases d\'un plateau 5×5',
      'Dans les 8 cases voisines de chaque case indice, les cases noires doivent former des segments correspondant à ses chiffres (ainsi « 1 2 » = un segment de 1 case, une séparation, puis un segment de 2 cases)',
      'Les cases noires doivent rester connectées, sans bloc 2×2, et les cases indice restent blanches ; si le compte à rebours de 180 secondes atteint 0, c\'est perdu'
    ],
    es: [
      'En un tablero de 5×5, pinta de negro algunas casillas',
      'Alrededor de cada casilla con número, las negras deben formar las tiradas que indican sus dígitos (por ejemplo «1 2» = una de 1, un hueco y otra de 2)',
      'Las negras deben quedar conectadas, sin ningún bloque de 2×2, y las casillas con número no se pintan; si la cuenta atrás de 180 segundos llega a cero, fallas'
    ]},
  'tenner_grid': {
    zh: [
      '盘面随难度 7×7 / 10×10 / 13×13；每行、每列都要含 0 到 N-1 各一次',
      '点空格选中，再点数字键盘填入；再点同一个数字就是擦掉',
      '普通档：填满本档所有格子且无冲突算通关；冲突满 3 次就失败（冲突的数不会落盘）；题数与通关线随难度变化'
    ],
    en: [
      'The grid is 7×7 / 10×10 / 13×13 depending on difficulty; every row and column must contain 0 to N-1 exactly once',
      'Tap a cell then a digit to fill it; tapping the same digit again erases',
      'Normal: Fill every cell of this board with no conflict to clear it; three conflicts and you fail — a conflicting digit never lands; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Das Spielfeld ist je nach Schwierigkeit 7×7 / 10×10 / 13×13; jede Zeile und jede Spalte muss 0 bis N-1 je genau einmal enthalten',
      'Tippe ein leeres Feld an, um es auszuwählen, dann eine Ziffer im Ziffernblock zum Eintragen; tippst du dieselbe Ziffer noch einmal an, wird sie gelöscht',
      'Normal: Füllst du alle Felder dieses Spielfelds ohne Konflikt, hast du es geschafft; 3 Konflikte und du verlierst (eine kollidierende Ziffer wird nie gesetzt); Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'La grille fait 7×7 / 10×10 / 13×13 selon la difficulté ; chaque ligne et chaque colonne doit contenir 0 à N-1 exactement une fois',
      'Touchez une case puis un chiffre pour la remplir ; touchez à nouveau le même chiffre pour effacer',
      'Normal : remplissez toutes les cases de la grille sans conflit pour valider ; 3 conflits et c\'est perdu — un chiffre en conflit n\'est jamais posé ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'El tablero es 7×7 / 10×10 / 13×13 según la dificultad; cada fila y cada columna deben llevar del 0 al N-1 una sola vez',
      'Toca una casilla para seleccionarla y luego un número del teclado para rellenarla; tocar el mismo número otra vez lo borra',
      'Normal: rellena todas las casillas de este tablero sin conflictos para superar el nivel; con 3 conflictos fallas (el número en conflicto no llega a colocarse). El número de preguntas y la marca cambian con la dificultad'
    ]},
  'tents_and_trees': {
    zh: [
      '6×6 的盘上，每棵树旁边要放恰好一顶帐篷',
      '帐篷之间不能相邻 —— 上下左右和斜角都不行',
      '行列边上的数字是该行/该列的帐篷总数；全部满足算通关，违规摆放 3 次就失败'
    ],
    en: [
      'On a 6×6 board each tree needs exactly one tent beside it',
      'Tents may never touch, not even diagonally',
      'The numbers outside count tents in that row or column; satisfy everything to clear it, and three illegal placements mean failure'
    ]
  ,
    de: [
      'Auf einem 6×6-Spielfeld braucht jeder Baum genau ein Zelt daneben',
      'Zelte dürfen sich nicht berühren — weder waagerecht, senkrecht noch diagonal',
      'Die Zahlen am Rand geben die Zelte in dieser Zeile bzw. Spalte an; erfüllst du alles, hast du es geschafft — 3 regelwidrige Platzierungen und du verlierst'
    ],
    fr: [
      'Sur un plateau 6×6, chaque arbre a besoin d\'exactement 1 tente à côté de lui',
      'Les tentes ne peuvent jamais se toucher, pas même en diagonale',
      'Les nombres à l\'extérieur comptent les tentes de cette ligne/cette colonne ; satisfaites toutes les contraintes pour valider, et 3 placements illégaux signifient la défaite'
    ],
    es: [
      'En un tablero de 6×6, cada árbol necesita exactamente una tienda al lado',
      'Las tiendas no pueden tocarse: ni de lado ni en diagonal',
      'Los números de fuera cuentan las tiendas de esa fila o columna; cumple todo para superar el nivel, y con 3 colocaciones ilegales fallas'
    ]},
  'water_sort': {
    zh: [
      '试管里的颜色一层层叠着',
      '点一根试管选中，再点另一根把最上面那层倒过去（同色或空管才收）',
      '每根试管都只剩一种颜色算通关；一步都走不动就失败'
    ],
    en: [
      'Test tubes hold layers of coloured liquid',
      'Tap a tube to select it, then tap another to pour the top layer across — only onto the same colour or an empty tube',
      'Get every tube down to a single colour to clear it; if nothing can move, you fail'
    ]
  ,
    de: [
      'In den Reagenzgläsern stapeln sich die Farben in Schichten',
      'Tippe ein Glas an, um es auszuwählen, dann ein anderes, um die oberste Schicht umzugießen — nur auf gleiche Farbe oder in ein leeres Glas',
      'Hat jedes Glas am Ende nur noch eine Farbe, hast du es geschafft; geht kein Zug mehr, verlierst du'
    ],
    fr: [
      'Les éprouvettes contiennent des couches de liquide coloré',
      'Touchez une éprouvette pour la sélectionner, puis une autre pour verser la couche du dessus — uniquement sur la même couleur ou sur une éprouvette vide',
      'Amenez chaque éprouvette à une seule couleur pour valider ; si plus rien ne peut bouger, c\'est perdu'
    ],
    es: [
      'Los tubos de ensayo guardan capas de líquido de colores',
      'Toca un tubo para seleccionarlo y luego otro para verter la capa de arriba; solo se admite sobre el mismo color o en un tubo vacío',
      'Deja cada tubo con un solo color para superar el nivel; si no se puede mover nada, fallas'
    ]},
  'yajilin': {
    zh: [
      '点白格把它涂黑',
      '带箭头的线索格不能取消，它告诉你那个方向上有几个黑格',
      '4 道题全部做成合法的环算通关'
    ],
    en: [
      'Tap white cells to blacken them',
      'Arrow clues cannot be cancelled — each tells how many black cells lie in that direction',
      'Complete all four puzzles as valid loops to clear it'
    ]
  ,
    de: [
      'Tippe weiße Felder an, um sie zu schwärzen',
      'Hinweisfelder mit Pfeil lassen sich nicht aufheben — sie sagen dir, wie viele schwarze Felder in dieser Richtung liegen',
      'Löst du alle 4 Rätsel als gültige geschlossene Schleife, hast du es geschafft'
    ],
    fr: [
      'Touchez des cases blanches pour les noircir',
      'Les cases indice à flèche ne peuvent pas être annulées — chacune indique combien de cases noires se trouvent dans cette direction',
      'Résolvez les 4 grilles sous forme de boucles valides pour valider'
    ],
    es: [
      'Toca casillas blancas para pintarlas de negro',
      'Las casillas con flecha no se pueden cancelar: cada una te dice cuántas negras hay en esa dirección',
      'Resuelve los 4 puzles como bucles válidos para superar el nivel'
    ]},
  'algebraic_balance': {
    zh: [
      '屏幕上一个一元一次方程，形如 a·x + b = c（也可能出现减号）',
      '从 4 个候选值里点出 x 的解',
      '普通档：一共 10 题，答对 7 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A one-variable linear equation appears, shaped like a·x + b = c (the sign may be a minus too)',
      'Solve for x and tap it among four candidates',
      'Normal: Ten questions in all — get at least seven right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Auf dem Bildschirm steht eine lineare Gleichung der Form a·x + b = c (auch mit Minuszeichen möglich)',
      'Tippe unter den 4 Kandidaten die Lösung für x an',
      'Normal: insgesamt 10 Fragen; mindestens 7 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Une équation linéaire à une inconnue s\'affiche, de la forme a·x + b = c (le signe peut aussi être un moins)',
      'Résolvez pour x et touchez la bonne réponse parmi 4 candidates',
      'Normal : 10 questions au total — au moins 7 bonnes réponses pour valider ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'Aparece una ecuación lineal de una incógnita con la forma a·x + b = c (el signo también puede ser menos)',
      'Despeja x y tócalo entre los 4 valores candidatos',
      'Normal: 10 preguntas en total; con 7 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'arithmetic_chain': {
    zh: [
      '从一个起始数出发，依次点运算符，最多 4 步',
      '每点一个运算符，当前数就按它变一次',
      '普通档：让结果正好落到目标数上；5 关过 4 关算通关；题数与通关线随难度变化'
    ],
    en: [
      'Start from a given number and tap operators one after another, at most four steps',
      'Each operator you tap transforms the running value',
      'Normal: Land exactly on the target; clear 4 of the 5 stages to pass; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Starte bei einer Ausgangszahl und tippe nacheinander Operatoren an, höchstens 4 Schritte',
      'Jeder angetippte Operator verwandelt den aktuellen Wert einmal',
      'Normal: Lande genau auf der Zielzahl; schaffst du 4 von 5 Runden, hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Partez d\'un nombre de départ et touchez les opérateurs l\'un après l\'autre, 4 étapes au maximum',
      'Chaque opérateur touché transforme la valeur courante',
      'Normal : tombez exactement sur le nombre cible ; réussissez 4 des 5 niveaux pour valider ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'Parte de un número inicial y toca operadores seguidos, con 4 pasos como máximo',
      'Cada operador que tocas transforma el valor actual',
      'Normal: deja el resultado justo en el número objetivo y supera 4 de las 5 rondas; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'balance_scale': {
    zh: [
      '左盘放着要称的物体，重量已经标出来了',
      '右盘自己挑砝码 —— 点一下放上，再点一下拿回',
      '右盘砝码刚好等于物体重量就过关，连过本档关数（4 / 5 / 7 关）算通关；任何一关右盘超重，天平立刻翻，直接失败'
    ],
    en: [
      'The object to weigh sits on the left pan with its weight shown',
      'Load the right pan with weights yourself — tap to add one, tap again to take it back',
      'Match the weight exactly to pass; clear the level quota (4 / 5 / 7 rounds depending on difficulty), but overload the pan even once and the scale tips and you fail on the spot'
    ]
  ,
    de: [
      'Auf der linken Waagschale liegt das Objekt, sein Gewicht steht bereits dabei',
      'Die rechte Schale belegst du selbst mit Gewichten — einmal tippen legt eins auf, noch einmal tippen nimmt es zurück',
      'Stimmt das Gewicht rechts genau mit dem Objekt überein, ist die Runde bestanden; schaffst du die Runden dieser Stufe in Folge (4 / 5 / 7 Runden), hast du es geschafft; ist die rechte Schale auch nur einmal zu schwer, kippt die Waage sofort und du verlierst direkt'
    ],
    fr: [
      'L\'objet à peser est sur le plateau de gauche, son poids est indiqué',
      'Chargez vous-même le plateau de droite — touchez pour ajouter un poids, touchez à nouveau pour le retirer',
      'Faites correspondre le poids exactement pour réussir ; validez le quota de niveaux (4 / 5 / 7 manches selon la difficulté), mais surchargez le plateau une seule fois et la balance bascule : c\'est perdu sur-le-champ'
    ],
    es: [
      'El objeto que hay que pesar está en el plato izquierdo, con su peso ya indicado',
      'Tú cargas el plato derecho: toca un peso para ponerlo y toca otra vez para retirarlo',
      'Iguala el peso exactamente para pasar cada ronda y supera la cuota de tu dificultad (4 / 5 / 7 rondas); si el plato se pasa de peso aunque sea una vez, la balanza vuelca y fallas al instante'
    ]},
  'base_conversion_run': {
    zh: [
      '十进制和二进制、八进制、十六进制之间互相换算',
      '四选一作答；答对连击加分，答错扣 3 秒',
      '答对足够多题即通关（题数与时限随难度变化）；时间归零还没达标就失败'
    ],
    en: [
      'Convert between decimal and binary, octal or hexadecimal',
      'Pick one of four answers; right answers build a combo, wrong ones cost 3 seconds',
      'Get enough right to clear it (question count and time limit scale with difficulty); running out of time short of the goal fails you'
    ]
  ,
    de: [
      'Rechne zwischen Dezimal und Binär, Oktal oder Hexadezimal um',
      'Wähle eine von vier Antworten; richtige Antworten erhöhen die Punktzahl (Combo), falsche kosten 3 Sekunden',
      'Genug richtige Antworten schaffen es (Fragenzahl und Zeitlimit variieren mit der Schwierigkeit); läuft die Zeit ab, bevor du das Ziel erreichst, verlierst du'
    ],
    fr: [
      'Convertissez entre décimal et binaire, octal ou hexadécimal',
      'Choisissez une réponse parmi 4 ; les bonnes réponses enchaînent un combo, les mauvaises coûtent 3 secondes',
      'Obtenez assez de bonnes réponses pour valider (le nombre de questions et la limite de temps varient avec la difficulté) ; si le temps s\'épuise avant l\'objectif, c\'est perdu'
    ],
    es: [
      'Convierte entre decimal y binario, octal o hexadecimal',
      'Elige una de las cuatro respuestas; los aciertos encadenan combo y los fallos cuestan 3 segundos',
      'Superas el nivel con suficientes aciertos (el número de preguntas y el tiempo límite cambian con la dificultad); si el tiempo llega a cero sin alcanzar la marca, fallas'
    ]},
  'binary_code': {
    zh: [
      '给出一个目标数（十进制 1~255）',
      '点亮 8 个位开关拼出它 —— 每个开关就是一个二进制位',
      '拼对自动进下一关；限时内拼对 6 关算通关（时限随难度变化）'
    ],
    en: [
      'A target number appears, from 1 to 255 in decimal',
      'Light up the eight bit switches to build it — each switch is one binary digit',
      'A correct total advances you automatically; clear 6 rounds before time runs out (the time limit scales with difficulty)'
    ]
  ,
    de: [
      'Ein Ziel wird vorgegeben (dezimal 1–255)',
      'Schalte die 8 Bitschalter ein, um sie zu bilden — jeder Schalter ist genau ein Binärbit',
      'Stimmt die Summe, geht es automatisch weiter; schaffst du 6 Runden im Zeitlimit, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit)'
    ],
    fr: [
      'Un nombre cible apparaît, de 1 à 255 en décimal',
      'Allumez les 8 interrupteurs pour le composer — chaque interrupteur est un bit',
      'Un total correct vous fait avancer automatiquement ; validez 6 manches avant la fin du temps (la limite de temps varie avec la difficulté)'
    ],
    es: [
      'Aparece un número objetivo (del 1 al 255 en decimal)',
      'Enciende los 8 interruptores de bit para componerlo: cada interruptor es un dígito binario',
      'Si aciertas pasas solo a la siguiente ronda; supera 6 rondas antes de que se acabe el tiempo (el tiempo límite cambia con la dificultad)'
    ]},
  'binomial_match': {
    zh: [
      '给定 (a+b)ⁿ，左列是 4 个展开项 aᵏb^(n−k)，右列是打乱的 4 个系数',
      '左边点一个、右边点一个，配对正确就锁定',
      '4 组全配对算通关；错满 3 次就失败'
    ],
    en: [
      'Given (a+b)ⁿ, the left column holds four expansion terms aᵏb^(n−k) and the right column their four coefficients, shuffled',
      'Tap one on each side — a correct pairing locks in',
      'Match all four to clear it; three mistakes and you fail'
    ]
  ,
    de: [
      'Gegeben ist (a+b)ⁿ: links stehen 4 Entwicklungsterme aᵏb^(n−k), rechts die 4 zugehörigen Koeffizienten in gemischter Reihenfolge',
      'Tippe links einen und rechts einen an — passt das Paar, rastet es ein',
      'Bringst du alle 4 Paare zusammen, hast du es geschafft; 3 Fehler und du verlierst'
    ],
    fr: [
      'Avec (a+b)ⁿ, la colonne de gauche contient 4 termes du développement aᵏb^(n−k) et celle de droite leurs 4 coefficients, mélangés',
      'Touchez un élément de chaque côté — une paire correcte se verrouille',
      'Associez les 4 paires pour valider ; 3 erreurs et c\'est perdu'
    ],
    es: [
      'Dado (a+b)ⁿ, la columna izquierda tiene 4 términos del desarrollo aᵏb^(n−k) y la derecha sus 4 coeficientes, desordenados',
      'Toca uno a la izquierda y uno a la derecha: la pareja correcta queda fijada',
      'Empareja las 4 para superar el nivel; con 3 fallos pierdes'
    ]},
  'calculation_sprint': {
    zh: [
      '加减乘除心算，一题接一题',
      '四选一作答；答对连击加分，答错扣 3 秒',
      '限时内答对 15 题算通关（时限随难度变化）；时间归零还没达标就失败'
    ],
    en: [
      'Mental arithmetic — add, subtract, multiply, divide — one question after another',
      'Pick one of four answers; right answers build a combo, wrong ones cost 3 seconds',
      'Get 15 right before time runs out (the time limit scales with difficulty); if you are short when time runs out, you fail'
    ]
  ,
    de: [
      'Kopfrechnen mit Plus, Minus, Mal und Geteilt — eine Aufgabe nach der anderen',
      'Wähle eine von vier Antworten; richtige Antworten erhöhen die Punktzahl (Combo), falsche kosten 3 Sekunden',
      'Schaffst du 15 richtige Antworten im Zeitlimit, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit); läuft die Zeit ab, bevor du das Ziel erreichst, verlierst du'
    ],
    fr: [
      'Calcul mental — additions, soustractions, multiplications, divisions — une question après l\'autre',
      'Choisissez une réponse parmi 4 ; les bonnes réponses enchaînent un combo, les mauvaises coûtent 3 secondes',
      'Obtenez 15 bonnes réponses avant la fin du temps (la limite varie avec la difficulté) ; si vous êtes en dessous à l\'expiration, c\'est perdu'
    ],
    es: [
      'Cálculo mental —sumar, restar, multiplicar y dividir— una pregunta tras otra',
      'Elige una de las cuatro respuestas; los aciertos encadenan combo y los fallos cuestan 3 segundos',
      'Supera el nivel acertando 15 antes de que se acabe el tiempo (el tiempo límite cambia con la dificultad); si el tiempo llega a cero sin alcanzarlo, fallas'
    ]},
  'collatz': {
    zh: [
      '从随机起点出发，每一步从 4 个候选里选出正确的下一项',
      '规则很简单：偶数除以 2，奇数乘 3 加 1',
      '一路推到 1 算通关；错满 3 次就失败'
    ],
    en: [
      'Start from a random number and pick the correct next term from four candidates each step',
      'The rule is simple: halve an even number, or triple an odd one and add 1',
      'Reach 1 to clear it; three mistakes and you fail'
    ]
  ,
    de: [
      'Starte bei einer zufälligen Zahl und wähle bei jedem Schritt aus 4 Kandidaten den richtigen nächsten Term',
      'Die Regel ist einfach: eine gerade Zahl durch 2 teilen, eine ungerade mal 3 nehmen und 1 addieren',
      'Arbeitest du dich bis zur 1 durch, hast du es geschafft; 3 Fehler und du verlierst'
    ],
    fr: [
      'Partez d\'un nombre aléatoire et choisissez à chaque étape le bon terme suivant parmi 4 candidats',
      'La règle est simple : divisez un nombre pair par 2, ou triples un nombre impair et ajoutez 1',
      'Atteignez 1 pour valider ; 3 erreurs et c\'est perdu'
    ],
    es: [
      'Parte de un número al azar y en cada paso elige el siguiente término correcto entre 4 candidatos',
      'La regla es simple: si es par, divide entre 2; si es impar, multiplícalo por 3 y suma 1',
      'Llega hasta 1 para superar el nivel; con 3 fallos pierdes'
    ]},
  'countdown_math': {
    zh: [
      '点一个数字 → 点一个运算符 → 再点一个数字，一步步算出目标数',
      '目标数显示在屏幕上方；中间结果会保留下来继续运算',
      '限时内解出 3 题以上算通关（时限随难度变化）'
    ],
    en: [
      'Tap a number, then an operator, then another number — build your way to the target',
      'The target sits at the top of the screen, and intermediate results carry over for the next operation',
      'Solve at least 3 before time runs out (the time limit scales with difficulty)'
    ]
  ,
    de: [
      'Tippe eine Zahl an → dann einen Operator → dann noch eine Zahl, und rechne dich Schritt für Schritt zur Zielzahl',
      'Die Zielzahl steht oben auf dem Bildschirm; Zwischenergebnisse bleiben erhalten und werden weiterverrechnet',
      'Löst du mindestens 3 Aufgaben im Zeitlimit, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit)'
    ],
    fr: [
      'Touchez un nombre, puis un opérateur, puis un autre nombre — construisez votre chemin vers la cible',
      'La cible est affichée en haut de l\'écran, et les résultats intermédiaires sont conservés pour l\'opération suivante',
      'Résolvez au moins 3 avant la fin du temps (la limite varie avec la difficulté)'
    ],
    es: [
      'Toca un número → toca un operador → toca otro número, paso a paso, para llegar al objetivo',
      'El objetivo se muestra arriba de la pantalla y los resultados intermedios se conservan para la siguiente operación',
      'Resuelve 3 o más antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad)'
    ]},
  'crypto_arithmetic': {
    zh: [
      '一个竖式里几个字母各代表一个数字，同一个字母代表同一个数字',
      '给五个字母指派互不相同的数字，而且多位数首位不能是 0',
      '普通档：5 题里解出 4 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'In a column sum each letter stands for one digit, and the same letter is always the same digit',
      'Assign five distinct digits to the letters, keeping in mind a multi-digit number cannot start with 0',
      'Normal: Solve at least 4 of the 5 puzzles to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'In einer schriftlichen Rechnung steht jeder Buchstabe für eine Ziffer, und derselbe Buchstabe steht immer für dieselbe Ziffer',
      'Vergib fünf verschiedene Ziffern an die fünf Buchstaben, wobei eine mehrstellige Zahl nicht mit 0 beginnen darf',
      'Normal: löst du mindestens 4 der 5 Rätsel, hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Dans une addition posée, chaque lettre représente un chiffre, et la même lettre est toujours le même chiffre',
      'Attribuez 5 chiffres distincts aux lettres, en sachant qu\'un nombre à plusieurs chiffres ne peut pas commencer par 0',
      'Normal : résolvez au moins 4 des 5 grilles pour valider ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'En una suma en columna cada letra representa un dígito, y la misma letra es siempre el mismo dígito',
      'Asigna cinco dígitos distintos a las letras, teniendo en cuenta que un número de varias cifras no puede empezar por 0',
      'Normal: resuelve 4 o más de los 5 puzles para superar el nivel; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'digit_swap_eq': {
    zh: [
      '屏幕上是几个「被交换了数字」的错误等式',
      '点两个数字块就能交换它们的位置',
      '把等式改对；限时内改对 5 个以上算通关（时限随难度变化）'
    ],
    en: [
      'Several equations sit on screen with digits swapped into the wrong places',
      'Tap two digit tiles to swap their positions',
      'Fix the equations — get at least 5 right before time runs out (the time limit scales with difficulty)'
    ]
  ,
    de: [
      'Auf dem Bildschirm stehen mehrere falsche Gleichungen mit vertauschten Ziffern',
      'Tippe zwei Ziffern-Kacheln an, um ihre Plätze zu tauschen',
      'Mach die Gleichungen richtig; korrigierst du mindestens 5 im Zeitlimit, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit)'
    ],
    fr: [
      'Plusieurs équations fausses s\'affichent, avec des chiffres échangés',
      'Touchez 2 tuiles de chiffres pour échanger leurs positions',
      'Corrigez au moins 5 équations avant la fin du temps (la limite varie avec la difficulté)'
    ],
    es: [
      'En pantalla hay varias ecuaciones malas con las cifras cambiadas de sitio',
      'Toca dos fichas de número para intercambiar sus posiciones',
      'Corrige las ecuaciones: acierta 5 o más antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad)'
    ]},
  'divisibility_dash': {
    zh: [
      '屏幕上一个数和一个除数',
      '快速判断「能整除」还是「不能整除」',
      '限时内答对 12 题以上算通关（时限随难度变化）'
    ],
    en: [
      'A number and a divisor appear together',
      'Quickly decide whether it divides evenly',
      'Get at least 12 right before time runs out (the time limit scales with difficulty)'
    ]
  ,
    de: [
      'Auf dem Bildschirm stehen eine Zahl und ein Divisor',
      'Entscheide schnell, ob die Zahl ohne Rest teilbar ist oder nicht',
      'Beantwortest du mindestens 12 im Zeitlimit richtig, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit)'
    ],
    fr: [
      'Un nombre et un diviseur apparaissent ensemble',
      'Décidez rapidement s\'il se divise exactement',
      'Obtenez au moins 12 bonnes réponses avant la fin du temps (la limite varie avec la difficulté)'
    ],
    es: [
      'Aparecen juntos un número y un divisor',
      'Decide rápido si la división es exacta o no',
      'Acierta 12 o más antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad)'
    ]},
  'exponent_tower': {
    zh: [
      '屏幕上一个幂塔 a^(b^c)',
      '要算出它的值，从 4 个候选里选一个',
      '普通档：注意是从上往下算：先算 b^c，再拿它当指数。8 题答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A power tower a^(b^c) appears on screen',
      'Work out its value and pick from four candidates',
      'Normal: Remember it stacks upward: compute b^c first, then raise a to that. Get at least 6 of 8 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Auf dem Bildschirm steht ein Potenzturm a^(b^c)',
      'Berechne seinen Wert und wähle einen von 4 Kandidaten',
      'Normal: Achte darauf, von oben nach unten zu rechnen — erst b^c, dann a mit diesem Wert potenzieren. Mindestens 6 von 8 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Une tour de puissances a^(b^c) s\'affiche à l\'écran',
      'Calculez sa valeur et choisissez parmi 4 propositions',
      'Normal : rappelez-vous qu\'elle se lit de haut en bas — calculez d\'abord b^c, puis élevez a à cette puissance. Au moins 6 bonnes réponses sur 8 pour valider ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'En pantalla aparece una torre de potencias a^(b^c)',
      'Calcula su valor y elige entre los 4 candidatos',
      'Normal: ojo, se calcula de arriba abajo, primero b^c y luego a elevado a eso. Acierta 6 o más de 8 para superar el nivel; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'factor_finder': {
    zh: [
      '屏幕上有一个数 n，下面 12 格候选数',
      '点出 n 的所有因数；踩到非因数就扣一条命',
      '3 条命内闯完 4 关算通关'
    ],
    en: [
      'A number n appears with twelve candidate values below it',
      'Tap every factor of n; touching a non-factor costs one life',
      'Clear all 4 levels without losing your 3 lives to pass'
    ]
  ,
    de: [
      'Auf dem Bildschirm steht eine Zahl n, darunter 12 Kandidaten',
      'Tippe alle Teiler von n an; ein Nicht-Teiler kostet ein Leben',
      'Schaffst du alle 4 Level, ohne deine 3 Leben zu verlieren, hast du es geschafft'
    ],
    fr: [
      'Un nombre n s\'affiche avec 12 valeurs candidates en dessous',
      'Touchez tous les diviseurs de n ; toucher un non-diviseur coûte une vie',
      'Terminez les 4 niveaux sans perdre vos 3 vies pour valider'
    ],
    es: [
      'Aparece un número n con 12 candidatos debajo',
      'Toca todos los divisores de n; si tocas uno que no lo es, pierdes una vida',
      'Supera los 4 niveles sin gastar tus 3 vidas para pasar'
    ]},
  'fibonacci_merge': {
    zh: [
      '点两个相邻的格子',
      '如果两数之和也是斐波那契数，它们就合并成那个和，另一格补一个新数',
      '合出 21 算通关；错 3 次就失败'
    ],
    en: [
      'Tap two neighbouring cells',
      'If their sum is also a Fibonacci number they merge into it, and a fresh number takes the other cell',
      'Merge your way up to 21 to clear it; three mistakes and you fail'
    ]
  ,
    de: [
      'Tippe zwei benachbarte Felder an',
      'Ist ihre Summe ebenfalls eine Fibonacci-Zahl, verschmelzen sie zu dieser Summe und im anderen Feld erscheint eine neue Zahl',
      'Kombinierst du dich bis zur 21 hoch, hast du es geschafft; 3 Fehler und du verlierst'
    ],
    fr: [
      'Touchez 2 cases voisines',
      'Si leur somme est aussi un nombre de Fibonacci, elles fusionnent en cette somme et une nouvelle valeur remplit l\'autre case',
      'Fusionnez jusqu\'à 21 pour valider ; 3 erreurs et c\'est perdu'
    ],
    es: [
      'Toca dos casillas contiguas',
      'Si su suma también es un número de Fibonacci, se funden en ella y en la otra casilla aparece un número nuevo',
      'Fusiona hasta llegar a 21 para superar el nivel; con 3 fallos pierdes'
    ]},
  'fraction_match': {
    zh: [
      '8 张牌两两成对，每一对是两个等值的分数（比如 1/2 和 2/4）',
      '每次翻两张，配成就锁定',
      '限时内配齐 4 对算通关（时限随难度变化）；超时就失败'
    ],
    en: [
      'Eight cards form four pairs — each pair is two fractions of equal value, like 1/2 and 2/4',
      'Flip two at a time; a match locks in',
      'Match all 4 pairs before time runs out (the time limit scales with difficulty); run over and you fail'
    ]
  ,
    de: [
      '8 Karten bilden 4 Paare — jedes Paar sind zwei gleichwertige Brüche (z. B. 1/2 und 2/4)',
      'Decke jeweils zwei auf; passt es, rastet das Paar ein',
      'Findest du alle 4 Paare im Zeitlimit, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit); läuft die Zeit ab, verlierst du'
    ],
    fr: [
      '8 cartes forment 4 paires — chaque paire réunit deux fractions de même valeur, comme 1/2 et 2/4',
      'Retournez 2 cartes à la fois ; une paire correcte se verrouille',
      'Associez les 4 paires avant la fin du temps (la limite varie avec la difficulté) ; si le temps est écoulé, c\'est perdu'
    ],
    es: [
      '8 cartas forman 4 parejas: cada pareja son dos fracciones de igual valor, como 1/2 y 2/4',
      'Voltea dos cada vez; la pareja correcta queda fijada',
      'Empareja las 4 parejas antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad); si se pasa, fallas'
    ]},
  'inequality_dash': {
    zh: [
      '屏幕上一个不等式 ax + c ⋚ k',
      '把它解成 x 的范围，四选一',
      '限时内答对 8 题算通关（时限随难度变化）；时间到还没达标就失败'
    ],
    en: [
      'An inequality ax + c ⋚ k appears',
      'Solve it into a range for x and pick one of four answers',
      'Get 8 right before time runs out (the time limit scales with difficulty); if you are short when time runs out, you fail'
    ]
  ,
    de: [
      'Auf dem Bildschirm steht eine Ungleichung ax + c ⋚ k',
      'Löse sie auf den Bereich für x hin und wähle eine von vier Antworten',
      'Beantwortest du 8 im Zeitlimit richtig, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit); liegst du bei Zeitablauf noch darunter, verlierst du'
    ],
    fr: [
      'Une inéquation ax + c ⋚ k s\'affiche',
      'Résolvez-la en un intervalle pour x et choisissez une réponse parmi 4',
      'Obtenez 8 bonnes réponses avant la fin du temps (la limite varie avec la difficulté) ; si vous êtes en dessous à l\'expiration, c\'est perdu'
    ],
    es: [
      'En pantalla aparece una inecuación ax + c ⋚ k',
      'Resuélvela en un rango para x y elige una de las cuatro respuestas',
      'Acierta 8 antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad); si se agota sin alcanzar la marca, fallas'
    ]},
  'magic_squares': {
    zh: [
      '3×3 的幻方挖掉了 4 格，要从托盘里选数字填回去',
      '填满后会校验八条线（3 行 + 3 列 + 2 条对角线）的和是否都相等',
      '限时内过 3 关算通关（时限随难度变化）；超时或错满 4 次就失败'
    ],
    en: [
      'Four cells are missing from a 3×3 magic square — pick numbers from the tray to fill them',
      'Once full, all eight lines (three rows, three columns, two diagonals) must share the same sum',
      'Clear 3 levels before time runs out (the time limit scales with difficulty); timing out or four mistakes means failure'
    ]
  ,
    de: [
      'Aus einem 3×3-magischen Quadrat fehlen 4 Felder — wähle Zahlen aus der Ablage und fülle sie zurück',
      'Ist es voll, wird geprüft, ob alle acht Linien (3 Zeilen + 3 Spalten + 2 Diagonalen) dieselbe Summe haben',
      'Schaffst du 3 Level im Zeitlimit, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit); Zeitablauf oder 4 Fehler und du verlierst'
    ],
    fr: [
      '4 cases manquent à un carré magique 3×3 — choisissez des nombres dans la réserve pour les remplir',
      'Une fois la grille complète, les 8 lignes (3 lignes + 3 colonnes + 2 diagonales) doivent avoir la même somme',
      'Validez 3 niveaux avant la fin du temps (la limite varie avec la difficulté) ; un dépassement de temps ou 4 erreurs signifient la défaite'
    ],
    es: [
      'A un cuadrado mágico de 3×3 le faltan 4 casillas: elige números de la bandeja para rellenarlas',
      'Al completarlo se comprueban las ocho líneas (3 filas, 3 columnas y 2 diagonales) para ver si todas suman lo mismo',
      'Antes de que se acabe el tiempo tienes que pasar 3 niveles (el tiempo límite cambia con la dificultad); si se agota el tiempo o acumulas 4 fallos, fallas'
    ]},
  'mental_abacus': {
    zh: [
      '屏幕上一串数连着加减（像算盘上的珠子那样罗列）',
      '五个数的连加连减，心算最终结果',
      '四选一作答；限时内答对 8 题算通关（时限随难度变化）'
    ],
    en: [
      'A chain of numbers is added and subtracted in a row, laid out like abacus beads',
      'Work out the final result of the five-term sum in your head',
      'Pick one of four answers; get 8 right before time runs out (the time limit scales with difficulty)'
    ]
  ,
    de: [
      'Auf dem Bildschirm werden Zahlen in einer Reihe addiert und subtrahiert (aufgereiht wie Perlen am Abakus)',
      'Rechne das Endergebnis der fünf Terme im Kopf aus',
      'Wähle eine von vier Antworten; 8 richtige im Zeitlimit, dann hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit)'
    ],
    fr: [
      'Une suite de nombres s\'additionne et se soustrait d\'affilée, disposée comme les boules d\'un boulier',
      'Calculez de tête le résultat final de cette somme de 5 termes',
      'Choisissez une réponse parmi 4 ; obtenez 8 bonnes réponses avant la fin du temps (la limite varie avec la difficulté)'
    ],
    es: [
      'En pantalla se van sumando y restando números en cadena, alineados como las cuentas de un ábaco',
      'Calcula mentalmente el resultado final de esa suma y resta de cinco números',
      'Elige una de las cuatro respuestas; acierta 8 antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad)'
    ]},
  'mental_calendar': {
    zh: [
      '给一个日期（1995 到 2035 年之间的任意一天）',
      '从七个星期里选出它真实是星期几',
      '限时内答对 6 题算通关（时限随难度变化）'
    ],
    en: [
      'Any date between 1995 and 2035 appears',
      'Pick the weekday it really fell on from the seven',
      'Get 6 right before time runs out (the time limit scales with difficulty)'
    ]
  ,
    de: [
      'Ein Datum wird vorgegeben (irgendein Tag zwischen 1995 und 2035)',
      'Wähle aus den sieben Wochentagen den, auf den es wirklich fiel',
      'Beantwortest du 6 im Zeitlimit richtig, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit)'
    ],
    fr: [
      'Une date quelconque entre 1995 et 2035 s\'affiche',
      'Choisissez parmi les 7 jours celui où elle tombait réellement',
      'Obtenez 6 bonnes réponses avant la fin du temps (la limite varie avec la difficulté)'
    ],
    es: [
      'Aparece una fecha (cualquier día entre 1995 y 2035)',
      'Elige entre los siete días de la semana cuál fue de verdad',
      'Acierta 6 antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad)'
    ]},
  'modulo_clock': {
    zh: [
      '现在是 N 点，再过 M 小时（或者 M 小时前）是几点？',
      '按模 12 算 —— 过了 12 点就绕回来',
      '普通档：四选一作答，一共 8 题；答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'It is N o’clock — what time will it be in M hours (or M hours ago)?',
      'Work modulo 12, so the clock wraps around',
      'Normal: Eight questions with four choices each; get at least 6 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Es ist N Uhr — wie viel Uhr ist es in M Stunden (oder vor M Stunden)?',
      'Rechne modulo 12 — nach der 12 geht es wieder von vorn los',
      'Normal: 8 Fragen mit je 4 Antworten; mindestens 6 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Il est N heures — quelle heure sera-t-il dans M heures (ou il y a M heures) ?',
      'Calculez modulo 12 : l\'horloge revient à zéro après 12',
      'Normal : 8 questions à 4 choix ; au moins 6 bonnes réponses pour valider ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'Son las N en punto: ¿qué hora será dentro de M horas (o hace M horas)?',
      'Se calcula módulo 12, así que al pasar de las 12 vuelve a empezar',
      'Normal: cuatro opciones y 8 preguntas en total; con 6 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'number_bonds': {
    zh: [
      '一个目标数要拆成两部分',
      '其中一部分已经给出，从四个选项里补上另一部分',
      '普通档：一共 10 题，答对 8 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A target number must split into two parts',
      'One part is given — pick the missing part from four options',
      'Normal: Ten questions in all; get at least 8 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Eine Zielzahl muss in zwei Teile zerlegt werden',
      'Ein Teil ist schon vorgegeben — wähle den fehlenden Teil aus vier Optionen',
      'Normal: insgesamt 10 Fragen; mindestens 8 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Un nombre cible doit se décomposer en deux parties',
      'Une partie est donnée — choisissez la partie manquante parmi 4 options',
      'Normal : 10 questions au total ; au moins 8 bonnes réponses pour valider ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'Un número objetivo hay que descomponerlo en dos partes',
      'Una parte ya está dada: elige la otra entre las cuatro opciones',
      'Normal: 10 preguntas en total; con 8 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'numerical_estimation': {
    zh: [
      '给一个乘法、除法或百分数的算式',
      '不用算精确值 —— 从四个选项里挑出最接近的估算结果',
      '题数随难度（6 / 8 / 10 题），答对约七成算通关'
    ],
    en: [
      'A multiplication, division or percentage expression appears',
      'No need for the exact value — pick the closest estimate from four options',
      'The question count depends on difficulty (6 / 8 / 10); get about 70% right to clear it'
    ]
  ,
    de: [
      'Ein Ausdruck mit Mal, Geteilt oder Prozent wird gezeigt',
      'Der exakte Wert ist nicht nötig — wähle aus vier Optionen die nächstliegende Schätzung',
      'Die Fragenzahl hängt von der Schwierigkeit ab (6 / 8 / 10); etwa 70 % richtig, dann hast du es geschafft'
    ],
    fr: [
      'Une expression de multiplication, de division ou de pourcentage s\'affiche',
      'Pas besoin de la valeur exacte — choisissez l\'estimation la plus proche parmi 4 options',
      'Le nombre de questions dépend de la difficulté (6 / 8 / 10) ; environ 70 % de bonnes réponses pour valider'
    ],
    es: [
      'Aparece una multiplicación, una división o un porcentaje',
      'No hace falta el valor exacto: elige la estimación más cercana entre las cuatro opciones',
      'El número de preguntas depende de la dificultad (6 / 8 / 10); con unas siete de cada diez acertadas superas el nivel'
    ]},
  'percentage_peak': {
    zh: [
      '限时内连答百分比题：求百分之几、或者求占比（时限随难度变化）',
      '四选一作答',
      '答对 12 题算通关；时间归零还没达标就失败'
    ],
    en: [
      'Answer percentage questions nonstop before time runs out — find a percentage, or find the share (the time limit scales with difficulty)',
      'Four choices each time',
      'Get 12 right to clear it; when the clock runs out short of that, you fail'
    ]
  ,
    de: [
      'Beantworte im Zeitlimit fortlaufend Prozentaufgaben: einen Prozentsatz berechnen oder den Anteil ermitteln (das Zeitlimit variiert mit der Schwierigkeit)',
      'Jeweils eine von vier Antworten',
      '12 richtige Antworten, dann hast du es geschafft; läuft die Zeit ab, bevor du das Ziel erreichst, verlierst du'
    ],
    fr: [
      'Enchaînez les questions de pourcentage avant la fin du temps — trouvez un pourcentage, ou trouvez la part (la limite varie avec la difficulté)',
      '4 choix à chaque fois',
      'Obtenez 12 bonnes réponses pour valider ; si le temps s\'épuise avant, c\'est perdu'
    ],
    es: [
      'Responde porcentajes sin parar antes de que se acabe el tiempo: calcular un tanto por ciento o una proporción (el tiempo límite cambia con la dificultad)',
      'Cuatro opciones cada vez',
      'Acierta 12 para superar el nivel; si el tiempo llega a cero sin alcanzarlo, fallas'
    ]},
  'algebraic_inequality_solver': {
    zh: [
      '屏幕上一个一元一次不等式',
      '算出它的解集，从 4 个解集里点出正确的一个',
      '题数随难度变化（普通 10 题）；答对约七成算通关'
    ],
    en: [
      'A one-variable linear inequality appears',
      'Work out its solution set and pick the right one from four',
      'The number of questions scales with difficulty (10 on Normal); get about seven in ten right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm steht eine lineare Ungleichung',
      'Bestimme ihre Lösungsmenge und tippe die richtige der 4 Lösungsmengen an',
      'Die Fragenzahl variiert mit der Schwierigkeit (normal 10); etwa 70 % richtig, dann hast du es geschafft'
    ],
    fr: [
      'Une inéquation linéaire à une inconnue s\'affiche',
      'Calculez son ensemble de solutions et touchez le bon parmi 4',
      'Le nombre de questions varie avec la difficulté (10 en normal) ; environ 7 bonnes réponses sur 10 pour valider'
    ],
    es: [
      'En pantalla aparece una inecuación lineal de una incógnita',
      'Calcula su conjunto solución y toca el correcto entre los 4',
      'El número de preguntas cambia con la dificultad (10 en Normal); con unas siete de cada diez acertadas superas el nivel'
    ]},
  'base_shift': {
    zh: [
      'b 进制下把一个数「左移 k 位」，也就是末尾添上 k 个 0',
      '选出它对应的十进制值 —— 添 k 个 0 相当于乘以 b 的 k 次方',
      '普通档：四选一，10 题答对 7 题以上算通关；答错 3 次就失败；题数与通关线随难度变化'
    ],
    en: [
      'A number in base b is shifted left by k places — k zeros appended',
      'Pick its decimal value: appending k zeros multiplies it by b to the k-th power',
      'Normal: Four choices, ten questions; get at least 7 right to clear it, but three wrong answers and you fail; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Im System zur Basis b wird eine Zahl „um k Stellen nach links verschoben“, also werden am Ende k Nullen (0) angehängt',
      'Wähle ihren Dezimalwert — k angehängte Nullen (0) bedeuten Multiplikation mit b hoch k',
      'Normal: vier Antworten, 10 Fragen; mindestens 7 richtig, dann hast du es geschafft; aber 3 falsche Antworten und du verlierst; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Un nombre en base b est décalé de k positions vers la gauche — on ajoute k 0 à la fin',
      'Choisissez sa valeur décimale : ajouter k 0 revient à multiplier par b puissance k',
      'Normal : 4 choix, 10 questions ; au moins 7 bonnes réponses pour valider, mais 3 erreurs et c\'est perdu ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'Un número en base b se desplaza k posiciones a la izquierda, es decir, se le añaden k «0» al final',
      'Elige su valor en decimal: añadir k «0» equivale a multiplicar por b elevado a k',
      'Normal: cuatro opciones y 10 preguntas; con 7 o más aciertos superas el nivel, pero con 3 fallos pierdes. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'binary_matrix_rank': {
    zh: [
      '给一个 4×4 的 0/1 矩阵',
      '算它在模 2（GF(2)）下的秩，也就是高斯消元后非零行的个数',
      '普通档：模 2 下「同列相消」就是按位异或；四选一，8 题答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A 4×4 matrix of zeros and ones appears',
      'Find its rank over GF(2) — the number of non-zero rows after Gaussian elimination',
      'Normal: Over GF(2) elimination is just bitwise XOR; four choices, eight questions, get at least 6 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Eine 4×4-Matrix aus 0 und 1 wird gezeigt',
      'Bestimme ihren Rang über GF(2) (mod 2) — die Zahl der Nicht-Null-Zeilen nach dem Gauß-Verfahren',
      'Normal: Über GF(2) ist das Eliminieren entlang einer Spalte einfach bitweises XOR; vier Antworten, 8 Fragen, mindestens 6 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Une matrice 4×4 de 0/1 s\'affiche',
      'Trouvez son rang modulo 2 (GF(2)) — le nombre de lignes non nulles après élimination de Gauss',
      'Normal : modulo 2, l\'élimination n\'est qu\'un XOR bit à bit ; 4 choix, 8 questions, au moins 6 bonnes réponses pour valider ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'Aparece una matriz de 0 y 1 de 4×4',
      'Calcula su rango módulo 2 (GF(2)), es decir, el número de filas no nulas tras la eliminación gaussiana',
      'Normal: sobre GF(2) «cancelar en la misma columna» es simplemente un XOR bit a bit; cuatro opciones, 8 preguntas y con 6 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'binary_scale_balance': {
    zh: [
      '右盘只有 1、2、4、8、16、32、64 各一枚砝码',
      '每枚「放 = 1、不放 = 0」，把开关拨到加起来刚好等于物体重量',
      '连过本档关数（4 / 6 / 8 关）算通关；任何一关超重，天平立刻翻，直接失败'
    ],
    en: [
      'The right pan has one weight each of 1, 2, 4, 8, 16, 32 and 64',
      'Each is “in = 1, out = 0”; set the switches so the total matches the object exactly',
      'Clear the level quota in a row (4 / 6 / 8 rounds depending on difficulty); overload any one of them and the scale tips and you fail at once'
    ]
  ,
    de: [
      'Auf der rechten Schale liegt je ein Gewicht von 1, 2, 4, 8, 16, 32 und 64',
      'Jedes gilt als „drin = 1, draußen = 0“ — stelle die Schalter so, dass die Summe genau dem Objektgewicht entspricht',
      'Schaffst du die Runden dieser Stufe in Folge (4 / 6 / 8 Runden), hast du es geschafft; ist auch nur eine davon zu schwer, kippt die Waage sofort und du verlierst direkt'
    ],
    fr: [
      'Le plateau de droite ne contient qu\'un poids de chaque : 1, 2, 4, 8, 16, 32 et 64',
      'Chacun « posé = 1, absent = 0 » ; basculez les interrupteurs pour que le total corresponde exactement à l\'objet',
      'Validez le quota de niveaux d\'affilée (4 / 6 / 8 manches selon la difficulté) ; surchargez-en un seul et la balance bascule, c\'est perdu immédiatement'
    ],
    es: [
      'El plato derecho solo tiene una pesa de cada: 1, 2, 4, 8, 16, 32 y 64',
      'Cada una es «puesta = 1, fuera = 0»: mueve los interruptores para que la suma cuadre exactamente con el peso del objeto',
      'Encadena las rondas que pide tu dificultad (4 / 6 / 8) para superar el nivel; si el plato se pasa de peso en cualquiera, la balanza vuelca y fallas al instante'
    ]},
  'common_denominator': {
    zh: [
      '给两个分数',
      '选出它们的最小公分母（最小公倍数 = 两分母相乘 ÷ 最大公因数）',
      '普通档：四选一，选完会顺带显示通分结果；8 题答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Two fractions appear',
      'Pick their least common denominator — the lcm, which is the two denominators multiplied and divided by their gcd',
      'Normal: Four choices, and the converted fractions are shown afterwards; get at least 6 of 8 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Zwei Brüche werden gezeigt',
      'Wähle ihren kleinsten gemeinsamen Nenner — das kgV, also beide Nenner multipliziert und durch den ggT geteilt',
      'Normal: vier Antworten, danach werden die erweiterten Brüche gleich mit angezeigt; mindestens 6 von 8 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Deux fractions s\'affichent',
      'Choisissez leur plus petit dénominateur commun (le PPCM = le produit des deux dénominateurs ÷ leur PGCD)',
      'Normal : 4 choix, et les fractions converties s\'affichent ensuite ; au moins 6 bonnes réponses sur 8 pour valider ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'Aparecen dos fracciones',
      'Elige su mínimo común denominador (el mcm, que es el producto de los denominadores dividido entre su mcd)',
      'Normal: cuatro opciones y después se muestra la conversión a común denominador; con 6 o más aciertos de 8 superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'fraction_matcher': {
    zh: [
      '给出一个分数',
      '从四个分数里选出与它等值的那个（比如 1/2 与 2/4）',
      '普通档：一共 8 题，答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'One fraction is shown',
      'Pick the fraction among four that equals it, like 1/2 and 2/4',
      'Normal: Eight questions in all; get at least 6 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Ein Bruch wird vorgegeben',
      'Wähle unter vier Brüchen den gleichwertigen (z. B. 1/2 und 2/4)',
      'Normal: insgesamt 8 Fragen; mindestens 6 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Une fraction s\'affiche',
      'Parmi 4 fractions, choisissez celle qui lui est égale, comme 1/2 et 2/4',
      'Normal : 8 questions au total ; au moins 6 bonnes réponses pour valider ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'Se muestra una fracción',
      'Elige entre cuatro fracciones la que vale lo mismo (por ejemplo 1/2 y 2/4)',
      'Normal: 8 preguntas en total; con 6 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'fractional_pizza': {
    zh: [
      '题目给出一个分数',
      '按那个分数点亮同样多的披萨片，点「确认」判定',
      '题数按难度（简单 4 / 普通 6 / 困难 8），答对到通关线（3 / 5 / 7）算通关'
    ],
    en: [
      'A fraction is given',
      'Light up that many pizza slices and press confirm to check',
      'The number of rounds depends on difficulty (4 easy, 6 normal, 8 hard) — reach the pass line of 3, 5 or 7 to clear it'
    ]
  ,
    de: [
      'Eine Aufgabe gibt einen Bruch vor',
      'Zünde entsprechend viele Pizzastücke an und tippe zur Prüfung auf „Bestätigen“',
      'Die Rundenzahl hängt von der Schwierigkeit ab (leicht 4 / normal 6 / schwer 8); erreichst du die Bestehensgrenze (3 / 5 / 7), hast du es geschafft'
    ],
    fr: [
      'Une fraction est donnée',
      'Allumez autant de parts de pizza que cette fraction l\'indique, puis appuyez sur « confirmer » pour valider',
      'Le nombre de manches dépend de la difficulté (4 en facile / 6 en normal / 8 en difficile) — atteignez le seuil de réussite de 3, 5 ou 7 pour valider'
    ],
    es: [
      'El enunciado da una fracción',
      'Enciende tantas porciones de pizza como esa fracción y pulsa «confirmar» para comprobarlo',
      'El número de rondas depende de la dificultad (4 en Fácil, 6 en Normal, 8 en Difícil); alcanza la marca de 3 / 5 / 7 para superar el nivel'
    ]},
  'inequality_balance_ops': {
    zh: [
      '天平两边各是一个算式',
      '比较它们的大小，选出正确的 < 、= 或 >',
      '普通档：一共 8 题，答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Each side of the balance holds an expression',
      'Compare them and pick the correct <, = or >',
      'Normal: Eight questions in all; get at least 6 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Auf jeder Seite der Waage steht ein Ausdruck',
      'Vergleiche sie und wähle das richtige <, = oder >',
      'Normal: insgesamt 8 Fragen; mindestens 6 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Chaque plateau de la balance porte une expression',
      'Comparez-les et choisissez le bon signe <, = ou >',
      'Normal : 8 questions au total ; au moins 6 bonnes réponses pour valider ; le nombre de questions et le seuil de réussite varient avec la difficulté'
    ],
    es: [
      'Cada plato de la balanza lleva una expresión',
      'Compáralas y elige el < , = o > correcto',
      'Normal: 8 preguntas en total; con 6 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'matrix_multiplier': {
    zh: [
      '给两个 2×2 矩阵 A 和 B',
      '求乘积 C 的指定元素 —— A 的那一行和 B 的那一列会高亮出来',
      '限时内答对 8 题算通关（时限随难度变化）；时间归零就失败'
    ],
    en: [
      'Two 2×2 matrices A and B are shown',
      'Find one specified entry of the product C — the relevant row of A and column of B are highlighted',
      'Get 8 right before time runs out (the time limit scales with difficulty); when the clock hits zero you fail'
    ]
  ,
    de: [
      'Gegeben sind zwei 2×2-Matrizen A und B',
      'Berechne den angegebenen Eintrag des Produkts C — die passende Zeile von A und die passende Spalte von B werden hervorgehoben',
      'Beantwortest du im Zeitlimit 8 richtig, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit); läuft die Zeit ab, verlierst du'
    ],
    fr: [
      'Deux matrices 2×2 A et B sont affichées',
      'Trouvez un élément précis du produit C — la ligne de A et la colonne de B concernées sont mises en évidence',
      'Répondez juste à 8 questions avant la fin du temps (la limite de temps varie selon la difficulté) ; quand le chrono tombe à zéro, vous échouez'
    ],
    es: [
      'Se muestran dos matrices 2×2, A y B',
      'Halla un elemento concreto del producto C: se resaltan la fila de A y la columna de B que hacen falta',
      'Acierta 8 antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad); si el reloj llega a cero, fallas'
    ]},
  'matrix_multiplier_match': {
    zh: [
      '左边 3 个「A × B」算式，下边 3 个打乱顺序的乘积矩阵',
      '左边点一个、右边点一个，配对正确就锁定',
      '限时内完成 3 块题板（每块 3 对）算通关（时限随难度变化）'
    ],
    en: [
      'Three “A × B” expressions sit on the left, three shuffled product matrices below',
      'Tap one on each side — a correct pairing locks in',
      'Finish three boards of three pairs each before time runs out (the time limit scales with difficulty)'
    ]
  ,
    de: [
      'Links stehen 3 Ausdrücke „A × B“, darunter 3 Produktmatrizen in gemischter Reihenfolge',
      'Tippe links einen und unten einen an — passt das Paar, rastet es ein',
      'Schaffst du im Zeitlimit 3 Tafeln (je 3 Paare), hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit)'
    ],
    fr: [
      '3 expressions « A × B » à gauche, 3 matrices produits mélangées en dessous',
      'Touchez-en une à gauche et une à droite : une paire correcte se verrouille',
      'Terminez 3 tableaux de 3 paires chacun avant la fin du temps (la limite de temps varie selon la difficulté)'
    ],
    es: [
      'A la izquierda hay 3 expresiones «A × B» y abajo 3 matrices producto desordenadas',
      'Toca una a la izquierda y una a la derecha: la pareja correcta queda fijada',
      'Completa 3 tableros (3 parejas cada uno) antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad)'
    ]},
  'matrix_reasoning': {
    zh: [
      '一个 3×3 的数阵，其中一格被挖掉',
      '每一行的第三个数，都是由前两个按同一个规律算出来的',
      '找出这个规律，补上缺的那格；限时内答对 8 题算通关（时限随难度变化）'
    ],
    en: [
      'A 3×3 number grid with one cell removed',
      'In every row the third number comes from the first two by the same rule',
      'Find the rule and fill the gap; get 8 right before time runs out (the time limit scales with difficulty)'
    ]
  ,
    de: [
      'Ein 3×3-Zahlenraster, in dem ein Feld fehlt',
      'In jeder Zeile entsteht die dritte Zahl nach derselben Regel aus den ersten beiden',
      'Finde die Regel und fülle die Lücke; beantwortest du im Zeitlimit 8 richtig, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit)'
    ],
    fr: [
      'Une grille de nombres 3×3 dont une case a été retirée',
      'Dans chaque ligne, le troisième nombre s\'obtient à partir des deux premiers par une même règle',
      'Trouvez la règle et complétez la case manquante ; répondez juste à 8 questions avant la fin du temps (la limite de temps varie selon la difficulté)'
    ],
    es: [
      'Una matriz de números de 3×3 a la que le falta una casilla',
      'En cada fila el tercer número sale de los dos primeros con la misma regla',
      'Descubre la regla y rellena el hueco; acierta 8 antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad)'
    ]},
  'modular_clock_arithmetic': {
    zh: [
      '钟面指着某个点',
      '往前或往后拨若干小时，选出最后落在哪个钟点上（按模 12 算）',
      '答对足够多题即通关（题数与时限随难度变化）；时间归零就失败'
    ],
    en: [
      'A clock face points at some hour',
      'Wind it forward or back a given number of hours and pick where it lands, modulo 12',
      'Get enough right to clear it (question count and time limit scale with difficulty); when the clock hits zero you fail'
    ]
  ,
    de: [
      'Ein Zifferblatt zeigt auf eine bestimmte Stunde',
      'Stelle die Uhr um einige Stunden vor oder zurück und wähle, wo sie landet (modulo 12)',
      'Beantwortest du genug richtig, hast du es geschafft (Fragenzahl und Zeitlimit variieren mit der Schwierigkeit); läuft die Zeit ab, verlierst du'
    ],
    fr: [
      'Un cadran de montre indique une certaine heure',
      'Avancez ou reculez d\'un certain nombre d\'heures et choisissez sur quelle heure on retombe (calcul modulo 12)',
      'Répondez juste au nombre de questions requis pour valider (nombre de questions et limite de temps varient selon la difficulté) ; quand le chrono tombe à zéro, vous échouez'
    ],
    es: [
      'La esfera del reloj marca una hora',
      'Avánzala o atrásala un número de horas y elige en qué hora acaba (módulo 12)',
      'Superas el nivel con suficientes aciertos (el número de preguntas y el tiempo límite cambian con la dificultad); si el reloj llega a cero, fallas'
    ]},
  'modulo_path': {
    zh: [
      '5×5 的格子里藏着一条路，起点已经给出',
      '每次只能走到上下左右相邻、并且数值恰好 +1 的格子（满 8 就归 0）',
      '把整条路走出来；走满 6 格算通关，踩错 3 次就失败'
    ],
    en: [
      'A hidden path runs through a 5×5 grid, with its start given',
      'You may only step to an edge-neighbour whose value is exactly one higher, wrapping from 8 back to 0',
      'Walk the whole path — 6 cells clears it, three wrong steps and you fail'
    ]
  ,
    de: [
      'In einem 5×5-Raster verbirgt sich ein Weg, dessen Startfeld vorgegeben ist',
      'Du darfst nur auf ein waagerecht oder senkrecht benachbartes Feld, dessen Wert genau um 1 höher ist (nach 8 folgt wieder 0)',
      'Geh den ganzen Weg ab — 6 Felder und du hast es geschafft, 3 Fehltritte und du verlierst'
    ],
    fr: [
      'Un chemin est caché dans une grille 5×5, et son point de départ est donné',
      'Vous ne pouvez avancer que vers une case voisine par un côté dont la valeur vaut exactement +1 (après 8, on repart à 0)',
      'Parcourez tout le chemin : 6 cases parcourues valident le niveau, 3 faux pas et vous échouez'
    ],
    es: [
      'Un camino oculto cruza una cuadrícula de 5×5 y el punto de salida ya viene dado',
      'Solo puedes pasar a una casilla contigua cuyo valor sea exactamente 1 más (y del 8 se vuelve al 0)',
      'Recorre el camino entero: con 6 casillas superas el nivel, y con 3 pasos equivocados fallas'
    ]},
  'number_bonds_all': {
    zh: [
      '目标数是 n，棋盘上 1 到 n 每个数各出现两次',
      '每次点两块，只要两块之和 = n 就拆出一组，这两块随即作废',
      '把所有拆法找齐算通关；点错 3 次就失败'
    ],
    en: [
      'The target is n, and every number from 1 to n appears twice on the board',
      'Tap two tiles — if they add up to n they form a pair and both are removed',
      'Find every pairing to clear it; three wrong taps and you fail'
    ]
  ,
    de: [
      'Die Zielzahl ist n, und jede Zahl von 1 bis n steht zweimal auf dem Spielfeld',
      'Tippe jeweils zwei Kacheln an — ergeben sie zusammen n, bilden sie ein Paar und beide verschwinden',
      'Findest du alle Paare, hast du es geschafft; 3 Fehltipps und du verlierst'
    ],
    fr: [
      'La cible est n, et chaque nombre de 1 à n apparaît deux fois sur le plateau',
      'Touchez deux tuiles : si leur somme vaut n, elles forment une paire et disparaissent aussitôt',
      'Trouvez toutes les paires pour valider ; 3 erreurs de touche et vous échouez'
    ],
    es: [
      'El objetivo es n, y en el tablero cada número del 1 al n aparece dos veces',
      'Toca dos fichas a la vez: si suman n, forman pareja y ambas se retiran',
      'Encuentra todas las parejas para superar el nivel; con 3 toques equivocados fallas'
    ]},
  'pattern_sequence_draw': {
    zh: [
      '3×3 的格子按 1 到 9 编号',
      '从 1 出发，每次前进 k 格（数到 9 就回到 1），按这个规律依次点格子',
      '9 格全部按顺序点亮算通关；点错 3 次就失败'
    ],
    en: [
      'A 3×3 grid numbered 1 through 9',
      'Start at 1 and each time advance k cells, wrapping past 9 back to 1 — tap them in that order',
      'Light all 9 in sequence to clear it; three wrong taps and you fail'
    ]
  ,
    de: [
      'Ein 3×3-Raster ist von 1 bis 9 nummeriert',
      'Starte bei 1 und geh jeweils k Felder weiter (nach der 9 geht es bei 1 weiter); tippe die Felder in dieser Reihenfolge an',
      'Leuchten alle 9 Felder in der richtigen Reihenfolge, hast du es geschafft; 3 Fehltipps und du verlierst'
    ],
    fr: [
      'Une grille 3×3 numérotée de 1 à 9',
      'Partez de 1 et avancez chaque fois de k cases (après 9, on revient à 1) ; touchez les cases dans cet ordre',
      'Allumez les 9 cases dans l\'ordre pour valider ; 3 erreurs de touche et vous échouez'
    ],
    es: [
      'Una cuadrícula de 3×3 numerada del 1 al 9',
      'Empieza en el 1 y avanza k casillas cada vez (al pasar del 9 vuelves al 1): toca las casillas en ese orden',
      'Enciende las 9 en orden para superar el nivel; con 3 toques equivocados fallas'
    ]},
  'percentage_shopping': {
    zh: [
      '屏幕上一件商品的原价和折扣',
      '从 4 个选项里算出折后价',
      '普通档：一共 6 件商品，答对 5 件以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'An item’s original price and a discount appear',
      'Work out the sale price and pick it from four options',
      'Normal: Six items in all; get at least 5 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Auf dem Bildschirm stehen Originalpreis und Rabatt eines Artikels',
      'Berechne den reduzierten Preis und wähle ihn aus den 4 Antworten',
      'Normal: insgesamt 6 Artikel; mindestens 5 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'À l\'écran, le prix initial d\'un article et une remise',
      'Calculez le prix remisé et choisissez-le parmi 4 options',
      'Niveau normal : 6 articles en tout ; au moins 5 bons pour valider ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Aparecen el precio original de un artículo y un descuento',
      'Calcula el precio rebajado y elígelo entre las 4 opciones',
      'Normal: 6 artículos en total; con 5 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'prime_factor_trees': {
    zh: [
      '屏幕上一个合数，要把它一路拆成质因数',
      '每次都选能整除它的质数，拆到底',
      '普通档：5 棵质因数树里拆对 4 棵算通关；题数与通关线随难度变化'
    ],
    en: [
      'A composite number must be broken down into prime factors',
      'Each time pick a prime that divides it and keep going to the bottom',
      'Normal: Split 4 of the 5 factor trees correctly to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Auf dem Bildschirm steht eine zusammengesetzte Zahl, die du vollständig in Primfaktoren zerlegst',
      'Wähle jedes Mal eine Primzahl, die sie teilt, und zerlege bis ganz nach unten',
      'Normal: von 5 Faktorisierungsbäumen mindestens 4 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Un nombre composé s\'affiche, à décomposer jusqu\'aux facteurs premiers',
      'Choisissez chaque fois un nombre premier qui le divise et descendez jusqu\'au bout',
      'Niveau normal : décomposez correctement 4 des 5 arbres de facteurs pour valider ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Aparece un número compuesto que hay que descomponer hasta los factores primos',
      'En cada paso elige un primo que lo divida y sigue hasta el final',
      'Normal: descompón bien 4 de los 5 árboles de factores para superar el nivel; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'prime_gap_hunt': {
    zh: [
      '找出相邻两个素数之间的差',
      '比如 7 和 11 之间隔 4',
      '普通档：一共 10 题，答对 7 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Find the gap between two neighbouring primes',
      'For example 7 and 11 are 4 apart',
      'Normal: Ten questions in all; get at least 7 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Finde den Abstand zwischen zwei benachbarten Primzahlen',
      'Zwischen 7 und 11 liegen zum Beispiel 4',
      'Normal: insgesamt 10 Fragen; mindestens 7 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Trouvez l\'écart entre deux nombres premiers voisins',
      'Par exemple, entre 7 et 11 il y a 4',
      'Niveau normal : 10 questions en tout ; au moins 7 bonnes pour valider ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Halla la diferencia entre dos primos consecutivos',
      'Por ejemplo, entre 7 y 11 hay 4',
      'Normal: 10 preguntas en total; con 7 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'prime_hunter': {
    zh: [
      '一个 5×5 的数字阵',
      '把里面所有素数都点掉，注意别误点合数',
      '猎到 2 关即通关（关数随难度变化：2 / 3 / 4 关）'
    ],
    en: [
      'A 5×5 grid of numbers',
      'Tap away every prime in it, and take care not to hit a composite',
      'Clear 2 rounds to pass (the round count scales with difficulty: 2 / 3 / 4)'
    ]
  ,
    de: [
      'Ein 5×5-Zahlenraster',
      'Tippe alle Primzahlen darin weg — aber triff keine zusammengesetzte Zahl',
      'Schaffst du 2 Level, hast du es geschafft (die Levelzahl variiert mit der Schwierigkeit: 2 / 3 / 4)'
    ],
    fr: [
      'Une grille de nombres 5×5',
      'Éliminez tous les nombres premiers qu\'elle contient, en prenant garde de ne pas toucher les composés',
      '2 niveaux suffisent pour valider (le nombre de niveaux varie selon la difficulté : 2 / 3 / 4)'
    ],
    es: [
      'Una cuadrícula de 5×5 con números',
      'Toca todos los primos que haya, con cuidado de no tocar un compuesto',
      'Caza 2 rondas para pasar (el número de rondas cambia con la dificultad: 2 / 3 / 4)'
    ]},
  'pythagorean_triple_builder': {
    zh: [
      '要构造出一组勾股数（三条边满足 a² + b² = c²）',
      '按题目要求凑出三条边的长度',
      '关数按难度（简单 4 / 普通 6 / 困难 8），解出到通关线（3 / 5 / 7）算通关'
    ],
    en: [
      'Build a Pythagorean triple — three sides satisfying a² + b² = c²',
      'Assemble the side lengths the puzzle asks for',
      'Rounds depend on difficulty (4 easy, 6 normal, 8 hard); reach the pass line of 3, 5 or 7 to clear it'
    ]
  ,
    de: [
      'Baue ein pythagoreisches Tripel (drei Seiten mit a² + b² = c²)',
      'Stelle die drei Seitenlängen so zusammen, wie die Aufgabe es verlangt',
      'Die Levelzahl hängt von der Schwierigkeit ab (leicht 4 / normal 6 / schwer 8); erreichst du die Bestehensgrenze (3 / 5 / 7), hast du es geschafft'
    ],
    fr: [
      'Il faut construire un triplet pythagoricien (trois côtés vérifiant a² + b² = c²)',
      'Composez les longueurs des trois côtés demandés par l\'énigme',
      'Niveaux selon la difficulté (4 facile / 6 normal / 8 difficile) ; atteignez la ligne de passage (3 / 5 / 7) pour valider'
    ],
    es: [
      'Hay que construir una terna pitagórica (tres lados que cumplan a² + b² = c²)',
      'Junta las longitudes de los tres lados que pide el puzle',
      'Las rondas dependen de la dificultad (4 en Fácil, 6 en Normal, 8 en Difícil); llega a la marca de 3 / 5 / 7 para superar el nivel'
    ]},
  'radical_roots': {
    zh: [
      '把一个根式 √n 化成 a√b 的形式',
      '要把 n 里所有平方因子都提出来',
      '普通档：一共 8 题，答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Simplify a radical √n into the form a√b',
      'Pull every perfect-square factor out of n',
      'Normal: Eight questions in all; get at least 6 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Forme den Wurzelterm √n in die Form a√b um',
      'Zieh dabei alle Quadratfaktoren aus n heraus',
      'Normal: insgesamt 8 Fragen; mindestens 6 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Simplifiez un radical √n sous la forme a√b',
      'Il faut extraire de n tous ses facteurs carrés',
      'Niveau normal : 8 questions en tout ; au moins 6 bonnes pour valider ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Simplifica un radical √n a la forma a√b',
      'Hay que sacar de n todos los factores que sean cuadrados perfectos',
      'Normal: 8 preguntas en total; con 6 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'roman_arithmetic': {
    zh: [
      '屏幕上是罗马数字写的算式',
      '算出结果，或者选出正确的罗马数字答案',
      '普通档：一共 8 题，答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'An arithmetic problem written in Roman numerals',
      'Work out the result, or pick the correct Roman numeral answer',
      'Normal: Eight questions in all; get at least 6 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Auf dem Bildschirm steht eine Rechnung in römischen Ziffern',
      'Berechne das Ergebnis oder wähle die richtige römische Antwort',
      'Normal: insgesamt 8 Fragen; mindestens 6 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'À l\'écran, une opération écrite en chiffres romains',
      'Calculez le résultat, ou choisissez la bonne réponse en chiffres romains',
      'Niveau normal : 8 questions en tout ; au moins 6 bonnes pour valider ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'En pantalla hay una operación escrita en números romanos',
      'Calcula el resultado o elige la respuesta correcta en números romanos',
      'Normal: 8 preguntas en total; con 6 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'sequence_sleuth': {
    zh: [
      '屏幕上前五项排成一列',
      '找出它们背后的规律，推出第六项',
      '题数随难度变化（普通 8 题），答对约七成算通关'
    ],
    en: [
      'The first five terms of a sequence are laid out',
      'Spot the rule behind them and work out the sixth',
      'The number of questions scales with difficulty (8 on Normal); get about seven in ten right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm stehen die ersten fünf Glieder einer Folge',
      'Erkenne die Regel dahinter und bestimme das sechste Glied',
      'Die Fragenzahl variiert mit der Schwierigkeit (normal 8); etwa sieben von zehn richtig, dann hast du es geschafft'
    ],
    fr: [
      'Les cinq premiers termes d\'une suite sont alignés à l\'écran',
      'Repérez la règle qui les relie et déduisez le sixième terme',
      'Le nombre de questions varie selon la difficulté (8 en normal) ; environ sept bonnes réponses sur dix pour valider'
    ],
    es: [
      'Los primeros cinco términos de una sucesión aparecen en fila',
      'Descubre la regla que hay detrás y calcula el sexto',
      'El número de preguntas cambia con la dificultad (8 en Normal); con unas siete de cada diez acertadas superas el nivel'
    ]},
  'sequence_stack': {
    zh: [
      '屏幕给出已经堆好的数列',
      '从 4 个候选里选出下一项（规律是等差或等比）',
      '堆满 8 层算通关；错 3 次就失败'
    ],
    en: [
      'A sequence is shown already stacked up',
      'Pick the next term from four candidates — the rule is arithmetic or geometric',
      'Stack all 8 levels to clear it; three mistakes and you fail'
    ]
  ,
    de: [
      'Auf dem Bildschirm ist eine Folge schon zu einem Stapel aufgebaut',
      'Wähle aus 4 Kandidaten das nächste Glied (die Regel ist arithmetisch oder geometrisch)',
      'Sind alle 8 Ebenen gestapelt, hast du es geschafft; 3 Fehler und du verlierst'
    ],
    fr: [
      'Une suite déjà empilée est affichée à l\'écran',
      'Choisissez le terme suivant parmi 4 candidats (la règle est arithmétique ou géométrique)',
      'Empilez les 8 niveaux pour valider ; 3 erreurs et vous échouez'
    ],
    es: [
      'Se muestra una sucesión ya apilada',
      'Elige el siguiente término entre 4 candidatos (la regla es aritmética o geométrica)',
      'Completa las 8 capas para superar el nivel; con 3 fallos pierdes'
    ]},
  'set_theory_venn': {
    zh: [
      '给出集合 A、B 和一个数字',
      '判断这个数字落在哪个区域：只在 A、只在 B、都在、都不在',
      '普通档：一共 8 题，答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Two sets A and B are given along with a number',
      'Decide where it lands: only in A, only in B, in both, or in neither',
      'Normal: Eight questions in all; get at least 6 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Gegeben sind die Mengen A und B sowie eine Zahl',
      'Entscheide, in welchen Bereich sie fällt: nur in A, nur in B, in beiden oder in keiner',
      'Normal: insgesamt 8 Fragen; mindestens 6 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Deux ensembles A et B sont donnés, avec un nombre',
      'Déterminez où il tombe : seulement dans A, seulement dans B, dans les deux, ou dans aucun',
      'Niveau normal : 8 questions en tout ; au moins 6 bonnes pour valider ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Se dan dos conjuntos, A y B, y un número',
      'Decide en qué región cae: solo en A, solo en B, en los dos o en ninguno',
      'Normal: 8 preguntas en total; con 6 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'sum_pyramid': {
    zh: [
      '底层 4 个数已经给出',
      '自下而上把金字塔填满 —— 每个格子是它下面相邻两数之和',
      '6 格全部填对算通关；错 3 次就失败'
    ],
    en: [
      'The bottom row of four numbers is given',
      'Fill the pyramid upward — each cell is the sum of the two below it',
      'Fill all 6 cells correctly to clear it; three mistakes and you fail'
    ]
  ,
    de: [
      'Die unterste Reihe mit 4 Zahlen ist vorgegeben',
      'Fülle die Pyramide von unten nach oben — jedes Feld ist die Summe der beiden direkt darunter',
      'Sind alle 6 Felder richtig, hast du es geschafft; 3 Fehler und du verlierst'
    ],
    fr: [
      'La rangée du bas compte 4 nombres, déjà donnés',
      'Remplissez la pyramide de bas en haut — chaque case est la somme des deux cases juste en dessous',
      'Remplissez correctement les 6 cases pour valider ; 3 erreurs et vous échouez'
    ],
    es: [
      'La fila de abajo, con 4 números, ya viene dada',
      'Rellena la pirámide hacia arriba: cada casilla es la suma de las dos que tiene debajo',
      'Rellena bien las 6 casillas para superar el nivel; con 3 fallos pierdes'
    ]},
  'target_10': {
    zh: [
      '4×5 的数字格',
      '点两块相加正好是 10 的牌，把它们消掉',
      '限时内全部消完算通关（时限随难度变化）；时间到还剩牌就失败'
    ],
    en: [
      'A 4×5 grid of numbers',
      'Tap two tiles that add up to exactly 10 to clear them',
      'Clear them all before time runs out to win (the time limit scales with difficulty); if any are left when time runs out, you fail'
    ]
  ,
    de: [
      'Ein 4×5-Zahlenraster',
      'Tippe zwei Kacheln an, die zusammen genau 10 ergeben, und räume sie so ab',
      'Räumst du alle im Zeitlimit ab, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit); sind bei Zeitablauf noch Kacheln übrig, verlierst du'
    ],
    fr: [
      'Une grille de nombres 4×5',
      'Touchez deux tuiles dont la somme fait exactement 10 pour les éliminer',
      'Éliminez-les toutes avant la fin du temps pour valider (la limite de temps varie selon la difficulté) ; s\'il en reste à l\'expiration, vous échouez'
    ],
    es: [
      'Una cuadrícula de números de 4×5',
      'Toca dos fichas que sumen exactamente 10 para eliminarlas',
      'Elimínalas todas antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad); si queda alguna ficha al acabar, fallas'
    ]},
  'unit_converter_pro': {
    zh: [
      '给一个带单位的数值',
      '从 4 个选项里选出换算后的正确结果',
      '普通档：一共 10 题，答对 8 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A value arrives with its unit',
      'Pick the correctly converted result from four options',
      'Normal: Ten questions in all; get at least 8 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Ein Wert mit Einheit wird vorgegeben',
      'Wähle aus den 4 Antworten das korrekt umgerechnete Ergebnis',
      'Normal: insgesamt 10 Fragen; mindestens 8 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Une valeur arrive avec son unité',
      'Choisissez le résultat correct de la conversion parmi 4 options',
      'Niveau normal : 10 questions en tout ; au moins 8 bonnes pour valider ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Llega un valor con su unidad',
      'Elige el resultado correcto de la conversión entre las 4 opciones',
      'Normal: 10 preguntas en total; con 8 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'vector_dot_product': {
    zh: [
      '给出两个向量（2 维或 3 维）',
      '算出它们的点积',
      '普通档：从 4 个选项里选；一共 8 题，答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Two vectors are given, either 2D or 3D',
      'Compute their dot product',
      'Normal: Pick from four options; eight questions, at least 6 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Zwei Vektoren sind vorgegeben (2D oder 3D)',
      'Berechne ihr Skalarprodukt',
      'Normal: Auswahl aus 4 Antworten; insgesamt 8 Fragen, mindestens 6 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Deux vecteurs sont donnés, en 2D ou en 3D',
      'Calculez leur produit scalaire',
      'Niveau normal : choisissez parmi 4 options ; 8 questions en tout, au moins 6 bonnes pour valider ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Se dan dos vectores (de 2 o de 3 dimensiones)',
      'Calcula su producto escalar',
      'Normal: elige entre 4 opciones; 8 preguntas y con 6 o más aciertos superas el nivel. El número de preguntas y la marca cambian con la dificultad'
    ]},
  'vector_grid_alignment': {
    zh: [
      '网格上给出起点和目标格',
      '按方向键走「向量 (dx, dy)」那么多步，把点走进目标格里',
      '5 个向量全部对齐算通关；某一回合步数用尽还没对齐就失败'
    ],
    en: [
      'A start and a target cell are marked on a grid',
      'Step by the vector (dx, dy) to move the point into the target',
      'Align all 5 vectors to clear it; if a round runs out of steps before you do, you fail'
    ]
  ,
    de: [
      'Auf dem Spielfeld sind ein Start- und ein Zielfeld markiert',
      'Geh mit den Richtungstasten den Vektor (dx, dy) ab und bring den Punkt ins Zielfeld',
      'Sind alle 5 Vektoren ausgerichtet, hast du es geschafft; sind in einer Runde die Züge aufgebraucht, bevor du ausgerichtet hast, verlierst du'
    ],
    fr: [
      'Un point de départ et une case cible sont marqués sur une grille',
      'Avancez du vecteur (dx, dy), pas par pas, pour amener le point dans la case cible',
      'Alignez les 5 vecteurs pour valider ; si une manche s\'achève à court de pas sans alignement, vous échouez'
    ],
    es: [
      'En una cuadrícula se marcan una casilla de salida y otra de destino',
      'Avanza el vector (dx, dy) que toque, paso a paso, hasta meter el punto en la casilla de destino',
      'Alinea los 5 vectores para superar el nivel; si a una ronda se le acaban los pasos sin alinear, fallas'
    ]},
  'vektor_vector': {
    zh: [
      '给出两个平面向量',
      '算出 a ± b，从四个候选里选出正确的分量',
      '题数随难度变化（普通 8 题），拿到 600 分以上算通关'
    ],
    en: [
      'Two plane vectors are given',
      'Compute a ± b and pick the correct components from four candidates',
      'The number of questions scales with difficulty (8 on Normal); score above 600 to clear it'
    ]
  ,
    de: [
      'Zwei ebene Vektoren sind vorgegeben',
      'Berechne a ± b und wähle aus den vier Kandidaten die richtigen Komponenten',
      'Die Fragenzahl variiert mit der Schwierigkeit (normal 8); ab 600 Punkten hast du es geschafft'
    ],
    fr: [
      'Deux vecteurs du plan sont donnés',
      'Calculez a ± b et choisissez les bonnes composantes parmi quatre candidats',
      'Le nombre de questions varie selon la difficulté (8 en normal) ; obtenez plus de 600 points pour valider'
    ],
    es: [
      'Se dan dos vectores del plano',
      'Calcula a ± b y elige los componentes correctos entre los cuatro candidatos',
      'El número de preguntas cambia con la dificultad (8 en Normal); con más de 600 puntos superas el nivel'
    ]},
  'venn_numbers': {
    zh: [
      '两个集合：A 是 3 的倍数，B 是偶数',
      '把每个数字点进它该在的区域',
      '6 个数字全部归位、且答错不超过 3 次算通关'
    ],
    en: [
      'Two sets: A holds multiples of 3, B holds even numbers',
      'Drag each number into the region it belongs to',
      'Place all 6 correctly with no more than 3 mistakes to clear it'
    ]
  ,
    de: [
      'Zwei Mengen: A sind die Vielfachen von 3, B sind die geraden Zahlen',
      'Tippe jede Zahl in den Bereich, in den sie gehört',
      'Sind alle 6 Zahlen an ihrem Platz und hast du höchstens 3 Fehler, hast du es geschafft'
    ],
    fr: [
      'Deux ensembles : A contient les multiples de 3, B les nombres pairs',
      'Placez chaque nombre dans la région qui lui correspond',
      'Remettez les 6 nombres à leur place, avec au plus 3 erreurs, pour valider'
    ],
    es: [
      'Dos conjuntos: A son los múltiplos de 3 y B los números pares',
      'Coloca cada número en la región que le toca',
      'Con los 6 números en su sitio y como máximo 3 fallos superas el nivel'
    ]},
  'associative_pairs': {
    zh: [
      '屏幕给出一个词',
      '从四个词里挑出跟它成对的那个（联想关系，比如「笔」对「纸」）',
      '题数随难度变化（普通 8 题），拿到 600 分以上算通关'
    ],
    en: [
      'One word appears on screen',
      'Pick the word among four that pairs with it — an associative link, like pen with paper',
      'The number of questions scales with difficulty (8 on Normal); score above 600 to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm steht ein Wort',
      'Wähle aus vier Wörtern das passende Gegenstück (eine Assoziation, zum Beispiel „Stift“ zu „Papier“)',
      'Die Fragenzahl variiert mit der Schwierigkeit (normal 8); ab 600 Punkten hast du es geschafft'
    ],
    fr: [
      'Un mot apparaît à l\'écran',
      'Parmi quatre mots, choisissez celui qui va avec — un lien associatif, comme « stylo » avec « papier »',
      'Le nombre de questions varie selon la difficulté (8 en normal) ; obtenez plus de 600 points pour valider'
    ],
    es: [
      'En pantalla aparece una palabra',
      'Elige entre cuatro la que forma pareja con ella (una relación asociativa, como «lápiz» con «papel»)',
      'El número de preguntas cambia con la dificultad (8 en Normal); con más de 600 puntos superas el nivel'
    ]},
  'attentional_blink': {
    zh: [
      '一串字符一个接一个快速闪过',
      '其中有一个是数字，你要找出它是几',
      '普通档：5 轮里答对 4 轮以上算通关，每一轮间隔会再快 40ms；题数与通关线随难度变化'
    ],
    en: [
      'A stream of characters flashes past one at a time',
      'Exactly one of them is a digit — work out which',
      'Normal: Get at least 4 of 5 rounds right to clear it, with each round arriving 40 ms faster; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Eine Zeichenkette blitzt Zeichen für Zeichen schnell vorbei',
      'Genau eines davon ist eine Ziffer — finde heraus, welche',
      'Normal: mindestens 4 von 5 Runden richtig, dann hast du es geschafft, wobei jede Runde 40 ms schneller kommt; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Une suite de caractères défile rapidement, un par un',
      'Un seul d\'entre eux est un chiffre — trouvez lequel',
      'Niveau normal : au moins 4 manches bonnes sur 5 pour valider, chaque manche arrivant 40 ms plus vite ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Una ristra de caracteres pasa a toda velocidad uno tras otro',
      'Solo uno de ellos es un dígito: averigua cuál',
      'Normal: acierta 4 o más de 5 rondas para superar el nivel, y cada ronda llega 40 ms más rápido; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'card_counting_memory': {
    zh: [
      '8 张牌会快速闪过一遍，其中有一张出现了两次',
      '闪完之后点出那张重复的牌',
      '普通档：8 轮里答对 6 轮以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Eight cards flash past quickly, and one of them appears twice',
      'Afterwards, tap the card that repeated',
      'Normal: Get at least 6 of 8 rounds right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      '8 Karten blitzen einmal schnell vorbei, eine davon erscheint zweimal',
      'Tippe nach dem Vorbeiblitzen die Karte an, die sich wiederholt hat',
      'Normal: mindestens 6 von 8 Runden richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      '8 cartes défilent rapidement, et l\'une d\'elles apparaît deux fois',
      'Une fois le défilé fini, touchez la carte qui s\'est répétée',
      'Niveau normal : au moins 6 manches bonnes sur 8 pour valider ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      '8 cartas pasan rápido de una vez y una de ellas aparece dos veces',
      'Cuando terminen, toca la carta que se repitió',
      'Normal: acierta 6 o más de 8 rondas para superar el nivel; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'change_blindness': {
    zh: [
      '九宫格先闪 1.3 秒让你记住',
      '画面翻动后第二次呈现时，会悄悄换掉其中一格',
      '普通档：指出是哪一格被换了；6 轮答对 4 轮以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A 3×3 grid flashes for 1.3 seconds to memorise',
      'After the screen flips, one cell comes back changed',
      'Normal: Point out which cell — get at least 4 of 6 rounds right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Ein 3×3-Raster blitzt 1.3 Sekunden lang auf, damit du es dir merkst',
      'Nach dem Umschlagen des Bildes kommt beim zweiten Anzeigen ein Feld heimlich verändert zurück',
      'Normal: Zeig, welches Feld getauscht wurde; mindestens 4 von 6 Runden richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Une grille 3×3 clignote 1.3 seconde pour que vous la mémorisiez',
      'Après le retournement de l\'écran, une case est discrètement remplacée au second affichage',
      'Niveau normal : désignez la case qui a changé ; au moins 4 manches bonnes sur 6 pour valider ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Una cuadrícula de 3×3 parpadea 1,3 segundos para que la memorices',
      'Cuando la pantalla se da la vuelta y vuelve a mostrarse, una casilla ha cambiado sin avisar',
      'Normal: señala qué casilla cambió; acierta 4 o más de 6 rondas para superar el nivel; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'conjunction_search': {
    zh: [
      '要在一个颜色与形状都混杂的场里找出目标',
      '颜色和形状两个特征都要对上，不能只看其中一个',
      '连过本档关数（4 / 6 / 8 关）算通关；点错 3 次就判负'
    ],
    en: [
      'Find the target in a field where both colour and shape vary',
      'Both features must match — watching only one will mislead you',
      'Clear the level quota in a row (4 / 6 / 8 rounds depending on difficulty); three wrong taps and you lose'
    ]
  ,
    de: [
      'Finde das Ziel in einem Feld, in dem Farbe und Form durcheinandergehen',
      'Beide Merkmale müssen passen — nur auf eines zu achten führt in die Irre',
      'Schaffst du die Level dieser Stufe am Stück (4 / 6 / 8 Level), hast du es geschafft; 3 Fehltipps und du verlierst'
    ],
    fr: [
      'Il faut trouver la cible dans un champ où la couleur et la forme varient',
      'Les deux traits doivent correspondre — n\'en surveiller qu\'un seul vous trompera',
      'Enchaînez le quota de niveaux de ce palier (4 / 6 / 8 selon la difficulté) pour valider ; 3 erreurs de touche et vous perdez'
    ],
    es: [
      'Hay que encontrar el objetivo en un campo donde se mezclan colores y formas',
      'Tienen que coincidir las dos cosas, color y forma: fijarte solo en una te engaña',
      'Encadena las rondas que pide tu dificultad (4 / 6 / 8) para superar el nivel; con 3 toques equivocados pierdes'
    ]},
  'corsi_blocks': {
    zh: [
      '方块会依次亮起',
      '按同样的顺序点回来（正着点，不用倒过来）',
      '答对长度为 6 的一轮算通关；2 条命用完就判负'
    ],
    en: [
      'Blocks light up one after another',
      'Tap them back in the same order — forwards, no reversing',
      'Correctly repeat a run of 6 to clear it; lose both lives and you fail'
    ]
  ,
    de: [
      'Blöcke leuchten nacheinander auf',
      'Tippe sie in derselben Reihenfolge zurück (vorwärts, nicht rückwärts)',
      'Wiederholst du eine Runde der Länge 6 richtig, hast du es geschafft; sind die 2 Leben weg, verlierst du'
    ],
    fr: [
      'Des blocs s\'allument l\'un après l\'autre',
      'Retouchez-les dans le même ordre — dans le sens direct, sans inverser',
      'Réussissez une manche de longueur 6 pour valider ; perdez vos 2 vies et vous échouez'
    ],
    es: [
      'Los bloques se van encendiendo uno tras otro',
      'Tócalos de vuelta en el mismo orden (de principio a fin, sin invertirlo)',
      'Acierta una ronda de longitud 6 para superar el nivel; si gastas las 2 vidas, pierdes'
    ]},
  'counting_span': {
    zh: [
      '边数边记：每张卡上有若干黄点，先数出来',
      '全部数完之后，再按顺序回忆每张卡的数目',
      '普通档：全对且张数到 5 算通关；2 条命用完就判负；题数与通关线随难度变化'
    ],
    en: [
      'Count and remember at once: each card holds some yellow dots — count them first',
      'When all the cards are done, recall each count in order',
      'Normal: Get everything right up to 5 cards to clear it; lose both lives and you fail; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Zählen und merken zugleich: Auf jeder Karte stehen einige gelbe Punkte — zähl sie zuerst',
      'Wenn alle Karten durch sind, erinnere die Anzahl jeder Karte der Reihe nach',
      'Normal: alles richtig bis 5 Karten, dann hast du es geschafft; sind die 2 Leben weg, verlierst du; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Comptez et mémorisez en même temps : chaque carte porte des points jaunes, comptez-les d\'abord',
      'Une fois toutes les cartes passées, rappelez dans l\'ordre le nombre de chacune',
      'Niveau normal : tout bon jusqu\'à 5 cartes pour valider ; perdez vos 2 vies et vous échouez ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Cuenta y recuerda a la vez: cada tarjeta tiene varios puntos amarillos, primero cuéntalos',
      'Cuando terminen todas, recuerda en orden la cantidad de cada tarjeta',
      'Normal: con todo acertado y hasta 5 tarjetas superas el nivel; si gastas las 2 vidas, pierdes; el número de preguntas y la marca cambian con la dificultad'
    ]},
  'd2_attention': {
    zh: [
      '划消测验：在一屏字符里点出所有「带正好两个小撇的 d」',
      '撇数不对或者字母不对都不能点',
      '限时内找齐 6 个目标算通关（时限随难度变化）；时间到就判负'
    ],
    en: [
      'A cancellation test: tap every “d” carrying exactly two small marks',
      'Leave alone any letter with the wrong number of marks or the wrong letter',
      'Find all 6 targets before time runs out (the time limit scales with difficulty); when time runs out, you fail'
    ]
  ,
    de: [
      'Ein Durchstreichtest: Tippe in einem Bildschirm voller Zeichen alle „d“ an, die genau zwei kleine Striche tragen',
      'Buchstaben mit falscher Strichzahl oder ein anderer Buchstabe dürfen nicht angetippt werden',
      'Findest du alle 6 Ziele im Zeitlimit, hast du es geschafft (das Zeitlimit variiert mit der Schwierigkeit); läuft die Zeit ab, verlierst du'
    ],
    fr: [
      'Test de barrage : dans un écran de caractères, touchez tous les « d » portant exactement deux petits traits',
      'Ne touchez ni un caractère au mauvais nombre de traits, ni une autre lettre',
      'Trouvez les 6 cibles avant la fin du temps pour valider (la limite de temps varie selon la difficulté) ; à l\'expiration, vous perdez'
    ],
    es: [
      'Prueba de cancelación: toca todas las «d» que lleven exactamente dos marquitas',
      'No toques las que tengan otro número de marcas ni las que sean otra letra',
      'Encuentra los 6 objetivos antes de que se acabe el tiempo para superar el nivel (el tiempo límite cambia con la dificultad); si se acaba, pierdes'
    ]},
  'delayed_match_sample': {
    zh: [
      '先看一眼样例图形',
      '隔一小会儿之后，从 4 个图形里挑出刚才那个',
      '普通档：8 题答对 6 题以上算通关；错满 3 题就判负；题数与通关线随难度变化'
    ],
    en: [
      'Study a sample shape for a moment',
      'After a short delay, pick that same shape out of four',
      'Normal: Get at least 6 of 8 right to clear it; three wrong answers and you fail; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Schau dir kurz eine Beispiel-Figur an',
      'Wähle nach einer kleinen Pause genau diese Figur aus 4 Figuren',
      'Normal: mindestens 6 von 8 richtig, dann hast du es geschafft; 3 falsche Antworten und du verlierst; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Observez un instant la forme échantillon',
      'Après un court délai, retrouvez cette même forme parmi 4',
      'Niveau normal : au moins 6 bonnes sur 8 pour valider ; 3 erreurs et vous perdez ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Mira un momento la figura de ejemplo',
      'Tras una breve pausa, elige entre 4 figuras la que acabas de ver',
      'En Normal: superas el nivel si aciertas al menos 6 de 8 preguntas; si fallas 3, pierdes; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'divided_attention': {
    zh: [
      '左右两路符号会同时跳变',
      '哪一边出现了 🎯 就点哪一边',
      '命中 7 次以上、且误报不超过 2 次算通关（拍数随难度变化）'
    ],
    en: [
      'Two streams of symbols change at once, left and right',
      'Whichever side shows a 🎯 is the side to tap',
      'Clear it with at least 7 hits and no more than 2 false alarms (the number of beats scales with difficulty)'
    ]
  ,
    de: [
      'Links und rechts springen zwei Symbolströme gleichzeitig um',
      'Auf welcher Seite 🎯 erscheint, auf die tippst du',
      'Mindestens 7 Treffer und höchstens 2 Fehlalarme, dann hast du es geschafft (die Takte variieren mit der Schwierigkeit)'
    ],
    fr: [
      'Deux flux de symboles changent en même temps, à gauche et à droite',
      'Le côté où apparaît 🎯 est celui qu\'il faut toucher',
      'Validez avec au moins 7 touches réussies et au plus 2 fausses alertes (le nombre de battements varie selon la difficulté)'
    ],
    es: [
      'Los símbolos de las dos bandas, izquierda y derecha, cambian a la vez',
      'Toca el lado en el que aparezca 🎯',
      'Superas el nivel con al menos 7 aciertos y no más de 2 falsas alarmas (el número de pulsos cambia con la dificultad)'
    ]},
  'dnms': {
    zh: [
      '先记住一组样例图形',
      '然后从选项里挑出那个「你刚才没见过」的',
      '普通档：6 轮答对 5 轮以上算通关；样例数会一轮比一轮多；题数与通关线随难度变化'
    ],
    en: [
      'Memorise a set of sample shapes',
      'Then pick the one among the options that you have not just seen',
      'Normal: Get at least 5 of 6 rounds right to clear it, with more samples each round; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Merke dir zuerst eine Reihe Beispiel-Figuren',
      'Wähle dann aus den Antworten die Figur, die du gerade nicht gesehen hast',
      'Normal: mindestens 5 von 6 Runden richtig, dann hast du es geschafft; die Zahl der Beispiele wächst von Runde zu Runde; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Mémorisez d\'abord un ensemble de formes échantillons',
      'Puis, parmi les options, choisissez celle que vous n\'avez pas vue à l\'instant',
      'Niveau normal : au moins 5 manches bonnes sur 6 pour valider, avec plus d\'échantillons à chaque manche ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Memoriza primero un conjunto de figuras de ejemplo',
      'Después, entre las opciones, elige la que «no hayas visto antes»',
      'En Normal: superas el nivel si aciertas al menos 5 de 6 rondas; cada ronda añade más figuras de ejemplo; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'double_n_back': {
    zh: [
      '位置和字母两条通道同时跟进',
      '每一条都要和 N 步之前的那个比，看是否相同',
      'N = 2，20 个判断里答对 15 个以上算通关'
    ],
    en: [
      'Two channels run at once — one for positions, one for letters',
      'Each must be compared with what it was N steps back',
      'With N = 2, get at least 15 of 20 judgments right to clear it'
    ]
  ,
    de: [
      'Zwei Kanäle laufen gleichzeitig mit — einer für Positionen, einer für Buchstaben',
      'Jeder wird mit dem verglichen, was N Schritte zuvor dran war',
      'Bei N = 2: mindestens 15 von 20 Urteilen richtig, dann hast du es geschafft'
    ],
    fr: [
      'Deux canaux avancent en même temps : les positions et les lettres',
      'Chacun doit être comparé à ce qu\'il était N pas plus tôt, pour voir s\'il est identique',
      'Avec N = 2, au moins 15 bons jugements sur 20 pour valider'
    ],
    es: [
      'Sigue a la vez dos canales: la posición y la letra',
      'En cada canal, compáralo con el de N pasos atrás para ver si coincide',
      'Con N = 2, superas el nivel si aciertas al menos 15 de 20 juicios'
    ]},
  'dual_coding': {
    zh: [
      '词和图片会一起呈现，你要两条通道都记住',
      '然后按词找出它对应的那张图',
      '一共 6 题，答对 5 题以上算通关'
    ],
    en: [
      'Words come paired with pictures — remember both channels at once',
      'Afterwards you are given a word and must find its picture',
      'Six questions in all; get at least 5 right to clear it'
    ]
  ,
    de: [
      'Wörter erscheinen zusammen mit Bildern — merke dir beide Kanäle',
      'Danach bekommst du ein Wort und suchst das passende Bild',
      'Insgesamt 6 Fragen; mindestens 5 richtig, dann hast du es geschafft'
    ],
    fr: [
      'Des mots sont présentés avec des images — mémorisez les deux canaux à la fois',
      'Ensuite, pour un mot donné, retrouvez son image',
      '6 questions en tout ; au moins 5 bonnes pour valider'
    ],
    es: [
      'Verás a la vez una palabra y una imagen; memoriza los dos canales',
      'Después, para cada palabra, encuentra la imagen que le corresponde',
      'Hay 6 preguntas en total; superas el nivel si aciertas al menos 5'
    ]},
  'dual_task_memory': {
    zh: [
      '先记住 4 位数字',
      '中途会插入一段心算，你要边算边守住那 4 位',
      '普通档：最后回忆数字；3 轮共 12 位，答对 9 位以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Memorise four digits first',
      'Then mental arithmetic interrupts — must hold those digits while you calculate',
      'Normal: Finally recall them; across 3 rounds (12 digits), get at least 9 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Merke dir zuerst 4 Ziffern',
      'Dann schiebt sich eine Kopfrechenaufgabe dazwischen — halte die 4 Ziffern fest, während du rechnest',
      'Normal: am Ende die Ziffern erinnern; 3 Runden mit insgesamt 12 Ziffern, mindestens 9 richtig, dann hast du es geschafft; Fragenzahl und Bestehensgrenze variieren mit der Schwierigkeit'
    ],
    fr: [
      'Mémorisez d\'abord 4 chiffres',
      'Un calcul mental s\'intercale : gardez ces 4 chiffres en tête tout en calculant',
      'Niveau normal : rappelez-les à la fin ; 3 manches, 12 chiffres en tout, au moins 9 bons pour valider ; nombre de questions et seuil varient selon la difficulté'
    ],
    es: [
      'Memoriza primero 4 dígitos',
      'En medio aparecerá un cálculo mental; hazlo sin perder de vista esos 4 dígitos',
      'En Normal: al final recuerdas los dígitos; son 12 dígitos en 3 rondas y superas el nivel si aciertas al menos 9; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'event_timeline_memory': {
    zh: [
      '几个事件会按顺序逐个登场',
      '之后它们被打乱，你要照原来的顺序点回来',
      '轮数随难度变化（普通 3 轮）；答对 2 轮以上算通关 —— 一轮里 4 个事件全对才算这轮对'
    ],
    en: [
      'Several events appear in order, one after another',
      'Then they are shuffled and you must tap them back in the original order',
      'The number of rounds scales with difficulty (3 on Normal); get 2+ rounds right — a round only counts if all 4 events are in order'
    ]
  ,
    de: [
      'Mehrere Ereignisse treten nacheinander in einer Reihenfolge auf',
      'Danach werden sie gemischt, und du tippst sie in der ursprünglichen Reihenfolge zurück',
      'Die Rundenzahl variiert mit der Schwierigkeit (normal 3); mindestens 2 Runden richtig, dann hast du es geschafft — eine Runde zählt nur, wenn alle 4 Ereignisse in der richtigen Reihenfolge sind'
    ],
    fr: [
      'Plusieurs événements apparaissent l\'un après l\'autre, dans l\'ordre',
      'Ensuite ils sont mélangés et vous devez les retoucher dans l\'ordre d\'origine',
      'Le nombre de manches varie selon la difficulté (3 en normal) ; 2 manches bonnes ou plus pour valider — une manche ne compte que si les 4 événements sont dans l\'ordre'
    ],
    es: [
      'Varios acontecimientos aparecen uno a uno en orden',
      'Después se desordenan; tócalos en el orden original',
      'El número de rondas cambia con la dificultad (3 en Normal); superas el nivel si aciertas al menos 2 rondas. Una ronda solo cuenta si aciertas los 4 acontecimientos'
    ]},
  'face_name_association': {
    zh: [
      '先记住 6 张脸各自的名字',
      '之后会逐一给出脸，让你配上正确的名字',
      '6 题答对 5 题以上算通关'
    ],
    en: [
      'First memorise the names attached to six faces',
      'Then each face appears and you must pair it with the right name',
      'Get at least 5 of 6 right to clear it'
    ]
  ,
    de: [
      'Merke dir zuerst die Namen zu 6 Gesichtern',
      'Danach erscheint jedes Gesicht einzeln und du ordnest ihm den richtigen Namen zu',
      'Mindestens 5 von 6 richtig, dann hast du es geschafft'
    ],
    fr: [
      'Mémorisez d\'abord le nom de chacun des 6 visages',
      'Ensuite chaque visage apparaît et vous devez lui associer le bon nom',
      'Au moins 5 bonnes réponses sur 6 pour valider'
    ],
    es: [
      'Memoriza el nombre de cada una de las 6 caras',
      'Después verás las caras una a una y tendrás que asignarles el nombre correcto',
      'Superas el nivel si aciertas al menos 5 de 6 preguntas'
    ]},
  'face_trait_association': {
    zh: [
      '先记住 6 张脸各自的「特质」（比如职业或爱好的标签）',
      '之后凭脸回想它对应的是哪一个',
      '6 题答对 5 题以上算通关'
    ],
    en: [
      'First memorise the trait attached to each of six faces — a job or hobby label, say',
      'Then look at a face and recall which trait belongs to it',
      'Get at least 5 of 6 right to clear it'
    ]
  ,
    de: [
      'Merke dir zuerst die „Eigenschaft“ jedes der 6 Gesichter (zum Beispiel ein Berufs- oder Hobby-Etikett)',
      'Erinnere dich danach anhand des Gesichts, welche davon dazugehört',
      'Mindestens 5 von 6 richtig – dann ist das Level geschafft'
    ],
    fr: [
      'Retenez d\'abord le « trait » propre à chacun de ces 6 visages (par exemple une étiquette de métier ou de loisir)',
      'Ensuite, devant un visage, rappelez-vous à quel trait il correspond',
      'Au moins 5 bonnes réponses sur 6 pour valider le niveau'
    ],
    es: [
      'Memoriza el «rasgo» de cada una de las 6 caras (por ejemplo, una etiqueta de profesión o afición)',
      'Después, al ver cada cara, recuerda cuál le corresponde',
      'Superas el nivel si aciertas al menos 5 de 6 preguntas'
    ]},
  'feature_matrix_recall': {
    zh: [
      '4×4 的格子里会亮起 3 个红格和 3 个蓝格',
      '遮蔽之后，只点出被指定的那一种颜色',
      '选中的 3 格全对算通关'
    ],
    en: [
      'Three red and three blue cells light up on a 4×4 grid',
      'Once they are hidden, tap only the colour you were asked for',
      'All three of your picks must be right to clear it'
    ]
  ,
    de: [
      'In einem 4×4-Raster leuchten 3 rote und 3 blaue Kacheln auf',
      'Nachdem sie verdeckt sind, tippst du nur die Farbe an, die dir genannt wurde',
      'Alle 3 gewählten Kacheln müssen stimmen – dann ist das Level geschafft'
    ],
    fr: [
      'Sur une grille 4×4, 3 cases rouges et 3 cases bleues s\'allument',
      'Une fois la grille masquée, ne touchez que la couleur demandée',
      'Vos 3 cases choisies doivent être toutes justes pour valider le niveau'
    ],
    es: [
      'En una cuadrícula de 4×4 se iluminan 3 casillas rojas y 3 azules',
      'Cuando se oculten, toca solo las casillas del color que se te indique',
      'Superas el nivel si aciertas las 3 casillas que toques'
    ]},
  'flanker_test': {
    zh: [
      '一排箭头出现，只中间那个才是目标',
      '两侧的箭头可能跟它同向也可能反向 —— 要忽略它们',
      '普通档：12 题答对 11 题以上、且平均反应低于 900ms 算通关；题数与通关线随难度变化'
    ],
    en: [
      'A row of arrows appears; only the middle one is your target',
      'The flanking arrows may agree with it or point the other way — ignore them',
      'Normal: Clear it with at least 11 of 12 right and an average reaction under 900 ms; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Eine Reihe Pfeile erscheint – nur der mittlere ist dein Ziel',
      'Die Pfeile an den Seiten können mit ihm übereinstimmen oder in die andere Richtung zeigen – ignoriere sie',
      'Normal: mindestens 11 von 12 richtig und eine durchschnittliche Reaktionszeit unter 900 ms – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Une rangée de flèches apparaît ; seule celle du milieu est la cible',
      'Les flèches latérales peuvent aller dans le même sens ou dans le sens opposé — ignorez-les',
      'Normal : au moins 11 bonnes réponses sur 12 et un temps de réaction moyen sous 900 ms pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Aparece una fila de flechas; solo la del centro es el objetivo',
      'Las flechas de los lados pueden apuntar en el mismo sentido o en el contrario: ignóralas',
      'En Normal: superas el nivel si aciertas al menos 11 de 12 preguntas y tu tiempo de reacción medio es inferior a 900 ms; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'frequency_tap': {
    zh: [
      '跟着 100 BPM 的节拍点圆盘',
      '要尽量踩在拍点上，系统会记录你每次的误差',
      '普通档：20 拍命中 16 拍以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Tap the disc in time with a 100 BPM beat',
      'Aim for the beat itself — your timing error is recorded on every tap',
      'Normal: Clear it with at least 16 hits out of 20 beats; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Tippe die Scheibe im Takt von 100 BPM an',
      'Triff möglichst genau den Schlag – dein Timing-Fehler wird bei jedem Tippen festgehalten',
      'Normal: mindestens 16 von 20 Schlägen getroffen – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Touchez le disque en rythme sur un tempo de 100 BPM',
      'Visez le battement lui-même — l\'écart de votre frappe est enregistré à chaque fois',
      'Normal : au moins 16 frappes justes sur 20 temps pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Toca el disco al ritmo de 100 BPM',
      'Intenta caer justo en cada pulso; el sistema registra el error de cada toque',
      'En Normal: superas el nivel si aciertas al menos 16 de 20 pulsos; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'ghost_tap': {
    zh: [
      '4×4 的格子里会有幽灵一闪即逝',
      '趁它还在的时候点中它；越往后它闪得越快',
      '幽灵总数随难度（11 / 15 / 20 只），抓到约八成算通关'
    ],
    en: [
      'A ghost flashes briefly somewhere on a 4×4 grid',
      'Tap it while it is still there — and it gets faster as you go',
      'The ghost count depends on difficulty (11 / 15 / 20); catch about 80% to clear it'
    ]
  ,
    de: [
      'In einem 4×4-Raster blitzt ein Geist kurz auf und ist gleich wieder weg',
      'Tippe ihn an, solange er noch da ist – und er wird immer schneller',
      'Die Gesamtzahl der Geister hängt vom Schwierigkeitsgrad ab (11 / 15 / 20); etwa acht von zehn gefangen – dann ist das Level geschafft'
    ],
    fr: [
      'Un fantôme apparaît un instant quelque part sur une grille 4×4',
      'Touchez-le pendant qu\'il est encore là — et il devient de plus en plus rapide',
      'Le nombre de fantômes dépend de la difficulté (11 / 15 / 20) ; environ 80 % attrapés pour valider le niveau'
    ],
    es: [
      'En una cuadrícula de 4×4 aparece un fantasma que se desvanece al instante',
      'Tócalo mientras siga visible; cuanto más avanzas, más rápido parpadea',
      'El total de fantasmas cambia con la dificultad (11 / 15 / 20); superas el nivel si atrapas alrededor del 80 %'
    ]},
  'grocery_list': {
    zh: [
      '先记住一份购物清单',
      '之后逐题判断「这件东西在单子上吗」',
      '轮数随难度变化（普通 3 轮）；答对 75% 以上算通关'
    ],
    en: [
      'First memorise a grocery list',
      'Then answer one question at a time: was this item on the list?',
      'The number of rounds scales with difficulty (3 on Normal); get at least 75% right to clear it'
    ]
  ,
    de: [
      'Merke dir zuerst eine Einkaufsliste',
      'Danach entscheidest du Aufgabe für Aufgabe: Stand dieser Artikel auf der Liste?',
      'Die Zahl der Runden hängt vom Schwierigkeitsgrad ab (normal 3); mindestens 75 % richtig – dann ist das Level geschafft'
    ],
    fr: [
      'Retenez d\'abord une liste de courses',
      'Répondez ensuite question par question : cet article était-il sur la liste ?',
      'Le nombre de manches varie selon la difficulté (3 en normal) ; au moins 75 % de bonnes réponses pour valider le niveau'
    ],
    es: [
      'Memoriza primero una lista de la compra',
      'Después responde, pregunta a pregunta, «¿esto estaba en la lista?»',
      'El número de rondas cambia con la dificultad (3 en Normal); superas el nivel si aciertas al menos el 75 %'
    ]},
  'mandala_recall': {
    zh: [
      '彩格会亮起 2 秒然后熄灭',
      '凭记忆把亮过的格子全部点回来',
      '连过本档关数（3 / 4 / 5 关）算通关；错一次就判负'
    ],
    en: [
      'Coloured cells light up for 2 seconds, then go dark',
      'Tap back every cell that was lit, from memory',
      'Clear the level quota in a row (3 / 4 / 5 rounds depending on difficulty); a single mistake and you lose'
    ]
  ,
    de: [
      'Farbige Kacheln leuchten 2 Sekunden auf und erlöschen dann',
      'Tippe alle Kacheln, die geleuchtet haben, aus dem Gedächtnis zurück',
      'Die Rundenzahl dieser Stufe in Folge schaffen (3 / 4 / 5 Runden) – dann ist das Level geschafft; ein einziger Fehler und du verlierst'
    ],
    fr: [
      'Des cases colorées s\'allument pendant 2 secondes puis s\'éteignent',
      'Retouchez de mémoire toutes les cases qui se sont allumées',
      'Enchaînez le quota de manches de la difficulté (3 / 4 / 5) pour valider le niveau ; une seule erreur et vous échouez'
    ],
    es: [
      'Las casillas de colores se iluminan durante 2 segundos y luego se apagan',
      'De memoria, toca todas las casillas que se iluminaron',
      'Superas el nivel si completas todos los niveles de esta dificultad (3 / 4 / 5); un solo fallo y pierdes'
    ]},
  'memory_matrix': {
    zh: [
      '一组格子会闪一下',
      '凭记忆把它们全部点出来',
      '过 5 关算通关；点错 3 次就失败'
    ],
    en: [
      'A set of cells flashes once',
      'Tap all of them back from memory',
      'Clear 5 rounds to win; three wrong taps and you fail'
    ]
  ,
    de: [
      'Eine Gruppe von Kacheln blinkt einmal auf',
      'Tippe sie alle aus dem Gedächtnis zurück',
      '5 Runden schaffen – dann ist das Level geschafft; 3 Fehltipps und du scheiterst'
    ],
    fr: [
      'Un ensemble de cases clignote une fois',
      'Retouchez-les toutes de mémoire',
      '5 manches réussies pour valider le niveau ; 3 mauvaises frappes et vous échouez'
    ],
    es: [
      'Un grupo de casillas parpadea un instante',
      'Tócalas todas de memoria',
      'Superas el nivel si completas 5 niveles; si fallas 3 veces, pierdes'
    ]},
  'multiple_object_tracking': {
    zh: [
      '几个圆点会先高亮一下，那就是要盯住的目标',
      '高亮消失后它们混进其他圆点里一起移动',
      '普通档：停下后指出刚才那几个目标；3 轮里全对 2 轮以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A few dots light up briefly — those are the targets to watch',
      'The highlight fades and they move around among all the other dots',
      'Normal: When everything stops, point out the original targets; get at least 2 of 3 rounds fully right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Ein paar Punkte leuchten kurz auf – das sind die Ziele, die du im Auge behalten musst',
      'Nachdem das Leuchten verschwindet, bewegen sie sich zusammen mit allen anderen Punkten',
      'Normal: Wenn alles stoppt, zeigst du die ursprünglichen Ziele; mindestens 2 von 3 Runden völlig richtig – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Quelques points s\'illuminent un instant : ce sont les cibles à suivre',
      'La surbrillance s\'efface et ils se déplacent parmi tous les autres points',
      'Normal : quand tout s\'arrête, désignez les cibles d\'origine ; au moins 2 manches entièrement justes sur 3 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Varios puntos se iluminan un momento: esos son los objetivos que debes seguir',
      'Cuando se apaga el resaltado, se mezclan con los demás puntos y se mueven todos juntos',
      'En Normal: cuando se detengan, señala los objetivos que seguiste; superas el nivel si aciertas al menos 2 de 3 rondas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'n_back': {
    zh: [
      '字母一个一个出现',
      '每次判断：当前这个字母，和 2 步之前的那个是否相同',
      '普通档：一共 12 个试次，答对 9 个以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Letters appear one at a time',
      'Each time, decide whether the current letter matches the one from 2 steps back',
      'Normal: Twelve trials in all; get at least 9 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Die Buchstaben erscheinen einer nach dem anderen',
      'Entscheide jedes Mal: Ist der aktuelle Buchstabe derselbe wie der von vor 2 Schritten?',
      'Normal: insgesamt 12 Durchgänge, mindestens 9 richtig – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Des lettres apparaissent une par une',
      'À chaque fois, décidez si la lettre actuelle est la même que celle d\'il y a 2 étapes',
      'Normal : 12 essais en tout, au moins 9 justes pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Las letras aparecen una a una',
      'En cada caso, decide si la letra actual es igual a la de 2 pasos atrás',
      'En Normal: son 12 ensayos y superas el nivel si aciertas al menos 9; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'narrative_recall': {
    zh: [
      '读一篇很短的小故事',
      '读完后凭记忆回答细节题（每篇 3 题）',
      '难度决定通关线：简单 4 题 / 普通 5 题 / 困难 6 题（全场可答 6 题）'
    ],
    en: [
      'Read a very short story',
      'Then answer detailed questions from memory — three per story',
      'The pass line depends on difficulty: 4 easy, 5 normal, 6 hard (six questions are available in all)'
    ]
  ,
    de: [
      'Lies eine sehr kurze Geschichte',
      'Beantworte danach aus dem Gedächtnis die Detailfragen (3 pro Geschichte)',
      'Der Schwierigkeitsgrad bestimmt die Bestehensgrenze: leicht 4 / normal 5 / schwer 6 richtige (insgesamt sind 6 Fragen verfügbar)'
    ],
    fr: [
      'Lisez une très courte histoire',
      'Répondez ensuite de mémoire à des questions de détail (3 par histoire)',
      'Le seuil dépend de la difficulté : 4 en facile, 5 en normal, 6 en difficile (6 questions disponibles au total)'
    ],
    es: [
      'Lee un relato muy breve',
      'Al terminar, responde de memoria preguntas de detalle (3 por relato)',
      'La dificultad fija el mínimo para superar: 4 preguntas en Fácil / 5 en Normal / 6 en Difícil (hay 6 preguntas en total)'
    ]},
  'negative_space_detection': {
    zh: [
      '满屏都是色块，但留白部分拼出了一个形状',
      '要认出这个「负空间」形状是哪一个',
      '关数按难度（简单 4 / 普通 6 / 困难 8），答对到通关线（3 / 5 / 7）算通关'
    ],
    en: [
      'The screen is filled with colour blocks, but the gaps between them outline a shape',
      'Recognise which shape that negative space forms',
      'Rounds depend on difficulty (4 easy, 6 normal, 8 hard); reach the pass line of 3, 5 or 7 to clear it'
    ]
  ,
    de: [
      'Der Bildschirm ist voller Farbblöcke, doch die Lücken dazwischen bilden eine Form',
      'Erkenne, welche Form dieser „Negativraum“ ergibt',
      'Die Runden hängen vom Schwierigkeitsgrad ab (leicht 4 / normal 6 / schwer 8); bis zur Bestehensgrenze richtig (3 / 5 / 7) – dann ist das Level geschafft'
    ],
    fr: [
      'L\'écran est rempli de blocs de couleur, mais les blancs dessinent une forme',
      'Identifiez laquelle de ces formes compose cet « espace négatif »',
      'Le nombre de manches dépend de la difficulté (4 en facile, 6 en normal, 8 en difficile) ; atteignez le seuil (3 / 5 / 7) pour valider le niveau'
    ],
    es: [
      'La pantalla se llena de bloques de color, pero el espacio en blanco forma una figura',
      'Identifica cuál es esa forma en «negativo»',
      'El número de niveles depende de la dificultad (Fácil 4 / Normal 6 / Difícil 8); superas el nivel si aciertas al menos el mínimo exigido (3 / 5 / 7)'
    ]},
  'object_displacement': {
    zh: [
      '6 个格子里摆着 5 个物件',
      '遮罩一闪之后，其中一个偷偷换了格子',
      '普通档：指出是谁动了；8 轮答对 6 轮以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Five objects sit in six cells',
      'A cover flashes, and one of them sneaks to a different cell',
      'Normal: Point out which one moved; get at least 6 of 8 rounds right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'In 6 Feldern liegen 5 Objekte',
      'Eine Abdeckung blitzt auf, und eines davon wechselt heimlich das Feld',
      'Normal: Zeig, welches sich bewegt hat; mindestens 6 von 8 Runden richtig – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      '5 objets occupent 6 cases',
      'Un cache apparaît un instant, et l\'un d\'eux change discrètement de case',
      'Normal : désignez celui qui a bougé ; au moins 6 manches justes sur 8 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Hay 5 objetos colocados en 6 casillas',
      'Tras ocultarse un instante, uno de ellos cambia de casilla sin que lo veas',
      'En Normal: señala cuál se movió; superas el nivel si aciertas al menos 6 de 8 rondas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'object_shuffle': {
    zh: [
      '先看清 💎 在哪只盒子底下',
      '盒子开始两两换位，你要一直盯住它的落点',
      '普通档：8 轮里猜中 6 轮以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'First watch which box the 💎 is under',
      'The boxes start swapping in pairs — keep your eye on where it ends up',
      'Normal: Get at least 6 of 8 rounds right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Schau zuerst genau, unter welcher Box der 💎 liegt',
      'Die Boxen tauschen paarweise die Plätze – behalte im Auge, wo er landet',
      'Normal: mindestens 6 von 8 Runden richtig – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Repérez d\'abord sous quelle boîte se trouve le 💎',
      'Les boîtes se mettent à échanger leurs places deux par deux : gardez les yeux sur la position finale',
      'Normal : trouvez la bonne boîte dans au moins 6 manches sur 8 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Fíjate bien bajo cuál de las cajas está 💎',
      'Las cajas empiezan a intercambiarse de dos en dos; no pierdas de vista dónde acaba',
      'En Normal: superas el nivel si aciertas al menos 6 de 8 rondas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'operation_span': {
    zh: [
      '一组小题会按顺序出现，你要一道道算出来',
      '算完的每个结果都要记住',
      '题目全部结束后，按原来的顺序把这些结果回忆出来；组长度从 2 → 3 → 4 全部走通算通关'
    ],
    en: [
      'A set of small problems appears in order — work each one out',
      'Remember every result as you go',
      'When they are all done, recall those results in the original order; get through set sizes 2 → 3 → 4 to clear it'
    ]
  ,
    de: [
      'Eine Gruppe kleiner Aufgaben erscheint nacheinander – rechne sie eine nach der anderen aus',
      'Merke dir jedes Ergebnis',
      'Wenn alle durch sind, erinnerst du die Ergebnisse in der ursprünglichen Reihenfolge; Gruppengröße 2 → 3 → 4 komplett schaffen – dann ist das Level geschafft'
    ],
    fr: [
      'Une série de petits calculs apparaît dans l\'ordre : résolvez-les un par un',
      'Retenez chaque résultat au fur et à mesure',
      'Une fois tout terminé, rappelez ces résultats dans l\'ordre d\'origine ; franchissez les tailles de série 2 → 3 → 4 pour valider le niveau'
    ],
    es: [
      'Aparece una serie de operaciones en orden; resuélvelas una a una',
      'Memoriza cada resultado',
      'Cuando terminen, recuerda esos resultados en el orden original; superas el nivel si completas las series de 2 → 3 → 4'
    ]},
  'peripheral_focus': {
    zh: [
      '眼睛盯住屏幕中心的 ➕ 不要移开',
      '用余光辨认周边一闪而过的符号',
      '次数随难度变化（普通 14 次）；答对约七成算通关'
    ],
    en: [
      'Keep your eyes fixed on the ➕ in the centre',
      'Identify the symbol flashing in your peripheral vision without looking at it',
      'The number of trials scales with difficulty (14 on Normal); get about seven in ten right to clear it'
    ]
  ,
    de: [
      'Halte deine Augen fest auf das ➕ in der Bildschirmmitte gerichtet',
      'Erkenne mit dem Augenwinkel das Symbol, das am Rand kurz aufblitzt',
      'Die Zahl der Durchgänge hängt vom Schwierigkeitsgrad ab (normal 14); etwa sieben von zehn richtig – dann ist das Level geschafft'
    ],
    fr: [
      'Gardez les yeux fixés sur le ➕ au centre de l\'écran, sans les détourner',
      'Identifiez du coin de l\'œil le symbole qui passe en un éclair en périphérie',
      'Le nombre d\'essais varie selon la difficulté (14 en normal) ; environ sept bonnes réponses sur dix pour valider le niveau'
    ],
    es: [
      'Mantén la mirada en el ➕ del centro de la pantalla, sin apartarla',
      'Con la visión periférica, identifica los símbolos que parpadean alrededor',
      'El número de veces cambia con la dificultad (14 en Normal); superas el nivel si aciertas alrededor del 70 %'
    ]},
  'posner_spatial_cueing': {
    zh: [
      '先盯住中心的注视点',
      '然后会给出一个方位提示，接着目标出现',
      '普通档：尽快点目标所在的那一侧；16 次答对 12 次以上算通关（越快分越高）；题数与通关线随难度变化'
    ],
    en: [
      'Fix your gaze on the centre point',
      'A directional cue appears, then the target does',
      'Normal: Tap the side the target appeared on as fast as you can; get at least 12 of 16 right to clear it, and faster scores higher; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Fixiere zuerst den Punkt in der Mitte',
      'Dann erscheint ein Hinweis auf die Richtung, danach das Ziel',
      'Normal: Tippe so schnell du kannst auf die Seite, auf der das Ziel erschienen ist; mindestens 12 von 16 richtig – dann ist das Level geschafft (schneller gibt mehr Punkte); Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Fixez d\'abord le point de fixation central',
      'Un indice de direction apparaît, puis la cible',
      'Normal : touchez le plus vite possible le côté où la cible est apparue ; au moins 12 bonnes réponses sur 16 pour valider le niveau (plus c\'est rapide, plus le score est élevé) ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Fija la mirada en el punto central',
      'Después aparece una pista de dirección y, a continuación, el objetivo',
      'En Normal: toca cuanto antes el lado donde aparezca el objetivo; superas el nivel si aciertas al menos 12 de 16 (cuanto más rápido, más puntos); el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'reading_span': {
    zh: [
      '一句一句地读，每句判断它通不通顺',
      '一组读完，要按顺序回忆每句的关键词',
      '组长度从 2 → 3 → 4 全部走通算通关；判断错或回忆顺序错都算失败'
    ],
    en: [
      'Read sentences one at a time, judging whether each makes sense',
      'After the set, recall the key word of each sentence in order',
      'Get through set sizes 2 → 3 → 4 to clear it; a wrong judgment or a wrong recall order fails you'
    ]
  ,
    de: [
      'Lies Satz für Satz und entscheide bei jedem, ob er sinnvoll ist',
      'Nach der Gruppe erinnerst du die Schlüsselwörter der Sätze in der richtigen Reihenfolge',
      'Gruppengröße 2 → 3 → 4 komplett schaffen – dann ist das Level geschafft; ein falsches Urteil oder eine falsche Reihenfolge und du scheiterst'
    ],
    fr: [
      'Lisez les phrases une par une et jugez si chacune est cohérente',
      'Une fois la série terminée, rappelez dans l\'ordre le mot clé de chaque phrase',
      'Franchissez les tailles de série 2 → 3 → 4 pour valider le niveau ; un jugement faux ou un ordre de rappel erroné et vous échouez'
    ],
    es: [
      'Lee las frases una a una y decide si cada una tiene sentido',
      'Al terminar la serie, recuerda en orden la palabra clave de cada frase',
      'Superas el nivel si completas las series de 2 → 3 → 4; si te equivocas en un juicio o en el orden al recordar, pierdes'
    ]},
  'relational_memory': {
    zh: [
      '先记住本档配对（普通 6 组）',
      '之后给出其中一半，凭记忆点出正确的那一半',
      '题数随难度变化（普通 6 题）；答对约八成算通关'
    ],
    en: [
      'First memorise this round’s pairs (6 on Normal)',
      'Then you are shown one half of each and must tap the matching half from memory',
      'The number of questions scales with difficulty (6 on Normal); get about eight in ten right to clear it'
    ]
  ,
    de: [
      'Merke dir zuerst die Paare dieser Stufe (normal 6 Paare)',
      'Danach bekommst du jeweils eine Hälfte und tippst die passende andere Hälfte aus dem Gedächtnis an',
      'Die Zahl der Aufgaben hängt vom Schwierigkeitsgrad ab (normal 6); etwa acht von zehn richtig – dann ist das Level geschafft'
    ],
    fr: [
      'Retenez d\'abord les paires de la manche (6 en normal)',
      'On vous montre ensuite une moitié de chaque paire : de mémoire, touchez la bonne autre moitié',
      'Le nombre de questions varie selon la difficulté (6 en normal) ; environ huit bonnes réponses sur dix pour valider le niveau'
    ],
    es: [
      'Memoriza primero las parejas de esta dificultad (6 en Normal)',
      'Después te muestran la mitad y, de memoria, tocas la pareja correcta',
      'El número de preguntas cambia con la dificultad (6 en Normal); superas el nivel si aciertas alrededor del 80 %'
    ]},
  'rhythm_master': {
    zh: [
      '先看 4 下示范拍，注意它们的间隔',
      '然后照同样的间隔自己敲 4 下',
      '平均间隔误差不超过 150ms 算通关'
    ],
    en: [
      'Watch four demonstration beats and note the interval between them',
      'Then tap four beats yourself at the same interval',
      'Clear it if your average timing error stays within 150 ms'
    ]
  ,
    de: [
      'Schau dir zuerst 4 Beispielschläge an und achte auf ihren Abstand',
      'Dann schlägst du selbst 4 Schläge im gleichen Abstand',
      'Ein durchschnittlicher Timing-Fehler von höchstens 150 ms – dann ist das Level geschafft'
    ],
    fr: [
      'Observez d\'abord 4 temps de démonstration et notez l\'intervalle entre eux',
      'Frappez ensuite 4 temps vous-même au même intervalle',
      'Pas plus de 150 ms d\'écart moyen sur l\'intervalle pour valider le niveau'
    ],
    es: [
      'Escucha primero 4 pulsos de ejemplo y fíjate en el intervalo',
      'Luego marca 4 pulsos con el mismo intervalo',
      'Superas el nivel si el error medio del intervalo no supera los 150 ms'
    ]},
  'attentional_blink_probe': {
    zh: [
      '一串字符快速闪过，其中有一个数字（T1）',
      '要回答两件事：那个数字是几？它之后有没有闪过一个「探针 ✦」？',
      '轮数随难度变化（普通 4 轮共 8 分）；拿到约 75% 分数算通关'
    ],
    en: [
      'A stream of characters flashes past, containing one digit (T1)',
      'Two questions: what was that digit, and did a ✦ probe flash after it?',
      'The number of rounds scales with difficulty (4 rounds, 8 points on Normal); score about 75% to clear it'
    ]
  ,
    de: [
      'Eine Zeichenkette blitzt schnell vorbei, darin eine Ziffer (T1)',
      'Zwei Fragen: Welche Ziffer war das? Und blitzte danach eine „Sonde ✦“ auf?',
      'Die Zahl der Runden hängt vom Schwierigkeitsgrad ab (normal 4 Runden, insgesamt 8 Punkte); etwa 75 % der Punktzahl – dann ist das Level geschafft'
    ],
    fr: [
      'Une suite de caractères défile à toute vitesse, avec un chiffre dedans (T1)',
      'Deux choses à répondre : quel était ce chiffre ? et une sonde ✦ a-t-elle défilé après lui ?',
      'Le nombre de manches varie selon la difficulté (4 manches, 8 points en normal) ; environ 75 % des points pour valider le niveau'
    ],
    es: [
      'Pasan rápidamente una serie de caracteres; entre ellos hay un número (T1)',
      'Debes responder dos cosas: ¿qué número era? ¿Y apareció después una «sonda ✦»?',
      'El número de rondas cambia con la dificultad (4 rondas y 8 puntos en Normal); superas el nivel si consigues alrededor del 75 % de la puntuación'
    ]},
  'corsi_backward_span': {
    zh: [
      '方块会依次亮起',
      '这次要按相反的顺序点回来（倒背，不是正着点）',
      '答对长度为 5 的一轮算通关；2 条命用完就判负'
    ],
    en: [
      'Blocks light up one after another',
      'This time tap them back in REVERSE order — backwards, not forwards',
      'Clear a run of length 5 to win; lose both lives and you fail'
    ]
  ,
    de: [
      'Die Blöcke leuchten nacheinander auf',
      'Diesmal tippst du sie in umgekehrter Reihenfolge zurück – rückwärts, nicht vorwärts',
      'Eine Runde der Länge 5 richtig – dann ist das Level geschafft; sind die 2 Leben weg, verlierst du'
    ],
    fr: [
      'Des blocs s\'allument l\'un après l\'autre',
      'Cette fois, retouchez-les dans l\'ordre inverse (à l\'envers, pas dans le sens direct)',
      'Une série de longueur 5 réussie pour valider le niveau ; 2 vies épuisées et vous échouez'
    ],
    es: [
      'Los bloques se iluminan uno tras otro',
      'Esta vez tócalos en orden inverso (de atrás hacia delante, no hacia delante)',
      'Superas el nivel si aciertas una ronda de longitud 5; si pierdes las 2 vidas, quedas eliminado'
    ]},
  'feature_matrix_recall_all': {
    zh: [
      '4×4 的格子里会亮起 6 格',
      '遮蔽之后，要把这 6 格「全部」点回来',
      '6 格完全正确算通关'
    ],
    en: [
      'Six cells light up on a 4×4 grid',
      'Once they are hidden, tap back ALL six of them',
      'All six must be exactly right to clear it'
    ]
  ,
    de: [
      'In einem 4×4-Raster leuchten 6 Kacheln auf',
      'Nachdem sie verdeckt sind, tippst du ALLE 6 zurück',
      'Alle 6 müssen genau stimmen – dann ist das Level geschafft'
    ],
    fr: [
      '6 cases s\'allument sur une grille 4×4',
      'Une fois la grille masquée, retouchez-les toutes, les 6',
      'Les 6 cases exactement justes pour valider le niveau'
    ],
    es: [
      'En una cuadrícula de 4×4 se iluminan 6 casillas',
      'Cuando se oculten, toca «todas» esas 6 casillas',
      'Superas el nivel si aciertas las 6 casillas'
    ]},
  'memory_palace': {
    zh: [
      '3 件物品会被摆进 9 个格子里，你先记住位置',
      '它们熄灭后，凭位置回忆',
      '轮数随难度变化（普通 3 轮共 9 问）；答对约 75% 算通关'
    ],
    en: [
      'Three objects are placed into nine cells — memorise where',
      'They disappear, and you recall their positions',
      'The number of rounds scales with difficulty (3 rounds, 9 questions on Normal); get about 75% right to clear it'
    ]
  ,
    de: [
      '3 Objekte werden in 9 Felder gelegt – merke dir zuerst die Positionen',
      'Nachdem sie erlöschen, erinnerst du dich an ihre Positionen',
      'Die Zahl der Runden hängt vom Schwierigkeitsgrad ab (normal 3 Runden, 9 Fragen); etwa 75 % richtig – dann ist das Level geschafft'
    ],
    fr: [
      '3 objets sont placés dans 9 cases : retenez leurs positions',
      'Une fois éteints, vous les rappelez par leur position',
      'Le nombre de manches varie selon la difficulté (3 manches, 9 questions en normal) ; environ 75 % de bonnes réponses pour valider le niveau'
    ],
    es: [
      'Se colocan 3 objetos en 9 casillas; memoriza sus posiciones',
      'Cuando se apaguen, recuérdalos por su posición',
      'El número de rondas cambia con la dificultad (3 rondas y 9 preguntas en Normal); superas el nivel si aciertas alrededor del 75 %'
    ]},
  'rule_switcher': {
    zh: [
      '规则每 3 题就换一次：在「判奇偶」和「比大小」之间来回切',
      '要看清当前用的是哪条规则再作答',
      '普通档：15 题答对 12 题以上、且平均反应低于 1600ms 算通关；题数与通关线随难度变化'
    ],
    en: [
      'The rule flips every three questions, alternating between odd-or-even and bigger-or-smaller',
      'Check which rule is in force before answering',
      'Normal: Clear it with at least 12 of 15 right and an average reaction under 1600 ms; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Die Regel wechselt alle 3 Aufgaben: mal gerade/ungerade, mal größer/kleiner',
      'Schau genau, welche Regel gerade gilt, bevor du antwortest',
      'Normal: mindestens 12 von 15 richtig und eine durchschnittliche Reaktionszeit unter 1600 ms – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'La règle change toutes les 3 questions : on alterne entre pair-ou-impair et plus grand-ou-plus petit',
      'Repérez la règle en vigueur avant de répondre',
      'Normal : au moins 12 bonnes réponses sur 15 et un temps de réaction moyen sous 1600 ms pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'La regla cambia cada 3 preguntas: alterna entre «par o impar» y «comparar magnitudes»',
      'Fíjate en qué regla se aplica en cada momento antes de responder',
      'En Normal: superas el nivel si aciertas al menos 12 de 15 preguntas y tu tiempo de reacción medio es inferior a 1600 ms; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'running_memory_span': {
    zh: [
      '数字一个接一个闪过，全程都要跟住',
      '最后只需按顺序点出「最后 N 个」',
      '连过广度 3 → 4 → 5 三关算通关'
    ],
    en: [
      'Digits flash past one after another and you must track them the whole way',
      'At the end, tap back only the LAST N of them, in order',
      'Get through spans of 3 → 4 → 5 to clear it'
    ]
  ,
    de: [
      'Die Ziffern blitzen nacheinander vorbei – du musst die ganze Zeit mitkommen',
      'Am Ende tippst du nur die LETZTEN N in der richtigen Reihenfolge zurück',
      'Die Spannen 3 → 4 → 5 alle schaffen – dann ist das Level geschafft'
    ],
    fr: [
      'Des chiffres passent en un éclair l\'un après l\'autre ; il faut les suivre du début à la fin',
      'À la fin, ne retouchez que les N derniers, dans l\'ordre',
      'Enchaînez les largeurs 3 → 4 → 5 pour valider le niveau'
    ],
    es: [
      'Los números pasan uno tras otro; sigue la serie todo el tiempo',
      'Al final solo tienes que tocar en orden los «últimos N»',
      'Superas el nivel si completas las amplitudes 3 → 4 → 5'
    ]},
  'sdmt': {
    zh: [
      '屏幕上方有一张图例：每个符号对应一个数字',
      '照着图例把符号换成数字，一题接一题',
      '限时内答对 25 题算通关（时限随难度变化）'
    ],
    en: [
      'A key sits at the top of the screen pairing each symbol with a digit',
      'Use it to convert symbols into digits, one after another',
      'Get 25 right before time runs out (the time limit scales with difficulty)'
    ]
  ,
    de: [
      'Oben auf dem Bildschirm steht eine Legende: jedem Symbol ist eine Ziffer zugeordnet',
      'Übersetze damit Symbole in Ziffern, Aufgabe für Aufgabe',
      '25 Richtige, bevor die Zeit abläuft – dann ist das Level geschafft (das Zeitlimit hängt vom Schwierigkeitsgrad ab)'
    ],
    fr: [
      'Une légende s\'affiche en haut de l\'écran : chaque symbole correspond à un chiffre',
      'Suivez la légende pour convertir les symboles en chiffres, question après question',
      '25 bonnes réponses dans le temps imparti pour valider le niveau (la limite de temps varie selon la difficulté)'
    ],
    es: [
      'En la parte superior hay una leyenda: cada símbolo corresponde a un número',
      'Siguiendo la leyenda, sustituye cada símbolo por su número, pregunta tras pregunta',
      'Superas el nivel si aciertas 25 preguntas dentro del tiempo límite (el tiempo cambia con la dificultad)'
    ]},
  'sopt': {
    zh: [
      '9 个方格上随机布着 1 到 9 的数字',
      '按 1→9 的顺序依次点，每轮序号都会重新打乱',
      '撑过本档轮数（2 / 3 / 4 轮）算通关；点错 3 次就失败'
    ],
    en: [
      'The digits 1 to 9 are scattered across nine squares',
      'Tap them in order from 1 to 9, and the layout is reshuffled each round',
      'Survive the level quota (2 / 3 / 4 rounds depending on difficulty); three wrong taps and you fail'
    ]
  ,
    de: [
      'Die Ziffern 1 bis 9 sind zufällig auf 9 Felder verteilt',
      'Tippe sie in der Reihenfolge 1→9 an – die Anordnung wird jede Runde neu gemischt',
      'Die Rundenzahl dieser Stufe überstehen (2 / 3 / 4 Runden) – dann ist das Level geschafft; 3 Fehltipps und du scheiterst'
    ],
    fr: [
      'Les chiffres de 1 à 9 sont disposés au hasard sur 9 cases',
      'Touchez-les dans l\'ordre 1 → 9 ; la disposition est rebattue à chaque manche',
      'Tenez le quota de manches de la difficulté (2 / 3 / 4) pour valider le niveau ; 3 mauvaises frappes et vous échouez'
    ],
    es: [
      'En 9 casillas se reparten al azar los números del 1 al 9',
      'Tócalos en orden 1 → 9; en cada ronda se vuelven a desordenar',
      'Superas el nivel si aguantas todas las rondas de esta dificultad (2 / 3 / 4); si fallas 3 veces, pierdes'
    ]},
  'spatial_cabinet_memory': {
    zh: [
      '六个格子里会亮出几件物品，停留 1.5 秒',
      '之后收起，然后问你「某件物品在哪一格」',
      '6 轮答对 5 轮以上算通关'
    ],
    en: [
      'Several objects appear in six cells for 1.5 seconds',
      'They are then hidden, and you are asked which cell a given object was in',
      'Get at least 5 of 6 rounds right to clear it'
    ]
  ,
    de: [
      'In sechs Feldern erscheinen einige Objekte für 1.5 Sekunden',
      'Dann werden sie verdeckt, und es wird gefragt, in welchem Feld ein bestimmtes Objekt lag',
      'Mindestens 5 von 6 Runden richtig – dann ist das Level geschafft'
    ],
    fr: [
      'Plusieurs objets apparaissent dans six cases et y restent 1.5 seconde',
      'Ils sont ensuite rangés, puis on vous demande dans quelle case se trouvait tel objet',
      'Au moins 5 manches justes sur 6 pour valider le niveau'
    ],
    es: [
      'En seis casillas se iluminan varios objetos durante 1,5 segundos',
      'Luego se ocultan y te preguntan «¿en qué casilla está tal objeto?»',
      'Superas el nivel si aciertas al menos 5 de 6 rondas'
    ]},
  'spotlight_track': {
    zh: [
      '一块亮斑在 4×5 的网格里来回移动',
      '停下后点出它最后落脚的格子',
      '轮数随难度变化（普通 8 轮）；答对约七成算通关；轮次越高它挪得越多'
    ],
    en: [
      'A bright spot moves around a 4×5 grid',
      'When it stops, tap the cell it ended on',
      'The number of rounds scales with difficulty (8 on Normal); get about seven in ten right to clear it, and it moves more each round'
    ]
  ,
    de: [
      'Ein heller Fleck wandert in einem 4×5-Raster hin und her',
      'Wenn er stoppt, tippst du das Feld an, auf dem er gelandet ist',
      'Die Zahl der Runden hängt vom Schwierigkeitsgrad ab (normal 8); etwa sieben von zehn richtig – dann ist das Level geschafft; je höher die Runde, desto weiter bewegt er sich'
    ],
    fr: [
      'Une tache lumineuse se déplace sur une grille 4×5',
      'Quand elle s\'arrête, touchez la case où elle a fini',
      'Le nombre de manches varie selon la difficulté (8 en normal) ; environ sept bonnes réponses sur dix pour valider le niveau ; plus les manches avancent, plus elle se déplace'
    ],
    es: [
      'Un punto de luz se mueve de un lado a otro por una cuadrícula de 4×5',
      'Cuando se detenga, toca la casilla donde acabó',
      'El número de rondas cambia con la dificultad (8 en Normal); superas el nivel si aciertas alrededor del 70 %; cuanto más avanzas, más se desplaza'
    ]},
  'staircase_memory': {
    zh: [
      '台阶会逐级点亮，形成一段升序的路线（级数随难度 3~7）',
      '暗下之后，照着顺序点回来',
      '关卡与级数都随难度增加，全过算通关；错一级就失败'
    ],
    en: [
      'The steps light up one by one, tracing an ascending route (the count scales with difficulty, 3–7)',
      'Once they go dark, tap the steps back in that order',
      'Both the rounds and the step count grow with difficulty — clear them all; one wrong step and you fail'
    ]
  ,
    de: [
      'Die Stufen leuchten eine nach der anderen auf und bilden einen aufsteigenden Weg (die Zahl der Stufen hängt vom Schwierigkeitsgrad ab, 3–7)',
      'Wenn sie dunkel werden, tippst du sie in dieser Reihenfolge zurück',
      'Sowohl die Runden als auch die Stufenzahl wachsen mit dem Schwierigkeitsgrad – schaff sie alle; eine falsche Stufe und du scheiterst'
    ],
    fr: [
      'Les marches s\'allument une à une, traçant un parcours croissant (leur nombre varie selon la difficulté, 3~7)',
      'Une fois éteintes, retouchez-les dans cet ordre',
      'Manches et nombre de marches augmentent avec la difficulté : franchissez tout pour valider le niveau ; une marche manquée et vous échouez'
    ],
    es: [
      'Los escalones se iluminan uno a uno y forman una ruta ascendente (de 3 a 7 escalones según la dificultad)',
      'Cuando se apaguen, tócalos en el mismo orden',
      'El número de niveles y de escalones aumenta con la dificultad; superas el nivel si los completas todos; un solo escalón mal y pierdes'
    ]},
  'subitizing_rush': {
    zh: [
      '一团圆点只亮 420 毫秒',
      '来不及一个个数，只能「一眼看出」有几个',
      '普通档：10 题答对 8 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A cluster of dots shows for only 420 ms',
      'Too fast to count one by one — you have to just see how many there are',
      'Normal: Get at least 8 of 10 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Ein Haufen Punkte erscheint nur 420 ms lang',
      'Zu schnell, um sie einzeln zu zählen – du musst auf einen Blick sehen, wie viele es sind',
      'Normal: mindestens 8 von 10 richtig – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Un amas de points n\'apparaît que 420 ms',
      'Pas le temps de les compter un par un : il faut voir d\'un coup d\'œil combien ils sont',
      'Normal : au moins 8 bonnes réponses sur 10 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Un grupo de puntos se ilumina solo 420 ms',
      'No hay tiempo de contarlos uno a uno: tienes que «ver de un vistazo» cuántos hay',
      'En Normal: superas el nivel si aciertas al menos 8 de 10 preguntas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'switch_task': {
    zh: [
      '同一个数字，按屏幕上的提示来决定怎么答',
      '提示会在「比大小」和「判奇偶」之间来回切换',
      '普通档：12 轮答对 9 轮以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'The same number appears, and the on-screen prompt decides how to answer',
      'The prompt switches back and forth between bigger-or-smaller and odd-or-even',
      'Normal: Get at least 9 of 12 rounds right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Dieselbe Ziffer erscheint – der Hinweis auf dem Bildschirm entscheidet, wie du antwortest',
      'Der Hinweis wechselt zwischen größer/kleiner und gerade/ungerade',
      'Normal: mindestens 9 von 12 Runden richtig – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Le même chiffre apparaît, et la consigne affichée décide comment répondre',
      'La consigne bascule entre plus grand-ou-plus petit et pair-ou-impair',
      'Normal : au moins 9 manches justes sur 12 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Con el mismo número, decide cómo responder según la pista en pantalla',
      'La pista alterna entre «comparar magnitudes» y «par o impar»',
      'En Normal: superas el nivel si aciertas al menos 9 de 12 rondas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'symbol_digit_assoc': {
    zh: [
      '屏幕上方有对照表：每个符号对应一个数字',
      '给一个符号，选出它对应的数字',
      '题数随难度变化（普通 12 题）；答对约七成五算通关'
    ],
    en: [
      'A key at the top of the screen pairs each symbol with a digit',
      'A symbol appears — pick the digit it maps to',
      'The number of questions scales with difficulty (12 on Normal); get about three quarters right to clear it'
    ]
  ,
    de: [
      'Oben auf dem Bildschirm steht eine Zuordnungstabelle: jedem Symbol ist eine Ziffer zugeordnet',
      'Ein Symbol erscheint – wähle die Ziffer, die dazu gehört',
      'Die Zahl der Aufgaben hängt vom Schwierigkeitsgrad ab (normal 12); etwa drei Viertel richtig – dann ist das Level geschafft'
    ],
    fr: [
      'Un tableau de correspondance s\'affiche en haut de l\'écran : chaque symbole correspond à un chiffre',
      'Un symbole vous est donné : choisissez le chiffre qui lui correspond',
      'Le nombre de questions varie selon la difficulté (12 en normal) ; environ trois quarts de bonnes réponses pour valider le niveau'
    ],
    es: [
      'En la parte superior hay una tabla de correspondencias: cada símbolo corresponde a un número',
      'Te dan un símbolo; elige el número que le corresponde',
      'El número de preguntas cambia con la dificultad (12 en Normal); superas el nivel si aciertas alrededor del 75 %'
    ]},
  'symbol_logic': {
    zh: [
      '用符号代替数字的代数题',
      '由给出的两条线索，推出第一个符号是几（加或减的题型）',
      '题数与通关线随难度变化（约七成）算通关'
    ],
    en: [
      'Algebra where symbols stand in for numbers',
      'Two clues are given — work out what the first symbol equals (addition or subtraction)',
      'The question count and pass line scale with difficulty (about 70%)'
    ]
  ,
    de: [
      'Algebra, in der Symbole für Zahlen stehen',
      'Aus den zwei vorgegebenen Hinweisen leitest du ab, welchen Wert das erste Symbol hat (Aufgaben zum Addieren oder Subtrahieren)',
      'Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab (etwa sieben von zehn) – dann ist das Level geschafft'
    ],
    fr: [
      'De l\'algèbre où des symboles remplacent les chiffres',
      'À partir des deux indices donnés, déduisez la valeur du premier symbole (additions ou soustractions)',
      'Le nombre de questions et le seuil varient selon la difficulté (environ 70 %) pour valider le niveau'
    ],
    es: [
      'Problemas de álgebra en los que los símbolos sustituyen a los números',
      'Con las dos pistas dadas, deduce cuánto vale el primer símbolo (sumas o restas)',
      'El número de preguntas y el mínimo para superar cambian con la dificultad; necesitas alrededor del 70 % para superar el nivel'
    ]},
  'symbolic_flanker': {
    zh: [
      '一排箭头出现，只看正中间那个的方向',
      '两侧的箭头一律是干扰项，不管它们朝哪边',
      '普通档：16 轮答对 13 轮以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A row of arrows appears — judge only the direction of the middle one',
      'The flanking arrows are pure distraction, whichever way they point',
      'Normal: Get at least 13 of 16 rounds right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Eine Reihe Pfeile erscheint – achte nur auf die Richtung des mittleren',
      'Die Pfeile an den Seiten sind reine Ablenkung, egal wohin sie zeigen',
      'Normal: mindestens 13 von 16 Runden richtig – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Une rangée de flèches apparaît : ne regardez que le sens de celle du milieu',
      'Les flèches latérales sont toutes des leurres, quel que soit leur sens',
      'Normal : au moins 13 manches justes sur 16 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Aparece una fila de flechas; fíjate solo en la dirección de la del centro',
      'Las flechas de los lados son siempre distractores, apunten hacia donde apunten',
      'En Normal: superas el nivel si aciertas al menos 13 de 16 rondas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'task_switching': {
    zh: [
      '同一个刺激，按提示在「判形状」和「判颜色」之间切换',
      '系统会对比「重复同一规则」和「刚切换过」两种情况的反应时',
      '普通档：16 轮答对 12 轮以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'One stimulus, and the prompt makes you switch between judging shape and judging colour',
      'The game compares your reaction time when the rule repeats versus when it just switched',
      'Normal: Get at least 12 of 16 rounds right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Ein und derselbe Reiz – der Hinweis lässt dich zwischen Form und Farbe unterscheiden',
      'Das Spiel vergleicht deine Reaktionszeit, wenn dieselbe Regel bleibt, mit der direkt nach einem Wechsel',
      'Normal: mindestens 12 von 16 Runden richtig – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Un même stimulus, et la consigne vous fait basculer entre juger la forme et juger la couleur',
      'Le jeu compare votre temps de réaction quand la règle se répète et quand elle vient de changer',
      'Normal : au moins 12 manches justes sur 16 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Con el mismo estímulo, cambia según la pista entre «juzgar la forma» y «juzgar el color»',
      'El sistema compara tu tiempo de reacción entre «repetir la misma regla» y «acabar de cambiar»',
      'En Normal: superas el nivel si aciertas al menos 12 de 16 rondas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'trail_making': {
    zh: [
      '要按「1 → A → 2 → B → …」这样数字和字母交替的顺序点格子',
      '一直连到 13 和 L',
      '25 个全部连上、错误不超过 4 次算通关；错第 5 次立即失败'
    ],
    en: [
      'Tap the cells alternating between numbers and letters: 1 → A → 2 → B and so on',
      'Keep going all the way to 13 and L',
      'Connect all 25 with no more than 4 errors to clear it; a fifth error ends it at once'
    ]
  ,
    de: [
      'Tippe die Felder abwechselnd nach Zahlen und Buchstaben an: 1 → A → 2 → B → …',
      'Das geht bis 13 und L',
      'Alle 25 verbinden, mit höchstens 4 Fehlern – dann ist das Level geschafft; der 5. Fehler beendet es sofort'
    ],
    fr: [
      'Touchez les cases en alternant chiffres et lettres : 1 → A → 2 → B, et ainsi de suite',
      'Continuez jusqu\'à 13 et L',
      'Reliez les 25 avec 4 erreurs au maximum pour valider le niveau ; à la 5e erreur, vous échouez sur-le-champ'
    ],
    es: [
      'Toca las casillas siguiendo el orden alterno «1 → A → 2 → B → …»',
      'Continúa hasta el 13 y la L',
      'Superas el nivel si conectas las 25 sin más de 4 errores; al 5.º error, pierdes de inmediato'
    ]},
  'visual_crowding_acuity': {
    zh: [
      '只回答正中间那个字母是什么',
      '两侧的干扰字母会越挤越近，越挤越难认',
      '普通档：8 题答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Answer only what the middle letter is',
      'Flanking letters crowd in closer and closer, making it harder to read',
      'Normal: Get at least 6 of 8 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Antworte nur, welcher Buchstabe in der Mitte steht',
      'Die Buchstaben an den Seiten rücken immer näher heran – je enger, desto schwerer zu lesen',
      'Normal: mindestens 6 von 8 richtig – dann ist das Level geschafft; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Répondez seulement ceci : quelle est la lettre du milieu ?',
      'Les lettres latérales se resserrent de plus en plus près, et plus elles se serrent, plus c\'est dur à lire',
      'Normal : au moins 6 bonnes réponses sur 8 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Responde solo qué letra hay justo en el centro',
      'Las letras distractoras de los lados se van juntando cada vez más, y cuanto más juntas, más difícil es distinguirlas',
      'En Normal: superas el nivel si aciertas al menos 6 de 8 preguntas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'visual_search': {
    zh: [
      '满屏干扰项里，有一个跟其他都不一样',
      '一眼把它找出来点掉',
      '普通档：8 局里找出 6 个以上算通关；每局 8 秒，点错罚 1.2 秒；题数与通关线随难度变化'
    ],
    en: [
      'Among a screenful of distractors, one stands out',
      'Spot it and tap it',
      'Normal: Clear at least 6 of 8 rounds; each gives 8 seconds, and a wrong tap costs 1.2; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Auf einem Bildschirm voller Ablenkungen ist eines anders als alle anderen',
      'Finde es auf einen Blick und tippe es an',
      'Normal: mindestens 6 von 8 Runden finden – dann ist das Level geschafft; jede Runde gibt 8 Sekunden, ein Fehltipp kostet 1.2 Sekunden; Anzahl der Aufgaben und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Dans un écran plein de leurres, un seul élément ne ressemble pas aux autres',
      'Repérez-le d\'un coup d\'œil et touchez-le',
      'Normal : en trouver au moins 6 sur 8 manches pour valider le niveau ; chaque manche dure 8 secondes et une mauvaise frappe coûte 1.2 seconde ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'En una pantalla llena de distractores hay uno diferente de los demás',
      'Encúentralo de un vistazo y tócalo',
      'En Normal: superas el nivel si encuentras el objetivo en al menos 6 de 8 rondas; cada ronda dura 8 segundos y un toque erróneo resta 1,2 segundos; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'visual_search_conjunction': {
    zh: [
      '目标要「形状 + 颜色」两个特征同时对上',
      '干扰项各自只占其中一个 —— 所以只看一样会找错',
      '普通档：6 局里找对 5 局以上算通关；每局 9 秒，点错罚 1.5 秒；题数与通关线随难度变化'
    ],
    en: [
      'The target must match on BOTH shape and colour',
      'Each distractor matches only one of the two, so watching a single feature misleads you',
      'Normal: Clear at least 5 of 6 rounds; each gives 9 seconds, and a wrong tap costs 1.5; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Das Ziel muss bei beiden Merkmalen gleichzeitig passen: Form und Farbe',
      'Jeder Ablenker erfüllt nur eines von beiden – achtest du nur auf eins, greifst du daneben',
      'Auf Normal: mindestens 5 von 6 Runden richtig, dann ist das Level geschafft; jede Runde gibt 9 Sekunden, ein Fehltipp kostet 1.5 Sekunden; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      'L\'objectif : réunir « forme + couleur », les deux traits à la fois',
      'Chaque distracteur ne partage qu\'un seul des deux traits — s\'en tenir à un seul vous fait tromper de cible',
      'Normal : réussir au moins 5 manches sur 6 pour valider ; 9 secondes par manche, une erreur coûte 1.5 seconde ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      'El objetivo debe coincidir en «forma + color» a la vez',
      'Los distractores solo comparten una de las dos características, así que si miras solo una, te equivocarás',
      'En Normal: superas el nivel si aciertas al menos 5 de 6 rondas; cada ronda dura 9 segundos y un toque erróneo resta 1,5 segundos; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'wisconsin_card_sorting': {
    zh: [
      '按一条隐藏的规则把卡片归堆',
      '规则藏在「颜色 / 形状 / 数量」三者之一，参考堆的三个特征正好对应三张卡片',
      '连续答对 4 次之后，规则会悄悄换掉 —— 要跟着改'
    ],
    en: [
      'Sort cards into piles following a hidden rule',
      'The rule is one of colour, shape or number, and the three reference piles each show one of them',
      'After four correct in a row the rule silently changes — you must follow it'
    ]
  ,
    de: [
      'Sortiere die Karten nach einer versteckten Regel in Stapel',
      'Die Regel steckt in einem von drei Merkmalen – Farbe, Form oder Anzahl –, und die drei Referenzstapel zeigen genau je eines davon',
      'Nach 4 richtigen Antworten in Folge wechselt die Regel still und leise – du musst mitgehen'
    ],
    fr: [
      'Triez les cartes en piles selon une règle cachée',
      'La règle est l\'une des trois — couleur, forme ou nombre — et les trois piles de référence en montrent chacune une',
      'Après 4 bonnes réponses d\'affilée, la règle change sans prévenir — il faut suivre'
    ],
    es: [
      'Clasifica las cartas en montones según una regla oculta',
      'La regla es una de estas tres: «color / forma / cantidad»; los tres rasgos de los montones de referencia corresponden justo a tres cartas',
      'Tras 4 aciertos seguidos, la regla cambia sin avisar: adáptate'
    ]},
  'word_pair_associate_memory': {
    zh: [
      '先记住 6 组词对',
      '之后给出一个词，凭记忆选出它的搭档',
      '普通档：6 题答对 5 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'First memorise six word pairs',
      'Then a word appears, and you pick its partner from memory',
      'Normal: Get at least 5 of 6 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Merke dir zuerst 6 Wortpaare',
      'Danach erscheint ein Wort, und du wählst seinen Partner aus dem Gedächtnis',
      'Auf Normal: mindestens 5 von 6 richtig, dann ist das Level geschafft; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      'Mémorisez d\'abord 6 paires de mots',
      'Ensuite un mot s\'affiche : choisissez son partenaire de mémoire',
      'Normal : au moins 5 bonnes réponses sur 6 pour valider ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      'Memoriza primero 6 parejas de palabras',
      'Después te dan una palabra; elige de memoria su pareja',
      'En Normal: superas el nivel si aciertas al menos 5 de 6 preguntas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'affix_factory': {
    zh: [
      '屏幕给出一个词根，还有中文释义',
      '给词根接上正确的词缀（前缀或后缀），造出符合释义的那个单词',
      '普通档：8 题答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A root and its Chinese meaning appear',
      'Attach the right affix — prefix or suffix — to build the word that matches the meaning',
      'Normal: Get at least 6 of 8 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheint eine Wortwurzel samt chinesischer Bedeutung',
      'Setze die richtige Wortbildungseinheit an die Wurzel – Präfix oder Suffix – und bilde so das Wort, das zur Bedeutung passt',
      'Auf Normal: mindestens 6 von 8 richtig, dann ist das Level geschafft; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      'L\'écran affiche une racine, plus sa définition en chinois',
      'Ajoutez la bonne affixe — préfixe ou suffixe — pour former le mot qui correspond à la définition',
      'Normal : au moins 6 bonnes réponses sur 8 pour valider ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      'La pantalla muestra una raíz y su significado en chino',
      'Añade a la raíz el afijo correcto (prefijo o sufijo) para formar la palabra que corresponde al significado',
      'En Normal: superas el nivel si aciertas al menos 6 de 8 preguntas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'anagram_definition': {
    zh: [
      '屏幕给出一个中文释义',
      '按顺序点字母，把对应的单词拼出来',
      '6 题答对 4 题以上算通关；每题有倒计时，点错罚 3 秒'
    ],
    en: [
      'A Chinese definition appears',
      'Tap the letters in order to spell the matching word',
      'Get at least 4 of 6 right to clear it; each has a timer and a wrong tap costs 3 seconds'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheint eine chinesische Bedeutung',
      'Tippe die Buchstaben der Reihe nach an und buchstabiere so das passende Wort',
      'Mit mindestens 4 von 6 richtig ist das Level geschafft; jede Frage hat einen Countdown, ein Fehltipp kostet 3 Sekunden'
    ],
    fr: [
      'L\'écran affiche une définition en chinois',
      'Touchez les lettres dans l\'ordre pour épeler le mot correspondant',
      'Au moins 4 bonnes réponses sur 6 pour valider ; chaque question a un compte à rebours et une erreur coûte 3 secondes'
    ],
    es: [
      'La pantalla muestra el significado en chino de una palabra',
      'Toca las letras en orden para escribir la palabra correspondiente',
      'Superas el nivel si aciertas al menos 4 de 6 preguntas; cada pregunta tiene cuenta atrás y un toque erróneo resta 3 segundos'
    ]},
  'category_fluency': {
    zh: [
      '限时列举同一类别的词',
      '打字输入后回车提交 —— 重复的和词库外的不算分',
      '4 个类别一共列出 8 个有效词以上算通关'
    ],
    en: [
      'List words from a given category before time runs out',
      'Type each one and press enter — duplicates and words outside the list do not count',
      'List at least 8 valid words across 4 categories to clear it'
    ]
  ,
    de: [
      'Zähle gegen die Uhr Wörter einer und derselben Kategorie auf',
      'Tippe jedes ein und bestätige mit Enter – Doppelte und Wörter außerhalb des Wortschatzes zählen nicht',
      'Mindestens 8 gültige Wörter über 4 Kategorien hinweg, dann ist das Level geschafft'
    ],
    fr: [
      'Citez des mots d\'une même catégorie avant la fin du temps',
      'Tapez chaque mot puis appuyez sur Entrée — les doublons et les mots hors liste ne comptent pas',
      'Au moins 8 mots valides répartis sur 4 catégories pour valider'
    ],
    es: [
      'Enumera palabras de una misma categoría dentro del tiempo límite',
      'Escríbelas y pulsa Intro para enviarlas; las repetidas y las que no están en el diccionario no puntúan',
      'Superas el nivel si reúnes al menos 8 palabras válidas en total entre las 4 categorías'
    ]},
  'chalk_and_talk': {
    zh: [
      '双任务：一边判断词语的类别（说出来），一边等光标踩中 ✦ 时落笔（写下来）',
      '说对 +2、说错 −2；写对 +1、写歪 −1',
      '得分达到本档门槛（随难度 8 / 12 / 16）且成功落笔 3 次以上算通关'
    ],
    en: [
      'Two tasks at once: judging each word’s category (the “talk”), and writing when the cursor crosses the ✦ (the “chalk”)',
      'Right judgment +2, wrong −2; well-placed write +1, mistimed −1',
      'Clear it with a score reaching this difficulty level’s target (8 / 12 / 16) and at least 3 successful writes'
    ]
  ,
    de: [
      'Zwei Aufgaben zugleich: die Kategorie jedes Wortes beurteilen (das „Sagen“) und schreiben, wenn der Zeiger das ✦ trifft (die „Kreide“)',
      'Richtig beurteilt +2, falsch −2; sauber geschrieben +1, daneben −1',
      'Geschafft ist das Level, wenn deine Punktzahl die Grenze dieser Stufe erreicht (je nach Schwierigkeit 8 / 12 / 16) und du mindestens 3-mal erfolgreich geschrieben hast'
    ],
    fr: [
      'Double tâche : juger la catégorie de chaque mot (le « dire ») tout en écrivant au moment où le curseur croise ✦ (la « craie »)',
      'Bonne réponse +2, erreur −2 ; tracé juste +1, tracé raté −1',
      'Validez avec un score atteignant le seuil de ce niveau (8 / 12 / 16) et au moins 3 tracés réussis'
    ],
    es: [
      'Doble tarea: di en voz alta la categoría de cada palabra y, cuando el cursor pise ✦, escribe la palabra',
      'Si aciertas al decirlo, +2; si fallas, −2; si escribes en el momento justo, +1; si te desfasas, −1',
      'Superas el nivel si alcanzas el umbral de esta dificultad (8 / 12 / 16) y escribes bien al menos 3 veces'
    ]},
  'chimp_test': {
    zh: [
      '数字会出现在不同位置上，你先点 1',
      '点下 1 之后所有数字全部隐藏，但你仍要按升序把它们点完',
      '连过本档关数（5 / 7 / 9 关，数字从 4 个加起）算通关；点错扣一条命，命尽即失败'
    ],
    en: [
      'Numbers appear scattered around — start by tapping 1',
      'The moment you tap 1 every number is hidden, yet you must still finish them in ascending order',
      'Clear the level quota (5 / 7 / 9 rounds depending on difficulty, starting from 4 numbers) to win; a wrong tap costs a life, and losing them all fails you'
    ]
  ,
    de: [
      'Die Zahlen erscheinen an verschiedenen Stellen – fang mit der 1 an',
      'Sobald du die 1 antippst, werden alle Zahlen verdeckt, doch du musst sie trotzdem in aufsteigender Reihenfolge antippen',
      'Schaffst du die Runden dieser Stufe in Folge (5 / 7 / 9, beginnend mit 4 Zahlen), ist das Level geschafft; ein Fehltipp kostet ein Leben, sind alle weg, ist das Level verloren'
    ],
    fr: [
      'Les chiffres apparaissent à des endroits différents — commencez par toucher 1',
      'Dès que vous touchez 1, tous les chiffres sont masqués, mais vous devez encore les toucher dans l\'ordre croissant',
      'Réussissez le quota de manches de ce niveau (5 / 7 / 9 manches, en partant de 4 chiffres) pour valider ; une erreur coûte une vie, et à court de vies c\'est perdu'
    ],
    es: [
      'Los números aparecen en posiciones distintas; toca primero el 1',
      'En cuanto toques el 1, todos los números se ocultan, pero aun así debes tocarlos en orden ascendente',
      'Superas el nivel si completas todos los niveles de esta dificultad (5 / 7 / 9 niveles, empezando con 4 números); un fallo te quita una vida y, si te quedas sin vidas, pierdes'
    ]},
  'cognate_catch': {
    zh: [
      '屏幕给出一对词',
      '判断它们是否同源（是否来自同一个古词根）',
      '普通档：12 题答对 8 题以上算通关；每题答完会给一句词源小注；题数与通关线随难度变化'
    ],
    en: [
      'A pair of words appears',
      'Decide whether they are cognates — descended from the same ancient root',
      'Normal: Get at least 8 of 12 right to clear it, and each answer comes with a short etymology note; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheint ein Wortpaar',
      'Entscheide, ob die beiden urverwandt sind – ob sie aus derselben alten Wurzel stammen',
      'Auf Normal: mindestens 8 von 12 richtig, dann ist das Level geschafft; nach jeder Antwort gibt es einen kurzen Hinweis zur Herkunft; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      'L\'écran affiche une paire de mots',
      'Décidez s\'ils sont apparentés — s\'ils viennent de la même racine ancienne',
      'Normal : au moins 8 bonnes réponses sur 12 pour valider ; chaque réponse s\'accompagne d\'une courte note étymologique ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      'La pantalla muestra un par de palabras',
      'Decide si son cognadas, es decir, si vienen de la misma raíz antigua',
      'En Normal: superas el nivel si aciertas al menos 8 de 12 preguntas; tras cada respuesta verás una breve nota etimológica; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'consonant_reconstruct': {
    zh: [
      '单词里的元音全部被挖成下划线',
      '靠剩下的辅音骨架加上中文提示，把整个词还原出来',
      '6 个词全部还原算通关；答错或跳过扣一条命，命尽即失败'
    ],
    en: [
      'Every vowel in the word is replaced by an underscore',
      'Use the consonant skeleton and the Chinese hint to rebuild the whole word',
      'Restore all 6 words to clear it; a wrong answer or a skip costs a life, and losing them all fails you'
    ]
  ,
    de: [
      'Alle Vokale des Wortes sind zu Unterstrichen ausgehöhlt',
      'Baue aus dem übrigen Konsonantengerüst und dem chinesischen Hinweis das ganze Wort wieder auf',
      'Alle 6 Wörter wiederherstellen, dann ist das Level geschafft; eine falsche Antwort oder ein Überspringen kostet ein Leben, sind alle weg, ist das Level verloren'
    ],
    fr: [
      'Toutes les voyelles du mot sont remplacées par des tirets bas',
      'À l\'aide du squelette de consonnes et de l\'indice en chinois, reconstituez le mot entier',
      'Reconstituez les 6 mots pour valider ; une erreur ou un passage coûte une vie, et à court de vies c\'est perdu'
    ],
    es: [
      'Las vocales de la palabra se sustituyen por guiones bajos',
      'Con el esqueleto de consonantes que queda y una pista en chino, reconstruye la palabra completa',
      'Superas el nivel si reconstruyes las 6 palabras; cada error o salto te quita una vida y, si te quedas sin vidas, pierdes'
    ]},
  'context_clues': {
    zh: [
      '读一句英文例句',
      '从语境推断其中生词的意思，四选一',
      '普通档：10 题答对 8 题以上算通关；错 3 次即失败；题数与通关线随难度变化'
    ],
    en: [
      'Read an English example sentence',
      'Infer the meaning of the unfamiliar word from context — four choices',
      'Normal: Get at least 8 of 10 right to clear it; three wrong answers and you fail; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Lies einen englischen Beispielsatz',
      'Erschließe aus dem Kontext die Bedeutung des unbekannten Wortes – vier Möglichkeiten',
      'Auf Normal: mindestens 8 von 10 richtig, dann ist das Level geschafft; 3 Fehler und es ist verloren; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      'Lisez une phrase d\'exemple en anglais',
      'Déduisez le sens du mot inconnu d\'après le contexte — quatre choix',
      'Normal : au moins 8 bonnes réponses sur 10 pour valider ; 3 erreurs et c\'est perdu ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      'Lee una frase de ejemplo en inglés',
      'Deduce por el contexto el significado de la palabra desconocida; elige una de las cuatro opciones',
      'En Normal: superas el nivel si aciertas al menos 8 de 10 preguntas; si fallas 3, pierdes; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'conundrum_anagram': {
    zh: [
      '读一则英文谜面，猜出一个单词',
      '卡住可以看字母乱序（anagram）当提示',
      '普通档：6 则谜语猜中 5 则以上算通关；错 3 次或一直放弃即失败；题数与通关线随难度变化'
    ],
    en: [
      'Read an English riddle and guess the word it describes',
      'Stuck? Reveal the anagram as a hint',
      'Normal: Solve at least 5 of 6 riddles to clear it; three mistakes or giving up repeatedly fails you; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Lies ein englisches Rätsel und errate das gesuchte Wort',
      'Hängst du fest, kannst du die Buchstabenverdrehung (Anagramm) als Hinweis zeigen lassen',
      'Auf Normal: mindestens 5 von 6 Rätseln lösen, dann ist das Level geschafft; 3 Fehler oder ständiges Aufgeben und es ist verloren; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      'Lisez une devinette en anglais et trouvez le mot qu\'elle décrit',
      'Bloqué ? Révélez l\'anagramme comme indice',
      'Normal : au moins 5 devinettes résolues sur 6 pour valider ; 3 erreurs ou abandonner sans arrêt et c\'est perdu ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      'Lee un acertijo en inglés y adivina una palabra',
      'Si te atascas, puedes ver las letras desordenadas (anagrama) como pista',
      'En Normal: superas el nivel si aciertas al menos 5 de 6 acertijos; si fallas 3 veces o te rindes repetidamente, pierdes; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'crossword': {
    zh: [
      '5×5 的迷你填字，按线索从词库里挑词',
      '逐个填满每一行',
      '秘密在于：前五个词横着和竖着都成词（词方阵）'
    ],
    en: [
      'A 5×5 mini crossword — pick words from the bank to match the clues',
      'Fill the rows one at a time',
      'The secret: the first five words read as words both across and down, forming a word square'
    ]
  ,
    de: [
      'Ein Mini-Kreuzworträtsel 5×5 – wähle die Wörter aus dem Vorrat passend zu den Hinweisen',
      'Fülle die Zeilen eine nach der anderen',
      'Das Geheimnis: Die ersten fünf Wörter ergeben waagerecht und senkrecht jeweils Wörter (ein Wortquadrat)'
    ],
    fr: [
      'Un mini mots croisés 5×5 — choisissez les mots de la réserve pour correspondre aux indices',
      'Remplissez les lignes une par une',
      'Le secret : les cinq premiers mots se lisent à l\'horizontale comme à la verticale et forment un carré de mots'
    ],
    es: [
      'Un minicrucigrama de 5×5; elige palabras del diccionario según las pistas',
      'Rellena cada fila una a una',
      'El secreto: las cinco primeras palabras se leen tanto en horizontal como en vertical (un cuadrado de palabras)'
    ]},
  'cryptogram': {
    zh: [
      '整段文字被凯撒位移加密（每个字母平移若干位）',
      '靠已经揭出来的明文映射，把剩下的密文还原',
      '普通档：8 关解出 6 关以上算通关；错 3 次即失败；每揭一条「密文→明文」映射扣 30 分；题数与通关线随难度变化'
    ],
    en: [
      'The text is Caesar-shifted — every letter moved along the alphabet by the same amount',
      'Use the plaintext mappings you have already found to decode the rest',
      'Normal: Solve at least 6 of 8 rounds to clear it; three mistakes fail you, and each revealed cipher-to-plain pair costs 30 points; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Der ganze Text ist mit einer Cäsar-Verschiebung verschlüsselt – jeder Buchstabe ist um dieselbe Zahl im Alphabet gerückt',
      'Nutze die schon aufgedeckten Klartext-Zuordnungen, um den Rest des Geheimtextes zu entschlüsseln',
      'Auf Normal: mindestens 6 von 8 Runden lösen, dann ist das Level geschafft; 3 Fehler und es ist verloren; jede aufgedeckte Zuordnung „Geheimtext→Klartext“ kostet 30 Punkte; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      'Le texte est chiffré par décalage de César — chaque lettre est déplacée du même nombre de rangs',
      'Utilisez les correspondances déjà déchiffrées pour décoder le reste',
      'Normal : au moins 6 manches résolues sur 8 pour valider ; 3 erreurs et c\'est perdu ; chaque correspondance « chiffré → clair » révélée coûte 30 points ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      'Todo el texto está cifrado con un desplazamiento César (cada letra se mueve varias posiciones)',
      'Usando las correspondencias ya reveladas entre texto cifrado y texto claro, descifra el resto',
      'En Normal: superas el nivel si resuelves al menos 6 de 8 niveles; si fallas 3, pierdes; cada correspondencia «cifrado → claro» que reveles resta 30 puntos; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'definition_dash': {
    zh: [
      '限时选释义，整局 60 秒',
      '答得越快分越高，答完立刻换下一题',
      '普通档：答对 8 题以上算通关；错 3 次或时间耗尽即失败；题数与通关线随难度变化'
    ],
    en: [
      'Pick the right definition against a 60-second clock',
      'The faster you answer the more you score, and the next question comes straight away',
      'Normal: Get at least 8 right to clear it; three mistakes or running out of time fails you; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Wähle die richtige Bedeutung gegen die Uhr – die ganze Runde dauert 60 Sekunden',
      'Je schneller du antwortest, desto mehr Punkte; ist eine Frage durch, kommt sofort die nächste',
      'Auf Normal: mindestens 8 richtig, dann ist das Level geschafft; 3 Fehler oder abgelaufene Zeit und es ist verloren; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      'Choisissez la bonne définition contre une horloge de 60 secondes',
      'Plus vous répondez vite, plus vous marquez de points, et la question suivante enchaîne aussitôt',
      'Normal : au moins 8 bonnes réponses pour valider ; 3 erreurs ou le temps écoulé et c\'est perdu ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      'Elige la definición contrarreloj: la partida entera dura 60 segundos',
      'Cuanto más rápido respondas, más puntos; al responder pasa de inmediato a la siguiente pregunta',
      'En Normal: superas el nivel si aciertas al menos 8 preguntas; si fallas 3 o se acaba el tiempo, pierdes; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'etymology_origin': {
    zh: [
      '屏幕给出一个英语单词',
      '猜它当初借自哪一门语言',
      '60 秒内答对 8 题以上算通关；答错扣 3 秒，错满 4 次判负'
    ],
    en: [
      'An English word appears',
      'Guess which language it was borrowed from',
      'Get at least 8 right within 60 seconds; a wrong answer costs 3 seconds, and four of them fail you'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheint ein englisches Wort',
      'Rate, aus welcher Sprache es ursprünglich entlehnt wurde',
      'Mindestens 8 richtige innerhalb von 60 Sekunden, dann ist das Level geschafft; eine falsche Antwort kostet 3 Sekunden, 4 Fehler und du verlierst'
    ],
    fr: [
      'L\'écran affiche un mot anglais',
      'Devinez de quelle langue il a été emprunté à l\'origine',
      'Au moins 8 bonnes réponses en 60 secondes pour valider ; une erreur coûte 3 secondes, et 4 erreurs font perdre'
    ],
    es: [
      'La pantalla muestra una palabra en inglés',
      'Adivina de qué lengua se tomó prestada',
      'Superas el nivel si aciertas al menos 8 preguntas en 60 segundos; cada error resta 3 segundos y con 4 errores pierdes'
    ]},
  'etymon_oddball': {
    zh: [
      '屏幕给出四个词',
      '挑出那个「词根不属于同一族」的异类',
      '轮数随难度变化（普通 8 轮）；答对约六成算通关'
    ],
    en: [
      'Four words appear',
      'Pick the odd one out — the one whose root belongs to a different family',
      'The number of rounds scales with difficulty (8 on Normal); get about six in ten right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheinen vier Wörter',
      'Finde den Ausreißer – das Wort, dessen Wurzel nicht zur selben Familie gehört',
      'Die Rundenzahl hängt vom Schwierigkeitsgrad ab (auf Normal 8); etwa sechs von zehn richtig, dann ist das Level geschafft'
    ],
    fr: [
      'L\'écran affiche quatre mots',
      'Repérez l\'intrus — celui dont la racine n\'appartient pas à la même famille',
      'Le nombre de manches varie selon le niveau (8 en normal) ; environ six bonnes réponses sur dix pour valider'
    ],
    es: [
      'La pantalla muestra cuatro palabras',
      'Elige la que no pertenece a la misma familia de raíces',
      'El número de rondas cambia con la dificultad (8 en Normal); superas el nivel si aciertas alrededor del 60 %'
    ]},
  'find_word': {
    zh: [
      '6×6 的字母盘里藏着词库中的单词',
      '按顺序连点字母，把它们拼出来',
      '60 秒内找出 5 个以上算通关'
    ],
    en: [
      'Words from the bank are hidden in a 6×6 letter grid',
      'Tap letters in sequence to spell them out',
      'Find at least 5 within 60 seconds to clear it'
    ]
  ,
    de: [
      'Im 6×6-Buchstabenfeld verstecken sich Wörter aus dem Vorrat',
      'Tippe die Buchstaben der Reihe nach an und buchstabiere sie so aus',
      'Mindestens 5 innerhalb von 60 Sekunden finden, dann ist das Level geschafft'
    ],
    fr: [
      'Des mots de la réserve sont cachés dans une grille de lettres 6×6',
      'Touchez les lettres dans l\'ordre pour les épeler',
      'Trouvez au moins 5 mots en 60 secondes pour valider'
    ],
    es: [
      'En un tablero de letras de 6×6 hay palabras escondidas del diccionario',
      'Toca las letras en orden para formarlas',
      'Superas el nivel si encuentras al menos 5 en 60 segundos'
    ]},
  'grammar_police': {
    zh: [
      '每句里有一个词用错了',
      '把它挑出来；如果这句话本身没错，就点「无错误」',
      '8 题答对 5 题以上算通关；点错罚 3 秒'
    ],
    en: [
      'Each sentence contains one wrongly used word',
      'Pick it out — or tap “no error” if the sentence is actually fine',
      'Get at least 5 of 8 right to clear it; a wrong tap costs 3 seconds'
    ]
  ,
    de: [
      'In jedem Satz ist ein Wort falsch verwendet',
      'Finde es heraus; wenn der Satz selbst in Ordnung ist, tippe auf „Kein Fehler“',
      'Mindestens 5 von 8 richtig, dann ist das Level geschafft; ein Fehltipp kostet 3 Sekunden'
    ],
    fr: [
      'Chaque phrase contient un mot mal employé',
      'Repérez-le — ou touchez « aucune erreur » si la phrase est correcte',
      'Au moins 5 bonnes réponses sur 8 pour valider ; une erreur coûte 3 secondes'
    ],
    es: [
      'Cada frase tiene una palabra mal usada',
      'Señálala; si la frase no tiene ningún error, toca «Sin errores»',
      'Superas el nivel si aciertas al menos 5 de 8 preguntas; un toque erróneo resta 3 segundos'
    ]},
  'grammar_sort': {
    zh: [
      '给出一批单词',
      '把它们分进「名词 / 动词 / 形容词 / 副词」四个桶里',
      '普通档：16 个词里正确分类 12 个以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A batch of words appears',
      'Sort each into one of four buckets: noun, verb, adjective or adverb',
      'Normal: Classify at least 12 of the 16 correctly to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Eine Reihe von Wörtern erscheint',
      'Sortiere sie in vier Eimer: Substantiv / Verb / Adjektiv / Adverb',
      'Auf Normal: mindestens 12 von 16 richtig einordnen, dann ist das Level geschafft; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      'Une série de mots s\'affiche',
      'Classez chacun dans l\'un des quatre bacs : nom, verbe, adjectif ou adverbe',
      'Normal : au moins 12 mots bien classés sur 16 pour valider ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      'Te dan un grupo de palabras',
      'Clasifícalas en cuatro cajas: «sustantivo / verbo / adjetivo / adverbio»',
      'En Normal: superas el nivel si clasificas bien al menos 12 de 16 palabras; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'letter_bridge': {
    zh: [
      '单词缺了一个字母',
      '从四个候选里把缺的那个补上',
      '8 题答对 5 题以上算通关；点错罚 2 秒'
    ],
    en: [
      'A word is missing one letter',
      'Pick the missing letter from four candidates',
      'Get at least 5 of 8 right to clear it; a wrong tap costs 2 seconds'
    ]
  ,
    de: [
      'Einem Wort fehlt ein Buchstabe',
      'Wähle den fehlenden aus vier Kandidaten',
      'Mindestens 5 von 8 richtig, dann ist das Level geschafft; ein Fehltipp kostet 2 Sekunden'
    ],
    fr: [
      'Il manque une lettre à un mot',
      'Choisissez la lettre manquante parmi quatre candidats',
      'Au moins 5 bonnes réponses sur 8 pour valider ; une erreur coûte 2 secondes'
    ],
    es: [
      'A una palabra le falta una letra',
      'Elige entre las cuatro opciones la letra que falta',
      'Superas el nivel si aciertas al menos 5 de 8 preguntas; un toque erróneo resta 2 segundos'
    ]},
  'letter_cancellation': {
    zh: [
      '字母盘里散布着指定的目标字母',
      '把它们一个个划掉；漏点会扣剩余时间，点错直接罚 3 秒',
      '划满 3 盘算通关'
    ],
    en: [
      'Target letters are scattered through a letter grid',
      'Cross them out one by one; missed ones drain your clock and a wrong tap costs 3 seconds outright',
      'Complete 3 grids to clear it'
    ]
  ,
    de: [
      'Im Buchstabenfeld sind die gesuchten Zielbuchstaben verstreut',
      'Streiche sie einen nach dem anderen weg; Übersehene zehren an der Restzeit, ein Fehltipp kostet glatt 3 Sekunden',
      '3 Felder vollständig abstreichen, dann ist das Level geschafft'
    ],
    fr: [
      'Les lettres cibles sont dispersées dans une grille de lettres',
      'Rayez-les une par une ; ce que vous manquez entame le temps restant et un mauvais toucher coûte 3 secondes',
      'Complétez 3 grilles pour valider'
    ],
    es: [
      'En el tablero de letras hay letras objetivo repartidas',
      'Táchalas una a una; si se te pasa alguna, pierdes tiempo restante, y un toque erróneo resta 3 segundos',
      'Superas el nivel si completas 3 tableros'
    ]},
  'letter_frequency_scan': {
    zh: [
      '屏幕上一串字母',
      '数出某个字母在其中出现了几次',
      '8 题答对 5 题以上算通关'
    ],
    en: [
      'A string of letters appears',
      'Count how many times a particular letter occurs in it',
      'Get at least 5 of 8 right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm steht eine Reihe von Buchstaben',
      'Zähle, wie oft ein bestimmter Buchstabe darin vorkommt',
      'Mindestens 5 von 8 richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Une suite de lettres s\'affiche',
      'Comptez combien de fois une lettre donnée y apparaît',
      'Au moins 5 bonnes réponses sur 8 pour valider'
    ],
    es: [
      'En la pantalla hay una serie de letras',
      'Cuenta cuántas veces aparece una letra concreta',
      'Superas el nivel si aciertas al menos 5 de 8 preguntas'
    ]},
  'letter_grid_swapper': {
    zh: [
      '3×3 的格子里排着一组字母',
      '点两个字母就能交换它们的位置',
      '把每一行都排成目标单词算通关；步数用尽就失败'
    ],
    en: [
      'A 3×3 grid holds a set of letters',
      'Tap two letters to swap their positions',
      'Arrange every row into the target word to clear it; run out of moves and you fail'
    ]
  ,
    de: [
      'In einem 3×3-Raster stehen Buchstaben',
      'Tippe zwei Buchstaben an, um ihre Plätze zu tauschen',
      'Bringe jede Zeile in das Zielwort, dann ist das Level geschafft; sind die Züge aufgebraucht, ist es verloren'
    ],
    fr: [
      'Une grille 3×3 contient un jeu de lettres',
      'Touchez deux lettres pour échanger leurs positions',
      'Rangez chaque ligne en mot cible pour valider ; à court de coups, c\'est perdu'
    ],
    es: [
      'En una cuadrícula de 3×3 hay un grupo de letras',
      'Toca dos letras para intercambiar sus posiciones',
      'Superas el nivel si ordenas cada fila para formar la palabra objetivo; si te quedas sin jugadas, pierdes'
    ]},
  'missing_vowels': {
    zh: [
      '单词里的元音全部被挖空',
      '按顺序把它们补回去',
      '题数与通关线随难度变化（约七成）算通关'
    ],
    en: [
      'Every vowel in the word has been removed',
      'Put them back in the right order',
      'The question count and pass line scale with difficulty (about 70%)'
    ]
  ,
    de: [
      'Alle Vokale des Wortes sind herausgenommen',
      'Setze sie in der richtigen Reihenfolge wieder ein',
      'Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad (etwa sieben von zehn), dann ist das Level geschafft'
    ],
    fr: [
      'Toutes les voyelles du mot ont été retirées',
      'Remettez-les dans le bon ordre',
      'Le nombre de questions et le seuil de réussite varient selon le niveau (environ 70 %)'
    ],
    es: [
      'Las vocales de la palabra han desaparecido',
      'Rellénalas en orden',
      'El número de preguntas y el mínimo para superar cambian con la dificultad; necesitas alrededor del 70 % para superar el nivel'
    ]},
  'one_letter_shift': {
    zh: [
      '两个单词只差一个字母',
      '限时点出需要换掉的那一位',
      '8 题答对 5 题以上算通关'
    ],
    en: [
      'Two words differ by a single letter',
      'Tap the position that needs changing before time runs out',
      'Get at least 5 of 8 right to clear it'
    ]
  ,
    de: [
      'Zwei Wörter unterscheiden sich in genau einem Buchstaben',
      'Tippe gegen die Uhr die Stelle an, die ausgetauscht werden muss',
      'Mindestens 5 von 8 richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Deux mots ne diffèrent que par une seule lettre',
      'Touchez la position à changer avant la fin du temps',
      'Au moins 5 bonnes réponses sur 8 pour valider'
    ],
    es: [
      'Dos palabras se diferencian en una sola letra',
      'Señala contrarreloj la posición que hay que cambiar',
      'Superas el nivel si aciertas al menos 5 de 8 preguntas'
    ]},
  'oxymoron_hunt': {
    zh: [
      '屏幕给出四个搭配',
      '挑出那个自相矛盾的（比如「震耳欲聋的沉默」）',
      '6 题答对 4 题以上算通关'
    ],
    en: [
      'Four phrases appear',
      'Pick the self-contradictory one — like “deafening silence”',
      'Get at least 4 of 6 right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheinen vier Wortverbindungen',
      'Wähle die in sich widersprüchliche – etwa „ohrenbetäubende Stille“',
      'Mindestens 4 von 6 richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Quatre expressions s\'affichent',
      'Repérez celle qui se contredit — comme « un silence assourdissant »',
      'Au moins 4 bonnes réponses sur 6 pour valider'
    ],
    es: [
      'La pantalla muestra cuatro combinaciones de palabras',
      'Elige la que es contradictoria en sí misma (por ejemplo, «silencio ensordecedor»)',
      'Superas el nivel si aciertas al menos 4 de 6 preguntas'
    ]},
  'palindrome_builder': {
    zh: [
      '屏幕给出一组字母',
      '用它们摆出一个回文（正着读和倒着读一样）',
      '6 题解出 4 题以上算通关'
    ],
    en: [
      'A set of letters is given',
      'Arrange them into a palindrome — one that reads the same backwards',
      'Solve at least 4 of 6 to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheint ein Satz Buchstaben',
      'Lege daraus ein Palindrom – vorwärts wie rückwärts gelesen dasselbe',
      'Mindestens 4 von 6 lösen, dann ist das Level geschafft'
    ],
    fr: [
      'Un jeu de lettres est donné',
      'Disposez-les pour former un palindrome — qui se lit pareil dans les deux sens',
      'Au moins 4 bonnes réponses sur 6 pour valider'
    ],
    es: [
      'La pantalla muestra un grupo de letras',
      'Con ellas forma un palíndromo (que se lee igual al derecho y al revés)',
      'Superas el nivel si resuelves al menos 4 de 6 preguntas'
    ]},
  'pangram_sprint': {
    zh: [
      '一个全字母句被抠掉了几个字母',
      '从 A 到 Z 里挑出缺的那些补回去',
      '6 题答对 4 题以上算通关'
    ],
    en: [
      'A pangram has several letters removed',
      'Pick the missing ones from A to Z to restore it',
      'Get at least 4 of 6 right to clear it'
    ]
  ,
    de: [
      'Aus einem Pangram (einem Satz mit allen Buchstaben) wurden einige Buchstaben herausgenommen',
      'Wähle die fehlenden von A bis Z und setze sie wieder ein',
      'Mindestens 4 von 6 richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Un pangramme a perdu plusieurs lettres',
      'Choisissez les lettres manquantes de A à Z pour le restaurer',
      'Au moins 4 bonnes réponses sur 6 pour valider'
    ],
    es: [
      'A un pangrama le faltan varias letras',
      'Elige de la A a la Z las que faltan y colócalas',
      'Superas el nivel si aciertas al menos 4 de 6 preguntas'
    ]},
  'portmanteau_split': {
    zh: [
      '屏幕给出一个混合词（比如 brunch）',
      '选出它是由哪两个词拼成的',
      '6 题答对 4 题以上算通关'
    ],
    en: [
      'A portmanteau word appears, like brunch',
      'Pick the two words it was blended from',
      'Get at least 4 of 6 right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheint ein Kofferwort (etwa brunch)',
      'Wähle die zwei Wörter, aus denen es zusammengesetzt ist',
      'Mindestens 4 von 6 richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Un mot-valise s\'affiche, par exemple brunch',
      'Choisissez les deux mots dont il est formé',
      'Au moins 4 bonnes réponses sur 6 pour valider'
    ],
    es: [
      'La pantalla muestra una palabra fusionada (por ejemplo, brunch)',
      'Elige de qué dos palabras está formada',
      'Superas el nivel si aciertas al menos 4 de 6 preguntas'
    ]},
  'rhyme_master': {
    zh: [
      '屏幕给出一个目标词',
      '四选一，挑出跟它押韵的那个词',
      '题数随难度变化（普通 8 题）；答对约七成五算通关'
    ],
    en: [
      'A target word appears',
      'Pick the word among four that rhymes with it',
      'The number of questions scales with difficulty (8 on Normal); get about three quarters right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheint ein Zielwort',
      'Wähle aus vier das Wort, das sich darauf reimt',
      'Die Fragenzahl hängt vom Schwierigkeitsgrad ab (auf Normal 8); etwa drei Viertel richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Un mot cible s\'affiche',
      'Parmi quatre propositions, choisissez le mot qui rime avec lui',
      'Le nombre de questions varie selon le niveau (8 en normal) ; environ trois quarts de bonnes réponses pour valider'
    ],
    es: [
      'La pantalla muestra una palabra objetivo',
      'Elige entre cuatro la palabra que rima con ella',
      'El número de preguntas cambia con la dificultad (8 en Normal); superas el nivel si aciertas alrededor del 75 %'
    ]},
  'semantic_association': {
    zh: [
      '屏幕给出一个线索词',
      '从候选里挑出与它关系最紧密的搭档词',
      '题数随难度（7 / 10 / 13 题），答对约七成算通关'
    ],
    en: [
      'A cue word appears',
      'Pick the candidate most tightly associated with it',
      'The question count depends on difficulty (7 / 10 / 13); get about 70% right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheint ein Hinweiswort',
      'Wähle aus den Kandidaten das Partnerwort, das am engsten damit verbunden ist',
      'Die Fragenzahl hängt vom Schwierigkeitsgrad ab (7 / 10 / 13); etwa sieben von zehn richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Un mot indice s\'affiche',
      'Choisissez parmi les candidats le mot le plus étroitement associé',
      'Le nombre de questions dépend du niveau (7 / 10 / 13) ; environ 70 % de bonnes réponses pour valider'
    ],
    es: [
      'La pantalla muestra una palabra pista',
      'Elige entre las opciones la palabra asociada más cercana',
      'El número de preguntas cambia con la dificultad (7 / 10 / 13); superas el nivel si aciertas alrededor del 70 %'
    ]},
  'semantic_distance': {
    zh: [
      '屏幕给出一个锚点词和两个候选词',
      '判断哪一个离锚点词在意思上更近',
      '题数随难度（7 / 10 / 13 题），答对约七成算通关'
    ],
    en: [
      'An anchor word and two candidates appear',
      'Decide which candidate is closer in meaning to the anchor',
      'Get at least 7 of 10 right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheinen ein Ankerwort und zwei Kandidaten',
      'Entscheide, welcher der beiden dem Ankerwort in der Bedeutung näher liegt',
      'Die Fragenzahl hängt vom Schwierigkeitsgrad ab (7 / 10 / 13); etwa sieben von zehn richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Un mot d\'ancrage et deux candidats s\'affichent',
      'Décidez lequel est le plus proche du mot d\'ancrage par le sens',
      'Le nombre de questions varie selon le niveau (7 / 10 / 13) ; environ 70 % de bonnes réponses pour valider'
    ],
    es: [
      'La pantalla muestra una palabra ancla y dos palabras candidatas',
      'Decide cuál está más cerca de la palabra ancla en significado',
      'El número de preguntas cambia con la dificultad (7 / 10 / 13); superas el nivel si aciertas alrededor del 70 %'
    ]},
  'semantic_link': {
    zh: [
      '一条语义链一环扣一环',
      '每次挑出能接上下一环的词',
      '把整条 6 词链接通算通关；生命耗尽即失败'
    ],
    en: [
      'A semantic chain runs link by link',
      'Each time pick the word that connects to the next link',
      'Complete the whole six-word chain to clear it; lose all your lives and you fail'
    ]
  ,
    de: [
      'Eine semantische Kette hängt Glied an Glied',
      'Wähle jedes Mal das Wort, das an das nächste Glied anschließt',
      'Die ganze Kette aus 6 Wörtern verbinden, dann ist das Level geschafft; sind die Leben aufgebraucht, ist es verloren'
    ],
    fr: [
      'Une chaîne sémantique se construit maillon par maillon',
      'À chaque fois, choisissez le mot qui raccorde au maillon suivant',
      'Reliez toute la chaîne de 6 mots pour valider ; à court de vies, c\'est perdu'
    ],
    es: [
      'Una cadena semántica en la que cada eslabón encaja con el siguiente',
      'En cada paso, elige la palabra que continúa la cadena',
      'Superas el nivel si completas toda la cadena de 6 palabras; si te quedas sin vidas, pierdes'
    ]},
  'sentence_unscramble': {
    zh: [
      '6 个单词被打乱了顺序',
      '按正确的语序把它们一个个点回去',
      '普通档：5 句答对 4 句以上算通关；错 3 次就失败；题数与通关线随难度变化'
    ],
    en: [
      'Six words arrive in scrambled order',
      'Tap them back into the correct sentence order',
      'Normal: Get at least 4 of 5 sentences right to clear it; three mistakes and you fail; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      '6 Wörter liegen in falscher Reihenfolge vor',
      'Tippe sie nacheinander in der richtigen Satzstellung wieder auf',
      'Auf Normal: mindestens 4 von 5 Sätzen richtig, dann ist das Level geschafft; 3 Fehler und es ist verloren; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      '6 mots arrivent dans le désordre',
      'Touchez-les pour les remettre dans l\'ordre correct de la phrase',
      'Normal : au moins 4 bonnes phrases sur 5 pour valider ; 3 erreurs et c\'est perdu ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      '6 palabras aparecen desordenadas',
      'Tócalas una a una en el orden correcto de la frase',
      'En Normal: superas el nivel si aciertas al menos 4 de 5 frases; si fallas 3, pierdes; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'silent_letter_search': {
    zh: [
      '一个字母格里藏着一个不发音的字母',
      '把那个不发音的字母点出来',
      '普通档：10 题答对 7 题以上算通关；错 3 次就失败；题数与通关线随难度变化'
    ],
    en: [
      'A silent letter hides somewhere in a grid of letters',
      'Tap the letter that is not pronounced',
      'Normal: Get at least 7 of 10 right to clear it; three mistakes and you fail; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'In einem Buchstabenraster versteckt sich ein stummer Buchstabe',
      'Tippe den Buchstaben an, der nicht gesprochen wird',
      'Auf Normal: mindestens 7 von 10 richtig, dann ist das Level geschafft; 3 Fehler und es ist verloren; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      'Une lettre muette se cache dans une grille de lettres',
      'Touchez la lettre qui ne se prononce pas',
      'Normal : au moins 7 bonnes réponses sur 10 pour valider ; 3 erreurs et c\'est perdu ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      'En una cuadrícula de letras se esconde una letra muda',
      'Toca esa letra muda',
      'En Normal: superas el nivel si aciertas al menos 7 de 10 preguntas; si fallas 3, pierdes; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'spelling_sprint': {
    zh: [
      '看着中文释义',
      '在 60 秒内把对应的英文单词敲出来',
      '普通档：答对 8 题以上算通关；超时或错满 3 次就失败；题数与通关线随难度变化'
    ],
    en: [
      'A Chinese definition appears',
      'Type out the matching English word within 60 seconds',
      'Normal: Get at least 8 right to clear it; running out of time or three mistakes fails you; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Du siehst eine chinesische Bedeutung',
      'Tippe innerhalb von 60 Sekunden das passende englische Wort aus',
      'Auf Normal: mindestens 8 richtig, dann ist das Level geschafft; Zeitablauf oder 3 Fehler und es ist verloren; Fragenzahl und Bestehensgrenze richten sich nach dem Schwierigkeitsgrad'
    ],
    fr: [
      'Une définition en chinois s\'affiche',
      'Tapez le mot anglais correspondant en 60 secondes',
      'Normal : au moins 8 bonnes réponses pour valider ; le temps écoulé ou 3 erreurs et c\'est perdu ; le nombre de questions et le seuil de réussite varient selon le niveau'
    ],
    es: [
      'Mira el significado en chino',
      'Escribe en 60 segundos la palabra en inglés correspondiente',
      'En Normal: superas el nivel si aciertas al menos 8 preguntas; si se acaba el tiempo o fallas 3, pierdes; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'spoonerism_solver': {
    zh: [
      '首音互换（Spoonerism）：把两个词的开头辅音对调',
      '挑出互换之后得到的那一对词',
      '题数随难度变化（普通 6 题）；答对约七成算通关'
    ],
    en: [
      'A spoonerism swaps the opening sounds of two words',
      'Pick the pair you get after the swap',
      'The number of questions scales with difficulty (6 on Normal); get about seven in ten right to clear it'
    ]
  ,
    de: [
      'Schüttelreim (Spoonerismus): die Anfangskonsonanten zweier Wörter werden vertauscht',
      'Wähle das Wortpaar, das nach dem Tausch herauskommt',
      'Die Fragenzahl hängt vom Schwierigkeitsgrad ab (auf Normal 6); etwa sieben von zehn richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Spoonerism : on échange les consonnes initiales de deux mots',
      'Choisissez la paire de mots obtenue après l\'échange',
      'Le nombre de questions varie selon le niveau (6 en normal) ; environ sept bonnes réponses sur dix pour valider'
    ],
    es: [
      'Spoonerismo: intercambia las consonantes iniciales de dos palabras',
      'Elige el par de palabras que resulta de ese intercambio',
      'El número de preguntas cambia con la dificultad (6 en Normal); superas el nivel si aciertas alrededor del 70 %'
    ]},
  'story_builder': {
    zh: [
      '几个句子被打乱，讲的是同一件事',
      '按「事情发生的先后」一段段接回完整故事',
      '接完 3 段故事算通关；错接 3 次就失败'
    ],
    en: [
      'Several sentences from one story arrive out of order',
      'Reorder them by when things happened to rebuild the whole story',
      'Assemble 3 stories to clear it; three wrong connections and you fail'
    ]
  ,
    de: [
      'Mehrere Sätze liegen durcheinander, sie erzählen dieselbe Sache',
      'Setze sie nach der zeitlichen Reihenfolge des Geschehens Stück für Stück zur ganzen Geschichte zusammen',
      '3 Geschichten zusammensetzen, dann ist das Level geschafft; 3 falsche Anschlüsse und es ist verloren'
    ],
    fr: [
      'Plusieurs phrases d\'une même histoire arrivent dans le désordre',
      'Remettez-les dans l\'ordre des événements pour reconstituer l\'histoire',
      'Reconstituez 3 histoires pour valider ; 3 raccordements erronés et c\'est perdu'
    ],
    es: [
      'Varias frases desordenadas hablan de lo mismo',
      'Reconstruye la historia completa ordenando los fragmentos según «lo que ocurrió antes y después»',
      'Superas el nivel si completas 3 historias; si fallas 3 veces, pierdes'
    ]},
  'syllable_stack': {
    zh: [
      '屏幕给出中文提示和一组打乱的音节',
      '把音节按正确顺序叠起来，拼成一个英文单词',
      '6 个词全部叠对算通关；错叠 3 次就失败'
    ],
    en: [
      'A Chinese hint and a set of shuffled syllables appear',
      'Stack the syllables in the right order to build the English word',
      'Build all 6 words correctly to clear it; three wrong stacks and you fail'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheinen ein chinesischer Hinweis und durcheinandergewürfelte Silben',
      'Stapel die Silben in der richtigen Reihenfolge zu einem englischen Wort',
      'Alle 6 Wörter richtig stapeln, dann ist das Level geschafft; 3 Fehlstapel und es ist verloren'
    ],
    fr: [
      'Un indice en chinois et un jeu de syllabes mélangées s\'affichent',
      'Empilez les syllabes dans le bon ordre pour former le mot anglais',
      'Formez les 6 mots correctement pour valider ; 3 empilements erronés et c\'est perdu'
    ],
    es: [
      'La pantalla muestra una pista en chino y un grupo de sílabas desordenadas',
      'Apila las sílabas en el orden correcto para formar una palabra en inglés',
      'Superas el nivel si aciertas las 6 palabras; si fallas 3 veces, pierdes'
    ]},
  'typing_speed': {
    zh: [
      '屏幕上一句话，照着它打一遍',
      '系统会实时统计你的 WPM（每分钟词数）和正确率',
      '5 句都在 25 秒内打完、且正确率 90% 以上算通关'
    ],
    en: [
      'A sentence appears — type it out exactly',
      'Your words per minute and accuracy are tracked live',
      'Finish all 5 sentences within 25 seconds each at 90% accuracy or better to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm steht ein Satz – tippe ihn genau ab',
      'Das System zählt laufend deine WPM (Wörter pro Minute) und deine Trefferquote mit',
      'Alle 5 Sätze in je 25 Sekunden tippen und dabei mindestens 90% Trefferquote, dann ist das Level geschafft'
    ],
    fr: [
      'Une phrase s\'affiche — tapez-la exactement',
      'Votre MPM (mots par minute) et votre précision sont mesurés en direct',
      'Terminez les 5 phrases en 25 secondes chacune avec au moins 90 % de précision pour valider'
    ],
    es: [
      'En la pantalla hay una frase; cópiala',
      'El sistema calcula en tiempo real tus WPM (palabras por minuto) y tu precisión',
      'Superas el nivel si escribes las 5 frases en menos de 25 segundos cada una y tu precisión supera el 90 %'
    ]},
  'verbal_analogies': {
    zh: [
      '题目是「A 比 B，等于 C 比 ?」',
      '从四个候选里挑出关系对得上的那个',
      '8 题答对 6 题以上算通关；答错 3 次就失败'
    ],
    en: [
      'The prompt reads “A is to B as C is to ?”',
      'Pick the candidate that completes the relationship',
      'Get at least 6 of 8 right to clear it; three wrong answers and you fail'
    ]
  ,
    de: [
      'Die Aufgabe lautet „A verhält sich zu B wie C zu ?“',
      'Wähle aus vier Kandidaten den, bei dem die Beziehung stimmt',
      'Mindestens 6 von 8 richtig, dann ist das Level geschafft; 3 falsche Antworten und es ist verloren'
    ],
    fr: [
      'L\'énoncé se lit « A est à B ce que C est à ? »',
      'Choisissez parmi quatre candidats celui qui complète la relation',
      'Au moins 6 bonnes réponses sur 8 pour valider ; 3 erreurs et c\'est perdu'
    ],
    es: [
      'La pregunta es «A es a B como C es a ?»',
      'Elige entre las cuatro opciones la que mantiene la misma relación',
      'Superas el nivel si aciertas al menos 6 de 8 preguntas; si fallas 3, pierdes'
    ]},
  'vocabulary_builder': {
    zh: [
      '给出中文释义和词性',
      '在同一个词根的派生词里挑出对的那个（要辨析前缀/后缀）',
      '8 题答对 6 题以上算通关；答错 3 次就失败'
    ],
    en: [
      'A Chinese definition and part of speech appear',
      'Pick the right derivative of the same root — you must tell the prefixes and suffixes apart',
      'Get at least 6 of 8 right to clear it; three wrong answers and you fail'
    ]
  ,
    de: [
      'Angezeigt werden eine chinesische Bedeutung und die Wortart',
      'Wähle unter den Ableitungen derselben Wurzel die richtige – du musst Präfixe und Suffixe auseinanderhalten',
      'Mindestens 6 von 8 richtig, dann ist das Level geschafft; 3 falsche Antworten und es ist verloren'
    ],
    fr: [
      'Une définition en chinois et la nature grammaticale s\'affichent',
      'Choisissez le bon dérivé de la même racine — il faut distinguer préfixes et suffixes',
      'Au moins 6 bonnes réponses sur 8 pour valider ; 3 erreurs et c\'est perdu'
    ],
    es: [
      'Te dan el significado en chino y la categoría gramatical',
      'Entre las palabras derivadas de la misma raíz, elige la correcta (fíjate en prefijos y sufijos)',
      'Superas el nivel si aciertas al menos 6 de 8 preguntas; si fallas 3, pierdes'
    ]},
  'vowel_reconstruct': {
    zh: [
      '单词里的元音在 AEIOU 里被整体挪了若干格',
      '点亮元音，把它一格一格转回正确的位置',
      '题数按难度（简单 4 / 普通 6 / 困难 8），还原到通关线（3 / 5 / 7）个算通关'
    ],
    en: [
      'Every vowel has been rotated a fixed number of places around AEIOU',
      'Tap a vowel to turn it back one step at a time',
      'Rounds depend on difficulty (4 easy, 6 normal, 8 hard); restore 3, 5 or 7 of them to clear it'
    ]
  ,
    de: [
      'Die Vokale des Wortes sind innerhalb von AEIOU um eine feste Zahl von Plätzen verschoben',
      'Tippe einen Vokal an und dreh ihn Schritt für Schritt an die richtige Stelle zurück',
      'Die Rundenzahl hängt vom Schwierigkeitsgrad ab (leicht 4 / normal 6 / schwer 8); 3 / 5 / 7 davon wiederherstellen, dann ist das Level geschafft'
    ],
    fr: [
      'Les voyelles du mot ont toutes été décalées de plusieurs rangs dans AEIOU',
      'Touchez une voyelle pour la faire revenir cran par cran à sa position correcte',
      'Le nombre de questions dépend du niveau (4 en facile, 6 en normal, 8 en difficile) ; restaurez 3, 5 ou 7 mots pour valider'
    ],
    es: [
      'Las vocales de la palabra se han desplazado varias posiciones dentro de AEIOU',
      'Activa las vocales y gíralas posición a posición hasta devolverlas a su sitio',
      'El número de preguntas depende de la dificultad (Fácil 4 / Normal 6 / Difícil 8); superas el nivel si restauras al menos el mínimo exigido (3 / 5 / 7) palabras'
    ]},
  'word_association_recall': {
    zh: [
      '先记住 6 组「词 — 关联词」',
      '之后凭记忆把每个词和它的关联词配回来',
      '6 题里回忆对 4 题以上算通关'
    ],
    en: [
      'First memorise six word-and-associate pairs',
      'Then pair each word back with its associate from memory',
      'Recall at least 4 of 6 correctly to clear it'
    ]
  ,
    de: [
      'Merke dir zuerst 6 Paare aus „Wort – Bezugswort“',
      'Ordne danach aus dem Gedächtnis jedem Wort sein Bezugswort wieder zu',
      'Mindestens 4 von 6 richtig erinnern, dann ist das Level geschafft'
    ],
    fr: [
      'Mémorisez d\'abord 6 paires « mot — mot associé »',
      'Ensuite, associez de mémoire chaque mot à son mot associé',
      'Au moins 4 rappels corrects sur 6 pour valider'
    ],
    es: [
      'Memoriza primero 6 pares de «palabra — palabra asociada»',
      'Después, de memoria, empareja cada palabra con su asociada',
      'Superas el nivel si recuerdas bien al menos 4 de 6'
    ]},
  'word_grid_connection': {
    zh: [
      '4×4 的词格里散布着若干词',
      '点两个意思相近的词，把它们连成一对',
      '连完 8 对算通关；连错 5 次就失败'
    ],
    en: [
      'Words are scattered through a 4×4 grid',
      'Tap two words with similar meaning to link them into a pair',
      'Link all 8 pairs to clear it; five wrong links and you fail'
    ]
  ,
    de: [
      'In einem 4×4-Wortfeld liegen verstreut mehrere Wörter',
      'Tippe zwei bedeutungsähnliche Wörter an, um sie zu einem Paar zu verbinden',
      'Alle 8 Paare verbinden, dann ist das Level geschafft; 5 falsche Verbindungen und es ist verloren'
    ],
    fr: [
      'Des mots sont dispersés dans une grille 4×4',
      'Touchez deux mots de sens proche pour les relier en paire',
      'Reliez les 8 paires pour valider ; 5 liaisons erronées et c\'est perdu'
    ],
    es: [
      'En una cuadrícula de palabras de 4×4 hay varias palabras repartidas',
      'Toca dos palabras de significado parecido para formar una pareja',
      'Superas el nivel si completas 8 parejas; si fallas 5 veces, pierdes'
    ]},
  'word_ladder': {
    zh: [
      '从起点词走到目标词',
      '每步只能换一个字母，而且换完必须是词库里的真实单词',
      '在步数上限内到达目标词算通关；步数用尽还没到就失败'
    ],
    en: [
      'Travel from the start word to the target word',
      'Each step changes exactly one letter, and the result must be a real word',
      'Reach the target within the move limit to clear it; run out of moves and you fail'
    ]
  ,
    de: [
      'Geh vom Startwort zum Zielwort',
      'Jeder Schritt ändert nur einen Buchstaben, und danach muss ein echtes Wort aus dem Wortschatz dastehen',
      'Erreiche das Zielwort innerhalb der erlaubten Züge, dann ist das Level geschafft; sind die Züge aufgebraucht und du bist noch nicht da, ist es verloren'
    ],
    fr: [
      'Allez du mot de départ au mot cible',
      'Chaque étape ne change qu\'une seule lettre, et le résultat doit être un vrai mot du lexique',
      'Atteignez le mot cible dans la limite de coups pour valider ; à court de coups, c\'est perdu'
    ],
    es: [
      'Ve de la palabra inicial a la palabra objetivo',
      'En cada paso solo puedes cambiar una letra, y la palabra resultante debe existir en el diccionario',
      'Superas el nivel si llegas a la palabra objetivo dentro del límite de jugadas; si se te acaban las jugadas sin llegar, pierdes'
    ]},
  'word_ladder_step': {
    zh: [
      '每题给出四个候选词',
      '挑出那个「只改一个字母、而且本身是真实单词」的',
      '题数随难度变化（普通 10 题），生命不耗尽算通关；生命耗尽就失败'
    ],
    en: [
      'Four candidate words appear',
      'Pick the one that differs by a single letter and is itself a real word',
      'The number of questions scales with difficulty (10 on Normal); survive without losing your lives to clear it'
    ]
  ,
    de: [
      'Jede Aufgabe zeigt vier Kandidatenwörter',
      'Wähle das, das sich in nur einem Buchstaben unterscheidet und selbst ein echtes Wort ist',
      'Die Fragenzahl hängt vom Schwierigkeitsgrad ab (auf Normal 10); kommst du durch, ohne die Leben zu verlieren, ist das Level geschafft; sind sie weg, ist es verloren'
    ],
    fr: [
      'Quatre mots candidats s\'affichent',
      'Choisissez celui qui ne diffère que d\'une seule lettre et qui est lui-même un vrai mot',
      'Le nombre de questions varie selon le niveau (10 en normal) ; survivez sans épuiser vos vies pour valider'
    ],
    es: [
      'Cada pregunta muestra cuatro palabras candidatas',
      'Elige la que «solo cambia una letra y además es una palabra real»',
      'El número de preguntas cambia con la dificultad (10 en Normal); superas el nivel si no te quedas sin vidas; si te quedas sin vidas, pierdes'
    ]},
  'word_mastermind': {
    zh: [
      '一个 5 字母的单词藏着，你要猜出来',
      '每次猜完逐格给反馈：位置对 / 字母在但位置不对 / 都没有',
      '次数随难度变化（普通 7 次），猜中算通关；次数用完还没中就失败'
    ],
    en: [
      'A five-letter word is hidden and you must guess it',
      'After each guess every cell reports: right spot, right letter wrong spot, or absent',
      'The number of tries scales with difficulty (7 on Normal); guess it to clear, run out and you fail'
    ]
  ,
    de: [
      'Ein Wort aus 5 Buchstaben ist versteckt, du musst es erraten',
      'Nach jedem Versuch gibt es Kachel für Kachel Rückmeldung: richtige Stelle / Buchstabe vorhanden, aber falsche Stelle / beides nicht',
      'Die Versuchszahl hängt vom Schwierigkeitsgrad ab (auf Normal 7); errätst du es, ist das Level geschafft; sind die Versuche aufgebraucht und du hast es nicht, ist es verloren'
    ],
    fr: [
      'Un mot de 5 lettres est caché : à vous de le deviner',
      'Après chaque essai, chaque case donne son retour : bonne position / lettre présente mais mal placée / absente',
      'Le nombre d\'essais varie selon le niveau (7 en normal) ; trouvez le mot pour valider ; à court d\'essais, c\'est perdu'
    ],
    es: [
      'Hay escondida una palabra de 5 letras; tienes que adivinarla',
      'Tras cada intento recibes una pista posición a posición: letra correcta en el lugar correcto / letra presente pero mal colocada / ninguna',
      'El número de intentos cambia con la dificultad (7 en Normal); superas el nivel si aciertas la palabra; si se acaban los intentos sin acertar, pierdes'
    ]},
  'word_scramble': {
    zh: [
      '字母被打乱了，中文释义给出线索',
      '把字母按正确顺序点回去，拼成单词',
      '150 秒内拼对 8 个词算通关；超时就失败'
    ],
    en: [
      'The letters are scrambled and a Chinese definition gives the clue',
      'Tap the letters back in order to spell the word',
      'Build 8 words correctly within 150 seconds to clear it'
    ]
  ,
    de: [
      'Die Buchstaben sind durcheinandergewürfelt, eine chinesische Bedeutung gibt den Hinweis',
      'Tippe die Buchstaben in der richtigen Reihenfolge an und setze so das Wort zusammen',
      '8 Wörter innerhalb von 150 Sekunden richtig bauen, dann ist das Level geschafft; Zeitablauf und es ist verloren'
    ],
    fr: [
      'Les lettres sont mélangées et une définition en chinois donne l\'indice',
      'Touchez les lettres dans le bon ordre pour former le mot',
      'Formez correctement 8 mots en 150 secondes pour valider ; le temps écoulé et c\'est perdu'
    ],
    es: [
      'Las letras están desordenadas y el significado en chino da la pista',
      'Toca las letras en el orden correcto para formar la palabra',
      'Superas el nivel si aciertas 8 palabras en 150 segundos; si se acaba el tiempo, pierdes'
    ]},
  'word_search': {
    zh: [
      '8×8 的字母阵里藏着 4 个单词',
      '点每个词的首尾两格，把它圈出来',
      '90 秒内找齐 4 个算通关；超时就失败'
    ],
    en: [
      'Four words hide in an 8×8 letter grid',
      'Tap the first and last cell of each word to circle it',
      'Find all 4 within 90 seconds to clear it'
    ]
  ,
    de: [
      'Im 8×8-Buchstabenfeld verstecken sich 4 Wörter',
      'Tippe die erste und die letzte Kachel jedes Wortes an, um es einzukreisen',
      'Alle 4 innerhalb von 90 Sekunden finden, dann ist das Level geschafft; Zeitablauf und es ist verloren'
    ],
    fr: [
      '4 mots sont cachés dans une grille de lettres 8×8',
      'Touchez la première et la dernière case de chaque mot pour l\'entourer',
      'Trouvez les 4 en 90 secondes pour valider ; le temps écoulé et c\'est perdu'
    ],
    es: [
      'En una sopa de letras de 8×8 hay 4 palabras escondidas',
      'Toca la primera y la última casilla de cada palabra para rodearla',
      'Superas el nivel si encuentras las 4 en 90 segundos; si se acaba el tiempo, pierdes'
    ]},
  'word_snake_trail': {
    zh: [
      '用方向键操纵小蛇在格子里移动',
      '按顺序去吃字母，拼出目标单词',
      '拼完 3 个词算通关；生命用完（吃错/撞墙/咬自己）就失败'
    ],
    en: [
      'Steer a snake around the grid with the arrow keys',
      'Eat the letters in the right order to spell the target word',
      'Spell 3 words to clear it; losing all lives — wrong letter, wall or your own tail — fails you'
    ]
  ,
    de: [
      'Steuere eine kleine Schlange mit den Pfeiltasten über das Spielfeld',
      'Friss die Buchstaben in der richtigen Reihenfolge und bilde so das Zielwort',
      '3 Wörter fertig buchstabieren, dann ist das Level geschafft; sind die Leben weg (falscher Buchstabe, Wand oder eigener Schwanz), ist es verloren'
    ],
    fr: [
      'Pilotez un serpent dans la grille avec les flèches',
      'Mangez les lettres dans le bon ordre pour former le mot cible',
      'Formez 3 mots pour valider ; à court de vies (mauvaise lettre, mur ou votre propre queue), c\'est perdu'
    ],
    es: [
      'Usa las flechas para mover una serpiente por las casillas',
      'Come las letras en orden para formar la palabra objetivo',
      'Superas el nivel si completas 3 palabras; si te quedas sin vidas (comes mal, chocas contra la pared o te muerdes), pierdes'
    ]},
  'word_surge': {
    zh: [
      '60 秒内按中文释义抢答英文单词',
      '答得越快、连击越长，分越高',
      '答对 12 个算通关；时间耗尽就失败'
    ],
    en: [
      'Answer English words from their Chinese definitions for 60 seconds',
      'The faster you answer and the longer your streak, the higher you score',
      'Get 12 right to clear it; running out of time fails you'
    ]
  ,
    de: [
      'Antworte 60 Sekunden lang mit englischen Wörtern auf chinesische Bedeutungen',
      'Je schneller du antwortest und je länger die Serie, desto höher die Punktzahl',
      '12 richtig, dann ist das Level geschafft; läuft die Zeit ab, ist es verloren'
    ],
    fr: [
      'Répondez à des définitions en chinois par le mot anglais, en 60 secondes',
      'Plus vous répondez vite et plus votre série est longue, plus le score monte',
      '12 bonnes réponses pour valider ; le temps écoulé et c\'est perdu'
    ],
    es: [
      'Responde con palabras en inglés a partir del significado en chino en 60 segundos',
      'Cuanto más rápido respondas y más larga sea la racha, más puntos',
      'Superas el nivel si aciertas 12; si se acaba el tiempo, pierdes'
    ]},
  'word_wheel': {
    zh: [
      '从 6 个字母里拼出英文单词',
      '每个字母在每一轮里只能用一次',
      '找齐 5 个词算通关；拼错 3 次就失败'
    ],
    en: [
      'Build English words from six letters',
      'Each letter may be used only once per round',
      'Find all 5 words to clear it; three wrong attempts and you fail'
    ]
  ,
    de: [
      'Bilde englische Wörter aus 6 Buchstaben',
      'Jeder Buchstabe darf pro Runde nur einmal verwendet werden',
      'Alle 5 Wörter finden, dann ist das Level geschafft; 3 Fehlversuche und es ist verloren'
    ],
    fr: [
      'Formez des mots anglais à partir de 6 lettres',
      'Chaque lettre ne peut servir qu\'une fois par manche',
      'Trouvez les 5 mots pour valider ; 3 tentatives erronées et c\'est perdu'
    ],
    es: [
      'Forma palabras en inglés con 6 letras',
      'Cada letra solo se puede usar una vez por ronda',
      'Superas el nivel si encuentras las 5 palabras; si fallas 3 veces, pierdes'
    ]},
  'ab_reversal_oddball': {
    zh: [
      '圆和菱形会交替出现，偶尔会连续两次相同 —— 那就是「反转」',
      '看到反转立刻点「反转！」；正常交替时不要点（点了算误报）',
      '24 帧内命中 4 次以上、且误报不超过 2 次算通关'
    ],
    en: [
      'Circles and diamonds alternate, and now and then the same one appears twice in a row — that is the reversal',
      'Tap “reversal!” the moment you spot one; on normal alternation do not tap — tapping then counts as a false alarm',
      'Clear it with at least 4 hits across 24 frames and no more than 2 false alarms'
    ]
  ,
    de: [
      'Kreise und Rauten wechseln sich ab, gelegentlich erscheint dasselbe zweimal hintereinander – das ist die „Umkehr“',
      'Tippe bei einer Umkehr sofort auf „Umkehr!“; beim normalen Wechsel tippe nicht – das zählt als Fehlalarm',
      'Mindestens 4 Treffer in 24 Bildern und höchstens 2 Fehlalarme, dann ist das Level geschafft'
    ],
    fr: [
      'Cercles et losanges alternent, et parfois le même revient deux fois de suite — c\'est une inversion',
      'Touchez « inversion ! » dès que vous en repérez une ; en alternance normale, ne touchez pas — sinon c\'est une fausse alerte',
      'Validez avec au moins 4 bons repérages en 24 images, avec 2 fausses alertes au maximum'
    ],
    es: [
      'Un círculo y un rombo aparecen alternándose; de vez en cuando se repite el mismo dos veces seguidas: eso es una «inversión»',
      'En cuanto veas una inversión, toca «¡Inversión!»; no toques cuando la alternancia sea normal (si tocas, cuenta como falsa alarma)',
      'Superas el nivel si aciertas al menos 4 veces en 24 fotogramas y no más de 2 falsas alarmas'
    ]},
  'angle_finder': {
    zh: [
      '题目给一个多边形，其中几个角的度数已知',
      '用内角和公式 (n−2)×180° 减去已知角，求出最后一个角',
      '题数随难度变化（普通 8 题）；答对约七成五算通关'
    ],
    en: [
      'A polygon appears with several of its angles given',
      'Use the interior-sum formula (n−2)×180° and subtract the known angles to find the last one',
      'The number of questions scales with difficulty (8 on Normal); get about three quarters right to clear it'
    ]
  ,
    de: [
      'Die Aufgabe zeigt ein Vieleck, bei dem einige Winkel bekannt sind',
      'Ziehe mit der Innenwinkelsumme (n−2)×180° die bekannten Winkel ab und bestimme so den letzten',
      'Die Fragenzahl hängt vom Schwierigkeitsgrad ab (auf Normal 8); etwa drei Viertel richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Un polygone s\'affiche avec plusieurs de ses angles donnés',
      'Utilisez la formule de la somme des angles intérieurs (n−2)×180° et retranchez les angles connus pour trouver le dernier',
      'Le nombre de questions varie selon le niveau (8 en normal) ; environ trois quarts de bonnes réponses pour valider'
    ],
    es: [
      'El problema muestra un polígono con varios ángulos conocidos',
      'Usa la fórmula de la suma de ángulos interiores, (n−2)×180°, resta los ángulos conocidos y halla el último',
      'El número de preguntas cambia con la dificultad (8 en Normal); superas el nivel si aciertas alrededor del 75 %'
    ]},
  'area_perimeter_match': {
    zh: [
      '屏幕上有两个矩形，长宽按真实比例画出，可以直接目测',
      '题目随机问比面积（长×宽）还是比周长（2×(长+宽)）',
      '10 题答对 7 题以上算通关'
    ],
    en: [
      'Two rectangles are drawn to true scale, so you can judge by eye',
      'The prompt randomly asks you to compare areas (length × width) or perimeters (2 × (length + width))',
      'Get at least 7 of 10 right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm stehen zwei Rechtecke, maßstabsgetreu gezeichnet, sodass du sie direkt mit dem Auge vergleichen kannst',
      'Die Aufgabe fragt mal nach der Fläche (Länge×Breite), mal nach dem Umfang (2×(Länge+Breite))',
      'Mindestens 7 von 10 richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Deux rectangles sont dessinés à l\'échelle réelle : vous pouvez juger à l\'œil',
      'La question demande au hasard de comparer les aires (longueur × largeur) ou les périmètres (2 × (longueur + largeur))',
      'Au moins 7 bonnes réponses sur 10 pour valider'
    ],
    es: [
      'En la pantalla hay dos rectángulos dibujados a escala real, así que puedes compararlos a ojo',
      'La pregunta pide al azar comparar áreas (largo×ancho) o perímetros (2×(largo+ancho))',
      'Superas el nivel si aciertas al menos 7 de 10 preguntas'
    ]},
  'block_count_3d': {
    zh: [
      '3×3 的底座上叠着高度不等的方块塔',
      '数出一共有多少块 —— 每根塔的高度相加就是总数',
      '题数随难度变化（普通 8 题）；答对约七成五算通关'
    ],
    en: [
      'Towers of different heights stand on a 3×3 base',
      'Count how many blocks there are in all — add up the height of every tower',
      'The number of questions scales with difficulty (8 on Normal); get about three quarters right to clear it'
    ]
  ,
    de: [
      'Auf einer 3×3-Grundfläche stapeln sich unterschiedlich hohe Blocktürme',
      'Zähle, wie viele Blöcke es insgesamt sind – die Höhen aller Türme zusammengezählt ergeben die Gesamtzahl',
      'Die Fragenzahl hängt vom Schwierigkeitsgrad ab (auf Normal 8); etwa drei Viertel richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Des tours de blocs de hauteurs différentes s\'empilent sur une base 3×3',
      'Comptez combien de blocs en tout — additionnez la hauteur de chaque tour',
      'Le nombre de questions varie selon le niveau (8 en normal) ; environ trois quarts de bonnes réponses pour valider'
    ],
    es: [
      'Sobre una base de 3×3 se apilan torres de bloques de alturas distintas',
      'Cuenta cuántos bloques hay en total: suma la altura de cada torre',
      'El número de preguntas cambia con la dificultad (8 en Normal); superas el nivel si aciertas alrededor del 75 %'
    ]},
  'box_completion': {
    zh: [
      '盘上零散分布着一些格子，其中恰好 12 格能拼成一个矩形的边框',
      '点亮空格把边框补齐',
      '恰好点亮 12 格、而且全落在同一个矩形边框上算通关；超过 12 格就失败'
    ],
    en: [
      'Scattered cells sit on the board, and exactly 12 of them outline one rectangle',
      'Light up cells to complete that outline',
      'Clear it by lighting exactly 12 cells all on one rectangle’s border; going past 12 fails you'
    ]
  ,
    de: [
      'Auf dem Spielfeld liegen verstreute Kacheln, von denen genau 12 den Rand eines Rechtecks bilden',
      'Aktiviere Kacheln, um den Rand zu vervollständigen',
      'Genau 12 Kacheln aktivieren, alle auf dem Rand desselben Rechtecks, dann ist das Level geschafft; mehr als 12 und es ist verloren'
    ],
    fr: [
      'Des cases sont dispersées sur le plateau, et exactement 12 d\'entre elles dessinent le contour d\'un rectangle',
      'Allumez des cases pour compléter ce contour',
      'Validez en allumant exactement 12 cases toutes sur le bord d\'un même rectangle ; au-delà de 12, c\'est perdu'
    ],
    es: [
      'En el tablero hay casillas dispersas y exactamente 12 de ellas pueden formar el borde de un rectángulo',
      'Ilumina casillas vacías para completar el borde',
      'Superas el nivel si iluminas exactamente 12 casillas y todas quedan en el borde de un mismo rectángulo; si iluminas más de 12, pierdes'
    ]},
  'circuit_connect': {
    zh: [
      '元件盘随难度为 3×3 / 4×4 / 5×5，点一下就把该元件顺时针转 90°',
      '电源从左上角的左边进入，目标是让电流通到右下角那一格',
      '电流通到右下角、并且朝右出去算通关；步数用尽还没接通就失败'
    ],
    en: [
      'The board is 3×3 / 4×4 / 5×5 depending on difficulty — each tap rotates that component 90° clockwise',
      'Power enters from the left edge of the top-left cell; your goal is to carry it to the bottom-right cell',
      'Clear it when current reaches the bottom-right cell and exits rightward; run out of moves and you fail'
    ]
  ,
    de: [
      'Das Bauteilfeld ist je nach Schwierigkeitsgrad 3×3 / 4×4 / 5×5; ein Tipp dreht das Bauteil um 90° im Uhrzeigersinn',
      'Der Strom kommt am linken Rand der oberen linken Kachel herein; dein Ziel ist, ihn zur unteren rechten Kachel zu leiten',
      'Geschafft ist das Level, wenn der Strom die untere rechte Kachel erreicht und nach rechts austritt; sind die Züge aufgebraucht und es ist noch nicht verbunden, ist es verloren'
    ],
    fr: [
      'Le plateau fait 3×3 / 4×4 / 5×5 selon le niveau — chaque toucher fait pivoter la pièce de 90° dans le sens horaire',
      'Le courant entre par le bord gauche de la case en haut à gauche ; l\'objectif est de l\'amener jusqu\'à la case en bas à droite',
      'Validez quand le courant atteint la case en bas à droite et sort vers la droite ; à court de coups, c\'est perdu'
    ],
    es: [
      'El tablero de componentes cambia con la dificultad: 3×3 / 4×4 / 5×5; cada toque gira el componente 90° en sentido horario',
      'La corriente entra por el lado izquierdo de la casilla superior izquierda; el objetivo es llevarla hasta la casilla de la esquina inferior derecha',
      'Superas el nivel si la corriente llega a la esquina inferior derecha y sale hacia la derecha; si se te acaban las jugadas sin conectar, pierdes'
    ]},
  'classic_maze': {
    zh: [
      '9×9 的迷宫，只有唯一一条通路',
      '滑动屏幕或用方向键走球，撞墙就不动',
      '走到右下角的出口算通关；步数超过上限就失败'
    ],
    en: [
      'A 9×9 maze with exactly one path through',
      'Swipe or use the arrow keys to move the ball; walking into a wall leaves you in place',
      'Reach the exit in the bottom-right corner to clear it; exceeding the move limit fails you'
    ]
  ,
    de: [
      'Ein Labyrinth 9×9, durch das genau ein einziger Weg führt',
      'Wische über den Bildschirm oder nutze die Pfeiltasten, um die Kugel zu bewegen; gegen eine Wand stößt sie nicht durch',
      'Erreiche den Ausgang unten rechts, dann ist das Level geschafft; überschreitest du die Zugzahl, ist es verloren'
    ],
    fr: [
      'Un labyrinthe 9×9 avec un seul chemin possible',
      'Glissez sur l\'écran ou utilisez les flèches pour déplacer la bille ; un mur vous laisse sur place',
      'Atteignez la sortie en bas à droite pour valider ; dépasser la limite de coups fait perdre'
    ],
    es: [
      'Un laberinto de 9×9 con un único camino posible',
      'Desliza el dedo por la pantalla o usa las flechas para mover la bola; si chocas contra una pared, no te mueves',
      'Superas el nivel si llegas a la salida de la esquina inferior derecha; si superas el límite de jugadas, pierdes'
    ]},
  'color_maze_nav': {
    zh: [
      '6×6 的彩砖盘，起点随机',
      '只能走进「与脚下同色」的上下左右相邻砖 —— 每走一步，颜色基准就换成新踩的那块',
      '踩到终点 🏁 算通关；步数超过上限就失败'
    ],
    en: [
      'A 6×6 board of coloured tiles, with a random start',
      'You may only step onto a neighbouring tile of the SAME colour as the one you stand on, and the colour baseline changes with every step',
      'Reach the 🏁 exit to clear it; exceeding the move limit fails you'
    ]
  ,
    de: [
      'Ein 6×6-Feld aus farbigen Kacheln, der Start liegt zufällig',
      'Du darfst nur auf eine der benachbarten Kacheln oben, unten, links oder rechts treten, die dieselbe Farbe hat wie die unter deinen Füßen – mit jedem Schritt wird die neue Kachel zur Farbvorgabe',
      'Tritt auf das Ziel 🏁, dann ist das Level geschafft; überschreitest du die Zugzahl, ist es verloren'
    ],
    fr: [
      'Un plateau de tuiles colorées 6×6, avec un départ aléatoire',
      'Vous ne pouvez avancer que sur une tuile voisine de la même couleur que celle où vous êtes — et la couleur de référence change à chaque pas',
      'Atteignez l\'arrivée 🏁 pour valider ; dépasser la limite de coups fait perdre'
    ],
    es: [
      'Un tablero de 6×6 de baldosas de colores; el inicio es aleatorio',
      'Solo puedes entrar en las baldosas de arriba, abajo, izquierda o derecha que sean del mismo color que la que pisas; con cada paso, el color de referencia pasa a ser el de la nueva baldosa',
      'Superas el nivel si llegas a la meta 🏁; si superas el límite de jugadas, pierdes'
    ]},
  'compass_maze': {
    zh: [
      '7×7 的迷宫，保证有路可走',
      '底部是一条指南针指令带：点「走一步」就按当前指令的方向走，撞墙也会白扣一步',
      '点 ⇄ 可以反转整条指令带（用来排错，不扣步数）；走到右下角出口算通关，步数用尽就失败'
    ],
    en: [
      'A 7×7 maze that is guaranteed solvable',
      'A compass ribbon runs along the bottom: tap “step” to move in the direction it currently shows, and a wall still costs you the step',
      'Tap ⇄ to reverse the whole ribbon (for untangling it — costs no steps); reach the bottom-right exit to clear it, or run out of steps and fail'
    ]
  ,
    de: [
      'Ein Labyrinth 7×7, das garantiert einen Weg hat',
      'Unten läuft ein Kompassband mit Anweisungen: Tippe auf „Schritt“, um in die gerade angezeigte Richtung zu gehen, gegen eine Wand kostet der Schritt trotzdem',
      'Mit ⇄ drehst du das ganze Band um (zum Entwirren, kostet keine Züge); erreichst du den Ausgang unten rechts, ist das Level geschafft, sind die Züge aufgebraucht, ist es verloren'
    ],
    fr: [
      'Un labyrinthe 7×7 dont le chemin est garanti',
      'Un ruban de boussole défile en bas : touchez « avancer » et vous allez dans la direction indiquée ; un mur vous coûte quand même le pas',
      'Touchez ⇄ pour inverser tout le ruban (pour le démêler, sans coût en pas) ; atteignez la sortie en bas à droite pour valider, ou à court de pas c\'est perdu'
    ],
    es: [
      'Un laberinto de 7×7 con un camino garantizado',
      'Abajo hay una cinta de instrucciones de brújula: al tocar «avanzar una casilla» avanzas en la dirección de la instrucción actual, y si chocas contra una pared también gastas la jugada',
      'Toca ⇄ para invertir toda la cinta de instrucciones (sirve para corregir el rumbo y no gasta jugadas); superas el nivel si llegas a la salida inferior derecha, y si te quedas sin jugadas, pierdes'
    ]},
  'cube_net_fold': {
    zh: [
      '一个立方体的展开图，六个面两两成对',
      '点格子循环切换 A / B / C，把配对的字母放进正确的格子里',
      '全部放对算过关；关卡数随难度（4 / 6 / 8 关），过约七成算通关'
    ],
    en: [
      'A cube is unfolded flat, with its six faces paired up',
      'Tap a cell to cycle its letter between A, B and C, placing matching letters in the right cells',
      'Get every placement right to pass a round; the number of rounds depends on difficulty (4 / 6 / 8), clear about 70% to win overall'
    ]
  ,
    de: [
      'Das Netz eines Würfels, seine sechs Flächen sind paarweise einander zugeordnet',
      'Tippe eine Kachel an, um zwischen A / B / C durchzuschalten, und setze die passenden Buchstaben in die richtigen Kacheln',
      'Alles richtig gesetzt, dann ist die Runde bestanden; die Rundenzahl hängt vom Schwierigkeitsgrad ab (4 / 6 / 8), etwa sieben von zehn bestanden und das Level ist geschafft'
    ],
    fr: [
      'Un cube est déplié à plat, ses six faces allant deux par deux',
      'Touchez une case pour faire défiler A / B / C et placer les lettres appariées dans les bonnes cases',
      'Tout placer correctement valide une manche ; le nombre de manches dépend du niveau (4 / 6 / 8), environ 70 % suffisent pour valider'
    ],
    es: [
      'El desarrollo de un cubo, con las seis caras emparejadas de dos en dos',
      'Toca las casillas para alternar A / B / C y coloca cada letra en la casilla correcta',
      'Superas el nivel si colocas todas las letras bien; el número de niveles cambia con la dificultad (4 / 6 / 8) y necesitas superar alrededor del 70 % de los niveles'
    ]},
  'gear_rotation': {
    zh: [
      'A 是主动轮，转向已经给出；B 是你要判断的那个轮',
      '看 A 和 B 之间是「啮合」（齿轮直接咬合）还是「皮带相连」',
      '口诀：啮合反向、皮带同向；过完本档题数（普通 8 题）算通关，答错 3 题就失败'
    ],
    en: [
      'Gear A is the driver and its direction is given; B is the one you must judge',
      'Check whether A and B are meshed directly or joined by a belt',
      'The rule: meshed turns opposite, belted turns the same way; clear every question in the round (8 on Normal), three wrong answers and you fail'
    ]
  ,
    de: [
      'A ist das Antriebszahnrad, seine Drehrichtung ist vorgegeben; B ist das Rad, das du beurteilen musst',
      'Schau, ob A und B direkt ineinandergreifen (verzahnt) oder über einen Riemen verbunden sind',
      'Die Regel: verzahnt gegenläufig, per Riemen gleichläufig; die Fragen dieser Stufe durchspielen (auf Normal 8), dann ist das Level geschafft, 3 falsche Antworten und es ist verloren'
    ],
    fr: [
      'A est la roue dentée motrice, son sens est donné ; B est celle que vous devez juger',
      'Regardez si A et B sont « en prise directe » (les dents s\'engrènent) ou « reliées par une courroie »',
      'La règle : en prise, elles tournent en sens inverse ; par courroie, dans le même sens ; terminez toutes les questions de la manche (8 en normal) pour valider, 3 erreurs et c\'est perdu'
    ],
    es: [
      'A es el engranaje motriz y su sentido de giro ya está indicado; B es el que debes determinar',
      'Fíjate en si A y B están «engranados» (los dientes se tocan directamente) o «conectados por una correa»',
      'Regla: los engranajes acoplados directamente giran en sentido contrario y los unidos por correa, en el mismo sentido; superas el nivel si completas todas las preguntas de esta dificultad (8 en Normal), y si fallas 3, pierdes'
    ]},
  'grid_displacement': {
    zh: [
      '屏幕给出一个起点和一串位移指令（上/下/左/右各几步）',
      '在脑子里执行这串指令，算出最后落在哪一格',
      '点出那个格子；题数随难度变化（普通 6 题），答对约七成算通关'
    ],
    en: [
      'A starting cell and a series of displacement steps appear — so many up, down, left or right',
      'Run those steps through your head to work out the final cell',
      'Tap that cell; the number of questions scales with difficulty (6 on Normal), get about seven in ten right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheinen ein Startfeld und eine Reihe von Verschiebe-Befehlen (so viele Schritte nach oben/unten/links/rechts)',
      'Führe diese Befehle im Kopf aus und rechne aus, auf welchem Feld du am Ende landest',
      'Tippe dieses Feld an; die Zahl der Aufgaben hängt vom Schwierigkeitsgrad ab (6 auf Normal), etwa siebzig Prozent richtig genügen zum Bestehen'
    ],
    fr: [
      'L\'écran affiche une case de départ et une suite d\'instructions de déplacement (tant de cases vers le haut, le bas, la gauche ou la droite)',
      'Exécutez cette suite dans votre tête et calculez sur quelle case vous arrivez',
      'Touchez cette case ; le nombre de questions varie selon la difficulté (6 en normal) ; environ sept bonnes réponses sur dix pour valider le niveau'
    ],
    es: [
      'La pantalla muestra un punto de partida y una serie de instrucciones de desplazamiento (arriba/abajo/izquierda/derecha, cada una con varios pasos)',
      'Ejecuta esas instrucciones mentalmente y calcula en qué casilla acabas',
      'Toca esa casilla; el número de preguntas cambia con la dificultad (6 en Normal) y superas el nivel si aciertas alrededor del 70 %'
    ]},
  'hue_sort': {
    zh: [
      '16 个色块被打乱排在一格里',
      '点两个格子就能交换它们的位置',
      '在步数上限内把色块按色相排成一道严格递增的彩虹算通关（简单 27 步 / 普通 18 / 困难 15）'
    ],
    en: [
      'Sixteen colour tiles sit scrambled in a grid',
      'Tap two cells to swap their contents',
      'Arrange them into a strictly ascending rainbow within the move limit (27 easy, 18 normal, 15 hard) to clear it'
    ]
  ,
    de: [
      '16 Farbkacheln liegen durcheinander in einem Raster',
      'Tippe zwei Felder an, um ihre Inhalte zu tauschen',
      'Ordne sie innerhalb des Zuglimits zu einem streng ansteigenden Regenbogen nach Farbton, dann ist das Level geschafft (27 Züge leicht / 18 normal / 15 schwer)'
    ],
    fr: [
      '16 tuiles de couleur sont mélangées dans une grille',
      'Touchez deux cases pour échanger leur contenu',
      'Classez-les en un arc-en-ciel strictement croissant par teinte dans la limite de coups pour valider le niveau (27 coups en facile, 18 en normal, 15 en difficile)'
    ],
    es: [
      '16 bloques de color están desordenados en una cuadrícula',
      'Toca dos casillas para intercambiar sus posiciones',
      'Superas el nivel si ordenas los bloques por tono formando un arcoíris con tonos estrictamente crecientes dentro del límite de jugadas (Fácil 27 / Normal 18 / Difícil 15)'
    ]},
  'interlock_puzzle': {
    zh: [
      '几块卡榫互相咬住，压在一起',
      '只能先抽出「没有被别人压着」的那一块',
      '在步数预算内全部抽出来算通关（简单 12 步 / 普通 8 / 困难 6）'
    ],
    en: [
      'Several interlocking parts are wedged together',
      'You may only pull out a part that nothing else is pressing on',
      'Extract every part within the move budget to clear it (12 easy, 8 normal, 6 hard)'
    ]
  ,
    de: [
      'Mehrere ineinandergreifende Teile stecken verkeilt zusammen',
      'Du darfst nur ein Teil herausziehen, auf dem nichts anderes liegt',
      'Zieh alle Teile innerhalb des Zugbudgets heraus, dann ist das Level geschafft (12 Züge leicht / 8 normal / 6 schwer)'
    ],
    fr: [
      'Plusieurs pièces de bois emboîtées se bloquent les unes les autres en se superposant',
      'Vous ne pouvez retirer que la pièce sur laquelle aucune autre n\'appuie',
      'Retirez toutes les pièces dans le budget de coups pour valider le niveau (12 en facile, 8 en normal, 6 en difficile)'
    ],
    es: [
      'Varias piezas encajan entre sí y están apretadas',
      'Solo puedes sacar primero la pieza que no esté bloqueada por ninguna otra',
      'Superas el nivel si sacas todas dentro del presupuesto de jugadas (Fácil 12 / Normal 8 / Difícil 6)'
    ]},
  'laser_link': {
    zh: [
      '棋盘上摆着镜子和两束激光',
      '点镜子让它旋转，把激光折进各自的探头（／ 右→上、上→右；＼ 右→下、下→右）',
      '14 步内点亮全部探头算通关'
    ],
    en: [
      'Mirrors and two laser beams sit on the board',
      'Tap a mirror to rotate it and steer each beam into its own receiver (／ turns right to up and up to right; ＼ turns right to down and down to right)',
      'Light every receiver within 14 moves to clear it'
    ]
  ,
    de: [
      'Auf dem Spielfeld stehen Spiegel und zwei Laserstrahlen',
      'Tippe einen Spiegel an, um ihn zu drehen, und lenke jeden Strahl in seinen eigenen Empfänger (／: rechts→oben, oben→rechts; ＼: rechts→unten, unten→rechts)',
      'Bring alle Empfänger innerhalb von 14 Zügen zum Leuchten, dann ist das Level geschafft'
    ],
    fr: [
      'Des miroirs et deux faisceaux laser sont disposés sur le plateau',
      'Touchez un miroir pour le faire pivoter et dévier chaque faisceau vers son récepteur (／ transforme la droite en haut et le haut en droite ; ＼ transforme la droite en bas et le bas en droite)',
      'Allumez tous les récepteurs en 14 coups pour valider le niveau'
    ],
    es: [
      'En el tablero hay espejos y dos haces de láser',
      'Toca los espejos para girarlos y desviar cada láser hacia su receptor (／ derecha→arriba, arriba→derecha; ＼ derecha→abajo, abajo→derecha)',
      'Superas el nivel si iluminas todos los receptores en 14 jugadas'
    ]},
  'laser_reflect': {
    zh: [
      '这一版光路更长更绕，需要用六块镜子导两束光',
      '点镜子旋转，把两束激光都折进探头',
      '18 步内点亮全部探头算通关'
    ],
    en: [
      'This version has longer, twistier paths — six mirrors steer two beams',
      'Tap mirrors to rotate them and bend both beams into their receivers',
      'Light every receiver within 18 moves to clear it'
    ]
  ,
    de: [
      'In dieser Version sind die Lichtwege länger und verwinkelter — sechs Spiegel lenken zwei Strahlen',
      'Tippe die Spiegel an, um sie zu drehen, und lenke beide Strahlen in ihre Empfänger',
      'Bring alle Empfänger innerhalb von 18 Zügen zum Leuchten, dann ist das Level geschafft'
    ],
    fr: [
      'Cette version a des trajets plus longs et plus sinueux : six miroirs guident deux faisceaux',
      'Touchez les miroirs pour les faire pivoter et amener les deux faisceaux dans leurs récepteurs',
      'Allumez tous les récepteurs en 18 coups pour valider le niveau'
    ],
    es: [
      'En esta versión el recorrido es más largo y sinuoso: necesitas seis espejos para guiar dos haces',
      'Toca los espejos para girarlos y desviar ambos láseres hacia sus receptores',
      'Superas el nivel si iluminas todos los receptores en 18 jugadas'
    ]},
  'mental_mapping': {
    zh: [
      '屏幕先亮出几个地点（emoji）在九宫格上的位置，记住后它们会隐去',
      '然后题目会问「从 A 走到 B 要往哪个方向」',
      '凭记忆点出那个方向'
    ],
    en: [
      'Several landmarks light up on a 3×3 grid — memorise where, then they vanish',
      'You are then asked which direction to go from A to B',
      'Tap that direction from memory'
    ]
  ,
    de: [
      'Mehrere Orte (Emojis) leuchten auf einem 3×3-Raster auf — merke dir, wo, dann verschwinden sie',
      'Danach wirst du gefragt, in welche Richtung du von A nach B gehst',
      'Tippe diese Richtung aus dem Gedächtnis an'
    ],
    fr: [
      'Plusieurs lieux (emoji) s\'allument sur une grille 3×3 : mémorisez-les, puis ils disparaissent',
      'On vous demande ensuite dans quelle direction aller de A vers B',
      'Touchez cette direction de mémoire'
    ],
    es: [
      'La pantalla muestra primero la posición de varios lugares (emoji) en una cuadrícula de 3×3; memorízalos y desaparecerán',
      'Después te preguntan «para ir de A a B, ¿en qué dirección hay que moverse?»',
      'Toca esa dirección de memoria'
    ]},
  'mental_rotation': {
    zh: [
      '左边是一组图形，右边是另一组',
      '判断右边那组是左边的「纯旋转」，还是被偷偷镜像过了',
      '普通档：10 题答对 8 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A shape sits on the left, another on the right',
      'Decide whether the right one is a pure rotation of the left, or has been secretly mirrored',
      'Normal: Get at least 8 of 10 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Links steht eine Figur, rechts eine andere',
      'Entscheide, ob die rechte eine reine Drehung der linken ist oder heimlich gespiegelt wurde',
      'Normal: Mindestens 8 von 10 richtig genügen zum Bestehen; Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Une figure à gauche, une autre à droite',
      'Décidez si celle de droite est une simple rotation de celle de gauche, ou si elle a été discrètement mise en miroir',
      'Normal : au moins 8 bonnes réponses sur 10 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'A la izquierda hay un grupo de figuras y a la derecha otro',
      'Decide si el grupo de la derecha es una «rotación pura» del de la izquierda o si lo han reflejado a escondidas',
      'En Normal: superas el nivel si aciertas al menos 8 de 10 preguntas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'mirror_image': {
    zh: [
      '左边一个图形，右边一个图形',
      '判断右边是不是左边沿中轴翻转出来的真镜像',
      '普通档：10 题答对 8 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'One shape on the left, one on the right',
      'Decide whether the right one is a true mirror image of the left, flipped across the axis',
      'Normal: Get at least 8 of 10 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Eine Figur links, eine Figur rechts',
      'Entscheide, ob die rechte ein echtes Spiegelbild der linken ist, an der Mittelachse gekippt',
      'Normal: Mindestens 8 von 10 richtig genügen zum Bestehen; Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Une figure à gauche, une figure à droite',
      'Décidez si celle de droite est la vraie image miroir de celle de gauche, reflétée le long de l\'axe',
      'Normal : au moins 8 bonnes réponses sur 10 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'A la izquierda hay una figura y a la derecha otra',
      'Decide si la de la derecha es un reflejo auténtico de la izquierda respecto al eje central',
      'En Normal: superas el nivel si aciertas al menos 8 de 10 preguntas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'mirror_maze': {
    zh: [
      '屏幕是镜中的世界 —— 世界左右颠倒',
      '所以按「左」其实会往右走，「右」其实往左',
      '走到 🏁 算通关；步数耗尽就失败'
    ],
    en: [
      'The screen shows a mirrored world — left and right are swapped',
      'So pressing “left” actually goes right, and “right” goes left',
      'Reach the 🏁 to clear it; run out of steps and you fail'
    ]
  ,
    de: [
      'Der Bildschirm zeigt eine Spiegelwelt — links und rechts sind vertauscht',
      'Ein Tipp auf „links“ geht also nach rechts, und „rechts“ geht nach links',
      'Erreiche die 🏁, dann ist das Level geschafft; sind die Züge aufgebraucht, hast du verloren'
    ],
    fr: [
      'L\'écran montre un monde en miroir : la gauche et la droite sont inversées',
      'Ainsi, appuyer sur « gauche » vous fait aller à droite, et « droite » vous fait aller à gauche',
      'Atteignez le 🏁 pour valider le niveau ; si vous épuisez vos coups, vous échouez'
    ],
    es: [
      'La pantalla es un mundo en el espejo: el mundo está invertido de izquierda a derecha',
      'Así que si pulsas «izquierda» en realidad vas a la derecha, y «derecha» te lleva a la izquierda',
      'Superas el nivel si llegas a 🏁; si te quedas sin jugadas, pierdes'
    ]},
  'mirror_tracing': {
    zh: [
      '你在一面镜子上描线 —— 点左边，画出来的却在右边',
      '沿着目标形状一点点描过去',
      '关卡数随难度（2 / 3 / 4 关），全部画完算通关；笔数耗尽就失败（可以「擦掉」反悔）'
    ],
    en: [
      'You are tracing on a mirror — tap on the left and the line appears on the right',
      'Trace your way around the target shape',
      'Clear every round — the count depends on difficulty (2 / 3 / 4); run out of strokes and you fail (you can erase to undo)'
    ]
  ,
    de: [
      'Du zeichnest auf einem Spiegel — tippe links, und die Linie erscheint rechts',
      'Zeichne dich Stück für Stück an der Zielform entlang',
      'Die Zahl der Level hängt vom Schwierigkeitsgrad ab (2 / 3 / 4); zeichne alle fertig, dann ist das Level geschafft; sind die Striche aufgebraucht, hast du verloren (mit „Radieren“ kannst du zurücknehmen)'
    ],
    fr: [
      'Vous tracez sur un miroir : touchez à gauche et le trait apparaît à droite',
      'Suivez le contour de la forme cible petit à petit',
      'Le nombre de niveaux varie selon la difficulté (2 / 3 / 4) ; terminez-les tous pour valider le niveau ; si vous épuisez vos traits, vous échouez (vous pouvez « effacer » pour revenir en arrière)'
    ],
    es: [
      'Estás trazando una línea sobre un espejo: tocas a la izquierda y el trazo aparece a la derecha',
      'Repasa la figura objetivo poco a poco',
      'El número de niveles cambia con la dificultad (2 / 3 / 4); superas el nivel si completas todos; si te quedas sin trazos, pierdes (puedes «borrar» y rectificar)'
    ]},
  'navon_hierarchical': {
    zh: [
      '一张图里，大图形是一个字母，而构成它的小图形又是另一个字母',
      '每题两问都要答：大图是什么？小图是什么？',
      '12 题里每题两问全对才算这一题得分；答对 8 题以上算通关（时限随难度）'
    ],
    en: [
      'In one image the large shape is one letter, while the small shapes composing it spell another',
      'Each question asks both: what is the big letter, and what is the small one?',
      'A question only scores if both answers are right; score 8 of 12 to clear it (the time limit depends on difficulty)'
    ]
  ,
    de: [
      'In einem Bild ist die große Figur ein Buchstabe, und die kleinen Figuren, aus denen sie besteht, bilden einen anderen',
      'Jede Aufgabe fragt beides: Welcher Buchstabe ist der große, welcher der kleine?',
      'Eine Aufgabe zählt nur, wenn beide Antworten stimmen; 8 von 12 genügen zum Bestehen (das Zeitlimit hängt vom Schwierigkeitsgrad ab)'
    ],
    fr: [
      'Dans une même image, la grande figure est une lettre, et les petites figures qui la composent en forment une autre',
      'Chaque question en demande deux : quelle est la grande lettre ? quelle est la petite ?',
      'Une question ne compte que si les deux réponses sont justes ; au moins 8 bonnes réponses sur 12 pour valider le niveau (la limite de temps varie selon la difficulté)'
    ],
    es: [
      'En una imagen, la figura grande es una letra y las figuras pequeñas que la forman son otra letra',
      'Cada pregunta tiene dos partes: ¿qué letra es la grande? ¿Y la pequeña?',
      'En 12 preguntas, cada pregunta solo cuenta si aciertas las dos partes; superas el nivel si aciertas al menos 8 (el tiempo límite cambia con la dificultad)'
    ]},
  'odd_one_out': {
    zh: [
      '一格里密密麻麻排着一堆相同字符',
      '其中混进了一个「不一样的字符」',
      '普通档：把它点出来；10 题答对 8 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A grid is packed with identical characters',
      'One different character is hidden among them',
      'Normal: Tap it out; get at least 8 of 10 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Ein Raster ist dicht mit gleichen Zeichen gefüllt',
      'Ein einziges anderes Zeichen ist darunter versteckt',
      'Normal: Tippe es an; mindestens 8 von 10 richtig genügen zum Bestehen; Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Une grille est remplie de caractères identiques, serrés les uns contre les autres',
      'Un seul caractère différent s\'y est glissé',
      'Normal : touchez-le ; au moins 8 bonnes réponses sur 10 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'En una cuadrícula hay un montón de caracteres iguales apretados',
      'Entre ellos se ha colado un «carácter diferente»',
      'En Normal: tócalo; superas el nivel si aciertas al menos 8 de 10 preguntas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'paper_folding': {
    zh: [
      '纸被对折了两次，所以你看到的是左上角那四分之一',
      '在折好的纸上打孔',
      '展开后孔会镜像成四份；与目标图案完全一致算通关，步数用尽还没对上就失败'
    ],
    en: [
      'The paper is folded twice, so you only see the top-left quarter',
      'Punch holes into the folded paper',
      'When unfolded each hole mirrors into four — match the target exactly to clear it, or run out of moves and fail'
    ]
  ,
    de: [
      'Das Papier ist zweimal gefaltet, du siehst also nur das obere linke Viertel',
      'Stanze Löcher in das gefaltete Papier',
      'Beim Auffalten wird jedes Loch zu vier gespiegelten — triff das Zielmuster genau, dann ist das Level geschafft; gehen dir die Züge aus, hast du verloren'
    ],
    fr: [
      'Le papier a été plié deux fois : vous ne voyez donc que le quart supérieur gauche',
      'Perforez le papier plié',
      'Une fois déplié, chaque trou se reflète en quatre ; reproduisez exactement le motif cible pour valider le niveau, sinon vous échouez quand vos coups sont épuisés'
    ],
    es: [
      'El papel se ha doblado dos veces, así que ves el cuarto superior izquierdo de la hoja',
      'Haz agujeros en el papel doblado',
      'Al desplegarlo, los agujeros se reflejan cuatro veces; superas el nivel si coinciden exactamente con el patrón objetivo; si se te acaban las jugadas sin conseguirlo, pierdes'
    ]},
  'perspective_taking': {
    zh: [
      '房间里站着一位观察者，箭头表示他面朝的方向',
      '要按他看到的方位来选，不是按你的',
      '选出他视野里对应的那个物品；8 题答对 6 题以上算通关'
    ],
    en: [
      'An observer stands in the room, with an arrow showing which way he faces',
      'Answer from HIS point of view, not yours',
      'Pick the object in his view; get at least 6 of 8 right to clear it'
    ]
  ,
    de: [
      'Im Raum steht ein Beobachter, ein Pfeil zeigt, wohin er blickt',
      'Antworte aus seiner Sicht, nicht aus deiner',
      'Wähle den Gegenstand in seinem Blickfeld; mindestens 6 von 8 richtig genügen zum Bestehen'
    ],
    fr: [
      'Un observateur se tient dans la pièce, une flèche indique la direction de son regard',
      'Répondez selon SON point de vue, pas le vôtre',
      'Choisissez l\'objet qui se trouve dans son champ de vision ; au moins 6 bonnes réponses sur 8 pour valider le niveau'
    ],
    es: [
      'En la habitación hay un observador y una flecha indica hacia dónde mira',
      'Debes elegir según la posición que él ve, no la tuya',
      'Elige el objeto que corresponde a su campo de visión; superas el nivel si aciertas al menos 6 de 8 preguntas'
    ]},
  'pixel_mimic': {
    zh: [
      '左边是一张目标像素图',
      '在右边点格子，画出一样的图案（再点一次可以擦掉）',
      '64 格全部对上算通关；步数用尽还没画对就失败'
    ],
    en: [
      'A target pixel image sits on the left',
      'Tap cells on the right to reproduce it — tapping again erases',
      'Match all 64 cells to clear it; run out of moves before you do and you fail'
    ]
  ,
    de: [
      'Links siehst du das Ziel als Pixelbild',
      'Tippe rechts die Felder an und male dasselbe Muster (erneutes Tippen radiert)',
      'Alle 64 Felder müssen stimmen, dann ist das Level geschafft; gehen dir vorher die Züge aus, hast du verloren'
    ],
    fr: [
      'Une image pixel cible est affichée à gauche',
      'Touchez les cases de droite pour la reproduire (touchez à nouveau pour effacer)',
      'Reproduisez les 64 cases pour valider le niveau ; si vos coups s\'épuisent avant, vous échouez'
    ],
    es: [
      'A la izquierda hay una imagen de píxeles objetivo',
      'A la derecha, toca las casillas para dibujar el mismo patrón (toca otra vez para borrar)',
      'Superas el nivel si aciertas las 64 casillas; si se te acaban las jugadas sin lograrlo, pierdes'
    ]},
  'polyomino_tiling': {
    zh: [
      '挑一块骨牌，再点棋盘把它放下（点已经铺好的格子能拿起来）',
      '灰色的格子是墙，放不了',
      '把所有空格都铺满算通关；步数用尽还没铺满就失败'
    ],
    en: [
      'Pick a polyomino and tap the board to place it; tapping a placed piece picks it back up',
      'Grey cells are walls and cannot be used',
      'Cover every empty cell to clear it; run out of moves before that and you fail'
    ]
  ,
    de: [
      'Wähle einen Polyomino und tippe aufs Spielfeld, um ihn zu setzen (ein Tipp auf ein gesetztes Teil nimmt es wieder auf)',
      'Graue Felder sind Wände und nicht belegbar',
      'Decke alle leeren Felder ab, dann ist das Level geschafft; gehen dir vorher die Züge aus, hast du verloren'
    ],
    fr: [
      'Choisissez un polyomino, puis touchez le plateau pour le poser (toucher une pièce déjà posée la reprend)',
      'Les cases grises sont des murs : impossible d\'y poser quoi que ce soit',
      'Couvrez toutes les cases vides pour valider le niveau ; si vos coups s\'épuisent avant, vous échouez'
    ],
    es: [
      'Elige una pieza y toca el tablero para colocarla (toca una casilla ya ocupada para recogerla)',
      'Las casillas grises son muros y no se pueden ocupar',
      'Superas el nivel si cubres todas las casillas vacías; si se te acaban las jugadas sin cubrirlas, pierdes'
    ]},
  'shadow_pivot': {
    zh: [
      '给出一个原形，以及光源转过的角度',
      '从 4 张剪影里挑出「正好转过这个角度」的那一张',
      '6 题答对 4 题以上算通关'
    ],
    en: [
      'An original shape is shown, along with the angle the light source has turned',
      'Pick the shadow among four that shows exactly that rotation',
      'Get at least 4 of 6 right to clear it'
    ]
  ,
    de: [
      'Gegeben sind eine Ausgangsform und der Winkel, um den die Lichtquelle gedreht wurde',
      'Wähle unter 4 Silhouetten die, die genau um diesen Winkel gedreht ist',
      'Mindestens 4 von 6 richtig genügen zum Bestehen'
    ],
    fr: [
      'Une forme d\'origine est donnée, avec l\'angle dont la source lumineuse a tourné',
      'Parmi 4 ombres, choisissez celle qui correspond exactement à cette rotation',
      'Au moins 4 bonnes réponses sur 6 pour valider le niveau'
    ],
    es: [
      'Te dan una figura original y el ángulo que ha girado la fuente de luz',
      'Elige entre 4 siluetas la que corresponde «exactamente a ese giro»',
      'Superas el nivel si aciertas al menos 4 de 6 preguntas'
    ]},
  'shape_shifter': {
    zh: [
      '依次给出 4 个方格图',
      '找出它们之间的变换规律（每步转 90°？右移一格？多长一格？）',
      '挑出第 5 个；6 题答对 4 题以上算通关'
    ],
    en: [
      'Four grid figures appear in sequence',
      'Work out the transformation between them — each step rotates 90°, shifts right one, or grows by one?',
      'Pick the fifth; get at least 4 of 6 right to clear it'
    ]
  ,
    de: [
      'Vier Rasterfiguren erscheinen nacheinander',
      'Finde die Regel zwischen ihnen — dreht sich jeder Schritt um 90°, verschiebt er sich ein Feld nach rechts, wächst er um eins?',
      'Wähle das fünfte; mindestens 4 von 6 richtig genügen zum Bestehen'
    ],
    fr: [
      'Quatre figures sur grille s\'affichent l\'une après l\'autre',
      'Trouvez la transformation entre elles (rotation de 90° à chaque étape ? décalage d\'une case à droite ? une case de plus ?)',
      'Choisissez la 5e ; au moins 4 bonnes réponses sur 6 pour valider le niveau'
    ],
    es: [
      'Te muestran 4 cuadrículas de figuras en orden',
      'Descubre la regla de transformación entre ellas (¿gira 90° cada vez? ¿se mueve una casilla a la derecha? ¿se alarga una casilla?)',
      'Elige la 5.ª; superas el nivel si aciertas al menos 4 de 6 preguntas'
    ]},
  'silhouette_match': {
    zh: [
      '积木的颜色和花纹都不算数',
      '剪影只看轮廓 —— 挑出轮廓完全相同的那一张（转过的不算）',
      '6 题答对 4 题以上算通关'
    ],
    en: [
      'Colour and pattern do not count here',
      'Only the outline matters — pick the silhouette whose shape matches exactly (a rotated one does not count)',
      'Get at least 4 of 6 right to clear it'
    ]
  ,
    de: [
      'Farbe und Muster der Bausteine zählen nicht',
      'Bei der Silhouette zählt nur der Umriss — wähle die, deren Form genau passt (eine gedrehte zählt nicht)',
      'Mindestens 4 von 6 richtig genügen zum Bestehen'
    ],
    fr: [
      'La couleur et le motif des pièces ne comptent pas',
      'Seul le contour compte : choisissez la silhouette dont la forme est identique (une forme tournée ne compte pas)',
      'Au moins 4 bonnes réponses sur 6 pour valider le niveau'
    ],
    es: [
      'El color y el estampado de las piezas no cuentan',
      'En la silueta solo importa el contorno: elige la que tenga exactamente el mismo contorno (las giradas no cuentan)',
      'Superas el nivel si aciertas al menos 4 de 6 preguntas'
    ]},
  'symmetry': {
    zh: [
      '屏幕上一个 4×4 的图案',
      '判断它关于哪一条轴对称',
      '每题正确答案只有一条；8 题答对 6 题以上算通关'
    ],
    en: [
      'A 4×4 pattern appears',
      'Decide which axis it is symmetrical about',
      'Each question has exactly one right answer; get at least 6 of 8 right to clear it'
    ]
  ,
    de: [
      'Auf dem Bildschirm erscheint ein 4×4-Muster',
      'Entscheide, zu welcher Achse es symmetrisch ist',
      'Jede Aufgabe hat genau eine richtige Antwort; mindestens 6 von 8 richtig genügen zum Bestehen'
    ],
    fr: [
      'Un motif 4×4 s\'affiche à l\'écran',
      'Déterminez par rapport à quel axe il est symétrique',
      'Chaque question n\'a qu\'une bonne réponse ; au moins 6 bonnes réponses sur 8 pour valider le niveau'
    ],
    es: [
      'En la pantalla hay un patrón de 4×4',
      'Decide respecto a qué eje es simétrico',
      'Cada pregunta tiene una sola respuesta correcta; superas el nivel si aciertas al menos 6 de 8'
    ]},
  'tangram': {
    zh: [
      '用 4 块砖把阴影严丝合缝地铺满',
      '点已经铺好的砖可以把它取回来重放',
      '铺满算通关；12 次机会用完还没铺满就失败'
    ],
    en: [
      'Fit four tiles into the silhouette with no gaps',
      'Tap a placed tile to take it back and reposition it',
      'Cover it completely to clear it; run out of your 12 attempts and you fail'
    ]
  ,
    de: [
      'Fülle den Schatten mit 4 Kacheln ohne Lücke',
      'Ein Tipp auf eine gesetzte Kachel nimmt sie zurück, damit du sie neu setzt',
      'Vollständig bedeckt ist das Level geschafft; sind deine 12 Versuche aufgebraucht, hast du verloren'
    ],
    fr: [
      'Placez 4 pièces pour remplir exactement la silhouette, sans le moindre vide',
      'Touchez une pièce posée pour la reprendre et la replacer',
      'Remplissez-la complètement pour valider le niveau ; si vos 12 essais s\'épuisent avant, vous échouez'
    ],
    es: [
      'Cubre la sombra con 4 piezas sin dejar huecos',
      'Toca una pieza ya colocada para recogerla y volver a ponerla',
      'Superas el nivel si la cubres; si se te acaban las 12 oportunidades sin cubrirla, pierdes'
    ]},
  'topology': {
    zh: [
      '不看形状，只看「洞」',
      '两张图的洞数相同，就是拓扑等价（可以互相拉伸变过去）',
      '题数与通关线随难度变化（约七成）算通关'
    ],
    en: [
      'Ignore the shape and count the holes',
      'Two figures with the same number of holes are topologically equivalent — one can be stretched into the other',
      'The question count and pass line scale with difficulty (about 70%)'
    ]
  ,
    de: [
      'Ignoriere die Form und zähle die Löcher',
      'Zwei Figuren mit gleich vielen Löchern sind topologisch gleichwertig — eine lässt sich zur anderen verformen',
      'Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab (etwa siebzig Prozent)'
    ],
    fr: [
      'Ignorez la forme et ne comptez que les « trous »',
      'Deux figures qui ont le même nombre de trous sont topologiquement équivalentes : on peut étirer l\'une pour obtenir l\'autre',
      'Le nombre de questions et le seuil varient selon la difficulté (environ 70 %) pour valider le niveau'
    ],
    es: [
      'No mires la forma, mira los «agujeros»',
      'Si dos figuras tienen el mismo número de agujeros, son topológicamente equivalentes (puedes estirarlas hasta transformar una en otra)',
      'El número de preguntas y el mínimo para superar cambian con la dificultad; necesitas alrededor del 70 % para superar el nivel'
    ]},
  'tower_of_hanoi': {
    zh: [
      '把整摞盘子从最左边的柱子搬到最右边那根',
      '大盘不能压在小盘上面，一次只能搬一个',
      '搬完算通关；40 步还搬不完就失败'
    ],
    en: [
      'Move the whole stack of discs from the leftmost peg to the rightmost one',
      'A larger disc may never sit on a smaller one, and you move one at a time',
      'Finish the move to clear it; if 40 steps are not enough, you fail'
    ]
  ,
    de: [
      'Bringe den ganzen Scheibenstapel vom linken Stab auf den rechten',
      'Eine größere Scheibe darf nie auf einer kleineren liegen, und du bewegst immer nur eine',
      'Ist der Stapel umgezogen, ist das Level geschafft; reichen 40 Züge nicht, hast du verloren'
    ],
    fr: [
      'Déplacez toute la pile de disques du montant de gauche vers celui de droite',
      'Un grand disque ne peut jamais reposer sur un plus petit, et on ne déplace qu\'un disque à la fois',
      'Terminez le déménagement pour valider le niveau ; s\'il faut plus de 40 coups, vous échouez'
    ],
    es: [
      'Mueve toda la pila de discos del poste de más a la izquierda al de más a la derecha',
      'Un disco grande no puede quedar encima de uno pequeño y solo puedes mover uno a la vez',
      'Superas el nivel si terminas; si a las 40 jugadas aún no has terminado, pierdes'
    ]},
  'tower_of_london': {
    zh: [
      '一次搬一个球，而且大球不许压小球',
      '把三个球摆成目标的样子',
      '摆成算通关；步数超过「最少步数 + 5」就失败'
    ],
    en: [
      'Move one ball at a time, and a larger ball may never sit on a smaller one',
      'Arrange the three balls to match the goal',
      'Match it to clear it; exceed the minimum number of moves plus 5 and you fail'
    ]
  ,
    de: [
      'Bewege jeweils eine Kugel, und eine größere darf nie auf einer kleineren liegen',
      'Bringe die drei Kugeln in die Zielanordnung',
      'Ist sie erreicht, ist das Level geschafft; brauchst du mehr als die Mindestzüge + 5, hast du verloren'
    ],
    fr: [
      'Déplacez une bille à la fois, et une grosse bille ne peut jamais reposer sur une plus petite',
      'Disposez les trois billes comme sur le modèle cible',
      'Reproduisez la cible pour valider le niveau ; au-delà du nombre minimal de coups + 5, vous échouez'
    ],
    es: [
      'Mueve una bola a la vez y las grandes no pueden quedar encima de las pequeñas',
      'Coloca las tres bolas como en el objetivo',
      'Superas el nivel si lo logras; si superas «el mínimo de jugadas + 5», pierdes'
    ]},
  'trace_path': {
    zh: [
      '先看一遍亮起的路线，然后它会灭掉',
      '从 🚩 出发，按原来的路线一格一格点下去；点错就断线重来',
      '3 条路线全部描完算通关；断线 4 次就失败'
    ],
    en: [
      'Watch a route light up once, then it goes dark',
      'Starting from the 🚩, tap the route back cell by cell; a wrong tap breaks the line and restarts it',
      'Trace all 3 routes to clear it; four breaks and you fail'
    ]
  ,
    de: [
      'Sieh dir die aufleuchtende Route einmal an, danach erlischt sie',
      'Starte bei 🚩 und tippe die Route Feld für Feld nach; ein Fehltipp bricht die Linie und du beginnst neu',
      'Zeichne alle 3 Routen nach, dann ist das Level geschafft; vier Abbrüche und du hast verloren'
    ],
    fr: [
      'Regardez une fois le trajet s\'allumer, puis il s\'éteint',
      'Partez du 🚩 et retouchez le trajet case par case ; une erreur casse la ligne et la relance',
      'Tracez les 3 trajets pour valider le niveau ; à la 4e rupture, vous échouez'
    ],
    es: [
      'Observa primero la ruta que se ilumina; después se apagará',
      'Desde 🚩, toca las casillas de la ruta original una a una; si fallas, se corta y vuelves a empezar',
      'Superas el nivel si trazas las 3 rutas; si se corta 4 veces, pierdes'
    ]},
  'action_sequence_recall': {
    zh: [
      '屏幕上一个机器人依次做几个动作',
      '看清顺序，然后按同样的顺序把动作点一遍',
      '过完本档关数（4 / 6 / 8 关）算通关；错 3 次就失败'
    ],
    en: [
      'A robot performs a few actions in sequence',
      'Watch the order, then tap those same actions back in that order',
      'Clear the level quota (4 / 6 / 8 rounds depending on difficulty); three mistakes and you fail'
    ]
  ,
    de: [
      'Ein Roboter führt nacheinander mehrere Aktionen aus',
      'Merke dir die Reihenfolge und tippe dieselben Aktionen in derselben Reihenfolge an',
      'Schaffe das Runden-Soll dieser Stufe (4 / 6 / 8 Runden), dann ist das Level geschafft; drei Fehler und du hast verloren'
    ],
    fr: [
      'Un robot enchaîne plusieurs actions à l\'écran',
      'Observez l\'ordre, puis rejouez ces mêmes actions dans le même ordre',
      'Enchaînez le quota de manches de la difficulté (4 / 6 / 8) pour valider le niveau ; 3 erreurs et vous échouez'
    ],
    es: [
      'Un robot hace varias acciones en orden en la pantalla',
      'Fíjate en el orden y repite las acciones en el mismo orden',
      'Superas el nivel si completas todos los niveles de esta dificultad (4 / 6 / 8); si fallas 3 veces, pierdes'
    ]},
  'binary_matrix_rank_all': {
    zh: [
      '一个 6×6 的 0/1 矩阵',
      '点一行选中、再点另一行，就把后者异或上前者（秩不变；同样两行再点一遍即复原）',
      '用这个办法算出矩阵在模 2 下的秩；6 题答对 4 题以上算通关'
    ],
    en: [
      'A 6×6 matrix of zeros and ones',
      'Tap one row to select it, then another to XOR it into that one — the rank is unchanged, and repeating the same two rows restores it',
      'Use that to find the matrix rank over GF(2); get at least 4 of 6 right to clear it'
    ]
  ,
    de: [
      'Eine 6×6-Matrix aus Nullen und Einsen',
      'Tippe eine Zeile an, um sie zu wählen, dann eine weitere, um sie darauf zu XORen — der Rang bleibt gleich, und dieselben zwei Zeilen noch einmal stellen alles wieder her',
      'Bestimme so den Rang der Matrix modulo 2; mindestens 4 von 6 richtig genügen zum Bestehen'
    ],
    fr: [
      'Une matrice 6×6 de 0 et de 1',
      'Touchez une ligne pour la sélectionner, puis une autre pour y ajouter la première par XOR (le rang ne change pas ; les deux mêmes lignes une seconde fois et tout revient)',
      'Trouvez ainsi le rang de la matrice sur GF(2) ; au moins 4 bonnes réponses sur 6 pour valider le niveau'
    ],
    es: [
      'Una matriz de 0/1 de 6×6',
      'Toca una fila para seleccionarla y luego otra: la segunda se convierte en el XOR de ambas (el rango no cambia; si tocas las mismas dos filas otra vez, se restaura)',
      'Con este método, calcula el rango de la matriz en módulo 2; superas el nivel si aciertas al menos 4 de 6 preguntas'
    ]},
  'block_stacking_physics': {
    zh: [
      '三根柱子，各有自己的内宽和限高',
      '方块的宽度必须与柱子的内宽完全相等才塞得进 —— 不许悬空压边',
      '把清单上的方块全部放完算通关；某一根柱超高失衡就失败'
    ],
    en: [
      'Three columns, each with its own inner width and height limit',
      'A block only fits where its width exactly matches the column’s inner width — no overhanging edges',
      'Place every block on the list to clear it; if any column is overloaded and topples, you fail'
    ]
  ,
    de: [
      'Drei Säulen, jede mit eigener Innenbreite und Höhenbegrenzung',
      'Ein Klotz passt nur hinein, wenn seine Breite genau der Innenbreite der Säule entspricht — nichts darf überstehen',
      'Setze alle Klötze von der Liste, dann ist das Level geschafft; kippt eine Säule wegen Überhöhe um, hast du verloren'
    ],
    fr: [
      'Trois colonnes, chacune avec sa largeur intérieure et sa hauteur limite',
      'Un bloc n\'entre que si sa largeur correspond exactement à la largeur intérieure de la colonne : aucun bord ne peut dépasser',
      'Posez tous les blocs de la liste pour valider le niveau ; si une colonne est surchargée et bascule, vous échouez'
    ],
    es: [
      'Tres postes, cada uno con su propio ancho interior y altura máxima',
      'El ancho del bloque debe ser exactamente igual al ancho interior del poste para entrar: no puede sobresalir ni quedar en el aire',
      'Superas el nivel si colocas todos los bloques de la lista; si un poste se sobrecarga y pierde el equilibrio, pierdes'
    ]},
  'chain_reaction': {
    zh: [
      '棋盘每格有自己的容量（等于它的邻居数）',
      '点一下给某格加一个光点；一旦超过容量就「炸」—— 那格清空，四邻各 +1，可以连锁下去',
      '一次点击让全盘每一格都炸开算通关；步数用尽就失败'
    ],
    en: [
      'Each cell has a capacity equal to its number of neighbours',
      'A tap adds one light to that cell; once it exceeds capacity it bursts — the cell empties and each neighbour gains one, which can chain',
      'Clear it with a single tap that sets the whole board bursting; run out of moves and you fail'
    ]
  ,
    de: [
      'Jedes Feld des Spielfelds hat eine Kapazität, die seiner Zahl an Nachbarn entspricht',
      'Ein Tipp fügt einem Feld einen Lichtpunkt hinzu; überschreitet es seine Kapazität, platzt es — das Feld leert sich, jeder Nachbar bekommt +1, und das kann sich ketten',
      'Ein einziger Tipp, der das ganze Spielfeld platzen lässt, schafft das Level; sind die Züge aufgebraucht, hast du verloren'
    ],
    fr: [
      'Chaque case du plateau a sa propre capacité (égale à son nombre de voisines)',
      'Un appui ajoute un point lumineux dans une case ; dès qu\'elle dépasse sa capacité, elle « explose » : la case se vide et chacune de ses voisines gagne 1, ce qui peut enchaîner',
      'Faites exploser toutes les cases du plateau en un seul appui pour valider le niveau ; si vous épuisez vos coups, vous échouez'
    ],
    es: [
      'Cada casilla del tablero tiene su propia capacidad (igual al número de vecinos)',
      'Toca para añadir un punto de luz a una casilla; si supera su capacidad, «explota»: la casilla se vacía, cada vecino recibe +1 y la reacción puede encadenarse',
      'Superas el nivel si consigues que todas las casillas del tablero exploten con un solo toque; si se te acaban las jugadas, pierdes'
    ]},
  'color_match': {
    zh: [
      '5×5 的彩盘',
      '点中的格子如果和四邻有同色，就连同那一整片同色一起消掉',
      '消完会塌落、空列左移、顶部补新色；在步数内达到目标分算通关'
    ],
    en: [
      'A 5×5 board of colours',
      'If the tapped cell touches a neighbour of the same colour, that whole connected patch clears together',
      'The rest collapses, empty columns shift left and new colours drop in; hit the target score within the move limit to clear it'
    ]
  ,
    de: [
      'Ein Spielfeld mit 5×5 Farben',
      'Wenn das angetippte Feld einen Nachbarn gleicher Farbe hat, verschwindet die ganze zusammenhängende Fläche dieser Farbe',
      'Der Rest rutscht nach, leere Spalten wandern nach links, oben kommen neue Farben nach; erreiche die Zielpunktzahl innerhalb des Zuglimits, dann ist das Level geschafft'
    ],
    fr: [
      'Un plateau de couleurs en 5×5',
      'Si la case touchée a une voisine de la même couleur, toute cette zone de couleur reliée disparaît d\'un coup',
      'Le reste s\'effondre, les colonnes vides se décalent vers la gauche et de nouvelles couleurs tombent du haut ; atteignez le score objectif dans la limite de coups pour valider le niveau'
    ],
    es: [
      'Un tablero de colores de 5×5',
      'Si la casilla que tocas comparte color con alguna vecina, se elimina junto con toda esa zona del mismo color',
      'Al eliminar, las piezas caen, las columnas vacías se desplazan a la izquierda y entran nuevos colores por arriba; superas el nivel si alcanzas la puntuación objetivo dentro del límite de jugadas'
    ]},
  'complex_folding_nets': {
    zh: [
      '一条纸条沿标线依次对折（折痕可能在中间或四分之一处）',
      '每一次对折都会让纸层叠起来',
      '问标记处一共叠了几层；题数与通关线随难度变化（约七成）'
    ],
    en: [
      'A strip of paper is folded along marked lines one after another, at the middle or the quarter mark',
      'Each fold doubles up the layers of paper',
      'Say how many layers sit at the marked point; the question count and pass line scale with difficulty (about 70%)'
    ]
  ,
    de: [
      'Ein Papierstreifen wird nacheinander an markierten Linien gefaltet — in der Mitte oder beim Viertel',
      'Jede Faltung verdoppelt die Papierlagen',
      'Sag, wie viele Lagen an der markierten Stelle liegen; Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab (etwa siebzig Prozent)'
    ],
    fr: [
      'Une bande de papier est pliée le long de lignes marquées, l\'une après l\'autre (au milieu ou au quart)',
      'Chaque pli fait s\'empiler les couches de papier',
      'Dites combien de couches s\'empilent au point marqué ; le nombre de questions et le seuil varient selon la difficulté (environ 70 %)'
    ],
    es: [
      'Una tira de papel se dobla sucesivamente por las marcas (los pliegues pueden estar en el centro o a una cuarta parte)',
      'Cada doblez hace que las capas de papel se apilen',
      'Te preguntan cuántas capas hay en total en la marca; el número de preguntas y el mínimo para superar cambian con la dificultad (alrededor del 70 %)'
    ]},
  'counting_sheep': {
    zh: [
      '狼披着羊皮混进了羊圈：一只羊 🐑 占 1 格，一头狼 🐺 占 2 格',
      '题型一「按格数」：一共占了几格；题型二「按只数」：真正的羊有几只',
      '普通档：10 题答对 7 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'Wolves are hiding among the sheep: each sheep 🐑 takes one cell, each wolf 🐺 takes two',
      'One question type asks how many cells are occupied; the other asks how many actual sheep there are',
      'Normal: Get at least 7 of 10 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Wölfe stecken im Schafspelz: ein Schaf 🐑 belegt 1 Feld, ein Wolf 🐺 belegt 2',
      'Ein Aufgabentyp fragt, wie viele Felder belegt sind; der andere, wie viele echte Schafe es sind',
      'Normal: Mindestens 7 von 10 richtig genügen zum Bestehen; Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Des loups déguisés se cachent parmi les moutons : un mouton 🐑 occupe 1 case, un loup 🐺 en occupe 2',
      'Un type de question demande combien de cases sont occupées au total ; l\'autre, combien il y a de vrais moutons',
      'Normal : au moins 7 bonnes réponses sur 10 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Un lobo se ha disfrazado con piel de oveja y se ha colado en el corral: una oveja 🐑 ocupa 1 casilla y un lobo 🐺 ocupa 2',
      'Tipo 1, «por número de casillas»: ¿cuántas casillas ocupan en total? Tipo 2, «por número de animales»: ¿cuántas ovejas de verdad hay?',
      'En Normal: superas el nivel si aciertas al menos 7 de 10 preguntas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'cross_section_slice': {
    zh: [
      '5×5×5 的方块堆，只画出第 h 层的平面图（黑格有方块、灰格是空的）',
      '要靠这张平面图逆推这一层一共有几个方块',
      '普通档：8 题答对 6 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A 5×5×5 stack of blocks, with only layer h drawn as a plan view (black cells hold blocks, grey are empty)',
      'Deduce from that plan how many blocks are on this layer',
      'Normal: Get at least 6 of 8 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Ein Klötzchenstapel aus 5×5×5, gezeichnet ist nur der Grundriss der Schicht h (schwarze Felder tragen Klötze, graue sind leer)',
      'Leite aus diesem Grundriss ab, wie viele Klötze auf dieser Schicht liegen',
      'Normal: Mindestens 6 von 8 richtig genügen zum Bestehen; Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Un empilement de blocs 5×5×5, dont seule la couche h est dessinée en vue de dessus (cases noires = blocs, cases grises = vide)',
      'Déduisez de ce plan combien de blocs se trouvent sur cette couche',
      'Normal : au moins 6 bonnes réponses sur 8 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Una pila de bloques de 5×5×5, pero solo se dibuja la planta de la capa h (las casillas negras tienen bloques y las grises están vacías)',
      'A partir de esa planta, deduce cuántos bloques hay en esa capa',
      'En Normal: superas el nivel si aciertas al menos 6 de 8 preguntas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'cryptogram_all': {
    zh: [
      '一段凯撒移位密文 —— 每个字母都被整体平移了 k 位',
      '密钥只露出其中几位，其余要靠四个候选词反推',
      '推出原词；题数与通关线随难度变化（约七成）算通关'
    ],
    en: [
      'A Caesar-shifted ciphertext where every letter has been moved by k places',
      'Only a few key letters are revealed — recover the rest by working back from four candidate words',
      'Recover the original word; the question count and pass line scale with difficulty (about 70%)'
    ]
  ,
    de: [
      'Ein Caesar-Chiffrat, in dem jeder Buchstabe um k Stellen verschoben ist',
      'Nur einige Stellen des Schlüssels sind aufgedeckt, den Rest erschließt du über vier Auswahlwörter',
      'Finde das ursprüngliche Wort; Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab (etwa siebzig Prozent)'
    ],
    fr: [
      'Un texte chiffré par décalage de César : chaque lettre a été décalée de k rangs',
      'Seules quelques lettres de la clé sont révélées ; retrouvez le reste en remontant depuis quatre mots candidats',
      'Retrouvez le mot d\'origine ; le nombre de questions et le seuil varient selon la difficulté (environ 70 %) pour valider le niveau'
    ],
    es: [
      'Un texto cifrado con César: cada letra se ha desplazado k posiciones',
      'Solo se revelan algunas letras de la clave; el resto hay que deducirlo con las cuatro palabras candidatas',
      'Deduce las palabras originales; el número de preguntas y el mínimo para superar cambian con la dificultad (alrededor del 70 %)'
    ]},
  'directions_recall': {
    zh: [
      '一串箭头依次闪出',
      '凭记忆按原来的顺序把它们点回来',
      '共 5 关，长度从 3 加到 7；点错本关就失败，自动进下一关（回放不扣分）'
    ],
    en: [
      'A string of arrows flashes past in order',
      'Tap them back in the original order from memory',
      'Five rounds growing from 3 arrows to 7; a wrong tap fails that round and moves you on (replays cost nothing)'
    ]
  ,
    de: [
      'Eine Reihe Pfeile leuchtet nacheinander auf',
      'Tippe sie aus dem Gedächtnis in der ursprünglichen Reihenfolge nach',
      '5 Runden mit wachsender Länge von 3 auf 7; ein Fehltipp lässt die Runde scheitern, und du gehst automatisch weiter (Wiederholungen kosten nichts)'
    ],
    fr: [
      'Une suite de flèches clignote l\'une après l\'autre',
      'Retouchez-les de mémoire dans l\'ordre d\'origine',
      '5 manches en tout, la longueur passant de 3 à 7 ; une erreur fait échouer la manche et vous passez automatiquement à la suivante (les relectures ne coûtent rien)'
    ],
    es: [
      'Una serie de flechas parpadea en orden',
      'De memoria, tócalas en el mismo orden',
      'Son 5 niveles y la longitud va de 3 a 7; si fallas un nivel, lo pierdes y pasas automáticamente al siguiente (repetir no resta puntos)'
    ]},
  'distractor_matrix': {
    zh: [
      '4×4 的符号矩阵里混着两种符号',
      '要在限时内数出目标那一种的个数',
      '干扰项会越来越多；题数与通关线随难度变化（约七成）'
    ],
    en: [
      'Two kinds of symbol are mixed in a 4×4 matrix',
      'Count how many of the target kind there are, against the clock',
      'Distractors increase as you go; the question count and pass line scale with difficulty (about 70%)'
    ]
  ,
    de: [
      'In einer 4×4-Matrix sind zwei Sorten Zeichen gemischt',
      'Zähle gegen die Uhr, wie viele es vom Zielzeichen sind',
      'Die Störzeichen werden mehr; Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab (etwa siebzig Prozent)'
    ],
    fr: [
      'Deux sortes de symboles sont mêlées dans une matrice 4×4',
      'Comptez combien il y a de symboles du type demandé, contre la montre',
      'Les distracteurs augmentent au fil des questions ; le nombre de questions et le seuil varient selon la difficulté (environ 70 %)'
    ],
    es: [
      'En una matriz de símbolos de 4×4 hay dos tipos de símbolos mezclados',
      'Cuenta cuántos hay del tipo objetivo dentro del tiempo límite',
      'Los distractores van aumentando; el número de preguntas y el mínimo para superar cambian con la dificultad (alrededor del 70 %)'
    ]},
  'einstein_riddle': {
    zh: [
      '三栋排屋、三种宠物，谜面给出若干线索',
      '所有线索合起来只能推出唯一答案',
      '点格子循环切换宠物（🐱🐟🐦，不能重复）；三项都填对算通关'
    ],
    en: [
      'Three houses in a row and three pets, with a handful of clues',
      'Together the clues admit exactly one arrangement',
      'Tap a cell to cycle its pet (🐱🐟🐦, no repeats); fill all three correctly to clear it'
    ]
  ,
    de: [
      'Drei Reihenhäuser, drei Haustiere, dazu einige Hinweise',
      'Zusammen lassen die Hinweise nur genau eine Anordnung zu',
      'Tippe ein Feld an, um das Tier durchzuschalten (🐱🐟🐦, keine Dopplung); alle drei richtig gesetzt, dann ist das Level geschafft'
    ],
    fr: [
      'Trois maisons alignées, trois animaux, et quelques indices',
      'Pris ensemble, les indices n\'admettent qu\'une seule solution',
      'Touchez une case pour faire défiler les animaux (🐱🐟🐦, sans répétition) ; remplissez correctement les trois pour valider le niveau'
    ],
    es: [
      'Tres casas adosadas y tres mascotas; el acertijo da varias pistas',
      'Todas las pistas juntas permiten deducir una única respuesta',
      'Toca las casillas para cambiar de mascota (🐱🐟🐦, sin repetir); superas el nivel si aciertas las tres'
    ]},
  'fact_binder': {
    zh: [
      '左栏 5 条事实，右栏 5 个答案（已经打乱）',
      '左右各点一个就完成一次配对，配对正确会变绿',
      '5 组全部绑定算通关；失误满 3 次就失败'
    ],
    en: [
      'Five facts on the left, their five answers shuffled on the right',
      'Tap one on each side to bind them; a correct pairing turns green',
      'Bind all 5 pairs to clear it; three mistakes and you fail'
    ]
  ,
    de: [
      'Fünf Fakten links, ihre fünf Antworten rechts — durcheinandergewürfelt',
      'Tippe links und rechts je eins an, um sie zu verbinden; ein richtiges Paar wird grün',
      'Verbinde alle 5 Paare, dann ist das Level geschafft; drei Fehler und du hast verloren'
    ],
    fr: [
      'Cinq faits à gauche, leurs cinq réponses mélangées à droite',
      'Touchez un élément de chaque côté pour former une paire ; une paire correcte passe au vert',
      'Associez les 5 paires pour valider le niveau ; 3 erreurs et vous échouez'
    ],
    es: [
      '5 hechos en la columna izquierda y 5 respuestas en la derecha (ya desordenadas)',
      'Toca uno de cada lado para completar una pareja; si es correcta, se pone verde',
      'Superas el nivel si emparejas los 5 pares; si acumulas 3 fallos, pierdes'
    ]},
  'gear_train_direction': {
    zh: [
      '一串齿轮首尾相接',
      '看每个连接处是啮合（反向）还是皮带（同向）',
      '一段段推理下去，判断末端那个齿轮的转向；过完本档题数（普通 8 题）算通关，答错 3 题就失败'
    ],
    en: [
      'A train of gears joins end to end',
      'Check whether each link is meshed (reverses) or belted (same direction)',
      'Reason along the chain to the last gear’s direction; clear every question in the round (8 on Normal), three wrong answers and you fail'
    ]
  ,
    de: [
      'Eine Kette von Zahnrädern greift Ende an Ende ineinander',
      'Achte darauf, ob eine Verbindung kämmt (gegenläufig) oder über einen Riemen läuft (gleichläufig)',
      'Schließe dich Glied für Glied vor und bestimme die Drehrichtung des letzten Zahnrads; schaffe alle Aufgaben der Stufe (8 auf Normal), dann ist das Level geschafft — drei falsche Antworten und du hast verloren'
    ],
    fr: [
      'Une chaîne d\'engrenages reliés bout à bout',
      'Regardez si chaque liaison est un engrenage (sens inverse) ou une courroie (même sens)',
      'Raisonnez de proche en proche jusqu\'au sens de rotation du dernier engrenage ; terminez toutes les questions de la manche (8 en normal) pour valider le niveau ; 3 mauvaises réponses et vous échouez'
    ],
    es: [
      'Una cadena de engranajes conectados uno tras otro',
      'Mira si cada conexión es por engranaje (sentido contrario) o por correa (mismo sentido)',
      'Razona tramo a tramo y determina el sentido de giro del último engranaje; superas el nivel si completas todas las preguntas de esta dificultad (8 en Normal), y si fallas 3, pierdes'
    ]},
  'geometric_vision': {
    zh: [
      'A、B 两块图形，各自由 12 个小方格里的若干格拼成',
      '比一比哪一块占的格子更多',
      '题数随难度变化（普通 10 题）；全过算通关，答错 3 题就失败'
    ],
    en: [
      'Two shapes A and B, each assembled from some of the cells in a 12-cell grid',
      'Decide which one covers more cells',
      'The number of questions scales with difficulty (10 on Normal); clear them all to win, three wrong answers and you fail'
    ]
  ,
    de: [
      'Zwei Figuren A und B, jede aus einigen der Zellen eines Rasters mit 12 Feldern gebildet',
      'Vergleiche, welche von beiden mehr Felder belegt',
      'Die Zahl der Aufgaben hängt vom Schwierigkeitsgrad ab (10 auf Normal); schaffe sie alle, dann ist das Level geschafft — drei falsche Antworten und du hast verloren'
    ],
    fr: [
      'Deux figures A et B, chacune composée de certaines cases d\'une grille de 12 cases',
      'Déterminez laquelle couvre le plus de cases',
      'Le nombre de questions varie selon la difficulté (10 en normal) ; répondez à toutes pour valider le niveau, 3 mauvaises réponses et vous échouez'
    ],
    es: [
      'Dos figuras, A y B, cada una formada por varias de las 12 casillas pequeñas',
      'Compara cuál de las dos ocupa más casillas',
      'El número de preguntas cambia con la dificultad (10 en Normal); superas el nivel si las completas todas, y si fallas 3 preguntas, pierdes'
    ]},
  'graph_coordinate_plot': {
    zh: [
      '网格是一张 5×5 的画布',
      '按给出的坐标顺序依次点格子',
      '8 个点全部按顺序点亮，会围出一个菱形；全部点上算通关，点错 3 次就失败'
    ],
    en: [
      'The grid is a 5×5 canvas',
      'Tap the cells in the coordinate order given',
      'Light all 8 in sequence and a diamond takes shape; plot them all to clear it, three wrong taps and you fail'
    ]
  ,
    de: [
      'Das Raster ist eine 5×5-Leinwand',
      'Tippe die Felder in der angegebenen Koordinaten-Reihenfolge an',
      'Leuchten alle 8 Punkte der Reihe nach auf, entsteht eine Raute; setze alle, dann ist das Level geschafft — drei Fehltipps und du hast verloren'
    ],
    fr: [
      'La grille est une toile de 5×5',
      'Touchez les cases dans l\'ordre des coordonnées données',
      'Allumez les 8 points dans l\'ordre et un losange se dessine ; posez-les tous pour valider le niveau, 3 mauvaises touches et vous échouez'
    ],
    es: [
      'La cuadrícula es un lienzo de 5×5',
      'Toca las casillas en el orden de las coordenadas indicadas',
      'Si iluminas los 8 puntos en orden, formarán un rombo; superas el nivel si los tocas todos, y si fallas 3 veces, pierdes'
    ]},
  'gravity_sort': {
    zh: [
      '点一列，整列会按重力塌落下来',
      '同色叠在一起就会被消掉',
      '22 步内清空棋盘算通关'
    ],
    en: [
      'Tap a column and it collapses under gravity',
      'Same colours landing together are cleared away',
      'Empty the board within 22 moves to clear it'
    ]
  ,
    de: [
      'Tippe eine Spalte an, und sie stürzt unter der Schwerkraft zusammen',
      'Gleiche Farben, die aufeinandertreffen, verschwinden',
      'Räume das Spielfeld innerhalb von 22 Zügen leer, dann ist das Level geschafft'
    ],
    fr: [
      'Touchez une colonne : elle s\'effondre sous la gravité',
      'Les blocs de même couleur qui se rejoignent disparaissent',
      'Videz le plateau en 22 coups pour valider le niveau'
    ],
    es: [
      'Toca una columna y toda la columna cae por la gravedad',
      'Las piezas del mismo color que quedan juntas se eliminan',
      'Superas el nivel si vacías el tablero en 22 jugadas'
    ]},
  'logical_syllogisms': {
    zh: [
      '给出两个前提和一个结论',
      '判断这个推理是否站得住（结论是不是真的能从前提推出来）',
      '题数随难度变化（普通 6 题）；答对约七成算通关'
    ],
    en: [
      'Two premises and a conclusion are given',
      'Decide whether the reasoning holds — does the conclusion really follow from the premises?',
      'The number of questions scales with difficulty (6 on Normal); get about seven in ten right to clear it'
    ]
  ,
    de: [
      'Gegeben sind zwei Prämissen und eine Schlussfolgerung',
      'Entscheide, ob der Schluss trägt — folgt die Konklusion wirklich aus den Prämissen?',
      'Die Zahl der Aufgaben hängt vom Schwierigkeitsgrad ab (6 auf Normal); etwa siebzig Prozent richtig genügen zum Bestehen'
    ],
    fr: [
      'Deux prémisses et une conclusion vous sont données',
      'Décidez si ce raisonnement tient : la conclusion découle-t-elle vraiment des prémisses ?',
      'Le nombre de questions varie selon la difficulté (6 en normal) ; environ sept bonnes réponses sur dix pour valider le niveau'
    ],
    es: [
      'Te dan dos premisas y una conclusión',
      'Decide si el razonamiento se sostiene (si la conclusión se deduce de verdad de las premisas)',
      'El número de preguntas cambia con la dificultad (6 en Normal); superas el nivel si aciertas alrededor del 70 %'
    ]},
  'maze_nav_3d': {
    zh: [
      '一个 5×5×3 的立体迷宫',
      '用方向键在水平面上移动，用 ↑↓ 按钮换一层',
      '从起点走到终点算通关；步数越少分越高'
    ],
    en: [
      'A 5×5×3 three-dimensional maze',
      'Use the arrow keys to move within a level and the ↑↓ buttons to change floors',
      'Get from start to finish to clear it; fewer steps scores higher'
    ]
  ,
    de: [
      'Ein dreidimensionales Labyrinth mit 5×5×3',
      'Bewege dich mit den Pfeiltasten in der Ebene und wechsle mit den ↑↓-Tasten die Etage',
      'Komme vom Start ins Ziel, dann ist das Level geschafft; weniger Züge geben mehr Punktzahl'
    ],
    fr: [
      'Un labyrinthe en 3D de 5×5×3',
      'Déplacez-vous avec les flèches sur le plan horizontal et changez d\'étage avec les boutons ↑↓',
      'Allez du départ à l\'arrivée pour valider le niveau ; moins vous faites de coups, plus le score est élevé'
    ],
    es: [
      'Un laberinto tridimensional de 5×5×3',
      'Muévete por el plano horizontal con las flechas y cambia de capa con los botones ↑↓',
      'Superas el nivel si vas del inicio a la meta; cuantas menos jugadas, más puntos'
    ]},
  'multi_track_counter': {
    zh: [
      '三条轨道上各有东西在持续增加',
      '你不能一条条数完 —— 要凭眼力同时跟住三路，报出总数',
      '3 轮，每轮速度 +1；误差不超过 2 算通关'
    ],
    en: [
      'Things keep growing along three separate tracks',
      'You cannot count them one by one — track all three at once and report the total',
      'Three rounds, each a little faster; finish within an error of 2 to clear it'
    ]
  ,
    de: [
      'Auf drei getrennten Bahnen wächst laufend etwas heran',
      'Zähl sie nicht einzeln ab — behalte alle drei gleichzeitig im Auge und nenne die Gesamtzahl',
      '3 Runden, jede etwas schneller; höchstens 2 daneben, dann ist das Level geschafft'
    ],
    fr: [
      'Des objets s\'accumulent sans arrêt sur trois pistes',
      'Impossible de les compter un par un : suivez les trois pistes à la fois du regard et annoncez le total',
      '3 manches, avec +1 de vitesse à chaque manche ; une erreur de 2 au maximum pour valider le niveau'
    ],
    es: [
      'En tres pistas hay cosas que aumentan sin parar',
      'No puedes contarlas una a una: tienes que seguir las tres a la vez con la vista y decir el total',
      '3 rondas, y la velocidad sube +1 en cada una; superas el nivel si el error no supera 2'
    ]},
  'odd_rotation': {
    zh: [
      '一格里排着一堆相同图形',
      '其中只有一个转了 90°，其余都停在同一角度',
      '普通档：把转过的那个点出来；10 题答对 8 题以上算通关；题数与通关线随难度变化'
    ],
    en: [
      'A grid is filled with identical shapes',
      'Exactly one of them is rotated 90° while the rest sit at the same angle',
      'Normal: Tap the rotated one; get at least 8 of 10 right to clear it; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Ein Raster voller gleicher Formen',
      'Genau eine ist um 90° gedreht, alle anderen stehen im selben Winkel',
      'Normal: Tippe die gedrehte an; mindestens 8 von 10 richtig genügen zum Bestehen; Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Une grille est remplie de figures identiques',
      'Une seule a tourné de 90°, toutes les autres sont au même angle',
      'Normal : touchez celle qui a tourné ; au moins 8 bonnes réponses sur 10 pour valider le niveau ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'En una cuadrícula hay muchas figuras iguales',
      'Solo una ha girado 90°; las demás están en el mismo ángulo',
      'En Normal: señala la que ha girado; superas el nivel si aciertas al menos 8 de 10 preguntas; el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'path_recall': {
    zh: [
      '格子会依次亮起，连成一条路径',
      '看完之后，按同样的顺序把这条路径点出来',
      '连过 6 轮（路径从 3 格加到 8 格）算通关；点错一格就失败'
    ],
    en: [
      'Cells light up one after another, tracing a path',
      'Afterwards, tap that path back in the same order',
      'Clear 6 rounds (paths growing from 3 cells to 8) to win; one wrong cell and you fail'
    ]
  ,
    de: [
      'Die Felder leuchten nacheinander auf und bilden einen Pfad',
      'Tippe den Pfad danach in derselben Reihenfolge nach',
      'Schaffe 6 Runden (der Pfad wächst von 3 auf 8 Felder), dann ist das Level geschafft; ein falsches Feld und du hast verloren'
    ],
    fr: [
      'Des cases s\'allument l\'une après l\'autre et dessinent un chemin',
      'Ensuite, retouchez ce chemin dans le même ordre',
      'Enchaînez 6 manches (le chemin passe de 3 à 8 cases) pour valider le niveau ; une seule case fausse et vous échouez'
    ],
    es: [
      'Las casillas se iluminan en orden y forman un camino',
      'Cuando terminen, toca el camino en el mismo orden',
      'Superas el nivel si completas 6 rondas (el camino va de 3 a 8 casillas); si fallas una casilla, pierdes'
    ]},
  'perspective_shift_view': {
    zh: [
      '给一张俯视图，以及一个观察方向',
      '选出「从那一侧看过去」会看到的排列',
      '题数与通关线随难度变化（约七成）算通关'
    ],
    en: [
      'A top-down view is shown along with a viewing direction',
      'Pick the arrangement you would see looking in from that side',
      'The question count and pass line scale with difficulty (about 70%)'
    ]
  ,
    de: [
      'Gegeben sind eine Draufsicht und eine Blickrichtung',
      'Wähle die Anordnung, die du von dieser Seite aus siehst',
      'Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab (etwa siebzig Prozent)'
    ],
    fr: [
      'Une vue de dessus vous est donnée, avec une direction d\'observation',
      'Choisissez la disposition que vous verriez en regardant depuis ce côté',
      'Le nombre de questions et le seuil varient selon la difficulté (environ 70 %) pour valider le niveau'
    ],
    es: [
      'Te dan una vista desde arriba y una dirección de observación',
      'Elige la disposición que se vería «desde ese lado»',
      'El número de preguntas y el mínimo para superar cambian con la dificultad (alrededor del 70 %)'
    ]},
  'room_inspector': {
    zh: [
      '屏幕上下各有一间房间',
      '下面那间有 3 处摆设和上面不一样',
      '把 3 处都点出来算通关；错点 3 次或超过时限就失败（时限随难度变化）'
    ],
    en: [
      'Two rooms are shown, one above the other',
      'The lower room has 3 items arranged differently',
      'Spot all 3 to clear it; three wrong taps or running past the time limit (which scales with difficulty) and you fail'
    ]
  ,
    de: [
      'Zwei Zimmer sind übereinander zu sehen',
      'Im unteren sind 3 Dinge anders angeordnet als im oberen',
      'Finde alle 3, dann ist das Level geschafft; drei Fehltipps oder über dem Zeitlimit (das vom Schwierigkeitsgrad abhängt), und du hast verloren'
    ],
    fr: [
      'Deux pièces sont affichées, l\'une au-dessus de l\'autre',
      'Dans celle du bas, 3 objets sont disposés autrement',
      'Repérez les 3 pour valider le niveau ; 3 mauvaises touches ou un dépassement de la limite de temps (qui varie selon la difficulté) et vous échouez'
    ],
    es: [
      'En la pantalla hay una habitación arriba y otra abajo',
      'En la de abajo hay 3 detalles distintos de la de arriba',
      'Superas el nivel si señalas los 3; si fallas 3 toques o se acaba el tiempo, pierdes (el tiempo cambia con la dificultad)'
    ]},
  'rotating_maze': {
    zh: [
      '7×7 的迷宫，但你每走 2 步，整个迷宫会顺时针转 90°',
      '所以刚记住的路会在脚下转走',
      '走到出口 🏁 算通关；步数用尽就失败'
    ],
    en: [
      'A 7×7 maze — but every 2 steps the whole maze rotates 90° clockwise',
      'So the route you just memorised turns away beneath you',
      'Reach the 🏁 exit to clear it; run out of steps and you fail'
    ]
  ,
    de: [
      'Ein 7×7-Labyrinth — doch alle 2 Züge dreht sich das ganze Labyrinth um 90° im Uhrzeigersinn',
      'Die Route, die du gerade im Kopf hattest, dreht sich also unter dir weg',
      'Erreiche den Ausgang 🏁, dann ist das Level geschafft; sind die Züge aufgebraucht, hast du verloren'
    ],
    fr: [
      'Un labyrinthe 7×7, mais tous les 2 pas, tout le labyrinthe tourne de 90° dans le sens horaire',
      'Le chemin que vous venez de mémoriser tourne donc sous vos pieds',
      'Atteignez la sortie 🏁 pour valider le niveau ; si vous épuisez vos coups, vous échouez'
    ],
    es: [
      'Un laberinto de 7×7, pero cada 2 jugadas todo el laberinto gira 90° en sentido horario',
      'Así que el camino que acabas de memorizar gira bajo tus pies',
      'Superas el nivel si llegas a la salida 🏁; si te quedas sin jugadas, pierdes'
    ]},
  'silhouette_match_ortho': {
    zh: [
      '三层 3×3 的方块叠在一起',
      '从正上方看下去（正投影）会得到哪个剪影？只要那一格有方块就算',
      '题数与通关线随难度变化（约七成）算通关'
    ],
    en: [
      'Three 3×3 layers of blocks are stacked',
      'Which silhouette do you get looking straight down from above? A cell counts if any layer has a block there',
      'The question count and pass line scale with difficulty (about 70%)'
    ]
  ,
    de: [
      'Drei 3×3-Schichten Klötze sind übereinander gestapelt',
      'Welche Silhouette ergibt sich von direkt oben (Orthogonalprojektion)? Ein Feld zählt, sobald in irgendeiner Schicht ein Klotz darauf liegt',
      'Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab (etwa siebzig Prozent)'
    ],
    fr: [
      'Trois couches de blocs 3×3 sont empilées',
      'Quelle silhouette obtient-on en regardant droit d\'en haut (projection orthogonale) ? Une case compte dès qu\'une couche y a un bloc',
      'Le nombre de questions et le seuil varient selon la difficulté (environ 70 %) pour valider le niveau'
    ],
    es: [
      'Tres capas de bloques de 3×3 apiladas',
      '¿Qué silueta se obtiene al mirar justo desde arriba (proyección ortogonal)? Basta con que haya un bloque en esa casilla',
      'El número de preguntas y el mínimo para superar cambian con la dificultad (alrededor del 70 %)'
    ]},
  'simon_command': {
    zh: [
      '屏幕陆续给出指令',
      '只有以「西蒙说」开头的才照做；没有这句话就必须点「不做动作 ✋」',
      '每题限时 2.2 秒；通关题数随难度变化（约七成），失误 3 次就失败'
    ],
    en: [
      'Instructions appear one after another',
      'Obey only those starting with “Simon says”; if it is absent you must tap “do nothing ✋”',
      'Each has a 2.2-second limit; the pass count scales with difficulty (about 70%); three mistakes and you fail'
    ]
  ,
    de: [
      'Nacheinander erscheinen Anweisungen',
      'Befolge nur die, die mit „Simon sagt“ beginnen; fehlt der Satz, musst du „nichts tun ✋“ antippen',
      'Pro Aufgabe 2,2 Sekunden; die nötige Trefferzahl hängt vom Schwierigkeitsgrad ab (etwa siebzig Prozent); drei Fehler und du hast verloren'
    ],
    fr: [
      'Des instructions apparaissent l\'une après l\'autre',
      'N\'obéissez qu\'à celles qui commencent par « Simon dit » ; sans cette formule, vous devez toucher « ne rien faire ✋ »',
      'Chaque question est limitée à 2.2 secondes ; le nombre de questions à réussir varie selon la difficulté (environ 70 %) ; 3 erreurs et vous échouez'
    ],
    es: [
      'La pantalla va dando instrucciones',
      'Solo obedece las que empiecen por «Simón dice»; si no aparece esa frase, debes tocar «No hacer nada ✋»',
      'Cada pregunta tiene un límite de 2,2 segundos; el número de preguntas necesarias para superar cambia con la dificultad (alrededor del 70 %), y si fallas 3, pierdes'
    ]},
  'simon_sequence': {
    zh: [
      '6 个数字格会按顺序亮起',
      '照着亮起的顺序点回去',
      '每过一关序列就加长一位；长度撑到 8 算通关，点错就失败'
    ],
    en: [
      'Six numbered cells light up in sequence',
      'Tap them back in the order they lit',
      'Each round adds one more step; reach a length of 8 to clear it; one wrong tap and you fail'
    ]
  ,
    de: [
      'Sechs nummerierte Felder leuchten nacheinander auf',
      'Tippe sie in der Reihenfolge des Aufleuchtens nach',
      'Jede Runde kommt ein Schritt dazu; halte eine Länge von 8 durch, dann ist das Level geschafft — ein Fehltipp und du hast verloren'
    ],
    fr: [
      '6 cases numérotées s\'allument dans un ordre précis',
      'Retouchez-les dans l\'ordre où elles se sont allumées',
      'Chaque manche allonge la séquence d\'un pas ; atteignez une longueur de 8 pour valider le niveau ; une seule erreur et vous échouez'
    ],
    es: [
      '6 casillas numeradas se iluminan en orden',
      'Tócalas en el mismo orden en que se iluminaron',
      'Cada nivel alarga la secuencia una posición; superas el nivel si llegas a longitud 8, y si fallas, pierdes'
    ]},
  'source_monitoring': {
    zh: [
      '先记住 5 条消息各自是谁说的（限时 8 秒）',
      '之后逐条给出消息，问你「这话是谁说的」',
      '题数与通关线随难度变化（约七成）算通关'
    ],
    en: [
      'Memorise who said each of 5 messages, in 8 seconds',
      'Each message then appears and you are asked who said it',
      'The question count and pass line scale with difficulty (about 70%)'
    ]
  ,
    de: [
      'Merke dir in 8 Sekunden, wer welche der 5 Nachrichten gesagt hat',
      'Danach erscheint jede Nachricht einzeln, und du wirst gefragt, von wem sie stammt',
      'Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab (etwa siebzig Prozent)'
    ],
    fr: [
      'Mémorisez d\'abord qui a dit chacun des 5 messages (8 secondes)',
      'Ensuite chaque message s\'affiche et l\'on vous demande qui l\'a dit',
      'Le nombre de questions et le seuil varient selon la difficulté (environ 70 %) pour valider le niveau'
    ],
    es: [
      'Memoriza primero quién dijo cada uno de los 5 mensajes (8 segundos de límite)',
      'Después te dan los mensajes uno a uno y te preguntan «¿quién dijo esto?»',
      'El número de preguntas y el mínimo para superar cambian con la dificultad (alrededor del 70 %)'
    ]},
  'sternberg_task': {
    zh: [
      '先记住一组 4 个水果',
      '然后看一个探针水果，判断它是否在你记住的那组里',
      '普通档：10 次答对 7 次以上算通关（越快分越高）；题数与通关线随难度变化'
    ],
    en: [
      'Memorise a set of four fruits',
      'A probe fruit then appears — decide whether it was in your set',
      'Normal: Get at least 7 of 10 right to clear it, and faster scores higher; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Merke dir eine Gruppe aus 4 Früchten',
      'Dann erscheint eine Testfrucht — entscheide, ob sie in deiner Gruppe war',
      'Normal: Mindestens 7 von 10 richtig genügen zum Bestehen, und schneller gibt mehr Punktzahl; Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Mémorisez d\'abord une série de 4 fruits',
      'Un fruit test apparaît alors : dites s\'il faisait partie de la série mémorisée',
      'Normal : au moins 7 bonnes réponses sur 10 pour valider le niveau (plus c\'est rapide, plus le score est élevé) ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'Memoriza primero un grupo de 4 frutas',
      'Después mira una fruta de prueba y decide si estaba en el grupo que memorizaste',
      'En Normal: superas el nivel si aciertas al menos 7 de 10 (cuanto más rápido, más puntos); el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'symmetry_span': {
    zh: [
      '一个左右对称的图案',
      '先记住其中 4 格亮块，然后凭记忆把它们复原',
      '6 题复原对 4 题以上算通关'
    ],
    en: [
      'A left-right symmetrical pattern appears',
      'Memorise the four lit cells, then restore them from memory',
      'Get at least 4 of 6 right to clear it'
    ]
  ,
    de: [
      'Ein links-rechts-symmetrisches Muster erscheint',
      'Merke dir die vier hellen Felder und stelle sie danach aus dem Gedächtnis wieder her',
      'Mindestens 4 von 6 richtig genügen zum Bestehen'
    ],
    fr: [
      'Un motif symétrique de gauche à droite',
      'Mémorisez d\'abord les 4 cases allumées, puis restaurez-les de mémoire',
      'Au moins 4 restaurations justes sur 6 pour valider le niveau'
    ],
    es: [
      'Un patrón simétrico de izquierda a derecha',
      'Memoriza primero 4 casillas iluminadas y luego recupéralas de memoria',
      'Superas el nivel si recuerdas bien al menos 4 de 6 preguntas'
    ]},
  'temporal_order': {
    zh: [
      '4 件事被打乱了顺序',
      '按它们「发生的先后」依次点出来',
      '题数与通关线随难度变化（约七成）算通关'
    ],
    en: [
      'Four events appear out of order',
      'Tap them in the sequence they happened',
      'The question count and pass line scale with difficulty (about 70%)'
    ]
  ,
    de: [
      'Vier Ereignisse erscheinen in falscher Reihenfolge',
      'Tippe sie in der Reihenfolge an, in der sie passiert sind',
      'Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab (etwa siebzig Prozent)'
    ],
    fr: [
      '4 événements sont présentés dans le désordre',
      'Touchez-les dans l\'ordre où ils se sont produits',
      'Le nombre de questions et le seuil varient selon la difficulté (environ 70 %) pour valider le niveau'
    ],
    es: [
      '4 acontecimientos aparecen desordenados',
      'Tócalos en el orden en que ocurrieron',
      'El número de preguntas y el mínimo para superar cambian con la dificultad (alrededor del 70 %)'
    ]},
  'temporal_order_judgment': {
    zh: [
      '左右两侧会先后各亮起一个图形',
      '判断哪一个先出现',
      '普通档：10 次答对 7 次以上算通关（越快分越高）；题数与通关线随难度变化'
    ],
    en: [
      'A shape lights up on the left and another on the right, one after the other',
      'Decide which one appeared first',
      'Normal: Get at least 7 of 10 right to clear it, and faster scores higher; the question count and pass line scale with difficulty'
    ]
  ,
    de: [
      'Links und rechts leuchtet nacheinander je eine Figur auf',
      'Entscheide, welche zuerst da war',
      'Normal: Mindestens 7 von 10 richtig genügen zum Bestehen, und schneller gibt mehr Punktzahl; Aufgabenzahl und Bestehensgrenze hängen vom Schwierigkeitsgrad ab'
    ],
    fr: [
      'Une figure s\'allume à gauche, puis une autre à droite',
      'Décidez laquelle est apparue en premier',
      'Normal : au moins 7 bonnes réponses sur 10 pour valider le niveau (plus c\'est rapide, plus le score est élevé) ; le nombre de questions et le seuil varient selon la difficulté'
    ],
    es: [
      'A la izquierda y a la derecha se ilumina primero una figura y luego otra',
      'Decide cuál apareció antes',
      'En Normal: superas el nivel si aciertas al menos 7 de 10 (cuanto más rápido, más puntos); el número de preguntas y el mínimo para superar cambian con la dificultad'
    ]},
  'triple_sequence': {
    zh: [
      '三行光点各自按自己的固定节拍循环（周期 2 / 3 / 4 不等）',
      '一次要猜出三行各自的下一拍位置',
      '5 拍里猜中 11 个以上算通关'
    ],
    en: [
      'Three rows of lights each cycle at their own fixed beat (periods of 2, 3 or 4)',
      'You must guess the next position on all three rows at once',
      'Get at least 11 of the 15 right to clear it'
    ]
  ,
    de: [
      'Drei Reihen Lichtpunkte laufen im eigenen festen Takt um (Perioden 2 / 3 / 4)',
      'Du musst auf allen drei Reihen gleichzeitig die nächste Position erraten',
      'In 5 Takten mindestens 11 von 15 richtig, dann ist das Level geschafft'
    ],
    fr: [
      'Trois rangées de lumières tournent chacune à son propre rythme fixe (périodes de 2, 3 ou 4)',
      'Vous devez deviner d\'un coup la prochaine position sur les trois rangées',
      'Sur 5 temps (3 rangées à chaque fois, soit 15 réponses), au moins 11 justes pour valider le niveau'
    ],
    es: [
      'Tres filas de puntos de luz parpadean, cada una con su propio ritmo fijo (periodos de 2 / 3 / 4)',
      'En cada tanda debes adivinar la siguiente posición de las tres filas',
      'Superas el nivel si aciertas al menos 11 en 5 tandas'
    ]},
  'triplets_logic': {
    zh: [
      '题目给出三句「谁比谁高」',
      '从三句里挑出唯一说得通的「从高到低」排序',
      '题数随难度变化（普通 6 题）；答对约七成算通关'
    ],
    en: [
      'Three statements about who is taller than whom are given',
      'Pick the one ordering from tallest to shortest that fits all of them',
      'The number of questions scales with difficulty (6 on Normal); get about seven in ten right to clear it'
    ]
  ,
    de: [
      'Drei Aussagen der Art „wer ist größer als wer“ sind gegeben',
      'Wähle die einzige Reihenfolge vom Größten zum Kleinsten, die zu allen dreien passt',
      'Die Zahl der Aufgaben hängt vom Schwierigkeitsgrad ab (6 auf Normal); etwa siebzig Prozent richtig genügen zum Bestehen'
    ],
    fr: [
      'Trois affirmations du type « qui est plus grand que qui » vous sont données',
      'Trouvez le seul classement du plus grand au plus petit compatible avec les trois',
      'Le nombre de questions varie selon la difficulté (6 en normal) ; environ sept bonnes réponses sur dix pour valider le niveau'
    ],
    es: [
      'El problema da tres frases de «quién es más alto que quién»',
      'De las tres, elige la única ordenación «de mayor a menor» que sea coherente',
      'El número de preguntas cambia con la dificultad (6 en Normal); superas el nivel si aciertas alrededor del 70 %'
    ]},
  'visual_search_all': {
    zh: [
      '满屏相似的水果里混着若干 🍎',
      '把每一个 🍎 都点掉，点错会扣 2 秒',
      '轮数随难度变化（普通 3 轮）；每过一轮目标更多、时间重置；全找完算通关，任一环超时就失败'
    ],
    en: [
      'A screenful of similar fruit hides several 🍎',
      'Tap every one of them; a wrong tap costs 2 seconds',
      'The number of rounds scales with difficulty (3 on Normal); each round has more targets with the clock reset; finish them all to clear it, but timing out anywhere fails you'
    ]
  ,
    de: [
      'Ein Bildschirm voller ähnlicher Früchte, dazwischen einige 🍎',
      'Tippe jedes einzelne 🍎 an; ein Fehltipp kostet 2 Sekunden',
      'Die Zahl der Runden hängt vom Schwierigkeitsgrad ab (3 auf Normal); jede Runde hat mehr Ziele und die Uhr startet neu; finde alle, dann ist das Level geschafft — läuft dir irgendwo die Zeit ab, hast du verloren'
    ],
    fr: [
      'Un écran rempli de fruits semblables cache plusieurs 🍎',
      'Touchez-les tous ; une mauvaise touche coûte 2 secondes',
      'Le nombre de manches varie selon la difficulté (3 en normal) ; chaque manche ajoute des cibles et remet le chrono à zéro ; trouvez-les toutes pour valider le niveau, un dépassement de temps à n\'importe quel moment et vous échouez'
    ],
    es: [
      'Entre frutas parecidas que llenan la pantalla hay varias 🍎',
      'Toca todas las 🍎; un fallo resta 2 segundos',
      'El número de rondas cambia con la dificultad (3 en Normal); en cada ronda hay más objetivos y el tiempo se reinicia; superas el nivel si las encuentras todas, y si se acaba el tiempo en cualquier ronda, pierdes'
    ]},
  'visual_statistical_learning': {
    zh: [
      '一串图形逐个闪过',
      '其中某三个图形总是连着一起出现',
      '看完后从四个组合里挑出那一组；3 轮答对 2 轮以上算通关'
    ],
    en: [
      'Shapes flash past one at a time',
      'Three of them always appear together in a row',
      'Afterwards pick that trio from four options; get at least 2 of 3 rounds right to clear it'
    ]
  ,
    de: [
      'Figuren blitzen eine nach der anderen vorbei',
      'Drei von ihnen treten immer zusammen auf',
      'Wähle danach dieses Trio aus vier Möglichkeiten; mindestens 2 von 3 Runden richtig genügen zum Bestehen'
    ],
    fr: [
      'Des figures défilent une par une',
      'Trois d\'entre elles apparaissent toujours ensemble, à la suite',
      'Ensuite, choisissez ce trio parmi quatre propositions ; au moins 2 manches justes sur 3 pour valider le niveau'
    ],
    es: [
      'Una serie de figuras pasan una tras otra',
      'Tres de ellas aparecen siempre juntas',
      'Al terminar, elige esa combinación entre cuatro; superas el nivel si aciertas al menos 2 de 3 rondas'
    ]},
  'wireframe_3d_rotation': {
    zh: [
      '题面是 4 块方块搭成的立体形状',
      '四个点阵里，只有一个是它「转了个方向」之后的正交投影',
      '4 题答对 3 题以上算通关'
    ],
    en: [
      'A solid shape built from four blocks is shown',
      'Only one of four dot patterns is its orthographic projection after a rotation',
      'Get at least 3 of 4 right to clear it'
    ]
  ,
    de: [
      'Gezeigt wird ein Körper aus vier Klötzen',
      'Nur eines von vier Punktmustern ist seine Orthogonalprojektion nach einer Drehung',
      'Mindestens 3 von 4 richtig genügen zum Bestehen'
    ],
    fr: [
      'Un solide construit avec 4 blocs est présenté',
      'Parmi quatre motifs de points, un seul est sa projection orthogonale après une rotation',
      'Au moins 3 bonnes réponses sur 4 pour valider le niveau'
    ],
    es: [
      'El enunciado muestra una figura tridimensional formada por 4 bloques',
      'De las cuatro matrices de puntos, solo una es la proyección ortogonal de la figura «girada en una dirección»',
      'Superas el nivel si aciertas al menos 3 de 4 preguntas'
    ]},
  'checkers': {
    zh: [
      '点自己的棋子，再点高亮的可走格 —— 斜走一格',
      '跳过对方棋子落到它后面的空格就能吃掉它；能连跳就一直跳',
      '只要能吃子就必须吃；走到对方底线升王，王可以往回走',
      '对方没子或没子可动，你就赢了'
    ],
    en: [
      'Tap your piece, then a highlighted square — you move one step diagonally',
      'Hop over an opponent into the empty square beyond to capture it; keep hopping if you can',
      'If a capture is available you must take it; reach the far edge to become a king, which can move backwards',
      'You win when your opponent has no pieces or no legal move'
    ]
  ,
    de: [
      'Tippe deine Figur an, dann ein hervorgehobenes Feld — du ziehst ein Feld diagonal',
      'Springst du über eine gegnerische Figur in das leere Feld dahinter, schlägst du sie; kannst du weiterspringen, spring weiter',
      'Ist ein Schlag möglich, musst du schlagen; erreichst du die gegnerische Grundlinie, wird die Figur zur Dame, und die darf auch zurückziehen',
      'Dein Gegner hat keine Figur mehr oder keinen legalen Zug — du gewinnst'
    ],
    fr: [
      'Touchez l\'une de vos pièces, puis une case mise en évidence : vous avancez d\'une case en diagonale',
      'Sautez par-dessus une pièce adverse pour atterrir sur la case vide derrière elle et la capturer ; si vous pouvez enchaîner, continuez',
      'Si une capture est possible, vous êtes obligé de la faire ; atteignez la dernière rangée adverse pour devenir dame, et la dame peut reculer',
      'Vous gagnez quand l\'adversaire n\'a plus de pièces ou plus aucun coup légal'
    ],
    es: [
      'Toca tu ficha y luego una casilla resaltada: avanzas una casilla en diagonal',
      'Salta por encima de una ficha rival y cae en la casilla vacía de detrás para comerla; si puedes seguir saltando, sigue',
      'Si puedes comer, estás obligado a hacerlo; si llegas al fondo del rival, asciendes a dama, y la dama puede moverse hacia atrás',
      'Ganas cuando el rival no tiene fichas o no puede mover ninguna'
    ]}
};

/** 取某款游戏的玩法要点；没有则返回 null（说明页据此降级到「通用玩法」） */
export function howToOf(id: string): HowTo | null {
  const h: HowTo | undefined = HOW_TO[id];
  return h !== undefined ? h : null;
}
