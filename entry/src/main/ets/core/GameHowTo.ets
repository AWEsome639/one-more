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
    ],
    it: [
      'Tocca una gemma, poi una che le sta accanto: le due si scambiano di posto',
      'Dopo lo scambio, 3 o più gemme dello stesso colore in fila spariscono; ogni gemma vale +10 e più concateni, più il moltiplicatore sale',
      'Superi il livello arrivando a 600 punti entro 20 mosse (difficoltà Normale)'
    ],
    pt: [
      'Toque em uma gema e depois em uma gema vizinha: as duas trocam de lugar',
      'Depois da troca, 3 ou mais gemas da mesma cor alinhadas somem; cada gema eliminada vale +10 e sequências encadeadas multiplicam',
      'Atingir 600 pontos em 20 jogadas (dificuldade Normal) conclui o nível'
    ],
    ru: [
      'Нажми на камень, потом на соседний — они поменяются местами',
      'Если после обмена 3 и больше камней одного цвета встанут в линию, они исчезнут; каждый камень +10, за серию растёт множитель',
      'Набери 600 очков за 20 ходов (обычная сложность), чтобы пройти уровень'
    ],
    ja: [
      '宝石を1つタップし、その隣の宝石をタップすると、2つが入れ替わります',
      '入れ替えたあと、同じ色が3つ以上一直線に並ぶと消えます。1つ消すごとに +10、一度に連続で消すほど倍率が上がります',
      '20手（ふつう）以内に スコア 600 を取るとクリアです'
    ],
    ko: [
      '보석 하나를 탭한 뒤 인접한 보석 하나를 탭하면, 두 보석이 자리를 바꿉니다',
      '교환 후 같은 색 3개 이상이 직선으로 이어지면 사라집니다; 하나가 사라질 때마다 +10이고, 한 번에 연쇄가 길어질수록 배율이 높아집니다',
      '20수(보통 난이도) 안에 600점을 얻으면 클리어입니다'
    ],
    ar: [
      'اضغط على جوهرة واحدة، ثم على جوهرة مجاورة لها، فتتبادل الاثنتان موضعيهما',
      'بعد التبديل، إذا اصطفّت ٣ جواهر أو أكثر من اللون نفسه في خط واحد اختفت؛ كل جوهرة +١٠، وكل سلسلة ترفع المضاعف',
      'احصل على ٦٠٠ نقطة في غضون ٢٠ حركة (العادي) لتجتاز الجولة'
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
    ],
    it: [
      'Scorri il tabellone in una delle quattro direzioni: tutte le tessere scivolano insieme da quella parte',
      'Quando due tessere con lo stesso numero si scontrano si fondono in una sola, raddoppiando il valore',
      'Dopo ogni mossa valida compare un nuovo 2 o 4 in una casella vuota a caso'
    ],
    pt: [
      'Deslize o dedo nas quatro direções sobre o tabuleiro: todas as peças numéricas se movem juntas para esse lado',
      'Quando duas peças com o mesmo número se encontram, elas viram uma só e o número dobra',
      'Depois de cada jogada válida, surge um 2 ou um 4 numa casa vazia aleatória'
    ],
    ru: [
      'Свайпни по всему полю в любую из четырёх сторон — все плитки разом поедут туда',
      'Две плитки с одинаковым числом при столкновении сливаются в одну, число удваивается',
      'После каждого результативного хода в случайной пустой клетке появляется 2 или 4'
    ],
    ja: [
      '盤面を上下左右のいずれかへスワイプすると、すべてのタイルがその方向へ一斉に寄ります',
      '同じ数字のタイルが2つぶつかると1つに合体し、数字が2倍になります',
      '有効な移動のたびに、空いているマスに 2 か 4 がランダムに現れます'
    ],
    ko: [
      '보드 전체를 네 방향으로 밀면, 모든 숫자 타일이 그 방향으로 함께 밀립니다',
      '숫자가 같은 두 타일이 부딪히면 하나로 합쳐져 숫자가 두 배가 됩니다',
      '유효한 이동이 있을 때마다 빈칸에 2 또는 4가 무작위로 새로 생깁니다'
    ],
    ar: [
      'اسحب اللوح كله في أحد الاتجاهات الأربعة، فتنزلق كل المربعات الرقمية في ذلك الاتجاه دفعةً واحدة',
      'عندما يصطدم مربعان بالرقم نفسه يندمجان في مربع واحد ويتضاعف الرقم',
      'بعد كل حركة صالحة ينمو ٢ أو ٤ في أحد الفراغات عشوائيًا'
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
    ],
    it: [
      'Tieni il dito sullo schermo e trascina di lato: la racchetta segue il dito',
      'Il punto in cui la palla colpisce la racchetta decide l\'angolo con cui rimbalza',
      'Vinci svuotando tutti i 40 mattoni (5 righe × 8 colonne); se la palla cade in fondo, perdi'
    ],
    pt: [
      'Mantenha o dedo na tela e arraste para os lados: a raquete acompanha o seu dedo',
      'O ponto em que a bola bate na raquete define o ângulo com que ela volta',
      'Destruir os 40 tijolos (5 linhas × 8 colunas) é a vitória; se a bola cair até o fundo, você perde'
    ],
    ru: [
      'Прижми палец к экрану и веди в бок — платформа идёт за пальцем',
      'От того, в какую точку платформы попал мяч, зависит угол отскока',
      'Разбей все 40 кирпичей (5 рядов × 8 столбцов) — победа; урони мяч вниз — поражение'
    ],
    ja: [
      '指で画面を押さえたまま横にドラッグすると、パドルが指について動きます',
      'ボールがパドルのどこに当たるかで、跳ね返る角度が決まります',
      '5行 × 8列の計 40個のブロックをすべて消すと勝ちです。ボールが下に落ちると負けです'
    ],
    ko: [
      '손가락을 화면에 대고 좌우로 드래그하면, 패들이 손가락을 따라 움직입니다',
      '공이 패들 어디에 맞는지에 따라 되튀는 각도가 달라집니다',
      '5행 × 8열, 모두 40개의 벽돌을 다 없애면 승리합니다; 공이 바닥으로 떨어지면 패배입니다'
    ],
    ar: [
      'اضغط على الشاشة واسحبها أفقيًا، فيتبع المضربُ إصبعك',
      'موضع ارتطام الكرة بالمضرب هو ما يحدّد زاوية ارتدادها',
      'امسح ٤٠ طوبة (٥ صفوف × ٨ أعمدة) لتفوز؛ وإذا سقطت الكرة إلى الأسفل خسرت'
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
    ],
    it: [
      'Tocca una qualsiasi colonna della parete di bolle: la bolla caricata in basso sale lungo quella colonna',
      'Si ferma subito sotto la bolla più bassa di lì; se attorno al punto di arrivo si toccano 3 o più bolle dello stesso colore, scoppiano insieme',
      'Ogni bolla scoppiata vale 10 punti, più 50 per il gruppo; se finisci i tiri prima di svuotare la parete, perdi'
    ],
    pt: [
      'Toque em qualquer coluna da parede de bolhas: a bolha carregada na base sobe por essa coluna',
      'Ela para logo abaixo da bolha mais baixa dali; se 3 ou mais bolhas da mesma cor se encostarem no ponto de parada, estouram juntas',
      'Cada bolha vale 10 pontos e um grupo estourado rende +50; se os disparos acabarem antes de limpar a parede, você perde'
    ],
    ru: [
      'Нажми на любой столбец стены пузырей — заряженный пузырь полетит вверх по этому столбцу',
      'Он замирает прямо под самым нижним пузырём; если вокруг точки попадания 3 и больше пузырей одного цвета соединены, они лопаются вместе',
      'Каждый пузырь — 10 очков, за лопнувшую группу ещё +50; кончатся выстрелы, а стена не очищена — поражение'
    ],
    ja: [
      '泡の壁の好きな列をタップすると、下で待っている泡がその列をまっすぐ上がっていきます',
      '泡はその列でいちばん下の泡のすぐ下に止まります。止まった場所のまわりで同じ色が3つ以上つながると、まとめて消えます',
      '1つにつき +10、さらにまとめて消すと +50 が加わります。発射できる回数を使い切って壁を消しきれないと負けです'
    ],
    ko: [
      '버블 벽의 아무 열이나 탭하면, 아래에서 발사 대기 중인 버블이 그 열을 따라 올라갑니다',
      '버블은 가장 아래 버블 밑에 멈춥니다; 착지 지점 주변에 같은 색이 3개 이상 이어져 있으면 함께 터집니다',
      '버블 하나당 10점이고, 한 덩어리가 터지면 추가로 +50입니다; 발사 횟수를 다 쓰고도 다 못 없애면 패배입니다'
    ],
    ar: [
      'اضغط على أي عمود في جدار الفقاعات، فتنطلق الفقاعة المحمَّلة إلى أعلى ذلك العمود',
      'تتوقف مباشرة تحت أدنى فقاعة هناك؛ وإذا تجاورت ٣ فقاعات أو أكثر من اللون نفسه انفجرت معًا',
      'كل فقاعة منفجرة ١٠ نقاط، والمجموعة الواحدة +٥٠ إضافية؛ وإذا نفدت الطلقات قبل تفريغ الجدار خسرت'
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
    ],
    it: [
      'Parti dall\'angolo in alto a sinistra e tocca le caselle vicine per allungare la linea (puoi solo proseguire in su, in giù, a sinistra o a destra dalla sua estremità)',
      'Per arrivare in fondo devi soddisfare due condizioni insieme: la somma delle cifre lungo il percorso deve dare il valore obiettivo e il numero di mosse deve restare entro il limite',
      'Tocca di nuovo l\'ultima casella per annullare una mossa; hai al massimo 5 tentativi falliti per partita'
    ],
    pt: [
      'Comece no canto superior esquerdo e toque em casas vizinhas para esticar a linha (só para cima, para baixo, para a esquerda ou para a direita da ponta atual)',
      'Para chegar ao fim é preciso cumprir duas condições ao mesmo tempo: a soma dos números do caminho tem de dar o valor-alvo e o número de jogadas não pode passar do limite',
      'Toque de novo na última casa para desfazer uma jogada; você tem no máximo 5 tentativas falhas por rodada'
    ],
    ru: [
      'Начни с левого верхнего угла и нажимай соседние клетки, удлиняя линию (только вверх, вниз, влево или вправо от её конца)',
      'Чтобы засчитать прохождение, нужны оба условия сразу: сумма цифр вдоль пути = цель, и число шагов ≤ лимита',
      'Нажми на последнюю клетку ещё раз — отступишь на шаг назад; за раунд даётся не больше 5 неудачных попыток'
    ],
    ja: [
      '左上の角から始めて、隣り合うマスをタップして線を伸ばします（線の端から上下左右にだけつなげます）',
      'ゴールとみなされるには2つの条件を同時に満たす必要があります。経路上の数字の合計 = 目標値、かつ手数 ≤ 上限です',
      '端のマスをもう一度タップすると1手戻せます。1回のプレイで失敗できるのは最大 5回までです'
    ],
    ko: [
      '왼쪽 위 모서리에서 시작해 인접한 칸을 탭하며 선을 이어 갑니다(현재 끝에서 상하좌우로만 이을 수 있습니다)',
      '두 조건을 모두 만족해야 도착으로 인정됩니다: 경로 위 숫자의 합 = 목표값, 그리고 수 ≤ 상한',
      '끝 칸을 한 번 탭하면 한 수 되돌릴 수 있습니다; 한 판에 최대 5번까지 실패할 수 있습니다'
    ],
    ar: [
      'ابدأ من الزاوية اليسرى في الأعلى، واضغط على الخلايا المجاورة لتُطيل الخط (لا تصل إلا أعلى أو أسفل أو يسار أو يمين الطرف الحالي)',
      'لتصل إلى النهاية عليك استيفاء شرطين معًا: مجموع الأرقام على المسار = القيمة المستهدفة، وعدد الخطوات ≤ الحد الأقصى',
      'اضغط الخلية الطرفية مرة أخرى لتراجع خطوة واحدة؛ ولك في الجولة ٥ محاولات فاشلة كحد أقصى'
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
    ],
    it: [
      'Tocca una colonna qualsiasi e il tuo 🔴 cade nello spazio libero più in basso di quella colonna',
      'Poi il computer risponde subito con un 🟡; si gioca a turni',
      'Vince chi allinea per primo quattro pedine (in orizzontale, in verticale o in diagonale); se il tabellone si riempie senza quattro in fila, perdi tu'
    ],
    pt: [
      'Toque em qualquer coluna e o seu 🔴 cai na casa vazia mais baixa dela',
      'O computador responde na hora com um 🟡; vocês jogam alternadamente',
      'Ganha quem primeiro alinhar quatro (na horizontal, na vertical ou na diagonal); se o tabuleiro encher sem quatro em linha, o empate conta como derrota'
    ],
    ru: [
      'Нажми на любой столбец — твой 🔴 упадёт в самую нижнюю свободную клетку этого столбца',
      'Компьютер тут же отвечает 🟡; ходите по очереди',
      'Побеждает тот, кто первым выстроит четыре в ряд — по горизонтали, вертикали или диагонали; заполнится поле без четвёрки — ничья засчитывается тебе как поражение'
    ],
    ja: [
      '好きな列をタップすると、あなたの 🔴 がその列のいちばん下の空きマスに落ちます',
      '続けてコンピュータがすぐに 🟡 で1手返してきます。交互に打ちます',
      '先に4つ並べたほうが勝ちです（横・縦・斜めのどれでも可）。盤面が埋まっても4つ並ばなければ引き分けで、あなたの負けになります'
    ],
    ko: [
      '아무 열이나 탭하면 내 🔴가 그 열의 가장 아래 빈칸으로 떨어집니다',
      '그러면 컴퓨터가 곧바로 🟡를 둡니다; 양쪽이 번갈아 둡니다',
      '먼저 4개를 잇는(가로·세로·대각선 모두 포함) 쪽이 이깁니다; 보드가 다 차도 못 이으면 무승부로 처리되어 내 패배입니다'
    ],
    ar: [
      'اضغط على أي عمود، فيسقط 🔴 الخاص بك إلى أدنى خانة فارغة فيه',
      'ثم يرد الحاسوب فورًا بـ 🟡؛ وتتبادلان الأدوار',
      'من يصنع أولًا صفًا من أربع (أفقيًا أو عموديًا أو قطريًا) يفوز؛ وإذا امتلأ اللوح دون أربع فالتعادل خسارة لك'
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
    ],
    it: [
      'Le figure compaiono una dopo l\'altra: devi capire se quella appena vista è già comparsa prima',
      'Il numero di domande e la soglia di superamento cambiano con la difficoltà; passi il livello raggiungendo la precisione richiesta',
      'Dopo 6 risposte sbagliate in totale hai perso'
    ],
    pt: [
      'As formas aparecem uma após outra na tela: você decide se aquela já tinha aparecido há pouco',
      'O número de perguntas e a meta de aprovação variam com a dificuldade; acertar dentro da taxa exigida conclui o nível',
      '6 respostas erradas acumuladas e você perde'
    ],
    ru: [
      'Фигуры появляются одна за другой — решай, попадалась ли эта только что',
      'Число вопросов и порог прохождения зависят от сложности; уровень пройден, если набрана нужная точность',
      '6 ошибок суммарно — поражение'
    ],
    ja: [
      '画面に図形が次々と現れるので、「さっき出てきたかどうか」を判断します',
      '問題数とクリア条件は難易度によって変わります。正答率が基準に届けばクリアです',
      '累計で 6問まちがえると負けです'
    ],
    ko: [
      '화면에 도형이 하나씩 나타나는데, 「방금 전에 나왔던 것인지」를 판단해야 합니다',
      '문제 수와 클리어 기준은 난이도에 따라 달라집니다; 정답률이 기준을 넘으면 클리어입니다',
      '누적 6문제를 틀리면 패배입니다'
    ],
    ar: [
      'تظهر الأشكال واحدًا بعد الآخر على الشاشة، وعليك أن تحكم: هل ظهر هذا الشكل قبل قليل؟',
      'يتغير عدد الأسئلة وحد الاجتياز مع الصعوبة؛ وتجتاز إذا بلغت نسبة الإجابات الصحيحة المطلوبة',
      'إذا بلغ مجموع أخطائك ٦ أسئلة خسرت'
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
    ],
    it: [
      'Appena tocchi una piattaforma vieni rimbalzato in alto da solo, non serve premere per saltare',
      'Usa ◀ ▶ sullo schermo per spostarti a destra e a sinistra e cercare la piattaforma successiva',
      'Passi il livello arrivando all\'altezza segnata GOAL; se cadi oltre il bordo inferiore dello schermo, è finita'
    ],
    pt: [
      'Pousar numa plataforma faz você quicar sozinho: não existe botão de pular',
      'Use os botões ◀ ▶ da tela para deslizar para os lados e alcançar a próxima plataforma',
      'Chegar à altura marcada com GOAL conclui o nível; cair pela parte de baixo da tela encerra a partida'
    ],
    ru: [
      'Приземлишься на платформу — тебя автоматически подбросит, кнопки прыжка нет',
      'Кнопками ◀ ▶ на экране двигайся влево-вправо и ищи следующую платформу',
      'Заберись до высоты с отметкой GOAL — уровень пройден; свалишься за нижний край экрана — конец'
    ],
    ja: [
      '足場に乗ると自動で跳ね上がるので、ジャンプのボタンを押す必要はありません',
      '画面の ◀ ▶ で左右に移動して、次の足場を探します',
      'GOAL と書かれた高さまで登ればクリアです。画面の下に落ちると終了です'
    ],
    ko: [
      '발판을 밟으면 자동으로 튀어 오르므로, 점프를 탭할 필요가 없습니다',
      '화면의 ◀ ▶로 좌우로 이동하며 다음 발판을 찾아갑니다',
      'GOAL이라고 표시된 높이까지 올라가면 클리어입니다; 화면 아래로 떨어지면 끝입니다'
    ],
    ar: [
      'بمجرد أن تلمس منصة تقفز تلقائيًا، فلا حاجة إلى زر قفز',
      'استخدم ◀ ▶ على الشاشة للانتقال يمينًا ويسارًا والوصول إلى المنصة التالية',
      'إذا وصلت إلى الارتفاع المعلَّم بـ GOAL اجتزت؛ وإذا سقطت من أسفل الشاشة انتهت الجولة'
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
    ],
    it: [
      'Prima tocca un blocco per selezionarlo, poi usa ← ↑ ↓ → per spingerlo di una casella lungo il suo asse (l\'auto si muove solo nel senso della lunghezza)',
      'L\'obiettivo è portare la 🚗 fuori dall\'uscita sul bordo destro',
      'Se hai fatto troppe mosse puoi ricominciare; anche «arrenditi» chiude la partita'
    ],
    pt: [
      'Toque num bloco para selecioná-lo e use ← ↑ ↓ → para empurrá-lo uma casa no próprio eixo (o carro só anda no sentido do comprimento)',
      'O objetivo é levar o 🚗 até a saída na borda direita',
      'Se as jogadas se acumularem, você pode recomeçar; “Desistir” também encerra a partida'
    ],
    ru: [
      'Сначала нажми на блок, чтобы выбрать его, потом стрелками ← ↑ ↓ → толкни его на одну клетку вдоль его оси (машина едет только вдоль себя)',
      'Цель — вывести 🚗 через выход на правом краю',
      'Слишком много ходов — можешь начать заново; «сдаться» тоже закрывает раунд'
    ],
    ja: [
      'まずブロックをタップして選び、← ↑ ↓ → でそのブロックの向きに沿って1マス動かします（車は車体の向きにしか動けません）',
      '目標は 🚗 をいちばん右の出口まで移動させることです',
      '手数が多くなりすぎたら最初からやり直せます。「ギブアップ」でもこのプレイを終えられます'
    ],
    ko: [
      '블록 하나를 탭해 선택한 뒤 ← ↑ ↓ →로 그 블록의 방향을 따라 한 칸 밉니다(차는 차체 방향으로만 움직입니다)',
      '목표는 🚗를 가장 오른쪽 출구로 옮기는 것입니다',
      '수가 너무 많아지면 바로 다시 시작할 수 있고, 「기권」으로도 이번 판을 끝낼 수 있습니다'
    ],
    ar: [
      'اضغط على مكعب لتحديده، ثم اضغط ← ↑ ↓ → لدفعه خطوة واحدة في اتجاهه (السيارة لا تتحرك إلا بطولها)',
      'هدفك أن تُخرج 🚗 من المخرج في أقصى اليمين',
      'إذا كثرت الحركات يمكنك الإعادة من البداية، و«الاستسلام» يُنهي الجولة أيضًا'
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
    ],
    it: [
      'Prima vedi le coppie di questo livello (4 in Normale; ogni elemento di sinistra ha il suo abbinato a destra): memorizzale, poi tocca «ho capito» per iniziare',
      'Poi arrivano tutte di fila le domande del livello (8 in Normale): ti viene mostrato l\'elemento di sinistra e devi sceglierne l\'abbinato tra 4 elementi di destra',
      'Con 3 risposte sbagliate durante la prova fallisci; rispondi a tutte le domande del livello (8 in Normale) per superarlo'
    ],
    pt: [
      'Primeiro você vê os pares desta rodada (4 no Normal, cada item da esquerda ligado a um da direita); memorize e toque em “memorizei” para começar',
      'Depois vêm as perguntas da rodada (8 no Normal): mostram o item da esquerda e você escolhe, entre 4 itens da direita, o que formava o par',
      '3 erros e você falha; responder a rodada inteira (8 no Normal) conclui o nível'
    ],
    ru: [
      'Сначала посмотри пары этого уровня (на обычной 4 пары; каждый левый элемент соответствует правому), запомни их и нажми «Запомнил», чтобы начать',
      'Потом пойдут вопросы уровня (на обычной 8): показывают левый элемент, а ты выбираешь его пару из 4 правых',
      '3 ошибки по ходу — провал; ответь на все вопросы уровня (на обычной 8) — пройдено'
    ],
    ja: [
      'まずこのレベルの組み合わせ（ふつうは 4組、左と右がそれぞれ対応）を見て、覚えたら「覚えました」をタップして出題を始めます',
      'そのあとこのレベルの問題数（ふつうは 8問）が続きます。左の項目が出るので、4つの右の項目からさっき組になっていたものを選びます',
      '途中で 3問まちがえると失敗です。このレベルの問題数（ふつうは 8問）を答えきればクリアです'
    ],
    ko: [
      '먼저 이 단계의 짝을 봅니다(보통 4쌍; 왼쪽과 오른쪽이 각각 대응합니다). 외운 뒤 「외웠습니다」를 탭하면 문제가 시작됩니다',
      '이어서 이 단계의 문제 수만큼(보통 8문제) 나옵니다: 왼쪽 항목이 주어지면, 4개의 오른쪽 항목 중 방금 짝지었던 것을 고릅니다',
      '도중에 3문제를 틀리면 실패입니다; 이 단계의 문제 수(보통 8문제)를 다 풀면 클리어입니다'
    ],
    ar: [
      'انظر أولًا إلى أزواج هذه الجولة (٤ أزواج في العادي؛ لكل عنصر يسار ما يقابله في اليمين)، احفظها ثم اضغط «حفظتها» لبدء الأسئلة',
      'ثم تأتي أسئلة الجولة متتابعة (٨ أسئلة في العادي): يُعرض عليك العنصر الأيسر وعليك اختيار قرينه من بين ٤ عناصر في اليمين',
      'ثلاث إجابات خاطئة في أثناء الجولة تعني الفشل؛ وإذا أكملت أسئلة الجولة (٨ في العادي) اجتزت'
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
    ],
    it: [
      'Due compiti insieme sullo stesso schermo: l\'aritmetica a sinistra, i colori a destra',
      'Nel compito sui colori compare una parola il cui significato non torna con l\'inchiostro (per esempio «rosso» scritto in verde): devi toccare il colore dell\'inchiostro, non la parola',
      'Bisogna azzeccarli entrambi per superare un round; 3 errori e le vite finiscono, sopravvivi a 8 round per superare il livello'
    ],
    pt: [
      'Duas tarefas ao mesmo tempo na mesma tela: contas à esquerda, cores à direita',
      'A tarefa de cor mostra uma palavra cujo sentido briga com a tinta (por exemplo “vermelho” escrito em verde): você toca na cor da tinta, não na palavra',
      'Só passa a rodada quem acerta as duas; 3 erros acabam com as vidas, e aguentar 8 rodadas conclui o nível'
    ],
    ru: [
      'На одном экране сразу две задачи: слева арифметика, справа называние цвета',
      'В цветовой задаче слово противоречит своим чернилам (например, «красный» написан зелёным) — нажимай цвет чернил, а не слово',
      'Чтобы пройти раунд, нужны оба верных ответа; 3 ошибки — и жизни кончились, а выдержать 8 раундов значит пройти'
    ],
    ja: [
      '1画面に2つの課題が同時に出ます。左は計算、右は色の判定です',
      '色の課題では「字の意味と色が食い違う」文字が出ます（たとえば「赤」を緑のインクで書いたもの）。タップするのは文字ではなくインクの色です',
      '1ラウンドで2つとも正解しないと通過できません。3回まちがえるとライフが尽きます。8ラウンド乗り切ればクリアです'
    ],
    ko: [
      '한 화면에 두 가지 과제가 동시에 나옵니다: 왼쪽은 암산, 오른쪽은 색 판별입니다',
      '색 문제에서는 「글자 뜻과 색이 다른」 글자가 나옵니다(예: “빨강”을 초록 잉크로 씀). 탭해야 하는 것은 잉크 색이지 글자가 아닙니다',
      '매 라운드 둘 다 맞혀야 통과입니다; 3번 틀리면 목숨이 다해 실패하고, 8라운드를 버티면 클리어입니다'
    ],
    ar: [
      'تظهر مهمتان في وقت واحد على الشاشة: حساب على اليسار، وتسمية لون على اليمين',
      'يعرض سؤال اللون كلمة يخالف معناها حبرها (مثل «أحمر» مكتوبة بحبر أخضر)، فعليك الضغط على لون الحبر لا على الكلمة',
      'لا بد من صحة الاثنين لتجاوز الجولة؛ وثلاث أخطاء تستنفد أرواحك، وإذا صمدت ٨ جولات اجتزت'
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
    ],
    it: [
      'Due pannelli di luci 4×4: un tocco inverte una casella su entrambi i pannelli, in posizioni speculari',
      'Tocchi una casella del pannello sinistro e si inverte insieme alla sua speculare sul pannello destro; vale anche al contrario',
      'L\'obiettivo è spegnere tutte le luci di entrambi i pannelli; se finisci le mosse prima, perdi'
    ],
    pt: [
      'Dois painéis de luz 4×4: cada toque alterna uma casa nos dois painéis ao mesmo tempo, em posições espelhadas',
      'Tocar na casa (linha, coluna) do painel da esquerda alterna essa casa e a casa espelhada no painel da direita; o contrário vale igual',
      'O objetivo é apagar todas as luzes dos dois painéis; se as jogadas acabarem antes disso, você perde'
    ],
    ru: [
      'Две световые панели 4×4: одно нажатие переключает клетку сразу на обеих, причём в зеркальных позициях',
      'Нажмёшь клетку (ряд, столбец) на левой панели — переключатся и она, и зеркальная на правой; с правой так же',
      'Цель — погасить все огни на обеих панелях; кончатся ходы раньше — поражение'
    ],
    ja: [
      '4×4 のライト盤が2枚あり、1回タップすると2枚が同時に切り替わります。位置は左右が鏡像になっています',
      '左の盤の（行,列）をタップすると、左の盤のそのマスと右の盤の鏡像のマスが同時に切り替わります。右の盤をタップしたときも同じです',
      '目標は2枚のライトをすべて消すことです。手数を使い切っても消しきれないと負けです'
    ],
    ko: [
      '4×4 램프판 두 개가 있고, 한 번 탭하면 두 판이 동시에 뒤집히며 좌우가 거울 위치입니다',
      '왼쪽 판의 (행, 열)을 탭하면 왼쪽 판의 그 칸과 오른쪽 판의 거울 칸이 동시에 뒤집힙니다; 오른쪽 판도 마찬가지입니다',
      '목표는 두 판의 불을 모두 끄는 것입니다; 수를 다 썼는데 아직 켜져 있으면 패배입니다'
    ],
    ar: [
      'لوحان للإضاءة ٤×٤، والضغطة الواحدة تقلب خلية في اللوحين في موضعين متقابلين بالمرآة',
      'إذا ضغطت خلية في اللوح الأيسر انقلبت مع مقابلها في اللوح الأيمن، والعكس بالعكس',
      'هدفك إطفاء كل الأضواء في اللوحين؛ وإذا نفدت حركاتك قبل ذلك خسرت'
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
    ],
    it: [
      'Ogni tocco dà una spinta verso l\'alto; se non tocchi continui a cadere',
      'Passa tra i tubi: toccare un tubo o il suolo chiude la partita',
      'Passi il livello attraversando il numero di tubi richiesto'
    ],
    pt: [
      'Cada toque dá um impulso para cima; sem tocar, você cai sem parar',
      'Passe pelos canos um a um; encostar num cano ou no chão encerra a partida',
      'Atravessar o número exigido de canos conclui o nível'
    ],
    ru: [
      'Каждое нажатие даёт толчок вверх, не нажимаешь — падаешь',
      'Пролетай сквозь трубы; задел трубу или землю — конец',
      'Пролети нужное число труб — уровень пройден'
    ],
    ja: [
      'タップするたびに上向きの力がかかります。タップしないと落ち続けます',
      'パイプを1本ずつくぐっていきます。パイプに触れるか地面にぶつかると終了です',
      '決められた本数のパイプをくぐればクリアです'
    ],
    ko: [
      '한 번 탭할 때마다 위로 추진력이 생기고, 탭하지 않으면 계속 떨어집니다',
      '파이프를 하나씩 통과하는데, 파이프에 닿거나 땅에 부딪히면 끝입니다',
      '지정된 개수의 파이프를 통과하면 클리어입니다'
    ],
    ar: [
      'كل ضغطة تمنحك دفعة إلى الأعلى، وبلا ضغط تسقط باستمرار',
      'اطِر بين الأنابيب، وأي لمس لأنبوب أو للأرض يُنهي الجولة',
      'إذا عبرت العدد المطلوب من الأنابيب اجتزت'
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
    ],
    it: [
      'Due semi, dall\'A all\'8, 16 carte in tutto; gli slot «casa» in alto a destra le raccolgono in ordine A→8',
      'In colonna una carta può stare solo su una che sia esattamente di un grado più alta (nero e rosso si alternano da soli); le 4 celle libere tengono 1 carta ciascuna',
      'Porta entrambi i semi a casa per superare il livello; se non si può più muovere niente, hai perso'
    ],
    pt: [
      'Dois naipes, de A a 8, 16 cartas ao todo; as casas “lar” no canto superior direito recolhem as cartas na ordem A→8',
      'Nas colunas, uma carta só pode ficar sobre outra exatamente um valor maior (preto e vermelho se alternam naturalmente); as 4 casas livres guardam 1 carta cada',
      'Recolher os dois naipes completos conclui o nível; se nenhuma jogada sobrar, você perde'
    ],
    ru: [
      'Две масти от A до 8, всего 16 карт; «дома» в правом верхнем углу собирают их по порядку A→8',
      'В столбце карту можно класть только на карту ровно на одно значение старше (чёрное и красное чередуются сами собой); в 4 свободные ячейки влезает по 1 карте',
      'Обе масти полностью по домам — пройдено; если ходов больше нет — поражение'
    ],
    ja: [
      '2つのスートにそれぞれ A~8、合計 16枚のカードがあります。右上の「ホーム」が A→8 の順にカードを集めます',
      '列のなかでは「ちょうど1つ小さい」カードの上にしか置けません（黒と赤が自然に交互になります）。4つのフリーセルにはそれぞれ 1枚だけ仮置きできます',
      '2つのスートがすべてホームに収まればクリアです。もう動かせる手がなくなると負けです'
    ],
    ko: [
      '두 무늬 각각 A~8, 모두 16장의 카드가 있고, 오른쪽 위의 「홈」이 A→8 순서로 카드를 모읍니다',
      '열 안에는 「딱 한 단계 작은」 카드만 올릴 수 있고(검정·빨강이 자연히 교대합니다), 4개의 자유칸에는 각각 1장씩 임시로 둘 수 있습니다',
      '두 무늬가 모두 제자리에 가면 클리어입니다; 더 이상 둘 수 없으면 패배입니다'
    ],
    ar: [
      'لونان من الورق، A~٨، أي ١٦ ورقةً إجمالًا، وخانات «البيت» في أعلى اليمين تجمعها بترتيب A→٨',
      'داخل العمود لا توضع الورقة إلا على ورقة أعلى منها بدرجة واحدة بالضبط (الأسود والأحمر يتناوبان طبيعيًا)، ولكل خانة من الخانات الحرة الأربع ورقة واحدة',
      'أعِد اللونين كاملين إلى مكانهما لتجتاز؛ وإذا لم يبقَ أي نقل ممكن خسرت'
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
    ],
    it: [
      'Appena un puntino si accende sullo schermo, toccalo subito',
      'Il numero di round dipende dalla difficoltà (6 / 8 / 10); vengono calcolati il tempo di reazione medio e il migliore',
      'Superi il livello con una media sotto 550ms e non più di 2 tocchi a vuoto'
    ],
    pt: [
      'Assim que um ponto acender na tela, toque nele na hora',
      'O número de rodadas depende da dificuldade (6 / 8 / 10), e o seu tempo médio e o melhor tempo são registrados',
      'Tempo médio abaixo de 550ms e no máximo 2 toques fora concluem o nível'
    ],
    ru: [
      'Как только на экране загорается точка — сразу жми на неё',
      'Число попыток зависит от сложности (6 / 8 / 10); считается среднее время реакции и лучшее',
      'Пройдено, если среднее меньше 550 мс и промахов не больше 2'
    ],
    ja: [
      '画面の円が光ったら、すぐにタップします',
      '回数は難易度によって変わります（6 / 8 / 10 回）。平均反応時間といちばん速い1回を計算します',
      '平均反応が 550ms 未満で、外したタップが 2回以下ならクリアです'
    ],
    ko: [
      '화면의 원이 켜지는 순간 바로 탭해야 합니다',
      '횟수는 난이도에 따라 다르며(6 / 8 / 10회), 평균 반응 시간과 가장 빨랐던 기록을 계산합니다',
      '평균 반응이 550ms 미만이고 잘못 탭한 횟수가 2회 이하면 클리어입니다'
    ],
    ar: [
      'بمجرد أن تضيء نقطة على الشاشة اضغط عليها فورًا',
      'تتغير عدد المرات مع الصعوبة (٦ / ٨ / ١٠)، ويُحسب متوسط زمن ردّك وأسرع مرة لك',
      'تجتاز إذا كان متوسط ردّك أقل من ٥٥٠ مللي ثانية ولم تخطئ الهدف أكثر من مرتين'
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
    ],
    it: [
      'Appena compare un numero, decidi subito se è pari o dispari e premi «pari» o «dispari»',
      'Il numero di domande cambia con la difficoltà; viene calcolato il tempo di reazione medio',
      'Superi il livello con una media sotto 900ms e non più di 1 risposta sbagliata'
    ],
    pt: [
      'Assim que um número aparecer, decida na hora se ele é ímpar ou par e toque em Ímpar ou Par',
      'O número de rodadas varia com a dificuldade; o seu tempo médio de reação é registrado',
      'Média abaixo de 900ms e no máximo 1 erro concluem o nível'
    ],
    ru: [
      'Появилось число — сразу решай, чётное оно или нечётное, и жми «Нечётное» или «Чётное»',
      'Число вопросов зависит от сложности; считается среднее время реакции',
      'Пройдено, если среднее меньше 900 мс и ошибок не больше 1'
    ],
    ja: [
      '数字が光ったらすぐに奇数か偶数かを判断して、「奇」か「偶」を押します',
      '問題数は難易度によって変わります。平均反応時間を計算します',
      '平均が 900ms 未満で、まちがいが 1回以下ならクリアです'
    ],
    ko: [
      '숫자가 켜지면 곧바로 홀수인지 짝수인지 판단해 「홀」이나 「짝」을 누릅니다',
      '문제 수는 난이도에 따라 달라집니다; 평균 반응 시간을 계산합니다',
      '평균이 900ms 미만이고 오답이 1회 이하면 클리어입니다'
    ],
    ar: [
      'بمجرد أن يظهر الرقم احكم فورًا: أزوجي هو أم فردي؟ ثم اضغط «فردي» أو «زوجي»',
      'يتغير عدد الأسئلة مع الصعوبة، ويُحسب متوسط زمن ردّك',
      'تجتاز إذا كان المتوسط أقل من ٩٠٠ مللي ثانية وأخطأت مرة واحدة على الأكثر'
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
    ],
    it: [
      'Il numero lampeggia sullo schermo e sparisce: devi capire se era pari o dispari',
      'Il lampo dura sempre meno, quindi più vai avanti più diventa difficile vederlo',
      'Livello Normale: 18 domande in tutto, superi con almeno 13 risposte giuste; il numero di domande e la soglia di superamento cambiano con la difficoltà'
    ],
    pt: [
      'O número pisca na tela e some: você decide se ele era ímpar ou par',
      'O tempo de exibição encurta cada vez mais, e no fim fica difícil enxergar',
      'No Normal: 18 perguntas ao todo, e pelo menos 13 certas concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Число мелькает на экране и исчезает — определи, чётное оно было или нечётное',
      'Вспышка с каждым разом короче, дальше разглядеть всё труднее',
      'Обычная: всего 18 вопросов, верных нужно 13 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '数字が画面に一瞬だけ出てすぐ消えるので、それが奇数だったか偶数だったかを判断します',
      '一瞬だけ出る時間はどんどん短くなり、後半ほど見えにくくなります',
      'ふつう：全 18問、13問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '숫자가 화면에 잠깐 번쩍하고 사라지면, 방금 전 그것이 홀수였는지 짝수였는지 판단합니다',
      '번쩍이는 시간이 점점 짧아져서, 뒤로 갈수록 더 알아보기 어려워집니다',
      '보통 난이도: 모두 18문제 중 13문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يظهر الرقم على الشاشة ومضةً ثم يختفي، فعليك الحكم: أكان زوجيًا أم فرديًا؟',
      'تقصر مدة الومضة شيئًا فشيئًا، فيصعب تمييزها في الجولات المتأخرة',
      'في العادي: ١٨ سؤالًا إجمالًا، وتجتاز بـ ١٣ إجابة صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Quando compare la luce verde tocca in fretta; quando compare la rossa devi trattenerti e non toccare',
      'Toccare sul rosso è un falso allarme e ti penalizza',
      'Livello Normale: superi con almeno 17 risposte giuste su 20 prove e non più di 1 falso allarme; il numero di prove e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Toque quando a luz verde aparecer; no vermelho, segure a mão e não toque',
      'Tocar no vermelho é toque errado e desconta pontos',
      'No Normal: pelo menos 17 acertos em 20 tentativas e no máximo 1 toque errado concluem o nível; o número de provas e a meta variam com a dificuldade'
    ],
    ru: [
      'Зелёный свет — жми быстрее; красный — держись и не жми',
      'Нажатие на красный — ложная тревога, она идёт в минус',
      'Обычная: из 20 проб нужно 17 и больше верных и не больше 1 ложной тревоги; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '青信号が出たらすぐタップし、赤信号が出たら押さずにがまんします',
      '赤信号でタップすると誤タップになり、減点されます',
      'ふつう：20試行のうち 17回以上正解し、誤タップが 1回以下ならクリアです。試行数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '초록불이 나오면 바로 탭하고, 빨간불이 나오면 참고 탭하지 않아야 합니다',
      '빨간불에 탭하면 오반응으로 점수가 깎입니다',
      '보통 난이도: 20라운드 중 17회 이상 맞히고 오반응이 1회 이하면 클리어입니다; 라운드 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'اضغط عند ظهور الضوء الأخضر، واكبح يدك ولا تضغط عند ظهور الأحمر',
      'الضغط على الأحمر خطأ يُحسب عليك وينقص من درجتك',
      'في العادي: تجتاز بـ ١٧ إجابة صحيحة أو أكثر من ٢٠ محاولة، وبخطأ واحد على الأكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'La maggior parte dei round è «via»: tocca appena lo vedi',
      'Ogni tanto compare il segnale rosso di stop: in quel momento premere è un errore',
      'Il numero di round e la soglia cambiano con la difficoltà (8/12/16 round, circa il 70%), e serve un tempo di reazione medio ai «via» sotto 800ms'
    ],
    pt: [
      'Na maioria das rodadas o sinal é “vai”: toque assim que aparecer',
      'De vez em quando acende o vermelho, e tocar nesse momento é erro',
      'O número de rodadas e a meta variam com a dificuldade (8/12/16 rodadas, cerca de 70%), e a reação média nas de “vai” precisa ficar abaixo de 800ms'
    ],
    ru: [
      'В большинстве раундов сигнал «вперёд» — увидел и сразу жми',
      'Иногда загорается красный стоп — нажатие в этот момент считается ошибкой',
      'Число раундов и порог зависят от сложности (8/12/16 раундов, около 70%), плюс среднее время реакции на «вперёд» меньше 800 мс'
    ],
    ja: [
      'ほとんどのラウンドは「ゴー」です。見たらすぐタップしてください',
      'ときどき赤信号が灯るので、そのときに押すとまちがいになります',
      'ラウンド数とクリア条件は難易度によって変わります（8/12/16 ラウンド、およそ 7割）。さらに「ゴー」の平均反応が 800ms 未満ならクリアです'
    ],
    ko: [
      '대부분의 라운드는 「출동」입니다 — 보이면 즉시 탭합니다',
      '이따금 빨간불이 켜지는데, 그때 누르면 오답입니다',
      '라운드 수와 클리어 기준은 난이도에 따라 달라지며(8/12/16라운드, 약 70%), 「출동」의 평균 반응이 800ms 미만이면 클리어입니다'
    ],
    ar: [
      'معظم الجولات «انطلق» — اضغط بمجرد أن تراها',
      'تظهر أحيانًا إشارة توقف حمراء، والضغط حينها خطأ',
      'يتغير عدد الجولات وحد الاجتياز مع الصعوبة (٨/١٢/١٦ جولة، نحو ٧٠٪)، وتجتاز إذا كان متوسط ردّك في «انطلق» أقل من ٨٠٠ مللي ثانية'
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
    ],
    it: [
      'I simboli lampeggiano uno dopo l\'altro; tocca il pulsante solo quando vedi ◆',
      'Con gli altri simboli devi trattenerti: toccare è un falso allarme',
      'Superi il livello con abbastanza centri e pochi falsi allarmi (il numero di stimoli e la soglia cambiano con la difficoltà)'
    ],
    pt: [
      'Os símbolos piscam um após outro; só toque no botão quando aparecer ◆',
      'Com qualquer outro símbolo, segure a mão: tocar conta como alarme falso',
      'Acertos suficientes e poucos alarmes falsos concluem o nível (o número de estímulos e a meta variam com a dificuldade)'
    ],
    ru: [
      'Символы мелькают один за другим — жми кнопку, только когда видишь ◆',
      'На любой другой символ надо сдержаться: нажал — это ложная тревога',
      'Пройдено при достаточном числе попаданий и малом числе ложных тревог (число стимулов и порог зависят от сложности)'
    ],
    ja: [
      '記号が次々と一瞬だけ現れます。◆ が出たときだけボタンを押します',
      'それ以外の記号ではがまんしてください。押すと誤報になります',
      '命中が十分に多く、誤報が十分に少なければクリアです（刺激数とクリア条件は難易度によって変わります）'
    ],
    ko: [
      '기호가 하나씩 번쩍이며 나타나는데, ◆가 보일 때만 버튼을 탭합니다',
      '다른 기호가 보이면 반드시 참아야 합니다 — 탭하면 오보입니다',
      '적중이 충분히 많고 오보가 충분히 적으면 클리어입니다(자극 수와 클리어 기준은 난이도에 따라 달라집니다)'
    ],
    ar: [
      'تظهر الرموز ومضةً واحدة بعد الأخرى، ولا تضغط الزر إلا عند رؤية ◆',
      'عند أي رمز آخر عليك أن تكبح — والضغط حينها إنذار كاذب',
      'تجتاز بإصابات صحيحة كافية وإنذارات كاذبة قليلة (يتغير عدد المنبهات وحد الاجتياز مع الصعوبة)'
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
    ],
    it: [
      'Sullo schermo compare una parola di colore, stampata però in un altro colore (per esempio la parola «rosso» stampata in verde)',
      'Devi rispondere con il colore dell\'inchiostro, non con quello che c\'è scritto',
      'Livello Normale: 12 domande, superi con almeno 10 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Na tela aparece uma palavra de cor impressa em outra cor (por exemplo “vermelho” em tinta verde)',
      'Responda pela cor da tinta, não pelo que a palavra diz',
      'No Normal: pelo menos 10 acertos em 12 perguntas concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'На экране слово-цвет, напечатанное другим цветом (например, «красный» зелёными чернилами)',
      'Отвечать надо по цвету чернил, а не по тому, что написано',
      'Обычная: из 12 вопросов верных нужно 10 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '画面には色の名前が、別の色で印刷されて出てきます（たとえば「赤」を緑で印刷したもの）',
      '答えるのはインクの色で、書かれている文字ではありません',
      'ふつう：12問のうち 10問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '화면에는 색을 뜻하는 단어가 다른 색으로 인쇄되어 나옵니다(예: “빨강”이라는 글자를 초록으로 인쇄)',
      '답해야 하는 것은 잉크 색이지, 글자가 무엇을 뜻하는지가 아닙니다',
      '보통 난이도: 12문제 중 10문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تظهر كلمة لون مطبوعة بلون آخر (مثل «أحمر» بحبر أخضر)',
      'المطلوب لون حبرها، لا ما تقوله الكلمة',
      'في العادي: تجتاز بـ ١٠ إجابات صحيحة أو أكثر من ١٢؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Sempre parole in cui significato e inchiostro non coincidono, ma questa volta al contrario',
      'Devi rispondere con quello che dice la parola, non con il colore dell\'inchiostro',
      'Livello Normale: 12 domande, superi con almeno 10 risposte giuste e una media sotto 1800ms; il numero di domande e la soglia variano con la difficoltà'
    ],
    pt: [
      'O mesmo tipo de palavra, com sentido e tinta em conflito, mas agora ao contrário',
      'Responda pelo que a palavra diz, não pela cor da tinta',
      'No Normal: pelo menos 10 acertos em 12 e média abaixo de 1800ms concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'То же слово, где смысл и цвет чернил расходятся, но теперь наоборот',
      'Отвечать надо по тому, что написано, а не по цвету чернил',
      'Обычная: из 12 вопросов верных нужно 10 и больше и среднее время меньше 1800 мс; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '同じく「字の意味とインクの色が食い違う」文字ですが、今回は逆です',
      '答えるのは書かれている文字で、インクの色ではありません',
      'ふつう：12問のうち 10問以上正解し、さらに平均反応が 1800ms 未満ならクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '똑같이 「글자 뜻과 잉크 색이 다른」 글자지만, 이번에는 반대입니다',
      '답해야 하는 것은 글자가 무엇을 뜻하는지이며, 잉크 색이 아닙니다',
      '보통 난이도: 12문제 중 10문제 이상 맞히고 평균 반응이 1800ms 미만이면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'الكلمة نفسها حيث يخالف المعنى الحبر، لكن هذه المرة بالعكس',
      'المطلوب ما تقوله الكلمة، لا لون حبرها',
      'في العادي: تجتاز بـ ١٠ إجابات صحيحة أو أكثر من ١٢ ومتوسط أقل من ١٨٠٠ مللي ثانية؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Compare una cifra, ma la sua dimensione è fatta apposta per confonderti (i valori piccoli stampati grandi, i grandi stampati piccoli)',
      'Guarda solo il numero: è maggiore o minore di 5?',
      'Livello Normale: 12 domande, superi con almeno 10 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Um número aparece, mas o tamanho da fonte atrapalha de propósito (valores pequenos enormes, valores grandes minúsculos)',
      'Ignore o tamanho: julgue só o valor, se ele é maior ou menor que 5',
      'No Normal: pelo menos 10 acertos em 12 perguntas concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Появляется цифра, но размер шрифта нарочно путает (маленькие значения напечатаны крупно, большие — мелко)',
      'Смотри только на само число — больше оно 5 или меньше',
      'Обычная: из 12 вопросов верных нужно 10 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '数字が出ますが、その文字の大きさがわざと邪魔をしてきます（小さい数字は大きく、大きい数字は小さく印刷されます）',
      '数字そのものだけを見てください。5 より大きいか小さいかです',
      'ふつう：12問のうち 10問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '숫자가 나타나는데, 글자 크기가 일부러 헷갈리게 되어 있습니다(작은 수가 크게, 큰 수가 작게 인쇄됩니다)',
      '숫자 자체만 봅니다 — 5보다 큰지 작은지',
      '보통 난이도: 12문제 중 10문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يظهر رقم، لكن حجم خطه متعمَّد الإرباك (القيم الصغيرة بخط ضخم والكبيرة بخط ضئيل)',
      'انظر إلى الرقم وحده — هل هو أكبر من ٥ أم أصغر؟',
      'في العادي: تجتاز بـ ١٠ إجابات صحيحة أو أكثر من ١٢؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Giudizi tipo Stroop su significato contro colore dell\'inchiostro, con le due domande che si alternano',
      'Leggi bene se la domanda chiede la parola o l\'inchiostro, poi scegli',
      'Il numero di domande e la soglia cambiano con la difficoltà; con 6 errori hai perso'
    ],
    pt: [
      'Julgamento estilo Stroop entre o sentido da palavra e a cor da tinta, com as duas perguntas se alternando',
      'Leia com atenção se a pergunta é sobre a palavra ou sobre a tinta, e só então olhe as opções',
      'O número de perguntas e a meta variam com a dificuldade; 6 erros e você perde'
    ],
    ru: [
      'Проверка в духе Струпа — «слово против цвета»; вопрос чередуется между двумя вариантами',
      'Сначала разберись, о чём спрашивают — о слове или о цвете чернил, потом выбирай вариант',
      'Число вопросов и порог зависят от сложности; 6 ошибок — поражение'
    ],
    ja: [
      'ストループ式の「語の意味 vs インクの色」を判断します。2種類の問い方が交互に出ます',
      '問いが「文字」を聞いているのか「インクの色」を聞いているのかを確かめてから、選択肢を見てください',
      '問題数とクリア条件は難易度によって変わります。6問まちがえると負けです'
    ],
    ko: [
      '스트룹 방식의 「단어 뜻 vs 잉크 색」 판단 문제로, 두 가지 질문 방식이 번갈아 나옵니다',
      '질문이 「글자」를 묻는지 「잉크 색」을 묻는지 잘 확인한 뒤 보기를 봅니다',
      '문제 수와 클리어 기준은 난이도에 따라 달라집니다; 6문제를 틀리면 패배입니다'
    ],
    ar: [
      'حكم بأسلوب ستروب بين معنى الكلمة ولون الحبر، والسؤال يتبادل بين الاثنين',
      'دقّق: هل يسأل السؤال عن «الكلمة» أم عن «لون الحبر»؟ ثم اختر',
      'يتغير عدد الأسئلة وحد الاجتياز مع الصعوبة؛ وستة أخطاء تعني الخسارة'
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
    ],
    it: [
      'Tra tanti quadrati sullo schermo uno si illumina: toccalo per fare punti',
      'Dopo che l\'hai colpito si sposta altrove e si riaccende',
      'Superi il livello con abbastanza centri (il tempo limite e il numero di centri richiesto cambiano con la difficoltà); i tocchi sbagliati non tolgono tempo ma vengono contati'
    ],
    pt: [
      'Entre os quadrados da tela um acende: toque nele para pontuar',
      'Depois do acerto ele muda de lugar e acende de novo',
      'Acertos suficientes concluem o nível (o tempo limite e a meta variam com a dificuldade); toque errado não desconta tempo, mas é contado'
    ],
    ru: [
      'Среди квадратов на экране один загорается — жми на него и получай очки',
      'После попадания он сам переезжает в другое место и загорается снова',
      'Пройдено при достаточном числе попаданий (лимит времени и цель по попаданиям зависят от сложности); промах не отнимает время, но считается ошибкой'
    ],
    ja: [
      '画面の四角のなかで1つが光るので、それをタップするとスコアが入ります',
      'タップすると、場所を変えてもう一度光ります',
      '決められた回数だけ命中すればクリアです（制限時間と目標回数は難易度によって変わります）。まちがえてタップしても時間は減りませんが、誤タップとして数えます'
    ],
    ko: [
      '화면의 사각형 중 하나가 빛나는데, 그것을 탭하면 점수를 얻습니다',
      '탭하고 나면 스스로 다른 위치로 옮겨 다시 빛납니다',
      '충분히 많이 맞히면 클리어입니다(제한 시간과 목표 횟수는 난이도에 따라 달라집니다); 잘못 탭해도 시간이 깎이지는 않지만 오탭으로 기록됩니다'
    ],
    ar: [
      'بين مربعات الشاشة واحد يضيء، اضغط عليه لتسجيل نقطة',
      'بعد إصابته ينتقل إلى موضع آخر ويضيء من جديد',
      'تجتاز بإصابات كافية (يتغير الوقت المحدد وعدد الإصابات المستهدف مع الصعوبة)؛ والضغط الخاطئ لا ينقص الوقت لكنه يُحتسب'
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
    ],
    it: [
      'Gli occhi sullo schermo ogni tanto fanno un battito di ciglia in fretta (circa 0.2 secondi)',
      'Appena vedi un battito di ciglia tocca il pulsante; se non c\'è stato, non toccare',
      'Superi il livello con almeno 6 centri su 10 battiti di ciglia e non più di 3 falsi allarmi'
    ],
    pt: [
      'Os olhos na tela piscam rápido de vez em quando, por cerca de 0.2 segundo',
      'Toque no botão assim que perceber um piscar; sem piscar, não toque',
      'Pelo menos 6 acertos em 10 piscadas e no máximo 3 alarmes falsos concluem o nível'
    ],
    ru: [
      'Глаза на экране время от времени быстро моргают (примерно 0.2 секунды)',
      'Увидел моргание — сразу жми кнопку; не моргнуло — не жми',
      'Пройдено, если из 10 морганий поймано 6 и больше и ложных тревог не больше 3'
    ],
    ja: [
      '画面の目がときどき素早くまばたきします（およそ 0.2 秒）',
      'まばたきが見えたらすぐボタンを押し、まばたきがなければ押さないでください',
      '10回のまばたきのうち 6回以上命中し、誤報が 3回以下ならクリアです'
    ],
    ko: [
      '화면의 눈이 이따금 아주 빠르게 깜빡입니다(약 0.2초)',
      '깜빡임이 보이면 바로 버튼을 탭하고, 깜빡이지 않았으면 탭하지 않습니다',
      '10번의 깜빡임 중 6번 이상 맞히고 오보가 3회 이하면 클리어입니다'
    ],
    ar: [
      'تغمز العينان على الشاشة بسرعة أحيانًا (نحو ٠٫٢ ثانية)',
      'اضغط الزر بمجرد أن تلتقط الغمزة، ولا تضغط إن لم تكن هناك غمزة',
      'تجتاز بـ ٦ إصابات أو أكثر من ١٠ غمزات، وبإنذارات كاذبة لا تتجاوز ٣'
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
    ],
    it: [
      'In un campo scuro 5×5 solo le caselle dentro il «tunnel» centrale sono illuminate, e l\'obiettivo 🎯 sta sempre dentro la zona illuminata',
      'Ogni volta che lo trovi il tunnel si restringe di un anello e i distrattori intorno si fanno più scuri',
      'Trova 6 obiettivi per superare il livello; con 3 tocchi sbagliati fallisci'
    ],
    pt: [
      'Num tabuleiro 5×5 no escuro só as casas dentro do “túnel” central ficam acesas, e o 🎯 está sempre na área iluminada',
      'A cada alvo encontrado o túnel encolhe um anel e os distratores ao redor ficam mais apagados',
      'Encontrar 6 alvos conclui o nível; 3 toques errados e você falha'
    ],
    ru: [
      'На тёмном поле 5×5 светятся только клетки внутри центрального «туннеля», и 🎯 всегда прячется в этой светлой зоне',
      'Каждая находка сужает туннель на одно кольцо, а помехи вокруг становятся всё тусклее',
      'Найди 6 целей — пройдено; 3 промаха — провал'
    ],
    ja: [
      '5×5 の暗い盤面では、中央の「トンネル」の半径に入るマスだけが明るく、目標の 🎯 は必ずその明るい範囲のなかに隠れています',
      '1回見つけるたびにトンネルが1周ぶん狭くなり、まわりの邪魔な選択肢はどんどん暗くなります',
      '目標を 6個見つけるとクリアです。3回まちがえてタップすると失敗です'
    ],
    ko: [
      '5×5의 어두운 화면에서 중앙 「터널」 반경 안의 칸만 밝으며, 목표 🎯는 반드시 밝은 영역에 숨어 있습니다',
      '한 번 찾을 때마다 터널이 한 겹씩 좁아지고, 주변 방해 요소는 점점 더 어두워집니다',
      '목표 6개를 찾으면 클리어입니다; 3번 잘못 탭하면 실패입니다'
    ],
    ar: [
      'على لوح معتم ٥×٥ لا تضيء إلا الخلايا داخل «نفق» مركزي، والهدف 🎯 كائنٌ دائمًا داخل المنطقة المضيئة',
      'كل مرة تجد فيها الهدف يضيق النفق حلقةً واحدة، فتصير المشتّتات حوله أعتم',
      'اعثر على ٦ أهداف لتجتاز؛ وثلاث ضغطات خاطئة تعني الفشل'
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
    ],
    it: [
      'La freccia ti confonde su tre fronti insieme: dove punta, cosa dice la sua etichetta e dove si trova',
      'Segui la direzione reale della freccia e ignora l\'etichetta',
      'Livello Normale: 12 domande, superi con almeno 9 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'A seta confunde você em três frentes ao mesmo tempo: para onde aponta, o que diz o texto e onde ela está (por exemplo, escrito “esquerda”, apontando para a direita e posicionada em cima)',
      'Siga apenas a direção real da seta e ignore o rótulo',
      'No Normal: pelo menos 9 acertos em 12 perguntas concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'У стрелки сбивают с толку три вещи сразу: куда она указывает, что на ней написано и где она стоит (например, написано «влево», нарисована вправо, а стоит сверху)',
      'Иди только за реальным направлением стрелки, не обращая внимания на надпись',
      'Обычная: из 12 вопросов верных нужно 9 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '矢印の「向き / 文字 / 位置」の3つが互いに食い違います（たとえば文字は左、矢印は右、位置は上）',
      '矢印が実際に向いている方向にだけ従い、書かれている文字は無視してください',
      'ふつう：12問のうち 9問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '화살표의 「방향 / 글자 / 위치」 세 가지가 서로 헷갈리게 되어 있습니다(예: 왼쪽이라고 쓰였는데 오른쪽을 향하고, 위치는 위쪽)',
      '화살표가 실제로 가리키는 방향만 따르고, 무슨 글자가 쓰였는지는 무시합니다',
      '보통 난이도: 12문제 중 9문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'السهم يربكك في ثلاثة أمور معًا: اتجاهه، وما يكتبه، وموضعه (مثلًا مكتوب «يسار» والرسم إلى اليمين والموضع في الأعلى)',
      'اتبع اتجاه السهم الفعلي ولا تعبأ بما هو مكتوب',
      'في العادي: تجتاز بـ ٩ إجابات صحيحة أو أكثر من ١٢؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Ogni parola tiene solo la prima e l\'ultima lettera, il resto è mescolato (tipo tihs)',
      'Leggi la frase a orecchio, poi scegli l\'opzione giusta',
      'Livello Normale: superi leggendo bene almeno 4 frasi su 6; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Cada palavra mantém só a primeira e a última letra, com o meio todo embaralhado (tipo tihs)',
      'Leia a frase pelo feeling e escolha a opção que corresponde a ela',
      'No Normal: pelo menos 4 acertos em 6 frases concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'В каждом слове остаются только первая и последняя буквы, середина перемешана (вроде tihs)',
      'Считай смысл на ощупь и выбери из вариантов то предложение, которое совпадает',
      'Обычная: из 6 предложений верных нужно 4 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '各単語は最初と最後の文字だけ残して、まん中はすべて入れ替わっています（tihs のような形です）',
      '語感で文全体を読み取り、選択肢から正しい文を選びます',
      'ふつう：6文のうち 4文以上正しく読めればクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '각 단어는 첫 글자와 끝 글자만 남고 가운데가 모두 뒤섞여 있습니다(예: tihs처럼)',
      '감각으로 문장 전체를 읽어 낸 뒤, 보기에서 맞는 문장을 고릅니다',
      '보통 난이도: 6문장 중 4문장 이상을 제대로 읽으면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يبقى في كل كلمة حرفاها الأول والأخير ويُخلط ما بينهما (مثل tihs)',
      'اقرأ الجملة بحسّك اللغوي، ثم اختر الجملة الصحيحة من بين الخيارات',
      'في العادي: تجتاز بقراءة ٤ جمل صحيحة أو أكثر من ٦؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Ti viene dato un suono come /aɪ/: scegli tra quattro parole quella che ha lo stesso suono',
      'Nella stessa domanda vengono mescolate parole simili nella grafia ma dal suono diverso',
      'Superi il livello con abbastanza risposte giuste (il numero di domande e il tempo limite cambiano con la difficoltà); un tocco sbagliato costa 2 secondi'
    ],
    pt: [
      'Aparece uma dica de som (como /aɪ/) e você escolhe, entre quatro palavras, a que tem esse som',
      'Palavras parecidas na escrita mas com som diferente entram de propósito',
      'Acertos suficientes concluem o nível (o número de perguntas e o tempo limite variam com a dificuldade); toque errado custa 2 segundos'
    ],
    ru: [
      'Тебе дают подсказку по звучанию (например, /aɪ/) — выбери из четырёх слов то, которое читается так же',
      'В тот же вопрос нарочно подмешивают слова с похожим написанием, но другим звучанием',
      'Верных ответов нужно достаточно (число вопросов и лимит времени зависят от сложности); промах штрафуется на 2 секунды'
    ],
    ja: [
      '発音のヒントが出ます（たとえば /aɪ/）。4つの単語から、それと同じ音のものを選びます',
      '同じ問題には、つづりが似ていて読みが違う単語が混ざっています',
      '決められた数だけ正解すればクリアです（問題数と制限時間は難易度によって変わります）。まちがえると 2秒のペナルティです'
    ],
    ko: [
      '발음 힌트가 주어지면(예: /aɪ/), 네 단어 중 같은 발음인 것을 고릅니다',
      '같은 문제에 철자는 비슷하지만 발음이 다른 단어가 섞여 나옵니다',
      '충분히 많이 맞히면 클리어입니다(문제 수와 제한 시간은 난이도에 따라 달라집니다); 잘못 탭하면 2초가 깎입니다'
    ],
    ar: [
      'يُعطى لك تلميح للنطق (مثل /aɪ/)، فاختر من بين أربع كلمات الكلمة التي تشترك معه في الصوت',
      'تُخلط في السؤال نفسه كلمات متقاربة الكتابة لكن مختلفة النطق',
      'اجب عن أسئلة صحيحة كافية لتجتاز (يتغير عدد الأسئلة والوقت المحدد مع الصعوبة)؛ والضغط الخاطئ يخصم ثانيتين'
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
    ],
    it: [
      'Il numero segreto sta tra 1 e 100 e hai 7 tentativi',
      'Dopo ogni tentativo scopri se sei andato troppo in alto o troppo in basso: restringi con una ricerca binaria',
      'Indovinalo entro 7 tentativi per superare il livello; se finisci i tentativi fallisci'
    ],
    pt: [
      'O número secreto está entre 1 e 100 e você tem 7 tentativas',
      'A cada palpite você fica sabendo se passou para cima ou para baixo: vá estreitando como numa busca binária',
      'Acertar dentro de 7 tentativas conclui o nível; se elas acabarem, você falha'
    ],
    ru: [
      'Загаданное число от 1 до 100, у тебя 7 попыток',
      'После каждой догадки тебе скажут, больше оно или меньше, — сужай диапазон делением пополам',
      'Угадай за 7 попыток — пройдено; кончатся попытки — провал'
    ],
    ja: [
      '秘密の数字は 1 から 100 のあいだにあり、挑戦は 7回です',
      '予想するたびに大きすぎるか小さすぎるかを教えてくれるので、二分探索のように範囲を狭めていきます',
      '7回以内に当てればクリアです。回数を使い切ると失敗です'
    ],
    ko: [
      '비밀 숫자는 1에서 100 사이에 있고, 기회는 7번입니다',
      '추측할 때마다 너무 큰지 작은지 알려 주므로, 이분법으로 범위를 좁혀 갑니다',
      '7번 안에 맞히면 클리어입니다; 기회를 다 쓰면 실패입니다'
    ],
    ar: [
      'الرقم السري بين ١ و١٠٠، ولك ٧ محاولات',
      'بعد كل تخمين يُخبرك هل خمّنت كبيرًا أم صغيرًا، فضيِّق المجال كما في البحث الثنائي',
      'خمّنه في غضون ٧ محاولات لتجتاز؛ وإذا نفدت المحاولات فشلت'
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
    ],
    it: [
      'Calcolo mentale a raffica contro il tempo, una domanda dopo l\'altra (il tempo limite cambia con la difficoltà)',
      'Le risposte giuste danno punti, quelle sbagliate tolgono tempo: più vai veloce e più sali',
      'Arriva a 100 punti per superare il livello'
    ],
    pt: [
      'Contas de cabeça contra o relógio, uma pergunta atrás da outra (o tempo limite varia com a dificuldade)',
      'Acerto soma pontos, erro custa tempo: quanto mais rápido o ritmo, mais alto você chega',
      'Chegar a 100 pontos conclui o nível'
    ],
    ru: [
      'Быстрый счёт в уме на время, пример за примером (лимит времени зависит от сложности)',
      'Верный ответ даёт очки, ошибка отнимает время; чем быстрее темп, тем выше счёт',
      'Набери 100 очков — уровень пройден'
    ],
    ja: [
      '制限時間つきの暗算を、1問ずつ続けて答えていきます（制限時間は難易度によって変わります）',
      '正解するとスコアが入り、まちがえると時間が減ります。テンポが速いほどスコアが伸びます',
      'スコア 100 を取ればクリアです'
    ],
    ko: [
      '제한 시간 암산 퀴즈로, 문제가 계속 이어집니다(제한 시간은 난이도에 따라 달라집니다)',
      '맞히면 점수가 오르고 틀리면 시간이 깎이며, 속도가 빠를수록 점수가 더 높습니다',
      '100점을 얻으면 클리어입니다'
    ],
    ar: [
      'حساب ذهني على عجل داخل وقت محدد، سؤالًا بعد سؤال (يتغير الوقت المحدد مع الصعوبة)',
      'الإجابة الصحيحة تزيد النقاط والخاطئة تخصم من الوقت، وكلما أسرعت ارتفع مجموعك',
      'اجمع ١٠٠ نقطة لتجتاز'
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
    ],
    it: [
      'Ti vengono dati tre numeri e un valore obiettivo, con 4 espressioni qui sotto',
      'Scegli l\'espressione il cui risultato è esattamente il valore obiettivo',
      'Livello Normale: 6 domande, superi con almeno 5 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Você recebe três números e um valor-alvo, com 4 expressões embaixo',
      'Escolha a expressão cujo resultado dá exatamente o valor-alvo',
      'No Normal: pelo menos 5 acertos em 6 perguntas concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Даны три числа и целевое значение, ниже 4 выражения',
      'Выбери выражение, результат которого точно равен цели',
      'Обычная: из 6 вопросов верных нужно 5 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '3つの数と1つの目標値が出て、下に 4つの式が並びます',
      '計算結果がちょうど目標値になる式を選びます',
      'ふつう：6問のうち 5問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '숫자 세 개와 목표값이 주어지고, 아래에 4개의 식이 있습니다',
      '결과가 정확히 목표값이 되는 식을 고릅니다',
      '보통 난이도: 6문제 중 5문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يُعطى لك ثلاثة أرقام وقيمة مستهدفة، وأدناه أربعة تعبيرات',
      'اختر التعبير الذي يكون نتيجته مساوية للقيمة المستهدفة بالضبط',
      'في العادي: تجتاز بـ ٥ إجابات صحيحة أو أكثر من ٦؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'All\'equazione manca uno tra + − × ÷: scegli quello che la rende vera',
      'Rispondi contro il tempo: più sei veloce, più domande vedi (il tempo limite cambia con la difficoltà)',
      'Superi il livello con abbastanza risposte giuste (il numero di domande e il tempo limite cambiano con la difficoltà); quando il tempo va a zero fallisci'
    ],
    pt: [
      'Falta um dos operadores + − × ÷ na equação: escolha o que a torna verdadeira',
      'Responda contra o relógio: quanto mais rápido, mais perguntas você vê (o tempo limite varia com a dificuldade)',
      'Acertos suficientes concluem o nível (o número de perguntas e o tempo limite variam com a dificuldade); quando o relógio zera, você falha'
    ],
    ru: [
      'В равенстве не хватает одного из + − × ÷ — выбери тот, при котором оно станет верным',
      'Отвечай на время, чем быстрее — тем больше вопросов (лимит времени зависит от сложности)',
      'Верных ответов нужно достаточно (число вопросов и лимит времени зависят от сложности); время вышло — провал'
    ],
    ja: [
      '等式に + − × ÷ のどれか1つが欠けているので、成り立つものを選びます',
      '制限時間つきで答えます。速く答えるほど多くの問題に進めます（制限時間は難易度によって変わります）',
      '決められた数だけ正解すればクリアです（問題数と制限時間は難易度によって変わります）。時間が 0 になると失敗です'
    ],
    ko: [
      '등식에서 + − × ÷ 중 하나가 빠져 있는데, 성립하게 만드는 것을 고릅니다',
      '제한 시간 안에 답하며, 빨리 풀수록 문제 수가 늘어납니다(제한 시간은 난이도에 따라 달라집니다)',
      '충분히 많이 맞히면 클리어입니다(문제 수와 제한 시간은 난이도에 따라 달라집니다); 시간이 0이 되면 실패입니다'
    ],
    ar: [
      'تنقص المعادلة إحدى العمليات + − × ÷، فاختر ما يجعلها صحيحة',
      'أجب داخل وقت محدد؛ فكلما أسرعت زاد عدد الأسئلة (يتغير الوقت المحدد مع الصعوبة)',
      'اجب عن أسئلة صحيحة كافية لتجتاز (يتغير عدد الأسئلة والوقت المحدد مع الصعوبة)؛ وإذا وصل الوقت إلى الصفر فشلت'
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
    ],
    it: [
      'Le cifre lampeggiano una dopo l\'altra; poi toccale a memoria in ordine inverso (1 2 3 diventa 3 2 1)',
      'Il numero di round cambia con la difficoltà (6 in Normale), e ogni due round si aggiunge una cifra',
      'Livello Normale: superi con almeno 5 round azzeccati; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Os números piscam um depois do outro; depois toque neles em ordem inversa, de memória (se foi 1 2 3, toque 3 2 1)',
      'O número de rodadas varia com a dificuldade (6 no Normal), e a cada duas rodadas entra mais um dígito',
      'No Normal: pelo menos 5 rodadas certas concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Цифры мелькают одна за другой; потом нажми их в обратном порядке по памяти (было 1 2 3, нажимаешь 3 2 1)',
      'Число раундов зависит от сложности (на обычной 6), каждые два раунда добавляется одна цифра',
      'Обычная: верных нужно 5 раундов и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '数字が次々と一瞬だけ現れます。消えたあと、記憶を頼りに逆の順でタップします（1 2 3 なら 3 2 1 とタップします）',
      'ラウンド数は難易度によって変わります（ふつうは 6ラウンド）。2ラウンドごとに桁が1つ増えます',
      'ふつう：5ラウンド以上正解すればクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '숫자가 하나씩 번쩍이며 나타나고, 다 끝나면 기억해서 거꾸로 탭합니다(정순이 1 2 3이면 3 2 1을 탭해야 합니다)',
      '라운드 수는 난이도에 따라 달라지며(보통 6회), 두 라운드마다 자릿수가 한 자리씩 늘어납니다',
      '보통 난이도: 5회 이상 맞히면 클리어입니다; 라운드 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تظهر الأرقام ومضةً واحدًا بعد الآخر، وبعد اختفائها اضغط عليها بالترتيب المعكوس من الذاكرة (١ ٢ ٣ تصبح ٣ ٢ ١)',
      'يتغير عدد الجولات مع الصعوبة (٦ جولات في العادي)، ويزيد رقم واحد كل جولتين',
      'في العادي: اجتز ٥ جولات صحيحة أو أكثر لتجتاز؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Le cifre lampeggiano una alla volta; quando spariscono ti viene chiesto «qual era la k-esima cifra?»',
      'Scrivila sul tastierino sullo schermo: se è giusto si aggiunge un\'altra cifra e si continua',
      'Lo span massimo di cifre cambia con la difficoltà (8 in Normale); una risposta sbagliata chiude la partita'
    ],
    pt: [
      'Os dígitos piscam um por vez e, no fim, você é perguntado “qual era o dígito número k?”',
      'Responda no teclado da tela: acertar acrescenta mais um dígito para continuar',
      'O limite de dígitos varia com a dificuldade (8 no Normal); um erro no meio encerra a partida'
    ],
    ru: [
      'Цифры мелькают по одной; когда исчезнут, тебя спрашивают: какая была k-я цифра?',
      'Ответь на клавиатуре на экране — верный ответ добавляет ещё одну цифру',
      'Предел длины зависит от сложности (на обычной 8 цифр); одна ошибка обрывает попытку'
    ],
    ja: [
      '数字が1桁ずつ一瞬だけ現れ、消えたあとに「k 桁目は何だったか」を聞かれます',
      '画面のキーボードで答えます。正解すると桁が1つ増えて続きます',
      '桁数の上限は難易度によって変わります（ふつうは 8桁）。途中でまちがえると失敗です'
    ],
    ko: [
      '숫자가 한 자리씩 번쩍이며 나타나고, 끝난 뒤 「k번째 자리는 무엇인가」를 묻습니다',
      '화면 키보드로 답하고, 맞히면 한 자리 더 길어져 계속 이어집니다',
      '자릿수 상한은 난이도에 따라 달라지며(보통 8자리), 도중에 틀리면 실패입니다'
    ],
    ar: [
      'تظهر الأرقام ومضةً رقمًا رقمًا، وبعد اختفائها يُسألك: «ما الرقم في الخانة رقم k؟»',
      'اكتبه على لوحة المفاتيح، وكل إجابة صحيحة تضيف رقمًا آخر',
      'يتغير الحد الأقصى لعدد الأرقام مع الصعوبة (٨ في العادي)؛ وإجابة خاطئة واحدة تُنهي الجولة'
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
    ],
    it: [
      'Prima guarda bene sotto quale bicchiere si trova la pallina',
      'Poi i bicchieri iniziano a mescolarsi: quando si fermano tocca la posizione della pallina',
      'Superi il livello azzeccando di fila i round previsti dalla difficoltà (4 / 5 / 7), con 2 mescolamenti in più a ogni round superato'
    ],
    pt: [
      'Primeiro veja com atenção em que copo a bola está',
      'Depois os copos começam a embaralhar; quando param, toque no lugar da bola',
      'Acertar todas as rodadas desta dificuldade (4 / 5 / 7) conclui o nível, e a cada uma delas entram 2 embaralhamentos a mais'
    ],
    ru: [
      'Сначала запомни, под какой чашкой шарик',
      'Потом чашки начинают мешать; когда остановятся, нажми туда, где шарик',
      'Пройдено, если подряд угадано нужное для этой сложности число раундов (4 / 5 / 7), и за каждый следующий раунд добавляется 2 перемешивания'
    ],
    ja: [
      'まずボールがどのカップの下にあるかを見ます',
      'そのあとカップが入れ替わり始めます。止まったらボールの位置をタップします',
      'このレベルのラウンド数（4 / 5 / 7 回）を連続で当てればクリアです。1レベル上がるごとに入れ替えが 2回増えます'
    ],
    ko: [
      '먼저 공이 어느 그릇 아래에 있는지 잘 봅니다',
      '이어서 그릇이 섞이기 시작하고, 멈추면 공의 위치를 탭합니다',
      '이 단계의 레벨 수(4 / 5 / 7레벨)만큼 연속으로 맞히면 클리어이며, 한 레벨을 넘을 때마다 섞는 횟수가 2번 늘어납니다'
    ],
    ar: [
      'انظر أولًا تحت أي كأس تقع الكرة',
      'ثم تبدأ الأكواب بالخلط؛ وعندما تتوقف اضغط على موضع الكرة',
      'اجتز هذا العدد من الجولات متتاليةً (٤ / ٥ / ٧ مراحل)، ويزيد خلطتان في كل مرحلة'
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
    ],
    it: [
      'Su un\'orbita circolare ci sono 12 punti e l\'obiettivo 🛰️ salta altrove ogni 1.1 secondi',
      'Ogni centro vale +1, i tocchi a vuoto vengono contati',
      'Superi il livello con 10 centri entro il tempo limite (il tempo limite cambia con la difficoltà); se il tempo finisce fallisci'
    ],
    pt: [
      '12 pontos ficam num anel e o alvo 🛰️ salta para outro lugar a cada 1.1 segundos',
      'Cada acerto vale +1, e os toques em vazio são contados',
      '10 acertos dentro do tempo limite concluem o nível (o tempo limite varia com a dificuldade); se o tempo acabar, você falha'
    ],
    ru: [
      'На кольце стоят 12 точек, цель 🛰️ каждые 1.1 секунды прыгает в другое место',
      'Попадание +1, промахи считаются',
      'Попади 10 раз до конца времени — пройдено (лимит зависит от сложности); время вышло — провал'
    ],
    ja: [
      'リング状の軌道に 12 のポイントが並び、目標の 🛰️ は 1.1 秒ごとに別の場所へ跳びます',
      '1回当てると +1、外したタップも数えます',
      '制限時間内に 10回当てればクリアです（制限時間は難易度によって変わります）。時間が尽きると失敗です'
    ],
    ko: [
      '원형 궤도에 12개의 지점이 늘어서 있고, 목표 🛰️는 1.1초마다 다른 곳으로 뛰어갑니다',
      '한 번 맞히면 +1이고, 빈 곳을 탭한 것도 집계됩니다',
      '제한 시간 안에 10번 맞히면 클리어입니다(제한 시간은 난이도에 따라 달라집니다); 시간이 다하면 실패입니다'
    ],
    ar: [
      'تنتظم ١٢ نقطة على مسار دائري، والهدف 🛰️ يقفز إلى موضع آخر كل ١٫١ ثانية',
      'كل إصابة +١، والضغطات الفارغة تُحتسب',
      'اصبته ١٠ مرات داخل الوقت المحدد لتجتاز (يتغير الوقت المحدد مع الصعوبة)؛ وإذا نفد الوقت فشلت'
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
    ],
    it: [
      'All\'inizio ricevi 4 numeri: usali tutti con ＋ − × ÷ per arrivare esattamente a 24',
      'Tocca un numero, poi un altro, poi un operatore: i due numeri si fondono in un unico risultato',
      'Ogni partita è verificata per esaustione, quindi una soluzione esiste sempre'
    ],
    pt: [
      'Você começa com 4 números e precisa usar todos eles com ＋ − × ÷ para chegar exatamente a 24',
      'Toque num número, depois em outro e por fim no operador: os dois se juntam num único resultado',
      'Cada partida já foi verificada por busca exaustiva, então sempre existe solução'
    ],
    ru: [
      'На старте дают 4 числа — используй их все с ＋ − × ÷ и получи ровно 24',
      'Нажми одно число, потом другое, потом оператор — два числа сольются в один результат',
      'Каждая задача проверена полным перебором — решение есть всегда'
    ],
    ja: [
      '最初に 4つの数が出ます。＋ − × ÷ を使って 4つすべてを使い、24 を作ります',
      '1つの数をタップし、別の数をタップしてから演算子をタップすると、2つの数が1つの結果にまとまります',
      'どの問題も全通りを検証済みなので、必ず解があります'
    ],
    ko: [
      '시작할 때 숫자 4개가 주어지며, ＋ − × ÷를 써서 네 숫자를 모두 활용해 24를 만듭니다',
      '숫자 하나를 탭하고, 또 다른 숫자를 탭한 뒤, 마지막으로 연산자를 탭하면 두 숫자가 하나의 결과로 합쳐집니다',
      '매 판은 전수 검증을 거쳤으므로 반드시 해가 있습니다'
    ],
    ar: [
      'تبدأ الجولة بأربعة أرقام، استخدمها كلها مع ＋ − × ÷ لتصل إلى ٢٤',
      'اضغط رقمًا، ثم رقمًا آخر، ثم العملية، فيندمج الرقمان في نتيجة واحدة',
      'كل لغز مُحقَّق منه بالاستقراء الكامل، فلا بد أن يكون له حل'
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
    ],
    it: [
      'Il tabellone è 11×11 / 15×15 / 20×20 secondo la difficoltà; giochi col nero e inizi tu: devi allineare cinque pezzi (in orizzontale, in verticale o in diagonale)',
      'Il computer usa un punteggio euristico: se può fare cinque vince subito, e se puoi farlo tu ti blocca',
      'Vince chi allinea cinque per primo'
    ],
    pt: [
      'O tabuleiro é 11×11 / 15×15 / 20×20 conforme a dificuldade; você joga com as pretas e começa, alinhando cinco peças em qualquer direção',
      'O computador pontua por heurística: se puder fechar cinco, ele fecha; se você puder, ele bloqueia',
      'Quem alinhar cinco primeiro vence'
    ],
    ru: [
      'Поле по сложности 11×11 / 15×15 / 20×20; ты играешь чёрными и ходишь первым — выстрой пять в ряд в любом направлении',
      'Компьютер оценивает позицию эвристически: если может собрать пятёрку — сразу побеждает, а твою пятёрку блокирует',
      'Кто первым соберёт пять — тот и победил'
    ],
    ja: [
      '盤面は難易度によって 11×11 / 15×15 / 20×20 です。あなたは黒で先に打ち、目標は5つのコマを一直線に並べることです（横・縦・斜めのどれでも可）',
      'コンピュータはヒューリスティックな評価を使います。5つ並べられるならすぐ勝ちに来て、あなたが5つ並べそうなら先に止めてきます',
      '先に5つ並べたほうが勝ちです'
    ],
    ko: [
      '보드는 난이도에 따라 11×11 / 15×15 / 20×20이며, 내가 흑을 잡고 먼저 둡니다. 목표는 다섯 개의 말을 한 줄로 잇는 것입니다(가로·세로·대각선 모두 포함)',
      '컴퓨터는 휴리스틱 평가를 사용합니다: 오목이 되면 곧바로 이기므로, 내가 오목을 만들려면 먼저 막아야 합니다',
      '먼저 다섯 개를 잇는 쪽이 이깁니다'
    ],
    ar: [
      'اللوح ١١×١١ / ١٥×١٥ / ٢٠×٢٠ حسب الصعوبة؛ تلعب الأسود وتتحرك أولًا، وهدفك أن تصفّ خمسًا على خط واحد (أفقيًا أو عموديًا أو قطريًا)',
      'الحاسوب يقيّم بالمواضع الاستكشافية: من يستطيع الخمسة يفوز فورًا، فسدّ أنت أولًا',
      'من يصفّ خمسًا أولًا يفوز'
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
    ],
    it: [
      'Si sposta un disco alla volta e un disco grande non può mai stare sopra uno piccolo',
      'L\'obiettivo è portare tutti i dischi dal piolo più a sinistra a quello più a destra',
      'Superi il livello quando il piolo di destra tiene tutti i dischi'
    ],
    pt: [
      'Mova um disco por vez, e um disco maior nunca pode ficar sobre um menor',
      'O objetivo é levar todos os discos do pino mais à esquerda para o pino mais à direita',
      'Quando o pino da direita tiver todos os discos, o nível está concluído'
    ],
    ru: [
      'За один ход можно переносить только одно кольцо, и большое нельзя ставить на маленькое',
      'Цель — перенести все кольца с левого стержня на правый',
      'Уровень пройден, когда на правом стержне стоят все кольца'
    ],
    ja: [
      '一度に動かせる皿は1枚だけで、大きい皿を小さい皿の上に置くことはできません',
      '目標はすべての皿をいちばん左の柱からいちばん右の柱へ移すことです',
      '右の柱の皿の数が全部と同じになればクリアです'
    ],
    ko: [
      '한 번에 원반 하나만 옮길 수 있고, 큰 원반을 작은 원반 위에 놓을 수 없습니다',
      '목표는 모든 원반을 가장 왼쪽 기둥에서 가장 오른쪽 기둥으로 옮기는 것입니다',
      '오른쪽 기둥의 원반 수가 전체 수와 같아지면 클리어입니다'
    ],
    ar: [
      'حرّك قرصًا واحدًا في المرة، ولا يجوز أن يجلس قرص كبير فوق قرص أصغر',
      'هدفك أن تنقل كل الأقراص من العمود الأيسر إلى العمود الأيمن',
      'تجتاز عندما يصير في العمود الأيمن عدد الأقراص كله'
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
    ],
    it: [
      '16 tessere in una griglia 4×4 (1~4 di due semi, due tessere per valore): tocca due tessere uguali per abbinarle',
      'Spariscono solo se un percorso le unisce con al massimo due curve, passando sopra spazi vuoti',
      'Svuota tutte le tessere per superare il livello; se dopo vari rimescolamenti resti bloccato, hai perso'
    ],
    pt: [
      '16 peças num tabuleiro 4×4 (1 a 4 de dois naipes, duas de cada); toque em duas peças iguais para formar par',
      'Elas só somem se houver um caminho entre as duas com no máximo duas curvas, passando apenas por espaços vazios',
      'Limpar todas as peças conclui o nível; se os remanejamentos não resolverem, você falha'
    ],
    ru: [
      '16 костяшек в сетке 4×4 (1–4 двух мастей, по две каждой); нажми две одинаковые, чтобы убрать пару',
      'Они уйдут, только если между ними есть путь не больше чем с двумя поворотами и только через пустые клетки',
      'Убери все костяшки — пройдено; если после нескольких перемешиваний ходов нет — провал'
    ],
    ja: [
      '4×4 で計 16枚の牌があります（萬と筒の 1~4 がそれぞれ2枚ずつ）。同じ牌を2枚タップして組みにします',
      '2枚の牌のあいだを、曲がる回数 2回以下で、空いたマスだけを通る道でつなげたときだけ消えます',
      'すべて消せばクリアです。何度並べ直しても解がなくなると失敗です'
    ],
    ko: [
      '4×4, 모두 16장의 패(萬/筒 각각 1~4가 각 2장씩)가 있고, 같은 패 두 장을 탭해 짝을 맞춥니다',
      '두 패 사이를 두 번 이하로 꺾고 빈칸만 지나는 경로로 이을 수 있어야 사라집니다',
      '모두 없애면 클리어입니다; 여러 번 섞어도 풀 수 없으면 실패입니다'
    ],
    ar: [
      '١٦ ورقة في شبكة ٤×٤ (لكل من اللونين أرقام ١~٤، ورقتان من كل رقم)؛ اضغط على ورقتين متطابقتين لتقرنهما',
      'لا تختفي الورقتان إلا إذا وصلهما مسار بانحناءين على الأكثر، ويمرّ على الفراغات فقط',
      'أزل كل الأوراق لتجتاز؛ وإذا تكرر الخلط ولم يبقَ حل فشلت'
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
    ],
    it: [
      'Al tuo turno scegli una delle tue buche e semini le sue pietre una a una nelle buche successive, saltando il deposito dell\'avversario',
      'Se l\'ultima pietra cade nel tuo deposito, giochi di nuovo',
      'Se cade in una tua buca vuota, catturi anche le pietre della buca dell\'avversario esattamente di fronte'
    ],
    pt: [
      'Na sua vez, escolha um dos seus poços e distribua as pedras uma a uma nos poços seguintes, pulando o depósito do adversário',
      'Se a última pedra cair no seu próprio depósito, você joga de novo',
      'Se ela cair num poço seu que estava vazio, você também recolhe as pedras do poço do adversário bem em frente'
    ],
    ru: [
      'В свой ход выбери одну из своих лунок и разложи её камни по одному в следующие лунки, минуя казну противника',
      'Если последний камень попал в твою казну — ходишь ещё раз',
      'Если последний камень попал в твою пустую лунку — забираешь и камни из лунки противника напротив'
    ],
    ja: [
      '自分の番では自分の穴を1つ選び、その中の石を1つずつ後ろの穴へ撒いていきます（相手のストアは飛ばします）',
      '最後の石が自分のストアに入ると、もう一度自分の番になります',
      '最後の石が自分の空の穴に入ると、その穴の正面にある相手の穴の石もまとめて取れます'
    ],
    ko: [
      '내 차례가 되면 내 쪽 구멍 하나를 골라, 그 안의 돌을 하나씩 뒤쪽 구멍에 뿌립니다(상대의 창고는 건너뜁니다)',
      '마지막 돌이 내 창고에 들어가면 한 번 더 둘 수 있습니다',
      '마지막 돌이 내 빈 구멍에 들어가면, 그 맞은편 구멍의 상대 돌까지 함께 가져옵니다'
    ],
    ar: [
      'في دورك اختر إحدى حفرك وابذر حجارتها واحدةً واحدة في الحفر التالية (مع تجنّب مخزن الخصم)',
      'إذا سقطت الحصاة الأخيرة في مخزنك فلك دور آخر',
      'وإذا سقطت في حفرة فارغة لك، جمعت أيضًا حجارة الحفرة المقابلة للخصم'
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
    ],
    it: [
      'Il numero di posizioni cambia con la difficoltà (4 in Normale), con 6 colori che possono ripetersi: a ogni round disponi una combinazione da indovinare',
      'Dopo l\'invio ricevi il feedback: ● colore e posizione giusti, ○ colore giusto ma posizione sbagliata',
      'Indovinalo entro 10 tentativi per superare il livello; se li finisci senza riuscirci, fallisci'
    ],
    pt: [
      'O número de posições varia com a dificuldade (4 no Normal), são 6 cores e elas podem repetir; a cada rodada você monta um palpite',
      'Depois de enviar vem o retorno: ● cor e posição certas, ○ cor certa mas posição errada',
      'Acertar dentro de 10 tentativas conclui o nível; se as 10 acabarem sem acerto, você falha'
    ],
    ru: [
      'Число позиций зависит от сложности (на обычной 4), 6 цветов, цвета могут повторяться; каждый раунд выкладывай один вариант догадки',
      'После отправки приходит ответ: ● цвет и место верны, ○ цвет верен, место нет',
      'Угадай за 10 попыток — пройдено; кончатся 10 попыток — провал'
    ],
    ja: [
      '位置の数は難易度によって変わります（ふつうは 4つ）。色は6種類で重複も可、ラウンドごとに予想の組み合わせを並べます',
      '提出するとフィードバックが出ます。● は位置も色も正解、○ は色だけ正解で位置が違います',
      '10回以内に当てればクリアです。10回を使い切っても当たらなければ失敗です'
    ],
    ko: [
      '자리 수는 난이도에 따라 달라지며(보통 4자리), 색은 6가지이고 중복될 수 있습니다; 매 라운드 추측 조합을 하나 놓습니다',
      '제출하면 피드백이 나옵니다: ●는 자리와 색이 모두 맞음, ○는 색은 맞지만 자리가 틀림',
      '10번 안에 맞히면 클리어입니다; 10번을 다 써도 못 맞히면 실패입니다'
    ],
    ar: [
      'يتغير عدد المواضع مع الصعوبة (٤ في العادي)، و٦ ألوان قابلة للتكرار؛ فضع في كل جولة تشكيلة تخمين',
      'بعد الإرسال يصلك التقييم: ● اللون والموضع صحيحان، ○ اللون صحيح والموضع خاطئ',
      'خمّنها في غضون ١٠ محاولات لتجتاز؛ وإذا نفدت العشر ولم تصب فشلت'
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
    ],
    it: [
      'Riempi ogni casella di una griglia 3×3 con 1~9; i numeri non possono ripetersi in una riga o in una colonna',
      'La somma di ogni riga e di ogni colonna deve dare il numero indizio scritto accanto',
      'Superi il livello soddisfacendo tutte e sei le linee (3 righe e 3 colonne); se passi 40 mosse senza risolverlo, fallisci'
    ],
    pt: [
      'Preencha um tabuleiro 3×3 com 1 a 9, sem repetir número em nenhuma linha nem coluna',
      'A soma dos números de cada linha e de cada coluna tem de dar a dica mostrada ao lado',
      'Cumprir as seis linhas (3 linhas e 3 colunas) conclui o nível; passar de 40 jogadas sem resolver e você falha'
    ],
    ru: [
      'В сетке 3×3 каждая клетка заполняется 1~9, цифры в строке и в столбце не повторяются',
      'Сумма в каждой строке и каждом столбце должна равняться подсказке рядом',
      'Все шесть линий (3 строки, 3 столбца) сойдутся — пройдено; больше 40 ходов без решения — провал'
    ],
    ja: [
      '3×3 の各マスに 1~9 を入れます。各行・各列で数字が重複してはいけません',
      '各行・各列の数字の合計が、となりに示されたヒントの数と一致しなければなりません',
      '6本のライン（3行 3列）をすべて満たせばクリアです。40手を超えても解けないと失敗です'
    ],
    ko: [
      '3×3의 각 칸에 1~9를 채우며, 각 행과 각 열의 숫자는 중복될 수 없습니다',
      '각 행과 각 열의 숫자 합은 옆에 주어진 힌트 수와 같아야 합니다',
      '여섯 줄(3행 3열)이 모두 만족되면 클리어입니다; 40수를 넘겨도 풀지 못하면 실패입니다'
    ],
    ar: [
      'املأ شبكة ٣×٣ بأرقام ١~٩، بلا تكرار داخل أي صف أو عمود',
      'مجموع أرقام كل صف وكل عمود يجب أن يساوي التلميح المكتوب بجانبه',
      'استوفِ الخطوط الستة كلها (٣ صفوف و٣ أعمدة) لتجتاز؛ وإذا تجاوزت ٤٠ خطوة دون حل فشلت'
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
    ],
    it: [
      'Ogni cellula guarda le sue 8 vicine: una cellula viva con 2~3 vicine vive sopravvive, una morta con esattamente 3 vicine vive nasce',
      'Tocca le caselle quando vuoi per intervenire a mano: aggiungi o togli una cellula',
      'Superi il livello sopravvivendo 60 generazioni senza estinguerti; se muoiono tutte prima, fallisci'
    ],
    pt: [
      'Cada célula olha as suas 8 casas vizinhas: uma célula viva com 2 a 3 vizinhas vivas continua viva, e uma célula morta com exatamente 3 vizinhas vivas nasce',
      'Toque nas casas a qualquer momento para interferir à mão, acrescentando ou tirando uma célula',
      'Aguentar 60 gerações sem se extinguir conclui o nível; se tudo morrer no meio, você falha'
    ],
    ru: [
      'Каждая клетка смотрит на 8 соседей: живая с 2~3 живыми соседями выживает, мёртвая с ровно 3 рождается',
      'Нажимай на клетки, чтобы вмешаться вручную — поставить или убрать клетку',
      'Продержись 60 поколений без вымирания — пройдено; если всё вымерло — провал'
    ],
    ja: [
      '各セルはまわりの 8マスを見ます。生きているセルは生きている隣が 2~3 個なら生き続け、死んでいるセルは生きている隣がちょうど 3個なら誕生します',
      'マスをタップすればいつでも手を加えられ、セルを1つ足したり消したりできます',
      '60世代を絶滅せずに乗り切ればクリアです。途中ですべて死ぬと失敗です'
    ],
    ko: [
      '각 세포는 주변 8칸을 봅니다: 살아 있는 세포는 살아 있는 이웃이 2~3개면 계속 살고, 죽은 세포는 살아 있는 이웃이 정확히 3개면 태어납니다',
      '칸을 탭해 언제든 직접 개입할 수 있으며, 세포를 하나 더하거나 뺄 수 있습니다',
      '60세대를 채우는 동안 멸종하지 않으면 클리어입니다; 도중에 모두 죽으면 실패입니다'
    ],
    ar: [
      'كل خلية تنظر إلى جيرانها الثمانية: الخلية الحيّة تبقى حيّة إن كان لجيرانها ٢~٣ خلايا حيّة، والخلية الميتة تُولد إن كان لجيرانها ٣ حية بالضبط',
      'اضغط الخلايا في أي وقت للتدخل يدويًا، فتضيف خلية أو تزيلها',
      'اصمد ٦٠ جيلًا دون انقراض لتجتاز؛ وإذا مات كل شيء فشلت'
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
    ],
    it: [
      'Nove punti in una griglia 3×3: il sistema fa lampeggiare un motivo, poi devi disegnare lo stesso',
      'Segui lo stesso ordine: un punto sbagliato chiude la partita',
      'Superi il livello azzeccandone 5 di fila, con il motivo che cresce da 3 punti fino a 7'
    ],
    pt: [
      'São nove pontos num tabuleiro 3×3: o jogo pisca um padrão e depois você desenha o mesmo padrão',
      'É preciso ligar na mesma ordem; um ponto errado encerra a partida',
      'Acertar 5 rodadas seguidas conclui o nível, com o padrão crescendo de 3 até 7 pontos'
    ],
    ru: [
      'В сетке 3×3 девять точек; игра мигает узором, потом ты рисуешь такой же',
      'Соединять надо в том же порядке — одна неверная точка обрывает попытку',
      'Пройди 5 раундов подряд — уровень пройден; узор растёт с 3 точек до 7'
    ],
    ja: [
      '3×3 の9つの点があり、まずシステムが図形を一瞬だけ示します。そのあとあなたが同じ図形を描きます',
      '同じ順番でつながなければなりません。1つでもまちがえると終了です',
      '5ラウンド連続で正しく描ければクリアです。図形は 3つの点から 7つの点まで少しずつ長くなります'
    ],
    ko: [
      '3×3, 모두 아홉 개의 점이 있고, 시스템이 먼저 패턴을 한 번 보여 준 뒤 같은 패턴을 그려야 합니다',
      '같은 순서로 이어야 하며, 하나라도 틀리면 끝입니다',
      '5레벨을 연속으로 맞히면 클리어이며, 패턴은 3개 점에서 시작해 7개 점까지 늘어납니다'
    ],
    ar: [
      'تسع نقاط في شبكة ٣×٣؛ يومض النظام بنمط أولًا، ثم ارسم أنت النمط نفسه',
      'اتبع الترتيب نفسه؛ ونقطة خاطئة واحدة تُنهي الجولة',
      'اجتز ٥ مراحل متتالية، وينمو النمط من ٣ نقاط إلى ٧ نقاط'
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
    ],
    it: [
      'Ogni domanda mostra un ingrandimento locale del frattale: il ＋ al centro esatto dello schermo è il punto da giudicare',
      'Decidi se quel punto appartiene all\'insieme di Mandelbrot (sì, se l\'iterazione non fugge)',
      'Giudica dalla trama attorno ai bordi: più sei vicino al confine, più è difficile'
    ],
    pt: [
      'A cada rodada aparece um recorte ampliado do fractal, e o ＋ bem no centro marca o ponto em questão',
      'Decida se esse ponto pertence ao conjunto de Mandelbrot (pertence se a iteração nunca escapa)',
      'Julgue pelo desenho das bordas: quanto mais perto da fronteira, mais difícil fica'
    ],
    ru: [
      'В каждом раунде показывают увеличенный фрагмент фрактала, а ＋ в самом центре — это точка, которую надо оценить',
      'Определи, принадлежит ли эта точка множеству Мандельброта (принадлежит, если итерация не уходит)',
      'Суди по узору у краёв — чем ближе к границе, тем труднее'
    ],
    ja: [
      '各問題では拡大したフラクタルの一部分が出ます。画面のまん中にある ＋ が、判定する点です',
      'その点がマンデルブロ集合に属するかどうかを判断します（反復が逃げなければ属します）',
      '図形の縁の模様から判断してください。境界に近いほど難しくなります'
    ],
    ko: [
      '각 문제마다 확대된 프랙털의 일부 그림이 주어지고, 화면 한가운데의 ＋가 판정할 점입니다',
      '그 점이 망델브로 집합에 속하는지 판단합니다(반복이 발산하지 않으면 속합니다)',
      '그림 가장자리의 무늬를 보고 판단합니다 — 경계에 가까울수록 어렵습니다'
    ],
    ar: [
      'تعرض كل جولة جزءًا مكبَّرًا من الكسورية، وعلامة ＋ في الوسط تمامًا هي النقطة المطلوب الحكم عليها',
      'احكم: هل تنتمي هذه النقطة إلى مجموعة ماندلبرو (تنتمي إن لم يهرب التكرار)',
      'احكم من نسيج الحدود حول المنطقة — وكلما اقتربت من الحد زادت الصعوبة'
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
    ],
    it: [
      'Tocca un frutto, poi uno dei suoi vicini in alto, in basso, a sinistra o a destra: i due si scambiano di posto',
      'Lo scambio vale solo se allinea 3 o più frutti dello stesso colore, altrimenti tornano indietro',
      'I frutti eliminati lasciano cadere quelli sopra e ne arrivano di nuovi: più lunga è la catena, più alto è il punteggio'
    ],
    pt: [
      'Toque num fruto e depois num vizinho acima, abaixo, à esquerda ou à direita: os dois trocam de lugar',
      'A troca só vale se alinhar 3 ou mais da mesma cor, que então somem; se não valer, eles voltam ao lugar',
      'Os frutos de cima caem e preenchem os espaços, e quanto mais combos em cadeia, maior a pontuação'
    ],
    ru: [
      'Нажми на фрукт, потом на соседний — сверху, снизу, слева или справа — они поменяются местами',
      'Обмен сработает и фрукты исчезнут, только если в линию встанут 3 и больше одного цвета, иначе они вернутся на место',
      'После исчезновения сверху падают новые фрукты, и чем длиннее серия, тем больше очков'
    ],
    ja: [
      '果物を1つタップし、その上下左右のどれかに隣り合う果物をタップすると、2つが入れ替わります',
      '入れ替えたあとで同じ色が3つ以上並んだときだけ成立して消え、そうでなければ元に戻ります',
      '消えたあとは上の果物が落ちてきて埋まり、一度に連続で消すほどスコアが高くなります'
    ],
    ko: [
      '과일 하나를 탭한 뒤 상하좌우로 인접한 과일 하나를 탭하면, 둘이 자리를 바꿉니다',
      '교환 후 같은 색 3개 이상이 이어져야 실제로 적용되어 사라지고, 그렇지 않으면 원래대로 돌아갑니다',
      '사라지면 위쪽 과일이 떨어져 새로 채워지고, 한 번에 연쇄가 길수록 점수가 더 높습니다'
    ],
    ar: [
      'اضغط على ثمرة، ثم على ثمرة مجاورة لها أعلى أو أسفل أو يمينًا أو يسارًا، فتتبادلان موضعيهما',
      'لا يُحتسب التبديل ويختفي إلا إذا صنع خطًا من ٣ ثمار أو أكثر من اللون نفسه، وإلا رجع كما كان',
      'الثمار المختفية تسقط من الأعلى لتملأ الفراغ، وكلما طالت السلسلة زادت النقاط'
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
    ],
    it: [
      '10 mine sono nascoste in un campo 9×9: tocca una casella per aprirla',
      'Il primo tocco è sempre sicuro e apre da solo un\'area vuota attorno',
      'Un numero indica quante delle sue 8 vicine sono mine: da lì deduci dove stanno le altre'
    ],
    pt: [
      '10 minas se escondem num campo 9×9: toque numa casa para abri-la',
      'O primeiro toque é sempre seguro e abre automaticamente uma área em volta',
      'O número indica quantas das 8 casas vizinhas têm mina; deduza onde estão as restantes'
    ],
    ru: [
      'На поле 9×9 спрятано 10 мин; нажимай на клетки, чтобы открыть их',
      'Первое нажатие всегда безопасно, и вокруг него сразу открывается пустая область',
      'Число показывает, сколько мин среди 8 соседних клеток, — по нему вычисляй, где остальные'
    ],
    ja: [
      '9×9 の地雷原に 10個の地雷が埋まっていて、マスをタップすると開きます',
      '最初のタップは必ず安全で、しかもまわりに空白の範囲が自動で開きます',
      '数字はそのマスのまわり 8マスに地雷がいくつあるかを表します。それを手がかりに残りの地雷の位置を推理します'
    ],
    ko: [
      '9×9의 지뢰밭에 지뢰 10개가 묻혀 있고, 칸을 탭해 엽니다',
      '첫 탭은 반드시 안전하며, 주변에 빈 공간이 자동으로 열립니다',
      '숫자는 그 주변 8칸에 지뢰가 몇 개 있는지를 뜻하므로, 그것으로 나머지 지뢰의 위치를 추론합니다'
    ],
    ar: [
      '١٠ ألغام مخبأة في حقل ٩×٩؛ اضغط خلية لتكشفها',
      'الضغطة الأولى آمنة دائمًا، وتفتح تلقائيًا مساحة فارغة حولها',
      'الرقم يعني عدد الألغام في الخلايا الثمانية المجاورة، فاستنتج منه مواضع الباقي'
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
    ],
    it: [
      'Tocca un pezzo per selezionarlo, poi tocca una buca vuota due passi più avanti sulla stessa linea',
      'Il pezzo salta sopra quello accanto e il pezzo scavalcato viene tolto',
      'La partita si chiude quando non resta nessun salto; finisci con 1 solo pezzo per superare il livello'
    ],
    pt: [
      'Toque num pino para selecioná-lo e depois numa casa vazia duas casas adiante na mesma linha',
      'O pino salta por cima do vizinho, e o pino saltado é retirado',
      'A partida termina quando não sobrar nenhum salto; terminar com exatamente 1 pino conclui o nível'
    ],
    ru: [
      'Нажми на фишку, чтобы выбрать её, потом на пустую лунку через одну по той же линии',
      'Фишка перепрыгивает соседнюю, а та, через которую прыгнули, убирается',
      'Игра завершается, когда прыгать больше нечем; осталась ровно 1 фишка — пройдено'
    ],
    ja: [
      'コマを1つタップして選び、同じ直線上で1マス飛んだ先の空きマスをタップします',
      '飛び越えると、飛び越されたコマが取り除かれます',
      '盤面に跳べる手がなくなったところで精算します。1つだけ残ればクリアです'
    ],
    ko: [
      '말 하나를 탭해 선택한 뒤, 같은 직선 위에서 한 칸 건너의 빈칸을 탭합니다',
      '건너뛰면 뛰어넘은 말은 없어집니다',
      '더 이상 뛸 수 있는 수가 없을 때 정산하며, 1개만 남으면 클리어입니다'
    ],
    ar: [
      'اضغط قطعة لتحديدها، ثم اضغط فراغًا على الخط نفسه يبعد خطوتين',
      'تقفز القطعة فوق جارتها، وتُرفع القطعة التي قفزت فوقها',
      'تنتهي الجولة حين لا يبقى قفز ممكن؛ واجتزها ببقاء قطعة واحدة فقط'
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
    ],
    it: [
      'Si gioca sulle intersezioni 9×9 (non nelle caselle); prendi il nero e inizi tu, l\'AI gioca il bianco',
      'Le libertà sono i punti vuoti adiacenti a un pezzo; un gruppo senza libertà viene catturato',
      'Il conteggio segue le regole cinesi: vince chi controlla più territorio'
    ],
    pt: [
      'Jogue nas interseções do tabuleiro 9×9 (não dentro das casas): você joga com as pretas e começa, a IA com as brancas',
      'Liberdades são os pontos vazios ao redor de uma pedra; um grupo sem liberdades é capturado',
      'A contagem segue as regras chinesas: quem ocupa mais território vence'
    ],
    ru: [
      'Ставь камни на пересечения 9×9 (не в клетки); ты играешь чёрными и ходишь первым, ИИ — белыми',
      'Дыхания — это пустые точки рядом с камнем; группа без дыханий снимается с поля',
      'Очки считаются по китайским правилам — побеждает тот, у кого больше территории'
    ],
    ja: [
      '9×9 の交点に打ちます（マスの中ではありません）。あなたは黒で先に打ち、AI は白を持ちます',
      '呼吸点とは上下左右に隣り合う空点のことです。呼吸点のなくなった石の一塊は取られます',
      '中国ルールで地を数え、占有した地が多いほうが勝ちです'
    ],
    ko: [
      '9×9의 교차점에 둡니다(칸 안이 아닙니다). 내가 흑을 잡고 먼저 두며, AI는 백을 잡습니다',
      '활로는 상하좌우로 인접한 빈 점입니다; 활로가 없는 돌 덩어리는 잡혀서 들어납니다',
      '중국식 룰로 집을 세어, 집이 더 많은 쪽이 이깁니다'
    ],
    ar: [
      'ضع حجرك على تقاطعات لوح ٩×٩ (لا داخل المربعات)؛ تلعب الأسود أولًا وللذكاء الاصطناعي الأبيض',
      'الأنفاس هي النقاط الفارغة المجاورة للحجر؛ والمجموعة التي تنفد أنفاسها تُرفع',
      'الحساب على القواعد الصينية، ومن يملك أرضًا أكثر يفوز'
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
    ],
    it: [
      '← → spostano di lato, ↻ ruota, ⤓ fa cadere subito; il pezzo si blocca quando atterra',
      'Una riga piena sparisce: svuota 10 righe per superare il livello',
      'Più il livello è alto, più i pezzi cadono in fretta; se la pila arriva in cima fallisci'
    ],
    pt: [
      '← → movem para os lados, ↻ gira, ⤓ desce rápido; a peça se fixa ao encostar',
      'Uma linha completamente preenchida some; limpar 10 linhas conclui o nível',
      'Quanto mais alto o nível, mais rápido a peça cai; se a pilha chegar ao topo, você falha'
    ],
    ru: [
      '← → двигают в бок, ↻ поворачивает, ⤓ сбрасывает вниз; коснувшись низа, фигура закрепляется',
      'Полностью заполненный ряд исчезает; убери 10 рядов — уровень пройден',
      'Чем выше уровень, тем быстрее падают фигуры; если башня дойдёт до верха — провал'
    ],
    ja: [
      '← → で左右に移動、↻ で回転、⤓ で高速落下します。ブロックは底まで落ちると固定されます',
      '1行がすべて埋まると消えます。10行消せばクリアです',
      'レベルが上がるほど速く落ちてきます。ブロックが上まで積み上がると失敗です'
    ],
    ko: [
      '← →는 좌우 이동, ↻는 회전, ⤓는 즉시 낙하입니다; 블록은 바닥에 닿으면 고정됩니다',
      '한 줄이 꽉 차면 사라지며, 10줄을 지우면 클리어입니다',
      '레벨이 높을수록 빨리 떨어집니다; 블록이 위까지 쌓이면 실패입니다'
    ],
    ar: [
      '← → للتحرك يمينًا ويسارًا، و↻ للتدوير، و⤓ للهبوط السريع؛ وتثبت القطعة عندما تبلغ القاع',
      'الصف المكتمل يختفي، وامسح ١٠ صفوف لتجتاز',
      'كلما ارتفع المستوى زادت سرعة السقوط؛ وإذا بلغ الرصيف أعلى اللوح فشلت'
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
    ],
    it: [
      'Il serpente avanza di una casella ogni 200ms: scorri sul tabellone o tocca le frecce per girare',
      'Mangiando il cibo il corpo si allunga di una casella',
      'Mangia il numero di cibi richiesto per superare il livello; sbattere contro il muro o mordersi la coda chiude la partita'
    ],
    pt: [
      'A cobra anda uma casa a cada 200ms: deslize no tabuleiro ou toque numa seta para virar',
      'Comer uma fruta faz o corpo crescer uma casa',
      'Comer a quantidade exigida de frutas conclui o nível; bater na parede ou no próprio corpo encerra a partida'
    ],
    ru: [
      'Змейка сама двигается на одну клетку каждые 200 мс; свайпни по полю или нажми стрелку, чтобы повернуть',
      'Съешь еду — станешь на одно звено длиннее',
      'Съешь нужное число еды — пройдено; врезался в стену или в себя — конец'
    ],
    ja: [
      '蛇は 200ms ごとに1マス自動で進みます。盤面をスワイプするか方向キーをタップして向きを変えます',
      'エサを食べると体が1マス長くなります',
      '目標の数のエサを食べればクリアです。壁にぶつかるか自分をかむと終了です'
    ],
    ko: [
      '뱀은 200ms마다 한 칸씩 자동으로 나아가며, 보드를 밀거나 방향 키를 탭해 방향을 바꿉니다',
      '먹이를 먹으면 몸이 한 칸 길어집니다',
      '목표 개수만큼 먹이를 먹으면 클리어입니다; 벽에 부딪히거나 자기 몸을 물면 끝입니다'
    ],
    ar: [
      'تتحرك الحية خليةً واحدة كل ٢٠٠ مللي ثانية؛ اسحب اللوح أو اضغط سهم الاتجاه لتغيير اتجاهها',
      'أكل الطعام يطيل جسمها قطعة واحدة',
      'كُل العدد المستهدف من الأطعمة لتجتاز؛ والاصطدام بالحائط أو بجسمك يُنهي الجولة'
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
    ],
    it: [
      'Trascina su e giù sul campo per muovere la racchetta di sinistra',
      'La racchetta di destra è controllata dal computer e segue la palla',
      'Superi il livello arrivando tu per primo a 5 punti; se il computer arriva prima a 5, fallisci'
    ],
    pt: [
      'Arraste para cima e para baixo na quadra para mover a raquete da esquerda',
      'A raquete da direita é controlada pelo computador e acompanha a bola',
      'Chegar a 5 pontos primeiro conclui o nível; se o computador chegar a 5 antes, você falha'
    ],
    ru: [
      'Води пальцем вверх-вниз по площадке, двигая левую ракетку',
      'Правой ракеткой управляет компьютер, она идёт за мячом',
      'Набери 5 очков первым — пройдено; если компьютер дойдёт до 5 раньше — провал'
    ],
    ja: [
      'コートの上で指を上下にドラッグして、左のラケットを動かします',
      '右のラケットはコンピュータが操作し、ボールについてきます',
      '先に スコア 5 を取ればクリアです。コンピュータに先に 5 を取られると失敗です'
    ],
    ko: [
      '손가락을 코트 위에서 위아래로 드래그해 왼쪽 라켓을 움직입니다',
      '오른쪽 라켓은 컴퓨터가 조종하며, 공을 따라 움직입니다',
      '내가 먼저 5점을 얻으면 클리어입니다; 컴퓨터가 먼저 5점을 얻으면 실패입니다'
    ],
    ar: [
      'اسحب إصبعك أعلى وأسفل في الملعب لتحريك مضربك الأيسر',
      'المضرب الأيمن يتحكم به الحاسوب ويتتبع الكرة',
      'اجمع ٥ نقاط أولًا لتجتاز؛ وإذا سبقك الحاسوب إلى ٥ فشلت'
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
    ],
    it: [
      'Giochi con ✕ e inizi tu, il computer ha ○: tocca una casella vuota',
      'Il computer risponde con l\'algoritmo minimax, quindi non sbaglia mai',
      'Allinea tre per primo per superare il livello; se vince il computer o si pareggia, la partita è persa'
    ],
    pt: [
      'Você joga com ✕ e começa, o computador com ○; toque numa casa vazia',
      'O computador responde com minimax, então nunca erra',
      'Alinhar três primeiro conclui o nível; vitória do computador ou empate contam como derrota nesta partida'
    ],
    ru: [
      'Ты играешь ✕ и ходишь первым, компьютер — ○; нажимай на пустую клетку',
      'Компьютер отвечает минимаксом — он не ошибается',
      'Собери три в ряд первым — пройдено; победа компьютера или ничья — раунд не засчитан'
    ],
    ja: [
      'あなたは ✕ で先に打ち、コンピュータは ○ です。空いたマスをタップして打ちます',
      'コンピュータはミニマックス法（minimax）で応じてくるので、ミスをしません',
      '先に3つ並べればクリアです。コンピュータが3つ並べても引き分けでも、この勝負は勝ちになりません'
    ],
    ko: [
      '내가 ✕를 잡고 먼저 두며, 컴퓨터는 ○를 잡습니다. 빈칸을 탭해 둡니다',
      '컴퓨터는 미니맥스(minimax) 알고리즘으로 대응합니다 — 실수를 하지 않습니다',
      '내가 먼저 세 개를 이으면 클리어입니다; 컴퓨터가 이으거나 무승부면 이번 판은 이기지 못한 것입니다'
    ],
    ar: [
      'تلعب ✕ وتتحرك أولًا، والحاسوب يلعب ○؛ اضغط خانة فارغة',
      'الحاسوب يرد بخوارزمية minimax، فهو لا يخطئ أبدًا',
      'صفّ ثلاثة أولًا لتجتاز؛ وفوزه أو التعادل يعني أنك لم تفز في هذه الجولة'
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
    ],
    it: [
      'Le tessere da 1~15 stanno in una griglia 4×4 con l\'angolo in basso a destra vuoto',
      'Tocca una tessera accanto allo spazio vuoto per farla scivolare dentro',
      'Rimetti 1~15 in ordine con lo spazio ancora nell\'angolo per superare il livello'
    ],
    pt: [
      'Um tabuleiro 4×4 com as peças de 1 a 15 e o canto inferior direito vazio',
      'Toque numa peça ao lado do espaço para deslizá-la para a casa vazia',
      'Colocar de 1 a 15 em ordem, com o espaço ainda no canto, conclui o nível'
    ],
    ru: [
      'В сетке 4×4 стоят числа 1~15, правый нижний угол пустой',
      'Нажми на плитку рядом с пустой клеткой — она сдвинется туда',
      'Расставь 1~15 по порядку и оставь пустым правый нижний угол — пройдено'
    ],
    ja: [
      '4×4 のマスに 1~15 が入っていて、右下だけが空いています',
      '空きマスのとなりをタップすると、そのタイルが空きマスへ滑り込みます',
      '1~15 を順番どおりに戻し、右下が空のままならクリアです'
    ],
    ko: [
      '4×4의 칸에 1~15가 들어 있고, 오른쪽 아래가 비어 있습니다',
      '빈칸 옆의 조각을 탭하면 그 조각이 빈칸으로 밀려 들어갑니다',
      '1~15를 순서대로 제자리에 놓고 오른쪽 아래가 비어 있으면 클리어입니다'
    ],
    ar: [
      'خمس عشرة قطعة مرقّمة ١~١٥ في شبكة ٤×٤، والزاوية اليمنى السفلية فارغة',
      'اضغط قطعة مجاورة للفراغ لتنزلق إليه',
      'أعِد ١~١٥ إلى ترتيبها والفراغ لا يزال في الزاوية لتجتاز'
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
    ],
    it: [
      'Le casse si spingono soltanto, non si tirano: avvicinati a una e facci un passo contro per spingerla di una casella',
      'L\'obiettivo è portare tutte le casse sui punti segnati',
      'Metti tutte le casse al loro posto e la tappa è finita; puoi passare a quella successiva'
    ],
    pt: [
      'As caixas só podem ser empurradas, nunca puxadas: chegue ao lado de uma e ande na direção dela para empurrar uma casa',
      'O objetivo é levar todas as caixas até as casas marcadas',
      'Com todas as caixas no lugar, a fase está concluída e a próxima começa'
    ],
    ru: [
      'Ящики можно только толкать, тянуть нельзя; подойди к ящику и шагни в его сторону, чтобы сдвинуть его на клетку',
      'Цель — закатить все ящики на отмеченные точки',
      'Все ящики на местах — уровень пройден, можно брать следующий'
    ],
    ja: [
      '箱は押すことしかできず、引くことはできません。箱のとなりに立ってその方向へ進むと1マス押せます',
      '目標はすべての箱を印のついた場所まで押していくことです',
      '1つのレベルですべての箱を所定の位置に置けばクリアで、そのまま次のレベルへ進めます'
    ],
    ko: [
      '상자는 밀 수만 있고 당길 수는 없습니다; 상자 옆으로 가서 상자 방향으로 걸으면 한 칸 밀립니다',
      '목표는 모든 상자를 표시된 지점으로 미는 것입니다',
      '한 레벨에서 상자가 모두 제자리에 가면 통과이며, 이어서 다음 레벨로 넘어갈 수 있습니다'
    ],
    ar: [
      'الصناديق تُدفع ولا تُسحب؛ فاقترب من الصندوق وسِر في اتجاهه لتدفعه خطوة واحدة',
      'هدفك أن تدفع كل الصناديق إلى النقاط المعلَّمة',
      'إذا استقرت كل الصناديق في مواضعها انتهت المرحلة، وتنتقل إلى التالية'
    ]},
  'ludo': {
    zh: [
      '掷出 6 才能起飞；掷 6 可再掷一次',
      '落到对手飞机格（安全格除外）会把对手撞回机场',
      '走满 51 格后进入归航道，必须精确点数进终点',
      '4 架全部到家即完成，先完成者胜'
    ],
    en: [
      'Roll a 6 to launch a plane; a 6 also grants another roll',
      'Landing on an opponent (except on a safe cell) sends it back to base',
      'After 51 steps you enter your home lane; the final step must be exact',
      'Finish all 4 planes to win the race'
    ],
    fr: [
      'Un 6 pour décoller ; un 6 offre un lancer supplémentaire',
      'Atterrir sur une pièce adverse (hors case sûre) la renvoie au hangar',
      'Après 51 cases vous entrez dans votre couloir : le dernier pas doit être exact',
      'Ramenez vos 4 avions pour gagner'
    ],
    de: [
      'Eine 6 startet ein Flugzeug; eine 6 gibt einen weiteren Wurf',
      'Auf einem Gegner landen (außer auf Sicherheitsfeldern) schickt ihn zurück',
      'Nach 51 Feldern geht es in die Heimbahn; der letzte Schritt muss exakt sein',
      'Alle 4 Flugzeuge zu Hause gewinnen'
    ],
    es: [
      'Con un 6 despegas; un 6 da otro lanzamiento',
      'Aterrizar sobre una ficha rival (salvo casilla segura) la devuelve al hangar',
      'Tras 51 casillas entras en tu pasillo: el último paso debe ser exacto',
      'Lleva tus 4 aviones a casa para ganar'
    ],
    it: [
      'Con un 6 decolli; un 6 dà un altro tiro',
      'Atterrare su un avversario (tranne su caselle sicure) lo rimanda in hangar',
      'Dopo 51 caselle entri nel tuo corridoio: l’ultimo passo deve essere esatto',
      'Porta tutti e 4 gli aerei a casa per vincere'
    ],
    pt: [
      'Tire 6 para decolar; um 6 dá outro lançamento',
      'Aterrissar sobre uma peça rival (exceto casa segura) manda-a de volta ao hangar',
      'Após 51 casas você entra no seu corredor: o último passo deve ser exato',
      'Leve os 4 aviões para casa para vencer'
    ],
    ru: [
      'Выпало 6 — самолёт взлетает; 6 даёт дополнительный бросок',
      'Приземление на фишку соперника (кроме безопасных клеток) отправляет её на базу',
      'После 51 клетки вход в свою дорожку; последний шаг должен быть точным',
      'Приведите все 4 самолёта домой — и победа'
    ],
    ja: [
      '6 を出すと出発、6 ならもう一度振れる',
      '安全マス以外で相手のコマに止まると相手は基地へ戻る',
      '51 マス進むと自分の帰還路へ。最後はちょうどの数で上がる',
      '4 機すべてを家に戻せば勝ち'
    ],
    ko: [
      '6이 나와야 출발, 6이면 한 번 더 굴린다',
      '안전 칸이 아니면 상대 말 위에 멈출 때 상대를 기지로 보낸다',
      '51칸을 지나면 자기 귀환로로 들어가고 마지막은 정확한 수여야 한다',
      '비행기 4대를 모두 집으로 보내면 승리'
    ],
    ar: [
      'ارمِ ٦ لتقلع؛ والـ٦ تمنحك رمية أخرى',
      'الهبوط على قطعة خصم (ما عدا الخلايا الآمنة) يعيدها إلى القاعدة',
      'بعد ٥١ خطوة تدخل ممرك، والخطوة الأخيرة يجب أن تكون دقيقة',
      'أعد الطائرات الأربع إلى البيت لتفوز'
    ]
  },
  'xiangqi': {
    zh: [
      '你执红先行，点自己的棋子，再点蓝点落子',
      '马走日、象走田、炮隔子吃；兵过河可横走',
      '将/帅不能与对方将帅在同一列无子相对（飞将）',
      '被将军必须应将；将死或困毙即负'
    ],
    en: [
      'You play red and move first: tap a piece, then a blue dot',
      'Horse jumps, elephant flies 2 diagonally, cannon captures over one screen; pawns may sidestep after the river',
      'The two generals may never face each other on an open file',
      'You must answer a check; checkmate or stalemate loses'
    ],
    fr: [
      'Vous jouez rouge : touchez une pièce, puis un point bleu',
      'Le cheval saute, l’éléphant se déplace de 2 en diagonale, le canon capture par-dessus un pion ; les soldats peuvent aller de côté après la rivière',
      'Les deux généraux ne peuvent jamais se faire face sur une colonne vide',
      'Il faut répondre à un échec ; mat ou pat = défaite'
    ],
    de: [
      'Du spielst Rot: Figur antippen, dann blauen Punkt',
      'Pferd springt, Elefant zieht 2 diagonal, Kanone schlägt über eine Figur; Soldaten dürfen nach dem Fluss seitwärts',
      'Die beiden Generäle dürfen nie frei auf einer Linie stehen',
      'Auf Schach muss geantwortet werden; Matt oder Patt verliert'
    ],
    es: [
      'Juegas rojo: toca una pieza y luego un punto azul',
      'El caballo salta, el elefante mueve 2 en diagonal, el cañón captura saltando una pieza; los peones pueden ir de lado tras el río',
      'Los dos generales nunca pueden mirarse en una columna despejada',
      'Hay que responder al jaque; mate o ahogado pierde'
    ],
    it: [
      'Giochi rosso: tocca un pezzo, poi un punto blu',
      'Il cavallo salta, l’elefante muove 2 in diagonale, il cannone cattura oltre un pezzo; i pedoni dopo il fiume possono andare di lato',
      'I due generali non possono mai guardarsi su una colonna libera',
      'Bisogna rispondere allo scacco; matto o stallo perdono'
    ],
    pt: [
      'Você joga de vermelho: toque numa peça e depois num ponto azul',
      'O cavalo salta, o elefante anda 2 na diagonal, o canhão captura por cima de uma peça; peões podem andar de lado após o rio',
      'Os dois generais nunca podem ficar frente a frente na mesma coluna vazia',
      'É preciso responder ao xeque; mate ou afogamento perde'
    ],
    ru: [
      'Вы играете красными: коснитесь фигуры, затем синей точки',
      'Конь прыгает, слон идёт на 2 по диагонали, пушка бьёт через фигуру; пешки после реки могут ходить вбок',
      'Генералы не могут стоять друг напротив друга на пустой линии',
      'От шаха нужно защищаться; мат или пат — поражение'
    ],
    ja: [
      'あなたは赤番：駒をタップして青い点へ',
      '馬は跳び、象は斜め2マス、砲は駒を1つ越えて取る。兵は河を渡ると横にも動ける',
      '双方の将は同じ列で向かい合えない（飛将）',
      '王手は必ず受ける。詰み・行き詰まりは負け'
    ],
    ko: [
      '당신은 홍색: 기물을 누르고 파란 점으로',
      '마는 뛰고, 상은 대각 2칸, 포는 하나를 넘어 잡는다. 졸은 강을 건너면 옆으로도',
      '두 장은 같은 열에서 마주 볼 수 없다',
      '장군은 반드시 막아야 하며, 외통수/교착은 패배'
    ],
    ar: [
      'تلعب بالأحمر: المس قطعة ثم نقطة زرقاء',
      'الحصان يقفز، الفيل يتحرك قطريًا مربعين، المدفع يأكل فوق قطعة، والجندي يعبر النهر ثم يتحرك جانبيًا',
      'لا يمكن للجنرالين أن يتقابلا على عمود خالٍ',
      'يجب رد الكش؛ الكش مات أو الجمود خسارة'
    ]
  },
  'junqi': {
    zh: [
      '明棋版：双方棋子面朝上，你执红先行',
      '大吃小、同级同归于尽；炸弹与任何子同归于尽',
      '地雷不能动，只有工兵能挖；其他子碰地雷同归于尽',
      '铁路可直线滑行（工兵能拐弯）；行营内的子不能被攻击；吃掉军旗即胜'
    ],
    en: [
      'Open variant: all pieces face up, you play red',
      'Higher rank wins; equal ranks both die; bombs kill both',
      'Mines cannot move and only engineers clear them; others die trying',
      'Railways allow sliding (engineers may turn); camps are safe; capture the flag to win'
    ],
    fr: [
      'Variante ouverte : pièces visibles, vous jouez rouge',
      'Le plus gradé gagne ; égalité = les deux meurent ; bombe = les deux',
      'Les mines ne bougent pas, seul le génie les enlève',
      'Les voies ferrées permettent de glisser (le génie tourne) ; les camps protègent ; prenez le drapeau'
    ],
    de: [
      'Offene Variante: alle Figuren sichtbar, du spielst Rot',
      'Höherer Rang gewinnt; Gleichstand tötet beide; Bombe tötet beide',
      'Minen bewegen sich nicht, nur Pioniere räumen sie',
      'Eisenbahnen erlauben Gleiten (Pioniere dürfen abbiegen); Lager schützen; erobere die Flagge'
    ],
    es: [
      'Variante abierta: piezas boca arriba, juegas rojo',
      'Gana el de mayor rango; empate mueren ambos; bomba mata a ambos',
      'Las minas no se mueven, solo los ingenieros las retiran',
      'Los ferrocarriles permiten deslizarse (los ingenieros giran); los campamentos protegen; captura la bandera'
    ],
    it: [
      'Variante aperta: pezzi scoperti, giochi rosso',
      'Vince il grado più alto; pari grado muoiono entrambi; la bomba uccide entrambi',
      'Le mine non si muovono, solo il genio le rimuove',
      'Le ferrovie permettono di scorrere (il genio può girare); i campi proteggono; cattura la bandiera'
    ],
    pt: [
      'Variante aberta: peças à vista, você joga de vermelho',
      'Vence o de maior posto; iguais morrem ambos; bomba mata os dois',
      'Minas não se movem, só engenheiros as removem',
      'Ferrovias permitem deslizar (engenheiros viram); acampamentos protegem; capture a bandeira'
    ],
    ru: [
      'Открытый вариант: фигуры открыты, вы играете красными',
      'Старший по званию побеждает; равные погибают оба; бомба убивает обоих',
      'Мины не двигаются, обезвредить может только сапёр',
      'По железной дороге можно скользить (сапёр поворачивает); лагеря защищают; захватите флаг'
    ],
    ja: [
      'オープン版：駒はすべて表向き、あなたは赤番',
      '階級が上なら勝ち、同階級は相打ち、爆弾は相打ち',
      '地雷は動けず、工兵だけが処理できる',
      '鉄道は直線移動（工兵は曲がれる）、行営は安全、軍旗を取れば勝ち'
    ],
    ko: [
      '오픈 변형: 모든 말이 앞면, 당신은 홍색',
      '계급이 높으면 승리, 같은 계급은 동반 사망, 폭탄은 동반 사망',
      '지뢰는 움직이지 못하고 공병만 제거 가능',
      '철도는 직선 이동(공병은 회전 가능), 행영은 안전, 군기를 잡으면 승리'
    ],
    ar: [
      'نسخة مفتوحة: كل القطع مكشوفة، تلعب بالأحمر',
      'الأعلى رتبة يفوز؛ المتساويان يموتان؛ القنبلة تقتل الاثنين',
      'الألغام لا تتحرك، والمهندس فقط يزيلها',
      'السكك تسمح بالانزلاق (المهندس يستدير)؛ المعسكرات آمنة؛ خذ العلم لتفوز'
    ]
  },
  'draughts': {
    zh: [
      '你执白先行：点自己的棋子，再点蓝点',
      '兵斜走一格向前；吃子可以向前或向后跳',
      '有吃子必须吃，且必须选吃子最多的走法',
      '兵到底线升王，王可沿斜线任意距离走/吃；吃光或困死对方即胜'
    ],
    en: [
      'You play white: tap a piece, then a blue dot',
      'Men move one step diagonally forward; captures jump forward or backward',
      'Captures are forced, and you must choose the sequence taking the most pieces',
      'Men crown on the last rank; kings fly along diagonals; win by capturing or blocking all'
    ],
    fr: [
      'Vous jouez blanc : touchez un pion puis un point bleu',
      'Les pions avancent d’une case en diagonale ; les prises sautent avant ou arrière',
      'La prise est obligatoire et doit être la plus longue',
      'Les pions couronnent ; les dames vont à volonté sur les diagonales'
    ],
    de: [
      'Du spielst Weiß: Stein antippen, dann blauen Punkt',
      'Steine ziehen einen Schritt diagonal; Schlagen springt vorwärts oder rückwärts',
      'Schlagen ist Pflicht und muss die meisten Steine nehmen',
      'Auf der letzten Reihe wird zur Dame; Damen ziehen beliebig diagonal'
    ],
    es: [
      'Juegas blancas: toca una pieza y luego un punto azul',
      'Las damas simples avanzan una diagonal; capturan saltando adelante o atrás',
      'La captura es obligatoria y debe ser la más larga',
      'Coronan en la última fila; las reinas vuelan por diagonales'
    ],
    it: [
      'Giochi bianco: tocca un pezzo, poi un punto blu',
      'Le pedine avanzano di una diagonale; catturano saltando avanti o indietro',
      'La cattura è obbligatoria e deve essere la più lunga',
      'Le pedine coronano; le dame volano sulle diagonali'
    ],
    pt: [
      'Você joga de brancas: toque numa peça e depois num ponto azul',
      'As pedras andam uma diagonal; capturam saltando à frente ou atrás',
      'A captura é obrigatória e deve ser a mais longa',
      'Pedras coroam na última fila; damas voam nas diagonais'
    ],
    ru: [
      'Вы играете белыми: коснитесь шашки, затем синей точки',
      'Простые шашки идут на одну диагональ; бьют вперёд и назад',
      'Бить обязательно, и выбирать надо самый длинный бой',
      'На последней линии шашка становится дамкой; дамки ходят по диагонали'
    ],
    ja: [
      'あなたは白番：駒をタップして青い点へ',
      'ポーンは斜め前へ1マス、取りは前後どちらにも跳べる',
      '取れるときは必ず取り、最も多く取る手を選ぶ',
      '最終段でキングに昇格、キングは斜めに自由に動ける'
    ],
    ko: [
      '당신은 백색: 말을 누르고 파란 점으로',
      '폰은 대각선 앞으로 한 칸, 잡기는 앞뒤 모두 가능',
      '잡을 수 있으면 반드시 잡고, 가장 많이 잡는 수를 선택',
      '마지막 줄에서 킹으로 승급, 킹은 대각선 자유 이동'
    ],
    ar: [
      'تلعب بالأبيض: المس قطعة ثم نقطة زرقاء',
      'الجنود تتحرك قطرية خطوة، والأكل يقفز أمامًا وخلفًا',
      'الأكل إلزامي ويجب اختيار أطول سلسلة',
      'الترقية إلى ملكة في الصف الأخير، والملكة تتحرك قطريًا بحرية'
    ]
  },
  'jungle': {
    zh: [
      '你执红先行：点自己的兽，再点蓝点',
      '大吃小、同级互吃；鼠能吃象，象不能吃鼠',
      '只有鼠能下水；鼠在水里不能吃岸上的子',
      '狮/虎可跳过河（河里有鼠则不能跳）；进对方兽穴即胜'
    ],
    en: [
      'You play red: tap a beast, then a blue dot',
      'Higher rank captures lower; rat beats elephant but not vice versa',
      'Only the rat may enter water; a rat in water cannot capture on land',
      'Lion/tiger may jump the river (blocked by a rat); reach the enemy den to win'
    ],
    fr: [
      'Vous jouez rouge : touchez une bête puis un point bleu',
      'Le plus fort mange le plus faible ; le rat bat l’éléphant, pas l’inverse',
      'Seul le rat entre dans l’eau ; dans l’eau il ne capture pas sur terre',
      'Lion/tigre sautent la rivière (bloqués par un rat) ; atteignez le repaire adverse'
    ],
    de: [
      'Du spielst Rot: Tier antippen, dann blauen Punkt',
      'Stärker schlägt schwächer; Maus schlägt Elefant, nicht umgekehrt',
      'Nur die Maus darf ins Wasser; dort schlägt sie nichts an Land',
      'Löwe/Tiger springen über den Fluss (Maus blockiert); erreiche die feindliche Höhle'
    ],
    es: [
      'Juegas rojo: toca una bestia y luego un punto azul',
      'El más fuerte come al más débil; la rata vence al elefante, no al revés',
      'Solo la rata entra al agua; allí no captura en tierra',
      'León/tigre saltan el río (la rata bloquea); llega a la guarida rival'
    ],
    it: [
      'Giochi rosso: tocca una bestia, poi un punto blu',
      'Il più forte mangia il più debole; il topo batte l’elefante, non viceversa',
      'Solo il topo entra in acqua; lì non cattura a terra',
      'Leone/tigre saltano il fiume (il topo blocca); raggiungi la tana nemica'
    ],
    pt: [
      'Você joga de vermelho: toque numa fera e depois num ponto azul',
      'O mais forte come o mais fraco; o rato vence o elefante, não o contrário',
      'Só o rato entra na água; lá não captura em terra',
      'Leão/tigre saltam o rio (o rato bloqueia); chegue ao covil inimigo'
    ],
    ru: [
      'Вы играете красными: коснитесь зверя, затем синей точки',
      'Сильный бьёт слабого; крыса бьёт слона, но не наоборот',
      'В воду входит только крыса; в воде она не бьёт на суше',
      'Лев/тигр перепрыгивают реку (крыса мешает); дойдите до логова врага'
    ],
    ja: [
      'あなたは赤番：獣をタップして青い点へ',
      '強い方が弱い方を取る。ネズミは象を取れるが、象はネズミを取れない',
      '水に入れるのはネズミだけ。水中から陸の駒は取れない',
      'ライオン/トラは川を跳べる（ネズミがいると不可）。相手の巣穴に入れば勝ち'
    ],
    ko: [
      '당신은 홍색: 짐승을 누르고 파란 점으로',
      '강한 쪽이 약한 쪽을 잡는다. 쥐는 코끼리를 잡지만 반대는 안 된다',
      '물에 들어갈 수 있는 것은 쥐뿐. 물속에서는 땅의 말을 잡지 못한다',
      '사자/호랑이는 강을 뛰어넘는다(쥐가 있으면 불가). 상대 굴에 들어가면 승리'
    ],
    ar: [
      'تلعب بالأحمر: المس وحشًا ثم نقطة زرقاء',
      'الأقوى يأكل الأضعف؛ الفأر يهزم الفيل وليس العكس',
      'الفأر فقط يدخل الماء، وفي الماء لا يأكل على البر',
      'الأسد/النمر يقفزان النهر (الفأر يمنع)؛ اصل إلى عرين الخصم'
    ]
  },
  'chess': {
    zh: [
      '你执白先行：点自己的棋子，再点蓝点落子',
      '马走日、象走斜线、车走直线、后两者皆可、王走一格',
      '王车易位：王与车都未动、中间无子且王不经过被攻击格',
      '兵到底线可升变；被将军必须应将，将死即胜'
    ],
    en: [
      'You play white: tap a piece, then a blue dot',
      'Knight jumps, bishops go diagonal, rooks straight, queens both, kings one step',
      'Castling needs unmoved king and rook, empty squares, and no attacked square for the king',
      'Pawns promote on the last rank; answer check or be checkmated'
    ],
    fr: [
      'Vous jouez blanc : touchez une pièce, puis un point bleu',
      'Cavalier saute, fous en diagonale, tours en ligne, dames les deux, roi d’une case',
      'Le roque exige roi et tour non bougés, cases vides et aucune case attaquée pour le roi',
      'Les pions promeuvent ; répondez à l’échec ou mat'
    ],
    de: [
      'Du spielst Weiß: Figur antippen, dann blauen Punkt',
      'Springer springt, Läufer diagonal, Türme gerade, Damen beides, König ein Feld',
      'Rochade braucht unberührten König/Turm, freie Felder und kein bedrohtes Königsfeld',
      'Bauern wandeln um; auf Schach antworten oder matt werden'
    ],
    es: [
      'Juegas blancas: toca una pieza y luego un punto azul',
      'El caballo salta, los alfiles van en diagonal, las torres recto, las damas ambas, el rey un paso',
      'El enroque exige rey y torre sin mover, casillas libres y ninguna atacada para el rey',
      'Los peones coronan; responde al jaque o es mate'
    ],
    it: [
      'Giochi bianco: tocca un pezzo, poi un punto blu',
      'Il cavallo salta, gli alfieri in diagonale, le torri dritte, le donne entrambe, il re un passo',
      'L’arrocco richiede re e torre fermi, case libere e nessuna casa attaccata per il re',
      'I pedoni promuovono; rispondi allo scacco o è matto'
    ],
    pt: [
      'Você joga de brancas: toque numa peça e depois num ponto azul',
      'O cavalo salta, os bispos na diagonal, as torres em linha, as damas ambos, o rei um passo',
      'O roque exige rei e torre parados, casas livres e nenhuma casa atacada para o rei',
      'Peões promovem; responda ao xeque ou é mate'
    ],
    ru: [
      'Вы играете белыми: коснитесь фигуры, затем синей точки',
      'Конь прыгает, слоны по диагонали, ладьи по прямой, ферзи и так и так, король на клетку',
      'Рокировка требует неподвижных короля и ладьи, пустых полей и безопасных полей короля',
      'Пешки превращаются; отвечайте на шах или мат'
    ],
    ja: [
      'あなたは白番：駒をタップして青い点へ',
      'ナイトは跳び、ビショップは斜め、ルークは直線、クイーンは両方、キングは1マス',
      'キャスリングは王とルークが未移動、間が空き、王が攻撃マスを通らないこと',
      'ポーンは最終段で昇格。王手は必ず受ける'
    ],
    ko: [
      '당신은 백색: 기물을 누르고 파란 점으로',
      '나이트는 점프, 비숍은 대각, 룩은 직선, 퀸은 둘 다, 킹은 한 칸',
      '캐슬링은 킹과 룩이 안 움직였고 사이가 비었으며 킹이 공격당하지 않아야 합니다',
      '폰은 마지막 줄에서 승급. 장군은 반드시 막아야 합니다'
    ],
    ar: [
      'تلعب بالأبيض: المس قطعة ثم نقطة زرقاء',
      'الحصان يقفز، الفيل قطريًا، الرخ مستقيمًا، الوزير كليهما، الملك خطوة',
      'التبييت يشترط عدم تحرك الملك والرخ وخلو المربعات وألا يتعرض الملك للهجوم',
      'الجنود تترقى في الصف الأخير؛ رد على الكش أو تُهزم'
    ]
  },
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
    ],
    it: [
      'Giochi col nero e inizi tu; una mossa gira tutti i pezzi bianchi che restano chiusi in linea tra i tuoi',
      'Puoi giocare solo dove intrappoli qualcosa: se non hai mosse legali passi',
      'Quando nessuno dei due può muovere (o il tabellone è pieno) si conta: se hai più nero, il livello è superato'
    ],
    pt: [
      'Você joga com as pretas e começa; cada jogada vira as peças brancas que ficarem presas na mesma linha entre as suas',
      'Só vale jogar onde você prenda peças do adversário; se não houver jogada, você passa a vez',
      'Quando nenhum dos lados puder jogar (ou o tabuleiro encher), faça a contagem: mais pretas conclui o nível'
    ],
    ru: [
      'Ты играешь чёрными и ходишь первым; после хода все белые, зажатые на одной линии, переворачиваются в чёрные',
      'Ходить можно только так, чтобы зажать чужой камень; нет хода — пропуск',
      'Когда ни один не может ходить (или поле заполнено), считают камни: больше чёрных — пройдено'
    ],
    ja: [
      'あなたは黒で先に打ち、打ったあとで同じ線上に挟まれた白をすべて黒に返します',
      '相手の石を挟める場所にしか打てません。打てる場所がないときは自動でパスになります',
      '両者とも打てる場所がなくなったとき（または盤面が埋まったとき）に石を数え、黒が多ければクリアです'
    ],
    ko: [
      '내가 흑을 잡고 먼저 두며, 돌을 놓으면 같은 줄에서 끼인 백돌이 모두 흑돌로 뒤집힙니다',
      '상대 돌을 끼울 수 있어야만 놓을 수 있고, 둘 곳이 없으면 자동으로 건너뜁니다',
      '양쪽 모두 둘 곳이 없거나(보드가 꽉 차면) 돌을 세어, 흑이 많으면 클리어입니다'
    ],
    ar: [
      'تلعب الأسود أولًا؛ وبعد كل حجر تضع، تنقلب كل قطعة بيضاء محصورة على خط واحد إلى الأسود',
      'لا يجوز أن تضع حجرًا إلا إذا حصرت قطعًا للخصم؛ وإذا لم يكن لك موضع قانوني مرّرت الدور',
      'عندما لا يجد الطرفان موضعًا (أو يمتلئ اللوح) تُعدّ القطع، وأكثر السود يعني أنك اجتزت'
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
    ],
    it: [
      'La griglia è 4×4 / 6×6 / 8×8 secondo la difficoltà; ogni riga e ogni colonna devono contenere 1~N senza ripetizioni',
      'Anche ogni riquadro delimitato dalle linee spesse deve contenere le cifre senza ripetizioni',
      'Tocca una casella e poi una cifra qui sotto per riempirla, o ✕ per cancellare; con 5 errori fallisci'
    ],
    pt: [
      'O tabuleiro é 4×4 / 6×6 / 8×8 conforme a dificuldade; cada linha e cada coluna deve conter de 1 a N sem repetir',
      'Cada bloco de contorno grosso também tem de conter os números sem repetição',
      'Toque numa casa e depois num número embaixo para preencher, ou em ✕ para apagar; 5 erros e você falha'
    ],
    ru: [
      'Сетка по сложности 4×4 / 6×6 / 8×8; в каждой строке и каждом столбце должны стоять 1~N без повторов',
      'В каждом блоке, обведённом жирной линией, цифры тоже не повторяются',
      'Нажми на клетку, потом на цифру внизу, чтобы вписать, или на «✕», чтобы стереть; 5 ошибок — провал'
    ],
    ja: [
      'グリッドは難易度によって 4×4 / 6×6 / 8×8 です。各行・各列に 1~N が重複なく入らなければなりません',
      '太線で区切られた各ブロックのなかでも数字が重複してはいけません',
      '空きマスをタップして選び、下の数字をタップして入れます。「✕」をタップすると消せます。5回まちがえると失敗です'
    ],
    ko: [
      '격자는 난이도에 따라 4×4 / 6×6 / 8×8이며, 각 행과 각 열에 1~N이 중복 없이 들어가야 합니다',
      '굵은 선으로 나뉜 각 구역 안에서도 숫자가 중복될 수 없습니다',
      '빈칸을 탭해 선택한 뒤 아래 숫자를 탭해 채우고, 「✕」를 탭하면 지워집니다; 실수를 5번 하면 실패입니다'
    ],
    ar: [
      'الشبكة ٤×٤ / ٦×٦ / ٨×٨ حسب الصعوبة؛ ويجب أن يحتوي كل صف وكل عمود الأرقام ١~N بلا تكرار',
      'وكذلك كل مربع محدد بخطوط سميكة لا يجوز أن يتكرر فيه رقم',
      'اضغط خانة ثم اضغط رقمًا أسفل لتكتبه، و«✕» للمسح؛ وخمس أخطاء تعني الفشل'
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
    ],
    it: [
      'Indovina una parola inglese di 5 lettere, hai 5 tentativi in tutto',
      'Scrivila con la tastiera sullo schermo e tocca ⏎ per inviare',
      'Verde = lettera e posizione giuste, giallo = lettera giusta ma posizione sbagliata, grigio = la parola non contiene quella lettera'
    ],
    pt: [
      'Adivinhe uma palavra em inglês de 5 letras, com 5 tentativas ao todo',
      'Digite no teclado da tela e toque em ⏎ para enviar',
      'Verde = letra e posição certas, amarelo = letra certa na posição errada, cinza = a palavra não tem essa letra'
    ],
    ru: [
      'Угадай английское слово из 5 букв, всего 5 попыток',
      'Набери его на клавиатуре на экране и нажми ⏎',
      'Зелёный — буква и место верны, жёлтый — буква верна, место нет, серый — такой буквы в слове нет'
    ],
    ja: [
      '5文字の英単語を当てます。挑戦は全部で 5回です',
      '画面のキーボードで入力してから ⏎ をタップして提出します',
      '緑 = 文字も位置も正解、黄 = 文字は合っていて位置が違う、灰 = その単語に含まれていません'
    ],
    ko: [
      '5글자 영어 단어를 맞히는 게임으로, 기회는 모두 5번입니다',
      '화면 키보드로 입력한 뒤 ⏎를 탭해 제출합니다',
      '초록 = 글자와 자리가 모두 맞음, 노랑 = 글자는 맞지만 자리가 틀림, 회색 = 그 단어에 없음'
    ],
    ar: [
      'خمّن كلمة إنجليزية من خمسة أحرف، ولك ٥ محاولات إجمالًا',
      'اكتبها على لوحة المفاتيح على الشاشة ثم اضغط ⏎ للإرسال',
      'الأخضر = الحرف صحيح والمكان صحيح، والأصفر = الحرف صحيح والمكان خطأ، والرمادي = الكلمة لا تحتوي هذا الحرف'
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
    ],
    it: [
      'I numeri 1~25 sono sparsi in una griglia: toccali in ordine da 1 a 25',
      'Un tocco sbagliato lampeggia in rosso e il tempo viene registrato',
      'Tocca l\'ultimo numero per superare il livello'
    ],
    pt: [
      'Os números de 1 a 25 estão espalhados numa grade; toque em ordem, de 1 a 25',
      'Toque errado pisca em vermelho, e o seu tempo é registrado',
      'Tocar no último número conclui o nível'
    ],
    ru: [
      'В квадрате вразнобой стоят числа 1~25 — нажимай их по порядку от 1 до 25',
      'Промах мигает красным, а время записывается',
      'Нажми последнее число — пройдено'
    ],
    ja: [
      '正方形の枠に 1~25 がばらばらに並んでいるので、1 から 25 の順にタップしていきます',
      'まちがえてタップすると赤く光り、かかった時間が記録されます',
      '最後の数字をタップすればクリアです'
    ],
    ko: [
      '네모 격자에 1~25가 뒤섞여 있고, 1부터 25까지 순서대로 탭해야 합니다',
      '잘못 탭하면 빨갛게 번쩍이며, 소요 시간이 기록됩니다',
      '마지막 숫자까지 탭하면 클리어입니다'
    ],
    ar: [
      'الأرقام ١~٢٥ موزعة عشوائيًا في شبكة، فاضغط عليها بالترتيب من ١ إلى ٢٥',
      'الضغطة الخاطئة تومض بالأحمر، ويُسجَّل زمنك',
      'اضغط الرقم الأخير لتجتاز'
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
    ],
    it: [
      'Quattro riquadri colorati si accendono uno dopo l\'altro: toccali di nuovo nello stesso ordine',
      'A ogni round superato la sequenza si allunga di un passo',
      'Un tocco sbagliato chiude la partita; arriva al round 12 per superare il livello'
    ],
    pt: [
      'Quatro blocos coloridos acendem em sequência: toque neles de volta na mesma ordem',
      'A cada rodada passada a sequência ganha mais um passo',
      'Um toque errado encerra a partida; chegar à rodada 12 conclui o nível'
    ],
    ru: [
      'Четыре цветные плитки загораются одна за другой — нажми их в том же порядке',
      'За каждый пройденный раунд последовательность становится на один шаг длиннее',
      'Одно неверное нажатие — провал; дойди до 12-го раунда — пройдено'
    ],
    ja: [
      '4つの色のパッドが順番に光るので、同じ順番でタップしていきます',
      '1ラウンド通過するたびに、並びが1つ長くなります',
      '1回まちがえると失敗です。12ラウンド目まで乗り切ればクリアです'
    ],
    ko: [
      '네 가지 색 블록이 차례로 켜지면, 같은 순서로 탭해 되짚어야 합니다',
      '한 레벨을 넘을 때마다 순서가 한 개씩 길어집니다',
      '한 번이라도 틀리면 실패입니다; 12레벨까지 버티면 클리어입니다'
    ],
    ar: [
      'تضيء أربعة مربعات ملوّنة واحدةً بعد الأخرى، فأعد الضغط عليها بالترتيب نفسه',
      'كل مرحلة تتجاوزها تطيل التسلسل خطوة واحدة',
      'ضغطة خاطئة واحدة تعني الفشل؛ واصمد إلى المرحلة ١٢ لتجتاز'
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
    ],
    it: [
      'Le 7 colonne si costruiscono in discesa alternando i colori',
      'Solo un K può entrare in una colonna vuota',
      'Porta tutte le 52 carte sulle basi per superare il livello; se non puoi né girare né muovere, hai perso'
    ],
    pt: [
      'As 7 colunas são montadas descendo em cores alternadas',
      'Só um K pode entrar numa coluna vazia',
      'Levar as 52 cartas para as pilhas base conclui o nível; se não puder virar nem mover, você falha'
    ],
    ru: [
      '7 столбцов строятся вниз с чередованием цвета и по убыванию',
      'В освободившийся столбец можно положить только K',
      'Все 52 карты на базовых стопках — пройдено; если ни открыть, ни положить нечего — провал'
    ],
    ja: [
      '7列の山は「色が交互で数字が小さくなる」ように重ねていきます',
      '空いた列には K しか置けません',
      '52枚すべてを組札の山に収めればクリアです。めくれる札も置ける場所もなくなると失敗です'
    ],
    ko: [
      '7개의 열 더미는 「색이 반대이고 숫자가 하나씩 작은」 방식으로 겹쳐 놓아야 합니다',
      '비어 버린 열에는 K만 놓을 수 있습니다',
      '52장이 모두 기초 더미로 들어가면 클리어입니다; 뒤집을 카드도 없고 놓을 곳도 없으면 실패입니다'
    ],
    ar: [
      'تُبنى الأعمدة السبعة تنازليًا بألوان متبادلة',
      'العمود الفارغ لا يُملأ إلا بـ K',
      'اجمع الأوراق الـ ٥٢ كلها في الأساسات لتجتاز؛ وإذا لم تجد ورقة تقلبها ولا موضعًا تضع فيه خسرت'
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
    ],
    it: [
      'Gira due carte alla volta; le facce sono emoji',
      'Le coppie uguali restano scoperte, quelle diverse si rigirano',
      'Abbina tutte le carte per superare il livello'
    ],
    pt: [
      'Vire duas cartas por vez; as faces são emoji',
      'Pares iguais continuam abertos, pares diferentes são virados de novo',
      'Formar todos os pares conclui o nível'
    ],
    ru: [
      'Открывай по две карты за раз, рубашки обозначены эмодзи',
      'Одинаковые остаются открытыми, разные переворачиваются обратно',
      'Собери все пары — пройдено'
    ],
    ja: [
      '一度に2枚のカードをめくります。絵柄は emoji で表されます',
      '2枚の絵柄が同じなら表のまま残り、違えば裏返されます',
      'すべてを組みにすればクリアです'
    ],
    ko: [
      '한 번에 두 장을 뒤집으며, 카드 앞면은 이모지로 표시됩니다',
      '두 장의 그림이 같으면 뒤집힌 채로 남고, 다르면 다시 뒤집힙니다',
      '모두 짝을 맞추면 클리어입니다'
    ],
    ar: [
      'اقلب ورقتين في المرة، ووجوه الأوراق رموز emoji',
      'إذا تطابقت الورقتان بقيتا مكشوفتين، وإلا انقلبتا من جديد',
      'كوّن أزواجًا من كل الأوراق لتجتاز'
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
    ],
    it: [
      'Tre pile da 3, 5 e 7 pietre: a turno togli quante pietre vuoi da una sola pila',
      'Toccare la k-esima pietra significa prendere k pietre da quella pila',
      'Chi prende l\'ultima pietra perde: fai prendere l\'ultima all\'AI per superare il round'
    ],
    pt: [
      'Três pilhas com 3, 5 e 7 pedras; alternadamente, você tira quantas quiser de uma única pilha',
      'Tocar na k-ésima pedra tira k pedras daquela pilha',
      'Quem tira a última pedra perde: faça a IA tirar a última para concluir a rodada'
    ],
    ru: [
      'Три кучи камней: 3, 5 и 7; по очереди бери сколько угодно из любой одной кучи',
      'Нажатие на k-й камень = взять k камней из этой кучи',
      'Кто забирает последний камень, тот проиграл, — заставь ИИ забрать его, и раунд пройден'
    ],
    ja: [
      '石の山が3つあり、それぞれ 3、5、7 個です。順番に、好きな山から好きな数だけ取ります',
      'k 番目の石をタップすると、その山から k 個取ることになります',
      '最後の石を取ったほうが負けです。AI に最後の石を取らせればクリアです'
    ],
    ko: [
      '세 더미의 돌이 각각 3개, 5개, 7개 있습니다; 번갈아 아무 더미에서 원하는 만큼 가져갑니다',
      'k번째 돌을 탭 = 이 더미에서 k개를 가져감',
      '마지막 돌을 가져가는 쪽이 집니다 — AI가 마지막 돌을 가져가게 만들면 클리어입니다'
    ],
    ar: [
      'ثلاث كوم من الحجارة: ٣ و٥ و٧؛ وبالتناوب ازل أي عدد من أي كومة واحدة',
      'الضغط على الحجر رقم k = أخذ k حجرًا من هذه الكومة',
      'من يأخذ الحجر الأخير يخسر — اجعل الذكاء الاصطناعي يأخذه لتجتاز الجولة'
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
    ],
    it: [
      'Ti viene mostrata una trascrizione fonetica: scegli tra 4 parole quella che corrisponde',
      'Il numero di domande cambia con la difficoltà (8 in Normale)',
      'Superi il livello con almeno 6 risposte giuste'
    ],
    pt: [
      'Aparece uma transcrição fonética: escolha a palavra correspondente entre 4',
      'O número de perguntas varia com a dificuldade (8 no Normal)',
      'Pelo menos 6 acertos concluem o nível'
    ],
    ru: [
      'Тебе дают запись в международном фонетическом алфавите — выбери из 4 слов подходящее',
      'Число вопросов зависит от сложности (на обычной 8)',
      'Верных нужно 6 и больше — уровень пройден'
    ],
    ja: [
      '国際音声記号が出るので、4つの単語からそれに当たるものを選びます',
      '問題数は難易度によって変わります（ふつうは 8問）',
      '6問以上正解すればクリアです'
    ],
    ko: [
      '국제 음성 기호가 하나 주어지면, 4개의 단어 중 해당하는 것을 고릅니다',
      '문제 수는 난이도에 따라 달라집니다(보통 8문제)',
      '6문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'يُعرض عليك نسخ صوتي دولي، فاختر الكلمة المقابلة من بين ٤ كلمات',
      'يتغير عدد الأسئلة مع الصعوبة (٨ في العادي)',
      'اجتز بـ ٦ إجابات صحيحة أو أكثر'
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
    ],
    it: [
      'Guarda come il crivello di Eratostene fa emergere i numeri primi',
      'Trova il più piccolo numero non ancora barrato p (quello è primo), poi barra i suoi multipli da p² in poi',
      'Ti fermi quando p² supera 100; completare il crivello supera il livello e il punteggio conta i primi trovati'
    ],
    pt: [
      'Veja o Crivo de Eratóstenes revelando os primos',
      'Ache o menor número não marcado p (ele é primo) e risque os múltiplos dele a partir de p²',
      'Pare quando p² passar de 100; terminar conclui o nível, e a pontuação conta os primos encontrados'
    ],
    ru: [
      'Смотри, как решето Эратосфена высеивает простые числа',
      'Найди наименьшее незачёркнутое число p (оно и есть простое) и вычёркивай его кратные, начиная с p²',
      'Когда p² перевалит за 100 — конец; дочисти решето, и уровень пройден, а счёт идёт по числу найденных простых'
    ],
    ja: [
      'エラトステネスの篩が素数をふるい出す様子を見ていきます',
      'まだ消していない数のうち最小の p を見つけ（これが素数です）、p² から先の倍数を1つずつ消していきます',
      'p² が 100 を超えたら終わりです。ふるい終わればクリアで、スコアは見つけた素数の数で決まります'
    ],
    ko: [
      '에라토스테네스의 체가 소수를 어떻게 걸러 내는지 봅니다',
      '아직 지워지지 않은 가장 작은 수 p를 찾고(그것이 소수입니다), p²부터 시작하는 배수를 하나씩 지웁니다',
      'p²가 100을 넘으면 마칩니다; 체를 다 돌리면 클리어이며, 점수는 찾아낸 소수의 개수만큼 주어집니다'
    ],
    ar: [
      'شاهد غربال إراتوستينس كيف يسبر الأعداد الأولية',
      'جد أصغر عدد غير مشطوب p (وهو عدد أولي)، ثم اشطب مضاعفاته ابتداءً من p²',
      'توقّف عندما يتجاوز p² العدد ١٠٠؛ وإتمام الغربال يجتز الجولة، والنقاط تُحسب بعدد الأعداد الأولية التي وجدتها'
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
    ],
    it: [
      'Una scatola tridimensionale di 3 strati × 4×4 (48 caselle): muoviti con su/giù/sinistra/destra più due tasti per salire o scendere di strato',
      'Mangiando il cibo il corpo si allunga',
      'Arriva a 8 segmenti per superare il livello; sbattere contro il muro o su te stesso chiude la partita'
    ],
    pt: [
      'Uma caixa 3D com 3 camadas × 4×4, 48 casas; mova com cima/baixo/esquerda/direita e mais duas teclas para subir ou descer de camada',
      'Comer a fruta faz o corpo crescer',
      'Chegar a 8 segmentos conclui o nível; bater na parede ou no próprio corpo encerra a partida'
    ],
    ru: [
      'Объёмная коробка из 3 слоёв × 4×4, всего 48 клеток; двигайся вверх-вниз-влево-вправо, плюс две кнопки «слой выше» и «слой ниже»',
      'Съешь еду — станешь длиннее',
      'Дорасти до 8 звеньев — пройдено; врезался в стену или в себя — провал'
    ],
    ja: [
      '3層 × 4×4 で計 48マスの立体的な箱のなかを、上下左右で移動します。ほかに「階を上げる / 下げる」2つのキーがあります',
      'エサを食べると体が長くなります',
      '8節まで長くなればクリアです。壁にぶつかるか自分をかむと失敗です'
    ],
    ko: [
      '3층 × 4×4, 모두 48칸의 입체 상자에서 상하좌우로 움직이며, 「층 올리기 / 층 내리기」 키가 따로 있습니다',
      '먹이를 먹으면 몸이 길어집니다',
      '8칸까지 길어지면 클리어입니다; 벽에 부딪히거나 자기 몸을 물면 실패입니다'
    ],
    ar: [
      'صندوق مجسَّم من ٣ طبقات × ٤×٤ أي ٤٨ خلية؛ تحرك بالأعلى والأسفل واليسار واليمين، ولك مفتاحان آخران للصعود طبقة والنزول طبقة',
      'أكل الطعام يطيل جسمك',
      'إذا بلغت ٨ قطع اجتزت؛ والاصطدام بحائط أو بجسمك يُنهي الجولة'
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
    ],
    it: [
      '12 colonne di altezza casuale: scegli un algoritmo (bubble, insertion, selection o quick)',
      'Riproduci ogni confronto e ogni scambio, in automatico o passo passo: arancione sta confrontando, verde è già ordinato',
      'Ordinare tutto supera il livello; meno confronti e scambi fai, più alto è il punteggio'
    ],
    pt: [
      '12 barras de alturas aleatórias: escolha um algoritmo (bolha, inserção, seleção ou rápida)',
      'Assista a cada comparação e troca, no automático ou passo a passo: laranja está sendo comparado, verde já está ordenado',
      'A coluna toda ordenada conclui o nível, e quanto menos comparações e trocas, maior a pontuação'
    ],
    ru: [
      '12 столбиков случайной высоты, выбери алгоритм (пузырёк / вставками / выбором / быстрая)',
      'Проигрывай каждое сравнение и обмен — автоматически или по шагу; оранжевый сравнивается, зелёный уже на месте',
      'Вся колонка отсортирована — пройдено; чем меньше сравнений и обменов, тем выше счёт'
    ],
    ja: [
      '高さがばらばらな 12本の棒があり、アルゴリズムを選びます（バブル / 挿入 / 選択 / クイック）',
      '「比較」と「交換」のたびに、自動または1ステップずつ再生します。オレンジは比較中、緑は並べ終わりです',
      '列がすべて並べばクリアです。比較と交換の回数が少ないほどスコアが高くなります'
    ],
    ko: [
      '12개의 기둥이 무작위 높이로 서 있고, 알고리즘을 하나 고릅니다(버블 / 삽입 / 선택 / 퀵)',
      '매번의 「비교」와 「교환」을 자동 또는 한 단계씩 재생합니다 — 주황색은 비교 중, 초록색은 정렬 완료',
      '한 줄이 모두 정렬되면 클리어입니다; 비교와 교환 횟수가 적을수록 점수가 높습니다'
    ],
    ar: [
      '١٢ عمودًا بارتفاعات عشوائية — اختر خوارزمية (الفقاعات / الإدراج / الاختيار / السريع)',
      'شغّل كل مقارنة وكل تبديل تلقائيًا أو خطوةً بخطوة — البرتقالي قيد المقارنة، والأخضر مرتَّب',
      'الترتيب الكامل يجتز الجولة، وكلما قلّت المقارنات والتبديلات زادت النقاط'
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
    ],
    it: [
      '8 mazzi di picche, dall\'A al K, 104 carte disposte in 10 colonne',
      'Puoi spostare qualsiasi sequenza discendente di carte scoperte su una carta di un grado più alta; una colonna vuota accetta qualsiasi carta',
      'Una sequenza completa K→A viene ritirata da sola: raccogli il numero di sequenze richiesto per superare il livello'
    ],
    pt: [
      '8 baralhos de espadas, de A a K — 104 cartas em 10 colunas',
      'Você pode mover sequências decrescentes de cartas abertas para uma carta um valor maior; coluna vazia aceita qualquer carta',
      'Um grupo completo de K→A é recolhido sozinho; recolher o número de grupos da dificuldade conclui o nível'
    ],
    ru: [
      '8 колод пик от A до K, 104 карты, разложены в 10 столбцов',
      'Можно переносить целую последовательность открытых карт по убыванию на карту на одно значение старше; в пустой столбец ложится любая карта',
      'Собранный целиком ряд K→A сразу уходит с поля; собери нужное для этой сложности число рядов — пройдено'
    ],
    ja: [
      'スペードの A~K を8組、計 104枚のカードを 10列に並べます',
      '「数字が小さくなっていく」表向きの札をまとめて動かし、1つ大きい札の上に置けます。空いた列にはどの札でも置けます',
      'K→A が1組そろうと自動で回収されます。このレベルで決められた組数を集めればクリアです'
    ],
    ko: [
      '스페이드 A~K 8벌, 모두 104장을 10개의 열로 깝니다',
      '숫자가 하나씩 작아지는 앞면 카드를 통째로 옮겨, 그것보다 한 단계 큰 카드 위에 놓을 수 있습니다; 빈 열에는 아무 카드나 놓을 수 있습니다',
      'K→A 한 벌을 완성하면 자동으로 걷어 갑니다; 이 단계의 벌 수를 다 모으면 클리어입니다'
    ],
    ar: [
      'ثماني مجموعات من البستوني، A~K، أي ١٠٤ أوراق موزعة في ١٠ أعمدة',
      'يمكنك نقل أي تتابع تنازلي من الأوراق المكشوفة إلى ورقة أعلى منه بدرجة واحدة؛ والعمود الفارغ يقبل أي ورقة',
      'يُجمع تلقائيًا كل تتابع كامل من K→A — واجمع العدد المطلوب من التتابعات لتجتاز'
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
    ],
    it: [
      'Una lampada illumina la propria casella e spara dritto in su, in giù, a sinistra e a destra finché un muro nero la blocca',
      'Due lampade non possono mai vedersi: tra loro ci deve stare un muro',
      'Il numero su un muro deve essere esattamente quante lampade lo toccano; illumina ogni casella vuota e soddisfa ogni numero per superare il livello; con 8 violazioni fallisci'
    ],
    pt: [
      'Uma lâmpada ilumina a própria casa e brilha em linha reta para cima, para baixo, para a esquerda e para a direita até bater numa parede preta',
      'Duas lâmpadas nunca podem se ver: é preciso uma parede entre elas',
      'O número numa parede tem de ser exatamente igual à quantidade de lâmpadas encostadas nela; iluminar todas as casas vazias e cumprir todos os números conclui o nível, e 8 violações fazem você falhar'
    ],
    ru: [
      'Лампа освещает свою клетку и светит прямо вверх, вниз, влево и вправо, пока не наткнётся на чёрную стену',
      'Две лампы не могут освещать друг друга — между ними должна стоять стена',
      'Число на стене = сколько ламп её касается, и должно совпадать точно; освети все пустые клетки и выполни все числа — пройдено; 8 нарушений — провал'
    ],
    ja: [
      'ランプは自分のマスと、上下左右にまっすぐ照らします。黒い壁に当たるとそこで止まります',
      '2つのランプが互いに照らし合ってはいけません（あいだに壁があって遮られている必要があります）',
      '壁に書かれた数字は、それに接しているランプの数とちょうど一致しなければなりません。すべての空きマスが照らされ、数字もすべて満たせばクリアです。8回ルールを破ると失敗です'
    ],
    ko: [
      '램프는 자기 칸과 상하좌우로 곧게 비추며, 검은 벽을 만나면 멈춥니다',
      '두 램프가 서로를 비출 수 없습니다(사이에 벽이 있어야 합니다)',
      '벽에 적힌 숫자 = 바로 붙어 있는 램프 수이며, 정확히 같아야 합니다; 모든 빈칸이 밝혀지고 숫자가 모두 만족되면 클리어이고, 위반이 8번 쌓이면 실패입니다'
    ],
    ar: [
      'المصباح يضيء خليته ويشع مستقيمًا أعلى وأسفل ويمينًا ويسارًا حتى يحجبه جدار أسود',
      'لا يجوز أن يرى مصباحان بعضهما — لا بد من جدار بينهما',
      'رقم الجدار = عدد المصابيح الملامسة له تمامًا؛ أضِئ كل خلية فارغة واستوفِ كل الأرقام لتجتاز، وثماني مخالفات تعني الفشل'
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
    ],
    it: [
      'Una griglia 6×6 in cui ogni casella contiene 0 o 1',
      'Ogni riga e ogni colonna devono avere esattamente 3 «0» e 3 «1»',
      'Nessuna riga o colonna può contenere tre cifre uguali di fila'
    ],
    pt: [
      'Um tabuleiro 6×6 em que cada casa recebe 0 ou 1',
      'Cada linha e cada coluna precisa ter exatamente 3 casas com 0 e 3 casas com 1',
      'Nenhuma linha ou coluna pode ter três números iguais seguidos'
    ],
    ru: [
      'Поле 6×6, в каждой клетке 0 или 1',
      'В каждой строке и каждом столбце должно быть ровно 3 клетки с 0 и 3 клетки с 1',
      'Ни в одной строке и ни в одном столбце не может стоять три одинаковых числа подряд'
    ],
    ja: [
      '6×6 の盤面で、各マスに 0 か 1 を入れます',
      '各行・各列に 0 がちょうど 3つ、1 がちょうど 3つ入らなければなりません',
      'どの行・列にも、同じ数が3つ続いてはいけません'
    ],
    ko: [
      '6×6의 판으로, 각 칸에 0 또는 1을 채웁니다',
      '각 행과 각 열에 0이 정확히 3개, 1이 정확히 3개 있어야 합니다',
      '어떤 행이나 열에서도 같은 수가 세 개 연속으로 나올 수 없습니다'
    ],
    ar: [
      'شبكة ٦×٦ كل خلية فيها ٠ أو ١',
      'كل صف وكل عمود لا بد أن يحوي ٣ أصفار و٣ آحاد بالضبط',
      'لا يجوز أن يظهر في أي صف أو عمود ثلاثة أرقام متطابقة متتالية'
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
    ],
    it: [
      'Si possono collegare con un ponte solo due isole sulla stessa riga o colonna, senza altre isole in mezzo',
      'Tra due isole ci vanno al massimo 2 ponti, e i ponti non si incrociano',
      'Il numero su un\'isola deve essere esattamente quanti ponti la toccano; soddisfa tutti i numeri e tieni tutte le isole collegate per superare il livello'
    ],
    pt: [
      'Só duas ilhas na mesma linha ou coluna podem ser ligadas por ponte, sem outra ilha no meio',
      'No máximo 2 pontes ligam um par, e as pontes nunca se cruzam',
      'O número de uma ilha tem de ser exatamente igual à quantidade de pontes que chegam nela; cumprir tudo e manter todas as ilhas ligadas conclui o nível'
    ],
    ru: [
      'Соединять мостами можно только два острова в одной строке или одном столбце, и между ними не должно быть других островов',
      'Между двумя островами не больше 2 мостов, и мосты не пересекаются',
      'Число на острове = сколько мостов к нему приходит, и должно совпадать точно; выполни все числа и свяжи все острова в одно целое — пройдено'
    ],
    ja: [
      '同じ行か同じ列にある2つの島どうししか橋で結べません。あいだに別の島があってはいけません',
      '2つの島のあいだに架けられる橋は最大 2本で、橋どうしが交差してもいけません',
      '島に書かれた数字は、そこにつながる橋の本数とちょうど一致しなければなりません。すべて満たし、しかもすべての島が1つにつながればクリアです'
    ],
    ko: [
      '같은 행이나 같은 열에 있는 두 섬만 다리로 이을 수 있고, 중간에 다른 섬이 있으면 안 됩니다',
      '두 섬 사이에는 다리를 최대 2개까지 놓을 수 있으며, 다리는 교차할 수 없습니다',
      '섬에 적힌 숫자 = 그 섬에 이어진 다리 수이며, 정확히 같아야 합니다; 모두 만족되고 모든 섬이 하나로 이어지면 클리어입니다'
    ],
    ar: [
      'لا تُبنى الجسور إلا بين جزيرتين في الصف نفسه أو العمود نفسه، ولا جزيرة بينهما',
      'بين كل جزيرتين جسرَان على الأكثر، والجسور لا تتقاطع',
      'رقم الجزيرة = عدد الجسور الواصلة إليها، ويجب أن يساويه تمامًا؛ استوفِ الكل واجعل الجزر كلها متصلةً لتجتاز'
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
    ],
    it: [
      'L\'«alluvione» parte dall\'angolo in alto a sinistra; a ogni mossa scegli un colore',
      'Tutto ciò che è collegato alla regione in alto a sinistra prende quel colore',
      'Unifica tutto il tabellone entro il limite di mosse per superare il livello; se finisci le mosse senza averlo unito, fallisci'
    ],
    pt: [
      'A inundação começa no canto superior esquerdo, e a cada jogada você escolhe uma cor',
      'Tudo o que estiver ligado à região do canto superior esquerdo passa a ter essa cor',
      'Unificar o tabuleiro inteiro dentro do limite de jogadas conclui o nível; se as jogadas acabarem antes, você falha'
    ],
    ru: [
      'Левый верхний угол — точка старта «наводнения», каждый ход выбирай один цвет',
      'Вся область, связанная с левым верхним углом, окрашивается в этот цвет',
      'Закрась всё поле одним цветом в пределах лимита ходов — пройдено; кончатся ходы, а единого цвета нет — провал'
    ],
    ja: [
      '左上が「洪水」の起点で、1手ごとに色を1つ選びます',
      '左上とつながっている範囲がまとめてその色に染まります',
      '手数の上限以内に盤面全体を同じ色にすればクリアです。手数を使い切っても1色にならないと失敗です'
    ],
    ko: [
      '왼쪽 위가 「홍수」의 시작점이고, 매 수마다 색 하나를 고릅니다',
      '왼쪽 위와 이어진 한 덩어리가 그 색으로 물들어 갑니다',
      '수 상한 안에 판 전체를 같은 색으로 만들면 클리어입니다; 수를 다 써도 통일되지 않으면 실패입니다'
    ],
    ar: [
      'يبدأ «الطوفان» من الزاوية اليسرى في الأعلى، وتختار في كل خطوة لونًا',
      'كل ما يتصل بمنطقة الزاوية اليسرى العليا يُصبغ بذلك اللون',
      'وحّد اللوح كله في لون واحد داخل حدّ الخطوات لتجتاز؛ وإذا نفدت الخطوات قبل التوحيد فشلت'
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
    ],
    it: [
      'Ogni riga, ogni colonna e ogni regione dello stesso colore contengono esattamente una corona',
      'Due corone non possono mai toccarsi, nemmeno in diagonale',
      'Soddisfa tutti i requisiti per superare il livello'
    ],
    pt: [
      'Cada linha, cada coluna e cada região colorida recebe exatamente uma coroa',
      'Duas coroas nunca podem se tocar: nem em cima/embaixo/lados, nem na diagonal',
      'Cumprir tudo isso conclui o nível'
    ],
    ru: [
      'В каждой строке, каждом столбце и каждой цветной области стоит ровно одна корона',
      'Две короны не могут соседствовать — ни по вертикали и горизонтали, ни по диагонали',
      'Выполни всё — пройдено'
    ],
    ja: [
      '各行・各列・同じ色の区画に、それぞれちょうど1つずつ王冠を置きます',
      'どの2つの王冠も隣り合ってはいけません。上下左右も斜めもだめです',
      'すべての条件を満たせばクリアです'
    ],
    ko: [
      '각 행, 각 열, 그리고 같은 색으로 나뉜 각 구역에 왕관을 정확히 하나씩 놓습니다',
      '어떤 두 왕관도 인접할 수 없습니다 — 상하좌우와 대각선 모두 안 됩니다',
      '모든 조건을 만족하면 클리어입니다'
    ],
    ar: [
      'تاج واحد بالضبط في كل صف وكل عمود وكل منطقة ملوّنة',
      'لا يجوز أن يتجاور تاجان — لا أفقيًا ولا عموديًا ولا قطريًا',
      'استوفِ كل الشروط لتجتاز'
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
    ],
    it: [
      'Tocca due caselle adiacenti per abbinarle in un domino',
      'Ogni combinazione di valori (da 0-0 a 3-3, 10 in tutto) si può usare una sola volta',
      'Copri il tabellone usando tutte e 10 le combinazioni diverse per superare il livello; se finisci le mosse fallisci'
    ],
    pt: [
      'Toque em duas casas vizinhas para formar uma peça de dominó',
      'Cada combinação de números (de 0-0 a 3-3, 10 tipos ao todo) só pode ser usada uma vez',
      'Cobrir o tabuleiro com os 10 tipos diferentes conclui o nível; se as jogadas acabarem, você falha'
    ],
    ru: [
      'Нажми на две соседние клетки, чтобы составить из них домино',
      'Каждая пара чисел (от 0-0 до 3-3, всего 10 видов) используется только один раз',
      'Заполни всё поле и используй все 10 разных домино — пройдено; кончатся ходы — провал'
    ],
    ja: [
      '隣り合う2つのマスをタップして、1枚のドミノにします',
      '目の組み合わせ（0-0 から 3-3 までの計 10種類）はそれぞれ1回しか使えません',
      '盤面をすべて埋め、しかも 10種類のドミノがすべて違うものになればクリアです。手数を使い切ると失敗です'
    ],
    ko: [
      '인접한 두 칸을 탭해 하나의 도미노로 짝지읍니다',
      '눈 조합은 0-0부터 3-3까지 모두 10가지이며, 각각 한 번만 쓸 수 있습니다',
      '보드를 다 덮고 10가지 도미노가 모두 서로 다르면 클리어입니다; 수를 다 쓰면 실패입니다'
    ],
    ar: [
      'اضغط خليتين متجاورتين لتقرنهما في قطعة دومينو',
      'كل توليفة من النقاط (من ٠-٠ إلى ٣-٣، أي ١٠ توليفات) تُستخدم مرة واحدة فقط',
      'غطِّ اللوح كله بالقطع العشر المختلفة لتجتاز؛ وإذا نفدت الخطوات فشلت'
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
    ],
    it: [
      'Una griglia 5×5 in cui ogni riga e ogni colonna contengono 1~5 senza ripetizioni',
      'Vanno rispettati anche i segni di disuguaglianza tra le caselle',
      'Riempi tutto senza ripetizioni e con ogni segno rispettato per superare il livello; se finisci le mosse fallisci'
    ],
    pt: [
      'Um tabuleiro 5×5 em que cada linha e cada coluna recebe de 1 a 5 sem repetir',
      'Também é preciso respeitar os sinais de desigualdade marcados entre as casas',
      'Preencher sem repetir e com todos os sinais válidos conclui o nível; se as jogadas acabarem, você falha'
    ],
    ru: [
      'Поле 5×5, в каждой строке и каждом столбце стоят 1~5 без повторов',
      'Ещё нужно соблюдать знаки неравенства между клетками',
      'Заполни всё без повторов в строках и столбцах и соблюди все знаки — пройдено; кончатся ходы — провал'
    ],
    ja: [
      '5×5 の各行・各列に 1~5 を重複なく入れていきます',
      'さらに、マスとマスのあいだに示された不等号も満たす必要があります',
      'すべて埋めて行と列に重複がなく、すべての不等号が成り立てばクリアです。手数を使い切ると失敗です'
    ],
    ko: [
      '5×5에서 각 행과 각 열에 1~5를 중복 없이 채웁니다',
      '칸과 칸 사이에 표시된 부등호도 만족해야 합니다',
      '다 채우고 행·열에 중복이 없으며 모든 부등호가 성립하면 클리어입니다; 수를 다 쓰면 실패입니다'
    ],
    ar: [
      'شبكة ٥×٥ يجب أن يحوي كل صف وكل عمود الأرقام ١~٥ بلا تكرار',
      'ويجب أيضًا أن تتحقق علامات المتباينة المكتوبة بين الخلايا',
      'املأها بلا تكرار مع تحقّق كل العلامات لتجتاز؛ وإذا نفدت الخطوات فشلت'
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
    ],
    it: [
      'Disegna una diagonale in ogni quadrato, ╲ oppure ╱',
      'Il numero su ogni punto indica quante diagonali si incontrano in quel punto',
      'Le diagonali non possono mai formare un anello chiuso; soddisfa tutto per superare il livello'
    ],
    pt: [
      'Desenhe uma diagonal em cada quadrado, ╲ ou ╱',
      'O número em cada ponto é a quantidade de diagonais que se encontram nele',
      'As diagonais nunca podem formar um circuito fechado; cumprir tudo conclui o nível'
    ],
    ru: [
      'В каждом квадрате проведи одну диагональ (╲ или ╱)',
      'Число на каждой точке = сколько диагоналей в ней сходится',
      'Диагонали не должны замыкаться ни в какой контур; выполни всё — пройдено'
    ],
    ja: [
      '各マスに斜線を1本ずつ引きます（╲ または ╱）',
      '点に書かれた数字は、その点に集まる斜線の本数を表します',
      '斜線が閉じたループを作ってはいけません。すべて満たせばクリアです'
    ],
    ko: [
      '각 사각형 안에 대각선을 하나 그립니다(╲ 또는 ╱)',
      '각 점 위의 숫자 = 그 점에서 만나는 대각선의 개수',
      '대각선이 닫힌 고리를 만들어서는 안 됩니다; 모든 조건을 만족하면 클리어입니다'
    ],
    ar: [
      'ارسم قطرًا واحدًا في كل مربع (╲ أو ╱)',
      'الرقم على كل نقطة = عدد الأقطار الملتقية عندها',
      'لا يجوز أن تكوّن الأقطار أي حلقة مغلقة؛ استوفِ الكل لتجتاز'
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
    ],
    it: [
      'Annerisci alcune caselle: ogni regione deve contenere esattamente il numero di caselle nere scritto nel suo angolo',
      'Le caselle nere non possono toccarsi di lato, e tutte le caselle bianche devono restare collegate',
      'In una riga o colonna una serie di caselle bianche non può attraversare più di un confine di regione'
    ],
    pt: [
      'Pinte algumas casas de preto, de modo que cada região tenha exatamente a quantidade de casas pretas indicada no canto',
      'Casas pretas não podem se tocar em cima/embaixo/lados, e todas as casas brancas precisam ficar ligadas',
      'Uma sequência de casas brancas, numa linha ou coluna, não pode atravessar mais de uma divisa de região'
    ],
    ru: [
      'Закрась клетки в чёрный: в каждой области чёрных должно быть ровно столько, сколько указано в её углу',
      'Чёрные клетки не могут соседствовать по вертикали и горизонтали; все белые клетки должны быть связаны в одно целое',
      'Непрерывная полоса белых в строке или столбце не может пересекать больше одной границы областей'
    ],
    ja: [
      'いくつかのマスを黒く塗ります。各ブロックの黒マスの数は、かどに書かれた数字と一致しなければなりません',
      '黒マスどうしが上下左右に隣り合ってはいけません。しかも白マスはすべて1つにつながっている必要があります',
      'ある行や列で続いている白マスが、ブロックの境界を2つ以上またいではいけません'
    ],
    ko: [
      '칸을 검게 칠합니다: 각 구역의 검은 칸 수가 모서리에 적힌 숫자와 같아야 합니다',
      '검은 칸끼리는 상하좌우로 인접할 수 없고, 모든 흰 칸은 하나로 이어져야 합니다',
      '한 행이나 한 열에서 연속된 흰 칸은 두 개를 넘는 구역 경계를 가로지를 수 없습니다'
    ],
    ar: [
      'سوّد بعض الخلايا بحيث يحوي كل قسم عدد الخلايا السوداء المكتوب في زاويته',
      'لا يجوز أن تتجاور الخلايا السوداء من الجوانب، وكل الخلايا البيضاء يجب أن تبقى متصلة',
      'لا يجوز لتتابع من الخلايا البيضاء في أي صف أو عمود أن يعبر أكثر من حدّ قسم واحد'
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
    ],
    it: [
      'Annerisci alcune caselle in modo che, in ogni riga e in ogni colonna, i numeri non anneriti non si ripetano',
      'Le caselle nere non possono toccarsi di lato',
      'Tutte le caselle bianche devono restare collegate; soddisfa le tre regole per superare il livello'
    ],
    pt: [
      'Pinte algumas casas de preto para que os números não pintados não se repitam em nenhuma linha nem coluna',
      'As casas pretas não podem se tocar em cima/embaixo/lados',
      'Todas as casas não pintadas precisam ficar ligadas; cumprir as três regras conclui o nível'
    ],
    ru: [
      'Закрась клетки так, чтобы незакрашенные числа в каждой строке и каждом столбце не повторялись',
      'Закрашенные клетки не могут соседствовать по вертикали и горизонтали',
      'Все незакрашенные клетки должны быть связаны в одно целое; выполни все три условия — пройдено'
    ],
    ja: [
      'いくつかのマスを黒く塗り、各行・各列で黒く塗られていない数字が重複しないようにします',
      '黒く塗ったマスどうしが上下左右に隣り合ってはいけません',
      '黒く塗られていないマスはすべて1つにつながっている必要があります。3つの条件をすべて満たせばクリアです'
    ],
    ko: [
      '칸을 검게 칠해, 각 행과 각 열에서 칠해지지 않은 숫자가 중복되지 않게 만듭니다',
      '검게 칠한 칸끼리는 상하좌우로 인접할 수 없습니다',
      '칠해지지 않은 모든 칸이 하나로 이어져야 합니다; 세 조건을 모두 만족하면 클리어입니다'
    ],
    ar: [
      'سوّد خلايا بحيث لا تتكرر الأرقام غير المسوَّدة في أي صف أو عمود',
      'لا يجوز أن تتجاور الخلايا السوداء من الجوانب',
      'وكل الخلايا غير المسوَّدة يجب أن تبقى متصلة؛ استوفِ الشروط الثلاثة لتجتاز'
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
    ],
    it: [
      'Ogni casella può essere annerita o lasciata bianca; righe e colonne si numerano da 1',
      'Il numero a sinistra della riga r è la somma dei numeri di colonna in cui la riga r ha caselle nere',
      'Il numero sopra la colonna c è la somma dei numeri di riga in cui la colonna c ha caselle nere'
    ],
    pt: [
      'Cada casa pode ser pintada de preto ou deixada em branco; linhas e colunas são numeradas a partir de 1',
      'O número à esquerda da linha r é a soma dos números das colunas em que essa linha tem casas pretas',
      'O número acima da coluna c é a soma dos números das linhas em que essa coluna tem casas pretas'
    ],
    ru: [
      'Каждую клетку можно закрасить или оставить белой, а строки и столбцы нумеруются с 1',
      'Число слева от строки r = сумма номеров столбцов с закрашенными клетками в этой строке',
      'Число над столбцом c = сумма номеров строк с закрашенными клетками в этом столбце'
    ],
    ja: [
      '各マスは黒く塗るか白のままにするかを選べます。行と列の番号はどちらも 1 から数えます',
      'r 行目の左にある数字は、その行の黒マスがある列の番号の合計です',
      'c 列目の上にある数字は、その列の黒マスがある行の番号の合計です'
    ],
    ko: [
      '각 칸을 검게 칠하거나 흰색으로 남길 수 있고, 행과 열의 번호는 1부터 셉니다',
      'r행 왼쪽의 숫자 = 이 행에서 검게 칠한 칸들의 열 번호 합',
      'c열 위쪽의 숫자 = 이 열에서 검게 칠한 칸들의 행 번호 합'
    ],
    ar: [
      'يمكنك تسويد كل خلية أو تركها بيضاء، وأرقام الصفوف والأعمدة تبدأ من ١',
      'الرقم على يسار الصف r = مجموع أرقام الأعمدة التي تحتوي خلاياه السوداء',
      'الرقم فوق العمود c = مجموع أرقام الصفوف التي تحتوي خلاياه السوداء'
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
    ],
    it: [
      'Una griglia a croce 4×4: riempi le caselle bianche con 1~9, quelle nere portano gli indizi',
      'In ogni serie orizzontale o verticale le cifre non si ripetono e la loro somma deve dare l\'indizio all\'inizio della serie',
      'Soddisfa tutte e quattro le serie per superare il livello; se finisci le mosse fallisci'
    ],
    pt: [
      'Um tabuleiro estilo palavras cruzadas 4×4: preencha as casas brancas com 1 a 9, e as pretas guardam as dicas',
      'Em cada sequência horizontal ou vertical os números não se repetem e somam a dica do início da sequência',
      'Cumprir as quatro sequências conclui o nível; se as jogadas acabarem, você falha'
    ],
    ru: [
      'Крестовое поле 4×4: белые клетки заполняются 1~9, чёрные — места для подсказок',
      'В каждой непрерывной горизонтальной или вертикальной цепочке цифры не повторяются, а сумма равна подсказке в начале цепочки',
      'Все четыре цепочки сойдутся — пройдено; кончатся ходы — провал'
    ],
    ja: [
      '4×4 のクロスワード式の盤で、白マスに 1~9 を入れ、黒マスはヒントの位置です',
      '横または縦に続く各列では数字が重複してはいけず、合計が先頭のヒントの数と一致しなければなりません',
      '4本の列をすべて満たせばクリアです。手数を使い切ると失敗です'
    ],
    ko: [
      '4×4의 십자형 판으로, 흰 칸에는 1~9를 채우고 검은 칸은 힌트 자리입니다',
      '가로 또는 세로로 이어진 각 줄 안에서 숫자가 중복될 수 없고, 합이 그 줄 첫머리의 힌트 수와 같아야 합니다',
      '네 줄이 모두 만족되면 클리어입니다; 수를 다 쓰면 실패입니다'
    ],
    ar: [
      'شبكة ٤×٤ على هيئة كلمات متقاطعة — املأ الخلايا البيضاء بأرقام ١~٩، والخلايا السوداء تحمل التلميحات',
      'داخل كل تتابع أفقي أو عمودي لا تتكرر الأرقام، ويجب أن تجمع إلى التلميح في أوله',
      'استوفِ التتابعات الأربعة كلها لتجتاز؛ وإذا نفدت الخطوات فشلت'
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
    ],
    it: [
      'Una griglia 4×4 in cui ogni riga e ogni colonna contengono 1~4 una sola volta',
      'Ogni «gabbia» dello stesso colore (un gruppo di caselle adiacenti) deve raggiungere il valore obiettivo con l\'operazione indicata nell\'angolo',
      'Una gabbia di una sola casella contiene semplicemente quel numero; soddisfa righe, colonne e ogni gabbia per superare il livello'
    ],
    pt: [
      'Um tabuleiro 4×4 em que cada linha e cada coluna tem de 1 a 4, cada número uma vez',
      'Cada «gaiola» de mesma cor (um grupo de casas vizinhas) precisa chegar ao alvo usando a operação indicada no canto',
      'Numa gaiola de uma casa só, basta o número; linhas e colunas válidas e todas as gaiolas cumpridas concluem o nível'
    ],
    ru: [
      'Поле 4×4, в каждой строке и каждом столбце 1~4 встречается по одному разу',
      'В каждой одноцветной «клетке-сетке» (группе соседних клеток) числа дают цель указанной в углу операцией',
      'Сетка из одной клетки — это само число; строки и столбцы в порядке и все сетки выполнены — пройдено'
    ],
    ja: [
      '4×4 の盤で、各行・各列に 1~4 がそれぞれ1回ずつ入ります',
      '同じ色の「ケージ」（隣り合うマスのまとまり）の数字は、左上に示された演算で目標値になるようにします',
      '1マスだけのケージはその数字がそのまま当てはまります。行と列が正しく、すべてのケージを満たせばクリアです'
    ],
    ko: [
      '4×4의 판으로, 각 행과 각 열에 1~4가 각각 한 번씩 들어갑니다',
      '각각의 같은 색 「케이지」(인접한 칸 묶음) 안의 숫자로 왼쪽 위에 표시된 연산을 해서 목표값을 만들어야 합니다',
      '한 칸짜리 케이지는 그 숫자 자체입니다; 행·열이 유효하고 모든 케이지가 만족되면 클리어입니다'
    ],
    ar: [
      'شبكة ٤×٤ يجب أن يحوي كل صف وكل عمود الأرقام ١~٤ مرة واحدة',
      'كل «قفص» ملوّن من خلايا متجاورة يجب أن يبلغ هدفه بالعملية المكتوبة في زاويته',
      'القفص ذو الخلية الواحدة يحمل الرقم نفسه؛ وحين تكون الصفوف والأعمدة سليمة وكل الأقفاص مستوفاة تجتاز'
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
    ],
    it: [
      'Il classico schema Klotski: il 2×2 Cao Cao sta in alto al centro, quattro generali in piedi sui lati, Guan Yu sdraiato in mezzo, quattro soldati a guardia del fondo',
      'Tocca un blocco per selezionarlo, poi premi un tasto di direzione per farlo scivolare nello spazio vuoto accanto, una casella alla volta',
      'Porta l\'angolo in alto a sinistra di Cao Cao sulla casella in basso al centro per superare il livello; se superi il limite di mosse fallisci'
    ],
    pt: [
      'O layout clássico do Klotski: o 2×2 de Cao Cao no alto do centro, quatro generais em pé nas laterais, Guan Yu deitado no meio e quatro soldados guardando a base',
      'Toque num bloco para selecioná-lo e depois numa tecla de direção para deslizá-lo para a casa vazia vizinha, uma casa por vez',
      'Levar o canto superior esquerdo de Cao Cao até a casa vazia no centro da base conclui o nível; passar do limite de jogadas e você falha'
    ],
    ru: [
      'Классическая раскладка «Хэн дао ли ма»: Цао Цао 2×2 сверху в середине, четыре полководца стоят по бокам, Гуань Юй лежит поперёк в середине, четыре пешки держат низ',
      'Нажми на блок, чтобы выбрать его, потом на стрелку, чтобы сдвинуть в соседнюю пустую клетку (по одной за раз)',
      'Доведи левый верхний угол Цао Цао до самой нижней средней клетки — пройдено; переберёшь лимит ходов — провал'
    ],
    ja: [
      '定番の「横刀立馬」の配置です。曹操 2×2 が上の中央に、4人の大将が両側に縦に並び、関羽が中央に横たわり、4人の兵が下を守っています',
      'ブロックを1つタップして選び、方向キーを押して隣の空きマスへ1マスずつ動かします',
      '曹操の左上の角がいちばん下の中央のマスまで来ればクリアです。手数が上限を超えると失敗です'
    ],
    ko: [
      '고전적인 「횡도임마」 배치입니다: 조조 2×2가 위쪽 가운데, 네 장수가 양옆에 세로로, 관우가 가운데에 가로로, 네 병사가 바닥을 지킵니다',
      '블록 하나를 탭해 선택한 뒤 방향 키를 탭해 인접한 빈칸으로 밀어 넣습니다(한 번에 한 칸)',
      '조조의 왼쪽 위 모서리가 맨 아래 가운데 칸에 도달하면 클리어입니다; 수가 상한을 넘으면 실패입니다'
    ],
    ar: [
      'توزيعة كلوتسكي الكلاسيكية: تساو تساو ٢×٢ في أعلى الوسط، وأربعة جنرالات تنتصب على الجانبين، وغوان يو مستلقٍ في الوسط، وأربعة جنود يحرسون الأسفل',
      'اضغط مكعبًا لتحديده، ثم اضغط مفتاح اتجاه لدفعه إلى الفراغ المجاور (خطوة واحدة في المرة)',
      'حرّك الزاوية اليسرى العليا لتساو تساو إلى الخانة الوسطى في الأسفل لتجتاز؛ وإذا تجاوزت حدّ الخطوات فشلت'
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
    ],
    it: [
      'Ogni casella può essere annerita o lasciata bianca; le caselle con un numero sono sempre bianche',
      'Il numero indica quante caselle nere si vedono da quella casella nelle quattro direzioni, fermandosi alla prima nera',
      'Due caselle nere non possono toccarsi di lato, e tutte le caselle bianche devono restare collegate'
    ],
    pt: [
      'Cada casa pode ser pintada de preto ou deixada em branco; casa com número é sempre branca',
      'O número conta as casas pretas visíveis a partir dessa casa nas quatro direções, parando na primeira casa preta',
      'Duas casas pretas não podem se tocar em cima/embaixo/lados, e todas as casas brancas precisam ficar ligadas'
    ],
    ru: [
      'Каждую клетку можно закрасить или оставить белой; клетка с числом всегда белая',
      'Число = сколько чёрных клеток видно из этой клетки по вертикали и горизонтали (взгляд останавливается на первой чёрной)',
      'Две чёрные клетки не могут соседствовать по вертикали и горизонтали, и все белые должны быть связаны в одно целое'
    ],
    ja: [
      '各マスは黒く塗るか白のままにできます。数字のあるマスは必ず白マスです',
      '数字は、そのマスから上下左右を見たときに見える黒マスの数です（最初の黒マスに当たったところで止まります）',
      '2つの黒マスが上下左右に隣り合ってはいけません。しかも白マスはすべて1つにつながっている必要があります'
    ],
    ko: [
      '각 칸을 검게 칠하거나 흰색으로 남길 수 있습니다; 숫자가 적힌 칸은 반드시 흰 칸입니다',
      '숫자 = 이 칸에서 상하좌우로 보았을 때 보이는 검은 칸의 수입니다(시야가 첫 번째 검은 칸에서 멈춥니다)',
      '두 검은 칸은 상하좌우로 인접할 수 없고, 모든 흰 칸은 하나로 이어져야 합니다'
    ],
    ar: [
      'يمكنك تسويد كل خلية أو تركها بيضاء؛ والخلايا التي تحمل رقمًا بيضاء دائمًا',
      'الرقم = عدد الخلايا السوداء المرئية من هذه الخلية في الاتجاهات الأربعة (ينتهي النظر عند أول خلية سوداء)',
      'لا يجوز أن تتجاور خليتان سوداوان من الجوانب، وكل الخلايا البيضاء يجب أن تبقى متصلة'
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
    ],
    it: [
      'Sul mare sono sparsi scogli 🪨 e navi 🚢: metti i fari 💡 nelle caselle d\'acqua vuote',
      'Ogni nave deve essere illuminata da almeno un faro, il cui raggio corre dritto finché uno scoglio non lo blocca',
      'Due fari non possono vedersi; illumina tutte le navi con fari che non si vedono mai per superare il livello'
    ],
    pt: [
      'Recifes 🪨 e navios 🚢 se espalham pelo mar: coloque faróis 💡 nas casas de água vazias',
      'Cada navio precisa ser iluminado por pelo menos um farol, cujo feixe corre em linha reta até bater num recife',
      'Dois faróis não podem se ver; iluminar todos os navios com faróis que nunca se cruzam conclui o nível'
    ],
    ru: [
      'По морю разбросаны рифы 🪨 и корабли 🚢 — расставь маяки 💡 в пустых клетках воды',
      'Каждый корабль должен освещаться хотя бы одним маяком (луч идёт прямо по вертикали и горизонтали и упирается в риф)',
      'Два маяка не могут освещать друг друга; освети все корабли, чтобы маяки не видели друг друга, — пройдено'
    ],
    ja: [
      '海に岩 🪨 と船 🚢 が点在していて、空いた水面のマスに灯台 💡 を置いていきます',
      'すべての船は少なくとも1つの灯台に照らされている必要があります（光は上下左右にまっすぐ進み、岩に当たると遮られます）',
      '2つの灯台が互いに照らし合ってはいけません。すべての船が照らされ、灯台どうしが照らし合っていなければクリアです'
    ],
    ko: [
      '바다 위에 암초 🪨와 배 🚢가 흩어져 있고, 빈 물칸에 등대 💡를 놓아야 합니다',
      '모든 배는 등대 하나 이상의 빛을 받아야 합니다(빛은 상하좌우로 곧게 나아가며 암초에 막힙니다)',
      '두 등대는 서로를 비출 수 없습니다; 배가 모두 밝혀지고 등대끼리 비추지 않으면 클리어입니다'
    ],
    ar: [
      'الشعاب 🪨 والسفن 🚢 منتشرة على البحر — ضع منارات 💡 في خلايا الماء الفارغة',
      'كل سفينة يجب أن يضيئها منارة واحدة على الأقل، وضوء المنارة يمضي مستقيمًا حتى يحجبه شعب',
      'لا يجوز أن ترى منارتان بعضهما؛ أضِئ كل السفن بمنارات لا تلتقي لتجتاز'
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
    ],
    it: [
      'Su un tabellone 5×5 toccare una casella commuta tra acceso e spento lei e le quattro adiacenti',
      'Ogni tocco inverte esattamente quelle cinque caselle, senza eccezioni',
      'Spegni tutto per superare il livello; se finisci le mosse fallisci'
    ],
    pt: [
      'Num tabuleiro 5×5, tocar numa casa alterna entre acesa e apagada ela mesma e as quatro casas vizinhas',
      'Cada toque vira exatamente essas cinco casas ao mesmo tempo, sem exceção',
      'Apagar tudo conclui o nível; se as jogadas acabarem, você falha'
    ],
    ru: [
      'Световое поле 5×5: нажатие на клетку переключает её и четыре соседние — «горит ↔ погасло»',
      'Каждое нажатие переключает ровно эти пять клеток, без исключений',
      'Погаси всё поле — пройдено; кончатся ходы — провал'
    ],
    ja: [
      '5×5 のライト盤で、1つのマスをタップすると、そのマスと上下左右の4マスがまとめて「点灯 ↔ 消灯」と切り替わります',
      'タップするたびに、この5マスが例外なく同時に切り替わります',
      '盤面全体を消灯すればクリアです。手数を使い切ると失敗です'
    ],
    ko: [
      '5×5의 램프판으로, 한 칸을 탭하면 그 칸과 상하좌우 네 칸이 함께 「켜짐 ↔ 꺼짐」으로 뒤집힙니다',
      '한 번 탭할 때마다 이 다섯 칸이 동시에 뒤집히며, 예외는 없습니다',
      '판 전체가 꺼지면 클리어입니다; 수를 다 쓰면 실패입니다'
    ],
    ar: [
      'على لوح ٥×٥، الضغط على خلية يقلبها هي وجيرانها الأربعة بين «مضيء ↔ مطفأ»',
      'كل ضغطة تقلب هذه الخلايا الخمس معًا، بلا استثناء',
      'أطفئ اللوح كله لتجتاز؛ وإذا نفدت الخطوات فشلت'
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
    ],
    it: [
      'Il tabellone è tagliato in 8 coppie orizzontali adiacenti: ogni coppia è una calamita con i suoi due poli',
      'Ogni calamita deve avere un polo ＋ e un polo －, mai due poli uguali',
      'La colonna più a destra conta i poli ＋ di quella riga, la riga in fondo conta i poli ＋ di quella colonna'
    ],
    pt: [
      'O tabuleiro é cortado em 8 pares horizontais vizinhos, e cada par forma os dois polos de um ímã',
      'Cada ímã tem de ter um polo positivo ＋ e um polo negativo －, nunca dois iguais',
      'A coluna da direita conta os polos ＋ daquela linha, e a linha de baixo conta os polos ＋ daquela coluna'
    ],
    ru: [
      'Поле разрезано на 8 пар горизонтально соседних клеток, каждая пара — два полюса одного магнита',
      'У каждого магнита один конец ＋, другой －, одинаковых полюсов быть не может',
      'Числа в самом правом столбце = сколько ＋ в этой строке, числа в самой нижней строке = сколько ＋ в этом столбце'
    ],
    ja: [
      '盤面は横に隣り合う2マスずつ8組に区切られ、各組が1つの磁石の両端になります',
      'どの磁石も片端が ＋、もう片端が － でなければならず、両端が同じ極になってはいけません',
      'いちばん右の列の数字はその行の ＋ の個数、いちばん下の行の数字はその列の ＋ の個数です'
    ],
    ko: [
      '보드는 가로로 인접한 두 칸씩 8개의 묶음으로 나뉘며, 각 묶음이 자석 하나의 양 끝입니다',
      '각 자석은 한쪽 끝이 양극 ＋, 다른 쪽 끝이 음극 －여야 하며, 양 끝이 같은 극일 수 없습니다',
      '가장 오른쪽 열의 숫자 = 그 행의 양극 개수, 가장 아래 행의 숫자 = 그 열의 양극 개수'
    ],
    ar: [
      'اللوح مقسوم إلى ٨ أزواج أفقية متجاورة، كل زوج هو قطبا مغناطيس واحد',
      'كل مغناطيس يجب أن يكون أحد طرفيه ＋ والآخر －، ولا يجوز أن يتساوى طرفاه',
      'رقم العمود الأخير على اليمين = عدد الأقطاب الموجبة في هذا الصف، ورقم الصف الأخير في الأسفل = عدد الأقطاب الموجبة في هذا العمود'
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
    ],
    it: [
      'Traccia un unico anello chiuso che passi per tutti i cerchi, senza incroci né autointersezioni',
      'Sul cerchio nero ⚫ l\'anello deve girare (le due caselle vicine stanno su direzioni perpendicolari)',
      'Sul cerchio bianco ⚪ deve andare dritto (le due caselle vicine sulla stessa linea); chiudi l\'anello rispettando tutte le regole dei cerchi per superare il livello'
    ],
    pt: [
      'Passe um único circuito fechado por todos os círculos, sem cruzamentos nem autointerseções',
      'No círculo ⚫ preto o circuito tem de virar, com as duas casas vizinhas perpendiculares entre si',
      'No círculo ⚪ branco ele tem de seguir reto; fechar o circuito com todas as regras dos círculos cumpridas conclui o nível'
    ],
    ru: [
      'Проведи одну замкнутую петлю без пересечений и самопересечений через все кружки',
      'В чёрном кружке ⚫ петля обязана повернуть (две соседние клетки перпендикулярны)',
      'В белом кружке ⚪ она идёт прямо (две соседние клетки на одной линии); замкни петлю и выполни все правила кружков — пройдено'
    ],
    ja: [
      '交差も自己交差もしない1本の閉じたループで、すべての丸を通ります',
      '⚫ の黒丸では必ず曲がります（前後の2マスはその丸の垂直方向にあります）',
      '⚪ の白丸では必ずまっすぐ進みます（前後の2マスは同じ直線上にあります）。ループが閉じ、すべての丸の条件を満たせばクリアです'
    ],
    ko: [
      '교차하지도 자기 자신과 겹치지도 않는 하나의 닫힌 고리로 모든 원을 지나야 합니다',
      '⚫ 검은 원에서는 반드시 꺾어야 합니다(앞뒤 두 칸이 그 원의 수직 방향에 있습니다)',
      '⚪ 흰 원에서는 반드시 직진해야 합니다(앞뒤 두 칸이 같은 직선 위에 있습니다); 고리가 닫히고 모든 원의 규칙이 만족되면 클리어입니다'
    ],
    ar: [
      'مرّر حلقة مغلقة واحدة عبر كل الدوائر — بلا تقاطع ولا تقاطع ذاتي',
      'عند الدائرة السوداء ⚫ يجب أن تنحني الحلقة (الخليتان قبلها وبعدها في اتجاهين متعامدين)',
      'وعند الدائرة البيضاء ⚪ يجب أن تمضي مستقيمة (الخليتان قبلها وبعدها على خط واحد)؛ وأغلق الحلقة مع تحقّق قواعد كل الدوائر لتجتاز'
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
    ],
    it: [
      'Vai dall\'angolo in alto a sinistra al 🏁 in basso a destra muovendoti solo su, giù, a sinistra o a destra, senza tornare indietro',
      'Le cifre di ogni casella che attraversi si sommano lungo il percorso',
      'Quando arrivi il totale deve essere esattamente il numero obiettivo; sforare, finire le mosse o arrivare con la somma sbagliata significa fallire'
    ],
    pt: [
      'Vá do canto superior esquerdo até o 🏁 no canto inferior direito, andando só para cima, para baixo, para a esquerda ou para a direita, sem voltar pelo caminho',
      'Os números das casas por onde você passa vão sendo somados',
      'Na chegada a soma total tem de ser exatamente o número-alvo; passar do alvo, ficar sem jogadas ou chegar com a soma errada contam como falha'
    ],
    ru: [
      'Пройди из левого верхнего угла в правый нижний 🏁, двигаясь только вверх-вниз-влево-вправо и не возвращаясь назад',
      'Числа всех пройденных клеток складываются по пути',
      'Придя к финишу, сумма пути должна точно равняться цели; перебор, кончившиеся ходы или финиш с неверной суммой — провал'
    ],
    ja: [
      '左上の角から右下の 🏁 まで、上下左右にだけ進み、来た道を戻ってはいけません',
      '通ったマスの数字はすべて足されていきます',
      'ゴールに着いたとき、経路の合計がちょうど目標の数でなければなりません。途中で超えても、手数を使い切っても、ゴールしても合計が違えば失敗です'
    ],
    ko: [
      '왼쪽 위에서 오른쪽 아래 🏁까지 가는데, 상하좌우로만 움직일 수 있고 지나온 길로 되돌아갈 수 없습니다',
      '지나간 칸의 숫자는 모두 더해집니다',
      '도착했을 때 경로 합이 정확히 목표 수와 같아야 합니다; 도중에 넘어서거나, 수를 다 쓰거나, 도착했는데 합이 맞지 않으면 모두 실패입니다'
    ],
    ar: [
      'انتقل من الزاوية اليسرى في الأعلى إلى 🏁 في الزاوية اليمنى السفلى، بالتحرك أعلى أو أسفل أو يسارًا أو يمينًا فقط، ولا تعُد على خطواتك',
      'تُجمع أرقام كل خلية تمرّ بها',
      'عند بلوغ النهاية يجب أن يساوي المجموع الكلي الهدف بالضبط؛ فتجاوز الهدف أو نفاد الخطوات أو الوصول بمجموع خاطئ كلها فشل'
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
    ],
    it: [
      'Ogni numero dà origine a un\'isola la cui dimensione deve essere esattamente quel numero',
      'Tutte le altre caselle vengono annerite, e le caselle nere devono formare un unico muro collegato',
      'Il muro non può mai contenere un blocco pieno 2×2; con 3 errori irreversibili fallisci'
    ],
    pt: [
      'Cada número é uma «ilha», e a quantidade de casas da ilha tem de ser exatamente esse número',
      'As outras casas são pintadas de preto, e todas as casas pretas precisam formar um único muro ligado',
      'O muro não pode conter nenhum bloco 2×2 todo preto; 3 erros irreversíveis e você falha'
    ],
    ru: [
      'Каждое число — это «остров», и его размер в клетках должен точно равняться этому числу',
      'Остальные клетки закрашиваются в чёрный, и все чёрные должны сложиться в одну сплошную стену',
      'В стене не может быть сплошного блока 2×2; 3 необратимые ошибки — провал'
    ],
    ja: [
      '各数字は1つの「島」で、島のマス数はその数字とちょうど同じでなければなりません',
      '残りのマスは黒く塗り、黒マス全体が1つながりの壁になるようにします',
      '壁のなかに 2×2 の黒マスの塊が出てはいけません。取り返しのつかないミスが 3回になると失敗です'
    ],
    ko: [
      '각 숫자가 하나의 「섬」이며, 섬의 칸 수는 그 숫자와 정확히 같아야 합니다',
      '나머지 칸을 검게 칠하고, 검은 칸 전체가 하나의 벽으로 이어져야 합니다',
      '벽 안에 2×2짜리 검은 덩어리가 생기면 안 됩니다; 돌이킬 수 없는 실수를 3번 하면 실패입니다'
    ],
    ar: [
      'كل رقم بذرة «جزيرة» يجب أن يساوي عدد خلاياها ذلك الرقم بالضبط',
      'تُسوَّد بقية الخلايا، وكل الخلايا السوداء يجب أن تتصل في جدار واحد',
      'لا يجوز أن يحتوي الجدار كتلة ٢×٢ سوداء كاملة؛ وثلاث أخطاء غير قابلة للتراجع تعني الفشل'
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
    ],
    it: [
      'Ogni regione contiene esattamente 2 caselle nere',
      'Tutte le caselle nere devono abbinarsi in domino, ogni coppia adiacente in orizzontale o in verticale',
      '2 caselle nere in ciascuna delle 4 regioni, tutte in coppie: così superi il livello; con 5 piazzamenti illegali fallisci'
    ],
    pt: [
      'Cada região recebe exatamente 2 casas pretas',
      'Todas as casas pretas precisam formar pares de dominó (cada par vizinho na horizontal ou na vertical)',
      '2 casas pretas em cada uma das 4 regiões, todas em par, conclui o nível; 5 colocações ilegais e você falha'
    ],
    ru: [
      'В каждой области ровно 2 чёрные клетки',
      'Все чёрные клетки должны разбиться на пары-домино (в каждой паре клетки соседствуют по вертикали или горизонтали)',
      '4 области по 2 чёрные клетки и все чёрные в парах — пройдено; 5 недопустимых ходов — провал'
    ],
    ja: [
      '各ブロックにちょうど2つずつ黒マスを置きます',
      '黒マスはすべて2つ1組のドミノになり（各組は横か縦に隣り合います）、余りが出てはいけません',
      '4つのブロックにそれぞれ2つずつ黒マスがあり、黒マスがすべて組になっていればクリアです。不正な配置が 5回になると失敗です'
    ],
    ko: [
      '각 구역에 검은 칸을 정확히 2개씩 놓습니다',
      '모든 검은 칸은 둘씩 짝을 이뤄 도미노가 되어야 합니다(각 쌍이 가로 또는 세로로 인접합니다)',
      '4개 구역에 각각 검은 칸 2개씩, 검은 칸이 모두 짝을 이루면 클리어입니다; 잘못 둔 수가 5번 쌓이면 실패입니다'
    ],
    ar: [
      'في كل منطقة خليتان سوداوان بالضبط',
      'كل الخلايا السوداء يجب أن تتزاوج في قطع دومينو (كل زوج متجاور أفقيًا أو عموديًا)',
      'خليتان سوداوان في كل منطقة من المناطق الأربع مع تزاوجها كلها يجتز الجولة؛ وخمسة أوضاع غير قانونية تعني الفشل'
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
    ],
    it: [
      'Taglia tutto il tabellone in rettangoli',
      'Ogni rettangolo deve contenere esattamente un numero, e il suo numero di caselle deve essere esattamente quel numero',
      'Copri tutte le 25 caselle con rettangoli legali per superare il livello; con 3 tentativi illegali fallisci'
    ],
    pt: [
      'Corte o tabuleiro inteiro em retângulos',
      'Cada retângulo tem exatamente um número, e a quantidade de casas do retângulo tem de ser igual a esse número',
      'Cobrir as 25 casas com retângulos válidos conclui o nível; 3 tentativas ilegais e você falha'
    ],
    ru: [
      'Разрежь всё поле на несколько прямоугольников',
      'В каждом прямоугольнике ровно одно число, и число клеток в прямоугольнике равно этому числу',
      'Все 25 клеток покрыты допустимыми прямоугольниками — пройдено; 3 недопустимые попытки — провал'
    ],
    ja: [
      '盤面全体をいくつかの長方形に切り分けます',
      '各長方形にはちょうど1つ数字が入り、長方形のマス数はその数字と同じでなければなりません',
      '25マスすべてが正しい長方形で覆われればクリアです。不正な試みが 3回になると失敗です'
    ],
    ko: [
      '판 전체를 여러 개의 직사각형으로 나눕니다',
      '각 직사각형 안에는 숫자가 정확히 하나 있어야 하고, 직사각형의 칸 수가 그 숫자와 같아야 합니다',
      '25칸이 모두 올바른 직사각형으로 덮이면 클리어입니다; 잘못된 시도가 3번 쌓이면 실패입니다'
    ],
    ar: [
      'اقطع اللوح كله إلى مستطيلات',
      'كل مستطيل يجب أن يحوي رقمًا واحدًا بالضبط، وأن يساوي عدد خلاياه ذلك الرقم',
      'غطِّ الخلايا الـ ٢٥ كلها بمستطيلات قانونية لتجتاز؛ وثلاث محاولات غير قانونية تعني الفشل'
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
    ],
    it: [
      'Una griglia 6×6 che usa A~F al posto delle cifre, con riquadri 3×2',
      'Tocca una casella e poi una lettera qui sotto per riempirla; ✕ per cancellare',
      'Riempi tutte le 36 caselle senza ripetizioni in ogni riga, colonna e riquadro per superare il livello; con 5 errori fallisci'
    ],
    pt: [
      'Um tabuleiro 6×6 com as letras A a F no lugar dos números, em blocos de 3 linhas × 2 colunas',
      'Toque numa casa e depois numa letra embaixo para preencher; toque em ✕ para apagar',
      'Preencher as 36 casas sem repetir em nenhuma linha, coluna ou bloco conclui o nível; 5 erros e você falha'
    ],
    ru: [
      'Поле 6×6, вместо цифр буквы A~F, блок — 3 строки × 2 столбца',
      'Нажми на клетку, потом на букву внизу, чтобы вписать, или на «✕», чтобы стереть',
      'Все 36 клеток заполнены без повторов в строках, столбцах и блоках — пройдено; 5 ошибок — провал'
    ],
    ja: [
      '6×6 の盤で、数字の代わりに A~F を使います。3行 × 2列で1つのブロックです',
      '空きマスをタップして選び、下の A~F をタップして入れます。「✕」をタップすると消せます',
      '36マスすべてを埋め、行・列・ブロックのどこにも重複がなければクリアです。5回まちがえると失敗です'
    ],
    ko: [
      '6×6의 판으로, 숫자 대신 A~F를 쓰며 3행 × 2열이 한 구역입니다',
      '빈칸을 탭해 선택한 뒤 아래의 A~F를 탭해 채우고, 「✕」를 탭하면 지워집니다',
      '36칸이 모두 채워지고 행·열·구역에 중복이 없으면 클리어입니다; 실수를 5번 하면 실패입니다'
    ],
    ar: [
      'شبكة ٦×٦ تستخدم A~F بدلًا من الأرقام، والمربع ٣ صفوف × ٢ عمود',
      'اضغط خانة ثم اضغط حرفًا من A~F أسفل لتكتبه، و«✕» للمسح',
      'املأ الخلايا الـ ٣٦ بلا تكرار في أي صف أو عمود أو مربع لتجتاز؛ وخمس أخطاء تعني الفشل'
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
    ],
    it: [
      'Un tabellone più grande 7×7 con 11 isole: stesse regole di «Ponti», solo più fitto',
      'Si collegano solo isole sulla stessa riga o colonna con niente in mezzo; al massimo 2 ponti per coppia, mai incrociati',
      'Il numero su un\'isola deve essere il suo numero di ponti; soddisfa tutti i numeri e tieni tutte le isole collegate per superare il livello'
    ],
    pt: [
      'Um tabuleiro maior 7×7 com 11 ilhas: as regras são as de «Pontes», só que mais densas',
      'Só se ligam ilhas na mesma linha ou coluna, sem outra no meio; no máximo 2 pontes por par, e elas não se cruzam',
      'O número de uma ilha é igual às pontes que chegam nela; cumprir tudo e manter todas as ilhas ligadas conclui o nível'
    ],
    ru: [
      'Большое поле 7×7 и 11 островов; правила как в «Мостах», только плотнее',
      'Соединять можно только острова в одной строке или одном столбце без других островов между ними; между двумя островами не больше 2 мостов, и мосты не пересекаются',
      'Число на острове = количество мостов к нему; выполни все числа и свяжи все острова в одно целое — пройдено'
    ],
    ja: [
      '7×7 の大きな盤に島が 11 あります。ルールは「橋」と同じで、ただ密度が高いだけです',
      '同じ行か同じ列にあり、あいだに別の島がないものどうししか結べません。2つの島のあいだの橋は最大 2本で、橋は交差しません',
      '島の数字はそこにつながる橋の本数です。すべて満たし、すべての島が1つにつながればクリアです'
    ],
    ko: [
      '7×7의 큰 보드에 섬이 11개 있으며, 규칙은 「다리 놓기」와 같고 배치가 더 빽빽할 뿐입니다',
      '같은 행이나 같은 열에 있고 중간에 다른 섬이 없어야 이을 수 있습니다; 두 섬 사이에는 다리를 최대 2개까지 놓을 수 있고, 다리는 교차하지 않습니다',
      '섬에 적힌 숫자 = 그 섬에 이어진 다리 수입니다; 모두 만족되고 모든 섬이 하나로 이어지면 클리어입니다'
    ],
    ar: [
      'لوح أكبر ٧×٧ فيه ١١ جزيرة، والقواعد كقواعد «الجسور» لكنه أكثف',
      'لا يوصل إلا بين جزيرتين تتشاركان صفًا أو عمودًا دون شيء بينهما؛ وبين كل زوج جسرَان على الأكثر، ولا تتقاطع الجسور',
      'رقم الجزيرة = عدد جسورها؛ استوفِ الكل واجعل الجزر كلها متصلةً لتجتاز'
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
    ],
    it: [
      'Riempi ogni casella vuota con un numero',
      'Un blocco collegato di numeri uguali deve contenere esattamente quel numero di caselle',
      'Per esempio un 4 può stare solo dentro un blocco di 4 caselle collegate'
    ],
    pt: [
      'Preencha todas as casas vazias com um número',
      'Um bloco ligado de números iguais tem de ter exatamente aquela quantidade de casas',
      'Por exemplo, um 4 só pode estar dentro de um bloco de 4 casas ligadas'
    ],
    ru: [
      'Заполни все пустые клетки числами',
      'В связной группе одинаковых чисел клеток должно быть ровно столько, какое это число',
      'Например, число 4 может стоять только в группе из 4 связанных клеток'
    ],
    ja: [
      '空いているマスすべてに数字を入れます',
      '同じ数字がつながった塊は、そのマス数が数字とちょうど同じでなければなりません',
      'たとえば 4 は、4マスがつながった塊のなかにしか置けません'
    ],
    ko: [
      '빈칸을 모두 숫자로 채웁니다',
      '같은 숫자로 이어진 덩어리의 칸 수는 그 숫자와 정확히 같아야 합니다',
      '예를 들어 숫자 4는 4칸이 이어진 한 덩어리에만 나올 수 있습니다'
    ],
    ar: [
      'املأ كل خلية فارغة برقم',
      'كتلة متصلة من أرقام متطابقة يجب أن يساوي عدد خلاياها ذلك الرقم',
      'مثلًا لا يوجد الرقم ٤ إلا داخل كتلة من ٤ خلايا متصلة'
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
    ],
    it: [
      'Versione avanzata 8×8 di Hitori, con le stesse regole del tabellone 5×5',
      'Dopo aver annerito, i numeri rimasti in ogni riga e in ogni colonna devono essere tutti diversi',
      'Le caselle nere non possono toccarsi di lato, e tutte le caselle bianche devono restare collegate'
    ],
    pt: [
      'Versão avançada do Hitori, num tabuleiro 8×8, com as mesmas regras do 5×5',
      'Depois de pintar, os números restantes não podem se repetir em nenhuma linha nem coluna',
      'Casas pretas não podem se tocar em cima/embaixo/lados, e todas as casas brancas precisam ficar ligadas'
    ],
    ru: [
      'Продвинутая версия «Хитори» на 8×8, правила те же, что на поле 5×5',
      'После закрашивания незакрашенные числа в каждой строке и каждом столбце не повторяются',
      'Закрашенные клетки не могут соседствовать по вертикали и горизонтали, а все белые должны быть связаны в одно целое'
    ],
    ja: [
      '8×8 の上級版「ひとりにしてくれ」です。ルールは 5×5 と同じです',
      '黒く塗ったあと、各行・各列で黒く塗られていない数字が重複しないようにします',
      '黒マスどうしが上下左右に隣り合ってはいけません。しかも白マスはすべて1つにつながっている必要があります'
    ],
    ko: [
      '8×8의 심화판 「숫자 하나 지우기」로, 규칙은 5×5와 같습니다',
      '칠하고 나면 각 행과 각 열에서 칠해지지 않은 숫자가 중복되지 않아야 합니다',
      '검은 칸끼리는 상하좌우로 인접할 수 없고, 모든 흰 칸은 하나로 이어져야 합니다'
    ],
    ar: [
      'نسخة متقدمة ٨×٨ من «هيتوري»، والقواعد كما في ٥×٥',
      'بعد التسويد لا تتكرر الأرقام المتبقية في أي صف أو عمود',
      'لا يجوز أن تتجاور الخلايا السوداء من الجوانب، وكل الخلايا البيضاء يجب أن تبقى متصلة'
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
    ],
    it: [
      'Una griglia 4×4 con dentro numeri o operatori (＋ － ×)',
      'Parti da una casella qualsiasi e tocca le caselle vicine una dopo l\'altra per costruire un percorso',
      'Il percorso deve alternarsi strettamente: numero → operatore → numero → … → numero'
    ],
    pt: [
      'Num tabuleiro 4×4 há números ou operadores (＋ － ×)',
      'Comece em qualquer casa e toque em casas vizinhas em sequência para montar um caminho',
      'O caminho precisa alternar: número → operador → número → … → número'
    ],
    ru: [
      'В клетках 4×4 стоят числа или операторы (＋ － ×)',
      'Начни с любой клетки и нажимай соседние клетки подряд, выстраивая путь',
      'Путь должен строго чередоваться: число → оператор → число → … → число'
    ],
    ja: [
      '4×4 のマスには数字か演算子（＋ － ×）が入っています',
      'どこかのマスから始めて、隣り合うマスを順にタップして経路を作ります',
      '経路は「数字 → 演算子 → 数字 → … → 数字」の順で交互になっていなければなりません'
    ],
    ko: [
      '4×4의 칸에 숫자나 연산자(＋ － ×)가 들어 있습니다',
      '아무 칸에서나 출발해 인접한 칸을 차례로 탭하며 경로를 만듭니다',
      '경로는 「숫자 → 연산자 → 숫자 → … → 숫자」처럼 번갈아 이어져야 합니다'
    ],
    ar: [
      'شبكة ٤×٤ تحوي أرقامًا أو عمليات (＋ － ×)',
      'ابدأ من أي خلية، ثم اضغط الخلايا المجاورة واحدةً بعد الأخرى لتبني مسارًا',
      'المسار يجب أن يتناوب تمامًا: رقم → عملية → رقم → … → رقم'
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
    ],
    it: [
      'Una griglia 5×5 con gli indizi numerici in cima e a sinistra',
      'Un indizio dà le lunghezze delle serie consecutive riempite in quella linea (per esempio «2 1» = due piene, uno spazio, poi una)',
      'Soddisfa ogni indizio per far comparire il disegno e superare il livello; con 3 riempimenti sbagliati fallisci'
    ],
    pt: [
      'Um tabuleiro 5×5 com dicas numéricas no topo e à esquerda',
      'Cada dica dá o tamanho dos trechos seguidos de casas pintadas naquela linha (por exemplo, «2 1» = 2 casas pintadas, um espaço e depois 1 casa)',
      'Cumprir todas as dicas e revelar o desenho conclui o nível; 3 pinturas erradas e você falha'
    ],
    ru: [
      'Поле 5×5, слева и сверху даны числовые подсказки',
      'Подсказка — длины подряд закрашенных отрезков в этой строке или столбце (например «2 1» = сначала 2 клетки, пропуск, потом 1)',
      'Выполни все подсказки строк и столбцов и прояви картинку — пройдено; 3 неверных закрашивания — провал'
    ],
    ja: [
      '5×5 のマスで、各行の左と各列の上に数字のヒントが出ます',
      'ヒントはその行・列で連続して黒く塗る長さを表します（たとえば「2 1」は 2マス塗って空けて 1マス塗るという意味です）',
      '行と列のヒントをすべて満たして絵が浮かび上がればクリアです。まちがえて塗った回数が 3回になると失敗です'
    ],
    ko: [
      '5×5의 칸으로, 행 첫머리와 열 첫머리에 숫자 단서가 주어집니다',
      '단서는 그 행/열에서 연속으로 칠해지는 구간의 길이입니다(예: 「2 1」= 먼저 2칸 칠하고, 띄운 뒤, 다시 1칸 칠하기)',
      '행·열 단서를 모두 만족하며 그림이 완성되면 클리어입니다; 잘못 칠한 것이 3번 쌓이면 실패입니다'
    ],
    ar: [
      'شبكة ٥×٥ مع تلميحات رقمية أعلى الأعمدة وعلى يسار الصفوف',
      'التلميح يعطي أطوال المقاطع المسوَّدة المتتالية في ذلك الخط (مثل «٢ ١» = خليتان مسوَّدتان، ففراغ، ثم خلية واحدة)',
      'استوفِ كل التلميحات لتكشف الصورة وتجتاز؛ وثلاث تلوينات خاطئة تعني الفشل'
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
    ],
    it: [
      'Un labirinto 7×7: vai dall\'angolo in alto a sinistra a quello in basso a destra',
      'Tocca le caselle vicine per avanzare passo passo',
      'Raggiungi il traguardo per superare il livello; se superi il limite di mosse fallisci'
    ],
    pt: [
      'Um labirinto 7×7: vá do canto superior esquerdo até o canto inferior direito',
      'Toque em casas vizinhas para andar passo a passo',
      'Chegar ao fim conclui o nível; passar do limite de jogadas e você falha'
    ],
    ru: [
      'Лабиринт 7×7 — пройди из левого верхнего угла в правый нижний',
      'Нажимай соседние клетки и двигайся шаг за шагом',
      'Дойди до финиша — пройдено; переберёшь лимит ходов — провал'
    ],
    ja: [
      '7×7 の迷路を、左上の角から右下の角まで進みます',
      '隣り合うマスをタップして1歩ずつ進みます',
      'ゴールまでたどり着けばクリアです。手数が上限を超えると失敗です'
    ],
    ko: [
      '7×7의 미로에서 왼쪽 위에서 오른쪽 아래로 갑니다',
      '인접한 칸을 탭해 한 걸음씩 이동합니다',
      '도착점에 닿으면 클리어입니다; 수가 상한을 넘으면 실패입니다'
    ],
    ar: [
      'متاهة ٧×٧ — انتقل من الزاوية اليسرى في الأعلى إلى الزاوية اليمنى في الأسفل',
      'اضغط الخلايا المجاورة لتتقدم خطوةً بخطوة',
      'بلوغ النهاية يجتز الجولة؛ وإذا تجاوزت حدّ الخطوات فشلت'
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
    ],
    it: [
      'Sul tabellone 5×5 ci sono 4 coppie di estremità dello stesso colore',
      'Collega con una linea le due estremità di ogni coppia',
      'Le linee non possono condividere caselle (niente incroci): collega tutte e 4 le coppie per superare il livello'
    ],
    pt: [
      'Num tabuleiro 5×5 há 4 pares de pontas da mesma cor',
      'Ligue as duas pontas de cada par com uma linha',
      'As linhas não podem compartilhar casas (sem cruzamentos); ligar os 4 pares conclui o nível'
    ],
    ru: [
      'На поле 5×5 стоят 4 пары концов одного цвета',
      'Соедини концы каждой пары линией',
      'Линии не могут делить клетки (пересекаться); соедини все 4 пары — пройдено'
    ],
    ja: [
      '5×5 の盤に同じ色の端点が4組あります',
      '各組の両端を線でつなぎます',
      '線は同じマスを共有してはいけません（交差できません）。4組すべてがつながればクリアです'
    ],
    ko: [
      '5×5의 판 위에 같은 색끼리 짝이 되는 끝점이 4조 있습니다',
      '각 조의 두 끝을 선으로 잇습니다',
      '선은 칸을 공유할 수 없습니다(교차할 수 없습니다). 4조가 모두 이어지면 클리어입니다'
    ],
    ar: [
      'أربعة أزواج من نقاط النهاية المتشابهة على لوح ٥×٥',
      'صِل طرفي كل زوج بخط',
      'لا يجوز أن تشترك الخطوط في خلية (لا تقاطع)، ووصل الأزواج الأربعة كلها يجتز الجولة'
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
    ],
    it: [
      'Una griglia di tubi 5×5: toccare una casella la ruota di 90°',
      'L\'obiettivo è far combaciare tutti gli innesti',
      'Ogni apertura deve incontrare la sua gemella senza perdite per superare il livello; se finisci le mosse fallisci'
    ],
    pt: [
      'Um tabuleiro de canos 5×5: tocar numa casa gira ela em 90°',
      'O objetivo é encaixar todas as conexões',
      'Todas as aberturas têm de se encontrar aos pares, sem vazamento, para concluir o nível; se as jogadas acabarem, você falha'
    ],
    ru: [
      'Трубы 5×5: нажатие поворачивает клетку на 90°',
      'Цель — состыковать все разъёмы',
      'Все отверстия стыкуются попарно и вода не течёт — пройдено; кончатся ходы — провал'
    ],
    ja: [
      '5×5 の配管で、マスをタップすると 90° 回転します',
      '目標はすべてのつなぎ目をぴったり合わせることです',
      'すべての開口が向かい合ってつながり、水が漏れなければクリアです。手数を使い切ると失敗です'
    ],
    ko: [
      '5×5의 배관으로, 칸을 탭하면 90° 회전합니다',
      '목표는 모든 접속구를 서로 맞물리게 하는 것입니다',
      '모든 구멍이 둘씩 맞물려 물이 새지 않으면 클리어입니다; 수를 다 쓰면 실패입니다'
    ],
    ar: [
      'شبكة أنابيب ٥×٥ — الضغط على خلية يدوّرها ٩٠°',
      'هدفك أن تصل كل الوصلات بعضها ببعض',
      'كل فتحة يجب أن تلتقي بقرينتها دون تسريب لتجتاز؛ وإذا نفدت الخطوات فشلت'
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
    ],
    it: [
      'Una griglia 4×4 in cui ogni riga e ogni colonna contengono 1~4 senza ripetizioni',
      'I numeri fuori dalla griglia contano i palazzi visibili da quella direzione, perché quelli alti nascondono i bassi',
      'Un quadrato latino valido con tutti gli indizi sui bordi supera il livello; con 5 errori fallisci'
    ],
    pt: [
      'Um tabuleiro 4×4 em que cada linha e cada coluna recebe de 1 a 4 sem repetir',
      'Os números de fora contam os prédios visíveis daquele lado, já que os altos escondem os baixos',
      'Um quadrado latino válido com todas as dicas das bordas certas conclui o nível; 5 erros e você falha'
    ],
    ru: [
      'Поле 4×4: в каждой строке и каждом столбце 1~4 без повторов',
      'Числа снаружи — сколько зданий видно с той стороны (высокие закрывают низкие)',
      'Латинский квадрат со всеми подсказками по краям — пройдено; 5 ошибок — провал'
    ],
    ja: [
      '4×4 の盤で、各行・各列に 1~4 を重複なく入れます',
      '盤の外の数字は、その方向から見たときに見えるビルの数です（高いビルが低いビルを隠します）',
      'ラテン方陣が成立し、四辺のヒントがすべて合っていればクリアです。5回まちがえると失敗です'
    ],
    ko: [
      '4×4의 판으로, 각 행과 각 열에 1~4를 중복 없이 채웁니다',
      '판 바깥의 숫자는 그 방향에서 보았을 때 보이는 건물 수입니다(높은 건물이 낮은 건물을 가립니다)',
      '라틴 방진이 성립하고 네 변의 힌트가 모두 맞으면 클리어입니다; 실수를 5번 하면 실패입니다'
    ],
    ar: [
      'شبكة ٤×٤ يجب أن يحوي كل صف وكل عمود الأرقام ١~٤ بلا تكرار',
      'الأرقام خارج اللوح تعدّ الأبنية المرئية من ذلك الاتجاه (الأعلى يحجب الأقصر)',
      'مربع لاتيني سليم مع صحة كل تلميحات الحواف يجتز الجولة؛ وخمس أخطاء تعني الفشل'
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
    ],
    it: [
      'Un puzzle scorrevole 3×3 con le tessere 1~8 mescolate e l\'angolo in basso a destra vuoto',
      'Tocca una tessera accanto allo spazio vuoto per farla scivolare dentro',
      'Rimetti 1~8 in ordine per superare il livello; se finisci le mosse fallisci'
    ],
    pt: [
      'Um quebra-cabeça deslizante 3×3 com as peças de 1 a 8 embaralhadas e o canto inferior direito vazio',
      'Toque numa peça ao lado do espaço para deslizá-la para dentro dele',
      'Colocar de 1 a 8 em ordem conclui o nível; se as jogadas acabarem, você falha'
    ],
    ru: [
      '«Пятнашки» 3×3: числа 1~8 перепутаны, правый нижний угол пустой',
      'Нажми на плитку рядом с пустой клеткой — она сдвинется туда',
      'Расставь 1~8 по порядку — пройдено; кончатся ходы — провал'
    ],
    ja: [
      '3×3 のスライドパズルで、1~8 がばらばらに置かれ、右下が空いています',
      '空きマスのとなりをタップすると、そのタイルが空きマスへ滑り込みます',
      '1~8 が順番どおりにそろえばクリアです。手数を使い切ると失敗です'
    ],
    ko: [
      '3×3의 8퍼즐로, 1~8이 뒤섞여 있고 오른쪽 아래가 비어 있습니다',
      '빈칸 옆의 조각을 탭하면 그 조각이 빈칸으로 밀려 들어갑니다',
      '1~8이 차례로 제자리에 가면 클리어입니다; 수를 다 쓰면 실패입니다'
    ],
    ar: [
      'لغز انزلاق ٣×٣ بالأرقام ١~٨ مبعثرة والزاوية اليمنى السفلى فارغة',
      'اضغط قطعة مجاورة للفراغ لتنزلق إليه',
      'أعِد ١~٨ إلى ترتيبها لتجتاز؛ وإذا نفدت الخطوات فشلت'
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
    ],
    it: [
      'Traccia linee lungo i bordi delle caselle di un tabellone 5×5 per formare un unico anello chiuso',
      'Il numero dentro una casella dice quanti dei suoi quattro lati hanno una linea',
      'Rispetta tutti gli indizi e chiudi un solo anello per superare il livello'
    ],
    pt: [
      'Desenhe sobre as arestas das casas de um tabuleiro 5×5 para formar um único circuito fechado',
      'O número dentro de uma casa diz quantas das suas quatro arestas têm linha',
      'Acertar todas as dicas e fechar um único circuito conclui o nível'
    ],
    ru: [
      'Поле 5×5: рисуй по рёбрам клеток, собирая одну замкнутую петлю',
      'Число в клетке = сколько из её четырёх сторон обведено',
      'Все подсказки совпали, петля замкнута и она одна — пройдено'
    ],
    ja: [
      '5×5 の盤でマスの辺に線を引き、1本の閉じたループを作ります',
      '各マスの数字は、そのマスの4辺のうち線が引かれた辺の数です',
      'すべてのヒントが合い、ループが閉じて1つの輪だけになればクリアです'
    ],
    ko: [
      '5×5의 판에서 칸의 변에 선을 그어 하나의 닫힌 고리로 만듭니다',
      '각 칸의 숫자 = 그 칸의 네 변 중 선이 그어진 변의 수',
      '단서가 모두 맞고 고리가 닫혀 있으며 고리가 하나뿐이면 클리어입니다'
    ],
    ar: [
      'ارسم على حدود خلايا لوح ٥×٥ لتشكّل حلقة مغلقة واحدة',
      'الرقم داخل الخلية = عدد أضلاعها الأربعة التي تحمل خطًا',
      'طابِق كل التلميحات وأغلق حلقة واحدة لتجتاز'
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
    ],
    it: [
      'Sudoku classico 9×9: ogni riga e ogni colonna devono contenere 1~9 una sola volta',
      'Anche ogni riquadro 3×3 deve contenere 1~9 una sola volta',
      'Riempi tutto senza conflitti in righe, colonne e riquadri per superare il livello'
    ],
    pt: [
      'Sudoku clássico 9×9: cada linha e cada coluna deve conter de 1 a 9, cada número uma vez',
      'Cada bloco 3×3 também precisa ter de 1 a 9 uma vez só',
      'Preencher sem conflitos em nenhuma linha, coluna ou bloco conclui o nível'
    ],
    ru: [
      'Судоку 9×9: в каждой строке и каждом столбце 1~9 без повторов',
      'Блок это 3×3, и в каждом блоке тоже 1~9 по одному разу',
      'Заполни всё без конфликтов в строках, столбцах и блоках — пройдено'
    ],
    ja: [
      '9×9 の数独で、各行・各列に 1~9 が重複なく入らなければなりません',
      '3×3 で1つのブロックになり、各ブロックにも 1~9 がそれぞれ1回ずつ入ります',
      'すべて埋めて、行・列・ブロックのどこにも矛盾がなければクリアです'
    ],
    ko: [
      '9×9 스도쿠로, 각 행과 각 열에 1~9가 중복 없이 들어가야 합니다',
      '3×3이 한 구역이며, 각 구역에도 1~9가 한 번씩 들어갑니다',
      '다 채우고 행·열·구역이 모두 충돌하지 않으면 클리어입니다'
    ],
    ar: [
      'سودوكو كلاسيكي ٩×٩ — كل صف وكل عمود يجب أن يحوي ١~٩ مرة واحدة',
      'وكل مربع ٣×٣ يجب أن يحوي ١~٩ مرة واحدة أيضًا',
      'املأ اللوح دون تعارض في أي صف أو عمود أو مربع لتجتاز'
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
    ],
    it: [
      'Su un tabellone 4×4 un serpente parte dalla testa e si allunga nelle caselle vicine',
      'I numeri lungo il percorso si sommano man mano che cresce',
      'Raggiungi esattamente l\'obiettivo per superare il livello; se sfori scoppia, perché i numeri sono tutti positivi e puoi solo tornare indietro'
    ],
    pt: [
      'Uma cobra começa na cabeça, num tabuleiro 4×4, e se estica por casas vizinhas',
      'Os números do caminho vão somando conforme ela cresce',
      'Chegar exatamente ao alvo conclui o nível; passar do alvo estoura a cobra, já que todos os números são positivos e você só pode recuar'
    ],
    ru: [
      'На поле 4×4 есть змейка: она растёт от головы по соседним клеткам',
      'Числа на её пути складываются',
      'Ровно попади в цель — пройдено; переберёшь — змейка лопнет и провал (все числа положительные, отступить можно только назад)'
    ],
    ja: [
      '4×4 の盤に蛇がいて、頭から隣り合うマスへ伸びていきます',
      '通ったマスの数字は足されていきます',
      '合計がちょうど目標と一致すればクリアです。目標を超えると破裂して失敗です（数字はすべて正なので、戻すことしかできません）'
    ],
    ko: [
      '4×4의 판 위에 뱀이 있고, 뱀의 머리에서 시작해 인접한 칸으로 뻗어 나갑니다',
      '경로에서 지나는 숫자가 모두 더해집니다',
      '합이 정확히 목표와 같으면 클리어입니다; 목표를 넘으면 터져서 실패합니다(숫자가 모두 양수이므로 되돌리기만 가능합니다)'
    ],
    ar: [
      'تبدأ حية من رأسها على لوح ٤×٤ وتمتد عبر الخلايا المجاورة',
      'تُجمع الأرقام على مسارها كلما طالت',
      'اضرب الهدف بالضبط لتجتاز؛ والتجاوز يفجّرها، فكل الأرقام موجبة ولا يمكنك إلا الرجوع خطوة'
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
    ],
    it: [
      'Sei nodi in fila con molte linee che si incrociano tra loro',
      'Tocca due nodi per scambiarne la posizione',
      'Porta gli incroci a 0 per superare il livello; se finisci le mosse con ancora degli incroci fallisci'
    ],
    pt: [
      'Seis nós enfileirados, com várias linhas se cruzando entre eles',
      'Toque em dois nós para trocar as posições deles',
      'Reduzir os cruzamentos a 0 conclui o nível; se as jogadas acabarem e sobrar cruzamento, você falha'
    ],
    ru: [
      'Шесть узлов стоят в ряд, между ними много пересекающихся линий',
      'Нажми на два узла — они поменяются местами',
      'Сведи число пересечений к 0 — пройдено; кончатся ходы, а пересечения остались — провал'
    ],
    ja: [
      '6つのノードが一列に並び、あいだで多くの線が交差しています',
      'ノードを2つタップすると、その位置を入れ替えられます',
      '交差の数を 0 にすればクリアです。手数を使い切っても交差が残っていれば失敗です'
    ],
    ko: [
      '여섯 개의 노드가 한 줄로 늘어서 있고, 사이에 많은 연결선이 서로 교차합니다',
      '노드 두 개를 탭하면 그 둘의 위치를 바꿀 수 있습니다',
      '교차 수를 0으로 만들면 클리어입니다; 수를 다 써도 교차가 남아 있으면 실패입니다'
    ],
    ar: [
      'ست عُقد في صف واحد وبينها خطوط كثيرة تتقاطع',
      'اضغط عقدتين لتبادل موضعيهما',
      'أنزل عدد التقاطعات إلى صفر لتجتاز؛ وإذا نفدت الخطوات وبقيت تقاطعات فشلت'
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
    ],
    it: [
      'Annerisci alcune caselle su un tabellone 5×5',
      'Intorno a ogni casella con un indizio le caselle nere devono formare serie che corrispondono alle cifre (per esempio «1 2» = una serie di 1, uno spazio, poi una serie di 2)',
      'Le caselle nere devono restare collegate senza blocchi 2×2 e le caselle indizio restano bianche; se il timer di 180 secondi arriva a zero fallisci'
    ],
    pt: [
      'Um tabuleiro 5×5: pinte algumas casas de preto',
      'Ao redor de cada casa com número, as casas pretas precisam formar trechos que batem com os dígitos (por exemplo, «1 2» = um trecho de 1, um espaço e depois um trecho de 2)',
      'As casas pretas têm de ficar ligadas, sem nenhum bloco 2×2 preto, e as casas com número nunca são pintadas; se o contador de 180 segundos zerar, você falha'
    ],
    ru: [
      'Поле 5×5, закрась часть клеток',
      'Вокруг каждой клетки с числом чёрные должны образовать отрезки по её цифрам (например «1 2» = отрезок из 1, пропуск, отрезок из 2)',
      'Чёрные связаны, блока 2×2 быть не может, клетки с числами остаются белыми; таймер на 180 секунд дошёл до нуля — провал'
    ],
    ja: [
      '5×5 の盤で、いくつかのマスを黒く塗ります',
      '数字のマスのまわり8マスでは、黒マスが数字どおりの段数に分かれて連なります（たとえば「1 2」は 1マスの段、間をあけて 2マスの段という意味です）',
      '黒マスは1つにつながり、2×2 の黒い塊が出てはいけません。数字のマスそのものは黒く塗れません。180 秒のカウントダウンが 0 になると失敗です'
    ],
    ko: [
      '5×5의 판에서 일부 칸을 검게 칠합니다',
      '각 숫자 칸의 여덟 이웃 안에서 검은 칸이 숫자대로 해당 구간 수만큼 이어져야 합니다(예: 「1 2」= 1칸짜리 구간, 띄우기, 다시 2칸짜리 구간)',
      '검은 칸이 하나로 이어지고 2×2 검은 덩어리가 없어야 하며, 숫자 칸 자체는 칠할 수 없습니다; 180초 카운트다운이 0이 되면 실패입니다'
    ],
    ar: [
      'سوّد بعض الخلايا على لوح ٥×٥',
      'حول كل خلية تلميح يجب أن تشكّل الخلايا السوداء في جيرانها الثمانية مقاطعَ تطابق أرقامها (مثل «١ ٢» = مقطع من خلية، ففراغ، ثم مقطع من خليتين)',
      'الخلايا السوداء يجب أن تبقى متصلة بلا كتلة ٢×٢، وخلايا التلميح تبقى بيضاء؛ وإذا وصل مؤقت الـ ١٨٠ ثانية إلى الصفر فشلت'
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
    ],
    it: [
      'Il tabellone è 7×7 / 10×10 / 13×13 secondo la difficoltà; ogni riga e ogni colonna devono contenere da 0 a N-1 una sola volta',
      'Tocca una casella e poi una cifra per riempirla; toccando di nuovo la stessa cifra la cancelli',
      'Normale: riempi tutte le caselle di questo tabellone senza conflitti per superare il livello; con 3 conflitti fallisci (la cifra in conflitto non viene piazzata); il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'O tabuleiro é 7×7 / 10×10 / 13×13 conforme a dificuldade; cada linha e cada coluna deve conter de 0 a N-1 uma vez só',
      'Toque numa casa e depois num dígito para preencher; tocar de novo no mesmo dígito apaga',
      'No Normal: preencher todas as casas deste tabuleiro sem conflito conclui o nível; 3 conflitos e você falha (o dígito em conflito não entra no tabuleiro); o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Поле по сложности 7×7 / 10×10 / 13×13; в каждой строке и каждом столбце от 0 до N-1 по одному разу',
      'Нажми на клетку, потом на цифру на клавиатуре; повторное нажатие на ту же цифру стирает',
      'Обычная: заполни все клетки этого поля без конфликтов — пройдено; 3 конфликта — провал (конфликтная цифра не ставится); число вопросов и порог зависят от сложности'
    ],
    ja: [
      '盤面は難易度によって 7×7 / 10×10 / 13×13 です。各行・各列に 0 から N-1 までがそれぞれ1回ずつ入ります',
      '空きマスをタップして選び、数字キーをタップして入れます。同じ数字をもう一度タップすると消えます',
      'ふつう：このレベルのマスをすべて矛盾なく埋めればクリアです。矛盾が 3回になると失敗です（矛盾した数字は盤面に残りません）。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '판은 난이도에 따라 7×7 / 10×10 / 13×13이며, 각 행과 각 열에 0부터 N-1까지가 한 번씩 들어가야 합니다',
      '빈칸을 탭해 선택한 뒤 숫자 키패드를 탭해 채우고, 같은 숫자를 다시 탭하면 지워집니다',
      '보통 난이도: 이 단계의 모든 칸을 충돌 없이 채우면 클리어입니다; 충돌이 3번 쌓이면 실패합니다(충돌한 숫자는 판에 남지 않습니다); 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'اللوح ٧×٧ / ١٠×١٠ / ١٣×١٣ حسب الصعوبة؛ وكل صف وكل عمود يجب أن يحوي الأرقام من ٠ إلى N−١ مرة واحدة',
      'اضغط خانة ثم اضغط رقمًا لتكتبه؛ والضغط على الرقم نفسه مرة أخرى يمسحه',
      'في العادي: املأ كل خلايا اللوح بلا تعارض لتجتاز؛ وثلاثة تعارضات تعني الفشل (الرقم المتعارض لا يستقر)؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Su un tabellone 6×6 ogni albero ha bisogno di esattamente una tenda accanto',
      'Le tende non possono mai toccarsi, nemmeno in diagonale',
      'I numeri fuori contano le tende di quella riga o colonna; soddisfa tutto per superare il livello, e con 3 piazzamenti illegali fallisci'
    ],
    pt: [
      'Num tabuleiro 6×6, cada árvore precisa de exatamente uma barraca ao lado',
      'Barracas nunca podem se tocar: nem em cima/embaixo/lados, nem na diagonal',
      'Os números das bordas são o total de barracas daquela linha ou coluna; cumprir tudo conclui o nível, e 3 colocações ilegais fazem você falhar'
    ],
    ru: [
      'На поле 6×6 у каждого дерева должна стоять ровно одна палатка',
      'Палатки не могут соседствовать — ни по вертикали и горизонтали, ни по диагонали',
      'Числа по краям = сколько палаток в этой строке или столбце; выполни всё — пройдено, 3 недопустимых размещения — провал'
    ],
    ja: [
      '6×6 の盤で、それぞれの木のとなりにちょうど1つずつテントを置きます',
      'テントどうしが隣り合ってはいけません。上下左右も斜めもだめです',
      '行や列の外にある数字は、その行・その列のテントの合計です。すべて満たせばクリアで、不正な配置が 3回になると失敗です'
    ],
    ko: [
      '6×6의 판에서 각 나무 옆에 텐트를 정확히 하나씩 놓아야 합니다',
      '텐트끼리는 인접할 수 없습니다 — 상하좌우와 대각선 모두 안 됩니다',
      '행과 열 가장자리의 숫자는 그 행/열의 텐트 총수입니다; 모두 만족하면 클리어이고, 잘못 놓은 것이 3번 쌓이면 실패입니다'
    ],
    ar: [
      'على لوح ٦×٦ تحتاج كل شجرة خيمة واحدة بالضبط بجانبها',
      'لا يجوز أن تتجاور الخيام — لا أفقيًا ولا عموديًا ولا قطريًا',
      'الأرقام على الجوانب تعدّ خيام الصف أو العمود؛ استوفِ الكل لتجتاز، وثلاثة أوضاع غير قانونية تعني الفشل'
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
    ],
    it: [
      'Le provette tengono strati di liquido colorato',
      'Tocca una provetta per selezionarla, poi toccane un\'altra per versarci lo strato in cima (solo sopra lo stesso colore o in una provetta vuota)',
      'Riduci ogni provetta a un solo colore per superare il livello; se non puoi più muovere niente fallisci'
    ],
    pt: [
      'Os tubos de ensaio guardam camadas de cores',
      'Toque num tubo para selecioná-lo e depois em outro para despejar a camada de cima, que só é aceita na mesma cor ou num tubo vazio',
      'Deixar cada tubo com uma única cor conclui o nível; se nenhuma jogada sobrar, você falha'
    ],
    ru: [
      'В пробирках слоями налит цвет',
      'Нажми на пробирку, чтобы выбрать её, потом на другую, чтобы перелить верхний слой (принимает только такой же цвет или пустая)',
      'В каждой пробирке остался один цвет — пройдено; ни одного хода не осталось — провал'
    ],
    ja: [
      '試験管のなかで色が層になって積み重なっています',
      '試験管を1本タップして選び、別の試験管をタップして上いちばんの層を移します（同じ色か空の試験管にしか移せません）',
      'どの試験管も1色だけになればクリアです。1手も動かせなくなると失敗です'
    ],
    ko: [
      '시험관 안에 색이 층층이 쌓여 있습니다',
      '시험관 하나를 탭해 선택한 뒤 다른 하나를 탭하면 맨 위층을 부어 옮깁니다(같은 색이거나 빈 시험관일 때만 받습니다)',
      '각 시험관이 한 가지 색만 남으면 클리어입니다; 한 수도 더 둘 수 없게 되면 실패입니다'
    ],
    ar: [
      'أنابيب الاختبار تحمل طبقات من سائل ملوّن',
      'اضغط أنبوبًا لتحديده، ثم اضغط آخر لسكب الطبقة العليا فيه (يُقبل فقط على اللون نفسه أو في أنبوب فارغ)',
      'أوصِل كل أنبوب إلى لون واحد لتجتاز؛ وإذا لم تبقَ أي خطوة ممكنة فشلت'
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
    ],
    it: [
      'Tocca le caselle bianche per annerirle',
      'Le caselle con la freccia non si possono annullare: ognuna dice quante caselle nere ci sono in quella direzione',
      'Completa tutti e 4 i puzzle come anelli validi per superare il livello'
    ],
    pt: [
      'Toque nas casas brancas para pintá-las de preto',
      'As casas de dica com seta não podem ser canceladas, e cada uma diz quantas casas pretas existem naquela direção',
      'Resolver os 4 quadros como circuitos válidos conclui o nível'
    ],
    ru: [
      'Нажимай на белые клетки, чтобы закрасить их в чёрный',
      'Клетки с подсказкой-стрелкой не отменяются: они говорят, сколько чёрных клеток в том направлении',
      'Сделай все 4 задачи корректными петлями — пройдено'
    ],
    ja: [
      '白マスをタップすると黒く塗れます',
      '矢印のついたヒントのマスは取り消せません。その方向に黒マスがいくつあるかを示しています',
      '4問すべてを正しいループに仕上げればクリアです'
    ],
    ko: [
      '흰 칸을 탭해 검게 칠합니다',
      '화살표가 있는 단서 칸은 취소할 수 없으며, 그 방향에 검은 칸이 몇 개 있는지 알려 줍니다',
      '4문제를 모두 올바른 고리로 완성하면 클리어입니다'
    ],
    ar: [
      'اضغط الخلايا البيضاء لتسويدها',
      'خلايا التلميحات بالسهام لا تُلغى، وكل سهم يخبرك كم خلية سوداء في ذلك الاتجاه',
      'أكمل الألغاز الأربعة كلها كحلقات قانونية لتجتاز'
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
    ],
    it: [
      'Sullo schermo compare un\'equazione lineare a un\'incognita, del tipo a·x + b = c (il segno può anche essere meno)',
      'Risolvi per x e toccalo tra 4 valori candidati',
      'Normale: 10 domande in tutto, superi con almeno 7 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Na tela aparece uma equação linear de uma incógnita, no formato a·x + b = c (o sinal também pode ser menos)',
      'Resolva para x e toque na resposta entre 4 candidatos',
      'No Normal: 10 perguntas ao todo, e pelo menos 7 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'На экране линейное уравнение вида a·x + b = c (может быть и со знаком минус)',
      'Из 4 вариантов нажми решение x',
      'Обычная: всего 10 вопросов, верных нужно 7 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '画面に1次方程式が出ます。a·x + b = c の形で、マイナスになることもあります',
      '4つの候補から x の解をタップします',
      'ふつう：全 10問、7問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '화면에 a·x + b = c 형태의 일차방정식이 나옵니다(빼기 부호가 나올 수도 있습니다)',
      '4개의 후보 값 중에서 x의 해를 탭합니다',
      '보통 난이도: 모두 10문제 중 7문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تظهر معادلة خطية بمتغيّر واحد على الشكل a·x + b = c (وقد تظهر بعلامة ناقص أيضًا)',
      'حُلّ قيمة x ثم اضغط عليها من بين ٤ قيم مرشحة',
      'في العادي: ١٠ أسئلة إجمالًا، وتجتاز بـ ٧ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Parti da un numero iniziale e tocca gli operatori uno dopo l\'altro, al massimo 4 passi',
      'Ogni operatore che tocchi trasforma il valore corrente',
      'Normale: porta il risultato esattamente sul numero obiettivo; superi il livello passando 4 delle 5 tappe; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Comece num número inicial e toque nos operadores em sequência, no máximo 4 passos',
      'Cada operador tocado transforma o valor atual',
      'No Normal: faça o resultado cair exatamente no alvo; passar 4 dos 5 estágios conclui o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Начни с заданного числа и нажимай операторы по одному, не больше 4 шагов',
      'Каждый нажатый оператор один раз меняет текущее число',
      'Обычная: попади результатом ровно в целевое число; пройди 4 из 5 этапов — уровень пройден; число вопросов и порог зависят от сложности'
    ],
    ja: [
      'ある開始の数から始めて、演算子を順にタップします。最大 4手です',
      '演算子を1つタップするたびに、いまの数がそのとおりに変わります',
      'ふつう：結果がちょうど目標の数になれば成功です。5ステージのうち 4ステージを通過すればクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '시작 수에서 출발해 연산자를 차례로 탭하며, 최대 4수까지 둘 수 있습니다',
      '연산자를 탭할 때마다 현재 수가 그것에 따라 한 번씩 바뀝니다',
      '보통 난이도: 결과가 정확히 목표 수에 닿게 만듭니다; 5레벨 중 4레벨을 넘으면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'ابدأ من رقم معطى واضغط العمليات واحدةً بعد الأخرى، في ٤ خطوات على الأكثر',
      'كل عملية تضغطها تغيّر القيمة الجارية بها',
      'في العادي: أوقع النتيجة على الهدف بالضبط؛ واجتز ٤ مراحل من ٥ لتنجح؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'L\'oggetto da pesare sta sul piatto sinistro con il peso già indicato',
      'Carica tu il piatto destro con i pesi: tocca per aggiungerne uno, tocca di nuovo per riprenderlo',
      'Azzecca il peso esatto per passare la tappa; superi il livello completando la quota della difficoltà (4 / 5 / 7 tappe), ma basta un piatto destro sovraccarico perché la bilancia si ribalti e tu fallisca subito'
    ],
    pt: [
      'O objeto a pesar fica no prato esquerdo, com o peso já indicado',
      'Você mesmo carrega o prato direito com pesos: toque para colocar um, toque de novo para tirar',
      'Acertar o peso exatamente passa a rodada, e cumprir a cota da dificuldade (4 / 5 / 7 rodadas) conclui o nível; se o prato direito passar do peso em qualquer rodada, a balança tomba e você falha na hora'
    ],
    ru: [
      'На левой чаше стоит груз, его вес уже указан',
      'Правую чашу нагружай гирями сам — нажатие ставит гирю, повторное нажатие убирает',
      'Гири справа точно сравнялись с весом груза — этап пройден; пройди нужное для сложности число этапов (4 / 5 / 7) — пройдено; если хоть раз перевесишь правую чашу, весы сразу опрокинутся и это провал'
    ],
    ja: [
      '左の皿には量る物が載っていて、重さはすでに示されています',
      '右の皿には自分で分銅を選んで載せます。1回タップすると載り、もう一度タップすると戻ります',
      '右の皿の分銅がちょうど物の重さと等しければ通過です。このレベルのラウンド数（4 / 5 / 7 回）を連続で通過すればクリアです。どのラウンドでも右の皿が重すぎると天秤がすぐ傾き、その場で失敗です'
    ],
    ko: [
      '왼쪽 접시에는 무게를 잴 물체가 놓여 있고, 무게가 이미 표시되어 있습니다',
      '오른쪽 접시의 분동은 직접 고릅니다 — 한 번 탭하면 올라가고, 다시 탭하면 내려옵니다',
      '오른쪽 접시의 분동이 물체 무게와 정확히 같으면 통과이며, 이 단계의 레벨 수(4 / 5 / 7레벨)를 연속으로 넘으면 클리어입니다; 어느 레벨에서든 오른쪽이 무거워지면 저울이 곧바로 기울어 바로 실패입니다'
    ],
    ar: [
      'الجسم المطلوب وزنه على الكفة اليسرى، ووزنه مكتوب',
      'املأ الكفة اليمنى بالثقل بنفسك — اضغط لإضافة ثقل واضغط مرة أخرى لإزالته',
      'طابِق الوزن بالضبط لتجتاز المرحلة، واجتز حصة هذا المستوى (٤ / ٥ / ٧ مراحل)؛ وأي زيادة في الكفة اليمنى تقلب الميزان وتفشل فورًا'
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
    ],
    it: [
      'Converti tra decimale e binario, ottale o esadecimale',
      'Scegli una delle quattro risposte; le risposte giuste costruiscono una combo, quelle sbagliate costano 3 secondi',
      'Superi il livello con abbastanza risposte giuste (il numero di domande e il tempo limite cambiano con la difficoltà); se il tempo finisce prima di raggiungere l\'obiettivo fallisci'
    ],
    pt: [
      'Converta entre decimal e binário, octal ou hexadecimal',
      'Escolha uma das quatro respostas; acertos seguidos somam combo, e erro custa 3 segundos',
      'Acertos suficientes concluem o nível (o número de perguntas e o tempo limite variam com a dificuldade); se o tempo zerar antes da meta, você falha'
    ],
    ru: [
      'Переводи между десятичной и двоичной, восьмеричной, шестнадцатеричной системами',
      'Выбери один из четырёх ответов; верные ответы дают комбо, ошибка отнимает 3 секунды',
      'Верных ответов нужно достаточно (число вопросов и лимит времени зависят от сложности); время вышло без нужного счёта — провал'
    ],
    ja: [
      '10進数と、2進数・8進数・16進数のあいだで相互に変換します',
      '4択で答えます。正解するとコンボでスコアが加算され、まちがえると 3秒減ります',
      '決められた数だけ正解すればクリアです（問題数と制限時間は難易度によって変わります）。時間が 0 になっても基準に届いていなければ失敗です'
    ],
    ko: [
      '십진수와 이진수, 팔진수, 십육진수를 서로 변환합니다',
      '사지선다로 답합니다; 맞히면 연속 보너스가 붙고, 틀리면 3초가 깎입니다',
      '충분히 많이 맞히면 클리어입니다(문제 수와 제한 시간은 난이도에 따라 달라집니다); 시간이 0이 될 때까지 기준에 못 미치면 실패입니다'
    ],
    ar: [
      'حوّل بين العشري والثنائي والثماني والست عشري',
      'اختر واحدة من أربع؛ والإجابات الصحيحة تبني سلسلة متتالية، والخاطئة تخصم ٣ ثوانٍ',
      'اجب عن أسئلة صحيحة كافية لتجتاز (يتغير عدد الأسئلة والوقت المحدد مع الصعوبة)؛ وإذا نفد الوقت قبل بلوغ الهدف فشلت'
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
    ],
    it: [
      'Compare un numero obiettivo (da 1 a 255 in decimale)',
      'Accendi gli 8 interruttori dei bit per comporlo: ogni interruttore è una cifra binaria',
      'Un totale giusto ti fa passare subito avanti; supera 6 round entro il tempo limite (il tempo limite cambia con la difficoltà)'
    ],
    pt: [
      'Aparece um número-alvo (de 1 a 255 em decimal)',
      'Acenda os 8 interruptores de bit para montar esse número: cada interruptor é um dígito binário',
      'Um total certo avança sozinho; acertar 6 rodadas antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade)'
    ],
    ru: [
      'Дано целевое число (десятичное от 1 до 255)',
      'Зажги 8 переключателей битов, чтобы собрать его — каждый переключатель это один двоичный разряд',
      'Собрал верно — автоматически идёт следующий этап; собери 6 этапов за отведённое время — пройдено (лимит зависит от сложности)'
    ],
    ja: [
      '目標の数が出ます（10進数で 1~255）',
      '8つのビットスイッチを点灯させてその数を作ります。各スイッチが2進数の1桁です',
      '正しく作れると自動で次のステージへ進みます。制限時間内に 6ステージ正しく作ればクリアです（制限時間は難易度によって変わります）'
    ],
    ko: [
      '목표 수가 주어집니다(십진수 1~255)',
      '8개의 비트 스위치를 켜서 그 수를 만듭니다 — 스위치 하나가 이진수 한 자리입니다',
      '맞히면 자동으로 다음 레벨로 넘어갑니다; 제한 시간 안에 6레벨을 맞히면 클리어입니다(제한 시간은 난이도에 따라 달라집니다)'
    ],
    ar: [
      'يظهر عدد مستهدف (١~٢٥٥ بالعشري)',
      'أضِئ مفاتيح الخانات الثمانية لتكوينه — كل مفتاح خانة ثنائية واحدة',
      'المجموع الصحيح يقدّمك تلقائيًا إلى المرحلة التالية؛ واجتز ٦ مراحل قبل نفاد الوقت (يتغير الوقت المحدد مع الصعوبة)'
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
    ],
    it: [
      'Dato (a+b)ⁿ, la colonna di sinistra ha 4 termini dello sviluppo aᵏb^(n−k) e quella di destra i loro 4 coefficienti, mescolati',
      'Tocca uno a sinistra e uno a destra: un abbinamento giusto si blocca',
      'Abbina tutte e 4 le coppie per superare il livello; con 3 errori fallisci'
    ],
    pt: [
      'Dado (a+b)ⁿ, a coluna da esquerda traz 4 termos da expansão aᵏb^(n−k) e a da direita os 4 coeficientes embaralhados',
      'Toque num de cada lado: o par certo fica travado',
      'Formar os 4 pares conclui o nível; 3 erros e você falha'
    ],
    ru: [
      'Дано (a+b)ⁿ: в левом столбце 4 слагаемых разложения aᵏb^(n−k), в правом — 4 перемешанных коэффициента',
      'Нажми один слева и один справа — верная пара фиксируется',
      'Собери все 4 пары — пройдено; 3 ошибки — провал'
    ],
    ja: [
      '(a+b)ⁿ が出ます。左の列に展開項 aᵏb^(n−k) が4つ、右の列に係数が4つ、ばらばらの順で並びます',
      '左を1つ、右を1つタップし、組み合わせが正しければ確定します',
      '4組すべてを組み合わせればクリアです。3回まちがえると失敗です'
    ],
    ko: [
      '(a+b)ⁿ이 주어지고, 왼쪽 열은 전개항 aᵏb^(n−k) 4개, 오른쪽 열은 순서가 뒤섞인 계수 4개입니다',
      '왼쪽에서 하나, 오른쪽에서 하나를 탭해 짝이 맞으면 고정됩니다',
      '4쌍을 모두 맞추면 클리어입니다; 3번 틀리면 실패입니다'
    ],
    ar: [
      'بمعطى (a+b)ⁿ، العمود الأيسر فيه ٤ حدود من النشر aᵏb^(n−k) والعمود الأيمن معاملاتها الأربعة مبعثرة',
      'اضغط واحدًا من اليسار وواحدًا من اليمين، فيُقفل الاقتران الصحيح',
      'طابِق الأزواج الأربعة كلها لتجتاز؛ وثلاثة أخطاء تعني الفشل'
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
    ],
    it: [
      'Aritmetica mentale — addizioni, sottrazioni, moltiplicazioni e divisioni — una domanda dopo l\'altra',
      'Scegli una delle quattro risposte; le risposte giuste costruiscono una combo, quelle sbagliate costano 3 secondi',
      'Superi il livello con 15 risposte giuste entro il tempo limite (il tempo limite cambia con la difficoltà); se il tempo va a zero senza averlo raggiunto, fallisci'
    ],
    pt: [
      'Contas de cabeça com soma, subtração, multiplicação e divisão, uma pergunta atrás da outra',
      'Escolha uma das quatro respostas; acertos seguidos somam combo, e erro custa 3 segundos',
      'Acertar 15 antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade); se o tempo zerar antes da meta, você falha'
    ],
    ru: [
      'Счёт в уме на сложение, вычитание, умножение и деление, пример за примером',
      'Выбери один из четырёх ответов; верные дают комбо, ошибка отнимает 3 секунды',
      'Ответь верно на 15 вопросов за отведённое время — пройдено (лимит зависит от сложности); время вышло раньше — провал'
    ],
    ja: [
      '足し算・引き算・掛け算・割り算の暗算を、1問ずつ続けて解いていきます',
      '4択で答えます。正解するとコンボでスコアが加算され、まちがえると 3秒減ります',
      '制限時間内に 15問正解すればクリアです（制限時間は難易度によって変わります）。時間が 0 になっても基準に届いていなければ失敗です'
    ],
    ko: [
      '덧셈·뺄셈·곱셈·나눗셈 암산이 계속 이어집니다',
      '사지선다로 답합니다; 맞히면 연속 보너스가 붙고, 틀리면 3초가 깎입니다',
      '제한 시간 안에 15문제를 맞히면 클리어입니다(제한 시간은 난이도에 따라 달라집니다); 시간이 0이 될 때까지 기준에 못 미치면 실패입니다'
    ],
    ar: [
      'حساب ذهني — جمع وطرح وضرب وقسمة — سؤالًا بعد سؤال',
      'اختر واحدة من أربع؛ والإجابات الصحيحة تبني سلسلة متتالية، والخاطئة تخصم ٣ ثوانٍ',
      'اجب عن ١٥ سؤالًا صحيحًا قبل نفاد الوقت (يتغير الوقت المحدد مع الصعوبة)؛ وإذا نفد الوقت دون ذلك فشلت'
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
    ],
    it: [
      'Parti da un numero casuale e a ogni passo scegli tra 4 candidati il termine successivo giusto',
      'La regola è semplice: un numero pari si divide per 2, uno dispari si moltiplica per 3 e si somma 1',
      'Arriva a 1 per superare il livello; con 3 errori fallisci'
    ],
    pt: [
      'Comece num número aleatório e, a cada passo, escolha o próximo termo correto entre 4 candidatos',
      'A regra é simples: número par divide por 2, número ímpar multiplica por 3 e soma 1',
      'Chegar a 1 conclui o nível; 3 erros e você falha'
    ],
    ru: [
      'Начни со случайного числа и на каждом шаге выбирай верный следующий член из 4 вариантов',
      'Правило простое: чётное дели на 2, нечётное умножь на 3 и прибавь 1',
      'Дойди до 1 — пройдено; 3 ошибки — провал'
    ],
    ja: [
      'ランダムな開始の数から、1歩ごとに4つの候補から正しい次の項を選びます',
      'ルールは簡単です。偶数は 2 で割り、奇数は 3 を掛けて 1 を足します',
      '1 まで進めればクリアです。3回まちがえると失敗です'
    ],
    ko: [
      '무작위 시작값에서 출발해, 매 단계마다 4개의 후보 중 올바른 다음 항을 고릅니다',
      '규칙은 아주 단순합니다: 짝수는 2로 나누고, 홀수는 3을 곱해 1을 더합니다',
      '끝까지 1에 도달하면 클리어입니다; 3번 틀리면 실패입니다'
    ],
    ar: [
      'ابدأ من عدد عشوائي واختر في كل خطوة الحدّ التالي الصحيح من ٤ مرشحين',
      'القاعدة بسيطة: العدد الزوجي يُقسم على ٢، والفردي يُضرب في ٣ ويضاف إليه ١',
      'واصل حتى تبلغ ١ لتجتاز؛ وثلاثة أخطاء تعني الفشل'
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
    ],
    it: [
      'Tocca un numero → poi un operatore → poi un altro numero: così costruisci il numero obiettivo passo dopo passo',
      'Il numero obiettivo sta in cima allo schermo; i risultati intermedi restano e si continua a calcolare su quelli',
      'Superi il livello risolvendo almeno 3 entro il tempo limite (il tempo limite cambia con la difficoltà)'
    ],
    pt: [
      'Toque num número → num operador → em outro número, construindo o caminho até o alvo',
      'O alvo aparece no alto da tela, e os resultados intermediários continuam valendo para a próxima operação',
      'Resolver pelo menos 3 antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade)'
    ],
    ru: [
      'Нажми число → нажми оператор → нажми ещё число, шаг за шагом иди к целевому числу',
      'Целевое число показано вверху экрана; промежуточный результат сохраняется и идёт в следующую операцию',
      'Реши 3 задачи и больше за отведённое время — пройдено (лимит зависит от сложности)'
    ],
    ja: [
      '数字をタップ → 演算子をタップ → もう1つ数字をタップ、と進めて目標の数を作ります',
      '目標の数は画面の上に表示されます。途中の結果はそのまま残り、次の計算に使えます',
      '制限時間内に 3問以上解けばクリアです（制限時間は難易度によって変わります）'
    ],
    ko: [
      '숫자 하나를 탭 → 연산자 하나를 탭 → 다시 숫자 하나를 탭하며, 한 걸음씩 목표 수를 계산해 갑니다',
      '목표 수는 화면 위쪽에 표시됩니다; 중간 결과는 남아서 계속 연산에 쓰입니다',
      '제한 시간 안에 3문제 이상 풀면 클리어입니다(제한 시간은 난이도에 따라 달라집니다)'
    ],
    ar: [
      'اضغط رقمًا → ثم عملية → ثم رقمًا آخر، لتبني طريقك إلى العدد المستهدف خطوةً بخطوة',
      'العدد المستهدف أعلى الشاشة، والنتائج الوسيطة تبقى للعملية التالية',
      'حُلّ ٣ أسئلة أو أكثر داخل الوقت المحدد لتجتاز (يتغير الوقت المحدد مع الصعوبة)'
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
    ],
    it: [
      'In un\'addizione in colonna ogni lettera sta per una cifra, e la stessa lettera è sempre la stessa cifra',
      'Assegna alle cinque lettere cifre tutte diverse, ricordando che un numero a più cifre non può iniziare con 0',
      'Normale: superi il livello risolvendo almeno 4 dei 5 puzzle; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Numa soma em pé, cada letra representa um dígito, e a mesma letra é sempre o mesmo dígito',
      'Atribua cinco dígitos diferentes às letras, lembrando que número de vários dígitos não pode começar com 0',
      'No Normal: resolver pelo menos 4 dos 5 quadros conclui o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'В примере в столбик несколько букв обозначают цифры, и одна и та же буква — одну и ту же цифру',
      'Назначь пяти буквам разные цифры, помня, что многозначное число не может начинаться с 0',
      'Обычная: реши 4 из 5 задач — пройдено; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '縦式のなかのいくつかの文字がそれぞれ1つの数字を表し、同じ文字はいつも同じ数字です',
      '5つの文字に互いに異なる数字を割り当てます。ただし複数桁の数の先頭は 0 にできません',
      'ふつう：5問のうち 4問以上解けばクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '세로셈에서 몇 개의 글자가 각각 하나의 숫자를 뜻하며, 같은 글자는 같은 숫자입니다',
      '다섯 글자에 서로 다른 숫자를 배정해야 하고, 여러 자리 수의 첫 자리는 0이 될 수 없습니다',
      '보통 난이도: 5문제 중 4문제 이상 풀면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'في جمع عمودي يمثّل كل حرف رقمًا واحدًا، والحرف نفسه يمثّل الرقم نفسه دائمًا',
      'أسند إلى الأحرف الخمسة أرقامًا مختلفة، مع مراعاة أن العدد متعدد الخانات لا يبدأ بـ ٠',
      'في العادي: حُلّ ٤ ألغاز أو أكثر من ٥ لتجتاز؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Sullo schermo ci sono equazioni sbagliate perché delle cifre sono state scambiate',
      'Tocca due tessere con le cifre per scambiarle di posto',
      'Correggi le equazioni: superi il livello correggendone almeno 5 entro il tempo limite (il tempo limite cambia con la difficoltà)'
    ],
    pt: [
      'Na tela há várias equações erradas porque os dígitos foram trocados de lugar',
      'Toque em duas peças de dígito para trocar as posições delas',
      'Conserte as equações; acertar pelo menos 5 antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade)'
    ],
    ru: [
      'На экране несколько неверных равенств с перепутанными цифрами',
      'Нажми на две плитки с цифрами — они поменяются местами',
      'Исправь равенства; исправь 5 и больше за отведённое время — пройдено (лимит зависит от сложности)'
    ],
    ja: [
      '画面には「数字が入れ替わった」まちがいの等式がいくつか出ます',
      '数字のブロックを2つタップすると、その位置を入れ替えられます',
      '等式を正しく直します。制限時間内に 5つ以上正しく直せばクリアです（制限時間は難易度によって変わります）'
    ],
    ko: [
      '화면에는 숫자가 뒤바뀐 잘못된 등식이 몇 개 나옵니다',
      '숫자 블록 두 개를 탭하면 그 둘의 위치를 바꿀 수 있습니다',
      '등식을 올바르게 고칩니다; 제한 시간 안에 5개 이상 고치면 클리어입니다(제한 시간은 난이도에 따라 달라집니다)'
    ],
    ar: [
      'على الشاشة عدة معادلات خاطئة تبدّلت فيها الأرقام',
      'اضغط على مربعي رقمين لتبادل موضعيهما',
      'أصلح المعادلات؛ وأصلح ٥ معادلات أو أكثر قبل نفاد الوقت لتجتاز (يتغير الوقت المحدد مع الصعوبة)'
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
    ],
    it: [
      'Insieme compaiono un numero e un divisore',
      'Decidi in fretta se la divisione è esatta oppure no',
      'Superi il livello con almeno 12 risposte giuste entro il tempo limite (il tempo limite cambia con la difficoltà)'
    ],
    pt: [
      'Na tela aparecem um número e um divisor',
      'Decida rápido se a divisão é exata ou não é exata',
      'Acertar pelo menos 12 antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade)'
    ],
    ru: [
      'На экране число и делитель',
      'Быстро реши: делится нацело или нет',
      'Ответь верно на 12 вопросов и больше за отведённое время — пройдено (лимит зависит от сложности)'
    ],
    ja: [
      '画面に1つの数と1つの除数が出ます',
      '「割り切れる」か「割り切れない」かを素早く判断します',
      '制限時間内に 12問以上正解すればクリアです（制限時間は難易度によって変わります）'
    ],
    ko: [
      '화면에 하나의 수와 하나의 약수가 나옵니다',
      '「나누어떨어진다」인지 「나누어떨어지지 않는다」인지 빠르게 판단합니다',
      '제한 시간 안에 12문제 이상 맞히면 클리어입니다(제한 시간은 난이도에 따라 달라집니다)'
    ],
    ar: [
      'يظهر عدد ومقسوم عليه في وقت واحد',
      'احكم بسرعة: هل يقبل القسمة دون باقٍ؟',
      'اجب عن ١٢ سؤالًا صحيحًا أو أكثر قبل نفاد الوقت لتجتاز (يتغير الوقت المحدد مع الصعوبة)'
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
    ],
    it: [
      'Sullo schermo compare una torre di potenze a^(b^c)',
      'Calcolane il valore e scegli tra 4 candidati',
      'Normale: ricorda che si procede dall\'alto verso il basso, prima si calcola b^c, poi si eleva a alla potenza trovata. Superi il livello con almeno 6 risposte giuste su 8; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Uma torre de potências a^(b^c) aparece na tela',
      'Calcule o valor dela e escolha entre 4 candidatos',
      'No Normal: lembre que ela se resolve de cima — primeiro b^c, depois a elevado a esse resultado. Pelo menos 6 acertos em 8 perguntas concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'На экране степенная башня a^(b^c)',
      'Вычисли её значение и выбери из 4 вариантов',
      'Обычная: считай сверху вниз — сначала b^c, потом возводи a в эту степень. Из 8 вопросов верных нужно 6 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '画面に累乗の塔 a^(b^c) が出ます',
      'その値を計算し、4つの候補から1つ選びます',
      'ふつう：上から計算することに注意してください。まず b^c を計算し、それを指数にします。8問のうち 6問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '화면에 거듭제곱탑 a^(b^c)이 나옵니다',
      '그 값을 계산해 4개의 후보 중 하나를 고릅니다',
      '보통 난이도: 위에서 아래로 계산한다는 점에 주의합니다 — 먼저 b^c를 계산하고, 그것을 지수로 씁니다. 8문제 중 6문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يظهر على الشاشة برج أُسّي a^(b^c)',
      'احسب قيمته ثم اختر من بين ٤ مرشحين',
      'في العادي: تذكّر أنه يُحسب من الأعلى إلى الأسفل: احسب b^c أولًا ثم ارفع a إليه. واجتز بـ ٦ إجابات صحيحة أو أكثر من ٨؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Sullo schermo compare un numero n con 12 valori candidati qui sotto',
      'Tocca tutti i divisori di n; toccare un valore che non lo divide costa una vita',
      'Supera tutte e 4 le tappe senza perdere le tue 3 vite per passare'
    ],
    pt: [
      'Na tela aparece um número n, com 12 candidatos embaixo',
      'Toque em todos os divisores de n; encostar num número que não é divisor custa uma vida',
      'Passar as 4 fases sem perder as 3 vidas conclui o nível'
    ],
    ru: [
      'На экране число n, ниже 12 клеток с вариантами',
      'Нажми все делители n; тронул не делитель — минус жизнь',
      'Пройди 4 этапа, не потеряв 3 жизни, — пройдено'
    ],
    ja: [
      '画面に数 n があり、下に 12マスの候補の数が並びます',
      'n の約数をすべてタップします。約数でないものをタップするとライフが1つ減ります',
      'ライフ 3つ以内に 4ステージを突破すればクリアです'
    ],
    ko: [
      '화면에 수 n이 있고, 아래에 12칸의 후보 수가 있습니다',
      'n의 약수를 모두 탭합니다; 약수가 아닌 것을 건드리면 목숨이 하나 깎입니다',
      '목숨 3개 안에 4레벨을 돌파하면 클리어입니다'
    ],
    ar: [
      'يظهر عدد n وأدناه ١٢ قيمة مرشحة',
      'اضغط على كل قواسم n؛ ولمس عدد ليس قاسمًا يكلّفك حياة',
      'اجتز المراحل الأربع كلها دون أن تخسر حياتك الثلاث لتنجح'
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
    ],
    it: [
      'Tocca due caselle vicine',
      'Se la loro somma è anch\'essa un numero di Fibonacci si fondono in quella somma, e nell\'altra casella arriva un numero nuovo',
      'Fondendo arriva a 21 per superare il livello; con 3 errori fallisci'
    ],
    pt: [
      'Toque em duas casas vizinhas',
      'Se a soma dos dois também for um número de Fibonacci, eles se juntam nessa soma e a outra casa recebe um número novo',
      'Chegar a 21 nas fusões conclui o nível; 3 erros e você falha'
    ],
    ru: [
      'Нажми на две соседние клетки',
      'Если сумма двух чисел тоже число Фибоначчи, они сливаются в эту сумму, а в другую клетку приходит новое число',
      'Слей до 21 — пройдено; 3 ошибки — провал'
    ],
    ja: [
      '隣り合う2つのマスをタップします',
      '2つの数の合計もフィボナッチ数なら、それらは合計の数に合体し、もう片方のマスには新しい数が補充されます',
      '21 を作ればクリアです。3回まちがえると失敗です'
    ],
    ko: [
      '인접한 두 칸을 탭합니다',
      '두 수의 합도 피보나치 수이면 그 합으로 합쳐지고, 다른 칸에 새 수가 채워집니다',
      '21을 만들어 내면 클리어입니다; 3번 틀리면 실패입니다'
    ],
    ar: [
      'اضغط خليتين متجاورتين',
      'إذا كان مجموعهما عددًا فيبوناتشي أيضًا اندمجا فيه، وتأخذ الخلية الأخرى عددًا جديدًا',
      'اندمج حتى تبلغ ٢١ لتجتاز؛ وثلاثة أخطاء تعني الفشل'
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
    ],
    it: [
      '8 carte formano 4 coppie, e ogni coppia è fatta di due frazioni equivalenti (per esempio 1/2 e 2/4)',
      'Gira due carte alla volta: un abbinamento si blocca',
      'Abbina tutte e 4 le coppie entro il tempo limite (il tempo limite cambia con la difficoltà); se il tempo scade fallisci'
    ],
    pt: [
      '8 cartas formam pares, e cada par são duas frações de mesmo valor (como 1/2 e 2/4)',
      'Vire duas por vez; o par certo fica travado',
      'Formar os 4 pares antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade); se o tempo acabar, você falha'
    ],
    ru: [
      '8 карт образуют 4 пары, в каждой паре две равные дроби (например 1/2 и 2/4)',
      'Открывай по две за раз, совпадение фиксируется',
      'Собери все 4 пары за отведённое время — пройдено (лимит зависит от сложности); время вышло — провал'
    ],
    ja: [
      '8枚のカードが2枚1組になっており、各組は値が等しい2つの分数です（たとえば 1/2 と 2/4）',
      '一度に2枚めくり、組み合わせが合えば確定します',
      '制限時間内に 4組すべてそろえばクリアです（制限時間は難易度によって変わります）。時間を過ぎると失敗です'
    ],
    ko: [
      '8장의 카드가 두 장씩 짝을 이루며, 각 쌍은 값이 같은 두 분수입니다(예: 1/2과 2/4)',
      '한 번에 두 장을 뒤집어 짝이 맞으면 고정됩니다',
      '제한 시간 안에 4쌍을 모두 맞추면 클리어입니다(제한 시간은 난이도에 따라 달라집니다); 초과하면 실패입니다'
    ],
    ar: [
      'ثماني أوراق تشكّل ٤ أزواج — كل زوج كسران متساويان في القيمة، مثل ١/٢ و٢/٤',
      'اقلب ورقتين في المرة، والاقتران الصحيح يُقفل',
      'طابِق الأزواج الأربعة كلها قبل نفاد الوقت (يتغير الوقت المحدد مع الصعوبة)؛ والتجاوز يعني الفشل'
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
    ],
    it: [
      'Sullo schermo compare una disuguaglianza ax + c ⋚ k',
      'Risolvila in un intervallo per x e scegli una delle quattro risposte',
      'Superi il livello con 8 risposte giuste entro il tempo limite (il tempo limite cambia con la difficoltà); se il tempo finisce prima di arrivarci fallisci'
    ],
    pt: [
      'Na tela aparece uma inequação ax + c ⋚ k',
      'Resolva para a faixa de x e escolha uma das quatro respostas',
      'Acertar 8 antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade); se o tempo acabar antes da meta, você falha'
    ],
    ru: [
      'На экране неравенство ax + c ⋚ k',
      'Реши его в виде промежутка для x и выбери один из четырёх вариантов',
      'Ответь верно на 8 вопросов за отведённое время — пройдено (лимит зависит от сложности); время вышло без нужного счёта — провал'
    ],
    ja: [
      '画面に不等式 ax + c ⋚ k が出ます',
      'x の範囲の形に解いて、4択から1つ選びます',
      '制限時間内に 8問正解すればクリアです（制限時間は難易度によって変わります）。時間切れで基準に届いていなければ失敗です'
    ],
    ko: [
      '화면에 부등식 ax + c ⋚ k가 나옵니다',
      '그것을 x의 범위로 풀어 사지선다에서 고릅니다',
      '제한 시간 안에 8문제를 맞히면 클리어입니다(제한 시간은 난이도에 따라 달라집니다); 시간이 다 될 때까지 기준에 못 미치면 실패입니다'
    ],
    ar: [
      'تظهر متباينة ax + c ⋚ k',
      'حُلّها إلى مجال لـ x ثم اختر واحدة من أربع إجابات',
      'اجب عن ٨ أسئلة صحيحة قبل نفاد الوقت (يتغير الوقت المحدد مع الصعوبة)؛ وإذا نفد الوقت دون ذلك فشلت'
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
    ],
    it: [
      'In un quadrato magico 3×3 mancano 4 caselle: scegli i numeri dal vassoio per riempirle',
      'Una volta riempito, le otto linee (3 righe + 3 colonne + 2 diagonali) devono avere tutte la stessa somma',
      'Supera 3 tappe entro il tempo limite (il tempo limite cambia con la difficoltà); se il tempo scade o fai 4 errori fallisci'
    ],
    pt: [
      'Faltam 4 casas num quadrado mágico 3×3: escolha números da bandeja para preencher',
      'Ao completar, as oito linhas (3 linhas, 3 colunas e 2 diagonais) precisam ter a mesma soma',
      'Passar 3 fases antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade); se o tempo acabar ou houver 4 erros, você falha'
    ],
    ru: [
      'В магическом квадрате 3×3 не хватает 4 клеток — выбери числа с лотка и впиши их',
      'После заполнения проверяются все восемь линий (3 строки + 3 столбца + 2 диагонали): суммы должны совпадать',
      'Пройди 3 этапа за отведённое время — пройдено (лимит зависит от сложности); время вышло или 4 ошибки — провал'
    ],
    ja: [
      '3×3 の魔方陣から 4マスが抜けているので、トレイから数字を選んで埋め戻します',
      '埋め終わると8本の線（3行 + 3列 + 対角線 2本）の合計がすべて等しいかを検証します',
      '制限時間内に 3ステージクリアすればクリアです（制限時間は難易度によって変わります）。時間切れか、4回まちがえると失敗です'
    ],
    ko: [
      '3×3 마방진에서 4칸이 비어 있고, 트레이에서 숫자를 골라 되돌려 채웁니다',
      '다 채우면 여덟 줄(3행 + 3열 + 대각선 2개)의 합이 모두 같은지 검증합니다',
      '제한 시간 안에 3레벨을 넘으면 클리어입니다(제한 시간은 난이도에 따라 달라집니다); 시간을 초과하거나 4번 틀리면 실패입니다'
    ],
    ar: [
      'أربع خلايا ناقصة من مربع سحري ٣×٣ — اختر أرقامًا من شريط الأرقام لملئها',
      'بعد الاكتمال يُتحقق من أن مجموع الخطوط الثمانية (٣ صفوف و٣ أعمدة وقطرين) واحد',
      'اجتز ٣ مراحل قبل نفاد الوقت (يتغير الوقت المحدد مع الصعوبة)؛ ونفاد الوقت أو أربعة أخطاء يعني الفشل'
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
    ],
    it: [
      'Sullo schermo una serie di numeri da sommare e sottrarre di seguito (elencati come le pietre di un abaco)',
      'Calcola a mente il risultato finale della somma algebrica di cinque numeri',
      'Scegli una delle quattro risposte; superi il livello con 8 risposte giuste entro il tempo limite (il tempo limite cambia con la difficoltà)'
    ],
    pt: [
      'Na tela uma sequência de números é somada e subtraída em fila, como contas de ábaco enfileiradas',
      'Faça de cabeça o resultado final da soma e subtração de cinco números',
      'Escolha uma das quatro respostas; acertar 8 antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade)'
    ],
    ru: [
      'На экране цепочка чисел, которые подряд складываются и вычитаются (выложены, как бусины на счётах)',
      'Пять чисел в цепочке сложения и вычитания — посчитай итог в уме',
      'Выбери один из четырёх ответов; ответь верно на 8 вопросов за отведённое время — пройдено (лимит зависит от сложности)'
    ],
    ja: [
      '画面に数が並び、次々と足したり引いたりします（算盤の珠のように並べて示されます）',
      '5つの数の足し引きを、暗算で最終結果まで求めます',
      '4択で答えます。制限時間内に 8問正解すればクリアです（制限時間は難易度によって変わります）'
    ],
    ko: [
      '화면에 여러 수가 연달아 더해지고 빼집니다(주판의 알처럼 늘어놓입니다)',
      '다섯 수의 연속 덧셈·뺄셈을 암산해 최종 결과를 냅니다',
      '사지선다로 답합니다; 제한 시간 안에 8문제를 맞히면 클리어입니다(제한 시간은 난이도에 따라 달라집니다)'
    ],
    ar: [
      'تأتي سلسلة أعداد تُجمع وتُطرح على التوالي، مصفوفة كخرز المعداد',
      'احسب النتيجة النهائية لمجموع الحدود الخمسة ذهنيًا',
      'اختر واحدة من أربع؛ واجب عن ٨ أسئلة صحيحة قبل نفاد الوقت (يتغير الوقت المحدد مع الصعوبة)'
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
    ],
    it: [
      'Compare una data (un giorno qualsiasi tra il 1995 e il 2035)',
      'Scegli tra i sette giorni della settimana quello in cui è caduta davvero',
      'Superi il livello con 6 risposte giuste entro il tempo limite (il tempo limite cambia con la difficoltà)'
    ],
    pt: [
      'Aparece uma data (qualquer dia entre 1995 e 2035)',
      'Escolha, entre os sete dias da semana, em que dia ela realmente caiu',
      'Acertar 6 antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade)'
    ],
    ru: [
      'Дана дата (любой день между 1995 и 2035 годом)',
      'Из семи дней недели выбери тот, на который она действительно пришлась',
      'Ответь верно на 6 вопросов за отведённое время — пройдено (лимит зависит от сложности)'
    ],
    ja: [
      'ある日付が出ます（1995 年から 2035 年までの任意の1日）',
      '7つの曜日から、実際の曜日を選びます',
      '制限時間内に 6問正解すればクリアです（制限時間は難易度によって変わります）'
    ],
    ko: [
      '날짜가 하나 주어집니다(1995년부터 2035년 사이의 아무 날)',
      '일곱 요일 중에서 그날이 실제로 무슨 요일인지 고릅니다',
      '제한 시간 안에 6문제를 맞히면 클리어입니다(제한 시간은 난이도에 따라 달라집니다)'
    ],
    ar: [
      'يظهر أي تاريخ بين عامي ١٩٩٥ و٢٠٣٥',
      'اختر من بين أيام الأسبوع السبعة اليوم الذي وقع فيه فعلًا',
      'اجب عن ٦ أسئلة صحيحة قبل نفاد الوقت (يتغير الوقت المحدد مع الصعوبة)'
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
    ],
    it: [
      'Sono le N in punto: che ora sarà tra M ore (o com\'era M ore fa)?',
      'Si calcola modulo 12: passate le 12 l\'orologio ricomincia da capo',
      'Normale: quattro risposte tra cui scegliere, 8 domande in tutto; superi il livello con almeno 6 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'São N horas: que horas serão daqui a M horas (ou M horas atrás)?',
      'Calcule módulo 12: passando das 12 horas, o relógio dá a volta',
      'No Normal: 8 perguntas com quatro opções cada; pelo menos 6 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Сейчас N часов — сколько будет через M часов (или сколько было M часов назад)?',
      'Считай по модулю 12 — после 12 стрелка заворачивает обратно',
      'Обычная: четыре варианта ответа, всего 8 вопросов; верных нужно 6 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      'いま N 時です。M 時間後（または M 時間前）は何時でしょう？',
      '12 を法として計算します。12 を超えたら最初に戻ります',
      'ふつう：4択で全 8問です。6問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '지금이 N시일 때, M시간 뒤(또는 M시간 전)는 몇 시입니까?',
      '12를 법으로 계산합니다 — 12시를 넘으면 다시 돌아옵니다',
      '보통 난이도: 사지선다로 답하며 모두 8문제입니다; 6문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'الساعة الآن N — كم ستكون بعد M ساعة (أو كم كانت قبل M ساعة)؟',
      'احسب بالباقي على ١٢ — فالساعة تدور وتعود',
      'في العادي: ٨ أسئلة بأربعة خيارات لكل سؤال؛ واجتز بـ ٦ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Un numero obiettivo va spezzato in due parti',
      'Una parte è già data: scegli l\'altra tra quattro opzioni',
      'Normale: 10 domande in tutto, superi con almeno 8 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Um número-alvo precisa ser dividido em duas partes',
      'Uma das partes já está dada: complete a outra escolhendo entre 4 opções',
      'No Normal: 10 perguntas ao todo, e pelo menos 8 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Целевое число нужно разложить на две части',
      'Одна часть уже дана — добавь вторую из четырёх вариантов',
      'Обычная: всего 10 вопросов, верных нужно 8 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      'ある目標の数を2つの部分に分けます',
      '片方はすでに示されているので、もう片方を4つの選択肢から補います',
      'ふつう：全 10問、8問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '하나의 목표 수를 두 부분으로 나눠야 합니다',
      '한쪽 부분은 이미 주어져 있으므로, 네 보기 중에서 다른 한쪽을 골라 채웁니다',
      '보통 난이도: 모두 10문제 중 8문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'عدد مستهدف يجب تفكيكه إلى جزأين',
      'الجزء الأول معطى — اختر الجزء الناقص من بين أربعة خيارات',
      'في العادي: ١٠ أسئلة إجمالًا؛ واجتز بـ ٨ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Compare un\'espressione di moltiplicazione, divisione o percentuale',
      'Non serve il valore esatto: scegli tra quattro opzioni la stima più vicina',
      'Il numero di domande dipende dalla difficoltà (6 / 8 / 10); superi il livello con circa il 70% di risposte giuste'
    ],
    pt: [
      'Aparece uma conta de multiplicação, de divisão ou de porcentagem',
      'Não precisa do valor exato: escolha entre 4 opções a estimativa mais próxima',
      'O número de perguntas depende da dificuldade (6 / 8 / 10), e acertar cerca de 70% conclui o nível'
    ],
    ru: [
      'Дано выражение на умножение, деление или проценты',
      'Точное значение не нужно — выбери из четырёх вариантов самую близкую оценку',
      'Число вопросов зависит от сложности (6 / 8 / 10), пройдено при примерно 70% верных'
    ],
    ja: [
      '掛け算・割り算・百分率の式が出ます',
      '正確な値を出す必要はありません。4つの選択肢から、いちばん近い概算を選びます',
      '問題数は難易度によって変わります（6 / 8 / 10 問）。およそ 7割正解すればクリアです'
    ],
    ko: [
      '곱셈, 나눗셈 또는 백분율 계산식이 주어집니다',
      '정확한 값을 계산할 필요는 없습니다 — 네 보기 중 가장 가까운 어림값을 고릅니다',
      '문제 수는 난이도에 따라 다르며(6 / 8 / 10문제), 약 70%를 맞히면 클리어입니다'
    ],
    ar: [
      'يظهر تعبير ضرب أو قسمة أو نسبة مئوية',
      'لا حاجة إلى القيمة الدقيقة — اختر أقرب تقدير من بين أربعة خيارات',
      'يتغير عدد الأسئلة مع الصعوبة (٦ / ٨ / ١٠)؛ واجتز بنحو ٧٠٪ إجابات صحيحة'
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
    ],
    it: [
      'Rispondi di fila a domande sulle percentuali entro il tempo limite: calcola una percentuale o trova la quota (il tempo limite cambia con la difficoltà)',
      'Quattro risposte tra cui scegliere',
      'Superi il livello con 12 risposte giuste; se il tempo va a zero senza arrivarci, fallisci'
    ],
    pt: [
      'Responda porcentagens sem parar antes do tempo acabar: achar a porcentagem ou a fatia (o tempo limite varia com a dificuldade)',
      'Quatro opções em cada pergunta',
      'Acertar 12 conclui o nível; se o tempo zerar antes da meta, você falha'
    ],
    ru: [
      'На время отвечай подряд на задачи с процентами: найти процент или найти долю (лимит зависит от сложности)',
      'В каждом задании четыре варианта ответа',
      'Ответь верно на 12 вопросов — пройдено; время вышло раньше — провал'
    ],
    ja: [
      '制限時間内に百分率の問題を続けて解きます。何パーセントかを求める問題と、割合を求める問題です（制限時間は難易度によって変わります）',
      '4択で答えます',
      '12問正解すればクリアです。時間が 0 になっても基準に届いていなければ失敗です'
    ],
    ko: [
      '제한 시간 안에 백분율 문제를 연달아 풉니다: 몇 퍼센트인지 구하거나 비율을 구합니다(제한 시간은 난이도에 따라 달라집니다)',
      '사지선다로 답합니다',
      '12문제를 맞히면 클리어입니다; 시간이 0이 될 때까지 기준에 못 미치면 실패입니다'
    ],
    ar: [
      'أجب عن أسئلة النسب المئوية بلا توقف قبل نفاد الوقت — إيجاد نسبة مئوية أو إيجاد الحصة (يتغير الوقت المحدد مع الصعوبة)',
      'أربعة خيارات في كل مرة',
      'اجب عن ١٢ سؤالًا صحيحًا لتجتاز؛ وإذا نفد الوقت دون ذلك فشلت'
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
    ],
    it: [
      'Sullo schermo compare una disuguaglianza lineare a un\'incognita',
      'Calcola il suo insieme di soluzioni e tocca quello giusto tra 4',
      'Il numero di domande cambia con la difficoltà (10 in Normale); superi il livello con circa il 70% di risposte giuste'
    ],
    pt: [
      'Na tela aparece uma inequação linear de uma incógnita',
      'Calcule o conjunto-solução e toque no correto entre 4 conjuntos',
      'O número de perguntas varia com a dificuldade (10 no Normal); acertar cerca de 70% conclui o nível'
    ],
    ru: [
      'На экране линейное неравенство с одной переменной',
      'Найди его множество решений и нажми верное из 4',
      'Число вопросов зависит от сложности (на обычной 10); пройдено при примерно семи верных из десяти'
    ],
    ja: [
      '画面に1次不等式が出ます',
      'その解集合を求め、4つの解集合から正しいものをタップします',
      '問題数は難易度によって変わります（ふつうは 10問）。およそ 7割正解すればクリアです'
    ],
    ko: [
      '화면에 일차부등식이 하나 나옵니다',
      '그 해집합을 구해 4개의 해집합 중 맞는 것을 탭합니다',
      '문제 수는 난이도에 따라 달라지며(보통 10문제), 약 70%를 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر متباينة خطية بمتغيّر واحد',
      'احسب مجموعة حلولها ثم اضغط على المجموعة الصحيحة من بين ٤',
      'يتغير عدد الأسئلة مع الصعوبة (١٠ في العادي)؛ واجتز بنحو سبع إجابات صحيحة من عشر'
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
    ],
    it: [
      'Un numero in base b viene «spostato a sinistra di k posizioni», cioè aggiungendo k 0 in fondo',
      'Scegline il valore decimale: aggiungere k 0 in fondo equivale a moltiplicare per b elevato alla k',
      'Normale: quattro risposte, 10 domande e almeno 7 giuste per superare il livello, ma con 3 risposte sbagliate fallisci; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Um número na base b é deslocado k casas para a esquerda, o que acrescenta k dígitos 0 no fim',
      'Escolha o valor decimal correspondente: acrescentar k dígitos 0 equivale a multiplicar por b elevado a k',
      'No Normal: quatro opções, 10 perguntas e pelo menos 7 acertos concluem o nível, mas 3 erros já fazem você falhar; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Число в системе счисления b сдвигают «влево на k разрядов» — дописывают k нулей (0) в конце',
      'Выбери его десятичное значение: k нулей в конце это умножение на b в степени k',
      'Обычная: четыре варианта, из 10 вопросов верных нужно 7 и больше; 3 ошибки — провал; число вопросов и порог зависят от сложности'
    ],
    ja: [
      'b 進数で数を「左に k 桁シフト」します。つまり末尾に 0 を k 個付けます',
      'それに対応する10進数の値を選びます。0 を k 個付けるのは b の k 乗を掛けるのと同じです',
      'ふつう：4択で 10問、7問以上正解でクリアです。ただし3回まちがえると失敗です。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      'b진법에서 어떤 수를 「왼쪽으로 k자리 옮기는」 것, 즉 끝에 0을 k개 붙이는 것입니다',
      '그것에 대응하는 십진수 값을 고릅니다 — 0을 k개 붙이는 것은 b의 k제곱을 곱하는 것과 같습니다',
      '보통 난이도: 사지선다로 10문제 중 7문제 이상 맞히면 클리어입니다; 3번 틀리면 실패합니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'عدد في الأساس b تُزاح به k خانة إلى اليسار — أي تُضاف إليه k من الأصفار',
      'اختر قيمته العشرية: إضافة k من الأصفار تعني ضربه في b مرفوعًا إلى k',
      'في العادي: أربعة خيارات و١٠ أسئلة؛ اجتز بـ ٧ إجابات صحيحة أو أكثر، لكن ٣ إجابات خاطئة تعني الفشل؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Compare una matrice 4×4 di 0 e 1',
      'Trova il suo rango su GF(2), cioè il numero di righe non nulle dopo l\'eliminazione di Gauss',
      'Normale: su GF(2) eliminare per colonne è solo XOR bit a bit; quattro risposte, 8 domande e almeno 6 giuste per superare il livello; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Aparece uma matriz 4×4 de 0 e 1',
      'Ache o posto dela em GF(2), ou seja, o número de linhas não nulas depois da eliminação de Gauss',
      'No Normal: em GF(2) a eliminação é só XOR bit a bit; quatro opções, 8 perguntas e pelo menos 6 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Дана матрица 4×4 из 0 и 1',
      'Найди её ранг по модулю 2 (GF(2)), то есть число ненулевых строк после метода Гаусса',
      'Обычная: над GF(2) «вычитание одинаковых столбцов» это побитовый XOR; четыре варианта, из 8 вопросов верных нужно 6 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '4×4 の 0/1 行列が出ます',
      '法 2（GF(2)）での階数を求めます。ガウスの消去法のあとに残る非零行の数です',
      'ふつう：法 2 では「同じ列を打ち消す」ことがビットごとの XOR になります。4択で 8問、6問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '4×4의 0/1 행렬이 주어집니다',
      '그것의 법 2(GF(2)) 위에서의 계수, 즉 가우스 소거 후 0이 아닌 행의 개수를 계산합니다',
      '보통 난이도: 법 2에서 「같은 열끼리 상쇄」는 비트 XOR입니다; 사지선다로 8문제 중 6문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تظهر مصفوفة ٤×٤ من الأصفار والآحاد',
      'جد رتبتها في GF(٢) — أي عدد الصفوف غير الصفرية بعد الحذف الغاوسي',
      'في العادي: في GF(٢) الحذف هو مجرد XOR بالبتات؛ أربعة خيارات و٨ أسئلة، واجتز بـ ٦ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Il piatto destro ha un solo peso per ciascuno di 1, 2, 4, 8, 16, 32 e 64',
      'Ognuno vale «dentro = 1, fuori = 0»: metti gli interruttori in modo che il totale dia esattamente il peso dell\'oggetto',
      'Superi il livello completando di fila la quota della difficoltà (4 / 6 / 8 tappe); se sovraccarichi anche una sola, la bilancia si ribalta e fallisci sul posto'
    ],
    pt: [
      'O prato direito só tem um peso de cada: 1, 2, 4, 8, 16, 32 e 64',
      'Cada um vale «dentro = 1, fora = 0»: ajuste os interruptores até a soma dar exatamente o peso do objeto',
      'Cumprir a cota da dificuldade sem errar nenhuma rodada (4 / 6 / 8) conclui o nível; se o prato passar do peso em qualquer rodada, a balança tomba e você falha na hora'
    ],
    ru: [
      'На правой чаше по одной гире 1, 2, 4, 8, 16, 32 и 64',
      'Каждая «стоит = 1, не стоит = 0» — переключай так, чтобы сумма точно равнялась весу груза',
      'Пройди подряд нужное для сложности число этапов (4 / 6 / 8) — пройдено; если хоть раз перевесишь, весы сразу опрокинутся и это провал'
    ],
    ja: [
      '右の皿には 1、2、4、8、16、32、64 の分銅がそれぞれ1枚だけあります',
      '各分銅は「載せる = 1、載せない = 0」です。合計がちょうど物の重さになるようにスイッチを切り替えます',
      'このレベルのラウンド数（4 / 6 / 8 回）を連続で通過すればクリアです。どのラウンドでも重すぎると天秤がすぐ傾き、その場で失敗です'
    ],
    ko: [
      '오른쪽 접시에는 1, 2, 4, 8, 16, 32, 64 분동이 각각 하나씩만 있습니다',
      '각 분동은 「놓으면 1, 놓지 않으면 0」이며, 스위치를 조절해 합이 물체 무게와 정확히 같게 만듭니다',
      '이 단계의 레벨 수(4 / 6 / 8레벨)를 연속으로 넘으면 클리어입니다; 어느 레벨에서든 무거워지면 저울이 곧바로 기울어 바로 실패입니다'
    ],
    ar: [
      'في الكفة اليمنى ثقل واحد فقط من كل من: ١ و٢ و٤ و٨ و١٦ و٣٢ و٦٤',
      'كل ثقل «داخل = ١، خارج = ٠»؛ اضبط المفاتيح بحيث يساوي المجموع وزن الجسم تمامًا',
      'اجتز حصة هذا المستوى متتالية (٤ / ٦ / ٨ مراحل)؛ وأي زيادة في إحداها تقلب الميزان وتفشل فورًا'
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
    ],
    it: [
      'Compaiono due frazioni',
      'Scegli il loro minimo comun denominatore (il mcm = prodotto dei denominatori ÷ massimo comune divisore)',
      'Normale: quattro risposte, e dopo la scelta vedi anche le frazioni portate a comune denominatore; superi il livello con almeno 6 risposte giuste su 8; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Aparecem duas frações',
      'Escolha o menor denominador comum delas (o mmc = os dois denominadores multiplicados ÷ o mdc)',
      'No Normal: quatro opções, e as frações convertidas aparecem depois; pelo menos 6 acertos em 8 concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Даны две дроби',
      'Выбери их наименьший общий знаменатель (НОК = произведение знаменателей ÷ НОД)',
      'Обычная: четыре варианта, после ответа ещё показывают приведённые дроби; из 8 вопросов верных нужно 6 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '2つの分数が出ます',
      'それらの最小公分母を選びます（最小公倍数 = 2つの分母の積 ÷ 最大公約数）',
      'ふつう：4択で、選んだあとに通分した結果も表示されます。8問のうち 6問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '두 분수가 주어집니다',
      '그것들의 최소공분모를 고릅니다(최소공배수 = 두 분모의 곱 ÷ 최대공약수)',
      '보통 난이도: 사지선다이며, 고르면 통분 결과도 함께 표시됩니다; 8문제 중 6문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يظهر كسران',
      'اختر أصغر مقام مشترك بينهما — وهو المضاعف المشترك الأصغر = حاصل ضرب المقامين ÷ القاسم المشترك الأكبر',
      'في العادي: أربعة خيارات، وتُعرض بعد الاختيار الكسور بعد توحيد المقام؛ واجتز بـ ٦ إجابات صحيحة أو أكثر من ٨؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Ti viene mostrata una frazione',
      'Scegli tra quattro frazioni quella equivalente (per esempio 1/2 e 2/4)',
      'Normale: 8 domande in tutto, superi con almeno 6 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Aparece uma fração',
      'Escolha entre quatro frações a que tem o mesmo valor (como 1/2 e 2/4)',
      'No Normal: 8 perguntas ao todo, e pelo menos 6 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Дана одна дробь',
      'Выбери из четырёх дробей ту, что равна ей (например 1/2 и 2/4)',
      'Обычная: всего 8 вопросов, верных нужно 6 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '1つの分数が出ます',
      '4つの分数から、値が等しいものを選びます（たとえば 1/2 と 2/4）',
      'ふつう：全 8問、6問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '분수가 하나 주어집니다',
      '네 분수 중 값이 같은 것을 고릅니다(예: 1/2과 2/4)',
      '보통 난이도: 모두 8문제 중 6문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يُعرض كسر واحد',
      'اختر الكسر المساوي له من بين أربعة كسور (مثل ١/٢ و٢/٤)',
      'في العادي: ٨ أسئلة إجمالًا؛ واجتز بـ ٦ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'La domanda dà una frazione',
      'Illumina lo stesso numero di fette di pizza indicate dalla frazione e tocca «conferma» per verificare',
      'Il numero di round dipende dalla difficoltà (4 facile / 6 normale / 8 difficile): raggiungi la soglia (3 / 5 / 7) per superare il livello'
    ],
    pt: [
      'A tarefa mostra uma fração',
      'Acenda a mesma quantidade de fatias de pizza indicada por ela e toque em confirmar para checar',
      'O número de rodadas depende da dificuldade (4 fácil, 6 normal, 8 difícil), e chegar à meta (3 / 5 / 7) conclui o nível'
    ],
    ru: [
      'В задании дана дробь',
      'Зажги по этой дроби столько же кусков пиццы и нажми «Подтвердить» для проверки',
      'Число раундов зависит от сложности (4 на лёгкой / 6 на обычной / 8 на трудной); дойди до порога (3 / 5 / 7) — пройдено'
    ],
    ja: [
      '問題で1つの分数が出ます',
      'その分数のとおりにピザの一切れを同じ数だけ点灯させ、「確認」をタップして判定します',
      '問題数は難易度によって変わります（やさしい 4 / ふつう 6 / むずかしい 8）。クリア条件（3 / 5 / 7 問）に届くまで正解すればクリアです'
    ],
    ko: [
      '문제에서 분수가 하나 주어집니다',
      '그 분수만큼 피자 조각을 켜고, 「확인」을 탭하면 판정합니다',
      '문제 수는 난이도에 따라 다르며(쉬움 4 / 보통 6 / 어려움 8), 클리어 기준(3 / 5 / 7)만큼 맞히면 클리어입니다'
    ],
    ar: [
      'يُعطى كسر',
      'أضِئ عددًا مماثلًا من شرائح البيتزا ثم اضغط «تأكيد» للحكم',
      'يتغير عدد الجولات مع الصعوبة (٤ سهل / ٦ عادي / ٨ صعب)، وتجتاز ببلوغ حد الاجتياز (٣ / ٥ / ٧)'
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
    ],
    it: [
      'Su ogni piatto della bilancia c\'è un\'espressione',
      'Confrontale e scegli il segno giusto tra <, = e >',
      'Normale: 8 domande in tutto, superi con almeno 6 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Cada prato da balança tem uma expressão',
      'Compare as duas e escolha o sinal correto: <, = ou >',
      'No Normal: 8 perguntas ao todo, e pelo menos 6 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'На каждой чаше весов стоит выражение',
      'Сравни их и выбери верный знак <, = или >',
      'Обычная: всего 8 вопросов, верных нужно 6 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '天秤の両側にそれぞれ式があります',
      '大きさを比べて、正しい < 、= 、> を選びます',
      'ふつう：全 8問、6問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '저울 양쪽에 각각 하나의 식이 있습니다',
      '둘의 크기를 비교해 맞는 <, =, >를 고릅니다',
      '보통 난이도: 모두 8문제 중 6문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'كل كفة من الميزان تحمل تعبيرًا',
      'قارن بينهما واختر إشارة < أو = أو > الصحيحة',
      'في العادي: ٨ أسئلة إجمالًا؛ واجتز بـ ٦ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Ti vengono date due matrici 2×2 A e B',
      'Trova un elemento specifico del prodotto C: la riga di A e la colonna di B che servono vengono evidenziate',
      'Superi il livello con 8 risposte giuste entro il tempo limite (il tempo limite cambia con la difficoltà); quando il tempo va a zero fallisci'
    ],
    pt: [
      'Aparecem duas matrizes 2×2, A e B',
      'Calcule o elemento pedido do produto C: a linha de A e a coluna de B envolvidas ficam destacadas',
      'Acertar 8 antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade); quando o relógio zera, você falha'
    ],
    ru: [
      'Даны две матрицы 2×2: A и B',
      'Найди указанный элемент произведения C — нужная строка A и нужный столбец B подсвечиваются',
      'Ответь верно на 8 вопросов за отведённое время — пройдено (лимит зависит от сложности); время вышло — провал'
    ],
    ja: [
      '2×2 の行列 A と B が出ます',
      '積 C の指定された要素を求めます。A のその行と B のその列がハイライトされます',
      '制限時間内に 8問正解すればクリアです（制限時間は難易度によって変わります）。時間が 0 になると失敗です'
    ],
    ko: [
      '2×2 행렬 A와 B가 주어집니다',
      '곱 C의 지정된 성분을 구합니다 — A의 그 행과 B의 그 열이 강조 표시됩니다',
      '제한 시간 안에 8문제를 맞히면 클리어입니다(제한 시간은 난이도에 따라 달라집니다); 시간이 0이 되면 실패입니다'
    ],
    ar: [
      'تظهر مصفوفتان ٢×٢ هما A و B',
      'جد عنصرًا معلومًا من حاصل الضرب C — ويبرز صف A والعمود B اللازمان',
      'اجب عن ٨ أسئلة صحيحة قبل نفاد الوقت (يتغير الوقت المحدد مع الصعوبة)؛ وإذا وصل الوقت إلى الصفر فشلت'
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
    ],
    it: [
      'A sinistra 3 espressioni «A × B», in basso 3 matrici prodotto mescolate',
      'Tocca una a sinistra e una a destra: un abbinamento giusto si blocca',
      'Completa 3 tabelloni (3 coppie ciascuno) entro il tempo limite (il tempo limite cambia con la difficoltà)'
    ],
    pt: [
      'À esquerda ficam 3 contas «A × B» e embaixo 3 matrizes produto fora de ordem',
      'Toque num de cada lado: o par certo fica travado',
      'Completar 3 pranchas (cada uma com 3 pares) antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade)'
    ],
    ru: [
      'Слева 3 выражения «A × B», внизу 3 перемешанные матрицы-произведения',
      'Нажми один слева и один справа — верная пара фиксируется',
      'Пройди 3 поля (по 3 пары на каждом) за отведённое время — пройдено (лимит зависит от сложности)'
    ],
    ja: [
      '左に「A × B」の式が3つ、下に順番をばらした積の行列が3つ並びます',
      '左を1つ、右を1つタップし、組み合わせが正しければ確定します',
      '制限時間内に 3枚のボード（各 3組）を完成させればクリアです（制限時間は難易度によって変わります）'
    ],
    ko: [
      '왼쪽에 3개의 「A × B」 식이, 아래쪽에 순서가 뒤섞인 곱 행렬 3개가 있습니다',
      '왼쪽에서 하나, 오른쪽에서 하나를 탭해 짝이 맞으면 고정됩니다',
      '제한 시간 안에 3개의 문제판(각 판에 3쌍)을 완료하면 클리어입니다(제한 시간은 난이도에 따라 달라집니다)'
    ],
    ar: [
      'على اليسار ٣ تعبيرات «A × B»، وأدناه ٣ مصفوفات حاصل ضرب مبعثرة',
      'اضغط واحدًا من كل جانب، فالاقتران الصحيح يُقفل',
      'أكمل ٣ لوحات (كل لوحة ٣ أزواج) قبل نفاد الوقت (يتغير الوقت المحدد مع الصعوبة)'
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
    ],
    it: [
      'Una griglia di numeri 3×3 con una casella tolta',
      'In ogni riga il terzo numero si ottiene dai primi due con la stessa regola',
      'Trova la regola e riempi la casella mancante; superi il livello con 8 risposte giuste entro il tempo limite (il tempo limite cambia con la difficoltà)'
    ],
    pt: [
      'Uma grade 3×3 de números, com uma casa apagada',
      'Em cada linha, o terceiro número sai dos dois primeiros pela mesma regra',
      'Descubra a regra e preencha a casa que falta; acertar 8 antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade)'
    ],
    ru: [
      'Числовая сетка 3×3, одна клетка вырезана',
      'Третье число в каждой строке получается из первых двух по одному и тому же правилу',
      'Найди это правило и заполни пропуск; ответь верно на 8 вопросов за отведённое время — пройдено (лимит зависит от сложности)'
    ],
    ja: [
      '3×3 の数の並びがあり、1マスが抜けています',
      '各行の3番目の数は、前の2つから同じ規則で計算されたものです',
      'その規則を見つけて抜けたマスを埋めます。制限時間内に 8問正解すればクリアです（制限時間は難易度によって変わります）'
    ],
    ko: [
      '3×3의 수 배열이 있고, 그중 한 칸이 비어 있습니다',
      '각 행의 세 번째 수는 앞의 두 수로부터 같은 규칙으로 계산됩니다',
      '이 규칙을 찾아 빈칸을 채웁니다; 제한 시간 안에 8문제를 맞히면 클리어입니다(제한 시간은 난이도에 따라 달라집니다)'
    ],
    ar: [
      'شبكة أعداد ٣×٣ ناقصة خلية واحدة',
      'في كل صف يُحسب الرقم الثالث من الأولين بالقاعدة نفسها',
      'جد القاعدة واملأ الخلية الناقصة؛ واجب عن ٨ أسئلة صحيحة قبل نفاد الوقت (يتغير الوقت المحدد مع الصعوبة)'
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
    ],
    it: [
      'Il quadrante dell\'orologio indica una certa ora',
      'Spostalo avanti o indietro di un certo numero di ore e scegli dove finisce, modulo 12',
      'Superi il livello con abbastanza risposte giuste (il numero di domande e il tempo limite cambiano con la difficoltà); quando il tempo va a zero fallisci'
    ],
    pt: [
      'Um mostrador de relógio aponta para certa hora',
      'Gire para a frente ou para trás o número de horas dado e escolha onde ele para, módulo 12',
      'Acertos suficientes concluem o nível (o número de perguntas e o tempo limite variam com a dificuldade); quando o relógio zera, você falha'
    ],
    ru: [
      'Стрелка часов стоит на каком-то часе',
      'Переведи её вперёд или назад на несколько часов и выбери, на какой час она встанет (по модулю 12)',
      'Верных ответов нужно достаточно (число вопросов и лимит времени зависят от сложности); время вышло — провал'
    ],
    ja: [
      '時計の針がある時刻を指しています',
      '何時間か進めるか戻して、最後にどの時刻になるかを選びます（12 を法として計算します）',
      '決められた数だけ正解すればクリアです（問題数と制限時間は難易度によって変わります）。時間が 0 になると失敗です'
    ],
    ko: [
      '시계 면이 어느 한 지점을 가리키고 있습니다',
      '몇 시간 앞이나 뒤로 돌렸을 때 마지막으로 어느 지점에 오는지 고릅니다(12를 법으로 계산합니다)',
      '충분히 많이 맞히면 클리어입니다(문제 수와 제한 시간은 난이도에 따라 달라집니다); 시간이 0이 되면 실패입니다'
    ],
    ar: [
      'وجه ساعة يشير إلى ساعة معينة',
      'حرّكها إلى الأمام أو الخلف بعدد معطى من الساعات ثم اختر موضع استقرارها، بالباقي على ١٢',
      'اجب عن أسئلة صحيحة كافية لتجتاز (يتغير عدد الأسئلة والوقت المحدد مع الصعوبة)؛ وإذا وصل الوقت إلى الصفر فشلت'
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
    ],
    it: [
      'In una griglia 5×5 è nascosto un percorso, con la partenza già indicata',
      'Puoi solo passare a una casella vicina di lato il cui valore è esattamente +1 (dopo 8 si torna a 0)',
      'Percorri tutto il cammino: 6 caselle superano il livello, con 3 passi sbagliati fallisci'
    ],
    pt: [
      'Um caminho escondido atravessa uma grade 5×5, com o início já marcado',
      'Só se pode ir para uma casa vizinha em cima, embaixo, à esquerda ou à direita cujo valor seja exatamente 1 maior, voltando do 8 para o 0',
      'Percorra o caminho todo: 6 casas concluem o nível, e 3 passos errados fazem você falhar'
    ],
    ru: [
      'В сетке 5×5 спрятан путь, начало уже показано',
      'Шагать можно только на соседнюю по вертикали или горизонтали клетку, значение которой ровно на 1 больше (после 8 снова 0)',
      'Пройди весь путь: 6 клеток — пройдено, 3 неверных шага — провал'
    ],
    ja: [
      '5×5 のマスに1本の道が隠れていて、スタート地点は示されています',
      '上下左右に隣り合っていて、値がちょうど +1 のマスにしか進めません（8 まで行ったら 0 に戻ります）',
      '道を最後までたどります。6マス進めばクリアで、3回まちがえると失敗です'
    ],
    ko: [
      '5×5의 칸 안에 길이 하나 숨어 있고, 시작점은 이미 주어져 있습니다',
      '매번 상하좌우로 인접하면서 값이 정확히 +1인 칸으로만 갈 수 있습니다(8을 넘으면 0으로 돌아갑니다)',
      '길 전체를 따라가 봅니다; 6칸을 채우면 클리어이고, 3번 잘못 디디면 실패입니다'
    ],
    ar: [
      'مسار مخفي يمتد في شبكة ٥×٥، وبدايته معطاة',
      'لا تنتقل إلا إلى خلية مجاورة من الأعلى أو الأسفل أو اليمين أو اليسار وقيمتها أكبر بواحد بالضبط (وبعد ٨ تعود إلى ٠)',
      'اسلك المسار كله؛ و٦ خلايا تجتز الجولة، وثلاث خطوات خاطئة تعني الفشل'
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
    ],
    it: [
      'Il numero obiettivo è n, e sul tabellone ogni numero da 1 a n compare due volte',
      'Tocca due tessere: se la loro somma fa n formano una coppia e le due spariscono',
      'Trova tutte le coppie possibili per superare il livello; con 3 tocchi sbagliati fallisci'
    ],
    pt: [
      'O alvo é n, e cada número de 1 a n aparece duas vezes no tabuleiro',
      'Toque em duas peças: se a soma delas der n, elas formam um par e as duas saem do jogo',
      'Encontrar todos os pares conclui o nível; 3 toques errados e você falha'
    ],
    ru: [
      'Целевое число n, и каждое число от 1 до n стоит на поле дважды',
      'Нажимай по две плитки: если их сумма = n, пара считается собранной и обе уходят',
      'Собери все пары — пройдено; 3 неверных нажатия — провал'
    ],
    ja: [
      '目標の数は n で、盤面には 1 から n までの数がそれぞれ2回ずつ現れます',
      '一度に2つのマスをタップし、合計 = n になれば1組として取り出され、その2つはすぐ消えます',
      'すべての組み合わせを見つければクリアです。3回まちがえると失敗です'
    ],
    ko: [
      '목표 수는 n이고, 보드 위에 1부터 n까지의 수가 각각 두 번씩 나옵니다',
      '매번 두 칸을 탭하며, 두 칸의 합 = n이면 한 조가 빠지고 그 두 칸은 곧바로 사라집니다',
      '모든 조합을 다 찾으면 클리어입니다; 3번 틀리면 실패입니다'
    ],
    ar: [
      'العدد المستهدف n، وكل عدد من ١ إلى n يظهر مرتين على اللوح',
      'اضغط مربعين: إن كان مجموعهما = n كوّنا زوجًا وأُزيل كلاهما',
      'اعثر على كل الأزواج لتجتاز؛ وثلاث ضغطات خاطئة تعني الفشل'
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
    ],
    it: [
      'Una griglia 3×3 numerata da 1 a 9',
      'Parti da 1 e ogni volta avanza di k caselle (dopo il 9 si torna a 1): tocca le caselle in quest\'ordine',
      'Illumina tutte e 9 in sequenza per superare il livello; con 3 tocchi sbagliati fallisci'
    ],
    pt: [
      'Uma grade 3×3 numerada de 1 a 9',
      'Comece no 1 e avance k casas de cada vez (passando do 9 volta ao 1), tocando nas casas nessa ordem',
      'Acender as 9 em sequência conclui o nível; 3 toques errados e você falha'
    ],
    ru: [
      'Сетка 3×3 пронумерована от 1 до 9',
      'Начни с 1 и каждый раз иди на k клеток вперёд (после 9 снова 1), нажимая клетки в этом порядке',
      'Зажги все 9 клеток по порядку — пройдено; 3 неверных нажатия — провал'
    ],
    ja: [
      '3×3 のマスに 1 から 9 までの番号がついています',
      '1 から始めて毎回 k マスずつ進み（9 まで数えたら 1 に戻ります）、その順にマスをタップしていきます',
      '9マスすべてを順番どおりに点灯させればクリアです。3回まちがえると失敗です'
    ],
    ko: [
      '3×3의 칸에는 1부터 9까지 번호가 붙어 있습니다',
      '1에서 출발해 매번 k칸씩 나아가며(9를 넘으면 1로 돌아옵니다), 이 규칙대로 칸을 차례로 탭합니다',
      '9칸이 모두 순서대로 켜지면 클리어입니다; 3번 틀리면 실패입니다'
    ],
    ar: [
      'شبكة ٣×٣ مرقّمة من ١ إلى ٩',
      'ابدأ من ١ وتقدّم في كل مرة k خانات (وبعد ٩ تعود إلى ١)، واضغط الخلايا على هذا الترتيب',
      'أضِئ الخلايا التسع كلها بالترتيب لتجتاز؛ وثلاث ضغطات خاطئة تعني الفشل'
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
    ],
    it: [
      'Sullo schermo compaiono il prezzo pieno di un articolo e uno sconto',
      'Calcola il prezzo scontato e sceglilo tra 4 opzioni',
      'Normale: 6 articoli in tutto, superi con almeno 5 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Na tela aparecem o preço original de um produto e um desconto',
      'Calcule o preço com desconto e escolha entre as 4 opções',
      'No Normal: 6 produtos ao todo, e pelo menos 5 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'На экране товар: его начальная цена и скидка',
      'Посчитай цену со скидкой и выбери её из 4 вариантов',
      'Обычная: всего 6 товаров, верных нужно 5 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '画面に商品の定価と割引が出ます',
      '割引後の値段を計算して、4つの選択肢から選びます',
      'ふつう：全 6商品、5つ以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '화면에 상품 하나의 원가와 할인이 표시됩니다',
      '4개의 보기 중에서 할인된 가격을 계산해 고릅니다',
      '보통 난이도: 모두 6개 상품 중 5개 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يظهر سعر سلعة أصلي وخصم',
      'احسب السعر بعد الخصم واختره من بين ٤ خيارات',
      'في العادي: ٦ سلع إجمالًا؛ واجتز بـ ٥ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Sullo schermo compare un numero composto: va scomposto fino ai fattori primi',
      'Ogni volta scegli un primo che lo divide e continui fino in fondo',
      'Normale: superi il livello scomponendo bene 4 alberi su 5; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Na tela um número composto precisa ser decomposto em fatores primos',
      'A cada passo escolha um primo que divida o número e siga até o fim',
      'No Normal: decompor 4 das 5 árvores de fatores corretamente conclui o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'На экране составное число, которое нужно разложить на простые множители',
      'Каждый раз выбирай простое число, которое делит его, и иди до самого низа',
      'Обычная: разложи верно 4 из 5 деревьев — пройдено; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '画面に合成数が出るので、それを素因数まで順に分解していきます',
      'そのたびに割り切れる素数を選び、最後まで分解します',
      'ふつう：5本の素因数木のうち 4本を正しく分解すればクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '화면에 합성수가 하나 있고, 그것을 끝까지 소인수로 분해합니다',
      '매번 그것을 나누어떨어지게 하는 소수를 골라 끝까지 분해합니다',
      '보통 난이도: 5개의 소인수분해 트리 중 4개를 제대로 만들면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'عدد غير أولي يجب تفكيكه نزولًا إلى عوامله الأولية',
      'اختر في كل مرة عددًا أوليًا يقسمه، وواصل إلى القاع',
      'في العادي: حُلّل ٤ أشجار من ٥ تحليلًا صحيحًا لتجتاز؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Trova la differenza tra due numeri primi consecutivi',
      'Per esempio tra 7 e 11 ci sono 4',
      'Normale: 10 domande in tutto, superi con almeno 7 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Encontre a diferença entre dois primos vizinhos',
      'Por exemplo, entre 7 e 11 a diferença é 4',
      'No Normal: 10 perguntas ao todo, e pelo menos 7 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Найди разницу между двумя соседними простыми числами',
      'Например, между 7 и 11 разница 4',
      'Обычная: всего 10 вопросов, верных нужно 7 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '隣り合う2つの素数の差を求めます',
      'たとえば 7 と 11 のあいだは 4 です',
      'ふつう：全 10問、7問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '인접한 두 소수 사이의 차를 구합니다',
      '예를 들어 7과 11 사이는 4만큼 떨어져 있습니다',
      '보통 난이도: 모두 10문제 중 7문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'جد الفارق بين عددين أوليين متجاورين',
      'مثلًا بين ٧ و١١ فارق ٤',
      'في العادي: ١٠ أسئلة إجمالًا؛ واجتز بـ ٧ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Una griglia di numeri 5×5',
      'Tocca tutti i numeri primi per eliminarli, attento a non toccare un composto',
      'Supera 2 round per passare (il numero di round cambia con la difficoltà: 2 / 3 / 4)'
    ],
    pt: [
      'Uma grade 5×5 de números',
      'Toque em todos os primos dela, com cuidado para não acertar um composto',
      'Passar 2 rodadas conclui o nível (o número de rodadas varia com a dificuldade: 2 / 3 / 4)'
    ],
    ru: [
      'Числовая сетка 5×5',
      'Сбей все простые числа, следя, чтобы не попасть в составное',
      'Пройди 2 этапа — уровень пройден (число этапов зависит от сложности: 2 / 3 / 4)'
    ],
    ja: [
      '5×5 の数字の並びがあります',
      'そのなかの素数をすべてタップして消します。合成数をまちがえてタップしないよう注意してください',
      '2ステージこなせばクリアです（ステージ数は難易度によって 2 / 3 / 4 と変わります）'
    ],
    ko: [
      '5×5의 수 배열입니다',
      '그 안의 모든 소수를 탭해 없애는데, 합성수를 잘못 탭하지 않도록 주의합니다',
      '2레벨을 사냥하면 클리어입니다(레벨 수는 난이도에 따라 달라집니다: 2 / 3 / 4레벨)'
    ],
    ar: [
      'شبكة أعداد ٥×٥',
      'اضغط على كل الأعداد الأولية فيها، واحترس من الأعداد غير الأولية',
      'اجتز مرحلتين لتنجح (يتغير عدد المراحل مع الصعوبة: ٢ / ٣ / ٤)'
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
    ],
    it: [
      'Devi costruire una terna pitagorica (tre lati che soddisfano a² + b² = c²)',
      'Componi le lunghezze dei tre lati come chiede la domanda',
      'I round dipendono dalla difficoltà (4 facile / 6 normale / 8 difficile): raggiungi la soglia (3 / 5 / 7) per superare il livello'
    ],
    pt: [
      'É preciso montar um terno pitagórico: três lados que satisfazem a² + b² = c²',
      'Monte os comprimentos de lado que o desafio pede',
      'O número de rodadas depende da dificuldade (4 fácil, 6 normal, 8 difícil), e chegar à meta (3 / 5 / 7) conclui o nível'
    ],
    ru: [
      'Нужно построить пифагорову тройку (три стороны, для которых a² + b² = c²)',
      'Подбери длины трёх сторон, как требует задание',
      'Число этапов зависит от сложности (4 на лёгкой / 6 на обычной / 8 на трудной); дойди до порога (3 / 5 / 7) — пройдено'
    ],
    ja: [
      'ピタゴラス数（3辺が a² + b² = c² を満たす組）を作ります',
      '問題の指定どおりに3辺の長さを組み立てます',
      'ステージ数は難易度によって変わります（やさしい 4 / ふつう 6 / むずかしい 8）。クリア条件（3 / 5 / 7 問）に届くまで解けばクリアです'
    ],
    ko: [
      '피타고라스 수 한 조를 만들어야 합니다(세 변이 a² + b² = c²를 만족합니다)',
      '문제가 요구하는 대로 세 변의 길이를 맞춥니다',
      '레벨 수는 난이도에 따라 다르며(쉬움 4 / 보통 6 / 어려움 8), 클리어 기준(3 / 5 / 7)만큼 풀면 클리어입니다'
    ],
    ar: [
      'كوّن ثلاثية فيثاغورس (ثلاثة أضلاع تحقق a² + b² = c²)',
      'اجمع أطوال الأضلاع الثلاثة كما يطلب اللغز',
      'تتغير المراحل مع الصعوبة (٤ سهل / ٦ عادي / ٨ صعب)، وتجتاز ببلوغ حد الاجتياز (٣ / ٥ / ٧)'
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
    ],
    it: [
      'Semplifica un radicale √n nella forma a√b',
      'Devi estrarre da n tutti i fattori quadrati',
      'Normale: 8 domande in tutto, superi con almeno 6 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Simplifique um radical √n para a forma a√b',
      'Tire de n todos os fatores que são quadrados perfeitos',
      'No Normal: 8 perguntas ao todo, e pelo menos 6 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Упрости корень √n до вида a√b',
      'Нужно вынести из n все квадратные множители',
      'Обычная: всего 8 вопросов, верных нужно 6 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '根号 √n を a√b の形に整理します',
      'n のなかにある平方因子をすべて外に出します',
      'ふつう：全 8問、6問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '근호식 √n을 a√b 형태로 정리합니다',
      'n 안의 모든 제곱 인수를 밖으로 끌어내야 합니다',
      '보통 난이도: 모두 8문제 중 6문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'بسّط جذرًا √n إلى الصيغة a√b',
      'استخرج من n كل العوامل المربعة الكاملة',
      'في العادي: ٨ أسئلة إجمالًا؛ واجتز بـ ٦ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Sullo schermo c\'è un\'operazione scritta in numeri romani',
      'Calcola il risultato, oppure scegli la risposta corretta in numeri romani',
      'Normale: 8 domande in tutto, superi con almeno 6 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Na tela uma conta escrita em algarismos romanos',
      'Calcule o resultado ou escolha a resposta correta em algarismos romanos',
      'No Normal: 8 perguntas ao todo, e pelo menos 6 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'На экране пример, записанный римскими цифрами',
      'Посчитай результат или выбери верный ответ римскими цифрами',
      'Обычная: всего 8 вопросов, верных нужно 6 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '画面にローマ数字で書かれた式が出ます',
      '結果を計算するか、正しいローマ数字の答えを選びます',
      'ふつう：全 8問、6問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '화면에는 로마 숫자로 쓰인 계산식이 있습니다',
      '결과를 계산하거나, 올바른 로마 숫자 답을 고릅니다',
      '보통 난이도: 모두 8문제 중 6문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'مسألة حسابية مكتوبة بالأرقام الرومانية',
      'احسب النتيجة، أو اختر الإجابة الصحيحة بالأرقام الرومانية',
      'في العادي: ٨ أسئلة إجمالًا؛ واجتز بـ ٦ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'I primi cinque termini di una sequenza sono disposti in fila',
      'Trova la regola che li lega e ricava il sesto termine',
      'Il numero di domande cambia con la difficoltà (8 in Normale); superi il livello con circa il 70% di risposte giuste'
    ],
    pt: [
      'Os cinco primeiros termos de uma sequência aparecem em fila',
      'Descubra a regra por trás deles e deduza o sexto termo',
      'O número de perguntas varia com a dificuldade (8 no Normal); acertar cerca de 70% conclui o nível'
    ],
    ru: [
      'На экране выложены первые пять членов последовательности',
      'Найди закономерность и выведи шестой',
      'Число вопросов зависит от сложности (на обычной 8), пройдено при примерно 70% верных'
    ],
    ja: [
      '画面に最初の5項が一列に並びます',
      'その背後にある規則を見つけて、6番目の項を導きます',
      '問題数は難易度によって変わります（ふつうは 8問）。およそ 7割正解すればクリアです'
    ],
    ko: [
      '화면에 앞의 다섯 항이 한 줄로 늘어서 있습니다',
      '그 뒤에 있는 규칙을 찾아 여섯 번째 항을 이끌어 냅니다',
      '문제 수는 난이도에 따라 달라지며(보통 8문제), 약 70%를 맞히면 클리어입니다'
    ],
    ar: [
      'تُعرض الحدود الخمسة الأولى من متتالية في صف',
      'اكتشف القاعدة وراءها واستنتج الحد السادس',
      'يتغير عدد الأسئلة مع الصعوبة (٨ في العادي)؛ واجتز بنحو سبع إجابات صحيحة من عشر'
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
    ],
    it: [
      'Sullo schermo compare una sequenza già impilata',
      'Scegli tra 4 candidati il termine successivo (la regola è aritmetica o geometrica)',
      'Riempi tutte e 8 le pile per superare il livello; con 3 errori fallisci'
    ],
    pt: [
      'Na tela uma sequência já vem empilhada',
      'Escolha o próximo termo entre 4 candidatos (a regra é aritmética ou geométrica)',
      'Empilhar as 8 camadas conclui o nível; 3 erros e você falha'
    ],
    ru: [
      'На экране уже собранная стопка последовательности',
      'Выбери следующий член из 4 вариантов (закономерность арифметическая или геометрическая)',
      'Собери все 8 уровней — пройдено; 3 ошибки — провал'
    ],
    ja: [
      'すでに積み上げられた数列が示されます',
      '4つの候補から次の項を選びます（規則は等差数列か等比数列です）',
      '8層まで積み上げればクリアです。3回まちがえると失敗です'
    ],
    ko: [
      '화면에 이미 쌓여 있는 수열이 나옵니다',
      '4개의 후보 중 다음 항을 고릅니다(규칙은 등차 또는 등비입니다)',
      '8층까지 쌓으면 클리어입니다; 3번 틀리면 실패입니다'
    ],
    ar: [
      'تظهر متتالية مكوّمة بالفعل',
      'اختر الحد التالي من بين ٤ مرشحين (والقاعدة حسابية أو هندسية)',
      'أكمل ٨ طبقات لتجتاز؛ وثلاثة أخطاء تعني الفشل'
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
    ],
    it: [
      'Ti vengono dati gli insiemi A, B e un numero',
      'Decidi in quale zona cade: solo in A, solo in B, in entrambi, in nessuno',
      'Normale: 8 domande in tutto, superi con almeno 6 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Receba os conjuntos A e B e um número',
      'Decida em que região ele cai: só em A, só em B, nos dois ou em nenhum',
      'No Normal: 8 perguntas ao todo, e pelo menos 6 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Даны множества A, B и число',
      'Определи, в какую область оно попадает: только в A, только в B, в оба, ни в одно',
      'Обычная: всего 8 вопросов, верных нужно 6 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '集合 A と B、そして1つの数が出ます',
      'その数がどの範囲に入るかを判断します。A だけ、B だけ、両方、どちらでもない、の4つです',
      'ふつう：全 8問、6問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '집합 A, B와 숫자 하나가 주어집니다',
      '이 숫자가 어느 영역에 들어가는지 판단합니다: A에만, B에만, 둘 다, 둘 다 아님',
      '보통 난이도: 모두 8문제 중 6문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يُعطى مجموعتان A و B مع عدد',
      'احكم أين يقع هذا العدد: في A وحدها، أو B وحدها، أو في كلتيهما، أو في لا شيء منهما',
      'في العادي: ٨ أسئلة إجمالًا؛ واجتز بـ ٦ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'La riga in fondo con 4 numeri è già data',
      'Riempi la piramide dal basso verso l\'alto: ogni casella è la somma delle due caselle che stanno subito sotto di lei',
      'Riempi bene tutte e 6 le caselle per superare il livello; con 3 errori fallisci'
    ],
    pt: [
      'A base tem 4 números já dados',
      'Preencha a pirâmide de baixo para cima: cada casa é a soma das duas que estão abaixo',
      'Preencher as 6 casas corretamente conclui o nível; 3 erros e você falha'
    ],
    ru: [
      'Нижний ряд из 4 чисел уже дан',
      'Заполни пирамиду снизу вверх — каждая клетка это сумма двух под ней',
      'Все 6 клеток заполнены верно — пройдено; 3 ошибки — провал'
    ],
    ja: [
      '一番下の段の4つの数はすでに示されています',
      '下から上へピラミッドを埋めていきます。各マスは、その下で隣り合う2つの数の合計です',
      '6マスすべてを正しく埋めればクリアです。3回まちがえると失敗です'
    ],
    ko: [
      '맨 아래층의 수 4개는 이미 주어져 있습니다',
      '아래에서 위로 피라미드를 채웁니다 — 각 칸은 바로 아래 인접한 두 수의 합입니다',
      '6칸을 모두 맞히면 클리어입니다; 3번 틀리면 실패입니다'
    ],
    ar: [
      'الصف الأسفل مكوّن من أربعة أعداد معطاة',
      'املأ الهرم من الأسفل إلى الأعلى — كل خلية هي مجموع الخليتين المجاورتين تحتها',
      'املأ الخلايا الست كلها بشكل صحيح لتجتاز؛ وثلاثة أخطاء تعني الفشل'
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
    ],
    it: [
      'Una griglia di numeri 4×5',
      'Tocca due tessere la cui somma fa esattamente 10 per eliminarle',
      'Svuota tutto entro il tempo limite per superare il livello (il tempo limite cambia con la difficoltà); se il tempo scade con tessere ancora in campo, fallisci'
    ],
    pt: [
      'Uma grade 4×5 de números',
      'Toque em duas peças cuja soma dê exatamente 10 para eliminá-las',
      'Eliminar todas antes do tempo acabar conclui o nível (o tempo limite varia com a dificuldade); se sobrarem peças quando o tempo acabar, você falha'
    ],
    ru: [
      'Сетка чисел 4×5',
      'Нажимай по две плитки, сумма которых ровно 10, и они исчезают',
      'Убери все до конца времени — пройдено (лимит зависит от сложности); время вышло, а плитки остались — провал'
    ],
    ja: [
      '4×5 の数字のマスがあります',
      '足すとちょうど 10 になる2枚をタップして消します',
      '制限時間内にすべて消せばクリアです（制限時間は難易度によって変わります）。時間切れで札が残っていると失敗です'
    ],
    ko: [
      '4×5의 숫자 칸입니다',
      '두 칸을 탭해 합이 정확히 10이 되면 그 카드들을 없앱니다',
      '제한 시간 안에 모두 없애면 클리어입니다(제한 시간은 난이도에 따라 달라집니다); 시간이 다 됐는데 카드가 남아 있으면 실패입니다'
    ],
    ar: [
      'شبكة أعداد ٤×٥',
      'اضغط مربعين مجموعهما ١٠ بالضبط لتُزيلهما',
      'أزلها كلها قبل نفاد الوقت لتفوز (يتغير الوقت المحدد مع الصعوبة)؛ وإذا بقي منها شيء عند نفاد الوقت فشلت'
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
    ],
    it: [
      'Arriva un valore con la sua unità di misura',
      'Scegli tra 4 opzioni il risultato convertito giusto',
      'Normale: 10 domande in tutto, superi con almeno 8 risposte giuste; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Chega um valor com a sua unidade',
      'Escolha entre 4 opções o resultado correto da conversão',
      'No Normal: 10 perguntas ao todo, e pelo menos 8 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Дано значение с единицей измерения',
      'Выбери из 4 вариантов верный результат перевода',
      'Обычная: всего 10 вопросов, верных нужно 8 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '単位つきの数値が出ます',
      '換算したあとの正しい結果を4つの選択肢から選びます',
      'ふつう：全 10問、8問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '단위가 붙은 값이 하나 주어집니다',
      '4개의 보기 중에서 환산한 올바른 결과를 고릅니다',
      '보통 난이도: 모두 10문제 중 8문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تظهر قيمة مع وحدتها',
      'اختر نتيجة التحويل الصحيحة من بين ٤ خيارات',
      'في العادي: ١٠ أسئلة إجمالًا؛ واجتز بـ ٨ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Ti vengono dati due vettori (2D o 3D)',
      'Calcola il loro prodotto scalare',
      'Normale: scegli tra 4 opzioni; 8 domande in tutto e almeno 6 giuste per superare il livello; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'São dados dois vetores (2D ou 3D)',
      'Calcule o produto escalar entre eles',
      'No Normal: escolha entre 4 opções; 8 perguntas ao todo e pelo menos 6 acertos concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Даны два вектора (2D или 3D)',
      'Посчитай их скалярное произведение',
      'Обычная: выбери из 4 вариантов; всего 8 вопросов, верных нужно 6 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '2つのベクトルが出ます（2次元または3次元）',
      'それらの内積を計算します',
      'ふつう：4つの選択肢から選びます。全 8問、6問以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '두 벡터가 주어집니다(2차원 또는 3차원)',
      '그 둘의 내적을 계산합니다',
      '보통 난이도: 4개의 보기 중에서 고릅니다; 모두 8문제 중 6문제 이상 맞히면 클리어입니다; 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يُعطى متجهان (ثنائي أو ثلاثي الأبعاد)',
      'احسب حاصل ضربهما القياسي',
      'في العادي: اختر من بين ٤ خيارات؛ و٨ أسئلة، واجتز بـ ٦ إجابات صحيحة أو أكثر؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Sulla griglia sono segnati il punto di partenza e la casella obiettivo',
      'Muoviti con le frecce del vettore (dx, dy) finché il punto entra nella casella obiettivo',
      'Allinea tutti e 5 i vettori per superare il livello; se in un round le mosse finiscono prima che tu ci riesca, fallisci'
    ],
    pt: [
      'Na grade são marcados um ponto de partida e uma casa-alvo',
      'Ande pelo vetor (dx, dy) em passos, até o ponto entrar na casa-alvo',
      'Alinhar os 5 vetores conclui o nível; se numa rodada as jogadas acabarem antes do alinhamento, você falha'
    ],
    ru: [
      'На сетке отмечены стартовая и целевая клетки',
      'Иди стрелками на столько шагов, сколько задаёт вектор (dx, dy), и заведи точку в целевую клетку',
      'Выровняй все 5 векторов — пройдено; если в раунде шаги кончились раньше — провал'
    ],
    ja: [
      'グリッドにスタート地点と目標のマスが示されます',
      '方向キーで「ベクトル (dx, dy)」のぶんだけ歩き、点を目標のマスへ入れます',
      '5つのベクトルすべてをそろえればクリアです。あるラウンドで手数を使い切ってもそろわないと失敗です'
    ],
    ko: [
      '격자 위에 시작점과 목표 칸이 주어집니다',
      '방향 키로 「벡터 (dx, dy)」만큼 걸어, 점을 목표 칸 안으로 옮깁니다',
      '벡터 5개를 모두 맞추면 클리어입니다; 어느 한 라운드에서 수를 다 써도 맞추지 못하면 실패입니다'
    ],
    ar: [
      'تُعلَّم نقطة بداية وخانة هدف على شبكة',
      'تحرك بمقدار المتجه (dx, dy) لتدخل النقطة في الهدف',
      'حاذِ المتجهات الخمسة كلها لتجتاز؛ وإذا نفدت خطوات جولة قبل المحاذاة فشلت'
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
    ],
    it: [
      'Ti vengono dati due vettori nel piano',
      'Calcola a ± b e scegli tra quattro candidati le componenti giuste',
      'Il numero di domande cambia con la difficoltà (8 in Normale); con più di 600 punti superi il livello'
    ],
    pt: [
      'São dados dois vetores no plano',
      'Calcule a ± b e escolha entre quatro candidatos as componentes corretas',
      'O número de perguntas varia com a dificuldade (8 no Normal); passar de 600 pontos conclui o nível'
    ],
    ru: [
      'Даны два вектора на плоскости',
      'Посчитай a ± b и выбери верные компоненты из четырёх вариантов',
      'Число вопросов зависит от сложности (на обычной 8), набери 600 очков и больше — пройдено'
    ],
    ja: [
      '2つの平面ベクトルが出ます',
      'a ± b を計算し、4つの候補から正しい成分を選びます',
      '問題数は難易度によって変わります（ふつうは 8問）。スコア 600 以上取ればクリアです'
    ],
    ko: [
      '두 평면 벡터가 주어집니다',
      'a ± b를 계산해, 네 후보 중 올바른 성분을 고릅니다',
      '문제 수는 난이도에 따라 달라지며(보통 8문제), 600점 이상을 얻으면 클리어입니다'
    ],
    ar: [
      'يُعطى متجهان في المستوى',
      'احسب a ± b واختر المركبات الصحيحة من بين أربعة مرشحين',
      'يتغير عدد الأسئلة مع الصعوبة (٨ في العادي)، وتجتاز بـ ٦٠٠ نقطة أو أكثر'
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
    ],
    it: [
      'Due insiemi: A sono i multipli di 3, B i numeri pari',
      'Tocca ogni numero per metterlo nella zona che gli spetta',
      'Metti tutti e 6 i numeri al posto giusto con non più di 3 errori per superare il livello'
    ],
    pt: [
      'Dois conjuntos: A são os múltiplos de 3, B são os números pares',
      'Toque em cada número para colocá-lo na região a que ele pertence',
      'Colocar os 6 números no lugar certo, com no máximo 3 erros, conclui o nível'
    ],
    ru: [
      'Два множества: A — числа, кратные 3, B — чётные',
      'Размести каждое число в его области',
      'Все 6 чисел на местах и не больше 3 ошибок — пройдено'
    ],
    ja: [
      '2つの集合があります。A は 3 の倍数、B は偶数です',
      'それぞれの数字を、入るべき範囲へタップして入れていきます',
      '6つの数字をすべて正しい位置に置き、しかもまちがいが 3回以下ならクリアです'
    ],
    ko: [
      '두 집합이 있습니다: A는 3의 배수, B는 짝수입니다',
      '각 숫자를 그것이 속해야 할 영역에 탭해 넣습니다',
      '숫자 6개를 모두 제자리에 넣고 오답이 3회 이하면 클리어입니다'
    ],
    ar: [
      'مجموعتان: A هي مضاعفات ٣، و B هي الأعداد الزوجية',
      'ضع كل عدد في منطقته الصحيحة',
      'ضع الأعداد الستة كلها في محلها بأخطاء لا تتجاوز ٣ لتجتاز'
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
    ],
    it: [
      'Sullo schermo compare una parola',
      'Scegli tra quattro parole quella che si abbina a essa (un legame associativo, per esempio «penna» con «carta»)',
      'Il numero di domande cambia con la difficoltà (8 in Normale); con più di 600 punti superi il livello'
    ],
    pt: [
      'Uma palavra aparece na tela',
      'Escolha entre quatro palavras a que forma par com ela (uma ligação associativa, como «caneta» com «papel»)',
      'O número de perguntas varia com a dificuldade (8 no Normal); passar de 600 pontos conclui o nível'
    ],
    ru: [
      'На экране одно слово',
      'Выбери из четырёх то, что образует с ним пару (ассоциативная связь, например «ручка» и «бумага»)',
      'Число вопросов зависит от сложности (на обычной 8), набери 600 очков и больше — пройдено'
    ],
    ja: [
      '画面に1つの単語が出ます',
      '4つの単語から、それと組になるものを選びます（連想の関係で、たとえば「ペン」に対して「紙」）',
      '問題数は難易度によって変わります（ふつうは 8問）。スコア 600 以上取ればクリアです'
    ],
    ko: [
      '화면에 단어 하나가 주어집니다',
      '네 단어 중 그것과 짝이 되는 것을 고릅니다(연상 관계, 예: 「펜」과 「종이」)',
      '문제 수는 난이도에 따라 달라지며(보통 8문제), 600점 이상을 얻으면 클리어입니다'
    ],
    ar: [
      'تظهر كلمة واحدة على الشاشة',
      'اختر من بين أربع كلمات الكلمة التي ترتبط بها (علاقة تداعٍ، مثل «قلم» و«ورق»)',
      'يتغير عدد الأسئلة مع الصعوبة (٨ في العادي)، وتجتاز بـ ٦٠٠ نقطة أو أكثر'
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
    ],
    it: [
      'Una sequenza di caratteri lampeggia via uno dopo l\'altro',
      'Uno solo di loro è una cifra: devi capire quale',
      'Normale: superi il livello con almeno 4 round azzeccati su 5, con ogni round che arriva 40ms più veloce; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Uma sequência de caracteres passa piscando bem rápido, um por vez',
      'Exatamente um deles é um dígito: descubra qual é',
      'No Normal: pelo menos 4 acertos em 5 rodadas concluem o nível, e cada rodada vem 40ms mais rápida; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Строка символов быстро мелькает один за другим',
      'Один из них цифра — определи, какая',
      'Обычная: верных нужно 4 раунда из 5 и больше, а каждый следующий раунд приходит на 40 мс быстрее; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '文字の並びが1つずつ素早く流れていきます',
      'そのなかに数字が1つあるので、それが何だったかを当てます',
      'ふつう：5ラウンドのうち 4ラウンド以上正解でクリアです。1ラウンドごとに間隔がさらに 40ms 速くなります。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '문자열이 하나씩 빠르게 번쩍이며 지나갑니다',
      '그중 하나가 숫자인데, 그것이 몇인지 찾아내야 합니다',
      '보통 난이도: 5회 중 4회 이상 맞히면 클리어이며, 라운드마다 간격이 40ms씩 더 빨라집니다; 라운드 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يمرّ تيار من الأحرف ومضةً واحدًا بعد الآخر',
      'أحدها رقم واحد فقط — فاكتشف ما هو',
      'في العادي: اجتز ٤ جولات أو أكثر من ٥، ويأتي كل جولة أسرع بـ ٤٠ مللي ثانية؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      '8 carte lampeggiano via in fretta, e una di loro compare due volte',
      'Quando sono passate, tocca la carta ripetuta',
      'Normale: superi il livello con almeno 6 round azzeccati su 8; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      '8 cartas passam rapidamente, e uma delas aparece duas vezes',
      'Depois do flash, toque na carta que se repetiu',
      'No Normal: pelo menos 6 acertos em 8 rodadas concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      '8 карт быстро мелькают один раз, и одна из них показывается дважды',
      'После этого нажми на ту карту, что повторилась',
      'Обычная: верных нужно 6 раундов из 8 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '8枚のカードが素早く一度だけ流れ、そのうち1枚は2回出てきます',
      '流れ終わったあとに、その繰り返されたカードをタップします',
      'ふつう：8ラウンドのうち 6ラウンド以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '카드 8장이 빠르게 한 번 지나가는데, 그중 한 장이 두 번 나옵니다',
      '다 지나간 뒤 그 중복된 카드를 탭합니다',
      '보통 난이도: 8회 중 6회 이상 맞히면 클리어입니다; 라운드 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'ثماني أوراق تمرّ بسرعة، وإحداها تتكرر مرتين',
      'بعد اختفائها اضغط على الورقة المتكررة',
      'في العادي: اجتز ٦ جولات أو أكثر من ٨؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Una griglia 3×3 lampeggia per 1.3 secondi perché tu la memorizzi',
      'Dopo che lo schermo si è rigirato, alla seconda presentazione una casella viene cambiata di nascosto',
      'Normale: indica quale casella è cambiata; superi il livello con almeno 4 round azzeccati su 6; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Uma grade 3×3 pisca por 1.3 segundos para você memorizar',
      'Depois que a tela vira, uma das casas volta trocada na segunda apresentação',
      'No Normal: aponte qual casa mudou; pelo menos 4 acertos em 6 rodadas concluem o nível; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Сетка 3×3 сначала вспыхивает на 1.3 секунды, чтобы ты запомнил',
      'Когда картинка возвращается после переворота, одна клетка в ней тихо подменена',
      'Обычная: покажи, какая клетка изменилась; верных нужно 4 раунда из 6 и больше; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '3×3 のマスがまず 1.3 秒だけ表示されるので、覚えます',
      '画面が切り替わって2回目に示されるとき、そのうち1マスがこっそり入れ替わっています',
      'ふつう：どのマスが入れ替わったかを指摘します。6ラウンドのうち 4ラウンド以上正解でクリアです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '3×3 격자가 1.3초 동안 번쩍이며 외우게 합니다',
      '화면이 넘어가 두 번째로 나타날 때, 그중 한 칸이 조용히 바뀌어 있습니다',
      '보통 난이도: 어느 칸이 바뀌었는지 지적합니다; 6회 중 4회 이상 맞히면 클리어입니다; 라운드 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تومض شبكة ٣×٣ لمدة ١٫٣ ثانية لتحفظها',
      'بعد انقلاب الشاشة تعود إحدى الخلايا وقد تغيّرت',
      'في العادي: أشِر إلى الخلية التي تغيّرت؛ واجتز ٤ جولات أو أكثر من ٦؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Devi trovare l\'obiettivo in un campo dove colore e forma variano entrambi',
      'Devono combaciare entrambi i tratti: guardarne solo uno ti inganna',
      'Superi il livello completando di fila la quota della difficoltà (4 / 6 / 8 tappe); con 3 tocchi sbagliati hai perso'
    ],
    pt: [
      'É preciso achar o alvo num campo onde cor e forma se misturam',
      'As duas características têm de bater ao mesmo tempo: olhar só uma delas engana',
      'Cumprir a cota da dificuldade sem errar nenhuma rodada (4 / 6 / 8) conclui o nível; 3 toques errados e você perde'
    ],
    ru: [
      'Нужно найти цель на поле, где смешаны и цвет, и форма',
      'Должны совпасть оба признака — цвет и форма, одного мало',
      'Пройди подряд нужное для сложности число этапов (4 / 6 / 8) — пройдено; 3 промаха — поражение'
    ],
    ja: [
      '色も形も入り混じった画面から、目標のものを探し出します',
      '色と形の両方の特徴が一致している必要があり、片方だけ見ていると間違えます',
      'このレベルのラウンド数（4 / 6 / 8 回）を連続で通過すればクリアです。3回まちがえてタップすると負けです'
    ],
    ko: [
      '색과 모양이 모두 뒤섞인 화면에서 목표를 찾아야 합니다',
      '색과 모양 두 특징이 모두 맞아야 하며, 하나만 보고 판단할 수 없습니다',
      '이 단계의 레벨 수(4 / 6 / 8레벨)를 연속으로 넘으면 클리어입니다; 3번 잘못 탭하면 패배입니다'
    ],
    ar: [
      'اعثر على الهدف في مجال مختلط باللون والشكل معًا',
      'يجب أن يتطابق اللون والشكل معًا، ولا تنظر إلى أحدهما وحده',
      'اجتز حصة هذا المستوى متتالية (٤ / ٦ / ٨ مراحل)؛ وثلاث ضغطات خاطئة تعني الخسارة'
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
    ],
    it: [
      'I blocchi si accendono uno dopo l\'altro',
      'Toccali di nuovo nello stesso ordine (in avanti, senza invertire)',
      'Superi il livello ripetendo bene una sequenza di 6; se finisci le 2 vite hai perso'
    ],
    pt: [
      'Os blocos acendem um após outro',
      'Toque neles de volta na mesma ordem (na ordem direta, sem inverter)',
      'Repetir corretamente uma rodada de comprimento 6 conclui o nível; se as 2 vidas acabarem, você perde'
    ],
    ru: [
      'Блоки загораются один за другим',
      'Нажми их в том же порядке (в прямом, не в обратном)',
      'Верно повтори последовательность длины 6 — пройдено; 2 жизни кончились — поражение'
    ],
    ja: [
      'ブロックが順番に光ります',
      '同じ順番でタップして戻します（そのままの順で、逆にはしません）',
      '長さ 6 のラウンドを正しく答えればクリアです。ライフを2つとも失うと負けです'
    ],
    ko: [
      '블록이 차례로 켜집니다',
      '같은 순서로 다시 탭합니다(정순으로 탭하며, 거꾸로 할 필요가 없습니다)',
      '길이 6의 한 라운드를 맞히면 클리어입니다; 목숨 2개를 다 쓰면 패배입니다'
    ],
    ar: [
      'تضيء المربعات واحدةً بعد الأخرى',
      'أعد الضغط عليها بالترتيب نفسه (إلى الأمام، لا معكوسًا)',
      'كرّر صحيحًا جولة بطول ٦ لتجتاز؛ وإذا نفدت حياتاك فشلت'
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
    ],
    it: [
      'Conta e ricorda insieme: ogni carta ha dei puntini gialli, prima contali',
      'Quando tutte le carte sono finite, ricorda in ordine la quantità di ognuna',
      'Normale: superi il livello rispondendo tutto giusto fino a 5 carte; se finisci le 2 vite hai perso; il numero di domande e la soglia cambiano con la difficoltà'
    ],
    pt: [
      'Conte e memorize ao mesmo tempo: cada carta tem alguns pontos amarelos, conte-os primeiro',
      'Quando todas as cartas passarem, recorde em ordem a quantidade de cada uma',
      'No Normal: acertar tudo até 5 cartas conclui o nível; se as 2 vidas acabarem, você perde; o número de perguntas e a meta variam com a dificuldade'
    ],
    ru: [
      'Считай и запоминай одновременно: на каждой карте несколько жёлтых точек — сначала посчитай их',
      'Когда все карты пройдены, вспомни число на каждой по порядку',
      'Обычная: всё верно и дойди до 5 карт — пройдено; 2 жизни кончились — поражение; число вопросов и порог зависят от сложности'
    ],
    ja: [
      '数えながら覚えます。各カードには黄色い点がいくつかあるので、まずそれを数えます',
      'すべて数え終わったら、今度は順番どおりに各カードの数を思い出します',
      'ふつう：5枚までをすべて正しく答えればクリアです。ライフを2つとも失うと負けです。問題数とクリア条件は難易度によって変わります'
    ],
    ko: [
      '세면서 외웁니다: 각 카드에 노란 점이 몇 개 있는데, 먼저 세어 냅니다',
      '다 센 뒤 각 카드의 개수를 순서대로 떠올립니다',
      '보통 난이도: 모두 맞히고 카드 수가 5장에 이르면 클리어입니다; 목숨 2개를 다 쓰면 패배입니다; 라운드 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'عُدّ واحفظ في الوقت نفسه: كل بطاقة تحمل عددًا من النقاط الصفراء، فعُدّها أولًا',
      'بعد الانتهاء من كل البطاقات استرجع العدد الخاص بكل واحدة بالترتيب',
      'في العادي: صحّح كل شيء حتى ٥ بطاقات لتجتاز؛ وإذا نفدت حياتاك فشلت؛ ويتغير عدد الأسئلة وحد الاجتياز مع الصعوبة'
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
    ],
    it: [
      'Prova di cancellazione: sullo schermo pieno di caratteri tocca tutte le «d» con esattamente due piccoli trattini',
      'Non vanno toccate né quelle con il numero sbagliato di trattini né le lettere sbagliate',
      'Trova tutti e 6 gli obiettivi entro il tempo limite per superare il livello; se il tempo scade hai perso'
    ],
    pt: [
      'Teste de cancelamento: toque em todos os «d» que têm exatamente dois tracinhos',
      'Letra com quantidade errada de tracinhos ou letra errada não pode ser tocada',
      'Achar os 6 alvos dentro do tempo limite conclui o nível (o tempo limite varia com a dificuldade); se o tempo acabar, você perde'
    ],
    ru: [
      'Корректурная проба: нажимай на экране все «d», у которых ровно две маленькие чёрточки',
      'Если чёрточек не столько или буква не та — нажимать нельзя',
      'Найди все 6 целей за отведённое время — пройдено (лимит зависит от сложности); время вышло — поражение'
    ],
    ja: [
      '抹消テストです。画面の文字のなかから、「小さな印がちょうど2つ付いた d」をすべてタップします',
      '印の数が違うものや、文字自体が違うものはタップしてはいけません',
      '制限時間内に 6つの目標をすべて見つければクリアです（制限時間は難易度によって変わります）。時間切れになると負けです'
    ],
    ko: [
      '소거 검사: 화면의 문자들 중에서 「작은 삐침이 정확히 두 개인 d」를 모두 탭합니다',
      '삐침 수가 맞지 않거나 글자가 다르면 탭하면 안 됩니다',
      '제한 시간 안에 목표 6개를 모두 찾으면 클리어입니다(제한 시간은 난이도에 따라 달라집니다); 시간이 다 되면 패배입니다'
    ],
    ar: [
      'اختبار شطب: اضغط على كل «d» يحمل علامتين صغيرتين بالضبط في شاشة من الأحرف',
      'لا تضغط على حرف عليه عدد خاطئ من العلامات أو على حرف آخر',
      'اعثر على ٦ أهداف قبل نفاد الوقت (يتغير الوقت المحدد مع الصعوبة)؛ وإذا نفد الوقت فشلت'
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
    ],
    it: [
      'Dai un’occhiata a una figura di esempio',
      'Dopo un breve intervallo, scegli quella stessa figura tra le 4 proposte',
      'In Normale: superi il livello con almeno 6 risposte giuste su 8; con 3 errori sei fuori; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Dê uma olhada rápida na forma de exemplo',
      'Depois de uma pequena pausa, escolha essa mesma forma entre 4',
      'No Normal: acerte pelo menos 6 de 8 questões para concluir; 3 erros e você perde; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Взгляни на образец фигуры',
      'Через небольшую паузу выбери из 4 фигур ту, что только что видел',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 6 из 8 вопросов; 3 ошибки — и ты проиграл; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      'まずサンプルの図形を少しだけ見ます',
      '少し時間をおいてから、4 つの図形の中からさっき見たものを選びます',
      'ノーマル：8 問中 6 問以上正解ならクリアです。3 問間違えると負けになります。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '샘플 도형을 잠깐 봅니다',
      '잠시 후, 4개의 도형 중에서 방금 본 것을 고릅니다',
      '보통: 8문제 중 6문제 이상 맞히면 클리어입니다. 3문제를 틀리면 패배합니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'ألقِ نظرة سريعة على الشكل النموذجي',
      'بعد فترة قصيرة، اختر ذلك الشكل نفسه من بين ٤ أشكال',
      'المستوى العادي: أجب إجابة صحيحة عن ٦ أسئلة على الأقل من ٨ لتجتاز؛ ٣ إجابات خاطئة وتعني الخسارة؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Due flussi di simboli cambiano nello stesso momento, a sinistra e a destra',
      'Tocca il lato dove compare 🎯',
      'Si supera con almeno 7 centri e non più di 2 falsi allarmi (il numero di battiti cambia con la difficoltà)'
    ],
    pt: [
      'Duas faixas de símbolos mudam ao mesmo tempo, à esquerda e à direita',
      'Toque no lado em que aparecer o 🎯',
      'Conclua com pelo menos 7 acertos e no máximo 2 falsos alarmes (as batidas sobem com a dificuldade)'
    ],
    ru: [
      'Символы слева и справа меняются одновременно',
      'Где появился 🎯 — по той стороне и нажми',
      'Чтобы пройти, нужно минимум 7 попаданий и не больше 2 ложных тревог (число тактов зависит от сложности)'
    ],
    ja: [
      '左右 2 つの記号の列が同時に切り替わります',
      '🎯 が出た側をタップします',
      '7 回以上当て、しかも誤タップが 2 回以下ならクリアです（拍数はレベルによって変わります）'
    ],
    ko: [
      '좌우 두 갈래의 기호가 동시에 바뀝니다',
      '🎯가 나타난 쪽을 누르면 됩니다',
      '명중 7회 이상, 잘못 누른 횟수 2회 이하이면 클리어입니다(박자 수는 난이도에 따라 달라집니다)'
    ],
    ar: [
      'يتغيّر مسارا الرموز على الجانبين في الوقت نفسه',
      'اضغط الجانب الذي يظهر فيه 🎯',
      'اجتز بإصابة ٧ مرات على الأقل وإنذارات كاذبة لا تتجاوز ٢ (عدد النبضات يتغير مع الصعوبة)'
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
    ],
    it: [
      'Memorizza prima una serie di figure di esempio',
      'Poi, tra le opzioni, scegli quella che non hai appena visto',
      'In Normale: almeno 5 manche giuste su 6 per superarlo; le figure di esempio aumentano manche dopo manche; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Primeiro memorize um conjunto de formas de exemplo',
      'Depois escolha entre as opções a que «você ainda não viu»',
      'No Normal: acerte pelo menos 5 de 6 rodadas para concluir; o número de exemplos cresce a cada rodada; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Сначала запомни набор образцов фигур',
      'Затем выбери среди вариантов ту, которую ты только что не видел',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум в 5 из 6 раундов; с каждым раундом образцов становится больше; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      'まずサンプルの図形をまとめて覚えます',
      'そのあと、選択肢の中から「さっきは見ていない」図形を選びます',
      'ノーマル：6 ラウンド中 5 ラウンド以上正解ならクリアです。サンプルの数はラウンドごとに増えていきます。ラウンド数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '먼저 샘플 도형 묶음을 기억합니다',
      '그다음 선택지에서 \'방금 보지 못한\' 것을 고릅니다',
      '보통: 6라운드 중 5라운드 이상 맞히면 클리어입니다. 샘플 수는 라운드마다 늘어납니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'احفظ أولًا مجموعة من الأشكال النموذجية',
      'ثم اختر من بين الخيارات الشكل الذي «لم تره للتو»',
      'المستوى العادي: اجتز بإجابة صحيحة عن ٥ جولات على الأقل من ٦؛ يزداد عدد النماذج جولة بعد جولة؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Due canali vanno avanti insieme: uno per le posizioni, uno per le lettere',
      'Ognuno va confrontato con quello di N passi prima, per vedere se è identico',
      'Con N = 2, almeno 15 giudizi giusti su 20 per superarlo'
    ],
    pt: [
      'Acompanhe dois canais ao mesmo tempo: posição e letra',
      'Em cada um, compare com o que apareceu N passos antes e veja se é igual',
      'Com N = 2, acerte pelo menos 15 dos 20 julgamentos para concluir'
    ],
    ru: [
      'Два канала — позиции и буквы — идут одновременно',
      'В каждом надо сравнить с тем, что было N шагов назад: совпадает или нет',
      'При N = 2 чтобы пройти, нужно верно ответить минимум на 15 из 20 проверок'
    ],
    ja: [
      '位置と文字の 2 つのチャンネルを同時に追います',
      'どちらも N ステップ前のものと同じかどうかを比べます',
      'N = 2 で、20 回の判断のうち 15 回以上正解ならクリアです'
    ],
    ko: [
      '위치와 글자, 두 채널을 동시에 따라갑니다',
      '각 채널을 N단계 전과 비교해 같은지 판단합니다',
      'N = 2일 때, 20개의 판단 중 15개 이상 맞히면 클리어입니다'
    ],
    ar: [
      'مساران في الوقت نفسه: مسار للمواقع ومسار للحروف',
      'قارن كل واحد منهما بما كان عليه قبل N خطوة، وانظر هل هما متماثلان',
      'N = ٢، اجتز بالحصول على ١٥ إجابة صحيحة على الأقل من ٢٠ حكمًا'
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
    ],
    it: [
      'Parole e immagini compaiono insieme: devi ricordare entrambi i canali',
      'Poi, data una parola, trova l’immagine che le corrisponde',
      '6 domande in tutto: almeno 5 giuste per superarlo'
    ],
    pt: [
      'Palavras e imagens aparecem juntas; memorize os dois canais',
      'Depois, para cada palavra, encontre a imagem correspondente',
      'São 6 questões; acerte pelo menos 5 para concluir'
    ],
    ru: [
      'Слова показываются вместе с картинками — запомни оба канала',
      'Потом по слову найди подходящую картинку',
      'Всего 6 вопросов; чтобы пройти, нужно верно ответить минимум на 5'
    ],
    ja: [
      '単語と画像が一緒に出てきます。両方のチャンネルを覚えてください',
      'そのあと、単語に合う画像を探します',
      '全 6 問、5 問以上正解ならクリアです'
    ],
    ko: [
      '단어와 그림이 함께 제시되며, 두 채널을 모두 기억해야 합니다',
      '그다음 단어를 보고 그에 맞는 그림을 찾습니다',
      '총 6문제이며, 5문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر الكلمات مقترنة بالصور — احفظ المسارين معًا',
      'بعد ذلك تُعطى كلمة وعليك أن تجد صورتها',
      '٦ أسئلة في المجموع؛ اجتز بـ ٥ إجابات صحيحة على الأقل'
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
    ],
    it: [
      'Memorizza prima un numero di 4 cifre',
      'Nel mezzo si inserisce un calcolo mentale: devi calcolare e intanto tenere a mente quelle 4 cifre',
      'In Normale: alla fine ricordi le cifre; 3 manche da 12 cifre in totale, almeno 9 cifre giuste per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Primeiro memorize 4 dígitos',
      'No meio do caminho entra um cálculo mental: você faz a conta e segura os 4 dígitos',
      'No Normal: no fim, lembre os dígitos; em 3 rodadas são 12 dígitos, acerte pelo menos 9 para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Сначала запомни 4 цифры',
      'Потом вклинивается устный счёт — считай и одновременно удерживай эти 4 цифры',
      'Обычный уровень: в конце вспомни цифры; 3 раунда — всего 12 цифр, чтобы пройти, нужно верно назвать минимум 9; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      'まず 4 桁の数字を覚えます',
      '途中で暗算が入ります。計算しながらその 4 桁を覚えておいてください',
      'ノーマル：最後に数字を思い出します。3 ラウンドで計 12 桁、9 桁以上正解ならクリアです。ラウンド数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '먼저 4자리 숫자를 기억합니다',
      '중간에 암산이 끼어들며, 계산하면서 그 4자리를 지켜야 합니다',
      '보통: 마지막에 숫자를 회상합니다. 3라운드 총 12자리 중 9자리 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'احفظ ٤ أرقام أولًا',
      'ثم يقاطعك حساب ذهني — عليك أن تحتفظ بهذه ٤ أرقام أثناء الحساب',
      'المستوى العادي: استرجع الأرقام في النهاية؛ على مدى ٣ جولات (١٢ رقمًا)، اجتز بـ ٩ إجابات صحيحة على الأقل؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Alcuni eventi compaiono uno dopo l’altro, in ordine',
      'Poi vengono mescolati e devi ritoccarli nell’ordine originale',
      'Il numero di manche cambia con la difficoltà (3 in Normale); almeno 2 manche giuste per superarlo — una manche conta solo se tutti e 4 gli eventi sono in ordine'
    ],
    pt: [
      'Vários eventos aparecem um a um, em ordem',
      'Depois eles são embaralhados e você toca de volta na ordem original',
      'O número de rodadas varia com a dificuldade (Normal: 3); acerte pelo menos 2 rodadas para concluir — uma rodada só conta se os 4 eventos estiverem certos'
    ],
    ru: [
      'Несколько событий появляются по очереди, по порядку',
      'Затем их перемешивают — нажми их заново в исходном порядке',
      'Число раундов зависит от сложности (на обычном — 3); чтобы пройти, нужно верно пройти минимум 2 раунда — раунд засчитывается, только если все 4 события стоят по порядку'
    ],
    ja: [
      'いくつかの出来事が 1 つずつ順番に現れます',
      'そのあと順番がバラバラになるので、元の順番どおりにタップしていきます',
      'ラウンド数はレベルによって変わります（ノーマルは 3 ラウンド）。2 ラウンド以上正解ならクリアです。1 ラウンドは 4 つの出来事がすべて正しい順番のときだけ正解になります'
    ],
    ko: [
      '몇 가지 사건이 순서대로 하나씩 등장합니다',
      '그 뒤 섞이면, 원래 순서대로 다시 누릅니다',
      '라운드 수는 난이도에 따라 달라집니다(보통 3라운드). 2라운드 이상 맞히면 클리어이며, 한 라운드는 사건 4개를 모두 맞혀야 인정됩니다'
    ],
    ar: [
      'تظهر عدة أحداث واحدًا بعد الآخر بالترتيب',
      'ثم تُخلط، وعليك أن تضغطها مرة أخرى بالترتيب الأصلي',
      'عدد الجولات يتغير مع الصعوبة (٣ في العادي)؛ اجتز بـ ٢ جولات صحيحة على الأقل — لا تُحسب الجولة إلا إذا جاءت أحداثها ٤ كلها بالترتيب'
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
    ],
    it: [
      'Memorizza prima il nome associato a 6 volti',
      'Poi i volti compaiono uno alla volta: abbinali al nome giusto',
      '6 domande: almeno 5 giuste per superarlo'
    ],
    pt: [
      'Primeiro memorize o nome de cada uma das 6 faces',
      'Depois as faces aparecem uma a uma e você escolhe o nome certo',
      'Acerte pelo menos 5 de 6 para concluir'
    ],
    ru: [
      'Сначала запомни имена, привязанные к 6 лицам',
      'Затем лица показывают по одному — подбери к каждому правильное имя',
      'Чтобы пройти, нужно верно ответить минимум на 5 из 6 вопросов'
    ],
    ja: [
      'まず 6 つの顔と、それぞれの名前を覚えます',
      'そのあと顔が 1 つずつ出てくるので、正しい名前を選びます',
      '6 問中 5 問以上正解ならクリアです'
    ],
    ko: [
      '먼저 6개의 얼굴과 각각의 이름을 기억합니다',
      '그 뒤 얼굴이 하나씩 나오면 맞는 이름을 연결합니다',
      '6문제 중 5문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'احفظ أولًا الأسماء المرتبطة بـ ٦ وجوه',
      'ثم يظهر كل وجه وتختار له الاسم الصحيح',
      'اجتز بـ ٥ إجابات صحيحة على الأقل من ٦'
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
    ],
    it: [
      'Memorizza prima il «tratto» di ciascuno dei 6 volti (per esempio un’etichetta di professione o di hobby)',
      'Poi, guardando il volto, ricorda a quale tratto corrisponde',
      '6 domande: almeno 5 giuste per superarlo'
    ],
    pt: [
      'Primeiro memorize o «traço» de cada uma das 6 faces (por exemplo, uma etiqueta de profissão ou hobby)',
      'Depois, olhando a face, lembre a qual traço ela corresponde',
      'Acerte pelo menos 5 de 6 para concluir'
    ],
    ru: [
      'Сначала запомни «черту» каждого из 6 лиц (например, ярлык профессии или увлечения)',
      'Затем по лицу вспомни, какая черта ему принадлежит',
      'Чтобы пройти, нужно верно ответить минимум на 5 из 6 вопросов'
    ],
    ja: [
      'まず 6 つの顔と、それぞれの「特徴」（職業や趣味のタグなど）を覚えます',
      'そのあと顔を見て、どれが対応するかを思い出します',
      '6 問中 5 問以上正解ならクリアです'
    ],
    ko: [
      '먼저 6개의 얼굴과 각각의 \'특질\'(직업이나 취미 태그 등)을 기억합니다',
      '그 뒤 얼굴을 보고 어떤 특질인지 떠올립니다',
      '6문제 중 5문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'احفظ أولًا السمة المرتبطة بكل وجه من ٦ وجوه — وسم مهنة أو هواية، مثلًا',
      'ثم انظر إلى الوجه واسترجع السمة التي تناسبه',
      'اجتز بـ ٥ إجابات صحيحة على الأقل من ٦'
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
    ],
    it: [
      'Su una griglia 4×4 si accendono 3 caselle rosse e 3 blu',
      'Quando vengono coperte, tocca solo il colore che ti è stato chiesto',
      'Si supera se tutte e 3 le caselle che scegli sono giuste'
    ],
    pt: [
      'Em uma grade 4×4 acendem 3 casas vermelhas e 3 azuis',
      'Depois que a grade é coberta, toque apenas as da cor pedida',
      'Conclua acertando as 3 casas escolhidas'
    ],
    ru: [
      'На сетке 4×4 загораются 3 красные и 3 синие клетки',
      'После того как их скроют, нажми только клетки названного цвета',
      'Чтобы пройти, все 3 выбранные клетки должны быть верными'
    ],
    ja: [
      '4×4 のマスに、赤 3 マスと青 3 マスが点灯します',
      '隠されたあと、指定された色のマスだけをタップします',
      '選んだ 3 マスがすべて正しければクリアです'
    ],
    ko: [
      '4×4 칸에 빨간 칸 3개와 파란 칸 3개가 켜집니다',
      '가려진 뒤, 지정된 색만 누릅니다',
      '고른 3칸이 모두 맞으면 클리어입니다'
    ],
    ar: [
      'تُضيء ٣ خلايا حمراء و٣ زرقاء على شبكة ٤×٤',
      'بعد أن تُحجب، اضغط الخلايا باللون المطلوب فقط',
      'يجب أن تصحّ اختياراتك الـ ٣ كلها لتجتاز'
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
    ],
    it: [
      'Compare una fila di frecce: solo quella al centro è l’obiettivo',
      'Le frecce ai lati possono puntare nello stesso verso o in quello opposto — ignorale',
      'In Normale: almeno 11 risposte giuste su 12 e un tempo di reazione medio sotto 900 ms per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Aparece uma fileira de setas; só a do meio é o objetivo',
      'As setas dos lados podem apontar no mesmo sentido ou no contrário — ignore-as',
      'No Normal: acerte pelo menos 11 de 12 questões e fique com reação média abaixo de 900ms para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Появляется ряд стрелок — цель только средняя',
      'Боковые стрелки могут смотреть туда же или в другую сторону — не обращай на них внимания',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 11 из 12 и иметь среднюю реакцию ниже 900ms; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '矢印が一列に並びます。目標は真ん中の 1 つだけです',
      '両側の矢印は同じ向きのことも逆向きのこともあります。無視してください',
      'ノーマル：12 問中 11 問以上正解し、平均反応が 900ms 未満ならクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '화살표 한 줄이 나타나며, 가운데 하나만 목표입니다',
      '양옆 화살표는 같은 방향일 수도 반대일 수도 있으니 무시합니다',
      '보통: 12문제 중 11문제 이상 맞히고 평균 반응이 900ms 미만이면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يظهر صف من الأسهم؛ السهم الأوسط وحده هو الهدف',
      'قد تتفق الأسهم الجانبية معه أو تشير في الاتجاه المعاكس — تجاهلها',
      'المستوى العادي: اجتز بـ ١١ إجابة صحيحة على الأقل من ١٢ ومتوسط زمن رد أقل من ٩٠٠ms؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Tocca il disco a tempo con un battito da 100 BPM',
      'Cerca di cadere sul battito: il sistema registra l’errore di ogni tuo tocco',
      'In Normale: almeno 16 battiti centrati su 20 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Toque o disco no ritmo de 100 BPM',
      'Tente cair exatamente na batida; o sistema registra o seu erro a cada toque',
      'No Normal: acerte pelo menos 16 de 20 batidas para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Постукивай по диску в такт ритму 100 BPM',
      'Старайся попадать точно в долю — система записывает твою ошибку при каждом нажатии',
      'Обычный уровень: чтобы пройти, нужно попасть минимум в 16 из 20 долей; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '100 BPM のビートに合わせて円盤をタップします',
      'できるだけ拍点にぴったり合わせてください。タップごとのずれが記録されます',
      'ノーマル：20 拍のうち 16 拍以上当てればクリアです。拍数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '100 BPM 박자에 맞춰 원반을 누릅니다',
      '박자 위에 최대한 맞추며, 매번의 오차가 기록됩니다',
      '보통: 20박자 중 16박자 이상 명중하면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'اضغط القرص على إيقاع ١٠٠ BPM',
      'اجتهد أن تكون الضغطة على النبضة نفسها — يُسجَّل خطأ التوقيت في كل ضغطة',
      'المستوى العادي: اجتز بـ ١٦ إصابة على الأقل من ٢٠ نبضة؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Su una griglia 4×4 un fantasma lampeggia per un attimo e sparisce',
      'Toccalo finché è ancora lì; più si va avanti, più lampeggia rapido',
      'Il numero di fantasmi dipende dalla difficoltà (11 / 15 / 20); catturane circa l’80% per superarlo'
    ],
    pt: [
      'Em uma grade 4×4 um fantasma pisca e já desaparece',
      'Toque nele enquanto ainda está lá; quanto mais avança, mais rápido ele pisca',
      'O total de fantasmas varia com a dificuldade (11 / 15 / 20); pegue cerca de oitenta por cento para concluir'
    ],
    ru: [
      'На сетке 4×4 призрак мелькает на мгновение',
      'Нажми на него, пока он ещё виден; чем дальше, тем быстрее он мелькает',
      'Общее число призраков зависит от сложности (11 / 15 / 20); чтобы пройти, поймай примерно восемь из десяти'
    ],
    ja: [
      '4×4 のマスにゴーストが一瞬だけ現れます',
      '出ているうちにタップしてください。進むほど現れて消えるのが速くなります',
      'ゴーストの総数はレベルによって変わります（11 / 15 / 20 匹）。約 80%捕まえればクリアです'
    ],
    ko: [
      '4×4 칸 어딘가에 유령이 잠깐 번쩍입니다',
      '아직 있을 때 누르며, 뒤로 갈수록 빨라집니다',
      '유령 수는 난이도에 따라 다릅니다(11 / 15 / 20마리). 약 80%를 잡으면 클리어입니다'
    ],
    ar: [
      'يلمع شبح لفترة قصيرة في مكان ما على شبكة ٤×٤',
      'اضغطه بينما لا يزال ظاهرًا — وهو يزداد سرعة مع تقدمك',
      'عدد الأشباح يتوقف على الصعوبة (١١ / ١٥ / ٢٠)؛ التقط نحو ٨٠٪ لتجتاز'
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
    ],
    it: [
      'Memorizza prima una lista della spesa',
      'Poi rispondi una domanda alla volta: «questo oggetto era nella lista?»',
      'Il numero di manche cambia con la difficoltà (3 in Normale); almeno il 75% di risposte giuste per superarlo'
    ],
    pt: [
      'Primeiro memorize uma lista de compras',
      'Depois, questão a questão, decida «este item está na lista?»',
      'O número de rodadas varia com a dificuldade (Normal: 3); acerte 75% ou mais para concluir'
    ],
    ru: [
      'Сначала запомни список покупок',
      'Затем по одному отвечай: этот товар был в списке?',
      'Число раундов зависит от сложности (на обычном — 3); чтобы пройти, нужно не меньше 75% верных ответов'
    ],
    ja: [
      'まず買い物リストを覚えます',
      'そのあと 1 問ずつ「この品はリストにあったか」を判断します',
      'ラウンド数はレベルによって変わります（ノーマルは 3 ラウンド）。75% 以上正解ならクリアです'
    ],
    ko: [
      '먼저 장보기 목록을 기억합니다',
      '그 뒤 한 문제씩 \'이 물건이 목록에 있었나\'를 판단합니다',
      '라운드 수는 난이도에 따라 달라집니다(보통 3라운드). 75% 이상 맞히면 클리어입니다'
    ],
    ar: [
      'احفظ أولًا قائمة مشتريات',
      'ثم أجب سؤالًا تلو الآخر: هل كان هذا العنصر في القائمة؟',
      'عدد الجولات يتغير مع الصعوبة (٣ في العادي)؛ اجتز بـ ٧٥% إجابات صحيحة على الأقل'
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
    ],
    it: [
      'Le caselle colorate si accendono per 2 secondi, poi si spengono',
      'Ritocca a memoria tutte le caselle che erano accese',
      'Si supera completando di fila le manche del proprio livello (3 / 4 / 5 a seconda della difficoltà); un solo errore e hai perso'
    ],
    pt: [
      'As casas coloridas acendem por 2 segundos e apagam',
      'De memória, toque de volta todas as casas que acenderam',
      'Conclua passando os níveis desta dificuldade (3 / 4 / 5); um erro e você perde'
    ],
    ru: [
      'Цветные клетки горят 2 секунды, потом гаснут',
      'По памяти нажми все клетки, которые горели',
      'Чтобы пройти, нужно подряд пройти квоту уровня (3 / 4 / 5 раундов); одна ошибка — и ты проиграл'
    ],
    ja: [
      '色マスが 2 秒点灯してから消えます',
      '記憶を頼りに、光ったマスをすべてタップします',
      'このレベルで決められたラウンド数（3 / 4 / 5 ラウンド）を続けてクリアすれば達成です。1 回でも間違えると負けになります'
    ],
    ko: [
      '색 칸이 2초 동안 켜졌다가 꺼집니다',
      '기억으로 켜졌던 칸을 모두 다시 누릅니다',
      '이 난이도의 레벨 수(3 / 4 / 5레벨)를 연속으로 통과하면 클리어입니다. 한 번 틀리면 실패합니다'
    ],
    ar: [
      'تُضيء الخلايا الملونة لمدة ٢ ثانية ثم تنطفئ',
      'اضغط مرة أخرى كل خلية أضاءت، من الذاكرة',
      'اجتز حصة هذا المستوى من الجولات (٣ / ٤ / ٥ حسب الصعوبة)؛ خطأ واحد وتعني الخسارة'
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
    ],
    it: [
      'Un gruppo di caselle lampeggia una volta sola',
      'Ritoccale tutte a memoria',
      'Completa 5 manche per superarlo; 3 tocchi sbagliati e hai perso'
    ],
    pt: [
      'Um conjunto de casas pisca rapidamente',
      'Toque todas elas de memória',
      'Passe 5 níveis para concluir; 3 toques errados e você falha'
    ],
    ru: [
      'Набор клеток мигает один раз',
      'По памяти нажми их все',
      'Пройди 5 раундов, чтобы победить; 3 неверных нажатия — и ты проиграл'
    ],
    ja: [
      'いくつかのマスが一瞬光ります',
      '記憶を頼りに、そのすべてをタップします',
      '5 ラウンドクリアで達成です。3 回間違えると失敗になります'
    ],
    ko: [
      '칸 묶음이 한 번 번쩍입니다',
      '기억으로 그 칸들을 모두 누릅니다',
      '5레벨을 통과하면 클리어입니다. 3번 잘못 누르면 실패합니다'
    ],
    ar: [
      'تومض مجموعة من الخلايا مرة واحدة',
      'اضغطها كلها من الذاكرة',
      'اجتز ٥ جولات لتفوز؛ ٣ ضغطات خاطئة وتعني الخسارة'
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
    ],
    it: [
      'Alcuni punti si illuminano per un attimo: sono gli obiettivi da tenere d’occhio',
      'Quando l’evidenziazione svanisce, si mescolano agli altri punti e si muovono tutti insieme',
      'In Normale: a fermo immagine indica gli obiettivi iniziali; almeno 2 manche su 3 del tutto giuste per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Alguns pontos brilham primeiro — são os objetivos que você deve seguir',
      'Quando o brilho some, eles se misturam aos outros pontos e todos se movem',
      'No Normal: quando pararem, aponte aqueles objetivos; acerte pelo menos 2 de 3 rodadas para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Несколько точек ненадолго подсвечиваются — это цели, за которыми надо следить',
      'Подсветка гаснет, и они двигаются вместе с остальными точками',
      'Обычный уровень: когда всё остановится, укажи исходные цели; чтобы пройти, нужно минимум 2 полностью верных раунда из 3; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      'いくつかの点が一瞬光ります。それが見張るべき目標です',
      '光が消えると、その目標はほかの点に紛れて一緒に動きます',
      'ノーマル：止まったあとにさっきの目標を指します。3 ラウンド中 2 ラウンド以上すべて正解ならクリアです。ラウンド数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '몇 개의 점이 먼저 잠깐 밝아지며, 그것이 주시할 목표입니다',
      '밝기가 사라진 뒤 목표들은 다른 점들 속에 섞여 함께 움직입니다',
      '보통: 멈춘 뒤 방금 그 목표들을 짚습니다. 3라운드 중 2라운드 이상 모두 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تضيء عدة نقاط لفترة قصيرة — تلك هي الأهداف التي عليك متابعتها',
      'يخبو التمييز فتتحرك بين بقية النقاط',
      'المستوى العادي: عندما يتوقف كل شيء، أشِر إلى الأهداف الأصلية؛ اجتز بـ ٢ جولات كاملتي الصحة على الأقل من ٣؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Le lettere compaiono una alla volta',
      'Ogni volta decidi: questa lettera è identica a quella di 2 passi prima?',
      'In Normale: 12 prove in tutto, almeno 9 giuste per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'As letras aparecem uma a uma',
      'A cada letra, julgue: é igual à que apareceu 2 passos antes?',
      'No Normal: são 12 tentativas; acerte pelo menos 9 para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Буквы появляются по одной',
      'Каждый раз решай: совпадает ли текущая буква с той, что была 2 шага назад',
      'Обычный уровень: всего 12 проб, чтобы пройти, нужно верно ответить минимум на 9; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '文字が 1 つずつ出てきます',
      '毎回、今の文字が 2 ステップ前の文字と同じかどうかを判断します',
      'ノーマル：全 12 試行、9 つ以上正解ならクリアです。試行数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '글자가 하나씩 나타납니다',
      '매번 판단합니다: 지금 글자가 2단계 전 글자와 같은지',
      '보통: 총 12시행 중 9개 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تظهر الحروف واحدًا واحدًا',
      'في كل مرة، حدّد هل الحرف الحالي مطابق للحرف الذي ظهر قبل ٢ خطوة',
      'المستوى العادي: ١٢ اختبارًا في المجموع؛ اجتز بـ ٩ إجابات صحيحة على الأقل؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Leggi una storia molto breve',
      'Finito di leggere, rispondi a memoria a domande di dettaglio (3 per storia)',
      'La difficoltà decide la soglia per superarlo: 4 in Facile / 5 in Normale / 6 in Difficile (in tutto si possono rispondere a 6 domande)'
    ],
    pt: [
      'Leia uma historinha bem curta',
      'Depois de ler, responda de memória perguntas de detalhe (3 por história)',
      'A dificuldade define a meta: Fácil 4 / Normal 5 / Difícil 6 acertos (são 6 questões no total)'
    ],
    ru: [
      'Прочитай очень короткий рассказ',
      'После чтения ответь по памяти на вопросы о деталях (по 3 на рассказ)',
      'Порог прохождения зависит от сложности: 4 на простом / 5 на обычном / 6 на сложном (всего даётся 6 вопросов)'
    ],
    ja: [
      'とても短い物語を読みます',
      '読み終わったら記憶を頼りに細かい質問に答えます（1 話につき 3 問）',
      'クリア条件はレベルで決まります：イージー 4 問 / ノーマル 5 問 / ハード 6 問（全体で 6 問出題されます）'
    ],
    ko: [
      '아주 짧은 이야기를 읽습니다',
      '읽은 뒤 기억으로 세부 문제에 답합니다(이야기당 3문제)',
      '클리어 기준은 난이도가 정합니다: 쉬움 4문제 / 보통 5문제 / 어려움 6문제(전체 6문제에 답할 수 있습니다)'
    ],
    ar: [
      'اقرأ قصة قصيرة جدًا',
      'ثم أجب عن أسئلة تفصيلية من الذاكرة — ٣ لكل قصة',
      'حد الاجتياز يعتمد على الصعوبة: ٤ في السهل، ٥ في العادي، ٦ في الصعب (ستة أسئلة متاحة في المجموع)'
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
    ],
    it: [
      'Lo schermo è pieno di blocchi colorati, ma gli spazi vuoti compongono una forma',
      'Riconosci quale forma crea questo «spazio negativo»',
      'Le manche dipendono dalla difficoltà (4 in Facile / 6 in Normale / 8 in Difficile); tocca la soglia di 3 / 5 / 7 per superarlo'
    ],
    pt: [
      'A tela está cheia de blocos de cor, mas o espaço vazio forma uma figura',
      'Identifique qual é essa figura de «espaço negativo»',
      'Os níveis variam com a dificuldade (Fácil 4 / Normal 6 / Difícil 8); chegue à meta de acertos (3 / 5 / 7) para concluir'
    ],
    ru: [
      'Экран заполнен цветными блоками, но промежутки между ними складываются в фигуру',
      'Узнай, какая фигура образует это «негативное пространство»',
      'Число раундов зависит от сложности (4 на простом / 6 на обычном / 8 на сложном); чтобы пройти, верных ответов должно дойти до порога (3 / 5 / 7)'
    ],
    ja: [
      '画面じゅうがカラーブロックで埋まりますが、すき間の部分が 1 つの形を作っています',
      'その「ネガティブスペース」の形がどれかを当てます',
      'ラウンド数はレベルで決まります（イージー 4 / ノーマル 6 / ハード 8）。クリア条件（3 / 5 / 7）まで正解すれば達成です'
    ],
    ko: [
      '화면이 색 블록으로 가득하지만, 여백 부분이 하나의 도형을 이룹니다',
      '이 \'여백(네거티브 스페이스)\' 도형이 무엇인지 알아냅니다',
      '레벨 수는 난이도에 따라 다릅니다(쉬움 4 / 보통 6 / 어려움 8). 정답 3 / 5 / 7개에 도달하면 클리어입니다'
    ],
    ar: [
      'تمتلئ الشاشة بمكعبات ملونة، لكن الفراغات بينها ترسم شكلًا',
      'تعرّف على الشكل الذي يكوّنه هذا «الفراغ السالب»',
      'الجولات حسب الصعوبة (٤ سهل، ٦ عادي، ٨ صعب)؛ الوصول إلى حد الاجتياز ٣ أو ٥ أو ٧ يعني الاجتياز'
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
    ],
    it: [
      '5 oggetti sono disposti in 6 caselle',
      'La copertura lampeggia, e uno di loro si sposta di nascosto in un’altra casella',
      'In Normale: indica chi si è mosso; almeno 6 manche giuste su 8 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      '6 casas abrigam 5 objetos',
      'Uma cobertura pisca e um deles troca de casa escondido',
      'No Normal: aponte quem se moveu; acerte pelo menos 6 de 8 rodadas para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'В 6 клетках стоит 5 предметов',
      'Промелькнула заслонка — и один из них потихоньку переехал в другую клетку',
      'Обычный уровень: укажи, кто сдвинулся; чтобы пройти, нужно верно ответить минимум в 6 из 8 раундов; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '6 つのマスに 5 つの物が置かれています',
      '覆いが一瞬ちらついたあと、そのうちの 1 つがこっそり別のマスへ移っています',
      'ノーマル：どれが動いたかを指します。8 ラウンド中 6 ラウンド以上正解ならクリアです。ラウンド数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '6개의 칸에 5개의 물건이 놓여 있습니다',
      '가리개가 한 번 번쩍인 뒤, 하나가 몰래 다른 칸으로 옮겨 갑니다',
      '보통: 누가 움직였는지 짚습니다. 8라운드 중 6라운드 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      '٥ أشياء في ٦ خلايا',
      'يلمع حجاب، فينتقل أحدها خلسة إلى خلية أخرى',
      'المستوى العادي: أشِر إلى أيها تحرك؛ اجتز بـ ٦ جولات صحيحة على الأقل من ٨؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Guarda prima sotto quale scatola si trova 💎',
      'Le scatole iniziano a scambiarsi a due a due: tieni lo sguardo su dove finisce',
      'In Normale: almeno 6 manche indovinate su 8 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Primeiro veja bem debaixo de qual caixa está o 💎',
      'As caixas começam a trocar de lugar duas a duas; acompanhe onde ele para',
      'No Normal: acerte pelo menos 6 de 8 rodadas para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Сначала рассмотри, под какой коробкой 💎',
      'Коробки начинают меняться местами парами — не своди глаз с того, где он окажется',
      'Обычный уровень: чтобы пройти, нужно угадать минимум в 6 из 8 раундов; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      'まず 💎 がどの箱の下に入ったかを見ます',
      '箱が 2 つずつ入れ替わり始めるので、その行き先をずっと見つめます',
      'ノーマル：8 ラウンド中 6 ラウンド以上当てればクリアです。ラウンド数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '먼저 💎이 어느 상자 아래에 있는지 확인합니다',
      '상자들이 둘씩 자리를 바꾸기 시작하니, 💎의 최종 위치를 계속 지켜봅니다',
      '보통: 8라운드 중 6라운드 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'انظر أولًا تحت أي صندوق يوجد 💎',
      'تبدأ الصناديق بالتبادل اثنين اثنين — راقب أين ينتهي به الأمر',
      'المستوى العادي: اجتز بـ ٦ جولات صحيحة على الأقل من ٨؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Un gruppo di piccoli calcoli compare in ordine: risolvili uno per uno',
      'Ricorda ogni risultato man mano che lo ottieni',
      'Finiti tutti, richiama quei risultati nell’ordine originale; si supera passando da gruppi di 2 → 3 → 4'
    ],
    pt: [
      'Um conjunto de continhas aparece em ordem; resolva uma a uma',
      'Memorize cada resultado',
      'Quando as contas acabarem, lembre os resultados na ordem original; conclua passando todos os tamanhos 2 → 3 → 4'
    ],
    ru: [
      'Набор небольших задачек появляется по порядку — реши каждую',
      'Запоминай каждый результат по ходу',
      'Когда всё закончится, вспомни эти результаты в исходном порядке; чтобы пройти, пройди все длины набора 2 → 3 → 4'
    ],
    ja: [
      '小さな問題が順番に 1 問ずつ出てくるので、順に解いていきます',
      '出した答えは、そのたびに覚えておきます',
      '問題がすべて終わったら、元の順番どおりに答えを思い出します。組の長さ 2 → 3 → 4 をすべて通せば達成です'
    ],
    ko: [
      '작은 문제들이 순서대로 나오며, 하나씩 계산합니다',
      '계산한 결과를 모두 기억해야 합니다',
      '모든 문제가 끝나면 그 결과들을 원래 순서대로 회상합니다. 묶음 길이 2 → 3 → 4를 모두 통과하면 클리어입니다'
    ],
    ar: [
      'تظهر مجموعة من المسائل الصغيرة بالترتيب — احسب كل واحدة منها',
      'تذكّر كل نتيجة أثناء ذلك',
      'عندما تنتهي كلها، استرجع تلك النتائج بالترتيب الأصلي؛ اجتز بالمرور بأطوال المجموعات ٢ → ٣ → ٤'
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
    ],
    it: [
      'Tieni gli occhi fissi sul ➕ al centro dello schermo, non spostarli',
      'Riconosci con la coda dell’occhio il simbolo che lampeggia ai margini',
      'Il numero di prove cambia con la difficoltà (14 in Normale); circa sette giuste su dieci per superarlo'
    ],
    pt: [
      'Fixe os olhos no ➕ no centro da tela e não desvie',
      'Com a visão periférica, identifique os símbolos que passam rápido em volta',
      'O número de vezes varia com a dificuldade (Normal: 14); acerte cerca de setenta por cento para concluir'
    ],
    ru: [
      'Держи взгляд на ➕ в центре экрана и не отводи',
      'Боковым зрением опознай символ, мелькнувший на периферии',
      'Число проб зависит от сложности (на обычном — 14); чтобы пройти, нужно около семи верных из десяти'
    ],
    ja: [
      '画面中央の ➕ から目を離さないでください',
      '周辺に一瞬出る記号を、視野の端で見分けます',
      '回数はレベルによって変わります（ノーマルは 14 回）。約 70%正解すればクリアです'
    ],
    ko: [
      '시야를 화면 중앙의 ➕에 고정하고 움직이지 않습니다',
      '주변 시야로 스쳐 지나가는 기호를 알아냅니다',
      '횟수는 난이도에 따라 달라집니다(보통 14회). 약 70%를 맞히면 클리어입니다'
    ],
    ar: [
      'ثبّت عينيك على ➕ في وسط الشاشة',
      'حدّد الرمز الذي يلمع في طرف نظرك دون أن تنظر إليه',
      'عدد الاختبارات يتغير مع الصعوبة (١٤ في العادي)؛ اجتز بنحو سبع إجابات صحيحة من عشر'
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
    ],
    it: [
      'Fissa prima il punto di fissazione al centro',
      'Poi compare un indizio di direzione, subito dopo arriva l’obiettivo',
      'In Normale: tocca il prima possibile il lato dove è comparso l’obiettivo; almeno 12 giuste su 16 per superarlo (più sei rapido, più punteggio fai); il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Primeiro fixe o ponto central',
      'Depois aparece uma dica de direção e, em seguida, o objetivo',
      'No Normal: toque o mais rápido possível no lado onde o objetivo aparece; acerte pelo menos 12 de 16 para concluir (quanto mais rápido, maior a pontuação); o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Сначала зафиксируй взгляд на центральной точке',
      'Потом появится подсказка направления, а следом — цель',
      'Обычный уровень: как можно быстрее нажми ту сторону, где появилась цель; чтобы пройти, нужно верно ответить минимум на 12 из 16 (чем быстрее, тем больше очков); число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      'まず中央の注視点を見つめます',
      'そのあと方向の手がかりが出て、続いて目標が現れます',
      'ノーマル：目標が出た側をできるだけ早くタップします。16 回中 12 回以上正解ならクリアです（速いほどスコアが高くなります）。試行数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '먼저 중앙의 주시점을 봅니다',
      '그다음 방향 단서가 나오고, 이어서 목표가 나타납니다',
      '보통: 목표가 나타난 쪽을 최대한 빨리 누릅니다. 16회 중 12회 이상 맞히면 클리어입니다(빠를수록 점수가 높습니다). 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'ثبّت نظرك على النقطة في المركز',
      'ثم تظهر إشارة اتجاهية، وبعدها يظهر الهدف',
      'المستوى العادي: اضغط الجانب الذي ظهر عليه الهدف بأسرع ما يمكن؛ اجتز بـ ١٢ إجابة صحيحة على الأقل من ١٦، والأسرع يحصل على أعلى؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Leggi una frase alla volta e decidi se ha senso',
      'Finito il gruppo, richiama in ordine la parola chiave di ogni frase',
      'Si supera passando da gruppi di 2 → 3 → 4; un giudizio sbagliato o un ordine di richiamo errato ti fa perdere'
    ],
    pt: [
      'Leia frase por frase e julgue se cada uma faz sentido',
      'Ao terminar um conjunto, lembre de memória a palavra-chave de cada frase, em ordem',
      'Conclua passando todos os tamanhos 2 → 3 → 4; errar um julgamento ou a ordem da lembrança é falha'
    ],
    ru: [
      'Читай по одному предложению и решай, имеет ли каждое смысл',
      'После набора вспомни ключевое слово каждого предложения по порядку',
      'Чтобы пройти, пройди все длины набора 2 → 3 → 4; ошибка в оценке или в порядке припоминания — провал'
    ],
    ja: [
      '1 文ずつ読み、それぞれ筋が通るかどうかを判断します',
      '1 組読み終わったら、各文のキーワードを順番に思い出します',
      '組の長さ 2 → 3 → 4 をすべて通せば達成です。判断を間違えても、思い出す順番を間違えても失敗になります'
    ],
    ko: [
      '문장을 하나씩 읽고, 각 문장이 말이 되는지 판단합니다',
      '한 묶음을 다 읽으면 각 문장의 핵심 단어를 순서대로 회상합니다',
      '묶음 길이 2 → 3 → 4를 모두 통과하면 클리어입니다. 판단을 틀리거나 회상 순서를 틀리면 실패합니다'
    ],
    ar: [
      'اقرأ الجمل واحدة واحدة، واحكم على مدى منطقية كل جملة',
      'بعد المجموعة، استرجع الكلمة المفتاحية لكل جملة بالترتيب',
      'اجتز بالمرور بأطوال المجموعات ٢ → ٣ → ٤؛ حكم خاطئ أو ترتيب استرجاع خاطئ يعني الفشل'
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
    ],
    it: [
      'Memorizza prima le coppie di questa manche (6 in Normale)',
      'Poi te ne viene mostrata una metà per volta: tocca a memoria la metà giusta',
      'Il numero di domande cambia con la difficoltà (6 in Normale); circa otto giuste su dieci per superarlo'
    ],
    pt: [
      'Primeiro memorize os pares desta dificuldade (Normal: 6 pares)',
      'Depois é dada metade de cada par e você toca de memória a outra metade',
      'O número de questões varia com a dificuldade (Normal: 6); acerte cerca de oitenta por cento para concluir'
    ],
    ru: [
      'Сначала запомни пары этого уровня (на обычном — 6 пар)',
      'Затем тебе показывают одну половину каждой пары — по памяти нажми подходящую вторую',
      'Число вопросов зависит от сложности (на обычном — 6); чтобы пройти, нужно около восьми верных из десяти'
    ],
    ja: [
      'まずこのレベルのペアを覚えます（ノーマルは 6 組）',
      'そのあと各ペアの片方が出るので、記憶を頼りにもう片方をタップします',
      '問題数はレベルによって変わります（ノーマルは 6 問）。約 80%正解すればクリアです'
    ],
    ko: [
      '먼저 이 난이도의 짝을 기억합니다(보통 6쌍)',
      '그 뒤 각 짝의 한쪽만 제시되면, 기억으로 맞는 나머지 한쪽을 누릅니다',
      '문제 수는 난이도에 따라 달라집니다(보통 6문제). 약 80%를 맞히면 클리어입니다'
    ],
    ar: [
      'احفظ أولًا أزواج هذه الجولة (٦ في العادي)',
      'ثم يُعرض نصف كل زوج، وعليك أن تضغط النصف المطابق من الذاكرة',
      'عدد الأسئلة يتغير مع الصعوبة (٦ في العادي)؛ اجتز بنحو ثماني إجابات صحيحة من عشر'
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
    ],
    it: [
      'Guarda prima 4 battiti di esempio e nota l’intervallo tra loro',
      'Poi batti tu 4 colpi con lo stesso intervallo',
      'Si supera se l’errore medio sull’intervallo resta entro 150 ms'
    ],
    pt: [
      'Primeiro ouça 4 batidas de demonstração e note o intervalo entre elas',
      'Depois dê 4 batidas suas com o mesmo intervalo',
      'Conclua com erro médio de intervalo de no máximo 150ms'
    ],
    ru: [
      'Сначала посмотри на 4 показательных удара и запомни интервал между ними',
      'Затем сам отбей 4 удара с тем же интервалом',
      'Чтобы пройти, средняя ошибка интервала должна быть не больше 150ms'
    ],
    ja: [
      'まずお手本の 4 拍を見て、その間隔に注目します',
      'そのあと、同じ間隔で自分も 4 拍叩きます',
      '間隔の平均誤差が 150ms 以内ならクリアです'
    ],
    ko: [
      '먼저 시범 박자 4개를 보고, 간격을 파악합니다',
      '그다음 같은 간격으로 직접 4번 칩니다',
      '평균 간격 오차가 150ms를 넘지 않으면 클리어입니다'
    ],
    ar: [
      'شاهد ٤ نبضات توضيحية ولاحظ الفاصل بينها',
      'ثم اضغط ٤ نبضات بنفس الفاصل',
      'اجتز إذا بقي متوسط خطأ التوقيت في حدود ١٥٠ms'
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
    ],
    it: [
      'Una serie di caratteri sfreccia via: dentro c’è una cifra (T1)',
      'Due cose da dire: che cifra era? E dopo è lampeggiata una «sonda ✦»?',
      'Il numero di manche cambia con la difficoltà (4 manche, 8 punti in Normale); porta a casa circa il 75% dei punti per superarlo'
    ],
    pt: [
      'Uma sequência de caracteres passa rápido, com um número no meio (T1)',
      'Responda duas coisas: que número era? E depois dele passou uma «sonda ✦»?',
      'O número de rodadas varia com a dificuldade (Normal: 4 rodadas, 8 pontos no total); faça cerca de 75% dos pontos para concluir'
    ],
    ru: [
      'Быстро мелькает поток символов, и в нём одна цифра (T1)',
      'Ответь на два вопроса: какая это была цифра? И мелькнул ли после неё «зонд ✦»?',
      'Число раундов зависит от сложности (на обычном — 4 раунда, 8 очков); чтобы пройти, набери около 75% очков'
    ],
    ja: [
      '文字の列が高速で流れ、その中に数字が 1 つ（T1）混ざっています',
      '答えることは 2 つです：その数字はいくつだったか、そのあとに「プローブ ✦」が流れたかどうか',
      'ラウンド数はレベルによって変わります（ノーマルは 4 ラウンドで計 8 点）。約 75% の得点ならクリアです'
    ],
    ko: [
      '문자열이 빠르게 스쳐 지나가며, 그중에 숫자 하나(T1)가 있습니다',
      '두 가지를 답합니다: 그 숫자는 무엇이었는지, 그 뒤에 \'탐침 ✦\'이 스쳐 지나갔는지',
      '라운드 수는 난이도에 따라 달라집니다(보통 4라운드 총 8점). 약 75%의 점수를 받으면 클리어입니다'
    ],
    ar: [
      'يمر سيل من المحارف بسرعة، وفيه رقم واحد (T١)',
      'سؤالان: ما ذلك الرقم، وهل لمح بعدها «مسبار ✦»؟',
      'عدد الجولات يتغير مع الصعوبة (٤ جولات و٨ نقاط في العادي)؛ احصل على نحو ٧٥% من النقاط لتجتاز'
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
    ],
    it: [
      'I blocchi si illuminano uno dopo l’altro',
      'Questa volta ritoccali in ordine inverso (all’indietro, non in avanti)',
      'Indovina una sequenza di lunghezza 5 e lo superi; finite le 2 vite hai perso'
    ],
    pt: [
      'Os blocos acendem em sequência',
      'Desta vez toque de volta na ordem inversa (de trás para frente, não na ordem)',
      'Conclua acertando uma rodada de comprimento 5; com as 2 vidas gastas, você perde'
    ],
    ru: [
      'Квадраты загораются один за другим',
      'На этот раз нажми их в обратном порядке — наоборот, а не как было',
      'Чтобы победить, пройди раунд длиной 5; потеряешь 2 жизни — и ты проиграл'
    ],
    ja: [
      'ブロックが順番に光ります',
      '今回は逆の順番でタップします（逆唱えです。順方向ではありません）',
      '長さ 5 のラウンドを正解すれば達成です。ライフが 2 つともなくなると負けになります'
    ],
    ko: [
      '블록이 차례로 켜집니다',
      '이번에는 반대 순서로 눌러야 합니다(거꾸로, 정순이 아닙니다)',
      '길이 5인 한 회차를 맞히면 클리어입니다. 목숨 2개를 다 쓰면 패배합니다'
    ],
    ar: [
      'تضيء المربعات واحدًا بعد الآخر',
      'هذه المرة اضغطها بالترتيب العكسي — من الآخر إلى الأول، لا من الأول',
      'اجتز بجولة صحيحة من الطول ٥ لتفوز؛ إذا نفدت حياتاك الـ ٢ تخسر'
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
    ],
    it: [
      'Su una griglia 4×4 si accendono 6 caselle',
      'Quando vengono coperte, devi ritoccare «tutte e sei»',
      'Tutte e 6 devono essere esatte per superarlo'
    ],
    pt: [
      'Em uma grade 4×4 acendem 6 casas',
      'Depois que a grade é coberta, toque «todas» estas 6 casas de volta',
      'Conclua com as 6 casas totalmente corretas'
    ],
    ru: [
      'На сетке 4×4 загораются 6 клеток',
      'После того как их скроют, нажми «все» эти 6 клеток',
      'Чтобы пройти, все 6 клеток должны быть точно верными'
    ],
    ja: [
      '4×4 のマスに 6 マスが点灯します',
      '隠されたあと、この 6 マスを「すべて」タップします',
      '6 マスが完全に正しければクリアです'
    ],
    ko: [
      '4×4 칸에 6칸이 켜집니다',
      '가려진 뒤, 이 6칸을 \'모두\' 다시 누릅니다',
      '6칸이 완전히 맞으면 클리어입니다'
    ],
    ar: [
      'تُضيء ٦ خلايا على شبكة ٤×٤',
      'بعد أن تُحجب، اضغط الخلايا الـ ٦ «كلها» مرة أخرى',
      'يجب أن تكون الخلايا الـ ٦ كلها صحيحة تمامًا لتجتاز'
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
    ],
    it: [
      'Tre oggetti vengono sistemati in 9 caselle: memorizza dove sono',
      'Quando scompaiono, ricordane le posizioni',
      'Il numero di manche cambia con la difficoltà (3 manche, 9 domande in Normale); circa il 75% di risposte giuste per superarlo'
    ],
    pt: [
      '3 objetos são colocados em 9 casas; primeiro memorize as posições',
      'Depois que eles apagam, lembre pela posição',
      'O número de rodadas varia com a dificuldade (Normal: 3 rodadas, 9 perguntas no total); acerte cerca de 75% para concluir'
    ],
    ru: [
      '3 предмета расставляют в 9 клеток — запомни, где они',
      'Они исчезают, и ты вспоминаешь их места',
      'Число раундов зависит от сложности (на обычном — 3 раунда, 9 вопросов); чтобы пройти, ответь верно примерно на 75%'
    ],
    ja: [
      '3 つの物が 9 つのマスに置かれるので、まず位置を覚えます',
      'それらが消えたあと、位置を頼りに思い出します',
      'ラウンド数はレベルによって変わります（ノーマルは 3 ラウンドで計 9 問）。約 75% 正解すればクリアです'
    ],
    ko: [
      '물건 3개가 9개의 칸에 놓이니, 먼저 위치를 기억합니다',
      '칸이 꺼진 뒤, 위치를 기억으로 회상합니다',
      '라운드 수는 난이도에 따라 달라집니다(보통 3라운드 총 9문제). 약 75%를 맞히면 클리어입니다'
    ],
    ar: [
      'تُوضع ٣ أشياء في ٩ خلايا — احفظ مواقعها',
      'تختفي، فتسترجع مواقعها',
      'عدد الجولات يتغير مع الصعوبة (٣ جولات و٩ أسئلة في العادي)؛ اجتز بنحو ٧٥% إجابات صحيحة'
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
    ],
    it: [
      'La regola cambia ogni 3 domande, alternando «pari o dispari» e «maggiore o minore»',
      'Guarda quale regola è in vigore prima di rispondere',
      'In Normale: almeno 12 risposte giuste su 15 e un tempo di reazione medio sotto 1600 ms per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'A regra muda a cada 3 questões: alterne entre «par ou ímpar» e «comparar tamanho»',
      'Veja bem qual regra está valendo antes de responder',
      'No Normal: acerte pelo menos 12 de 15 questões e fique com reação média abaixo de 1600ms para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Правило меняется каждые 3 вопроса: то «чёт-нечет», то «больше-меньше»',
      'Перед ответом посмотри, какое правило сейчас действует',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 12 из 15 и иметь среднюю реакцию ниже 1600ms; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      'ルールは 3 問ごとに切り替わります：「奇数か偶数か」と「大きいか小さいか」を行き来します',
      '今どちらのルールなのかを確かめてから答えてください',
      'ノーマル：15 問中 12 問以上正解し、平均反応が 1600ms 未満ならクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '규칙이 3문제마다 바뀝니다: \'홀짝 판별\'과 \'크기 비교\'를 오갑니다',
      '지금 어떤 규칙인지 확인한 뒤 답합니다',
      '보통: 15문제 중 12문제 이상 맞히고 평균 반응이 1600ms 미만이면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تتبدّل القاعدة كل ٣ أسئلة، بالتنقل بين فردي-أو-زوجي وأكبر-أو-أصغر',
      'تحقق من القاعدة السارية قبل الإجابة',
      'المستوى العادي: اجتز بـ ١٢ إجابة صحيحة على الأقل من ١٥ ومتوسط زمن رد أقل من ١٦٠٠ms؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Le cifre sfrecciano una dopo l’altra e devi seguirle per tutta la durata',
      'Alla fine tocca solo le ULTIME N, in ordine',
      'Si supera passando dalle ampiezze 3 → 4 → 5'
    ],
    pt: [
      'Os números passam um a um; acompanhe o tempo inteiro',
      'No fim, basta tocar «os últimos N» em ordem',
      'Conclua passando os três níveis de amplitude 3 → 4 → 5'
    ],
    ru: [
      'Цифры мелькают одна за другой — следи за ними всё время',
      'В конце нажми по порядку только «последние N»',
      'Чтобы пройти, пройди все три длины 3 → 4 → 5'
    ],
    ja: [
      '数字が次々と流れてくるので、最初から最後まで追い続けます',
      '最後に「最後の N 個」だけを順番どおりにタップします',
      'スパン 3 → 4 → 5 を続けて通せば達成です'
    ],
    ko: [
      '숫자가 하나씩 스쳐 지나가며, 끝까지 계속 따라가야 합니다',
      '마지막에는 \'마지막 N개\'만 순서대로 누르면 됩니다',
      '폭 3 → 4 → 5의 세 레벨을 연속으로 통과하면 클리어입니다'
    ],
    ar: [
      'تتوالى الأرقام لامعة واحدة بعد أخرى ويجب أن تتابعها حتى النهاية',
      'في النهاية، اضغط فقط «آخر N» منها بالترتيب',
      'اجتز بالمرور بالأطوال ٣ → ٤ → ٥'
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
    ],
    it: [
      'In alto c’è una legenda: ogni simbolo corrisponde a una cifra',
      'Usa la legenda per convertire i simboli in cifre, una domanda dopo l’altra',
      '25 risposte giuste prima che scada il tempo per superarlo (il limite di tempo cambia con la difficoltà)'
    ],
    pt: [
      'Na parte de cima da tela há uma legenda: cada símbolo corresponde a um número',
      'Seguindo a legenda, troque símbolos por números, questão após questão',
      'Conclua acertando 25 questões dentro do tempo (o tempo varia com a dificuldade)'
    ],
    ru: [
      'Вверху экрана таблица-ключ: каждому символу соответствует цифра',
      'По этому ключу переводи символы в цифры, вопрос за вопросом',
      'Чтобы пройти, ответь верно на 25 до истечения времени (лимит зависит от сложности)'
    ],
    ja: [
      '画面上部に早見表があり、記号ごとに数字が対応しています',
      '早見表に従って記号を数字に置き換え、1 問ずつ進めます',
      '制限時間内に 25 問正解すればクリアです（制限時間はレベルによって変わります）'
    ],
    ko: [
      '화면 위에 범례가 있습니다: 각 기호에 숫자가 대응됩니다',
      '범례에 따라 기호를 숫자로 바꾸며, 한 문제씩 이어 갑니다',
      '제한 시간 안에 25문제를 맞히면 클리어입니다(제한 시간은 난이도에 따라 달라집니다)'
    ],
    ar: [
      'يوجد في أعلى الشاشة مفتاح يقرن كل رمز برقم',
      'استخدمه لتحويل الرموز إلى أرقام، واحدًا بعد الآخر',
      'أجب إجابة صحيحة عن ٢٥ سؤالًا قبل انتهاء الوقت (الحد الزمني يتغير مع الصعوبة)'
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
    ],
    it: [
      'Le cifre da 1 a 9 sono sparse su nove quadrati',
      'Toccale in ordine da 1 a 9; a ogni manche la disposizione viene rimescolata',
      'Si supera resistendo alle manche del proprio livello (2 / 3 / 4 a seconda della difficoltà); 3 tocchi sbagliati e hai perso'
    ],
    pt: [
      'Números de 1 a 9 estão espalhados em 9 casas',
      'Toque em ordem 1→9; a cada rodada a posição é embaralhada de novo',
      'Conclua aguentando as rodadas desta dificuldade (2 / 3 / 4); 3 toques errados e você falha'
    ],
    ru: [
      'В 9 квадратах вразброс стоят цифры от 1 до 9',
      'Нажимай их по порядку от 1 до 9; каждый раунд расположение перемешивается заново',
      'Чтобы пройти, выдержи квоту раундов этого уровня (2 / 3 / 4 раунда); 3 неверных нажатия — и ты проиграл'
    ],
    ja: [
      '9 つのマスに、1 から 9 までの数字がばらばらに並びます',
      '1→9 の順にタップしていきます。ラウンドごとに配置はまた混ざります',
      'このレベルの規定ラウンド数（2 / 3 / 4 ラウンド）を乗り切れば達成です。3 回タップを間違えると失敗になります'
    ],
    ko: [
      '9개의 칸에 1부터 9까지의 숫자가 무작위로 놓입니다',
      '1→9 순서대로 누르며, 번호 배치는 매 라운드 새로 섞입니다',
      '이 난이도의 라운드 수(2 / 3 / 4라운드)를 버티면 클리어입니다. 3번 잘못 누르면 실패합니다'
    ],
    ar: [
      'تتناثر الأرقام من ١ إلى ٩ على تسعة مربعات',
      'اضغطها بالترتيب ١ → ٩، ويُعاد خلط التوزيع في كل جولة',
      'اصمد أمام حصة هذا المستوى (٢ / ٣ / ٤ جولات حسب الصعوبة)؛ ثلاث ضغطات خاطئة وتعني الفشل'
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
    ],
    it: [
      'Alcuni oggetti compaiono in sei caselle e restano 1.5 secondi',
      'Poi vengono coperti e ti si chiede in quale casella stava un certo oggetto',
      'Almeno 5 manche giuste su 6 per superarlo'
    ],
    pt: [
      'Em seis casas acendem alguns objetos, por 1.5 segundos',
      'Depois eles se escondem e perguntam «em qual casa está tal objeto»',
      'Acerte pelo menos 5 de 6 rodadas para concluir'
    ],
    ru: [
      'В шести клетках появляются несколько предметов на 1.5 секунды',
      'Потом их убирают и спрашивают: «в какой клетке был вот этот предмет?»',
      'Чтобы пройти, нужно верно ответить минимум в 5 из 6 раундов'
    ],
    ja: [
      '6 つのマスに、いくつかの物が 1.5 秒だけ表示されます',
      'そのあと片づけられ、「ある物はどのマスだったか」を聞かれます',
      '6 ラウンド中 5 ラウンド以上正解ならクリアです'
    ],
    ko: [
      '여섯 개의 칸에 물건 몇 개가 1.5초 동안 나타납니다',
      '그 뒤 감춰지고, \'어떤 물건이 어느 칸에 있었나\'를 묻습니다',
      '6라운드 중 5라운드 이상 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر عدة أشياء في ست خلايا لمدة ١٫٥ ثانية',
      'ثم تُحجب، ويُسأل: في أي خلية كان هذا الشيء؟',
      'اجتز بـ ٥ جولات صحيحة على الأقل من ٦'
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
    ],
    it: [
      'Una macchia luminosa si muove avanti e indietro su una griglia 4×5',
      'Quando si ferma, tocca la casella su cui è finita',
      'Il numero di manche cambia con la difficoltà (8 in Normale); circa sette giuste su dieci per superarlo; più si va avanti, più si sposta'
    ],
    pt: [
      'Um foco de luz se move de um lado para o outro numa grade 4×5',
      'Quando ele para, toque a casa onde parou',
      'O número de rodadas varia com a dificuldade (Normal: 8); acerte cerca de setenta por cento para concluir; quanto mais avançam as rodadas, mais ele se desloca'
    ],
    ru: [
      'Световое пятно движется по сетке 4×5',
      'Когда оно остановится, нажми клетку, где оно оказалось',
      'Число раундов зависит от сложности (на обычном — 8); чтобы пройти, нужно около семи верных из десяти; с каждым раундом оно перемещается больше'
    ],
    ja: [
      '光の点が 4×5 のマス目の中を動き回ります',
      '止まったあと、最後にとどまったマスをタップします',
      'ラウンド数はレベルによって変わります（ノーマルは 8 ラウンド）。約 70%正解すればクリアです。ラウンドが進むほど多く動きます'
    ],
    ko: [
      '밝은 점이 4×5 격자 안을 오가며 움직입니다',
      '멈추면 마지막에 놓인 칸을 누릅니다',
      '라운드 수는 난이도에 따라 달라집니다(보통 8라운드). 약 70%를 맞히면 클리어입니다. 라운드가 늘수록 더 많이 움직입니다'
    ],
    ar: [
      'تتحرك بقعة ضوء في شبكة ٤×٥',
      'عندما تتوقف، اضغط الخلية التي انتهت عندها',
      'عدد الجولات يتغير مع الصعوبة (٨ في العادي)؛ اجتز بنحو سبع إجابات صحيحة من عشر، وكلما تقدمت الجولات انتقلت أكثر'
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
    ],
    it: [
      'I gradini si accendono uno alla volta, tracciando un percorso in salita (il numero cambia con la difficoltà, 3–7)',
      'Quando si spengono, ritoccali in quell’ordine',
      'Sia le manche sia il numero di gradini crescono con la difficoltà: superale tutte; un gradino sbagliato e hai perso'
    ],
    pt: [
      'Os degraus acendem um a um, formando uma escada em ordem crescente (de 3 a 7 degraus conforme a dificuldade)',
      'Depois que escurecem, toque de volta na mesma ordem',
      'Os níveis e o número de degraus crescem com a dificuldade; passe todos para concluir; errar um degrau é falha'
    ],
    ru: [
      'Ступени загораются одна за другой, образуя восходящий маршрут (число ступеней зависит от сложности — 3–7)',
      'Когда они погаснут, нажми их в том же порядке',
      'И раунды, и число ступеней растут со сложностью — пройди всё; одна неверная ступень — и ты проиграл'
    ],
    ja: [
      '段が 1 段ずつ点灯し、昇順のルートができます（段数はレベルによって 3〜7 です）',
      '暗くなったあと、その順番どおりにタップします',
      'ラウンド数も段数もレベルとともに増えます。すべて通せば達成です。1 段でも間違えると失敗になります'
    ],
    ko: [
      '계단이 한 칸씩 켜지며 오름차순 경로를 그립니다(칸 수는 난이도에 따라 3~7)',
      '어두워진 뒤, 그 순서대로 다시 누릅니다',
      '레벨과 칸 수 모두 난이도에 따라 늘어나며, 전부 통과하면 클리어입니다. 한 칸이라도 틀리면 실패합니다'
    ],
    ar: [
      'تضيء الدرجات واحدة واحدة، راسمة مسارًا تصاعديًا (العدد يتغير مع الصعوبة، ٣~٧)',
      'بعد أن تنطفئ، اضغط الدرجات بذلك الترتيب',
      'يزداد عدد الجولات وعدد الدرجات مع الصعوبة — اجتزها كلها؛ درجة واحدة خاطئة وتعني الفشل'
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
    ],
    it: [
      'Un gruppo di punti resta visibile solo 420 ms',
      'Troppo veloce per contarli uno a uno: devi «vedere a colpo d’occhio» quanti sono',
      'In Normale: almeno 8 risposte giuste su 10 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Um bolo de pontos brilha por só 420 milissegundos',
      'Não dá tempo de contar um a um — só «ver de relance» quantos são',
      'No Normal: acerte pelo menos 8 de 10 questões para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Группа точек показывается всего 420 миллисекунд',
      'Пересчитать по одной не успеешь — придётся «схватить глазом», сколько их',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 8 из 10; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      'まとまった点が 420 ミリ秒だけ表示されます',
      '1 つずつ数える間はないので、「一目で」いくつあるかを見きわめます',
      'ノーマル：10 問中 8 問以上正解ならクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '원점 묶음이 420밀리초 동안만 보입니다',
      '하나씩 셀 시간이 없으니, \'한눈에\' 몇 개인지 봐야 합니다',
      '보통: 10문제 중 8문제 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تظهر مجموعة من النقاط لمدة ٤٢٠ms فقط',
      'أسرع من أن تُعدَّ واحدة واحدة — عليك أن ترى عددها بنظرة',
      'المستوى العادي: اجتز بـ ٨ إجابات صحيحة على الأقل من ١٠؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Compare sempre lo stesso numero: è l’indicazione sullo schermo a decidere come rispondere',
      'L’indicazione alterna tra «maggiore o minore» e «pari o dispari»',
      'In Normale: almeno 9 manche giuste su 12 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'O mesmo número: a dica na tela decide como responder',
      'A dica alterna entre «comparar tamanho» e «par ou ímpar»',
      'No Normal: acerte pelo menos 9 de 12 rodadas para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Одна и та же цифра, но как отвечать — решает подсказка на экране',
      'Подсказка переключается между «больше-меньше» и «чёт-нечет»',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум в 9 из 12 раундов; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '同じ数字が出るので、画面のヒントに従って答え方を決めます',
      'ヒントは「大きいか小さいか」と「奇数か偶数か」の間で切り替わります',
      'ノーマル：12 ラウンド中 9 ラウンド以上正解ならクリアです。ラウンド数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '같은 숫자가 나오며, 화면의 안내에 따라 답하는 방식이 정해집니다',
      '안내는 \'크기 비교\'와 \'홀짝 판별\' 사이를 오갑니다',
      '보통: 12라운드 중 9라운드 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يظهر الرقم نفسه، والتوجيه على الشاشة يحدد طريقة الإجابة',
      'يتنقل التوجيه بين أكبر-أو-أصغر وفردي-أو-زوجي',
      'المستوى العادي: اجتز بـ ٩ جولات صحيحة على الأقل من ١٢؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'In alto c’è una tabella di corrispondenze: ogni simbolo corrisponde a una cifra',
      'Compare un simbolo: scegli la cifra a cui corrisponde',
      'Il numero di domande cambia con la difficoltà (12 in Normale); circa tre quarti di risposte giuste per superarlo'
    ],
    pt: [
      'Na parte de cima há uma tabela: cada símbolo corresponde a um número',
      'Dado um símbolo, escolha o número correspondente',
      'O número de questões varia com a dificuldade (Normal: 12); acerte cerca de setenta e cinco por cento para concluir'
    ],
    ru: [
      'Вверху экрана таблица-ключ: каждому символу соответствует цифра',
      'Появляется символ — выбери цифру, которая ему соответствует',
      'Число вопросов зависит от сложности (на обычном — 12); чтобы пройти, нужно около трёх четвертей верных'
    ],
    ja: [
      '画面上部に対照表があり、記号ごとに数字が対応しています',
      '記号が出るので、対応する数字を選びます',
      '問題数はレベルによって変わります（ノーマルは 12 問）。約 75% 正解すればクリアです'
    ],
    ko: [
      '화면 위에 대조표가 있습니다: 각 기호에 숫자가 대응됩니다',
      '기호가 주어지면 그에 맞는 숫자를 고릅니다',
      '문제 수는 난이도에 따라 달라집니다(보통 12문제). 약 75%를 맞히면 클리어입니다'
    ],
    ar: [
      'يوجد في أعلى الشاشة مفتاح يقرن كل رمز برقم',
      'يظهر رمز — اختر الرقم الذي يقابله',
      'عدد الأسئلة يتغير مع الصعوبة (١٢ في العادي)؛ اجتز بنحو ثلاثة أرباع الإجابات صحيحة'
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
    ],
    it: [
      'Algebra in cui i simboli sostituiscono i numeri',
      'Dalle due tracce fornite ricava quanto vale il primo simbolo (addizione o sottrazione)',
      'Il numero di domande e la soglia per superarlo cambiano con la difficoltà (circa il 70%)'
    ],
    pt: [
      'Contas algébricas com símbolos no lugar dos números',
      'Com as duas pistas dadas, descubra quanto vale o primeiro símbolo (contas de soma ou subtração)',
      'O número de questões e a meta variam com a dificuldade (cerca de setenta por cento de acertos para concluir)'
    ],
    ru: [
      'Алгебра, где вместо чисел стоят символы',
      'По двум данным подсказкам вычисли, чему равен первый символ (сложение или вычитание)',
      'Число вопросов и порог прохождения зависят от сложности (около 70%)'
    ],
    ja: [
      '数字の代わりに記号を使う代数の問題です',
      '与えられた 2 つの手がかりから、1 つ目の記号がいくつになるかを導きます（足し算か引き算の問題です）',
      '問題数とクリア条件はレベルによって変わり、約 70%正解すれば達成です'
    ],
    ko: [
      '숫자 대신 기호를 쓰는 대수 문제입니다',
      '주어진 두 단서로 첫 번째 기호의 값을 구합니다(덧셈 또는 뺄셈 유형)',
      '문제 수와 클리어 기준은 난이도에 따라 달라집니다(약 70%를 맞히면 클리어입니다)'
    ],
    ar: [
      'مسائل جبرية تحل فيها الرموز محل الأرقام',
      'يُعطى دليلان — استنتج قيمة الرمز الأول (من نوع الجمع أو الطرح)',
      'عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة (نحو ٧٠ في المئة)'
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
    ],
    it: [
      'Compare una fila di frecce: guarda solo il verso di quella al centro',
      'Le frecce ai lati sono solo disturbo, da qualunque parte puntino',
      'In Normale: almeno 13 manche giuste su 16 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Aparece uma fileira de setas; olhe só a direção da do meio',
      'As setas dos lados são sempre distratores, não importa para onde apontem',
      'No Normal: acerte pelo menos 13 de 16 rodadas para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Появляется ряд стрелок — смотри только на направление средней',
      'Боковые стрелки — всегда отвлекающий шум, куда бы они ни смотрели',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум в 13 из 16 раундов; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '矢印が一列に並びます。真ん中の 1 つの向きだけを見ます',
      '両側の矢印はすべて妨害です。どちらを向いていても気にしません',
      'ノーマル：16 ラウンド中 13 ラウンド以上正解ならクリアです。ラウンド数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '화살표 한 줄이 나타나며, 정중앙의 방향만 봅니다',
      '양옆 화살표는 모두 방해 요소이니, 어느 쪽을 향하든 상관하지 않습니다',
      '보통: 16라운드 중 13라운드 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يظهر صف من الأسهم — احكم فقط على اتجاه السهم الأوسط',
      'الأسهم الجانبية مجرد تشتيت، أيًا كان اتجاهها',
      'المستوى العادي: اجتز بـ ١٣ جولة صحيحة على الأقل من ١٦؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Un unico stimolo: l’indicazione ti fa passare tra «giudica la forma» e «giudica il colore»',
      'Il gioco confronta i tempi di reazione tra quando la regola si ripete e quando è appena cambiata',
      'In Normale: almeno 12 manche giuste su 16 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'O mesmo estímulo: a dica alterna entre «julgar a forma» e «julgar a cor»',
      'O sistema compara o tempo de reação entre «repetir a mesma regra» e «acabou de trocar»',
      'No Normal: acerte pelo menos 12 de 16 rodadas para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Один и тот же стимул, но по подсказке ты переключаешься между оценкой формы и оценкой цвета',
      'Игра сравнивает твоё время реакции, когда правило повторяется и когда оно только что сменилось',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум в 12 из 16 раундов; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '同じ刺激が出て、ヒントに従って「形を判断」と「色を判断」を切り替えます',
      'ゲームは「同じルールが続いたとき」と「ルールが切り替わった直後」の反応時間を比べます',
      'ノーマル：16 ラウンド中 12 ラウンド以上正解ならクリアです。ラウンド数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '같은 자극에 대해, 안내에 따라 \'모양 판별\'과 \'색 판별\'을 전환합니다',
      '시스템은 \'같은 규칙을 반복한 경우\'와 \'방금 전환한 경우\'의 반응 시간을 비교합니다',
      '보통: 16라운드 중 12라운드 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'محفز واحد، والتوجيه يجعلك تتنقل بين الحكم على الشكل والحكم على اللون',
      'تقارن اللعبة زمن ردك عند تكرار القاعدة نفسها مقابل تغيرها للتو',
      'المستوى العادي: اجتز بـ ١٢ جولة صحيحة على الأقل من ١٦؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Tocca le caselle alternando numeri e lettere: 1 → A → 2 → B e così via',
      'Continua fino a 13 e L',
      'Collega tutti e 25 con non più di 4 errori per superarlo; al 5° errore finisce subito'
    ],
    pt: [
      'Toque as casas alternando números e letras: «1 → A → 2 → B → …»',
      'Siga até 13 e L',
      'Conclua ligando as 25 casas com no máximo 4 erros; o 5º erro elimina na hora'
    ],
    ru: [
      'Нажимай клетки, чередуя цифры и буквы: 1 → A → 2 → B и так далее',
      'И так до 13 и L',
      'Чтобы пройти, соедини все 25 с не более чем 4 ошибками; 5-я ошибка сразу завершает игру'
    ],
    ja: [
      '「1 → A → 2 → B → …」のように、数字と文字を交互に順番どおりマスをタップします',
      '13 と L までつなげていきます',
      '25 個すべてつなぎ、間違いが 4 回以下ならクリアです。5 回目の間違いで即失敗になります'
    ],
    ko: [
      '\'1 → A → 2 → B → …\'처럼 숫자와 글자를 번갈아 순서로 칸을 누릅니다',
      '13과 L까지 계속 이어 갑니다',
      '25개를 모두 잇고 실수가 4회 이하이면 클리어입니다. 5번째 실수에서 즉시 실패합니다'
    ],
    ar: [
      'اضغط الخلايا بالتبادل بين الأرقام والحروف: ١ → A → ٢ → B → …',
      'واصل حتى ١٣ و L',
      'صِل الـ ٢٥ كلها بأخطاء لا تتجاوز ٤ لتجتاز؛ الخطأ الـ ٥ ينهيها فورًا'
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
    ],
    it: [
      'Rispondi solo a questo: qual è la lettera al centro?',
      'Le lettere ai lati si stringono sempre più vicine e diventa sempre più difficile leggerle',
      'In Normale: almeno 6 risposte giuste su 8 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Responda só qual é a letra bem no meio',
      'As letras distratoras dos lados se juntam cada vez mais, e fica mais difícil de ler',
      'No Normal: acerte pelo menos 6 de 8 questões para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Отвечай только, какая буква стоит ровно посередине',
      'Боковые буквы-помехи подбираются всё ближе, и разобрать их всё труднее',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 6 из 8; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '真ん中の文字が何かだけを答えます',
      '両側の妨害文字がどんどん近づいてきて、近いほど読みにくくなります',
      'ノーマル：8 問中 6 問以上正解ならクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '정중앙의 글자가 무엇인지만 답합니다',
      '양옆 방해 글자가 점점 더 가깝게 붙어, 붙을수록 읽기 어려워집니다',
      '보통: 8문제 중 6문제 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'أجب فقط عمّا هو الحرف الأوسط',
      'تتقارب الحروف الجانبية أكثر فأكثر، فيصعب قراءتها',
      'المستوى العادي: اجتز بـ ٦ إجابات صحيحة على الأقل من ٨؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'In una schermata piena di distrattori uno è diverso dagli altri',
      'Individualo e toccalo',
      'In Normale: almeno 6 manche riuscite su 8 per superarlo; ogni manche dà 8 secondi e un tocco sbagliato ne fa perdere 1.2; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Numa tela cheia de distratores há um que é diferente dos outros',
      'Ache-o de relance e toque nele',
      'No Normal: ache pelo menos 6 em 8 rodadas para concluir; 8 segundos por rodada, erro custa 1.2 segundos; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Среди целого экрана помех одна отличается от остальных',
      'Найди её глазом и нажми',
      'Обычный уровень: чтобы пройти, найди минимум 6 в 8 раундах; на раунд даётся 8 секунд, неверное нажатие отнимает 1.2 секунды; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '画面いっぱいの妨害要素の中で、1 つだけほかと違うものがあります',
      'ひと目で見つけてタップします',
      'ノーマル：8 ゲーム中 6 ゲーム以上見つければクリアです。1 ゲームは 8 秒で、間違ってタップすると 1.2 秒のペナルティです。ゲーム数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '화면을 가득 채운 방해물 사이에, 다른 것과 하나만 다른 것이 있습니다',
      '한눈에 찾아내 눌러 제거합니다',
      '보통: 8판 중 6개 이상 찾으면 클리어입니다. 판당 8초이며 잘못 누르면 1.2초를 깎입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'بين شاشة مليئة بالمشتتات، واحد يختلف عن الباقي',
      'التقطه واضغطه',
      'المستوى العادي: اجتز بالعثور على ٦ على الأقل من ٨ جولات؛ لكل جولة ٨ ثوانٍ، والضغطة الخاطئة تكلف ١٫٢ ثانية؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'L’obiettivo deve corrispondere per «forma + colore», entrambi i tratti insieme',
      'Ogni distrattore ne rispetta solo uno dei due — così, guardandone uno solo, sbagli',
      'In Normale: almeno 5 manche riuscite su 6 per superarlo; ogni manche dà 9 secondi e un tocco sbagliato ne fa perdere 1.5; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'O objetivo precisa combinar «forma + cor» ao mesmo tempo',
      'Cada distrator tem só uma das duas — então olhar só uma característica leva ao erro',
      'No Normal: acerte pelo menos 5 de 6 rodadas para concluir; 9 segundos por rodada, erro custa 1.5 segundos; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Цель должна совпасть сразу по «форме + цвету»',
      'Каждая помеха подходит лишь по одному признаку — поэтому, глядя только на один, ошибёшься',
      'Обычный уровень: чтобы пройти, верно найди в 5 из 6 раундов; на раунд даётся 9 секунд, неверное нажатие отнимает 1.5 секунды; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '目標は「形 + 色」の 2 つの特徴を同時に満たしている必要があります',
      '妨害要素はどちらか片方しか当てはまらないので、片方だけで探すと間違えます',
      'ノーマル：6 ゲーム中 5 ゲーム以上当てればクリアです。1 ゲームは 9 秒で、間違ってタップすると 1.5 秒のペナルティです。ゲーム数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '목표는 \'모양 + 색\' 두 특징이 동시에 맞아야 합니다',
      '방해물은 각각 둘 중 하나만 맞으므로, 하나만 보면 틀립니다',
      '보통: 6판 중 5판 이상 맞히면 클리어입니다. 판당 9초이며 잘못 누르면 1.5초를 깎입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يجب أن يطابق الهدف الشكل واللون معًا',
      'كل مشتت يطابق واحدًا من الاثنين فقط — فمراقبة سمة واحدة تضللك',
      'المستوى العادي: اجتز بـ ٥ جولات صحيحة على الأقل من ٦؛ لكل جولة ٩ ثوانٍ، والضغطة الخاطئة تكلف ١٫٥ ثانية؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Ordina le carte in pile seguendo una regola nascosta',
      'La regola è una tra «colore / forma / quantità», e le tre pile di riferimento mostrano proprio uno di questi tre tratti',
      'Dopo 4 risposte giuste di fila la regola cambia di nascosto — devi adeguarti'
    ],
    pt: [
      'Separe as cartas em pilhas segundo uma regra escondida',
      'A regra é uma entre «cor / forma / quantidade», e as três pilhas de referência correspondem exatamente a três cartas',
      'Depois de 4 acertos seguidos a regra muda sem aviso — acompanhe a troca'
    ],
    ru: [
      'Раскладывай карты по кучкам по скрытому правилу',
      'Правило — одно из трёх: цвет, форма или количество; три образцовые кучки как раз представляют эти три признака',
      'После 4 верных ответов подряд правило незаметно меняется — подстраивайся'
    ],
    ja: [
      '隠されたルールでカードを山に分けます',
      'ルールは「色 / 形 / 数」のどれか 1 つで、見本の山はその 3 つの特徴をそれぞれ示しています',
      '4 回続けて正解すると、ルールがひそかに変わります。それに合わせて変えてください'
    ],
    ko: [
      '숨겨진 규칙에 따라 카드를 더미로 분류합니다',
      '규칙은 \'색 / 모양 / 수\' 중 하나에 숨어 있고, 기준 더미 세 개가 세 특징에 하나씩 대응합니다',
      '4번 연속 맞히면 규칙이 조용히 바뀌니, 그에 맞춰 바꿔야 합니다'
    ],
    ar: [
      'رتّب البطاقات في أكوام بحسب قاعدة خفية',
      'القاعدة هي واحدة من اللون أو الشكل أو العدد، وكل كومة مرجعية تُظهر واحدة منها',
      'بعد ٤ إجابات صحيحة متتالية تتغير القاعدة بهدوء — فعليك أن تتبعها'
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
    ],
    it: [
      'Memorizza prima 6 coppie di parole',
      'Poi compare una parola: scegli a memoria il suo compagno',
      'In Normale: almeno 5 risposte giuste su 6 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Primeiro memorize 6 pares de palavras',
      'Depois é dada uma palavra e você escolhe o par dela de memória',
      'No Normal: acerte pelo menos 5 de 6 questões para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Сначала запомни 6 пар слов',
      'Затем появляется слово — по памяти выбери его пару',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 5 из 6; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      'まず 6 組の単語ペアを覚えます',
      'そのあと単語が 1 つ出るので、記憶を頼りに相方を選びます',
      'ノーマル：6 問中 5 問以上正解ならクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '먼저 6쌍의 단어를 기억합니다',
      '그 뒤 한 단어가 주어지면, 기억으로 그 짝을 고릅니다',
      '보통: 6문제 중 5문제 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'احفظ أولًا ٦ أزواج من الكلمات',
      'ثم تظهر كلمة، وتختار قرينها من الذاكرة',
      'المستوى العادي: اجتز بـ ٥ إجابات صحيحة على الأقل من ٦؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Sullo schermo compaiono una radice e la sua spiegazione in cinese',
      'Aggiungi alla radice l’affisso giusto (prefisso o suffisso) per formare la parola che corrisponde al significato',
      'In Normale: almeno 6 risposte giuste su 8 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'A tela mostra uma raiz e o significado em chinês',
      'Junte à raiz o afixo certo (prefixo ou sufixo) para formar a palavra que bate com o significado',
      'No Normal: acerte pelo menos 6 de 8 questões para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'На экране появляется корень слова и его китайское значение',
      'Приставь к корню правильную морфему (приставку или суффикс), чтобы получилось слово под это значение',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 6 из 8; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '語根と、その中国語の意味が表示されます',
      '語根に正しい接辞（接頭辞か接尾辞）を付けて、意味に合う単語を作ります',
      'ノーマル：8 問中 6 問以上正解ならクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '화면에 어근 하나와 중국어 뜻풀이가 나옵니다',
      '어근에 맞는 접사(접두사 또는 접미사)를 붙여, 뜻풀이에 맞는 단어를 만듭니다',
      '보통: 8문제 중 6문제 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يظهر جذر كلمة ومعناه بالصينية',
      'أضف إلى الجذر السابقة أو اللاحقة الصحيحة لتبني الكلمة المطابقة للمعنى',
      'المستوى العادي: اجتز بـ ٦ إجابات صحيحة على الأقل من ٨؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Sullo schermo compare una definizione in cinese',
      'Tocca le lettere in ordine e componi la parola corrispondente',
      '6 domande: almeno 4 giuste per superarlo; ognuna ha un conto alla rovescia e un tocco sbagliato costa 3 secondi'
    ],
    pt: [
      'A tela mostra um significado em chinês',
      'Toque as letras em ordem para montar a palavra correspondente',
      'Acerte pelo menos 4 de 6 para concluir; cada questão tem contagem regressiva, e erro custa 3 segundos'
    ],
    ru: [
      'На экране появляется китайское значение',
      'Нажимай буквы по порядку и собери нужное слово',
      'Чтобы пройти, нужно верно ответить минимум на 4 из 6; на каждый вопрос есть таймер, неверное нажатие отнимает 3 секунды'
    ],
    ja: [
      '中国語の意味が表示されます',
      '文字を順番にタップして、対応する単語を綴ります',
      '6 問中 4 問以上正解ならクリアです。各問には制限時間があり、間違ってタップすると 3 秒のペナルティです'
    ],
    ko: [
      '화면에 중국어 뜻풀이가 나옵니다',
      '글자를 순서대로 눌러 해당 단어를 만듭니다',
      '6문제 중 4문제 이상 맞히면 클리어입니다. 문제마다 제한 시간이 있고, 잘못 누르면 3초를 깎입니다'
    ],
    ar: [
      'يظهر تعريف بالصينية',
      'اضغط الحروف بالترتيب لتهجئة الكلمة المطابقة',
      'اجتز بـ ٤ إجابات صحيحة على الأقل من ٦؛ لكل سؤال مؤقت، والضغطة الخاطئة تكلف ٣ ثوانٍ'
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
    ],
    it: [
      'Elenca parole della stessa categoria prima che scada il tempo',
      'Scrivile e premi invio — i doppioni e le parole fuori elenco non danno punti',
      'Elenca almeno 8 parole valide in 4 categorie per superarlo'
    ],
    pt: [
      'Liste palavras da mesma categoria dentro do tempo',
      'Digite e pressione Enter para enviar — repetidas e palavras fora do dicionário não contam',
      'Conclua listando pelo menos 8 palavras válidas nas 4 categorias'
    ],
    ru: [
      'На время перечисли слова из одной категории',
      'Набери слово и нажми Enter — повторы и слова не из списка не засчитываются',
      'Чтобы пройти, за 4 категории набери минимум 8 зачётных слов'
    ],
    ja: [
      '制限時間内に、同じカテゴリーの単語を挙げていきます',
      '入力して Enter で提出します。重複した語や語彙リストにない語は得点になりません',
      '4 つのカテゴリーで計 8 語以上、有効な単語を挙げればクリアです'
    ],
    ko: [
      '제한 시간 안에 같은 범주의 단어를 나열합니다',
      '입력하고 엔터로 제출하며, 중복과 목록 밖 단어는 점수로 인정되지 않습니다',
      '4개 범주에서 유효한 단어를 합계 8개 이상 나열하면 클리어입니다'
    ],
    ar: [
      'اذكر كلمات من فئة معينة قبل انتهاء الوقت',
      'اكتب كل كلمة ثم اضغط Enter — المكرر وما ليس في القائمة لا يُحتسب',
      'اجتز بذكر ٨ كلمات صحيحة على الأقل عبر ٤ فئات'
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
    ],
    it: [
      'Doppio compito: giudica la categoria della parola (a voce) e scrivi quando il cursore centra ✦',
      'Giudizio giusto +2, sbagliato −2; scrittura a segno +1, fuori tempo −1',
      'Si supera raggiungendo la soglia di punteggio di questo livello (8 / 12 / 16 a seconda della difficoltà) con almeno 3 scritture riuscite'
    ],
    pt: [
      'Tarefa dupla: julgue a categoria da palavra (falando) e, quando o cursor acertar o ✦, escreva (anotando)',
      'Acerto falado +2, erro falado −2; acerto escrito +1, erro escrito −1',
      'Conclua atingindo a pontuação mínima desta dificuldade (8 / 12 / 16 conforme a dificuldade) e escrevendo pelo menos 3 vezes'
    ],
    ru: [
      'Двойная задача: одновременно определяй категорию слова (проговаривай) и пиши в тот момент, когда курсор попадёт на ✦',
      'Верно сказал +2, ошибся −2; точно написал +1, промахнулся −1',
      'Чтобы пройти, набери порог этого уровня (в зависимости от сложности 8 / 12 / 16) и сделай минимум 3 удачных записи'
    ],
    ja: [
      '二重課題です：単語のカテゴリーを判断し（言う）、カーソルが ✦ に重なったら書きます（書きとる）',
      '判断が当たり +2、外れ −2 です。書きが合えば +1、ずれたら −1 です',
      'このレベルの基準点（レベルによって 8 / 12 / 16）に達し、かつ 3 回以上うまく書ければクリアです'
    ],
    ko: [
      '이중 과제입니다: 한쪽은 단어의 범주를 판단해 말하고, 다른 쪽은 커서가 ✦에 걸릴 때 씁니다',
      '말해서 맞으면 +2, 틀리면 −2; 제때 써서 맞으면 +1, 어긋나면 −1',
      '이 난이도의 기준점(난이도에 따라 8 / 12 / 16)에 도달하고 쓰기를 3회 이상 성공하면 클리어입니다'
    ],
    ar: [
      'مهمتان معًا: الحكم على فئة كل كلمة (قولًا)، والكتابة حين يعبر المؤشر على ✦ (كتابة)',
      'حكم صحيح +٢، خاطئ −٢؛ كتابة في محلها +١، خارج التوقيت −١',
      'اجتز ببلوغ نقاط هذا المستوى (٨ / ١٢ / ١٦ حسب الصعوبة) مع ٣ كتابات ناجحة على الأقل'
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
    ],
    it: [
      'I numeri compaiono sparsi in punti diversi: inizia toccando 1',
      'Appena tocchi 1 tutti i numeri si nascondono, ma devi comunque completarli in ordine crescente',
      'Si supera completando le manche del proprio livello (5 / 7 / 9 a seconda della difficoltà, partendo da 4 numeri); un tocco sbagliato costa una vita e, finite le vite, hai perso'
    ],
    pt: [
      'Os números aparecem em posições diferentes; você começa tocando o 1',
      'Ao tocar o 1, todos os números somem — mesmo assim, toque todos em ordem crescente',
      'Conclua passando os níveis desta dificuldade (5 / 7 / 9, começando com 4 números); erro custa uma vida, e sem vidas você falha'
    ],
    ru: [
      'Цифры появляются в разных местах — начни с нажатия на 1',
      'Как только нажмёшь 1, все цифры скрываются, но ты всё равно должен пройти их по возрастанию',
      'Чтобы победить, пройди квоту раундов этого уровня (5 / 7 / 9 раундов, начиная с 4 цифр); неверное нажатие отнимает жизнь, а когда жизни кончатся — ты проиграл'
    ],
    ja: [
      '数字がいろいろな位置に現れます。まず 1 をタップします',
      '1 をタップした瞬間にすべての数字が隠れますが、それでも昇順で最後までタップします',
      'このレベルの規定ラウンド数（レベルによって 5 / 7 / 9 ラウンド、数字は 4 個から増えます）を続けてクリアすれば達成です。間違ってタップするとライフが 1 つ減り、全部なくなると失敗になります'
    ],
    ko: [
      '숫자가 서로 다른 위치에 나타나며, 먼저 1을 누릅니다',
      '1을 누르면 모든 숫자가 숨겨지지만, 그래도 오름차순으로 끝까지 눌러야 합니다',
      '이 난이도의 레벨 수(5 / 7 / 9레벨, 숫자는 4개부터 시작)를 연속으로 통과하면 클리어입니다. 잘못 누르면 목숨 하나를 잃고, 목숨을 다 잃으면 실패합니다'
    ],
    ar: [
      'تظهر الأرقام في مواضع مختلفة — ابدأ بالضغط على ١',
      'بمجرد ضغطك على ١ تختفي كل الأرقام، ومع ذلك يجب أن تكملها تصاعديًا',
      'اجتز حصة هذا المستوى (٥ / ٧ / ٩ جولات حسب الصعوبة، بدءًا من ٤ أرقام) لتفوز؛ الضغطة الخاطئة تكلف حياة، ونفادها يعني الفشل'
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
    ],
    it: [
      'Compare una coppia di parole',
      'Decidi se sono imparentate (se derivano dalla stessa radice antica)',
      'In Normale: almeno 8 risposte giuste su 12 per superarlo, e dopo ogni risposta arriva una breve nota etimologica; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'A tela mostra um par de palavras',
      'Julgue se são cognatas (se vêm da mesma raiz antiga)',
      'No Normal: acerte pelo menos 8 de 12 questões para concluir; depois de cada resposta aparece uma nota sobre a etimologia; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'На экране появляется пара слов',
      'Реши, однокоренные ли они (происходят ли от одного древнего корня)',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 8 из 12; после каждого ответа даётся короткая этимологическая заметка; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '単語のペアが表示されます',
      '2 つが同源かどうか（同じ古い語根から来ているか）を判断します',
      'ノーマル：12 問中 8 問以上正解ならクリアです。各問のあとに語源の小さな解説が出ます。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '화면에 단어 한 쌍이 나옵니다',
      '두 단어가 같은 어원인지(같은 옛 어근에서 나왔는지) 판단합니다',
      '보통: 12문제 중 8문제 이상 맞히면 클리어입니다. 문제마다 어원 해설이 한 줄 나옵니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يظهر زوج من الكلمات',
      'حدّد هل هما من أصل واحد — أي من الجذر القديم نفسه',
      'المستوى العادي: اجتز بـ ٨ إجابات صحيحة على الأقل من ١٢، وتأتي مع كل إجابة ملاحظة اشتقاقية قصيرة؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Tutte le vocali della parola sono sostituite da un underscore',
      'Con lo scheletro consonantico e l’indizio in cinese ricostruisci la parola intera',
      'Ripristina tutte e 6 le parole per superarlo; una risposta sbagliata o un salto costa una vita e, finite le vite, hai perso'
    ],
    pt: [
      'Todas as vogais da palavra viraram sublinhados',
      'Com o esqueleto de consoantes que sobra e a dica em chinês, reconstrua a palavra inteira',
      'Conclua reconstruindo as 6 palavras; erro ou pular custa uma vida, e sem vidas você falha'
    ],
    ru: [
      'Все гласные в слове заменены прочерками',
      'По оставшемуся скелету из согласных и китайской подсказке восстанови слово целиком',
      'Чтобы пройти, восстанови все 6 слов; неверный ответ или пропуск отнимает жизнь, а когда жизни кончатся — ты проиграл'
    ],
    ja: [
      '単語の母音がすべて下線に置き換わっています',
      '残った子音の骨組みと中国語のヒントを頼りに、単語全体を復元します',
      '6 語すべて復元すれば達成です。間違えるかスキップするとライフが 1 つ減り、全部なくなると失敗になります'
    ],
    ko: [
      '단어의 모음을 모두 밑줄로 가렸습니다',
      '남은 자음 골격과 중국어 힌트로 단어 전체를 되살립니다',
      '6개 단어를 모두 되살리면 클리어입니다. 틀리거나 건너뛰면 목숨 하나를 잃고, 목숨을 다 잃으면 실패합니다'
    ],
    ar: [
      'تُستبدل كل حركة في الكلمة بشرطة سفلية',
      'استخدم هيكل السواكن والتلميح الصيني لتعيد بناء الكلمة كاملة',
      'أعِد بناء الكلمات الـ ٦ كلها لتجتاز؛ الإجابة الخاطئة أو التخطي تكلف حياة، ونفادها يعني الفشل'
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
    ],
    it: [
      'Leggi una frase di esempio in inglese',
      'Deduci dal contesto il significato della parola sconosciuta: quattro opzioni',
      'In Normale: almeno 8 risposte giuste su 10 per superarlo; con 3 errori hai perso; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Leia uma frase de exemplo em inglês',
      'Deduza pelo contexto o sentido da palavra desconhecida, entre quatro opções',
      'No Normal: acerte pelo menos 8 de 10 questões para concluir; 3 erros e você falha; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Прочитай пример английского предложения',
      'По контексту догадайся о значении незнакомого слова — один из четырёх вариантов',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 8 из 10; 3 ошибки — и ты проиграл; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '英語の例文を 1 文読みます',
      '文脈から知らない単語の意味を推測します。4 択です',
      'ノーマル：10 問中 8 問以上正解ならクリアです。3 回間違えると失敗になります。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '영어 예문 하나를 읽습니다',
      '문맥으로 낯선 단어의 뜻을 추론해 4개 중 하나를 고릅니다',
      '보통: 10문제 중 8문제 이상 맞히면 클리어입니다. 3번 틀리면 실패합니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'اقرأ جملة إنجليزية كمثال',
      'استنتج معنى الكلمة الغريبة من السياق — أربعة خيارات',
      'المستوى العادي: اجتز بـ ٨ إجابات صحيحة على الأقل من ١٠؛ ٣ إجابات خاطئة وتعني الفشل؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Leggi un indovinello in inglese e indovina la parola che descrive',
      'Se ti blocchi puoi sbirciare l’anagramma come aiuto',
      'In Normale: almeno 5 indovinelli risolti su 6 per superarlo; 3 errori o ripetute rinunce e hai perso; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Leia uma charada em inglês e adivinhe uma palavra',
      'Se travar, pode ver as letras embaralhadas (anagrama) como dica',
      'No Normal: acerte pelo menos 5 de 6 charadas para concluir; 3 erros ou desistir repetidamente e você falha; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Прочитай английскую загадку и отгадай слово',
      'Застрял — открой подсказку в виде анаграммы',
      'Обычный уровень: чтобы пройти, отгадай минимум 5 из 6 загадок; 3 ошибки или постоянные пропуски — и ты проиграл; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '英語のなぞなぞを読んで、単語を 1 つ当てます',
      '行き詰まったらアナグラム（文字の並べ替え）をヒントとして見られます',
      'ノーマル：6 問中 5 問以上当てればクリアです。3 回間違えるか、何度もあきらめると失敗になります。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '영어 수수께끼 하나를 읽고 단어 하나를 맞힙니다',
      '막히면 글자를 섞은 것(애너그램)을 힌트로 볼 수 있습니다',
      '보통: 6문제 중 5문제 이상 맞히면 클리어입니다. 3번 틀리거나 계속 포기하면 실패합니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'اقرأ أحجية إنجليزية وخمّن الكلمة التي تصفها',
      'علِقت؟ اكشف الحروف المبعثرة (anagram) كتلميح',
      'المستوى العادي: حُلّ ٥ أحاجٍ على الأقل من ٦ لتجتاز؛ ٣ إجابات خاطئة أو تكرار الاستسلام يعني الفشل؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Un mini cruciverba 5×5: scegli le parole dall’elenco in base alle definizioni',
      'Riempi le righe una alla volta',
      'Il segreto: le prime cinque parole valgono sia in orizzontale sia in verticale (un quadrato di parole)'
    ],
    pt: [
      'Palavras cruzadas mini 5×5: escolha palavras do banco pelas pistas',
      'Preencha linha por linha até completar',
      'O segredo: as cinco primeiras palavras formam palavras tanto na horizontal quanto na vertical (um quadrado de palavras)'
    ],
    ru: [
      'Мини-кроссворд 5×5 — подбирай слова из банка под подсказки',
      'Заполняй строки одну за другой',
      'Секрет: первые пять слов читаются и по горизонтали, и по вертикали (словесный квадрат)'
    ],
    ja: [
      '5×5 のミニクロスワードです。ヒントに合わせて語彙リストから単語を選びます',
      '1 行ずつ埋めていきます',
      '秘密はここにあります：最初の 5 語は横から読んでも縦から読んでも単語になります（単語方陣）'
    ],
    ko: [
      '5×5 미니 십자말풀이로, 단서에 맞춰 단어 목록에서 단어를 고릅니다',
      '한 줄씩 채워 넣습니다',
      '비밀은 이것입니다: 처음 다섯 단어가 가로로도 세로로도 단어가 됩니다(워드 스퀘어)'
    ],
    ar: [
      'كلمات متقاطعة مصغّرة ٥×٥ — اختر من البنك الكلمات التي تطابق الأدلة',
      'املأ كل صف واحدًا بعد الآخر',
      'السر: أول خمس كلمات تُقرأ كلمات أفقيًا وعموديًا معًا — أي مربع كلمات'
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
    ],
    it: [
      'Tutto il testo è cifrato con uno scarto di Cesare (ogni lettera si sposta di un certo numero di posizioni)',
      'Sfrutta le corrispondenze già svelate per decifrare il resto',
      'In Normale: almeno 6 manche risolte su 8 per superarlo; con 3 errori hai perso; ogni corrispondenza «cifrato→chiaro» svelata costa 30 punti; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'O texto inteiro está cifrado com deslocamento de César (cada letra anda algumas posições)',
      'Usando o mapa de texto claro já revelado, decifre o resto do texto cifrado',
      'No Normal: resolva pelo menos 6 de 8 níveis para concluir; 3 erros e você falha; cada mapa «cifra→claro» revelado custa 30 pontos; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Весь текст зашифрован сдвигом Цезаря (каждая буква сдвинута на несколько позиций)',
      'По уже раскрытым соответствиям восстанови оставшийся шифртекст',
      'Обычный уровень: чтобы пройти, реши минимум 6 из 8 раундов; 3 ошибки — и ты проиграл; каждое раскрытие пары «шифр→текст» стоит 30 очков; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '文章全体がシーザーシフトで暗号化されています（各文字をアルファベット上で何文字かずらします）',
      'すでに分かった「暗号文→平文」の対応を使って、残りを復元します',
      'ノーマル：8 ラウンド中 6 ラウンド以上解ければクリアです。3 回間違えると失敗になります。また、「暗号文→平文」の対応を 1 つ明かすごとに 30 点引かれます。ラウンド数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '글 전체가 카이사르 시프트로 암호화되어 있습니다(각 글자가 일정 칸씩 밀렸습니다)',
      '이미 밝혀낸 평문 대응을 이용해 나머지 암호문을 복원합니다',
      '보통: 8레벨 중 6레벨 이상을 풀면 클리어입니다. 3번 틀리면 실패합니다. \'암호문→평문\' 대응을 하나 밝힐 때마다 30점이 깎입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'النص مشفّر بإزاحة قيصر — كل حرف مُزاح في الأبجدية بالمقدار نفسه',
      'استخدم مطابقات النص الصريح التي كشفتها لفكّ الباقي',
      'المستوى العادي: حُلّ ٦ جولات على الأقل من ٨ لتجتاز؛ ثلاث أخطاء وتعني الفشل، وكل كشف لزوج «شفرة → صريح» يكلف ٣٠ نقطة؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Scegli la definizione giusta contro un cronometro da 60 secondi',
      'Più rispondi in fretta, più fai punteggio; appena risposto arriva la domanda successiva',
      'In Normale: almeno 8 risposte giuste per superarlo; con 3 errori o col tempo esaurito hai perso; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Escolha o significado dentro do tempo; a partida inteira tem 60 segundos',
      'Quanto mais rápido, mais pontos; ao responder, a próxima questão já entra',
      'No Normal: acerte pelo menos 8 questões para concluir; 3 erros ou tempo esgotado e você falha; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Выбирай верное определение на время — весь раунд 60 секунд',
      'Чем быстрее ответ, тем больше очков; ответил — сразу следующий вопрос',
      'Обычный уровень: чтобы пройти, ответь верно минимум на 8; 3 ошибки или кончившееся время — и ты проиграл; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '制限時間つきで意味を選びます。1 プレイ全体で 60 秒です',
      '早く答えるほどスコアが高くなり、答えるとすぐ次の問題に進みます',
      'ノーマル：8 問以上正解すればクリアです。3 回間違えるか、時間がなくなると失敗になります。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '제한 시간 안에 뜻풀이를 고르며, 한 판은 60초입니다',
      '빠를수록 점수가 높고, 답하면 바로 다음 문제로 넘어갑니다',
      '보통: 8문제 이상 맞히면 클리어입니다. 3번 틀리거나 시간이 다 되면 실패합니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'اختر التعريف الصحيح على مؤقت ٦٠ ثانية',
      'كلما أسرعت في الإجابة زادت نقاطك، ويأتي السؤال التالي فورًا',
      'المستوى العادي: اجتز بـ ٨ إجابات صحيحة على الأقل؛ ٣ أخطاء أو نفاد الوقت يعني الفشل؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Compare una parola inglese',
      'Indovina da quale lingua è stata presa in prestito',
      'Almeno 8 risposte giuste entro 60 secondi per superarlo; una risposta sbagliata costa 3 secondi e con 4 errori hai perso'
    ],
    pt: [
      'A tela mostra uma palavra em inglês',
      'Adivinhe de qual língua ela foi emprestada',
      'Conclua acertando pelo menos 8 questões em 60 segundos; erro custa 3 segundos, e 4 erros eliminam'
    ],
    ru: [
      'На экране появляется английское слово',
      'Догадайся, из какого языка оно когда-то пришло',
      'Чтобы пройти, ответь верно минимум на 8 за 60 секунд; неверный ответ отнимает 3 секунды, а 4 ошибки — проигрыш'
    ],
    ja: [
      '英語の単語が表示されます',
      'その単語がもともとどの言語から借りたものかを当てます',
      '60 秒以内に 8 問以上正解すればクリアです。間違えると 3 秒減り、4 回間違えると負けになります'
    ],
    ko: [
      '화면에 영어 단어 하나가 나옵니다',
      '그 단어가 본래 어느 언어에서 빌려온 것인지 맞힙니다',
      '60초 안에 8문제 이상 맞히면 클리어입니다. 틀리면 3초를 깎고, 4번 틀리면 패배합니다'
    ],
    ar: [
      'تظهر كلمة إنجليزية',
      'خمّن من أي لغة استُعيرت',
      'اجتز بـ ٨ إجابات صحيحة على الأقل خلال ٦٠ ثانية؛ الإجابة الخاطئة تكلف ٣ ثوانٍ، و٤ أخطاء تعني الخسارة'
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
    ],
    it: [
      'Compaiono quattro parole',
      'Trova l’intruso: quello la cui radice non appartiene alla stessa famiglia',
      'Il numero di manche cambia con la difficoltà (8 in Normale); circa sei giuste su dieci per superarlo'
    ],
    pt: [
      'A tela mostra quatro palavras',
      'Escolha a intrusa, a que «não é da mesma família de raiz»',
      'O número de rodadas varia com a dificuldade (Normal: 8); acerte cerca de sessenta por cento para concluir'
    ],
    ru: [
      'На экране появляются четыре слова',
      'Выбери лишнее — то, чей корень из другого семейства',
      'Число раундов зависит от сложности (на обычном — 8); чтобы пройти, нужно около шести верных из десяти'
    ],
    ja: [
      '4 つの単語が表示されます',
      '「語根が同じ一族ではない」異色の 1 つを選びます',
      'ラウンド数はレベルによって変わります（ノーマルは 8 ラウンド）。約 60%正解すればクリアです'
    ],
    ko: [
      '화면에 네 개의 단어가 나옵니다',
      '\'어근이 같은 계열이 아닌\' 이질적인 것 하나를 골라냅니다',
      '라운드 수는 난이도에 따라 달라집니다(보통 8라운드). 약 60%를 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر أربع كلمات',
      'اختر الشاذ — الكلمة التي ينتمي جذرها إلى عائلة أخرى',
      'عدد الجولات يتغير مع الصعوبة (٨ في العادي)؛ اجتز بنحو ست إجابات صحيحة من عشر'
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
    ],
    it: [
      'Nella griglia di lettere 6×6 sono nascoste le parole dell’elenco',
      'Tocca le lettere in sequenza e componile',
      'Trova almeno 5 parole entro 60 secondi per superarlo'
    ],
    pt: [
      'Um quadro de letras 6×6 esconde palavras do banco',
      'Toque as letras em ordem para montá-las',
      'Conclua achando pelo menos 5 em 60 segundos'
    ],
    ru: [
      'В сетке из букв 6×6 спрятаны слова из банка',
      'Нажимай буквы по порядку и вычерчивай слова',
      'Чтобы пройти, найди минимум 5 за 60 секунд'
    ],
    ja: [
      '6×6 の文字盤に、語彙リストの単語が隠れています',
      '文字を順番になぞってタップし、単語を綴ります',
      '60 秒以内に 5 語以上見つければクリアです'
    ],
    ko: [
      '6×6 글자판에 단어 목록의 단어가 숨어 있습니다',
      '글자를 순서대로 이어 눌러 단어를 만듭니다',
      '60초 안에 5개 이상 찾으면 클리어입니다'
    ],
    ar: [
      'تختبئ كلمات من البنك في شبكة حروف ٦×٦',
      'اضغط الحروف بالتتابع لتهجئتها',
      'اعثر على ٥ كلمات على الأقل خلال ٦٠ ثانية لتجتاز'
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
    ],
    it: [
      'Ogni frase contiene una parola usata in modo sbagliato',
      'Individua quella parola; se la frase invece è corretta, tocca «nessun errore»',
      '8 domande: almeno 5 giuste per superarlo; un tocco sbagliato costa 3 secondi'
    ],
    pt: [
      'Em cada frase há uma palavra usada errado',
      'Aponte-a; se a frase estiver certa, toque em «sem erro»',
      'Conclua acertando pelo menos 5 de 8; erro custa 3 segundos'
    ],
    ru: [
      'В каждом предложении одно слово употреблено неверно',
      'Укажи его; а если предложение верное — нажми «ошибки нет»',
      'Чтобы пройти, нужно верно ответить минимум на 5 из 8; неверное нажатие отнимает 3 секунды'
    ],
    ja: [
      '各文に、使い方を間違えた単語が 1 つ入っています',
      'それを見つけてください。その文自体が正しければ「誤りなし」をタップします',
      '8 問中 5 問以上正解すればクリアです。間違ってタップすると 3 秒のペナルティです'
    ],
    ko: [
      '문장마다 잘못 쓰인 단어가 하나씩 있습니다',
      '그것을 골라냅니다. 문장에 문제가 없다면 \'오류 없음\'을 누릅니다',
      '8문제 중 5문제 이상 맞히면 클리어입니다. 잘못 누르면 3초를 깎입니다'
    ],
    ar: [
      'كل جملة فيها كلمة مستعملة استعمالًا خاطئًا',
      'اخترها — أو اضغط «لا أخطاء» إذا كانت الجملة سليمة',
      'اجتز بـ ٥ إجابات صحيحة على الأقل من ٨؛ الضغطة الخاطئة تكلف ٣ ثوانٍ'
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
    ],
    it: [
      'Compare un gruppo di parole',
      'Smistale in quattro contenitori: «nome / verbo / aggettivo / avverbio»',
      'In Normale: almeno 12 parole classificate bene su 16 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'É dado um conjunto de palavras',
      'Separe-as em quatro caixas: «substantivo / verbo / adjetivo / advérbio»',
      'No Normal: classifique corretamente pelo menos 12 de 16 palavras para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Появляется набор слов',
      'Разложи их в четыре корзины: «существительное / глагол / прилагательное / наречие»',
      'Обычный уровень: чтобы пройти, правильно разложи минимум 12 из 16 слов; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '単語がまとめて出てきます',
      '「名詞 / 動詞 / 形容詞 / 副詞」の 4 つの箱に分けます',
      'ノーマル：16 語中 12 語以上正しく分類すればクリアです。単語数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '단어 묶음이 주어집니다',
      '\'명사 / 동사 / 형용사 / 부사\' 네 바구니로 나눠 넣습니다',
      '보통: 16개 중 12개 이상을 바르게 분류하면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تظهر دفعة من الكلمات',
      'صنّف كل كلمة في أحد أربعة صناديق: اسم أو فعل أو صفة أو حال',
      'المستوى العادي: صنّف ١٢ كلمة على الأقل من ١٦ تصنيفًا صحيحًا لتجتاز؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'A una parola manca una lettera',
      'Scegli tra le quattro candidate quella che manca',
      '8 domande: almeno 5 giuste per superarlo; un tocco sbagliato costa 2 secondi'
    ],
    pt: [
      'Falta uma letra na palavra',
      'Complete a que falta entre as quatro opções',
      'Conclua acertando pelo menos 5 de 8; erro custa 2 segundos'
    ],
    ru: [
      'В слове не хватает одной буквы',
      'Дополни недостающую из четырёх вариантов',
      'Чтобы пройти, нужно верно ответить минимум на 5 из 8; неверное нажатие отнимает 2 секунды'
    ],
    ja: [
      '単語から文字が 1 つ欠けています',
      '4 つの候補から、足りない文字を選んで補います',
      '8 問中 5 問以上正解すればクリアです。間違ってタップすると 2 秒のペナルティです'
    ],
    ko: [
      '단어에서 글자 하나가 빠져 있습니다',
      '네 개의 후보 중에서 빠진 글자를 채웁니다',
      '8문제 중 5문제 이상 맞히면 클리어입니다. 잘못 누르면 2초를 깎입니다'
    ],
    ar: [
      'كلمة ينقصها حرف واحد',
      'اختر الحرف الناقص من بين أربعة',
      'اجتز بـ ٥ إجابات صحيحة على الأقل من ٨؛ الضغطة الخاطئة تكلف ٢ ثانية'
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
    ],
    it: [
      'Nella griglia di lettere sono sparse le lettere bersaglio indicate',
      'Cancellale una per una; quelle mancate ti erodono il tempo rimasto, un tocco sbagliato costa 3 secondi netti',
      'Completa 3 tabelloni per superarlo'
    ],
    pt: [
      'No quadro de letras estão espalhadas as letras-objetivo indicadas',
      'Risque uma a uma; as esquecidas descontam do tempo restante, e erro custa 3 segundos na hora',
      'Conclua riscando 3 quadros inteiros'
    ],
    ru: [
      'По полю из букв разбросаны заданные целевые буквы',
      'Вычёркивай их одну за другой; пропуск съедает оставшееся время, а неверное нажатие отнимает сразу 3 секунды',
      'Чтобы пройти, вычеркни 3 поля'
    ],
    ja: [
      '文字盤に、指定された目標の文字が散らばっています',
      '1 つずつ消していきます。取りこぼすと残り時間が減り、間違ってタップすると 3 秒のペナルティです',
      '3 面すべて消し終えればクリアです'
    ],
    ko: [
      '글자판에 지정된 목표 글자가 흩어져 있습니다',
      '하나씩 지워 나가며, 놓치면 남은 시간이 줄고 잘못 누르면 바로 3초를 깎입니다',
      '3판을 다 채우면 클리어입니다'
    ],
    ar: [
      'تتناثر الحروف المستهدفة في شبكة حروف',
      'اشطبها واحدة واحدة؛ ما يفوتك يستنزف مؤقتك، والضغطة الخاطئة تكلف ٣ ثوانٍ صريحة',
      'أكمل ٣ شبكات لتجتاز'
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
    ],
    it: [
      'Sullo schermo compare una serie di lettere',
      'Conta quante volte compare una certa lettera',
      '8 domande: almeno 5 giuste per superarlo'
    ],
    pt: [
      'Uma sequência de letras na tela',
      'Conte quantas vezes uma certa letra aparece',
      'Conclua acertando pelo menos 5 de 8'
    ],
    ru: [
      'На экране строка из букв',
      'Посчитай, сколько раз в ней встречается определённая буква',
      'Чтобы пройти, нужно верно ответить минимум на 5 из 8'
    ],
    ja: [
      '画面に文字の列が出ます',
      'ある文字がその中に何回出てくるかを数えます',
      '8 問中 5 問以上正解すればクリアです'
    ],
    ko: [
      '화면에 글자 줄이 나옵니다',
      '특정 글자가 그 안에 몇 번 나오는지 셉니다',
      '8문제 중 5문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر سلسلة من الحروف',
      'عُدّ كم مرة يظهر حرف معين فيها',
      'اجتز بـ ٥ إجابات صحيحة على الأقل من ٨'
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
    ],
    it: [
      'In una griglia 3×3 è disposto un gruppo di lettere',
      'Tocca due lettere per scambiarle di posto',
      'Metti ogni riga nella parola obiettivo per superarlo; finite le mosse hai perso'
    ],
    pt: [
      'Uma grade 3×3 traz um conjunto de letras',
      'Toque duas letras para trocá-las de lugar',
      'Conclua deixando cada linha com a palavra-alvo; se as jogadas acabarem, você falha'
    ],
    ru: [
      'В сетке 3×3 стоит набор букв',
      'Нажми две буквы — они поменяются местами',
      'Чтобы пройти, выстрой каждую строку в целевое слово; кончились ходы — проигрыш'
    ],
    ja: [
      '3×3 のマスに文字が並んでいます',
      '文字を 2 つタップすると、その位置を入れ替えられます',
      '各行を目標の単語に並べればクリアです。手数がなくなると失敗になります'
    ],
    ko: [
      '3×3 칸에 글자들이 놓여 있습니다',
      '두 글자를 누르면 자리가 바뀝니다',
      '각 줄을 모두 목표 단어로 만들면 클리어입니다. 수를 다 쓰면 실패합니다'
    ],
    ar: [
      'تحتوي شبكة ٣×٣ على مجموعة من الحروف',
      'اضغط حرفين لتبديل موضعيهما',
      'رتّب كل صف ليصير الكلمة الهدف لتجتاز؛ ونفاد الحركات يعني الفشل'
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
    ],
    it: [
      'Tutte le vocali della parola sono state tolte',
      'Rimettile al loro posto, nell’ordine giusto',
      'Il numero di domande e la soglia per superarlo cambiano con la difficoltà (circa il 70%)'
    ],
    pt: [
      'As vogais da palavra foram todas esvaziadas',
      'Reponha-as em ordem',
      'O número de questões e a meta variam com a dificuldade (cerca de setenta por cento de acertos para concluir)'
    ],
    ru: [
      'Все гласные в слове убраны',
      'Верни их в правильном порядке',
      'Число вопросов и порог прохождения зависят от сложности (около 70%)'
    ],
    ja: [
      '単語の母音がすべて抜かれています',
      '順番どおりに埋め戻します',
      '問題数とクリア条件はレベルによって変わり、約 70%正解すれば達成です'
    ],
    ko: [
      '단어의 모음이 모두 비어 있습니다',
      '그것들을 순서대로 채워 넣습니다',
      '문제 수와 클리어 기준은 난이도에 따라 달라집니다(약 70%를 맞히면 클리어입니다)'
    ],
    ar: [
      'أُزيلت كل حركات الكلمة',
      'أعِدها إلى مواضعها بالترتيب الصحيح',
      'عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة (نحو ٧٠ في المئة)'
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
    ],
    it: [
      'Due parole differiscono per una sola lettera',
      'Individua entro il tempo la posizione che va cambiata',
      '8 domande: almeno 5 giuste per superarlo'
    ],
    pt: [
      'Duas palavras diferem em só uma letra',
      'Toque a posição que precisa ser trocada, dentro do tempo',
      'Conclua acertando pelo menos 5 de 8'
    ],
    ru: [
      'Два слова отличаются одной буквой',
      'На время нажми ту позицию, которая требует замены',
      'Чтобы пройти, нужно верно ответить минимум на 5 из 8'
    ],
    ja: [
      '2 つの単語は 1 文字だけ違います',
      '制限時間内に、入れ替えるべきその位置をタップします',
      '8 問中 5 問以上正解すればクリアです'
    ],
    ko: [
      '두 단어가 글자 하나만 다릅니다',
      '제한 시간 안에 바꿔야 하는 자리를 누릅니다',
      '8문제 중 5문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'كلمتان تختلفان في حرف واحد',
      'اضغط الموضع الذي يحتاج إلى تغيير قبل انتهاء الوقت',
      'اجتز بـ ٥ إجابات صحيحة على الأقل من ٨'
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
    ],
    it: [
      'Compaiono quattro espressioni',
      'Scegli quella che si contraddice (per esempio «silenzio assordante»)',
      '6 domande: almeno 4 giuste per superarlo'
    ],
    pt: [
      'A tela mostra quatro combinações',
      'Escolha a que se contradiz (por exemplo, «silêncio ensurdecedor»)',
      'Conclua acertando pelo menos 4 de 6'
    ],
    ru: [
      'На экране появляются четыре словосочетания',
      'Выбери то, что противоречит само себе (например, «оглушительная тишина»)',
      'Чтобы пройти, нужно верно ответить минимум на 4 из 6'
    ],
    ja: [
      '4 つの言い回しが表示されます',
      '自己矛盾しているものを選びます（例：「耳をつんざく沈黙」）',
      '6 問中 4 問以上正解すればクリアです'
    ],
    ko: [
      '화면에 네 개의 조합이 나옵니다',
      '스스로 모순되는 것(예: \'귀가 먹먹한 침묵\')을 골라냅니다',
      '6문제 중 4문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر أربع عبارات',
      'اختر المتناقضة في نفسها — مثل «صمت يصمّ الآذان»',
      'اجتز بـ ٤ إجابات صحيحة على الأقل من ٦'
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
    ],
    it: [
      'Viene dato un gruppo di lettere',
      'Disponile a formare un palindromo (che si legge uguale da destra e da sinistra)',
      'Risolvi almeno 4 domande su 6 per superarlo'
    ],
    pt: [
      'A tela mostra um conjunto de letras',
      'Com elas, monte um palíndromo (que se lê igual de trás para frente)',
      'Conclua resolvendo pelo menos 4 de 6'
    ],
    ru: [
      'Даётся набор букв',
      'Выложи из них палиндром — который читается одинаково в обе стороны',
      'Чтобы пройти, реши минимум 4 из 6'
    ],
    ja: [
      '文字がいくつか与えられます',
      'それらを並べて回文を作ります（前から読んでも後ろから読んでも同じになります）',
      '6 問中 4 問以上解ければクリアです'
    ],
    ko: [
      '화면에 글자 묶음이 나옵니다',
      '그것으로 회문(앞에서 읽으나 뒤에서 읽으나 같은 것)을 만듭니다',
      '6문제 중 4문제 이상 풀면 클리어입니다'
    ],
    ar: [
      'تُعطى مجموعة من الحروف',
      'رتّبها لتصنع عبارة تُقرأ من الجهتين بالشكل نفسه',
      'حُلّ ٤ على الأقل من ٦ لتجتاز'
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
    ],
    it: [
      'A un pangramma sono state tolte alcune lettere',
      'Scegli tra la A e la Z quelle che mancano e rimettile a posto',
      '6 domande: almeno 4 giuste per superarlo'
    ],
    pt: [
      'Faltam algumas letras num pangrama',
      'Escolha de A a Z as que faltam e reponha',
      'Conclua acertando pelo menos 4 de 6'
    ],
    ru: [
      'Из панграммы вынули несколько букв',
      'Выбери недостающие из A–Z и верни их',
      'Чтобы пройти, нужно верно ответить минимум на 4 из 6'
    ],
    ja: [
      'パングラム（全アルファベットを含む文）から、いくつかの文字が抜かれています',
      'A から Z の中から、足りない文字を選んで戻します',
      '6 問中 4 問以上正解すればクリアです'
    ],
    ko: [
      '판그램(모든 알파벳이 들어간 문장)에서 글자 몇 개가 빠졌습니다',
      'A부터 Z까지 중에서 빠진 글자를 골라 채웁니다',
      '6문제 중 4문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'جملة جامِعة لكل حروف الأبجدية أُزيلت منها عدة حروف',
      'اختر الحروف الناقصة من A إلى Z لإعادتها',
      'اجتز بـ ٤ إجابات صحيحة على الأقل من ٦'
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
    ],
    it: [
      'Compare una parola macedonia (per esempio brunch)',
      'Scegli da quali due parole è nata',
      '6 domande: almeno 4 giuste per superarlo'
    ],
    pt: [
      'A tela mostra uma palavra-mistura (por exemplo, brunch)',
      'Escolha de quais duas palavras ela é feita',
      'Conclua acertando pelo menos 4 de 6'
    ],
    ru: [
      'На экране слово-слиток (например, brunch)',
      'Выбери, из каких двух слов оно склеено',
      'Чтобы пройти, нужно верно ответить минимум на 4 из 6'
    ],
    ja: [
      'かばん語（例：brunch）が表示されます',
      'それがどの 2 語を組み合わせたものかを選びます',
      '6 問中 4 問以上正解すればクリアです'
    ],
    ko: [
      '화면에 혼성어 하나가 나옵니다(예: brunch)',
      '그것이 어느 두 단어로 이루어졌는지 고릅니다',
      '6문제 중 4문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر كلمة منحوتة، مثل brunch',
      'اختر الكلمتين اللتين نُحتت منهما',
      'اجتز بـ ٤ إجابات صحيحة على الأقل من ٦'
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
    ],
    it: [
      'Compare una parola bersaglio',
      'Su quattro, scegli quella che fa rima con lei',
      'Il numero di domande cambia con la difficoltà (8 in Normale); circa tre quarti di risposte giuste per superarlo'
    ],
    pt: [
      'A tela mostra uma palavra-alvo',
      'Entre quatro opções, escolha a que rima com ela',
      'O número de questões varia com a dificuldade (Normal: 8); acerte cerca de setenta e cinco por cento para concluir'
    ],
    ru: [
      'На экране появляется целевое слово',
      'Из четырёх выбери слово, рифмующееся с ним',
      'Число вопросов зависит от сложности (на обычном — 8); чтобы пройти, нужно около трёх четвертей верных'
    ],
    ja: [
      '目標の単語が表示されます',
      '4 択から、それと韻を踏む単語を選びます',
      '問題数はレベルによって変わります（ノーマルは 8 問）。約 75% 正解すればクリアです'
    ],
    ko: [
      '화면에 목표 단어가 나옵니다',
      '네 개 중에서 그와 운이 맞는 단어를 고릅니다',
      '문제 수는 난이도에 따라 달라집니다(보통 8문제). 약 75%를 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر كلمة مستهدفة',
      'اختر من بين أربع الكلمة التي تُقارِعها في القافية',
      'عدد الأسئلة يتغير مع الصعوبة (٨ في العادي)؛ اجتز بنحو ثلاثة أرباع الإجابات صحيحة'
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
    ],
    it: [
      'Compare una parola indizio',
      'Tra i candidati scegli il compagno legato a lei più strettamente',
      'Il numero di domande dipende dalla difficoltà (7 / 10 / 13); circa il 70% di risposte giuste per superarlo'
    ],
    pt: [
      'A tela mostra uma palavra-chave',
      'Entre as opções, escolha a palavra parceira mais ligada a ela',
      'O número de questões varia com a dificuldade (7 / 10 / 13); acerte cerca de setenta por cento para concluir'
    ],
    ru: [
      'На экране появляется слово-подсказка',
      'Среди вариантов выбери слово, наиболее тесно с ним связанное',
      'Число вопросов зависит от сложности (7 / 10 / 13); чтобы пройти, нужно около 70% верных'
    ],
    ja: [
      '手がかりの単語が表示されます',
      '候補の中から、それと最も結びつきの強い単語を選びます',
      '問題数はレベルによって変わります（7 / 10 / 13 問）。約 70%正解すればクリアです'
    ],
    ko: [
      '화면에 단서 단어가 나옵니다',
      '후보 중에서 그와 가장 관계가 깊은 짝 단어를 고릅니다',
      '문제 수는 난이도에 따라 다릅니다(7 / 10 / 13문제). 약 70%를 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر كلمة دالّة',
      'اختر من المرشحات الكلمة الأشد ارتباطًا بها',
      'عدد الأسئلة حسب الصعوبة (٧ / ١٠ / ١٣)؛ اجتز بنحو ٧٠ في المئة إجابات صحيحة'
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
    ],
    it: [
      'Compaiono una parola ancora e due parole candidate',
      'Decidi quale delle due si avvicina di più all’ancora come significato',
      'Il numero di domande dipende dalla difficoltà (7 / 10 / 13); circa il 70% di risposte giuste per superarlo'
    ],
    pt: [
      'A tela mostra uma palavra-âncora e duas candidatas',
      'Julgue qual delas está mais perto da âncora em sentido',
      'O número de questões varia com a dificuldade (7 / 10 / 13); acerte cerca de setenta por cento para concluir'
    ],
    ru: [
      'Появляются опорное слово и два варианта',
      'Реши, какой из них ближе к опорному по смыслу',
      'Число вопросов зависит от сложности (7 / 10 / 13); чтобы пройти, нужно около 70% верных'
    ],
    ja: [
      '基準になる単語と、候補が 2 つ表示されます',
      'どちらが基準の単語に意味の上で近いかを判断します',
      '問題数はレベルによって変わります（7 / 10 / 13 問）。約 70%正解すればクリアです'
    ],
    ko: [
      '화면에 기준점 단어 하나와 후보 단어 두 개가 나옵니다',
      '어느 쪽이 기준점 단어와 의미상 더 가까운지 판단합니다',
      '문제 수는 난이도에 따라 다릅니다(7 / 10 / 13문제). 약 70%를 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر كلمة مرتكز وكلمتان مرشحتان',
      'حدّد أي المرشحتين أقرب في المعنى إلى المرتكز',
      'عدد الأسئلة حسب الصعوبة (٧ / ١٠ / ١٣)؛ اجتز بنحو ٧٠ في المئة إجابات صحيحة'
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
    ],
    it: [
      'Una catena semantica procede anello dopo anello',
      'Ogni volta scegli la parola che aggancia l’anello successivo',
      'Completa tutta la catena di 6 parole per superarlo; esaurite le vite hai perso'
    ],
    pt: [
      'Uma corrente semântica em que cada elo puxa o outro',
      'A cada passo escolha a palavra que encaixa no elo seguinte',
      'Conclua ligando a corrente inteira de 6 palavras; se as vidas acabarem, você falha'
    ],
    ru: [
      'Смысловая цепочка тянется звено за звеном',
      'Каждый раз выбирай слово, которое соединяется со следующим звеном',
      'Чтобы пройти, соедини всю цепочку из 6 слов; потеряешь все жизни — проигрыш'
    ],
    ja: [
      '意味の鎖が 1 つずつつながっていきます',
      '毎回、次の輪につながる単語を選びます',
      '6 語の鎖を最後までつなげれば達成です。ライフが尽きると失敗になります'
    ],
    ko: [
      '의미 사슬이 고리마다 이어집니다',
      '매번 다음 고리에 이어지는 단어를 고릅니다',
      '6개 단어로 된 사슬 전체를 이으면 클리어입니다. 목숨을 다 잃으면 실패합니다'
    ],
    ar: [
      'سلسلة دلالية تتصل حلقة بحلقة',
      'في كل مرة اختر الكلمة التي تصل إلى الحلقة التالية',
      'أكمل سلسلة الكلمات الـ ٦ كلها لتجتاز؛ نفاد الحيوات يعني الفشل'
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
    ],
    it: [
      '6 parole arrivano in ordine sparso',
      'Toccale una dopo l’altra per rimetterle nell’ordine giusto della frase',
      'In Normale: almeno 4 frasi giuste su 5 per superarlo; con 3 errori hai perso; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      '6 palavras estão fora de ordem',
      'Toque-as de volta uma a uma na ordem correta',
      'No Normal: acerte pelo menos 4 de 5 frases para concluir; 3 erros e você falha; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      '6 слов приходят вперемешку',
      'Расставь их по одному в правильном порядке',
      'Обычный уровень: чтобы пройти, нужно верно собрать минимум 4 из 5 предложений; 3 ошибки — и ты проиграл; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '6 つの単語の順番がバラバラになっています',
      '正しい語順どおりに 1 つずつタップして戻します',
      'ノーマル：5 文のうち 4 文以上正解すればクリアです。3 回間違えると失敗になります。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '6개의 단어가 뒤섞여 있습니다',
      '올바른 어순대로 하나씩 다시 누릅니다',
      '보통: 5문장 중 4문장 이상 맞히면 클리어입니다. 3번 틀리면 실패합니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تصل ٦ كلمات مرتبكة الترتيب',
      'اضغطها بالترتيب الصحيح للجملة',
      'المستوى العادي: اجتز بـ ٤ جمل صحيحة على الأقل من ٥؛ ٣ أخطاء وتعني الفشل؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'In una griglia di lettere si nasconde una lettera muta',
      'Tocca la lettera che non si pronuncia',
      'In Normale: almeno 7 risposte giuste su 10 per superarlo; con 3 errori hai perso; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Um quadro de letras esconde uma letra muda',
      'Toque essa letra muda',
      'No Normal: acerte pelo menos 7 de 10 questões para concluir; 3 erros e você falha; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'В буквенной сетке спрятана непроизносимая буква',
      'Нажми на эту непроизносимую букву',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 7 из 10; 3 ошибки — и ты проиграл; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '文字のマスの中に、発音しない文字が 1 つ隠れています',
      'その発音しない文字をタップします',
      'ノーマル：10 問中 7 問以上正解すればクリアです。3 回間違えると失敗になります。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '글자판에 발음하지 않는 글자가 하나 숨어 있습니다',
      '그 발음되지 않는 글자를 눌러 찾아냅니다',
      '보통: 10문제 중 7문제 이상 맞히면 클리어입니다. 3번 틀리면 실패합니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يختبئ حرف صامت في شبكة حروف',
      'اضغط الحرف غير المنطوق',
      'المستوى العادي: اجتز بـ ٧ إجابات صحيحة على الأقل من ١٠؛ ٣ أخطاء وتعني الفشل؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Guarda la definizione in cinese',
      'Scrivi la parola inglese corrispondente entro 60 secondi',
      'In Normale: almeno 8 risposte giuste per superarlo; si perde anche col tempo scaduto o con 3 errori; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Olhando o significado em chinês',
      'Digite a palavra em inglês correspondente em 60 segundos',
      'No Normal: acerte pelo menos 8 questões para concluir; tempo esgotado ou 3 erros e você falha; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Смотри на китайское значение',
      'За 60 секунд набери соответствующее английское слово',
      'Обычный уровень: чтобы пройти, ответь верно минимум на 8; время вышло или 3 ошибки — и ты проиграл; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '中国語の意味が表示されます',
      '60 秒以内に、対応する英語の単語を打ち込みます',
      'ノーマル：8 問以上正解すればクリアです。時間切れか、3 回間違えると失敗になります。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '중국어 뜻풀이를 봅니다',
      '60초 안에 해당 영어 단어를 입력합니다',
      '보통: 8문제 이상 맞히면 클리어입니다. 시간을 넘기거나 3번 틀리면 실패합니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يظهر تعريف بالصينية',
      'اكتب الكلمة الإنجليزية المطابقة خلال ٦٠ ثانية',
      'المستوى العادي: اجتز بـ ٨ إجابات صحيحة على الأقل؛ نفاد الوقت أو ٣ أخطاء يعني الفشل؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Spoonerismo: si scambiano i suoni iniziali di due parole',
      'Scegli la coppia che si ottiene dopo lo scambio',
      'Il numero di domande cambia con la difficoltà (6 in Normale); circa sette giuste su dieci per superarlo'
    ],
    pt: [
      'Spoonerismo: troque as consoantes iniciais de duas palavras',
      'Escolha o par de palavras que resulta da troca',
      'O número de questões varia com a dificuldade (Normal: 6); acerte cerca de setenta por cento para concluir'
    ],
    ru: [
      'Спунеризм: у двух слов меняются местами начальные согласные',
      'Выбери пару, которая получается после обмена',
      'Число вопросов зависит от сложности (на обычном — 6); чтобы пройти, нужно около 70% верных'
    ],
    ja: [
      '頭音の交換（スプーナリズム）：2 つの単語の頭の音を入れ替えます',
      '入れ替えたあとにできる単語のペアを選びます',
      '問題数はレベルによって変わります（ノーマルは 6 問）。約 70%正解すればクリアです'
    ],
    ko: [
      '두음 전환(Spoonerism)은 두 단어의 첫소리를 맞바꾸는 것입니다',
      '바꾼 뒤에 나오는 단어 쌍을 골라냅니다',
      '문제 수는 난이도에 따라 달라집니다(보통 6문제). 약 70%를 맞히면 클리어입니다'
    ],
    ar: [
      'السفونة (Spoonerism): تبديل الحروف الأولى بين كلمتين',
      'اختر الزوج الناتج بعد التبديل',
      'عدد الأسئلة يتغير مع الصعوبة (٦ في العادي)؛ اجتز بنحو ٧٠ في المئة إجابات صحيحة'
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
    ],
    it: [
      'Alcune frasi della stessa storia arrivano in ordine sparso',
      'Ricollegale sezione per sezione, secondo l’ordine in cui sono accadute le cose, fino alla storia completa',
      'Ricostruisci 3 storie per superarlo; 3 collegamenti sbagliati e hai perso'
    ],
    pt: [
      'Várias frases foram embaralhadas; todas falam da mesma história',
      'Reencaixe os trechos pela «ordem em que aconteceram» até a história ficar completa',
      'Conclua montando 3 histórias; 3 encaixes errados e você falha'
    ],
    ru: [
      'Несколько предложений одной истории перемешаны',
      'Восстанови историю по порядку: что случилось раньше, что позже',
      'Чтобы пройти, собери 3 истории; 3 неверных соединения — и ты проиграл'
    ],
    ja: [
      'いくつかの文がバラバラの順で出てきますが、どれも同じ話の内容です',
      '「出来事が起きた順」に 1 つずつつないで、1 つの話に戻します',
      '3 つの話をつなぎ終えれば達成です。3 回つなぎ間違えると失敗になります'
    ],
    ko: [
      '여러 문장이 뒤섞여 있으며, 같은 사건을 말합니다',
      '\'일이 일어난 순서\'대로 한 단락씩 이어 완전한 이야기로 만듭니다',
      '이야기 3편을 이어 붙이면 클리어입니다. 3번 잘못 이으면 실패합니다'
    ],
    ar: [
      'تصل عدة جمل من قصة واحدة خارج ترتيبها',
      'رتّبها بحسب توقيت الأحداث لتُعيد بناء القصة كاملة',
      'اجمع ٣ قصص لتجتاز؛ ثلاث وصلات خاطئة وتعني الفشل'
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
    ],
    it: [
      'Compaiono un indizio in cinese e una serie di sillabe mescolate',
      'Impila le sillabe nell’ordine giusto per comporre la parola inglese',
      'Componi tutte e 6 le parole per superarlo; 3 impilamenti sbagliati e hai perso'
    ],
    pt: [
      'A tela mostra uma dica em chinês e um conjunto de sílabas embaralhadas',
      'Empilhe as sílabas na ordem certa para formar uma palavra em inglês',
      'Conclua acertando as 6 palavras; 3 empilhamentos errados e você falha'
    ],
    ru: [
      'Появляются китайская подсказка и набор перемешанных слогов',
      'Сложи слоги в правильном порядке и собери английское слово',
      'Чтобы пройти, собери все 6 слов правильно; 3 неверные сборки — и ты проиграл'
    ],
    ja: [
      '中国語のヒントと、バラバラの音節がまとめて表示されます',
      '音節を正しい順番に積み上げて、英語の単語を 1 つ作ります',
      '6 語すべて正しく積めれば達成です。3 回積み間違えると失敗になります'
    ],
    ko: [
      '화면에 중국어 힌트와 뒤섞인 음절 묶음이 나옵니다',
      '음절을 올바른 순서로 쌓아 영어 단어를 만듭니다',
      '6개 단어를 모두 바르게 쌓으면 클리어입니다. 3번 잘못 쌓으면 실패합니다'
    ],
    ar: [
      'يظهر تلميح بالصينية ومجموعة مقاطع مبعثرة',
      'كدّس المقاطع بالترتيب الصحيح لبناء الكلمة الإنجليزية',
      'أبنِ الكلمات الـ ٦ كلها بنجاح لتجتاز؛ ٣ تكديسات خاطئة وتعني الفشل'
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
    ],
    it: [
      'Sullo schermo compare una frase: ricopiala esattamente',
      'Il sistema conta in tempo reale le tue WPM (parole al minuto) e la precisione',
      'Si supera completando tutte e 5 le frasi entro 25 secondi l’una con una precisione del 90% o più'
    ],
    pt: [
      'Uma frase na tela; digite copiando exatamente',
      'O sistema mede em tempo real seu WPM (palavras por minuto) e a precisão',
      'Conclua datilografando as 5 frases em até 25 segundos cada e com precisão acima de 90%'
    ],
    ru: [
      'На экране предложение — набери его точно',
      'Система в реальном времени считает твои WPM (слов в минуту) и точность',
      'Чтобы пройти, набери все 5 предложений каждое за 25 секунд и с точностью не ниже 90%'
    ],
    ja: [
      '画面に 1 文が出るので、そのとおりに打ちます',
      'WPM（1 分あたりの語数）と正確率がリアルタイムで集計されます',
      '5 文すべてを 25 秒以内に打ち終え、かつ正確率が 90% 以上ならクリアです'
    ],
    ko: [
      '화면에 문장이 나오면 그대로 따라 입력합니다',
      '시스템이 WPM(분당 단어 수)과 정확도를 실시간으로 집계합니다',
      '5문장을 모두 25초 안에 입력하고 정확도 90% 이상이면 클리어입니다'
    ],
    ar: [
      'تظهر جملة — اكتبها كما هي',
      'تُحتسب كلماتك في الدقيقة ودقتك مباشرةً',
      'أنهِ الجمل الخمس كلها خلال ٢٥ ثانية لكل واحدة بدقة ٩٠% أو أكثر لتجتاز'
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
    ],
    it: [
      'La traccia è «A sta a B come C sta a ?»',
      'Tra quattro candidati scegli quello che chiude bene la relazione',
      '8 domande: almeno 6 giuste per superarlo; con 3 errori hai perso'
    ],
    pt: [
      'A questão é «A está para B assim como C está para ?»',
      'Entre quatro opções, escolha a que mantém a mesma relação',
      'Conclua acertando pelo menos 6 de 8; 3 erros e você falha'
    ],
    ru: [
      'Задание выглядит как «A относится к B, как C относится к ?»',
      'Из четырёх вариантов выбери тот, что завершает отношение',
      'Чтобы пройти, нужно верно ответить минимум на 6 из 8; 3 ошибки — и ты проиграл'
    ],
    ja: [
      '問題は「A と B の関係は、C と ? の関係に等しい」という形です',
      '4 つの候補から、関係が合うものを選びます',
      '8 問中 6 問以上正解すればクリアです。3 回間違えると失敗になります'
    ],
    ko: [
      '문제는 \'A : B = C : ?\' 형태입니다',
      '네 후보 중에서 관계가 맞아떨어지는 것을 고릅니다',
      '8문제 중 6문제 이상 맞히면 클리어입니다. 3번 틀리면 실패합니다'
    ],
    ar: [
      'الصيغة: «A بالنسبة إلى B كما C بالنسبة إلى ?»',
      'اختر المرشح الذي يُكمل العلاقة',
      'اجتز بـ ٦ إجابات صحيحة على الأقل من ٨؛ ٣ إجابات خاطئة وتعني الفشل'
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
    ],
    it: [
      'Compaiono una definizione in cinese e la parte del discorso',
      'Tra i derivati della stessa radice scegli quello giusto (devi distinguere prefissi e suffissi)',
      '8 domande: almeno 6 giuste per superarlo; con 3 errori hai perso'
    ],
    pt: [
      'É dado o significado em chinês e a classe gramatical',
      'Entre os derivados da mesma raiz, escolha a palavra certa (é preciso distinguir prefixo e sufixo)',
      'Conclua acertando pelo menos 6 de 8; 3 erros e você falha'
    ],
    ru: [
      'Появляются китайское значение и часть речи',
      'Среди производных одного корня выбери верное (придётся различать приставки и суффиксы)',
      'Чтобы пройти, нужно верно ответить минимум на 6 из 8; 3 ошибки — и ты проиграл'
    ],
    ja: [
      '中国語の意味と品詞が提示されます',
      '同じ語根の派生語の中から正しいものを選びます（接頭辞と接尾辞を見分ける必要があります）',
      '8 問中 6 問以上正解すればクリアです。3 回間違えると失敗になります'
    ],
    ko: [
      '중국어 뜻풀이와 품사가 제시됩니다',
      '같은 어근의 파생어 중에서 맞는 것을 고릅니다(접두사/접미사를 구별해야 합니다)',
      '8문제 중 6문제 이상 맞히면 클리어입니다. 3번 틀리면 실패합니다'
    ],
    ar: [
      'يظهر تعريف بالصينية مع نوع الكلمة',
      'اختر المشتق الصحيح من الجذر نفسه — عليك التمييز بين السوابق واللواحق',
      'اجتز بـ ٦ إجابات صحيحة على الأقل من ٨؛ ٣ إجابات خاطئة وتعني الفشل'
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
    ],
    it: [
      'Le vocali della parola sono state spostate tutte di un certo numero di posti dentro AEIOU',
      'Tocca una vocale per farla tornare indietro un passo alla volta',
      'Le manche dipendono dalla difficoltà (4 in Facile / 6 in Normale / 8 in Difficile); ripristinane 3 / 5 / 7 per superarlo'
    ],
    pt: [
      'As vogais da palavra foram todas deslocadas algumas casas dentro de AEIOU',
      'Acenda as vogais e gire cada uma casa por casa até a posição certa',
      'O número de questões varia com a dificuldade (Fácil 4 / Normal 6 / Difícil 8); conclua restaurando até a meta (3 / 5 / 7)'
    ],
    ru: [
      'Все гласные сдвинуты на несколько позиций по кругу AEIOU',
      'Нажимай на гласную и поворачивай её обратно шаг за шагом',
      'Число раундов зависит от сложности (4 на простом / 6 на обычном / 8 на сложном); чтобы пройти, восстанови до порога (3 / 5 / 7)'
    ],
    ja: [
      '単語の母音は、AEIOU の中でまとめて何段かずらされています',
      '母音をタップして、1 段ずつ正しい位置に戻していきます',
      '問題数はレベルによって変わります（イージー 4 / ノーマル 6 / ハード 8）。クリア条件（3 / 5 / 7 問）まで復元すれば達成です'
    ],
    ko: [
      '단어의 모음이 AEIOU 안에서 전체적으로 몇 칸 밀려 있습니다',
      '모음을 눌러 한 칸씩 올바른 위치로 되돌립니다',
      '문제 수는 난이도에 따라 다릅니다(쉬움 4 / 보통 6 / 어려움 8). 클리어 기준(3 / 5 / 7)개를 되돌리면 클리어입니다'
    ],
    ar: [
      'أُزيلت كل حركة بمقدار ثابت حول AEIOU',
      'اضغط الحركة لتدويرها خطوة خطوة إلى موضعها الصحيح',
      'الجولات حسب الصعوبة (٤ سهل، ٦ عادي، ٨ صعب)؛ أعِد ٣ أو ٥ أو ٧ منها لتجتاز'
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
    ],
    it: [
      'Memorizza prima 6 coppie «parola — associato»',
      'Poi, a memoria, riabbina ogni parola al suo associato',
      'Almeno 4 risposte corrette su 6 per superarlo'
    ],
    pt: [
      'Primeiro memorize 6 pares «palavra — palavra associada»',
      'Depois, de memória, recase cada palavra com a sua associada',
      'Conclua lembrando pelo menos 4 dos 6 pares'
    ],
    ru: [
      'Сначала запомни 6 пар «слово — ассоциация»',
      'Затем по памяти соедини каждое слово с его ассоциацией',
      'Чтобы пройти, вспомни верно минимум 4 из 6'
    ],
    ja: [
      'まず 6 組の「単語 — 連想語」を覚えます',
      'そのあと、記憶を頼りに各単語と連想語を組み合わせ直します',
      '6 問中 4 問以上正しく思い出せればクリアです'
    ],
    ko: [
      '먼저 6쌍의 \'단어 — 연관어\'를 기억합니다',
      '그 뒤 기억으로 각 단어와 그 연관어를 다시 짝지어 줍니다',
      '6문제 중 4문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'احفظ أولًا ٦ أزواج «كلمة — قرينها»',
      'ثم أعِد ربط كل كلمة بقرينها من الذاكرة',
      'استرجع ٤ على الأقل من ٦ بشكل صحيح لتجتاز'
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
    ],
    it: [
      'In una griglia di parole 4×4 sono sparse diverse parole',
      'Tocca due parole di significato vicino per collegarle in coppia',
      'Collega tutte le 8 coppie per superarlo; con 5 collegamenti sbagliati hai perso'
    ],
    pt: [
      'Uma grade 4×4 de palavras traz várias palavras espalhadas',
      'Toque duas palavras de sentido próximo para formar um par',
      'Conclua ligando 8 pares; 5 ligações erradas e você falha'
    ],
    ru: [
      'По сетке слов 4×4 разбросаны слова',
      'Нажми два близких по смыслу слова, чтобы соединить их в пару',
      'Чтобы пройти, соедини все 8 пар; 5 неверных соединений — и ты проиграл'
    ],
    ja: [
      '4×4 の単語マスに、いくつかの単語が散らばっています',
      '意味の近い単語を 2 つタップして、1 組にします',
      '8 組すべてつなげれば達成です。5 回つなぎ間違えると失敗になります'
    ],
    ko: [
      '4×4 단어 칸에 여러 단어가 흩어져 있습니다',
      '뜻이 비슷한 단어 두 개를 눌러 한 쌍으로 잇습니다',
      '8쌍을 모두 이으면 클리어입니다. 5번 잘못 이으면 실패합니다'
    ],
    ar: [
      'تتناثر كلمات في شبكة ٤×٤',
      'اضغط كلمتين متقاربتين في المعنى لتصلهما زوجًا',
      'صِل الأزواج الـ ٨ كلها لتجتاز؛ ٥ وصلات خاطئة وتعني الفشل'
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
    ],
    it: [
      'Vai dalla parola di partenza a quella di arrivo',
      'A ogni passo puoi cambiare una sola lettera, e il risultato deve essere una parola vera del dizionario',
      'Raggiungi la parola obiettivo entro il limite di mosse per superarlo; finite le mosse senza arrivarci, hai perso'
    ],
    pt: [
      'Vá da palavra de partida até a palavra-alvo',
      'A cada passo só pode trocar uma letra, e o resultado precisa ser uma palavra real do dicionário',
      'Conclua chegando ao alvo dentro do limite de jogadas; se elas acabarem antes, você falha'
    ],
    ru: [
      'Пройди от стартового слова к целевому',
      'Каждый шаг меняет ровно одну букву, и результат должен быть настоящим словом из словаря',
      'Чтобы пройти, дойди до цели в пределах лимита ходов; ходы кончились, а цели нет — проигрыш'
    ],
    ja: [
      'スタートの単語から目標の単語までたどります',
      '1 手ごとに変えられるのは 1 文字だけで、変えたあとは辞書にある実在の単語でなければなりません',
      '手数の上限内に目標の単語へ着けば達成です。手数を使い切っても着けなければ失敗になります'
    ],
    ko: [
      '시작 단어에서 목표 단어로 갑니다',
      '한 수에 글자 하나만 바꿀 수 있고, 바꾼 결과는 목록에 있는 실제 단어여야 합니다',
      '정해진 수 안에 목표 단어에 도착하면 클리어입니다. 수를 다 쓰고도 도착하지 못하면 실패합니다'
    ],
    ar: [
      'انتقل من كلمة البداية إلى الكلمة الهدف',
      'كل خطوة تغيّر حرفًا واحدًا فقط، والنتيجة يجب أن تكون كلمة حقيقية',
      'ابلغ الهدف في حدود عدد الحركات لتجتاز؛ ونفاد الحركات دون الوصول يعني الفشل'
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
    ],
    it: [
      'Ogni domanda propone quattro parole candidate',
      'Scegli quella che «cambia una sola lettera ed è essa stessa una parola reale»',
      'Il numero di domande cambia con la difficoltà (10 in Normale); si supera senza esaurire le vite; esaurite le vite hai perso'
    ],
    pt: [
      'Cada questão dá quatro palavras candidatas',
      'Escolha a que «muda só uma letra e é uma palavra de verdade»',
      'O número de questões varia com a dificuldade (Normal: 10); conclua sem gastar as vidas; se elas acabarem, você falha'
    ],
    ru: [
      'В каждом вопросе четыре варианта слова',
      'Выбери то, что «отличается одной буквой и само по себе настоящее слово»',
      'Число вопросов зависит от сложности (на обычном — 10); чтобы пройти, не растеряй жизни; кончились жизни — проигрыш'
    ],
    ja: [
      '各問、4 つの候補単語が出ます',
      '「1 文字だけ変わり、しかもそれ自体が実在の単語」のものを選びます',
      '問題数はレベルによって変わります（ノーマルは 10 問）。ライフが尽きなければ達成です。尽きると失敗になります'
    ],
    ko: [
      '문제마다 후보 단어 네 개가 나옵니다',
      '\'글자 하나만 바뀌었고 그 자체로 실제 단어인\' 것을 고릅니다',
      '문제 수는 난이도에 따라 달라집니다(보통 10문제). 목숨이 남아 있으면 클리어입니다. 목숨을 다 잃으면 실패합니다'
    ],
    ar: [
      'تظهر أربع كلمات مرشحة',
      'اختر التي تختلف في حرف واحد فقط وهي كلمة حقيقية بذاتها',
      'عدد الأسئلة يتغير مع الصعوبة (١٠ في العادي)؛ اجتز دون أن تنفد حياتك؛ ونفادها يعني الفشل'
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
    ],
    it: [
      'Una parola di 5 lettere resta nascosta e devi indovinarla',
      'Dopo ogni tentativo ogni casella ti dà un riscontro: posizione giusta / lettera presente ma fuori posto / assente',
      'I tentativi cambiano con la difficoltà (7 in Normale); se la indovini la superi; finiti i tentativi senza trovarla, hai perso'
    ],
    pt: [
      'Uma palavra de 5 letras está escondida; você precisa adivinhar',
      'A cada palpite vem um retorno casa por casa: posição certa / letra existe mas em outra posição / não existe',
      'O número de tentativas varia com a dificuldade (Normal: 7); conclua acertando; se as tentativas acabarem sem acerto, você falha'
    ],
    ru: [
      'Спрятано слово из 5 букв — угадай его',
      'После каждой догадки каждая клетка даёт отклик: буква на месте / буква есть, но не на месте / буквы нет',
      'Число попыток зависит от сложности (на обычном — 7); угадал — прошёл; попытки кончились, а слова нет — проигрыш'
    ],
    ja: [
      '5 文字の単語が隠れているので、それを当てます',
      '1 回予想するごとに、各マスへ「位置も合っている / 文字はあるが位置が違う / どちらでもない」のフィードバックが返ります',
      '回数はレベルによって変わります（ノーマルは 7 回）。当てれば達成です。回数を使い切っても当たらなければ失敗になります'
    ],
    ko: [
      '5글자 단어 하나가 숨어 있으며, 그것을 맞힙니다',
      '추측할 때마다 칸마다 피드백이 나옵니다: 위치까지 맞음 / 글자는 있지만 위치가 틀림 / 없음',
      '횟수는 난이도에 따라 달라집니다(보통 7회). 맞히면 클리어입니다. 횟수를 다 쓰고도 못 맞히면 실패합니다'
    ],
    ar: [
      'تختبئ كلمة من ٥ حروف وعليك تخمينها',
      'بعد كل تخمين تُعطى لكل خلية إشارة: موضع صحيح / حرف موجود في موضع خاطئ / غائب',
      'عدد المحاولات يتغير مع الصعوبة (٧ في العادي)؛ خمّنها لتجتاز، ونفاد المحاولات دون إصابة يعني الفشل'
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
    ],
    it: [
      'Le lettere sono in disordine e la definizione in cinese fa da indizio',
      'Rimetti le lettere nell’ordine giusto e componi la parola',
      'Componi correttamente 8 parole entro 150 secondi per superarlo; col tempo scaduto hai perso'
    ],
    pt: [
      'As letras estão embaralhadas e o significado em chinês dá a dica',
      'Toque as letras de volta na ordem certa para montar a palavra',
      'Conclua montando 8 palavras em 150 segundos; se o tempo acabar, você falha'
    ],
    ru: [
      'Буквы перемешаны, а китайское значение даёт подсказку',
      'Нажимай буквы в правильном порядке и собери слово',
      'Чтобы пройти, собери верно 8 слов за 150 секунд; время вышло — проигрыш'
    ],
    ja: [
      '文字がバラバラで、中国語の意味がヒントになります',
      '文字を正しい順番にタップして、単語を綴ります',
      '150 秒以内に 8 語を正しく綴れば達成です。時間切れで失敗になります'
    ],
    ko: [
      '글자가 뒤섞여 있고, 중국어 뜻풀이가 힌트를 줍니다',
      '글자를 올바른 순서로 다시 눌러 단어를 만듭니다',
      '150초 안에 8개 단어를 맞히면 클리어입니다. 시간을 넘기면 실패합니다'
    ],
    ar: [
      'الحروف مبعثرة وتعريف صيني يعطي الدليل',
      'اضغط الحروف بالترتيب الصحيح لتهجئة الكلمة',
      'ابنِ ٨ كلمات صحيحة خلال ١٥٠ ثانية لتجتاز؛ ونفاد الوقت يعني الفشل'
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
    ],
    it: [
      'Nella griglia di lettere 8×8 sono nascoste 4 parole',
      'Tocca la prima e l’ultima casella di ogni parola per cerchiarla',
      'Trova tutte e 4 entro 90 secondi per superarlo; col tempo scaduto hai perso'
    ],
    pt: [
      'Uma matriz de letras 8×8 esconde 4 palavras',
      'Toque a primeira e a última casa de cada palavra para circulá-la',
      'Conclua achando as 4 em 90 segundos; se o tempo acabar, você falha'
    ],
    ru: [
      'В буквенной сетке 8×8 спрятаны 4 слова',
      'Нажми первую и последнюю клетку каждого слова, чтобы обвести его',
      'Чтобы пройти, найди все 4 за 90 секунд; время вышло — проигрыш'
    ],
    ja: [
      '8×8 の文字の陣に、4 つの単語が隠れています',
      '各単語の最初と最後のマスをタップして、その単語を囲みます',
      '90 秒以内に 4 つすべて見つければ達成です。時間切れで失敗になります'
    ],
    ko: [
      '8×8 글자 배열에 4개의 단어가 숨어 있습니다',
      '단어마다 첫 칸과 끝 칸을 눌러 표시합니다',
      '90초 안에 4개를 모두 찾으면 클리어입니다. 시간을 넘기면 실패합니다'
    ],
    ar: [
      'تختبئ ٤ كلمات في شبكة حروف ٨×٨',
      'اضغط أول خلية وآخر خلية في كل كلمة لتضع عليها دائرة',
      'اعثر على الـ ٤ كلها خلال ٩٠ ثانية لتجتاز؛ ونفاد الوقت يعني الفشل'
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
    ],
    it: [
      'Guida un serpentello nella griglia con i tasti freccia',
      'Mangia le lettere in ordine per comporre la parola obiettivo',
      'Componi 3 parole per superarlo; se esaurisci le vite (lettera sbagliata, muro o la tua stessa coda) hai perso'
    ],
    pt: [
      'Use as setas para mover a cobrinha pelas casas',
      'Coma as letras em ordem para montar a palavra-alvo',
      'Conclua montando 3 palavras; se as vidas acabarem (comer errado / bater na parede / morder o próprio corpo), você falha'
    ],
    ru: [
      'Управляй змейкой по клеткам стрелками',
      'Съедай буквы по порядку и собери целевое слово',
      'Чтобы пройти, собери 3 слова; кончились жизни (не та буква, стена или собственный хвост) — проигрыш'
    ],
    ja: [
      '方向キーでヘビを動かし、マスの中を進めます',
      '順番どおりに文字を食べて、目標の単語を綴ります',
      '3 語を綴り終えれば達成です。ライフが尽きると（取り違え・壁・自分のしっぽ）失敗になります'
    ],
    ko: [
      '방향키로 작은 뱀을 조종해 칸 안을 움직입니다',
      '글자를 순서대로 먹어 목표 단어를 만듭니다',
      '3개 단어를 완성하면 클리어입니다. 목숨을 다 잃으면(잘못 먹기/벽에 부딪힘/자기 몸을 물기) 실패합니다'
    ],
    ar: [
      'قُد الثعبان في الشبكة بمفاتيح الأسهم',
      'التقط الحروف بالترتيب لتهجئة الكلمة الهدف',
      'هجِّئ ٣ كلمات لتجتاز؛ ونفاد الحيوات — حرف خاطئ أو جدار أو ذيلك — يعني الفشل'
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
    ],
    it: [
      'Per 60 secondi rispondi con la parola inglese partendo dalla definizione in cinese',
      'Più rispondi in fretta e più lunga è la serie, più punteggio fai',
      '12 risposte giuste per superarlo; col tempo esaurito hai perso'
    ],
    pt: [
      'Em 60 segundos, responda a palavra em inglês pelo significado em chinês',
      'Quanto mais rápido e mais longa a sequência de acertos, maior a pontuação',
      'Conclua acertando 12; se o tempo acabar, você falha'
    ],
    ru: [
      'За 60 секунд отвечай английскими словами по китайским значениям',
      'Чем быстрее отвечаешь и чем длиннее серия, тем больше очков',
      'Чтобы пройти, ответь верно на 12; время кончилось — проигрыш'
    ],
    ja: [
      '60 秒の間に、中国語の意味から英語の単語を素早く答えます',
      '早く答えるほど、また連続正解が長く続くほどスコアが高くなります',
      '12 問正解すれば達成です。時間がなくなると失敗になります'
    ],
    ko: [
      '60초 동안 중국어 뜻풀이를 보고 영어 단어를 빠르게 답합니다',
      '빠를수록, 연속으로 맞힐수록 점수가 높아집니다',
      '12개를 맞히면 클리어입니다. 시간이 다 되면 실패합니다'
    ],
    ar: [
      'أجب بالكلمات الإنجليزية من تعريفاتها الصينية خلال ٦٠ ثانية',
      'كلما أسرعت وطال تتابعك زادت نقاطك',
      'أجب إجابة صحيحة عن ١٢ لتجتاز؛ ونفاد الوقت يعني الفشل'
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
    ],
    it: [
      'Componi parole inglesi partendo da 6 lettere',
      'Ogni lettera si può usare una sola volta per manche',
      'Trova tutte le 5 parole per superarlo; con 3 tentativi sbagliati hai perso'
    ],
    pt: [
      'Monte palavras em inglês com as 6 letras',
      'Cada letra só pode ser usada uma vez por rodada',
      'Conclua achando 5 palavras; 3 montagens erradas e você falha'
    ],
    ru: [
      'Составляй английские слова из 6 букв',
      'Каждую букву можно использовать в раунде только один раз',
      'Чтобы пройти, найди все 5 слов; 3 неверных попытки — и ты проиграл'
    ],
    ja: [
      '6 つの文字から英語の単語を組み立てます',
      '各文字は 1 ラウンドにつき 1 回しか使えません',
      '5 語すべて見つければ達成です。3 回間違えると失敗になります'
    ],
    ko: [
      '6개의 글자로 영어 단어를 만듭니다',
      '각 글자는 라운드마다 한 번만 쓸 수 있습니다',
      '5개 단어를 모두 찾으면 클리어입니다. 3번 틀리면 실패합니다'
    ],
    ar: [
      'ابنِ كلمات إنجليزية من ٦ حروف',
      'لا يُستخدم كل حرف إلا مرة واحدة في الجولة',
      'اعثر على الكلمات الـ ٥ كلها لتجتاز؛ ٣ محاولات خاطئة وتعني الفشل'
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
    ],
    it: [
      'Cerchi e rombi si alternano, e ogni tanto esce due volte di fila lo stesso — quella è l’«inversione»',
      'Appena vedi un’inversione tocca «Inversione!»; quando l’alternanza è normale non toccare (se tocchi conta come falso allarme)',
      'Si supera con almeno 4 centri su 24 frame e non più di 2 falsi allarmi'
    ],
    pt: [
      'Círculos e losangos se alternam, mas às vezes repetem duas vezes seguidas — essa é a «reversão»',
      'Ao ver a reversão, toque «Reversão!» na hora; na alternância normal não toque (tocar conta como falso alarme)',
      'Conclua com pelo menos 4 acertos em 24 quadros e no máximo 2 falsos alarmes'
    ],
    ru: [
      'Круги и ромбы чередуются, но иногда один повторяется дважды — это и есть «реверс»',
      'Как только заметил реверс — сразу жми «реверс!»; при обычном чередовании не нажимай (нажатие тогда считается ложной тревогой)',
      'Чтобы пройти, нужно минимум 4 попадания за 24 кадра и не больше 2 ложных тревог'
    ],
    ja: [
      '丸とひし形が交互に出てきますが、ときどき同じものが 2 回続きます。それが「反転」です',
      '反転を見つけたらすぐ「反転！」をタップします。正常な交互のときはタップしません（タップすると誤報になります）',
      '24 フレームのうち 4 回以上当て、しかも誤報が 2 回以下ならクリアです'
    ],
    ko: [
      '원과 마름모가 번갈아 나오며, 가끔 같은 것이 두 번 연속 나옵니다 — 그것이 \'반전\'입니다',
      '반전이 보이면 즉시 \'반전!\'을 누릅니다. 정상 교대일 때는 누르지 않습니다(누르면 오답 처리됩니다)',
      '24프레임 안에 4회 이상 명중하고 잘못 누른 횟수가 2회 이하이면 클리어입니다'
    ],
    ar: [
      'تتناوب الدوائر والمعيّنات، وأحيانًا يتكرر النوع نفسه مرتين متتاليتين — وذلك هو «الانعكاس»',
      'اضغط «اعكس!» فور رؤية الانعكاس؛ وفي التناوب الطبيعي لا تضغط — فالضغط حينها يُحسب إنذارًا كاذبًا',
      'اجتز بـ ٤ إصابات على الأقل خلال ٢٤ إطارًا وإنذارات كاذبة لا تتجاوز ٢'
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
    ],
    it: [
      'La domanda dà un poligono di cui alcuni angoli sono noti in gradi',
      'Con la formula della somma degli angoli interni (n−2)×180° togli gli angoli noti e trovi l’ultimo',
      'Il numero di domande cambia con la difficoltà (8 in Normale); circa tre quarti di risposte giuste per superarlo'
    ],
    pt: [
      'A questão dá um polígono com alguns ângulos conhecidos',
      'Use a soma dos ângulos internos (n−2)×180° e subtraia os conhecidos para achar o ângulo que falta',
      'O número de questões varia com a dificuldade (Normal: 8); acerte cerca de setenta e cinco por cento para concluir'
    ],
    ru: [
      'Даётся многоугольник, несколько его углов известны в градусах',
      'По формуле суммы внутренних углов (n−2)×180° вычти известные углы и найди последний',
      'Число вопросов зависит от сложности (на обычном — 8); чтобы пройти, нужно около трёх четвертей верных'
    ],
    ja: [
      '多角形が出てきて、いくつかの角の角度が分かっています',
      '内角の和の公式 (n−2)×180° から分かっている角を引いて、最後の角を求めます',
      '問題数はレベルによって変わります（ノーマルは 8 問）。約 75% 正解すればクリアです'
    ],
    ko: [
      '다각형 하나가 제시되고, 그중 몇 개 각도의 값이 주어집니다',
      '내각의 합 공식 (n−2)×180°에서 아는 각을 빼서 마지막 각을 구합니다',
      '문제 수는 난이도에 따라 달라집니다(보통 8문제). 약 75%를 맞히면 클리어입니다'
    ],
    ar: [
      'يظهر مضلع معطى قياسات بعض زواياه',
      'استخدم قانون مجموع الزوايا الداخلية (n−٢)×١٨٠° واطرح الزوايا المعلومة لإيجاد الزاوية الأخيرة',
      'عدد الأسئلة يتغير مع الصعوبة (٨ في العادي)؛ اجتز بنحو ثلاثة أرباع الإجابات صحيحة'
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
    ],
    it: [
      'Sullo schermo ci sono due rettangoli, disegnati in scala reale: puoi valutarli a occhio',
      'La domanda chiede a caso di confrontare le aree (lunghezza × larghezza) o i perimetri (2 × (lunghezza + larghezza))',
      'Almeno 7 risposte giuste su 10 per superarlo'
    ],
    pt: [
      'A tela mostra dois retângulos desenhados na proporção real, dá para estimar a olho',
      'A questão sorteia comparar área (base×altura) ou perímetro (2×(base+altura))',
      'Conclua acertando pelo menos 7 de 10'
    ],
    ru: [
      'На экране два прямоугольника, нарисованных в настоящем масштабе — можно оценить глазом',
      'Задание случайно спрашивает: сравни площади (длина × ширина) или периметры (2 × (длина + ширина))',
      'Чтобы пройти, нужно верно ответить минимум на 7 из 10'
    ],
    ja: [
      '画面に長方形が 2 つ、実寸の比率どおりに描かれているので、目で見て比べられます',
      '面積（たて×よこ）を比べるのか、周長（2×(たて+よこ)）を比べるのかは問題ごとにランダムです',
      '10 問中 7 問以上正解すればクリアです'
    ],
    ko: [
      '화면에 직사각형 두 개가 실제 비율로 그려져 있어 눈으로 바로 가늠할 수 있습니다',
      '문제는 넓이(가로×세로)를 비교할지 둘레(2×(가로+세로))를 비교할지 무작위로 묻습니다',
      '10문제 중 7문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'يظهر مستطيلان مرسومان بمقياس حقيقي، فيمكنك الحكم بالعين',
      'يسأل التوجيه عشوائيًا عن مقارنة المساحة (الطول × العرض) أو المحيط (٢×(الطول + العرض))',
      'اجتز بـ ٧ إجابات صحيحة على الأقل من ١٠'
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
    ],
    it: [
      'Su una base 3×3 si alzano torri di blocchi di altezza diversa',
      'Conta quanti blocchi ci sono in tutto — la somma delle altezze di ogni torre dà il totale',
      'Il numero di domande cambia con la difficoltà (8 in Normale); circa tre quarti di risposte giuste per superarlo'
    ],
    pt: [
      'Sobre uma base 3×3 se empilham torres de blocos com alturas diferentes',
      'Conte quantos blocos há no total — some a altura de cada torre',
      'O número de questões varia com a dificuldade (Normal: 8); acerte cerca de setenta e cinco por cento para concluir'
    ],
    ru: [
      'На основании 3×3 стоят башни из блоков разной высоты',
      'Посчитай, сколько всего блоков — сумма высот всех башен и есть ответ',
      'Число вопросов зависит от сложности (на обычном — 8); чтобы пройти, нужно около трёх четвертей верных'
    ],
    ja: [
      '3×3 の土台の上に、高さの違うブロックの塔が積まれています',
      '全部で何個あるかを数えます。各塔の高さを足したものが総数です',
      '問題数はレベルによって変わります（ノーマルは 8 問）。約 75% 正解すればクリアです'
    ],
    ko: [
      '3×3 바닥 위에 높이가 다른 블록 탑이 쌓여 있습니다',
      '모두 몇 개인지 셉니다 — 탑마다 높이를 더하면 총합입니다',
      '문제 수는 난이도에 따라 달라집니다(보통 8문제). 약 75%를 맞히면 클리어입니다'
    ],
    ar: [
      'أبراج من المكعبات بأطوال مختلفة تقف على قاعدة ٣×٣',
      'عُدّ مجموع المكعبات كلها — اجمع ارتفاع كل برج',
      'عدد الأسئلة يتغير مع الصعوبة (٨ في العادي)؛ اجتز بنحو ثلاثة أرباع الإجابات صحيحة'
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
    ],
    it: [
      'Sul tabellone sono sparse alcune caselle, e esattamente 12 di loro compongono il bordo di un rettangolo',
      'Accendi le caselle vuote per completare quel bordo',
      'Si supera accendendo esattamente 12 caselle tutte sul bordo di un solo rettangolo; se passi le 12 hai perso'
    ],
    pt: [
      'Algumas casas estão espalhadas pelo tabuleiro, e exatamente 12 delas formam a borda de um retângulo',
      'Acenda as casas vazias para completar a borda',
      'Conclua acendendo exatamente 12 casas, todas na borda do mesmo retângulo; passar de 12 é falha'
    ],
    ru: [
      'На поле разбросаны клетки, и ровно 12 из них складываются в рамку одного прямоугольника',
      'Зажигай пустые клетки и дострой рамку',
      'Чтобы пройти, зажги ровно 12 клеток, и все должны лежать на рамке одного прямоугольника; больше 12 — проигрыш'
    ],
    ja: [
      '盤面にいくつかのマスが散らばっていて、そのうちちょうど 12 マスが 1 つの長方形の枠を作ります',
      '空のマスを点灯して、その枠を完成させます',
      'ちょうど 12 マスを、すべて同じ長方形の枠の上で点灯すればクリアです。12 マスを超えると失敗になります'
    ],
    ko: [
      '보드에 칸이 흩어져 있고, 그중 정확히 12칸이 하나의 직사각형 테두리를 이룹니다',
      '빈칸을 밝혀 테두리를 완성합니다',
      '정확히 12칸을 밝히고 모두 같은 직사각형 테두리 위에 있으면 클리어입니다. 12칸을 넘으면 실패합니다'
    ],
    ar: [
      'تتناثر خلايا على اللوحة، ومنها ١٢ خلية بالضبط ترسم محيط مستطيل',
      'أضئ الخلايا لإكمال ذلك المحيط',
      'اجتز بإضاءة ١٢ خلية بالضبط كلها على محيط مستطيل واحد؛ وتجاوز ١٢ يعني الفشل'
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
    ],
    it: [
      'Il tabellone è 3×3 / 4×4 / 5×5 a seconda della difficoltà: ogni tocco ruota quel componente di 90° in senso orario',
      'La corrente entra dal bordo sinistro della casella in alto a sinistra; l’obiettivo è portarla fino alla casella in basso a destra',
      'Si supera quando la corrente arriva in basso a destra ed esce verso destra; finite le mosse senza collegare, hai perso'
    ],
    pt: [
      'O tabuleiro de componentes varia com a dificuldade: 3×3 / 4×4 / 5×5; um toque gira a peça 90° no sentido horário',
      'A energia entra pela esquerda da casa de cima à esquerda; o objetivo é levar a corrente até a casa de baixo à direita',
      'Conclua levando a corrente até a casa de baixo à direita e saindo para a direita; se as jogadas acabarem sem ligar, você falha'
    ],
    ru: [
      'Поле элементов в зависимости от сложности 3×3 / 4×4 / 5×5; нажатие поворачивает элемент на 90° по часовой стрелке',
      'Ток входит слева в левую верхнюю клетку, а цель — довести его до правой нижней клетки',
      'Чтобы пройти, ток должен дойти до правой нижней клетки и выйти вправо; кончились ходы, а цепи нет — проигрыш'
    ],
    ja: [
      '部品の盤面はレベルによって 3×3 / 4×4 / 5×5 です。タップするとその部品が時計回りに 90° 回ります',
      '電源は左上のマスの左側から入ります。目標は、電流を右下のマスまで通すことです',
      '電流が右下のマスに届き、しかも右へ出て行けばクリアです。手数を使い切ってもつながらなければ失敗になります'
    ],
    ko: [
      '부품판은 난이도에 따라 3×3 / 4×4 / 5×5이며, 한 번 누르면 그 부품이 시계 방향으로 90° 회전합니다',
      '전원은 왼쪽 위 칸의 왼쪽에서 들어오며, 목표는 전류를 오른쪽 아래 칸까지 통하게 하는 것입니다',
      '전류가 오른쪽 아래 칸에 닿아 오른쪽으로 빠져나가면 클리어입니다. 수를 다 쓰고도 연결하지 못하면 실패합니다'
    ],
    ar: [
      'لوحة المكونات ٣×٣ / ٤×٤ / ٥×٥ حسب الصعوبة — كل ضغطة تدير المكوّن ٩٠° في اتجاه عقارب الساعة',
      'يدخل التيار من الحافة اليسرى لخلية أعلى اليسار، وهدفك أن تنقله إلى خلية أسفل اليمين',
      'اجتز عندما يبلغ التيار خلية أسفل اليمين ويخرج نحو اليمين؛ ونفاد الحركات دون التوصيل يعني الفشل'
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
    ],
    it: [
      'Un labirinto 9×9 con un unico percorso possibile',
      'Scorri lo schermo o usa i tasti freccia per muovere la pallina; contro il muro resti fermo',
      'Raggiungi l’uscita in basso a destra per superarlo; superato il limite di mosse hai perso'
    ],
    pt: [
      'Um labirinto 9×9 com um único caminho',
      'Deslize na tela ou use as setas para mover a bolinha; bater na parede não move',
      'Conclua chegando à saída de baixo à direita; passar do limite de jogadas é falha'
    ],
    ru: [
      'Лабиринт 9×9, в нём ровно один путь',
      'Веди шар свайпом или стрелками; в стену упёрся — стоишь на месте',
      'Чтобы пройти, дойди до выхода в правом нижнем углу; превысишь лимит ходов — проигрыш'
    ],
    ja: [
      '9×9 の迷路で、通り抜けられる道は 1 本だけです',
      '画面をスワイプするか方向キーで球を動かします。壁にぶつかるとその場で止まります',
      '右下の出口に着けばクリアです。手数が上限を超えると失敗になります'
    ],
    ko: [
      '9×9 미로로, 통로는 단 하나뿐입니다',
      '화면을 밀거나 방향키로 공을 움직이며, 벽에 부딪히면 제자리에 있습니다',
      '오른쪽 아래 출구에 도착하면 클리어입니다. 수가 상한을 넘으면 실패합니다'
    ],
    ar: [
      'متاهة ٩×٩ لها مسار واحد فقط',
      'اسحب الشاشة أو استخدم مفاتيح الأسهم لتحريك الكرة؛ والجدار يوقفك في مكانك',
      'ابلغ مخرج أسفل اليمين لتجتاز؛ وتجاوز حد الحركات يعني الفشل'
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
    ],
    it: [
      'Un tabellone 6×6 di tessere colorate, con partenza casuale',
      'Puoi entrare solo in una tessera vicina «dello stesso colore di quella su cui sei» — a ogni passo il colore di riferimento diventa quello appena calpestato',
      'Calpesta l’uscita 🏁 per superarlo; superato il limite di mosse hai perso'
    ],
    pt: [
      'Um tabuleiro 6×6 de ladrilhos coloridos, com início aleatório',
      'Só pode entrar em casa vizinha (cima/baixo/esquerda/direita) «da mesma cor que a de baixo dos pés» — a cada passo a cor de referência vira a da casa nova',
      'Conclua pisando no 🏁; passar do limite de jogadas é falha'
    ],
    ru: [
      'Поле цветных плиток 6×6, старт случайный',
      'Можно шагать только на соседнюю по горизонтали или вертикали плитку «того же цвета, что под тобой» — с каждым шагом цвет-образец становится цветом новой плитки',
      'Чтобы пройти, наступи на финиш 🏁; превысишь лимит ходов — проигрыш'
    ],
    ja: [
      '6×6 のカラータイルの盤面で、スタート位置はランダムです',
      '上下左右の隣り合うタイルのうち、「今いるタイルと同じ色」のものにしか進めません。1 歩ごとに、色の基準は新しく踏んだタイルへ変わります',
      '終点の 🏁 に乗ればクリアです。手数が上限を超えると失敗になります'
    ],
    ko: [
      '6×6 색 타일판이며, 시작점은 무작위입니다',
      '\'발밑과 같은 색\'인 상하좌우 이웃 타일로만 갈 수 있고, 한 수 옮길 때마다 색 기준이 새로 밟은 칸으로 바뀝니다',
      '🏁 종점을 밟으면 클리어입니다. 수가 상한을 넘으면 실패합니다'
    ],
    ar: [
      'لوحة بلاط ملوّن ٦×٦ ونقطة بداية عشوائية',
      'لا يجوز الدخول إلا إلى بلاطة مجاورة «بلون البلاطة التي تقف عليها»، واللون المرجعي يتغير مع كل خطوة إلى البلاطة الجديدة',
      'اجتز بالوصول إلى 🏁؛ وتجاوز حد الحركات يعني الفشل'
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
    ],
    it: [
      'Un labirinto 7×7, con la garanzia che una strada esista',
      'In basso corre un nastro di istruzioni con la bussola: tocchi «un passo» e vai nella direzione che mostra in quel momento, e anche contro il muro il passo lo perdi',
      'Tocca ⇄ per invertire tutto il nastro (serve a districarti, non costa mosse); raggiungi l’uscita in basso a destra per superarlo, oppure esaurisci le mosse e hai perso'
    ],
    pt: [
      'Um labirinto 7×7 que sempre tem caminho',
      'Embaixo há uma fita de comandos de bússola: toque «andar um» e você anda na direção do comando atual — bater na parede também gasta uma jogada',
      'Toque ⇄ para inverter a fita inteira (para corrigir a rota, sem gastar jogadas); conclua chegando à saída de baixo à direita; se as jogadas acabarem, você falha'
    ],
    ru: [
      'Лабиринт 7×7, проходимость гарантирована',
      'Внизу лента-компас: жмёшь «шаг» — идёшь в направлении текущей команды; упёрся в стену — ход всё равно сгорел',
      'Нажатие ⇄ разворачивает всю ленту (чтобы распутать — ходы не тратятся); дойди до выхода в правом нижнем углу, чтобы пройти, или останься без ходов и проиграй'
    ],
    ja: [
      '7×7 の迷路で、必ず通れる道が用意されています',
      '画面の下に方位の指令帯があります。「1 歩進む」をタップすると、今の指令が示す方向へ進みます。壁にぶつかっても 1 歩は消費します',
      '⇄ をタップすると指令帯全体を反転できます（整理用で、手数は減りません）。右下の出口に着けばクリアです。手数が尽きると失敗になります'
    ],
    ko: [
      '7×7 미로로, 길이 있음이 보장됩니다',
      '아래쪽에 나침반 지시 띠가 있습니다: \'한 수\'를 누르면 현재 지시 방향으로 이동하며, 벽에 부딪혀도 수는 소모됩니다',
      '⇄를 누르면 지시 띠 전체를 뒤집을 수 있습니다(오류를 풀 때 쓰며 수는 들지 않습니다). 오른쪽 아래 출구에 도착하면 클리어이고, 수를 다 쓰면 실패합니다'
    ],
    ar: [
      'متاهة ٧×٧ مضمون وجود طريق فيها',
      'يمتد في الأسفل شريط أوامر كالبوصلة: اضغط «خطوة» لتتحرك في الاتجاه المعروض الآن، والاصطدام بجدار يأكل الخطوة أيضًا',
      'اضغط ⇄ لعكس الشريط كله (لتصحيح المسار — بلا خسارة خطوات)؛ ابلغ مخرج أسفل اليمين لتجتاز، ونفاد الخطوات يعني الفشل'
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
    ],
    it: [
      'Lo sviluppo piano di un cubo, con le sei facce appaiate',
      'Tocca le caselle per far scorrere la lettera tra A / B / C e metti la lettera giusta in ogni casella',
      'Tutte giuste per passare la manche; le manche dipendono dalla difficoltà (4 / 6 / 8), superane circa il 70% per vincere'
    ],
    pt: [
      'A planificação de um cubo, com as seis faces em três pares',
      'Toque uma casa para alternar A / B / C e coloque as letras-pares nas casas certas',
      'Conclua acertando tudo; os níveis variam com a dificuldade (4 / 6 / 8), e passar cerca de setenta por cento é concluir'
    ],
    ru: [
      'Развёртка куба, шесть граней попарно совпадают',
      'Нажимай клетку, чтобы переключать A / B / C, и расставь парные буквы в нужные клетки',
      'Раунд засчитывается, если всё расставлено верно; число раундов зависит от сложности (4 / 6 / 8), для общего прохождения пройди около 70%'
    ],
    ja: [
      '立方体の展開図で、6 つの面が 2 つずつ対になっています',
      'マスをタップすると A / B / C が順に切り替わるので、対になる文字を正しいマスに入れます',
      'すべて正しく置けば 1 関クリアです。関数はレベルによって変わります（4 / 6 / 8 関）。約 70%クリアすれば達成です'
    ],
    ko: [
      '정육면체의 전개도가 있고, 여섯 면이 둘씩 짝을 이룹니다',
      '칸을 눌러 A / B / C를 순환시키며, 짝이 맞는 글자를 올바른 칸에 놓습니다',
      '모두 바르게 놓으면 한 판 통과입니다. 레벨 수는 난이도에 따라 다르며(4 / 6 / 8레벨), 약 70%를 통과하면 클리어입니다'
    ],
    ar: [
      'مكعب مفتوح على مستوٍ، ووجوهه الستة مقترنة أزواجًا',
      'اضغط الخلية للتبديل بين A / B / C، وضع الحرف الصحيح في الخلية الصحيحة',
      'رتّب كل شيء صحيحًا لتمرّ الجولة؛ وعدد الجولات حسب الصعوبة (٤ / ٦ / ٨)، واجتز نحو ٧٠ في المئة منها لتنجح'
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
    ],
    it: [
      'A è la ruota motrice e il suo verso è dato; B è quella che devi giudicare',
      'Guarda se tra A e B c’è un «ingranaggio» (denti a contatto diretto) o una «cinghia»',
      'Regola: ingranaggio gira al contrario, cinghia nello stesso verso; completa tutte le domande del livello (8 in Normale) per superarlo, con 3 errori hai perso'
    ],
    pt: [
      'A é a roda motriz e o sentido dela já está dado; B é a que você deve julgar',
      'Veja se A e B estão «engrenadas» (dentes encaixados) ou «ligadas por correia»',
      'Regra de bolso: engrenagem inverte, correia mantém; conclua terminando as questões desta dificuldade (Normal: 8); 3 erros e você falha'
    ],
    ru: [
      'A — ведущая шестерня, её направление дано; B — та, которую надо определить',
      'Смотри, A и B «в зацеплении» (зубья соприкасаются) или «соединены ремнём»',
      'Правило: в зацеплении — в противоположные стороны, через ремень — в одну; чтобы пройти, пройди все вопросы этого уровня (на обычном — 8), 3 ошибки — и ты проиграл'
    ],
    ja: [
      'A が原動輪で、回る向きはすでに分かっています。B が判断する側の歯車です',
      'A と B の間が「かみ合い」（歯車が直接かみ合う）なのか「ベルト連結」なのかを見ます',
      '決まりは：かみ合いは逆回り、ベルトは同じ回りです。このレベルの問題数（ノーマルは 8 問）をすべて通せば達成です。3 問間違えると失敗になります'
    ],
    ko: [
      'A는 구동 기어로 회전 방향이 주어져 있고, B는 판단해야 할 기어입니다',
      'A와 B가 \'맞물림\'(기어가 직접 맞닿음)인지 \'벨트 연결\'인지 봅니다',
      '요령: 맞물림은 반대 방향, 벨트는 같은 방향입니다. 이 난이도의 문제 수(보통 8문제)를 모두 통과하면 클리어이며, 3문제를 틀리면 실패합니다'
    ],
    ar: [
      'الترس A هو المحرّك واتجاه دورانه معطى؛ والترس B هو الذي تحكم عليه',
      'انظر هل الترسان A و B «متشابكان» مباشرة أم متصلان بحزام',
      'القاعدة: التشابك يعكس الاتجاه، والحزام يحفظه؛ أكمل أسئلة هذا المستوى (٨ في العادي) لتجتاز، و٣ إجابات خاطئة تعني الفشل'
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
    ],
    it: [
      'Compaiono una casella di partenza e una serie di istruzioni di spostamento (quante caselle su / giù / a sinistra / a destra)',
      'Esegui la serie a mente e calcola in quale casella finisci',
      'Tocca quella casella; il numero di domande cambia con la difficoltà (6 in Normale), circa sette giuste su dieci per superarlo'
    ],
    pt: [
      'A tela dá um ponto de partida e uma sequência de comandos de deslocamento (quantas casas para cima/baixo/esquerda/direita)',
      'Execute a sequência na cabeça e descubra em qual casa você termina',
      'Toque essa casa; o número de questões varia com a dificuldade (Normal: 6); acerte cerca de setenta por cento para concluir'
    ],
    ru: [
      'Даётся стартовая клетка и цепочка смещений (сколько шагов вверх/вниз/влево/вправо)',
      'Прокрути эту цепочку в голове и вычисли, в какой клетке окажешься',
      'Нажми эту клетку; число вопросов зависит от сложности (на обычном — 6), чтобы пройти, нужно около 70% верных'
    ],
    ja: [
      '起点のマスと、移動の指令がまとめて表示されます（上/下/左/右にそれぞれ何歩か）',
      '頭の中でこの指令を実行して、最後にどのマスへ落ちるかを求めます',
      'そのマスをタップします。問題数はレベルによって変わります（ノーマルは 6 問）。約 70%正解すればクリアです'
    ],
    ko: [
      '화면에 시작 칸과 이동 지시가 나옵니다(위/아래/왼쪽/오른쪽으로 각각 몇 칸)',
      '그 지시를 머릿속에서 실행해, 마지막에 어느 칸에 놓이는지 계산합니다',
      '그 칸을 누릅니다. 문제 수는 난이도에 따라 달라지며(보통 6문제), 약 70%를 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر خلية بداية وسلسلة إزاحات — كذا خطوة أعلى أو أسفل أو يمينًا أو يسارًا',
      'نفّذ هذه الخطوات ذهنيًا لتحدد الخلية الأخيرة',
      'اضغط تلك الخلية؛ وعدد الأسئلة يتغير مع الصعوبة (٦ في العادي)، واجتز بنحو سبع إجابات صحيحة من عشر'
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
    ],
    it: [
      '16 tessere colorate stanno in disordine in una griglia',
      'Tocca due caselle per scambiarle di posto',
      'Metti le tessere in un arcobaleno strettamente crescente per tonalità entro il limite di mosse (27 Facile / 18 Normale / 15 Difficile)'
    ],
    pt: [
      '16 blocos de cor estão embaralhados numa moldura',
      'Toque duas casas para trocá-las de lugar',
      'Conclua ordenando os blocos por matiz num arco-íris estritamente crescente dentro do limite de jogadas (Fácil 27 jogadas / Normal 18 / Difícil 15)'
    ],
    ru: [
      '16 цветных плиток стоят в сетке вперемешку',
      'Нажми две клетки — их содержимое поменяется местами',
      'Чтобы пройти, выстрой плитки в строго возрастающую радугу по оттенку в пределах лимита ходов (27 на простом / 18 на обычном / 15 на сложном)'
    ],
    ja: [
      '16 個の色タイルが、1 つのマスの中にバラバラに並んでいます',
      'マスを 2 つタップすると、その中身を入れ替えられます',
      '手数の上限内に、色タイルを色相の順で厳密に増えていく虹の並びにすればクリアです（イージー 27 手 / ノーマル 18 手 / ハード 15 手）'
    ],
    ko: [
      '16개의 색 블록이 한 칸 안에 뒤섞여 있습니다',
      '두 칸을 누르면 서로 자리가 바뀝니다',
      '정해진 수 안에 색 블록을 색상 기준으로 엄격히 증가하는 무지개로 정렬하면 클리어입니다(쉬움 27수 / 보통 18 / 어려움 15)'
    ],
    ar: [
      '١٦ بلاطة لون موزّعة بعشوائية في الشبكة',
      'اضغط خليتين لتبديل محتواهما',
      'رتّبها في قوس قزح تصاعدي صارم بحسب درجة اللون في حدود الحركات (٢٧ سهل، ١٨ عادي، ١٥ صعب) لتجتاز'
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
    ],
    it: [
      'Diversi pezzi a incastro si tengono a vicenda, premuti insieme',
      'Puoi sfilare solo il pezzo che nessun altro sta premendo',
      'Sfila tutti i pezzi entro il budget di mosse per superarlo (12 mosse Facile / 8 Normale / 6 Difficile)'
    ],
    pt: [
      'Várias peças de encaixe se prendem umas nas outras, todas prensadas juntas',
      'Só se pode tirar a peça que «não está sendo pressionada» por outra',
      'Conclua tirando todas dentro do orçamento de jogadas (Fácil 12 / Normal 8 / Difícil 6)'
    ],
    ru: [
      'Несколько деталей сцеплены друг с другом и прижаты вместе',
      'Вытаскивать можно только ту деталь, «на которую ничего не давит»',
      'Чтобы пройти, вытащи все детали в пределах бюджета ходов (12 на простом / 8 на обычном / 6 на сложном)'
    ],
    ja: [
      'いくつかの部品が互いにかみ合って、押し合っています',
      '「ほかに押さえられていない」部品からしか引き抜けません',
      '手数の範囲内にすべて引き抜けばクリアです（イージー 12 手 / ノーマル 8 手 / ハード 6 手）'
    ],
    ko: [
      '여러 조각이 서로 물려 눌려 있습니다',
      '\'다른 것에 눌리지 않은\' 조각만 먼저 빼낼 수 있습니다',
      '정해진 수 안에 모두 빼내면 클리어입니다(쉬움 12수 / 보통 8 / 어려움 6)'
    ],
    ar: [
      'عدة قطع متشابكة تتعشّق معًا',
      'لا يجوز إلا سحب القطعة التي لا يضغط عليها غيرها',
      'اسحب كل القطع في حدود ميزانية الحركات لتجتاز (١٢ سهل، ٨ عادي، ٦ صعب)'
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
    ],
    it: [
      'Sul tabellone stanno specchi e due raggi laser',
      'Tocca uno specchio per farlo ruotare e piega ciascun raggio nel suo ricevitore (／ destra→su, su→destra; ＼ destra→giù, giù→destra)',
      'Accendi tutti i ricevitori entro 14 mosse per superarlo'
    ],
    pt: [
      'No tabuleiro há espelhos e dois feixes de laser',
      'Toque um espelho para girá-lo e desviar o laser para o sensor certo (／ direita→cima, cima→direita; ＼ direita→baixo, baixo→direita)',
      'Conclua acendendo todos os sensores em até 14 jogadas'
    ],
    ru: [
      'На доске стоят зеркала и два лазерных луча',
      'Нажимай зеркала, чтобы поворачивать их и заводить каждый луч в свой приёмник (／ право→вверх, вверх→вправо; ＼ право→вниз, вниз→вправо)',
      'Чтобы пройти, зажги все приёмники за 14 ходов'
    ],
    ja: [
      '盤面に鏡と 2 本のレーザーが置かれています',
      '鏡をタップして回し、レーザーをそれぞれの受光部へ曲げて入れます（／ は右→上、上→右。＼ は右→下、下→右です）',
      '14 手以内にすべての受光部を点灯すればクリアです'
    ],
    ko: [
      '보드 위에 거울과 두 줄기 레이저가 놓여 있습니다',
      '거울을 눌러 회전시켜, 레이저를 각자의 수신기로 꺾어 넣습니다(／ 오른쪽→위, 위→오른쪽; ＼ 오른쪽→아래, 아래→오른쪽)',
      '14수 안에 모든 수신기를 밝히면 클리어입니다'
    ],
    ar: [
      'مرايا وحزمان ليزريان على اللوحة',
      'اضغط المرآة لتدويرها وتوجيه كل حزمة إلى مستقبلها (／ يحوّل اليمين → أعلى والأعلى → يمين؛ ＼ يحوّل اليمين → أسفل والأسفل → يمين)',
      'أضئ كل المستقبلات خلال ١٤ حركة لتجتاز'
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
    ],
    it: [
      'In questa versione il percorso è più lungo e tortuoso: servono sei specchi per guidare due raggi',
      'Tocca gli specchi per ruotarli e piega entrambi i raggi nei ricevitori',
      'Accendi tutti i ricevitori entro 18 mosse per superarlo'
    ],
    pt: [
      'Nesta versão o caminho da luz é mais longo e tortuoso: são seis espelhos para guiar dois feixes',
      'Toque os espelhos para girá-los e desviar os dois lasers para os sensores',
      'Conclua acendendo todos os sensores em até 18 jogadas'
    ],
    ru: [
      'В этой версии путь света длиннее и извилистее — нужно провести два луча через шесть зеркал',
      'Нажимай зеркала и поворачивай их, загоняя оба луча в приёмники',
      'Чтобы пройти, зажги все приёмники за 18 ходов'
    ],
    ja: [
      'この版は光の道がより長く入り組んでいて、6 枚の鏡で 2 本の光を導きます',
      '鏡をタップして回し、2 本のレーザーをどちらも受光部へ曲げて入れます',
      '18 手以内にすべての受光部を点灯すればクリアです'
    ],
    ko: [
      '이 버전은 광로가 더 길고 복잡하며, 거울 여섯 개로 두 줄기 빛을 이끌어야 합니다',
      '거울을 눌러 회전시키며, 두 레이저를 모두 수신기로 꺾어 넣습니다',
      '18수 안에 모든 수신기를 밝히면 클리어입니다'
    ],
    ar: [
      'هذه النسخة أطول وأكثر التواءً — ست مرايا توجّه حزمتين',
      'اضغط المرايا لتدويرها وثني الحزمتين إلى مستقبليهما',
      'أضئ كل المستقبلات خلال ١٨ حركة لتجتاز'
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
    ],
    it: [
      'Prima si illuminano alcuni luoghi (emoji) sulla griglia 3×3: memorizza dove sono, poi svaniscono',
      'Poi la domanda chiede «da A verso quale direzione si va per arrivare a B»',
      'Tocca quella direzione a memoria'
    ],
    pt: [
      'A tela mostra alguns lugares (emoji) no tabuleiro de nove casas; memorize e eles somem',
      'Depois a questão pergunta «de A até B, para que lado ir»',
      'Toque essa direção de memória'
    ],
    ru: [
      'Сначала на сетке 3×3 подсвечиваются несколько мест (эмодзи) — запомни их, потом они исчезнут',
      'Затем спросят: «в какую сторону идти от A до B»',
      'По памяти нажми эту сторону'
    ],
    ja: [
      'まずいくつかの地点（絵文字）が 3×3 のマスに点灯します。覚えたあと、それらは消えます',
      'そのあと「A から B へ行くにはどの方向か」を聞かれます',
      '記憶を頼りに、その方向をタップします'
    ],
    ko: [
      '화면에 3×3 칸 위의 몇몇 지점(emoji)이 밝아지고, 외우면 사라집니다',
      '그다음 \'A에서 B로 가려면 어느 방향인가\'를 묻습니다',
      '기억으로 그 방향을 누릅니다'
    ],
    ar: [
      'تضيء عدة معالم (emoji) على شبكة ٣ في ٣ — احفظ مواقعها ثم تختفي',
      'ثم يُسأل: في أي اتجاه تسير من A إلى B؟',
      'اضغط ذلك الاتجاه من الذاكرة'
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
    ],
    it: [
      'A sinistra c’è una figura, a destra un’altra',
      'Decidi se quella a destra è una «pura rotazione» di quella a sinistra oppure è stata specchiata di nascosto',
      'In Normale: almeno 8 risposte giuste su 10 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'À esquerda há um conjunto de figuras; à direita, outro',
      'Julgue se o da direita é uma «rotação pura» do da esquerda ou se foi espelhado escondido',
      'No Normal: acerte pelo menos 8 de 10 questões para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Слева одна фигура, справа другая',
      'Реши, правая — это «чистый поворот» левой или её потихоньку отразили',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 8 из 10; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '左に図形が 1 つ、右にもう 1 つあります',
      '右側が左側の「純粋な回転」なのか、こっそり鏡像にされたものかを判断します',
      'ノーマル：10 問中 8 問以上正解すればクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '왼쪽에 도형 한 묶음, 오른쪽에 또 다른 묶음이 있습니다',
      '오른쪽이 왼쪽을 \'순수하게 회전\'한 것인지, 몰래 뒤집힌 것인지 판단합니다',
      '보통: 10문제 중 8문제 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'شكل على اليسار وآخر على اليمين',
      'حدّد هل الشكل الأيمن «دوران صافٍ» للشكل الأيسر أم أنه انعكس سرًّا',
      'المستوى العادي: اجتز بـ ٨ إجابات صحيحة على الأقل من ١٠؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Una figura a sinistra, una a destra',
      'Decidi se quella a destra è un vero riflesso a specchio di quella a sinistra, ribaltata lungo l’asse',
      'In Normale: almeno 8 risposte giuste su 10 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Uma figura à esquerda, outra à direita',
      'Julgue se a da direita é o espelho verdadeiro da da esquerda, refletida no eixo central',
      'No Normal: acerte pelo menos 8 de 10 questões para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Слева фигура, справа фигура',
      'Реши, правая — настоящий зеркальный оттиск левой, отражённый относительно оси',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 8 из 10; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '左に図形が 1 つ、右に図形が 1 つあります',
      '右が、左を中軸で折り返した本当の鏡像かどうかを判断します',
      'ノーマル：10 問中 8 問以上正解すればクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '왼쪽에 도형 하나, 오른쪽에 도형 하나가 있습니다',
      '오른쪽이 왼쪽을 중축 기준으로 뒤집은 진짜 거울상인지 판단합니다',
      '보통: 10문제 중 8문제 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'شكل على اليسار وشكل على اليمين',
      'حدّد هل الأيمن صورة مرآة حقيقية للأيسر منعكسًا حول المحور',
      'المستوى العادي: اجتز بـ ٨ إجابات صحيحة على الأقل من ١٠؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Lo schermo è un mondo allo specchio: destra e sinistra sono scambiate',
      'Così, premendo «sinistra», in realtà vai a destra, e «destra» va a sinistra',
      'Raggiungi 🏁 per superarlo; esaurite le mosse hai perso'
    ],
    pt: [
      'A tela é um mundo no espelho — o mundo está invertido na horizontal',
      'Então apertar «esquerda» na verdade vai para a direita, e «direita» vai para a esquerda',
      'Conclua chegando ao 🏁; se as jogadas acabarem, você falha'
    ],
    ru: [
      'Экран — это мир в зеркале: лево и право перевёрнуты',
      'Поэтому жмёшь «влево» — а идёшь вправо, жмёшь «вправо» — идёшь влево',
      'Чтобы пройти, дойди до 🏁; кончились шаги — проигрыш'
    ],
    ja: [
      '画面は鏡の中の世界です。左右が反転しています',
      'そのため「左」を押すと実際には右へ、「右」を押すと実際には左へ進みます',
      '🏁 に着けばクリアです。手数が尽きると失敗になります'
    ],
    ko: [
      '화면은 거울 속 세상입니다 — 좌우가 뒤집혀 있습니다',
      '그래서 \'왼쪽\'을 눌러도 실제로는 오른쪽으로 가고, \'오른쪽\'을 눌러도 실제로는 왼쪽으로 갑니다',
      '🏁에 도착하면 클리어입니다. 수를 다 쓰면 실패합니다'
    ],
    ar: [
      'الشاشة عالم في المرآة — اليمين واليسار مقلوبان',
      'فضغط «يسار» يسير بك يمينًا فعلًا، و«يمين» يسارًا',
      'اجتز بالوصول إلى 🏁؛ ونفاد الخطوات يعني الفشل'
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
    ],
    it: [
      'Tracci una linea su uno specchio: tocchi a sinistra e la linea esce a destra',
      'Segui il contorno della forma obiettivo tratto per tratto',
      'Le manche dipendono dalla difficoltà (2 / 3 / 4): completale tutte per superarlo; esaurite le pennellate hai perso (puoi «cancellare» per tornare indietro)'
    ],
    pt: [
      'Você desenha sobre um espelho — toca à esquerda e o traço sai à direita',
      'Percorra pouco a pouco a forma-alvo',
      'Os níveis variam com a dificuldade (2 / 3 / 4); conclua desenhando tudo; se os traços acabarem, você falha (pode «apagar» para voltar atrás)'
    ],
    ru: [
      'Ты чертишь по зеркалу: нажимаешь слева, а линия появляется справа',
      'Обводи целевой контур по кусочку',
      'Число раундов зависит от сложности (2 / 3 / 4); чтобы пройти, пройди все; кончились штрихи — проигрыш (можно «стереть» и отменить)'
    ],
    ja: [
      '鏡の上をなぞっています。左をタップしても、描かれるのは右側です',
      '目標の形に沿って、少しずつ描き進めます',
      '関数はレベルによって変わります（2 / 3 / 4 関）。すべて描き終えれば達成です。ペン数が尽きると失敗になります（「消す」で取り消せます）'
    ],
    ko: [
      '거울 위에 선을 긋고 있습니다 — 왼쪽을 눌러도 그려지는 것은 오른쪽입니다',
      '목표 도형을 따라 조금씩 그려 나갑니다',
      '레벨 수는 난이도에 따라 다르며(2 / 3 / 4레벨), 끝까지 다 그리면 클리어입니다. 획을 다 쓰면 실패합니다(\'지우기\'로 되돌릴 수 있습니다)'
    ],
    ar: [
      'أنت ترسم على مرآة — تضغط يسارًا فيظهر الخط يمينًا',
      'تتبّع الشكل الهدف خطوة خطوة',
      'عدد الجولات حسب الصعوبة (٢ / ٣ / ٤)؛ أكمل كل الجولات لتجتاز؛ ونفاد الخطوط يعني الفشل (يمكنك «المسح» للتراجع)'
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
    ],
    it: [
      'In un’immagine la figura grande è una certa lettera, mentre le figure piccole che la compongono ne formano un’altra',
      'Ogni domanda chiede due cose: qual è la lettera grande? E qual è quella piccola?',
      'Una domanda conta solo se entrambe le risposte sono giuste; almeno 8 domande su 12 per superarlo (il limite di tempo dipende dalla difficoltà)'
    ],
    pt: [
      'Numa imagem, a figura grande é uma letra, e as figuras pequenas que a compõem são outra letra',
      'Responda as duas perguntas de cada questão: qual é a figura grande? qual é a pequena?',
      'Das 12 questões, só pontua a que tiver as duas respostas certas; conclua acertando pelo menos 8 (o tempo varia com a dificuldade)'
    ],
    ru: [
      'На одной картинке большой контур — одна буква, а мелкие фигуры, из которых он сложен, — другая',
      'В каждом вопросе два ответа: какая большая буква? какая мелкая?',
      'Вопрос засчитывается, только если оба ответа верны; чтобы пройти, набери 8 из 12 (лимит времени зависит от сложности)'
    ],
    ja: [
      '1 枚の画像で、大きな図形はある文字ですが、それを形づくる小さな図形は別の文字です',
      '各問、2 つとも答えます：大きな図形は何か、小さな図形は何か',
      '12 問のうち、2 問とも当たって初めてその 1 問が得点になります。8 問以上得点すればクリアです（制限時間はレベルによって変わります）'
    ],
    ko: [
      '그림 하나에서 큰 도형은 한 글자이고, 그것을 구성하는 작은 도형은 또 다른 글자입니다',
      '문제마다 두 가지를 모두 답합니다: 큰 그림은 무엇인지, 작은 그림은 무엇인지',
      '12문제에서 두 답이 모두 맞아야 그 문제가 점수로 인정됩니다. 8문제 이상 맞히면 클리어입니다(제한 시간은 난이도에 따라 다릅니다)'
    ],
    ar: [
      'في صورة واحدة: الشكل الكبير حرف، والأشكال الصغيرة المكوّنة له حرف آخر',
      'كل سؤال يطلب الاثنين: ما الحرف الكبير، وما الحرف الصغير؟',
      'لا يُحسب السؤال إلا إذا صحّت الإجابتان؛ اجتز بإحراز ٨ من ١٢ (الوقت يتوقف على الصعوبة)'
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
    ],
    it: [
      'Una griglia è stipata di caratteri tutti uguali',
      'Tra loro se n’è nascosto uno «diverso»',
      'In Normale: toccalo; almeno 8 risposte giuste su 10 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Numa casa há uma multidão de caracteres iguais bem juntos',
      'Um «caractere diferente» se misturou ali',
      'No Normal: toque nele; acerte pelo menos 8 de 10 questões para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Сетка плотно забита одинаковыми символами',
      'Среди них спрятался один «не такой» символ',
      'Обычный уровень: найди его нажатием; чтобы пройти, нужно верно ответить минимум на 8 из 10; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '1 つのマスに、同じ文字がすき間なく並んでいます',
      'その中に「違う文字」が 1 つ混ざっています',
      'ノーマル：その文字をタップします。10 問中 8 問以上正解すればクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '한 칸에 같은 글자가 빽빽하게 늘어서 있습니다',
      '그 사이에 \'다른 글자\' 하나가 섞여 있습니다',
      '보통: 그것을 눌러 찾습니다. 10문제 중 8문제 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تمتلئ الشبكة بمحارف متطابقة',
      'ويختفي بينها محرف واحد مختلف',
      'المستوى العادي: اضغطه؛ اجتز بـ ٨ إجابات صحيحة على الأقل من ١٠؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'La carta è piegata due volte, quindi vedi solo il quarto in alto a sinistra',
      'Bucherella la carta piegata',
      'Una volta aperta ogni foro si riflette in quattro: si supera se il motivo coincide esattamente con l’obiettivo; se esaurisci le mosse senza allinearlo, hai perso'
    ],
    pt: [
      'O papel foi dobrado duas vezes, então você vê só o quarto de cima à esquerda',
      'Faça furos no papel dobrado',
      'Ao desdobrar, os furos se multiplicam em quatro por espelho; conclua igualando exatamente o padrão-alvo, e se as jogadas acabarem sem casar, você falha'
    ],
    ru: [
      'Бумагу сложили дважды, так что ты видишь только левую верхнюю четверть',
      'Пробивай дырки в сложенной бумаге',
      'При развороте каждая дырка отражается в четырёх местах; чтобы пройти, совпади с целевым узором точно, а если ходы кончились, а совпадения нет — проигрыш'
    ],
    ja: [
      '紙は 2 回折られているので、見えているのは左上の 4 分の 1 だけです',
      '折った紙に穴を開けます',
      '開くと穴は鏡像になって 4 か所に増えます。目標の模様と完全に一致すればクリアです。手数を使い切っても一致しなければ失敗になります'
    ],
    ko: [
      '종이가 두 번 접혀 있어, 왼쪽 위 사분의 일만 보입니다',
      '접힌 종이에 구멍을 뚫습니다',
      '펼치면 구멍이 네 개로 대칭되어 나타납니다. 목표 그림과 완전히 같으면 클리어이고, 수를 다 쓰고도 맞추지 못하면 실패합니다'
    ],
    ar: [
      'طُويت الورقة مرتين، فأنت ترى الربع الأعلى الأيسر فقط',
      'اثقب الورقة المطوية',
      'عند فردها يتناسخ كل ثقب أربع مرات بالمرآة — طابِق النمط الهدف تمامًا لتجتاز، أو تنفد حركاتك دون ذلك فتخسر'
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
    ],
    it: [
      'Nella stanza sta un osservatore, e una freccia indica la direzione in cui guarda',
      'Rispondi dal SUO punto di vista, non dal tuo',
      'Scegli l’oggetto che rientra nel suo campo visivo; almeno 6 risposte giuste su 8 per superarlo'
    ],
    pt: [
      'Na sala está um observador, e a seta mostra para onde ele olha',
      'Escolha pela posição que ele vê, não pela sua',
      'Escolha o objeto correspondente no campo de visão dele; conclua acertando pelo menos 6 de 8'
    ],
    ru: [
      'В комнате стоит наблюдатель, стрелка показывает, куда он смотрит',
      'Отвечай с ЕГО точки зрения, а не со своей',
      'Выбери предмет, который попадает в его поле зрения; чтобы пройти, нужно верно ответить минимум на 6 из 8'
    ],
    ja: [
      '部屋に観察者が立っていて、矢印がその人の向いている方向を示します',
      '自分の視点ではなく、その人が見る向きで選びます',
      'その人の視野にある品を選びます。8 問中 6 問以上正解すればクリアです'
    ],
    ko: [
      '방 안에 관찰자가 서 있고, 화살표는 그가 향한 방향을 나타냅니다',
      '당신이 아니라 그가 보는 방위로 골라야 합니다',
      '그의 시야에 해당하는 물건을 고릅니다. 8문제 중 6문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'يقف مراقب في الغرفة، والسهم يبيّن اتجاه وجهته',
      'أجب من وجهة نظره، لا من وجهة نظرك',
      'اختر الشيء الذي يراه؛ اجتز بـ ٦ إجابات صحيحة على الأقل من ٨'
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
    ],
    it: [
      'A sinistra c’è un’immagine pixel di riferimento',
      'Tocca le caselle a destra e ricrea lo stesso disegno (toccando di nuovo cancelli)',
      'Tutte e 64 le caselle devono combaciare per superarlo; se esaurisci le mosse senza riuscirci, hai perso'
    ],
    pt: [
      'À esquerda há a imagem-alvo em pixels',
      'Toque as casas à direita para desenhar o mesmo padrão (tocar de novo apaga)',
      'Conclua com as 64 casas iguais; se as jogadas acabarem sem acertar, você falha'
    ],
    ru: [
      'Слева целевая пиксельная картинка',
      'Нажимай клетки справа и повтори узор (повторное нажатие стирает)',
      'Чтобы пройти, совпади по всем 64 клеткам; ходы кончились, а узора нет — проигрыш'
    ],
    ja: [
      '左に目標のドット絵があります',
      '右側のマスをタップして、同じ模様を描きます（もう一度タップすると消せます）',
      '64 マスすべてが一致すればクリアです。手数を使い切っても描き合わなければ失敗になります'
    ],
    ko: [
      '왼쪽에 목표 픽셀 그림이 있습니다',
      '오른쪽에서 칸을 눌러 같은 그림을 그립니다(한 번 더 누르면 지워집니다)',
      '64칸이 모두 맞으면 클리어입니다. 수를 다 쓰고도 못 그리면 실패합니다'
    ],
    ar: [
      'على اليسار صورة بكسلية مستهدفة',
      'اضغط الخلايا على اليمين لتُعيد رسمها — والضغط مرة أخرى يمحو',
      'طابِق الخلايا الـ ٦٤ كلها لتجتاز؛ أو تنفد حركاتك قبل ذلك فتخسر'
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
    ],
    it: [
      'Scegli un pezzo e tocca il tabellone per posarlo (toccando una casella già coperta lo riprendi)',
      'Le caselle grigie sono muri e non si possono usare',
      'Copri tutte le caselle vuote per superarlo; se esaurisci le mosse senza riempire tutto, hai perso'
    ],
    pt: [
      'Escolha uma peça e toque o tabuleiro para colocá-la (tocar numa casa já preenchida pega a peça de volta)',
      'As casas cinzas são parede e não aceitam peça',
      'Conclua cobrindo todas as casas vazias; se as jogadas acabarem sem cobrir, você falha'
    ],
    ru: [
      'Выбери полиомино и нажми на доску, чтобы поставить его (нажатие на уже поставленную фигуру поднимает её)',
      'Серые клетки — стены, туда не поставить',
      'Чтобы пройти, закрой все пустые клетки; ходы кончились, а пустота осталась — проигрыш'
    ],
    ja: [
      'ピースを 1 つ選び、盤面をタップして置きます（置いたマスをタップすると持ち上げられます）',
      '灰色のマスは壁なので、置けません',
      '空きマスをすべて埋めればクリアです。手数を使い切っても埋まらなければ失敗になります'
    ],
    ko: [
      '조각 하나를 골라 보드를 눌러 내려놓습니다(이미 놓은 칸을 누르면 다시 집을 수 있습니다)',
      '회색 칸은 벽이라 놓을 수 없습니다',
      '빈칸을 모두 채우면 클리어입니다. 수를 다 쓰고도 못 채우면 실패합니다'
    ],
    ar: [
      'اختر قطعة ثم اضغط اللوحة لوضعها؛ والضغط على قطعة موضوعة يعيد التقاطها',
      'الخلايا الرمادية جدران ولا تُستعمل',
      'غطِّ كل خلية فارغة لتجتاز؛ أو تنفد حركاتك قبل ذلك فتخسر'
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
    ],
    it: [
      'Vengono dati una forma originale e l’angolo di cui è ruotata la sorgente luminosa',
      'Tra 4 silhouette scegli quella che mostra «esattamente quella rotazione»',
      '6 domande: almeno 4 giuste per superarlo'
    ],
    pt: [
      'É dada uma forma original e o ângulo que a fonte de luz girou',
      'Entre 4 silhuetas, escolha a que «girou exatamente esse ângulo»',
      'Conclua acertando pelo menos 4 de 6'
    ],
    ru: [
      'Даётся исходная фигура и угол, на который повернули источник света',
      'Из 4 силуэтов выбери тот, что «повёрнут ровно на этот угол»',
      'Чтобы пройти, нужно верно ответить минимум на 4 из 6'
    ],
    ja: [
      '元の図形と、光源が回った角度が示されます',
      '4 つの影の中から、「ちょうどその角度だけ回したもの」を選びます',
      '6 問中 4 問以上正解すればクリアです'
    ],
    ko: [
      '원형 하나와, 광원이 회전한 각도가 주어집니다',
      '4개의 실루엣 중에서 \'정확히 그 각도만큼 회전한\' 것을 고릅니다',
      '6문제 중 4문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'يُعطى الشكل الأصلي وزاوية دوران مصدر الضوء',
      'اختر من بين ٤ ظلال ذاك الذي يظهر «هذا الدوران بالضبط»',
      'اجتز بـ ٤ إجابات صحيحة على الأقل من ٦'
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
    ],
    it: [
      'Compaiono in fila 4 figure a griglia',
      'Trova la regola di trasformazione tra loro (ogni passo ruota di 90°? si sposta di una casella a destra? cresce di una?)',
      'Scegli la 5ª figura; 6 domande: almeno 4 giuste per superarlo'
    ],
    pt: [
      'São dadas 4 figuras quadriculadas, uma após a outra',
      'Descubra a regra de transformação entre elas (gira 90° a cada passo? anda uma casa para a direita? fica uma casa mais comprida?)',
      'Escolha a 5ª; conclua acertando pelo menos 4 de 6'
    ],
    ru: [
      'По очереди показываются 4 сетчатые фигуры',
      'Найди закон преобразования между ними (каждый шаг поворот на 90°? сдвиг вправо на клетку? прирост на клетку?)',
      'Выбери 5-ю; чтобы пройти, нужно верно ответить минимум на 4 из 6'
    ],
    ja: [
      '4 つの方眼図が順番に出てきます',
      'それらの間の変換の規則を見つけます（1 手ごとに 90° 回る？右へ 1 マス？1 マス伸びる？）',
      '5 つ目を選びます。6 問中 4 問以上正解すればクリアです'
    ],
    ko: [
      '4개의 격자 그림이 차례로 제시됩니다',
      '그 사이의 변환 규칙을 찾습니다(매번 90° 회전? 오른쪽으로 한 칸? 한 칸 커짐?)',
      '5번째를 고릅니다. 6문제 중 4문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'تظهر ٤ أشكال شبكية بالتتابع',
      'استنتج التحول بينها — كل خطوة تدير ٩٠°؟ تنزاح يمينًا خلية؟ تطول خلية؟',
      'اختر الـ ٥؛ اجتز بـ ٤ إجابات صحيحة على الأقل من ٦'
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
    ],
    it: [
      'Qui il colore e la trama non contano',
      'Delle silhouette conta solo il contorno: scegli quella con la sagoma identica (una ruotata non vale)',
      '6 domande: almeno 4 giuste per superarlo'
    ],
    pt: [
      'A cor e o padrão dos blocos não contam',
      'A silhueta olha só o contorno — escolha a de contorno idêntico (girada não vale)',
      'Conclua acertando pelo menos 4 de 6'
    ],
    ru: [
      'Цвет и узор блоков здесь не в счёт',
      'В силуэте важен только контур — выбери тот, у которого контур точно такой же (повёрнутый не считается)',
      'Чтобы пройти, нужно верно ответить минимум на 4 из 6'
    ],
    ja: [
      'ブロックの色も模様も関係ありません',
      '影は輪郭だけを見ます。輪郭がまったく同じものを選びます（回転したものは当てはまりません）',
      '6 問中 4 問以上正解すればクリアです'
    ],
    ko: [
      '블록의 색과 무늬는 따지지 않습니다',
      '실루엣은 윤곽만 봅니다 — 윤곽이 완전히 같은 것을 고릅니다(회전한 것은 제외)',
      '6문제 중 4문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'لا يُحتسب لون القطعة ولا نقشها',
      'الظل هو الكفاف وحده — اختر ذا الكفاف المطابق تمامًا (الدوران لا يُحسب)',
      'اجتز بـ ٤ إجابات صحيحة على الأقل من ٦'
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
    ],
    it: [
      'Sullo schermo compare un motivo 4×4',
      'Decidi rispetto a quale asse è simmetrico',
      'Ogni domanda ha una sola risposta giusta; almeno 6 risposte giuste su 8 per superarlo'
    ],
    pt: [
      'Uma figura 4×4 na tela',
      'Julgue em relação a qual eixo ela é simétrica',
      'Cada questão tem só uma resposta certa; conclua acertando pelo menos 6 de 8'
    ],
    ru: [
      'На экране узор 4×4',
      'Определи, относительно какой оси он симметричен',
      'В каждом вопросе верная ось только одна; чтобы пройти, нужно верно ответить минимум на 6 из 8'
    ],
    ja: [
      '画面に 4×4 の模様が出ます',
      'どの軸について対称かを判断します',
      '各問の正解は 1 つだけです。8 問中 6 問以上正解すればクリアです'
    ],
    ko: [
      '화면에 4×4 무늬가 나옵니다',
      '그것이 어느 축에 대해 대칭인지 판단합니다',
      '문제마다 정답은 하나뿐입니다. 8문제 중 6문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'يظهر نمط ٤×٤',
      'حدّد المحور الذي يتماثل حوله',
      'لكل سؤال إجابة صحيحة واحدة فقط؛ اجتز بـ ٦ إجابات صحيحة على الأقل من ٨'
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
    ],
    it: [
      'Incastra 4 pezzi nella sagoma senza lasciare spazi',
      'Tocca un pezzo già posato per riprenderlo e riposizionarlo',
      'Copri tutto per superarlo; esaurite le 12 possibilità senza riempirla, hai perso'
    ],
    pt: [
      'Cubra a sombra sem folga usando 4 peças',
      'Toque uma peça já colocada para pegá-la e reposicionar',
      'Conclua cobrindo tudo; se as 12 chances acabarem sem cobrir, você falha'
    ],
    ru: [
      'Заполни силуэт 4 плитками без зазоров',
      'Нажатие на поставленную плитку возвращает её, чтобы поставить заново',
      'Чтобы пройти, заполни его полностью; израсходуешь 12 попыток без результата — проигрыш'
    ],
    ja: [
      '4 つのピースで、影の部分をすき間なく埋めます',
      '置いたピースをタップすると、取り戻して置き直せます',
      '埋め尽くせばクリアです。12 回のチャンスを使い切っても埋まらなければ失敗になります'
    ],
    ko: [
      '4개의 조각으로 그림자를 빈틈없이 채웁니다',
      '이미 놓은 조각을 누르면 다시 집어 되돌려 놓을 수 있습니다',
      '다 채우면 클리어입니다. 12번의 기회를 다 쓰고도 못 채우면 실패합니다'
    ],
    ar: [
      'املأ الظل بـ ٤ قطع بلا أي فراغ',
      'اضغط قطعة موضوعة لتأخذها وتعيد وضعها',
      'غطِّه كاملًا لتجتاز؛ ونفاد محاولاتك الـ ١٢ قبل ذلك يعني الفشل'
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
    ],
    it: [
      'Dimentica la forma e guarda solo «i buchi»',
      'Due figure con lo stesso numero di buchi sono topologicamente equivalenti (una si può deformare nell’altra)',
      'Il numero di domande e la soglia per superarlo cambiano con la difficoltà (circa il 70%)'
    ],
    pt: [
      'Não olhe a forma, olhe os «buracos»',
      'Duas figuras com o mesmo número de buracos são topologicamente equivalentes (dá para deformar uma na outra)',
      'O número de questões e a meta variam com a dificuldade (cerca de setenta por cento de acertos para concluir)'
    ],
    ru: [
      'Не смотри на форму — считай «дыры»',
      'Если число дыр совпадает, фигуры топологически эквивалентны (одну можно растянуть в другую)',
      'Число вопросов и порог прохождения зависят от сложности (около 70%)'
    ],
    ja: [
      '形は見ず、「穴」の数だけを見ます',
      '2 つの図の穴の数が同じなら位相的に等しいということです（互いに伸ばして移り変われます）',
      '問題数とクリア条件はレベルによって変わり、約 70%正解すれば達成です'
    ],
    ko: [
      '모양은 보지 않고 \'구멍\'만 봅니다',
      '두 그림의 구멍 수가 같으면 위상적으로 동등합니다(서로 늘려서 변형할 수 있습니다)',
      '문제 수와 클리어 기준은 난이도에 따라 달라집니다(약 70%를 맞히면 클리어입니다)'
    ],
    ar: [
      'تجاهل الشكل وعُدّ الثقوب',
      'شكلان بعدد الثقوب نفسه متكافئان طوبولوجيًا — يمكن مدّ أحدهما ليصير الآخر',
      'عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة (نحو ٧٠ في المئة)'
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
    ],
    it: [
      'Sposta l’intera pila di dischi dal piolo più a sinistra a quello più a destra',
      'Un disco grande non può mai stare sopra uno piccolo, e si sposta un disco alla volta',
      'Portato a termine lo spostamento lo superi; se 40 mosse non bastano, hai perso'
    ],
    pt: [
      'Leve a pilha inteira de discos do poste da esquerda para o da direita',
      'Disco grande não pode ficar sobre pequeno, e só se move um por vez',
      'Conclua terminando a mudança; se não terminar em 40 jogadas, você falha'
    ],
    ru: [
      'Перенеси всю стопку дисков с самого левого стержня на самый правый',
      'Большой диск нельзя класть на маленький, и за раз переносится только один',
      'Чтобы пройти, закончи перенос; если 40 ходов не хватило — проигрыш'
    ],
    ja: [
      '皿の束を、いちばん左の柱からいちばん右の柱へ移します',
      '大きな皿を小さな皿の上に置いてはいけません。一度に動かせるのは 1 枚だけです',
      '移し終えればクリアです。40 手でも終わらなければ失敗になります'
    ],
    ko: [
      '쌓인 원반 전체를 가장 왼쪽 기둥에서 가장 오른쪽 기둥으로 옮깁니다',
      '큰 원반은 작은 원반 위에 올릴 수 없고, 한 번에 하나만 옮깁니다',
      '다 옮기면 클리어입니다. 40수 안에 다 옮기지 못하면 실패합니다'
    ],
    ar: [
      'انقل رزمة الأقراص كلها من الوتد الأيسر إلى الأيمن',
      'لا يجوز وضع قرص أكبر على أصغر، وتنقل قرصًا واحدًا في المرة',
      'أكمل النقل لتجتاز؛ وإن لم تكفِ ٤٠ خطوة فأنت تخسر'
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
    ],
    it: [
      'Muovi una pallina alla volta, e una grande non può stare sopra una piccola',
      'Metti le tre palline come nel modello obiettivo',
      'Raggiunta la configurazione lo superi; se vai oltre «mosse minime + 5» hai perso'
    ],
    pt: [
      'Mova uma bola por vez, e bola grande não pode ficar sobre pequena',
      'Deixe as três bolas na configuração-alvo',
      'Conclua montando; se passar de «mínimo de jogadas + 5», você falha'
    ],
    ru: [
      'За раз переносится один шар, и большой нельзя класть на маленький',
      'Расставь три шара так, как в цели',
      'Чтобы пройти, собери цель; превысишь «минимум ходов + 5» — проигрыш'
    ],
    ja: [
      '一度に 1 つの球を動かし、大きな球を小さな球の上に置いてはいけません',
      '3 つの球を目標のとおりに並べます',
      '並べ終えればクリアです。手数が「最小手数 + 5」を超えると失敗になります'
    ],
    ko: [
      '한 번에 공 하나를 옮기며, 큰 공은 작은 공 위에 올릴 수 없습니다',
      '공 세 개를 목표 모양으로 배치합니다',
      '목표와 같으면 클리어입니다. \'최소 수 + 5\'를 넘으면 실패합니다'
    ],
    ar: [
      'حرّك كرة واحدة في المرة، ولا يجوز وضع كرة أكبر على أصغر',
      'رتّب الكرات الثلاث لتطابق الهدف',
      'طابِقه لتجتاز؛ وإن تجاوزت الحركات «الحد الأدنى + ٥» فأنت تخسر'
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
    ],
    it: [
      'Guarda una volta il percorso che si illumina, poi si spegne',
      'Partendo da 🚩 tocca il percorso casella per casella; un tocco sbagliato interrompe la linea e si ricomincia',
      'Traccia tutti e 3 i percorsi per superarlo; con 4 interruzioni hai perso'
    ],
    pt: [
      'Primeiro veja a rota que acende e depois apaga',
      'Saindo do 🚩, toque casa por casa seguindo a rota original; errar corta o traço e recomeça',
      'Conclua traçando as 3 rotas; se o traço cortar 4 vezes, você falha'
    ],
    ru: [
      'Сначала посмотри, как загорается маршрут, — потом он погаснет',
      'Стартуй от 🚩 и нажимай маршрут клетка за клеткой; ошибся — линия рвётся и начинается заново',
      'Чтобы пройти, обведи все 3 маршрута; 4 разрыва — и ты проиграл'
    ],
    ja: [
      'まず点灯するルートを一度見ます。そのあと消えます',
      '🚩 から出発し、元のルートどおりに 1 マスずつタップしていきます。間違えると線が切れて最初からやり直しです',
      '3 本のルートをすべてなぞれば達成です。4 回線が切れると失敗になります'
    ],
    ko: [
      '먼저 밝아지는 경로를 한 번 보고, 그다음 꺼집니다',
      '🚩에서 출발해 원래 경로대로 한 칸씩 누릅니다. 잘못 누르면 선이 끊겨 처음부터 다시 합니다',
      '3개의 경로를 모두 따라 그리면 클리어입니다. 4번 끊기면 실패합니다'
    ],
    ar: [
      'شاهد المسار يضيء مرة واحدة ثم ينطفئ',
      'ابدأ من 🚩 واضغط المسار خلية خلية؛ والضغطة الخاطئة تقطع الخط فتعيده',
      'تتبّع المسارات الـ ٣ كلها لتجتاز؛ و٤ قطع للخط تعني الفشل'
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
    ],
    it: [
      'Sullo schermo un robot esegue alcune azioni in sequenza',
      'Osserva l’ordine, poi tocca le stesse azioni nello stesso ordine',
      'Si supera completando le manche del proprio livello (4 / 6 / 8 a seconda della difficoltà); con 3 errori hai perso'
    ],
    pt: [
      'Na tela, um robô faz alguns movimentos em sequência',
      'Veja bem a ordem e depois toque os movimentos na mesma ordem',
      'Conclua passando os níveis desta dificuldade (4 / 6 / 8); 3 erros e você falha'
    ],
    ru: [
      'На экране робот по очереди делает несколько действий',
      'Запомни порядок и нажми те же действия в том же порядке',
      'Чтобы пройти, пройди квоту раундов этого уровня (4 / 6 / 8); 3 ошибки — и ты проиграл'
    ],
    ja: [
      '画面のロボットが、いくつかの動きを順にします',
      '順番をよく見て、同じ順番どおりにその動きをタップしていきます',
      'このレベルの規定ラウンド数（4 / 6 / 8 ラウンド）をクリアすれば達成です。3 回間違えると失敗になります'
    ],
    ko: [
      '화면에서 로봇이 동작 몇 개를 차례로 합니다',
      '순서를 잘 보고, 같은 순서로 동작을 눌러 봅니다',
      '이 난이도의 레벨 수(4 / 6 / 8레벨)를 통과하면 클리어입니다. 3번 틀리면 실패합니다'
    ],
    ar: [
      'يؤدي روبوت عدة حركات بالتتابع',
      'راقب الترتيب، ثم اضغط تلك الحركات بالترتيب نفسه',
      'اجتز حصة هذا المستوى (٤ / ٦ / ٨ جولات حسب الصعوبة)؛ ٣ أخطاء وتعني الفشل'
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
    ],
    it: [
      'Una matrice 6×6 di 0 e 1',
      'Tocca una riga per selezionarla, poi un’altra: la seconda viene messa in XOR con la prima (il rango non cambia; ripetendo lo stesso paio di righe si torna com’era)',
      'Con questo metodo calcola il rango della matrice in modulo 2; almeno 4 risposte giuste su 6 per superarlo'
    ],
    pt: [
      'Uma matriz 6×6 de 0/1',
      'Toque uma linha para selecioná-la e outra linha para somar (XOR) a primeira nela (o posto não muda; tocar as mesmas duas de novo desfaz)',
      'Descubra assim o posto da matriz em módulo 2; conclua acertando pelo menos 4 de 6'
    ],
    ru: [
      'Матрица 6×6 из 0 и 1',
      'Нажми строку, чтобы выделить её, затем другую — и вторая получит XOR с первой (ранг не меняется; те же две строки обратно — и всё вернётся)',
      'Так вычисли ранг матрицы над GF(2); чтобы пройти, нужно верно ответить минимум на 4 из 6'
    ],
    ja: [
      '6×6 の 0/1 の行列です',
      '1 行をタップして選び、もう 1 行をタップすると、後者に前者を XOR します（階数は変わりません。同じ 2 行でもう一度タップすると元に戻ります）',
      'この方法で、行列の 2 を法とする階数を求めます。6 問中 4 問以上正解すればクリアです'
    ],
    ko: [
      '6×6의 0/1 행렬입니다',
      '한 행을 눌러 선택하고 다른 행을 누르면, 뒤엣것에 앞엣것이 XOR로 더해집니다(랭크는 그대로이며, 같은 두 행을 다시 누르면 원래대로 돌아옵니다)',
      '이 방법으로 모듈로 2에서의 행렬 랭크를 구합니다. 6문제 중 4문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'مصفوفة ٦×٦ من الأصفار والآحاد (٠/١)',
      'اضغط صفًا لتحديده ثم صفًا آخر ليعمل XOR معه — لا تتغير الرتبة، وتكرار الصفين نفسهما يعيد الحال',
      'استخدم ذلك لإيجاد رتبة المصفوفة في GF(٢)؛ اجتز بـ ٤ إجابات صحيحة على الأقل من ٦'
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
    ],
    it: [
      'Tre colonne, ognuna con la propria larghezza interna e il proprio limite di altezza',
      'Un blocco entra solo dove la sua larghezza coincide esattamente con quella interna della colonna: niente sporgenze',
      'Posiziona tutti i blocchi della lista per superarlo; se una colonna si sovraccarica e crolla, hai perso'
    ],
    pt: [
      'Três postes, cada um com sua largura interna e altura máxima',
      'A largura do bloco tem de ser exatamente igual à largura interna do poste para entrar — nada de ficar pendurado na borda',
      'Conclua colocando todos os blocos da lista; se algum poste passar da altura e desequilibrar, você falha'
    ],
    ru: [
      'Три колонны, у каждой своя внутренняя ширина и предел высоты',
      'Блок влезает, только если его ширина точно равна внутренней ширине колонны — свисать краем нельзя',
      'Чтобы пройти, поставь все блоки из списка; если какая-то колонна перегружена и рухнула — проигрыш'
    ],
    ja: [
      '3 本の柱があり、それぞれ内側の幅と高さの上限が違います',
      'ブロックの幅が柱の内側の幅とまったく同じときだけ入れられます。端がはみ出して乗ることはできません',
      'リストのブロックをすべて置き終えれば達成です。どれかの柱が高さを超えて崩れると失敗になります'
    ],
    ko: [
      '기둥 세 개가 있고, 각자 안쪽 폭과 높이 제한이 있습니다',
      '블록의 폭이 기둥의 안쪽 폭과 정확히 같아야 들어갑니다 — 가장자리에 걸쳐 놓을 수 없습니다',
      '목록의 블록을 모두 놓으면 클리어입니다. 어느 기둥이든 높이를 넘겨 무너지면 실패합니다'
    ],
    ar: [
      'ثلاثة أعمدة، لكل منها عرضه الداخلي وحدّ ارتفاعه',
      'لا يدخل المكعب إلا إذا طابق عرضه العرض الداخلي للعمود تمامًا — ولا حواف معلقة',
      'ضع كل مكعبات القائمة لتجتاز؛ وإن تجاوز عمود حدّه فاختل توازنه فأنت تخسر'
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
    ],
    it: [
      'Ogni casella del tabellone ha una capacità pari al numero dei suoi vicini',
      'Un tocco aggiunge un punto luce a una casella; appena supera la capacità «esplode»: la casella si svuota e i quattro vicini guadagnano 1, e la reazione può continuare a catena',
      'Si supera con un solo tocco che fa esplodere ogni casella del tabellone; esaurite le mosse hai perso'
    ],
    pt: [
      'Cada casa do tabuleiro tem sua capacidade (igual ao número de vizinhos)',
      'Toque para somar um ponto de luz a uma casa; ao passar da capacidade ela «explode» — a casa esvazia, os quatro vizinhos ganham +1, e pode encadear',
      'Conclua fazendo, num único toque, todas as casas do tabuleiro explodirem; se as jogadas acabarem, você falha'
    ],
    ru: [
      'У каждой клетки своя ёмкость, равная числу её соседей',
      'Нажатие добавляет световую точку в клетку; как только ёмкость превышена, она «взрывается» — клетка пустеет, у четырёх соседей +1, и так может пойти цепью',
      'Чтобы пройти, одним нажатием заставь взорваться все клетки доски; кончились ходы — проигрыш'
    ],
    ja: [
      '盤面の各マスには容量があり、それはそのマスの隣の数と同じです',
      'タップすると、そのマスに光の点が 1 つ増えます。容量を超えると「爆発」し、そのマスは空になって四方の隣がそれぞれ +1 され、連鎖していきます',
      '1 回のタップで盤面のすべてのマスが爆発すれば達成です。手数が尽きると失敗になります'
    ],
    ko: [
      '보드의 칸마다 용량이 있습니다(이웃 수와 같습니다)',
      '한 번 누르면 그 칸에 광점이 하나 더해집니다. 용량을 넘으면 \'터져서\' 그 칸이 비고 사방 이웃이 각각 +1 되며, 연쇄될 수 있습니다',
      '한 번의 클릭으로 보드의 모든 칸이 터지게 하면 클리어입니다. 수를 다 쓰면 실패합니다'
    ],
    ar: [
      'لكل خلية سعة تساوي عدد جيرانها',
      'الضغطة تضيف ضوءًا إلى خلية؛ وبمجرد تجاوز السعة «تنفجر» — تفرغ الخلية ويزيد كل جار بمقدار ١، وقد يتسلسل الانفجار',
      'اجتز بضغطة واحدة تُفجّر كل خلية في اللوحة؛ ونفاد الحركات يعني الفشل'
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
    ],
    it: [
      'Un tabellone colorato 5×5',
      'Se la casella toccata confina con una dello stesso colore, sparisce insieme a tutta quella macchia',
      'Poi tutto crolla, le colonne vuote scorrono a sinistra e dall’alto scendono nuovi colori; raggiungi il punteggio obiettivo entro le mosse per superarlo'
    ],
    pt: [
      'Um tabuleiro colorido 5×5',
      'Se a casa tocada tiver vizinhos da mesma cor, ela some junto com toda aquela mancha da mesma cor',
      'Depois de sumir as peças caem, as colunas vazias vão para a esquerda e o topo recebe cores novas; conclua atingindo a pontuação-objetivo dentro das jogadas'
    ],
    ru: [
      'Цветная доска 5×5',
      'Если у нажатой клетки есть сосед того же цвета, вся эта одноцветная область исчезает',
      'После этого всё оседает, пустые столбцы сдвигаются влево, сверху падают новые цвета; чтобы пройти, набери целевой счёт за отведённые ходы'
    ],
    ja: [
      '5×5 の色の盤面です',
      'タップしたマスが四方のどれかと同じ色なら、その同じ色のつながった範囲ごと消えます',
      '消えたあとは崩れ落ち、空いた列は左へ詰まり、上から新しい色が補充されます。手数のうちに目標スコアへ達すればクリアです'
    ],
    ko: [
      '5×5 색판입니다',
      '누른 칸이 사방 이웃과 같은 색이면, 그 한 덩어리의 같은 색을 함께 지웁니다',
      '지우면 위가 내려앉고 빈 열은 왼쪽으로 밀리며 위에서 새 색이 채워집니다. 수 안에 목표 점수에 도달하면 클리어입니다'
    ],
    ar: [
      'لوحة ألوان ٥×٥',
      'إذا جاورت الخلية المضغوطة خلية بلونها نفسه، اختفت تلك الكتلة المتصلة كلها',
      'بعد الاختفاء ينزل الباقي، وتنزاح الأعمدة الفارغة يسارًا، وتأتي ألوان جديدة من الأعلى؛ ابلغ النقاط المطلوبة في حدود الحركات لتجتاز'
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
    ],
    it: [
      'Una striscia di carta viene piegata via via lungo le linee segnate (le pieghe possono cadere a metà o a un quarto)',
      'Ogni piega sovrappone gli strati di carta',
      'Quanti strati si sovrappongono nel punto segnato? Il numero di domande e la soglia per superarlo cambiano con la difficoltà (circa il 70%)'
    ],
    pt: [
      'Uma tira de papel é dobrada em sequência pelas marcas (a dobra pode ser no meio ou em um quarto)',
      'Cada dobra empilha as camadas de papel',
      'Pergunta-se quantas camadas se acumulam na marca; o número de questões e a meta variam com a dificuldade (cerca de setenta por cento de acertos)'
    ],
    ru: [
      'Полоску бумаги складывают по разметке раз за разом (сгиб может быть посередине или на четверти)',
      'Каждый сгиб удваивает слои бумаги',
      'Сколько слоёв накопилось в отмеченной точке? Число вопросов и порог прохождения зависят от сложности (около 70%)'
    ],
    ja: [
      '紙テープを、印の線に沿って順に折っていきます（折り目は真ん中か 4 分の 1 のところにあります）',
      '折るたびに紙の層が重なっていきます',
      '印のところに何層重なっているかを答えます。問題数とクリア条件はレベルによって変わり、約 70%正解すれば達成です'
    ],
    ko: [
      '종이 띠를 표시선을 따라 차례로 접습니다(접는 선은 중앙이나 사분의 일 지점일 수 있습니다)',
      '접을 때마다 종이 층이 겹겹이 쌓입니다',
      '표시된 곳에 모두 몇 겹이 쌓였는지 묻습니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다(약 70%)'
    ],
    ar: [
      'يُطوى شريط ورقي على خطوط محددة، واحدة بعد أخرى، عند المنتصف أو عند الربع',
      'كل طية تضاعف طبقات الورق',
      'قل كم طبقة عند النقطة المعلَّمة؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة (نحو ٧٠ في المئة)'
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
    ],
    it: [
      'Dei lupi travestiti da pecore si sono infilati nel recinto: una pecora 🐑 occupa 1 casella, un lupo 🐺 ne occupa 2',
      'Un tipo di domanda chiede quante caselle sono occupate; l’altro quante pecore vere ci sono',
      'In Normale: almeno 7 risposte giuste su 10 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Um lobo vestido de ovelha entrou no curral: uma ovelha 🐑 ocupa 1 casa e um lobo 🐺 ocupa 2 casas',
      'Primeiro tipo «por casas»: quantas casas no total; segundo tipo «por cabeças»: quantas ovelhas de verdade',
      'No Normal: acerte pelo menos 7 de 10 questões para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Волки в овечьих шкурах пробрались в загон: овца 🐑 занимает 1 клетку, волк 🐺 — 2',
      'Тип первый, «по клеткам»: сколько клеток занято всего; тип второй, «по головам»: сколько настоящих овец',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 7 из 10; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      'オオカミが羊の皮をかぶって群れに紛れています。羊 1 匹 🐑 は 1 マス、オオカミ 1 頭 🐺 は 2 マスを使います',
      '問題の型は 2 つあります：「マス数で」全体で何マス使ったか、そして「頭数で」本物の羊は何匹か',
      'ノーマル：10 問中 7 問以上正解すればクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '늑대가 양가죽을 쓰고 양 우리에 섞여 있습니다: 양 🐑 한 마리는 1칸, 늑대 🐺 한 마리는 2칸을 차지합니다',
      '유형 1 \'칸 수 기준\': 모두 몇 칸을 차지했는지; 유형 2 \'마릿수 기준\': 진짜 양은 몇 마리인지',
      '보통: 10문제 중 7문제 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'اختبأت الذئاب بين الخراف: كل خروف 🐑 يشغل ١ خلية، وكل ذئب 🐺 يشغل ٢ خلية',
      'نوع سؤال: كم خلية مشغولة إجمالًا؛ ونوع آخر: كم خروفًا حقيقيًا يوجد',
      'المستوى العادي: اجتز بـ ٧ إجابات صحيحة على الأقل من ١٠؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Un blocco di 5×5×5, di cui è disegnata solo la pianta del livello h (caselle nere = c’è un blocco, grigie = vuote)',
      'Devi risalire da quella pianta a quanti blocchi ci sono in questo livello',
      'In Normale: almeno 6 risposte giuste su 8 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Um bloco 5×5×5, e só se desenha a planta da camada h (casa preta tem bloco, cinza está vazia)',
      'Use essa planta para deduzir quantos blocos há nessa camada',
      'No Normal: acerte pelo menos 6 de 8 questões para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Штабель блоков 5×5×5, нарисован только план слоя h (чёрные клетки — с блоками, серые — пустые)',
      'По этому плану вычисли, сколько блоков на этом слое',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 6 из 8; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '5×5×5 のブロックの山で、第 h 層の平面図だけが描かれています（黒マスはブロックあり、灰マスは空です）',
      'この平面図から逆算して、この層にいくつブロックがあるかを求めます',
      'ノーマル：8 問中 6 問以上正解すればクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '5×5×5 블록 더미에서, h번째 층의 평면도만 그려져 있습니다(검은 칸은 블록 있음, 회색 칸은 비어 있음)',
      '이 평면도로 이 층에 블록이 모두 몇 개인지 역산합니다',
      '보통: 8문제 중 6문제 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'كومة مكعبات ٥×٥×٥، ويُرسَم الطبقة h وحدها مسقطًا أفقيًا (الخلايا السوداء فيها مكعبات، والرمادية فارغة)',
      'استنتج من هذا المسقط عدد المكعبات في هذه الطبقة',
      'المستوى العادي: اجتز بـ ٦ إجابات صحيحة على الأقل من ٨؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Un testo cifrato con lo scarto di Cesare: ogni lettera è stata spostata di k posizioni',
      'Della chiave si vedono solo alcune lettere, il resto va dedotto da quattro parole candidate',
      'Ricava la parola originale; il numero di domande e la soglia per superarlo cambiano con la difficoltà (circa il 70%)'
    ],
    pt: [
      'Um texto cifrado com deslocamento de César — cada letra foi deslocada k posições',
      'Só algumas posições da chave aparecem; o resto você deduz pelas quatro palavras candidatas',
      'Descubra a palavra original; o número de questões e a meta variam com a dificuldade (cerca de setenta por cento para concluir)'
    ],
    ru: [
      'Шифртекст Цезаря: каждая буква сдвинута на k позиций',
      'Ключ раскрыт лишь частично — остальное выводится из четырёх слов-кандидатов',
      'Восстанови исходное слово; число вопросов и порог прохождения зависят от сложности (около 70%)'
    ],
    ja: [
      'シーザーシフトの暗号文です。各文字はまとめて k 文字分ずらされています',
      '鍵は数文字しか分かりません。残りは 4 つの候補語から逆算します',
      '元の単語を導きます。問題数とクリア条件はレベルによって変わり、約 70%正解すれば達成です'
    ],
    ko: [
      '카이사르 시프트 암호문입니다 — 모든 글자가 일괄적으로 k칸 밀려 있습니다',
      '키는 몇 글자만 드러나 있고, 나머지는 후보 단어 네 개로 역추론합니다',
      '원래 단어를 밝혀냅니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다(약 70%를 맞히면 클리어입니다)'
    ],
    ar: [
      'نص مشفّر بإزاحة قيصر — كل حرف مُزاح k موضعًا',
      'لا يُكشف من المفتاح إلا بعض الحروف — استعد الباقي بالاستنتاج من أربع كلمات مرشحة',
      'استعد الكلمة الأصلية؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة (نحو ٧٠ في المئة)'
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
    ],
    it: [
      'Una serie di frecce lampeggia in ordine',
      'Ritoccale a memoria nell’ordine originale',
      '5 manche in tutto, con lunghezza da 3 a 7; un tocco sbagliato fa fallire quella manche e passi alla successiva (i replay non costano nulla)'
    ],
    pt: [
      'Uma sequência de setas pisca uma após a outra',
      'Toque-as de volta na ordem original, de memória',
      'São 5 níveis, com comprimento de 3 até 7; errar derruba o nível na hora e avança automaticamente para o próximo (repetir não desconta)'
    ],
    ru: [
      'По очереди мелькают стрелки',
      'По памяти нажми их в исходном порядке',
      'Всего 5 раундов, длина растёт с 3 до 7; ошибся — раунд провален и сразу идёт следующий (просмотр повторно ничего не стоит)'
    ],
    ja: [
      '矢印が順番に次々と光ります',
      '記憶を頼りに、元の順番どおりにタップして戻します',
      '全 5 関で、長さは 3 から 7 まで増えます。1 関で間違えるとその関は失敗で、自動で次の関へ進みます（再生には減点がありません）'
    ],
    ko: [
      '화살표가 차례로 번쩍이며 나옵니다',
      '기억으로 원래 순서대로 다시 누릅니다',
      '총 5레벨이며, 길이는 3에서 7까지 늘어납니다. 틀리면 그 레벨은 실패하고 자동으로 다음 레벨로 넘어갑니다(다시 보기는 감점이 없습니다)'
    ],
    ar: [
      'تلمع سلسلة من الأسهم بالترتيب',
      'اضغطها مرة أخرى بالترتيب الأصلي من الذاكرة',
      '٥ جولات، يزداد طولها من ٣ إلى ٧؛ ضغطة خاطئة تُفشل الجولة وتنقلك للتالية (الإعادة بلا خسارة)'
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
    ],
    it: [
      'In una matrice di simboli 4×4 sono mescolati due tipi di simbolo',
      'Conta quanti ce ne sono del tipo bersaglio, contro il tempo',
      'I distrattori crescono man mano; il numero di domande e la soglia per superarlo cambiano con la difficoltà (circa il 70%)'
    ],
    pt: [
      'Numa matriz 4×4 de símbolos, dois tipos se misturam',
      'Conte quantos símbolos do tipo-objetivo há dentro do tempo',
      'Os distratores aumentam cada vez mais; o número de questões e a meta variam com a dificuldade (cerca de setenta por cento)'
    ],
    ru: [
      'В матрице 4×4 символов перемешаны два вида символов',
      'На время посчитай, сколько в ней символов заданного вида',
      'Помех становится всё больше; число вопросов и порог прохождения зависят от сложности (около 70%)'
    ],
    ja: [
      '4×4 の記号の行列に、2 種類の記号が混ざっています',
      '制限時間内に、目標の種類がいくつあるかを数えます',
      '妨害の要素はだんだん増えていきます。問題数とクリア条件はレベルによって変わり、約 70%正解すれば達成です'
    ],
    ko: [
      '4×4 기호 행렬에 두 종류의 기호가 섞여 있습니다',
      '제한 시간 안에 목표한 종류의 개수를 세야 합니다',
      '방해 요소가 점점 많아집니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다(약 70%)'
    ],
    ar: [
      'يختلط نوعان من الرموز في مصفوفة ٤×٤',
      'عُدّ كم من النوع الهدف قبل انتهاء الوقت',
      'يزداد عدد المشتتات كلما تقدمت؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة (نحو ٧٠ في المئة)'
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
    ],
    it: [
      'Tre villette in fila e tre animali, con una serie di indizi',
      'Presi insieme, gli indizi ammettono una sola soluzione',
      'Tocca una casella per far scorrere l’animale (🐱🐟🐦, senza ripetizioni); tutte e tre giuste per superarlo'
    ],
    pt: [
      'Três casas enfileiradas, três bichos, e o enigma dá algumas pistas',
      'Todas as pistas juntas levam a uma única resposta possível',
      'Toque uma casa para alternar o bicho (🐱🐟🐦, sem repetir); conclua acertando as três'
    ],
    ru: [
      'Три дома в ряд и три питомца, в условии несколько подсказок',
      'Все подсказки вместе дают ровно один ответ',
      'Нажимай клетку, чтобы переключать питомца (🐱🐟🐦, без повторов); чтобы пройти, заполни все три верно'
    ],
    ja: [
      '3 軒の家が並び、ペットは 3 種類です。なぞなぞに手がかりがいくつか示されます',
      'すべての手がかりを合わせると、答えは 1 通りしか導けません',
      'マスをタップするとペットが切り替わります（🐱🐟🐦、重複は不可）。3 つとも正しく埋めれば達成です'
    ],
    ko: [
      '세 채의 연립주택과 세 마리의 반려동물, 수수께끼에 단서가 몇 개 주어집니다',
      '모든 단서를 합치면 정답은 하나로만 확정됩니다',
      '칸을 눌러 반려동물을 순환시킵니다(🐱🐟🐦, 중복 불가). 세 항목을 모두 맞히면 클리어입니다'
    ],
    ar: [
      'ثلاثة بيوت متجاورة وثلاثة أنواع من الحيوانات، مع جملة تلميحات',
      'مجموع التلميحات لا يحتمل إلا ترتيبًا واحدًا',
      'اضغط الخلية للتبديل بين الحيوانات (🐱🐟🐦، بلا تكرار)؛ املأ الثلاثة صحيحًا لتجتاز'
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
    ],
    it: [
      'Cinque fatti nella colonna di sinistra, le loro cinque risposte in disordine a destra',
      'Tocca uno per lato e l’abbinamento è fatto: se è corretto l’accoppiata diventa verde',
      'Unisci tutte e 5 le coppie per superarlo; con 3 errori hai perso'
    ],
    pt: [
      'Na coluna da esquerda, 5 fatos; na da direita, 5 respostas (já embaralhadas)',
      'Toque uma de cada lado para fazer uma ligação; se estiver certa, ela fica verde',
      'Conclua ligando todos os 5 pares; 3 falhas e você perde'
    ],
    ru: [
      'Слева 5 фактов, справа 5 ответов (уже перемешанных)',
      'Нажми по одному с каждой стороны — пара связана; верная пара становится зелёной',
      'Чтобы пройти, свяжи все 5 пар; 3 ошибки — и ты проиграл'
    ],
    ja: [
      '左に 5 つの事実、右に 5 つの答えが（バラバラの順で）並びます',
      '左右から 1 つずつタップすると 1 組でき、正しく結ばれた組は緑になります',
      '5 組すべて結べれば達成です。3 回間違えると失敗になります'
    ],
    ko: [
      '왼쪽에 사실 5개, 오른쪽에 답 5개가 (이미 섞여) 있습니다',
      '양쪽에서 하나씩 누르면 짝이 지어지고, 맞으면 초록색으로 바뀝니다',
      '5쌍을 모두 연결하면 클리어입니다. 실수 3번이면 실패합니다'
    ],
    ar: [
      '٥ حقائق في العمود الأيسر وإجاباتها الـ ٥ في الأيمن (مبعثرة)',
      'اضغط واحدًا في كل جانب لتصلهما زوجًا، والزوج الصحيح يخضرّ',
      'اربط الأزواج الـ ٥ كلها لتجتاز؛ و٣ أخطاء تعني الفشل'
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
    ],
    it: [
      'Una catena di ingranaggi collegati uno in fila all’altro',
      'Guarda per ogni giunzione se è a ingranaggio (inverte) o a cinghia (stesso verso)',
      'Ragiona passo dopo passo e decidi il verso dell’ultimo ingranaggio; completa tutte le domande del livello (8 in Normale) per superarlo, con 3 errori hai perso'
    ],
    pt: [
      'Uma fila de engrenagens encaixadas uma na outra',
      'Veja cada conexão: engrenagem (inverte) ou correia (mantém)?',
      'Raciocine trecho por trecho até o sentido da engrenagem da ponta; conclua terminando as questões desta dificuldade (Normal: 8); 3 erros e você falha'
    ],
    ru: [
      'Цепочка шестерён, соединённых конец в конец',
      'Смотри, каждое соединение — зацепление (обратно) или ремень (в ту же сторону)',
      'Рассуждай звено за звеном и определи направление последней шестерни; чтобы пройти, пройди все вопросы уровня (на обычном — 8), 3 ошибки — и проигрыш'
    ],
    ja: [
      '歯車が一列につながっています',
      '各つなぎ目がかみ合い（逆回り）なのか、ベルト（同じ回り）なのかを見ます',
      '順に推論していき、いちばん端の歯車がどちらへ回るかを判断します。このレベルの問題数（ノーマルは 8 問）をすべて通せば達成です。3 問間違えると失敗になります'
    ],
    ko: [
      '여러 기어가 끝에서 끝으로 맞물려 있습니다',
      '연결부마다 맞물림(반대 방향)인지 벨트(같은 방향)인지 봅니다',
      '한 단계씩 추리해 끝 기어의 회전 방향을 판단합니다. 이 난이도의 문제 수(보통 8문제)를 모두 통과하면 클리어이며, 3문제를 틀리면 실패합니다'
    ],
    ar: [
      'سلسلة تروس متصلة طرفًا بطرف',
      'تحقق هل كل وصلة تشابك (فتعكس الاتجاه) أم حزام (فيبقى الاتجاه)',
      'استدل وصلة وصلة حتى تعرف اتجاه الترس الأخير؛ أكمل أسئلة هذا المستوى (٨ في العادي) لتجتاز، و٣ إجابات خاطئة تعني الفشل'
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
    ],
    it: [
      'Le forme A e B, ciascuna composta da alcune caselle di una griglia da 12',
      'Confronta quale delle due occupa più caselle',
      'Il numero di domande cambia con la difficoltà (10 in Normale); completale tutte per superarlo, con 3 errori hai perso'
    ],
    pt: [
      'As figuras A e B são montadas a partir de algumas das 12 casinhas de uma grade',
      'Compare qual delas ocupa mais casas',
      'O número de questões varia com a dificuldade (Normal: 10); conclua acertando todas; 3 erros e você falha'
    ],
    ru: [
      'Две фигуры A и B, каждая собрана из нескольких клеток сетки на 12 ячеек',
      'Сравни, какая из них занимает больше клеток',
      'Число вопросов зависит от сложности (на обычном — 10); чтобы победить, пройди все, 3 ошибки — и ты проиграл'
    ],
    ja: [
      'A、B の 2 つの図形があり、それぞれ 12 マスのうちのいくつかでできています',
      'どちらのほうが多くのマスを占めているかを比べます',
      '問題数はレベルによって変わります（ノーマルは 10 問）。すべて通せば達成です。3 問間違えると失敗になります'
    ],
    ko: [
      'A, B 두 도형이 있으며, 각각 12개 작은 칸 중 몇 칸으로 이루어져 있습니다',
      '어느 쪽이 칸을 더 많이 차지하는지 비교합니다',
      '문제 수는 난이도에 따라 달라집니다(보통 10문제). 모두 통과하면 클리어이며, 3문제를 틀리면 실패합니다'
    ],
    ar: [
      'شكلان A و B، كل منهما مركّب من بعض الخلايا في شبكة من ١٢ خلية',
      'قارن أيهما يشغل خلايا أكثر',
      'عدد الأسئلة يتغير مع الصعوبة (١٠ في العادي)؛ أكملها كلها لتفوز، و٣ إجابات خاطئة تعني الفشل'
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
    ],
    it: [
      'La griglia è una tela 5×5',
      'Tocca le caselle nell’ordine di coordinate indicato',
      'Se accendi tutti e 8 i punti in ordine si forma un rombo; con tutti i punti accesi lo superi, con 3 tocchi sbagliati hai perso'
    ],
    pt: [
      'A grade é uma tela 5×5',
      'Toque as casas na ordem das coordenadas dadas',
      'Conclua acendendo os 8 pontos em ordem — eles desenham um losango; acerte todos para concluir, e 3 erros eliminam'
    ],
    ru: [
      'Сетка — это полотно 5×5',
      'Нажимай клетки по порядку заданных координат',
      'Зажги все 8 точек по порядку — и сложится ромб; чтобы пройти, расставь их все, 3 неверных нажатия — и проигрыш'
    ],
    ja: [
      'マス目は 5×5 のキャンバスです',
      '与えられた座標の順に、1 つずつマスをタップします',
      '8 つの点をすべて順番どおりに点灯すると、ひし形になります。全部点灯できれば達成です。3 回間違えると失敗になります'
    ],
    ko: [
      '격자는 5×5 캔버스입니다',
      '주어진 좌표 순서대로 칸을 차례로 누릅니다',
      '8개의 점을 모두 순서대로 밝히면 마름모가 만들어집니다. 모두 찍으면 클리어이며, 3번 잘못 누르면 실패합니다'
    ],
    ar: [
      'الشبكة لوحة رسم ٥×٥',
      'اضغط الخلايا بترتيب الإحداثيات المعطى',
      'أضئ النقاط الـ ٨ كلها بالترتيب فيتشكل معيّن؛ ارسمها كلها لتجتاز، و٣ ضغطات خاطئة تعني الفشل'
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
    ],
    it: [
      'Tocca una colonna e la colonna crolla tutta per gravità',
      'I pezzi dello stesso colore che finiscono vicini vengono eliminati',
      'Svuota il tabellone entro 22 mosse per superarlo'
    ],
    pt: [
      'Toque uma coluna e ela inteira desce pela gravidade',
      'Peças da mesma cor empilhadas somem juntas',
      'Conclua limpando o tabuleiro em até 22 jogadas'
    ],
    ru: [
      'Нажми на столбец — он осядет под действием силы тяжести',
      'Сложившиеся вместе одинаковые цвета исчезают',
      'Чтобы пройти, очисти доску за 22 хода'
    ],
    ja: [
      '1 列をタップすると、その列全体が重力で崩れ落ちます',
      '同じ色が重なると消えます',
      '22 手以内に盤面を空にすればクリアです'
    ],
    ko: [
      '한 열을 누르면 그 열이 중력에 따라 떨어집니다',
      '같은 색이 겹치면 지워집니다',
      '22수 안에 보드를 비우면 클리어입니다'
    ],
    ar: [
      'اضغط عمودًا فينهار كله بالجاذبية',
      'الألوان المتماثلة التي تلتقي تختفي معًا',
      'افرغ اللوحة خلال ٢٢ حركة لتجتاز'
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
    ],
    it: [
      'Vengono date due premesse e una conclusione',
      'Decidi se il ragionamento regge (se la conclusione deriva davvero dalle premesse)',
      'Il numero di domande cambia con la difficoltà (6 in Normale); circa il 70% di risposte giuste per superarlo'
    ],
    pt: [
      'São dadas duas premissas e uma conclusão',
      'Julgue se o raciocínio se sustenta (se a conclusão realmente decorre das premissas)',
      'O número de questões varia com a dificuldade (Normal: 6); acerte cerca de setenta por cento para concluir'
    ],
    ru: [
      'Даны две посылки и вывод',
      'Реши, держится ли рассуждение (действительно ли вывод следует из посылок)',
      'Число вопросов зависит от сложности (на обычном — 6); чтобы пройти, нужно около 70% верных'
    ],
    ja: [
      '2 つの前提と 1 つの結論が出されます',
      'その推論が成り立つかどうかを判断します（結論が前提から本当に導けるか）',
      '問題数はレベルによって変わります（ノーマルは 6 問）。約 70%正解すればクリアです'
    ],
    ko: [
      '전제 두 개와 결론 하나가 주어집니다',
      '이 추론이 성립하는지 판단합니다(결론이 정말 전제에서 따라 나오는지)',
      '문제 수는 난이도에 따라 달라집니다(보통 6문제). 약 70%를 맞히면 클리어입니다'
    ],
    ar: [
      'يُعطى مقدّمتان ونتيجة',
      'حدّد هل الاستدلال سليم — هل تخرج النتيجة فعلًا من المقدمتين؟',
      'عدد الأسئلة يتغير مع الصعوبة (٦ في العادي)؛ اجتز بنحو ٧٠ في المئة إجابات صحيحة'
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
    ],
    it: [
      'Un labirinto tridimensionale 5×5×3',
      'Usa i tasti freccia per muoverti sul piano e i pulsanti ↑↓ per cambiare piano',
      'Vai dalla partenza all’arrivo per superarlo; meno mosse fai, più punteggio prendi'
    ],
    pt: [
      'Um labirinto tridimensional 5×5×3',
      'Use as setas para andar no plano e os botões ↑↓ para trocar de camada',
      'Conclua indo do início ao fim; quanto menos jogadas, mais pontos'
    ],
    ru: [
      'Трёхмерный лабиринт 5×5×3',
      'Стрелками двигайся по плоскости, кнопками ↑↓ переходишь на другой уровень',
      'Чтобы пройти, дойди от старта до финиша; чем меньше шагов, тем больше очков'
    ],
    ja: [
      '5×5×3 の立体迷路です',
      '方向キーで水平方向に動き、↑↓ ボタンで階を変えます',
      'スタートからゴールまで歩けばクリアです。手数が少ないほどスコアが高くなります'
    ],
    ko: [
      '5×5×3의 입체 미로입니다',
      '방향키로 수평면을 이동하고, ↑↓ 버튼으로 층을 바꿉니다',
      '출발점에서 도착점까지 가면 클리어입니다. 수를 적게 쓸수록 점수가 높습니다'
    ],
    ar: [
      'متاهة مجسمة ٥×٥×٣',
      'استخدم مفاتيح الأسهم للحركة في المستوى، وزري ↑↓ لتغيير الطابق',
      'انتقل من البداية إلى النهاية لتجتاز؛ وكلما قلّت الخطوات زادت نقاطك'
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
    ],
    it: [
      'Su tre binari qualcosa continua ad aumentare',
      'Non puoi contarli uno per uno: devi seguire le tre vie insieme e dire il totale',
      '3 manche, ognuna con la velocità +1; si supera con un errore non superiore a 2'
    ],
    pt: [
      'Nas três pistas há coisas aumentando sem parar',
      'Não dá para contar uma a uma — acompanhe as três de olho ao mesmo tempo e diga o total',
      'São 3 rodadas, e a velocidade sobe +1 a cada uma; conclua com erro de no máximo 2'
    ],
    ru: [
      'На трёх дорожках всё время что-то прибывает',
      'Пересчитать по одному не выйдет — следи глазом за всеми тремя сразу и назови общее число',
      '3 раунда, каждый быстрее на +1; чтобы пройти, уложись в ошибку не больше 2'
    ],
    ja: [
      '3 本のレーンで、それぞれ何かが増え続けます',
      '1 つずつ数えきることはできません。3 本を同時に目で追い、合計を答えます',
      '3 ラウンドで、ラウンドごとに速度が +1 されます。誤差が 2 以内ならクリアです'
    ],
    ko: [
      '세 개의 트랙에서 각각 무언가가 계속 늘어납니다',
      '하나씩 다 셀 수는 없습니다 — 세 갈래를 동시에 눈으로 좇아 총수를 답해야 합니다',
      '3라운드이며 라운드마다 속도가 +1 됩니다. 오차가 2를 넘지 않으면 클리어입니다'
    ],
    ar: [
      'تزداد أشياء على ثلاثة مسارات في الوقت نفسه',
      'لا يمكنك العدّ واحدًا واحدًا — تابع المسارات الثلاثة معًا وأبلغ المجموع',
      '٣ جولات، كل جولة أسرع بـ ١؛ اجتز بخطأ لا يتجاوز ٢'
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
    ],
    it: [
      'Una griglia è piena di figure identiche',
      'Solo una è ruotata di 90°, le altre stanno tutte allo stesso angolo',
      'In Normale: tocca quella ruotata; almeno 8 risposte giuste su 10 per superarlo; il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Numa casa há um monte de figuras iguais',
      'Só uma girou 90°; as outras estão no mesmo ângulo',
      'No Normal: toque a que girou; acerte pelo menos 8 de 10 questões para concluir; o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Сетка заполнена одинаковыми фигурами',
      'Ровно одна из них повёрнута на 90°, остальные стоят под одним углом',
      'Обычный уровень: нажми на повёрнутую; чтобы пройти, нужно верно ответить минимум на 8 из 10; число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '1 つのマスに、同じ図形がたくさん並んでいます',
      'そのうち 1 つだけが 90° 回っていて、ほかは同じ角度のままです',
      'ノーマル：回っているものをタップします。10 問中 8 問以上正解すればクリアです。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '한 칸에 같은 도형이 가득 늘어서 있습니다',
      '그중 하나만 90° 돌아가 있고, 나머지는 모두 같은 각도에 있습니다',
      '보통: 돌아가 있는 것을 눌러 찾습니다. 10문제 중 8문제 이상 맞히면 클리어입니다. 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'تمتلئ الشبكة بأشكال متطابقة',
      'واحد منها فقط دُوِّر ٩٠°، والباقي في الزاوية نفسها',
      'المستوى العادي: اضغط المُدوَّر؛ اجتز بـ ٨ إجابات صحيحة على الأقل من ١٠؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Le caselle si illuminano una dopo l’altra, tracciando un percorso',
      'Finito lo spettacolo, tocca lo stesso percorso nello stesso ordine',
      'Si supera con 6 manche di fila (il percorso cresce da 3 caselle a 8); una casella sbagliata e hai perso'
    ],
    pt: [
      'As casas acendem em sequência, formando um caminho',
      'Depois de ver, toque esse caminho na mesma ordem',
      'Conclua passando 6 rodadas (o caminho vai de 3 a 8 casas); errar uma casa é falha'
    ],
    ru: [
      'Клетки загораются одна за другой, вычерчивая путь',
      'После просмотра нажми этот путь в том же порядке',
      'Чтобы победить, пройди 6 раундов (путь растёт с 3 клеток до 8); одна неверная клетка — и ты проиграл'
    ],
    ja: [
      'マスが順番に点灯して、1 本の道すじになります',
      '見終わったら、同じ順番どおりにその道すじをタップします',
      '6 ラウンド続けてクリアすれば達成です（道すじは 3 マスから 8 マスまで増えます）。1 マスでも間違えると失敗になります'
    ],
    ko: [
      '칸이 차례로 밝아지며 하나의 경로를 이룹니다',
      '다 본 뒤, 같은 순서로 그 경로를 눌러 나갑니다',
      '6라운드 연속 통과(경로가 3칸에서 8칸까지)하면 클리어입니다. 한 칸이라도 틀리면 실패합니다'
    ],
    ar: [
      'تضيء الخلايا واحدة بعد أخرى راسمة مسارًا',
      'بعد المشاهدة، اضغط ذلك المسار بالترتيب نفسه',
      'اجتز ٦ جولات (يزداد المسار من ٣ خلايا إلى ٨) لتفوز؛ وخلية واحدة خاطئة تعني الفشل'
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
    ],
    it: [
      'Vengono date una vista dall’alto e una direzione di osservazione',
      'Scegli la disposizione che vedresti «guardando da quel lato»',
      'Il numero di domande e la soglia per superarlo cambiano con la difficoltà (circa il 70%)'
    ],
    pt: [
      'É dada uma vista de cima e uma direção de observação',
      'Escolha o arranjo que se vê «daquele lado»',
      'O número de questões e a meta variam com a dificuldade (cerca de setenta por cento de acertos para concluir)'
    ],
    ru: [
      'Даётся вид сверху и направление наблюдения',
      'Выбери расклад, который увидишь, «глядя с той стороны»',
      'Число вопросов и порог прохождения зависят от сложности (около 70%)'
    ],
    ja: [
      '真上から見た図と、見る向きが示されます',
      '「その側から見た」ときに見える並びを選びます',
      '問題数とクリア条件はレベルによって変わり、約 70%正解すれば達成です'
    ],
    ko: [
      '위에서 본 평면도와 관찰 방향이 주어집니다',
      '\'그쪽에서 바라보면\' 보일 배열을 고릅니다',
      '문제 수와 클리어 기준은 난이도에 따라 달라집니다(약 70%를 맞히면 클리어입니다)'
    ],
    ar: [
      'يُعطى مسقط من أعلى مع اتجاه نظر',
      'اختر الترتيب الذي تراه ناظرًا «من ذلك الجانب»',
      'عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة (نحو ٧٠ في المئة)'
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
    ],
    it: [
      'Sullo schermo ci sono due stanze, una sopra e una sotto',
      'In quella sotto ci sono 3 dettagli disposti diversamente da quella sopra',
      'Indica tutti e 3 per superarlo; con 3 tocchi sbagliati o oltre il tempo massimo hai perso (il tempo massimo cambia con la difficoltà)'
    ],
    pt: [
      'A tela mostra um quarto em cima e outro embaixo',
      'O de baixo tem 3 detalhes diferentes do de cima',
      'Conclua apontando os 3; 3 toques errados ou passar do tempo e você falha (o tempo varia com a dificuldade)'
    ],
    ru: [
      'На экране две комнаты — сверху и снизу',
      'В нижней комнате 3 предмета расставлены иначе',
      'Чтобы пройти, найди все 3 отличия; 3 неверных нажатия или выход за лимит времени (он зависит от сложности) — и ты проиграл'
    ],
    ja: [
      '画面の上下に、それぞれ部屋があります',
      '下の部屋には、上と置き方が違うところが 3 か所あります',
      '3 か所すべてを指させばクリアです。3 回間違えるか、制限時間を超えると失敗になります（制限時間はレベルによって変わります）'
    ],
    ko: [
      '화면 위아래에 방이 하나씩 있습니다',
      '아래 방에는 위와 다른 배치가 3곳 있습니다',
      '3곳을 모두 찾으면 클리어입니다. 잘못 눌러 3번 틀리거나 제한 시간을 넘기면 실패합니다(제한 시간은 난이도에 따라 달라집니다)'
    ],
    ar: [
      'تظهر غرفتان، إحداهما فوق الأخرى',
      'في الغرفة السفلى ٣ أشياء مرتّبة ترتيبًا مختلفًا',
      'اكتشف الـ ٣ كلها لتجتاز؛ و٣ ضغطات خاطئة أو تجاوز المؤقت (الذي يتغير مع الصعوبة) يعني الفشل'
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
    ],
    it: [
      'Un labirinto 7×7, ma ogni 2 passi l’intero labirinto ruota di 90° in senso orario',
      'Così la strada che avevi appena memorizzato ti gira sotto ai piedi',
      'Raggiungi l’uscita 🏁 per superarlo; esaurite le mosse hai perso'
    ],
    pt: [
      'Um labirinto 7×7, mas a cada 2 jogadas o labirinto inteiro gira 90° no sentido horário',
      'Então o caminho que você acabou de decorar gira sob os seus pés',
      'Conclua chegando à saída 🏁; se as jogadas acabarem, você falha'
    ],
    ru: [
      'Лабиринт 7×7, но каждые 2 шага весь лабиринт поворачивается на 90° по часовой стрелке',
      'Так что только что запомненный путь уползает из-под ног',
      'Чтобы пройти, дойди до выхода 🏁; кончились шаги — проигрыш'
    ],
    ja: [
      '7×7 の迷路ですが、2 歩進むごとに迷路全体が時計回りに 90° 回ります',
      'そのため、覚えたばかりの道が足もとで回り去っていきます',
      '出口の 🏁 に着けばクリアです。手数が尽きると失敗になります'
    ],
    ko: [
      '7×7 미로인데, 2수마다 미로 전체가 시계 방향으로 90° 돕니다',
      '그래서 방금 외운 길이 발밑에서 돌아가 버립니다',
      '🏁 출구에 도착하면 클리어입니다. 수를 다 쓰면 실패합니다'
    ],
    ar: [
      'متاهة ٧×٧ — لكن كل ٢ خطوة تدور المتاهة كلها ٩٠° في اتجاه عقارب الساعة',
      'فالمسار الذي حفظته للتوّ يدور بعيدًا تحت قدميك',
      'اجتز بالوصول إلى مخرج 🏁؛ ونفاد الخطوات يعني الفشل'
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
    ],
    it: [
      'Tre strati 3×3 di blocchi sovrapposti',
      'Quale silhouette ottieni guardando dritto dall’alto (proiezione ortogonale)? Basta che una casella abbia un blocco in uno qualsiasi degli strati',
      'Il numero di domande e la soglia per superarlo cambiano con la difficoltà (circa il 70%)'
    ],
    pt: [
      'Três camadas 3×3 de blocos empilhadas',
      'Olhando de cima (projeção ortogonal), qual silhueta aparece? Vale a casa que tiver bloco',
      'O número de questões e a meta variam com a dificuldade (cerca de setenta por cento de acertos para concluir)'
    ],
    ru: [
      'Три слоя блоков 3×3 сложены друг на друга',
      'Какой силуэт получится при виде строго сверху (ортогональная проекция)? Клетка считается, если в ней есть блок хотя бы в одном слое',
      'Число вопросов и порог прохождения зависят от сложности (около 70%)'
    ],
    ja: [
      '3 層の 3×3 のブロックが積み重なっています',
      '真上から見下ろしたとき（正投影）に、どの影になるかを選びます。そのマスにブロックが 1 つでもあれば含めます',
      '問題数とクリア条件はレベルによって変わり、約 70%正解すれば達成です'
    ],
    ko: [
      '3층의 3×3 블록이 겹쳐 쌓여 있습니다',
      '위에서 곧바로 내려다보면(정투영) 어떤 실루엣이 될까요? 그 칸에 블록이 있기만 하면 됩니다',
      '문제 수와 클리어 기준은 난이도에 따라 달라집니다(약 70%를 맞히면 클리어입니다)'
    ],
    ar: [
      'ثلاث طبقات ٣×٣ من المكعبات مكدّسة',
      'أي ظل تحصل عليه بالنظر عموديًا من الأعلى؟ وتُحتسب الخلية إن كان فيها مكعب في أي طبقة',
      'عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة (نحو ٧٠ في المئة)'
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
    ],
    it: [
      'Le istruzioni arrivano una dopo l’altra',
      'Esegui solo quelle che iniziano con «Simon dice»; se quella frase non c’è devi toccare «non faccio nulla ✋»',
      'Ogni domanda ha un limite di 2.2 secondi; il numero di domande per superarlo cambia con la difficoltà (circa il 70%), con 3 errori hai perso'
    ],
    pt: [
      'A tela dá instruções, uma após a outra',
      'Só obedeça às que começam com «Simon diz»; sem essa frase, toque em «sem ação ✋»',
      'Cada questão tem 2.2 segundos; a quantidade para concluir varia com a dificuldade (cerca de setenta por cento), e 3 falhas eliminam'
    ],
    ru: [
      'На экране появляются команды одна за другой',
      'Выполняй только те, что начинаются с «Саймон говорит»; если этой фразы нет — обязательно жми «ничего не делать ✋»',
      'На каждый пункт 2.2 секунды; число вопросов для прохождения зависит от сложности (около 70%), 3 ошибки — и ты проиграл'
    ],
    ja: [
      '画面に指令が次々と出てきます',
      '「サイモンが言う」で始まるものだけ実行します。その言葉がなければ「何もしない ✋」をタップします',
      '各問の制限時間は 2.2 秒です。クリアに必要な問題数はレベルによって変わり（約 70%）、3 回間違えると失敗になります'
    ],
    ko: [
      '화면에 지시가 잇따라 나옵니다',
      '\'사이먼이 말한다\'로 시작하는 것만 따라 합니다. 그 말이 없으면 \'동작하지 않음 ✋\'을 눌러야 합니다',
      '문제마다 제한 시간은 2.2초입니다. 클리어 문제 수는 난이도에 따라 달라지며(약 70%), 3번 틀리면 실패합니다'
    ],
    ar: [
      'تظهر التعليمات واحدة بعد أخرى',
      'نفّذ فقط ما يبدأ بـ «قال سايمون»؛ وإن غابت هذه العبارة فاضغط «لا تفعل شيئًا ✋»',
      'لكل سؤال ٢٫٢ ثانية؛ وعدد أسئلة الاجتياز يتغير مع الصعوبة (نحو ٧٠ في المئة)، و٣ أخطاء تعني الفشل'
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
    ],
    it: [
      '6 caselle numerate si accendono in sequenza',
      'Ritoccale nell’ordine in cui si sono accese',
      'A ogni manche la sequenza si allunga di un passo; arriva a lunghezza 8 per superarlo; un tocco sbagliato e hai perso'
    ],
    pt: [
      '6 casas numeradas acendem em sequência',
      'Toque de volta na ordem em que acenderam',
      'A cada nível a sequência cresce uma casa; conclua chegando a 8 de comprimento, e errar é falha'
    ],
    ru: [
      '6 нумерованных клеток загораются по очереди',
      'Нажми их в том же порядке, в каком они загорались',
      'С каждым раундом последовательность удлиняется на шаг; чтобы пройти, дойди до длины 8, одно неверное нажатие — и ты проиграл'
    ],
    ja: [
      '6 つの数字マスが順番に光ります',
      '光った順番どおりにタップして戻します',
      '1 関クリアするごとに並びが 1 つ長くなります。長さ 8 まで続けられれば達成です。間違えると失敗になります'
    ],
    ko: [
      '6개의 숫자 칸이 순서대로 밝아집니다',
      '밝아진 순서대로 다시 누릅니다',
      '레벨을 하나 넘을 때마다 순서가 한 칸씩 길어집니다. 길이 8까지 버티면 클리어이며, 틀리면 실패합니다'
    ],
    ar: [
      'تضيء ٦ خلايا مرقّمة بالترتيب',
      'اضغطها بالترتيب الذي أضاءت به',
      'كل جولة تضيف خطوة؛ ابلغ طول ٨ لتجتاز؛ وضغطة خاطئة واحدة تعني الفشل'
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
    ],
    it: [
      'Memorizza prima chi ha detto ciascuno dei 5 messaggi (8 secondi di tempo)',
      'Poi i messaggi arrivano uno alla volta e ti si chiede «chi lo ha detto?»',
      'Il numero di domande e la soglia per superarlo cambiano con la difficoltà (circa il 70%)'
    ],
    pt: [
      'Primeiro memorize quem disse cada uma das 5 mensagens (8 segundos)',
      'Depois as mensagens aparecem uma a uma e perguntam «quem disse isso»',
      'O número de questões e a meta variam com a dificuldade (cerca de setenta por cento de acertos para concluir)'
    ],
    ru: [
      'Запомни, кто сказал каждое из 5 сообщений (8 секунд)',
      'Затем сообщения показывают по одному и спрашивают: «кто это сказал?»',
      'Число вопросов и порог прохождения зависят от сложности (около 70%)'
    ],
    ja: [
      'まず 5 つのメッセージを、それぞれ誰が言ったかを覚えます（制限時間 8 秒です）',
      'そのあとメッセージが 1 つずつ出るので、「これを言ったのは誰か」を答えます',
      '問題数とクリア条件はレベルによって変わり、約 70%正解すれば達成です'
    ],
    ko: [
      '먼저 5개의 메시지가 각각 누구의 말인지 기억합니다(제한 8초)',
      '그 뒤 메시지가 하나씩 나오면 \'이 말은 누가 했는지\'를 묻습니다',
      '문제 수와 클리어 기준은 난이도에 따라 달라집니다(약 70%를 맞히면 클리어입니다)'
    ],
    ar: [
      'احفظ صاحب كل رسالة من الرسائل الـ ٥ (خلال ٨ ثوانٍ)',
      'ثم تظهر كل رسالة ويُسأل: من قال هذا؟',
      'عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة (نحو ٧٠ في المئة)'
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
    ],
    it: [
      'Memorizza prima un gruppo di 4 frutti',
      'Poi vedi un frutto sonda: decidi se era nel gruppo che hai memorizzato',
      'In Normale: almeno 7 risposte giuste su 10 per superarlo (più sei rapido, più punteggio fai); il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Primeiro memorize um conjunto de 4 frutas',
      'Depois aparece uma fruta-sonda: julgue se ela está no conjunto que você memorizou',
      'No Normal: acerte pelo menos 7 de 10 (quanto mais rápido, maior a pontuação); o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Сначала запомни набор из 4 фруктов',
      'Затем появляется фрукт-зонд — реши, был ли он в твоём наборе',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 7 из 10 (чем быстрее, тем больше очков); число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      'まず 4 つの果物をまとめて覚えます',
      'そのあと探し出す果物が 1 つ出るので、覚えた組に入っていたかを判断します',
      'ノーマル：10 回中 7 回以上正解すればクリアです（速いほどスコアが高くなります）。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '먼저 과일 4개 묶음을 기억합니다',
      '그다음 탐침 과일 하나를 보고, 기억한 묶음에 있었는지 판단합니다',
      '보통: 10회 중 7회 이상 맞히면 클리어입니다(빠를수록 점수가 높습니다). 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'احفظ مجموعة من ٤ فواكه',
      'ثم تظهر فاكهة للاختبار — حدّد هل كانت في مجموعتك',
      'المستوى العادي: اجتز بـ ٧ إجابات صحيحة على الأقل من ١٠، والأسرع يحصل على أعلى؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Un motivo simmetrico a specchio, a destra e a sinistra',
      'Memorizza prima le 4 caselle accese, poi ricostruiscile a memoria',
      'Almeno 4 ricostruzioni giuste su 6 per superarlo'
    ],
    pt: [
      'Uma figura simétrica em relação ao eixo vertical',
      'Primeiro memorize 4 casas acesas e depois as reconstrua de memória',
      'Conclua restaurando pelo menos 4 de 6'
    ],
    ru: [
      'Узор, симметричный слева-справа',
      'Сначала запомни 4 зажжённые клетки, потом восстанови их по памяти',
      'Чтобы пройти, восстанови верно минимум 4 из 6'
    ],
    ja: [
      '左右対称の模様が出ます',
      'まずそのうちの 4 マスが光るところを覚え、そのあと記憶を頼りに戻します',
      '6 問中 4 問以上正しく復元すればクリアです'
    ],
    ko: [
      '좌우 대칭인 무늬가 나옵니다',
      '먼저 그중 4칸의 밝은 칸을 기억한 뒤, 기억으로 그것들을 되살립니다',
      '6문제 중 4문제 이상 되살리면 클리어입니다'
    ],
    ar: [
      'يظهر نمط متماثل يمينًا ويسارًا',
      'احفظ الخلايا الـ ٤ المضيئة ثم أعِدها من الذاكرة',
      'اجتز بـ ٤ إجابات صحيحة على الأقل من ٦'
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
    ],
    it: [
      '4 eventi arrivano in ordine sparso',
      'Toccali nell’ordine in cui sono accaduti',
      'Il numero di domande e la soglia per superarlo cambiano con la difficoltà (circa il 70%)'
    ],
    pt: [
      'Os 4 acontecimentos estão fora de ordem',
      'Toque-os um a um na «ordem em que aconteceram»',
      'O número de questões e a meta variam com a dificuldade (cerca de setenta por cento de acertos para concluir)'
    ],
    ru: [
      'Четыре события даны вперемешку',
      'Нажимай их по порядку — «что случилось раньше»',
      'Число вопросов и порог прохождения зависят от сложности (около 70%)'
    ],
    ja: [
      '4 つの出来事の順番がバラバラにされています',
      '「起きた順」に沿って 1 つずつタップしていきます',
      '問題数とクリア条件はレベルによって変わり、約 70%正解すれば達成です'
    ],
    ko: [
      '4개의 사건이 뒤섞여 있습니다',
      '\'일어난 순서\'대로 차례로 눌러 냅니다',
      '문제 수와 클리어 기준은 난이도에 따라 달라집니다(약 70%를 맞히면 클리어입니다)'
    ],
    ar: [
      'تظهر ٤ أحداث خارج ترتيبها',
      'اضغطها حسب تسلسل وقوعها',
      'عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة (نحو ٧٠ في المئة)'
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
    ],
    it: [
      'A sinistra e a destra si accende una figura, una dopo l’altra',
      'Decidi quale è comparsa prima',
      'In Normale: almeno 7 risposte giuste su 10 per superarlo (più sei rapido, più punteggio fai); il numero di domande e la soglia per superarlo cambiano con la difficoltà'
    ],
    pt: [
      'Uma figura acende de cada lado, uma depois da outra',
      'Julgue qual apareceu primeiro',
      'No Normal: acerte pelo menos 7 de 10 (quanto mais rápido, maior a pontuação); o número de questões e a meta sobem com a dificuldade'
    ],
    ru: [
      'Слева и справа по очереди загораются фигуры',
      'Реши, какая появилась раньше',
      'Обычный уровень: чтобы пройти, нужно верно ответить минимум на 7 из 10 (чем быстрее, тем больше очков); число вопросов и порог прохождения зависят от сложности'
    ],
    ja: [
      '左右に 1 つずつ図形が、先後をずらして光ります',
      'どちらが先に現れたかを判断します',
      'ノーマル：10 回中 7 回以上正解すればクリアです（速いほどスコアが高くなります）。問題数とクリア条件はレベルによって変わります'
    ],
    ko: [
      '좌우 양쪽에 도형이 하나씩 차례로 밝아집니다',
      '어느 쪽이 먼저 나타났는지 판단합니다',
      '보통: 10회 중 7회 이상 맞히면 클리어입니다(빠를수록 점수가 높습니다). 문제 수와 클리어 기준은 난이도에 따라 달라집니다'
    ],
    ar: [
      'يضيء شكل على اليسار وآخر على اليمين، واحدًا بعد الآخر',
      'حدّد أيهما ظهر أولًا',
      'المستوى العادي: اجتز بـ ٧ إجابات صحيحة على الأقل من ١٠، والأسرع يحصل على أعلى؛ عدد الأسئلة وحد الاجتياز يتغيران مع الصعوبة'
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
    ],
    it: [
      'Tre file di punti luminosi ripetono ciascuna il proprio ritmo fisso (periodo 2 / 3 / 4)',
      'In un colpo solo devi indovinare la posizione del battito successivo su tutte e tre le file',
      'Si gioca su 5 battiti (15 giudizi in tutto): indovinane almeno 11 per superarlo'
    ],
    pt: [
      'Três fileiras de pontos de luz circulam, cada uma no seu ritmo fixo (períodos 2 / 3 / 4, diferentes)',
      'De uma vez, você tem de adivinhar a próxima posição de cada fileira',
      'Em 5 rodadas de palpite, acerte pelo menos 11 para concluir'
    ],
    ru: [
      'Три ряда огоньков идут циклами, у каждого свой постоянный ритм (период 2 / 3 / 4)',
      'За раз нужно угадать следующую позицию в каждом из трёх рядов',
      'Чтобы пройти, за 5 тактов угадай минимум 11'
    ],
    ja: [
      '3 列の光の点が、それぞれ決まったテンポで繰り返します（周期は 2 / 3 / 4 などです）',
      '一度に、3 列それぞれの次の位置を当てます',
      '5 拍のうち 11 個以上当てればクリアです'
    ],
    ko: [
      '세 줄의 광점이 각자의 고정 박자로 순환합니다(주기는 2 / 3 / 4 등 각각 다릅니다)',
      '한 번에 세 줄 각각의 다음 박자 위치를 맞혀야 합니다',
      '5박자 안에서 11개 이상 맞히면 클리어입니다'
    ],
    ar: [
      'ثلاثة صفوف من الأضواء تدور كلٌّ بإيقاعها الثابت (دورات ٢ أو ٣ أو ٤)',
      'عليك تخمين الموضع التالي في الصفوف الثلاثة معًا',
      'اجتز بإصابة ١١ موضعًا على الأقل خلال ٥ نبضات'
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
    ],
    it: [
      'La domanda dà tre frasi «chi è più alto di chi»',
      'Dalle tre frasi scegli l’unico ordinamento «dal più alto al più basso» che regge',
      'Il numero di domande cambia con la difficoltà (6 in Normale); circa il 70% di risposte giuste per superarlo'
    ],
    pt: [
      'A questão dá três frases de «quem é mais alto que quem»',
      'Entre as três, escolha a única ordenação «do mais alto ao mais baixo» que faz sentido',
      'O número de questões varia com a dificuldade (Normal: 6); acerte cerca de setenta por cento para concluir'
    ],
    ru: [
      'Даны три утверждения «кто выше кого»',
      'Среди них выбери единственную непротиворечивую расстановку «от высокого к низкому»',
      'Число вопросов зависит от сложности (на обычном — 6); чтобы пройти, нужно около 70% верных'
    ],
    ja: [
      '「誰が誰より高い」という 3 つの文が出されます',
      '3 つの文から、唯一筋が通る「高い順」の並びを選びます',
      '問題数はレベルによって変わります（ノーマルは 6 問）。約 70%正解すればクリアです'
    ],
    ko: [
      '문제는 \'누가 누구보다 키가 크다\'는 세 문장을 줍니다',
      '세 문장에서 성립하는 유일한 \'키 큰 순서\'를 골라냅니다',
      '문제 수는 난이도에 따라 달라집니다(보통 6문제). 약 70%를 맞히면 클리어입니다'
    ],
    ar: [
      'تُعطى ثلاث عبارات عن مَن أطول من مَن',
      'اختر الترتيب الوحيد من الأطول إلى الأقصر الذي يوافق العبارات الثلاث',
      'عدد الأسئلة يتغير مع الصعوبة (٦ في العادي)؛ اجتز بنحو ٧٠ في المئة إجابات صحيحة'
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
    ],
    it: [
      'In una schermata piena di frutti simili si nascondono diverse 🍎',
      'Toccale tutte, una per una; un tocco sbagliato costa 2 secondi',
      'Il numero di manche cambia con la difficoltà (3 in Normale); a ogni manche i bersagli aumentano e il tempo si azzera; trovale tutte per superarlo, ma se in un punto qualsiasi il tempo scade hai perso'
    ],
    pt: [
      'Numa tela cheia de frutas parecidas há alguns 🍎 misturados',
      'Toque todos os 🍎; erro desconta 2 segundos',
      'O número de rodadas varia com a dificuldade (Normal: 3); a cada rodada há mais objetivos e o tempo reinicia; conclua achando tudo, e passar do tempo em qualquer rodada é falha'
    ],
    ru: [
      'Среди целого экрана похожих фруктов спрятано несколько 🍎',
      'Нажми каждое 🍎, неверное нажатие отнимает 2 секунды',
      'Число раундов зависит от сложности (на обычном — 3); с каждым раундом целей больше, а время сбрасывается; чтобы пройти, найди все, но если где-то вышло время — проигрыш'
    ],
    ja: [
      '似た果物で埋まった画面に、🍎 がいくつか混ざっています',
      '🍎 を 1 つ残らずタップします。間違ってタップすると 2 秒減ります',
      'ラウンド数はレベルによって変わります（ノーマルは 3 ラウンド）。ラウンドが進むほど目標が増え、時間はリセットされます。すべて見つければ達成です。どこかで時間切れになると失敗になります'
    ],
    ko: [
      '화면 가득한 비슷한 과일들 사이에 🍎가 몇 개 섞여 있습니다',
      '🍎를 하나도 빠짐없이 누르며, 잘못 누르면 2초를 깎입니다',
      '라운드 수는 난이도에 따라 달라집니다(보통 3라운드). 라운드마다 목표가 늘고 시간이 초기화됩니다. 모두 찾으면 클리어이고, 어느 한 단계라도 시간을 넘기면 실패합니다'
    ],
    ar: [
      'شاشة مليئة بفواكه متشابهة تختبئ بينها عدة 🍎',
      'اضغط كل 🍎 منها؛ والضغطة الخاطئة تكلف ٢ ثانية',
      'عدد الجولات يتغير مع الصعوبة (٣ في العادي)؛ كل جولة أهداف أكثر ومؤقت يعود إلى الصفر؛ أكملها كلها لتجتاز، وتجاوز الوقت في أي منها يعني الفشل'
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
    ],
    it: [
      'Una serie di figure sfila una alla volta',
      'Tre di loro compaiono sempre di fila, tutte insieme',
      'Finito, scegli quel terzetto tra quattro opzioni; almeno 2 manche giuste su 3 per superarlo'
    ],
    pt: [
      'Uma sequência de figuras pisca uma a uma',
      'Três figuras sempre aparecem juntas em sequência',
      'Depois de ver, escolha esse trio entre quatro combinações; conclua acertando pelo menos 2 de 3 rodadas'
    ],
    ru: [
      'Череда фигур мелькает по одной',
      'Какие-то три из них всегда появляются подряд',
      'После просмотра выбери эту тройку из четырёх вариантов; чтобы пройти, нужно верно ответить минимум в 2 из 3 раундов'
    ],
    ja: [
      '図形が 1 つずつ次々と流れていきます',
      'そのうち 3 つの図形は、いつも続けて一緒に現れます',
      '見終わったら 4 つの組み合わせからその組を選びます。3 ラウンド中 2 ラウンド以上正解すればクリアです'
    ],
    ko: [
      '도형이 하나씩 번쩍이며 나옵니다',
      '그중 어떤 세 도형은 항상 연달아 나옵니다',
      '다 본 뒤 네 조합 중에서 그 묶음을 고릅니다. 3라운드 중 2라운드 이상 맞히면 클리어입니다'
    ],
    ar: [
      'تلمع الأشكال واحدًا بعد آخر',
      'ثلاثة منها تظهر دائمًا متتابعة معًا',
      'بعد ذلك اختر تلك الثلاثية من بين أربعة خيارات؛ اجتز بـ ٢ جولات صحيحة على الأقل من ٣'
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
    ],
    it: [
      'La traccia mostra un solido costruito con 4 blocchi',
      'Tra quattro griglie di punti, solo una è la sua proiezione ortogonale «dopo una rotazione»',
      'Almeno 3 risposte giuste su 4 per superarlo'
    ],
    pt: [
      'A questão mostra um sólido montado com 4 blocos',
      'Dos quatro conjuntos de pontos, só um é a projeção ortogonal dele «depois de girado»',
      'Conclua acertando pelo menos 3 de 4'
    ],
    ru: [
      'Дана объёмная фигура, собранная из 4 блоков',
      'Из четырёх точечных схем только одна — её ортогональная проекция после поворота',
      'Чтобы пройти, нужно верно ответить минимум на 3 из 4'
    ],
    ja: [
      '問題は、4 つのブロックで組み上げた立体の形です',
      '4 つの点の配置のうち、それを「向きを変えた」あとの正投影になっているのは 1 つだけです',
      '4 問中 3 問以上正解すればクリアです'
    ],
    ko: [
      '문제는 블록 4개로 쌓은 입체 도형입니다',
      '네 점 배열 중 하나만이 그것을 \'방향을 돌린\' 뒤의 정투영입니다',
      '4문제 중 3문제 이상 맞히면 클리어입니다'
    ],
    ar: [
      'يُعرض مجسم مبني من ٤ مكعبات',
      'واحد فقط من أربعة أنماط نقطية هو مسقطه العمودي بعد دورانه',
      'اجتز بـ ٣ إجابات صحيحة على الأقل من ٤'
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
    ],
    it: [
      'Tocca una tua pedina e poi una casella evidenziata — ti muovi di una diagonale',
      'Saltando sopra una pedina avversaria e atterrando nella casella vuota oltre la mangi; se puoi continuare a saltare, continua',
      'Se una cattura è possibile sei obbligato a farla; arrivando all’ultima traversa (la linea di fondo avversaria) la pedina diventa dama, e la dama può muoversi all’indietro',
      'Vinci quando l’avversario non ha più pedine o non ha mosse legali'
    ],
    pt: [
      'Toque sua peça e depois uma casa destacada — você anda uma casa na diagonal',
      'Pule a peça do adversário e caia na casa vazia atrás dela para capturá-la; se puder continuar pulando, continue',
      'Se houver captura, você é obrigado a capturar; chegue à última fileira para virar dama, e a dama pode voltar',
      'Você ganha quando o adversário fica sem peças ou sem peça que possa mover'
    ],
    ru: [
      'Нажми свою шашку, потом подсвеченную клетку — ход по диагонали на одну клетку',
      'Перескочи через шашку соперника на пустую клетку за ней — и она съедена; если можно бить дальше, бей подряд',
      'Если есть возможность взять, брать обязательно; дойди до дальней линии — станешь дамкой, а дамка ходит и назад',
      'Ты побеждаешь, когда у соперника не осталось ни шашек, ни ходов'
    ],
    ja: [
      '自分のコマをタップし、次にハイライトされた進めるマスをタップします。斜めに 1 マス動きます',
      '相手のコマを飛び越えて、その先の空きマスに降りれば取れます。続けて飛べるなら飛び続けます',
      '取れるコマがあるなら必ず取ります。相手の端の列まで進むと王になり、王は後ろへも動けます',
      '相手のコマがなくなったか、動かせるコマがなくなれば、あなたの勝ちです'
    ],
    ko: [
      '자기 말을 누르고, 이어서 밝게 표시된 이동 칸을 누릅니다 — 대각선으로 한 칸 갑니다',
      '상대 말을 뛰어넘어 그 뒤의 빈칸에 내리면 잡습니다. 연속으로 뛸 수 있으면 계속 뜁니다',
      '잡을 수 있으면 반드시 잡아야 합니다. 상대 진영 끝줄에 닿으면 킹이 되고, 킹은 뒤로도 갈 수 있습니다',
      '상대에게 말이 없거나 둘 수 있는 말이 없으면 이깁니다'
    ],
    ar: [
      'اضغط قطعتك ثم خلية مميّزة — تتحرك خطوة واحدة قطريًا',
      'اقفز فوق قطعة الخصم إلى الخلية الفارغة بعدها لتأكلها؛ وواصل القفز إن أمكن',
      'إذا توفرت أكلة وجب أخذها؛ وبلوغ الحافة الأخيرة يرقّيك إلى ملك يستطيع الرجوع للخلف',
      'تفوز عندما يخلو خصمك من القطع أو من حركة مشروعة'
    ]}
};

/** 取某款游戏的玩法要点；没有则返回 null（说明页据此降级到「通用玩法」） */
export function howToOf(id: string): HowTo | null {
  const h: HowTo | undefined = HOW_TO[id];
  return h !== undefined ? h : null;
}
