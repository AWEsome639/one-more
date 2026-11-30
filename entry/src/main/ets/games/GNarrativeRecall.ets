/**
 * 故事回忆 —— 读一段小故事，凭记忆回答细节题
 * 胜负：玩完 ROUNDS 篇（每篇 3 题）后，答对 ≥ min(sizeNow(PASS), 可答题数) 即通关
 *       ⇒ 简单 4 / 普通 5 / 困难 6（全场可答 6 题，三档都够得到）
 */
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { I18n } from '../core/I18n';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';

/**
 * ★ 2026-10-29 修「困难档数学上不可能赢」：
 *   过关线 = GameDiff.sizeNow(PASS=5) = 4 / 5 / 7，但全场只问 2 篇 × 3 题 = 6 题，
 *   困难档要答对 7 题 > 能答的 6 题 ⇒ **必输**。
 *   改成 min(难度值, 可答题数)：只有困难档从 7 压到 6（该档 6 题得全对 —— 最难但够得到），
 *   简单/普通仍是 4 / 5（题数、时长都没动）⇒ 三档 4 / 5 / 6。
 *   （备选：若嫌 6/6 太死，把 ROUNDS 改 3 即变 4 / 5 / 7 —— 题库里本来就有第 3 篇。）
 */
const ROUNDS: number = 2;
const PASS: number = 5;
const Q_PER_STORY: number = 3;                    // 题库里每篇都是 3 题
const MAX_ASKED: number = ROUNDS * Q_PER_STORY;   // 一局最多能答的题数 = 6

/** ★ 2026-11-08：代打读文时忽略的高频虚词（不参与"题干字命中"打分） */
const AI_STOP: string = '的地得了是在几个什么样为和与就把被从到也都很又却只';

interface Q { text: string; opts: string[]; right: number }
interface Story { body: string; qs: Q[] }

/**
 * ★ 2026-11-27（内容本地化）：中文故事 + 英文故事分开（故事是题目内容，不是界面文案）。
 *   英文版把「纸条上写着几个字」换成「几个词」，正文纸条正好 7 个词 —— 改正文必须同步改这题。
 *   中文路径 call-time 求值；非中文走英文；按语言缓存。
 */
function storiesZh(): Story[] {
  return [
  {
    body: TG('清晨六点，林小满骑着蓝色自行车去码头。她在第三个摊位买了一斤橘子，又用旧书换了一本 1987 年的地图册。回家路上忽然下雨，她躲进一家面馆点了一碗牛肉面，却把伞忘在了门口的伞桶里。'),
    qs: [
      { text: TG('她几点出门？'), opts: [TG('五点'), TG('六点'), TG('七点')], right: 1 },
      { text: TG('她在第几个摊位买橘子？'), opts: [TG('第二'), TG('第三'), TG('第五')], right: 1 },
      { text: '她把什么忘在面馆？', opts: ['地图册', TG('伞'), TG('自行车')], right: 1 }
    ]
  },
  {
    body: TG('周四下午，阿海在阁楼找到一个铁皮盒子，里面有三枚硬币和一张褪色的照片。照片背面写着「1996 年，青岛」。他抱着盒子跑到楼下修表铺，老师傅说三枚硬币是 1965 年的，值两百元；阿海没舍得卖，只把照片夹进了课本。'),
    qs: [
      { text: TG('盒子是在哪儿找到的？'), opts: [TG('阁楼'), TG('车库'), TG('抽屉')], right: 0 },
      { text: TG('照片背面写的是哪一年？'), opts: [TG('1965 年'), TG('1986 年'), TG('1996 年')], right: 2 },
      { text: TG('老师傅说硬币值多少钱？'), opts: [TG('一百元'), TG('两百元'), TG('三百元')], right: 1 }
    ]
  },
  {
    body: '夜里九点，苏禾带着一只橘猫去海边看流星雨。她等了四十分钟，只看到两颗流星，却在潮水线上捡到一枚青色的玻璃瓶。瓶里塞着一张纸条，上面是七个字：明天清晨再见吧。',
    qs: [
      { text: '她带了什么动物？', opts: ['橘猫', '柴犬', '鹦鹉'], right: 0 },
      { text: '她等了多久？', opts: ['二十分钟', '四十分钟', '一个小时'], right: 1 },
      { text: '纸条上写着几个字？', opts: ['五个', '六个', '七个'], right: 2 }
    ]
  }
];
}

const STORIES_EN: Story[] = [
  {
    body: 'At six in the morning, Lin Xiaoman rode her blue bicycle to the docks. At the third stall she bought a pound of oranges, and traded an old book for a 1987 atlas. On the way home it started to rain, so she ducked into a noodle shop and ordered a bowl of beef noodles, but left her umbrella in the bucket by the door.',
    qs: [
      { text: 'What time did she set out?', opts: ['5 a.m.', '6 a.m.', '7 a.m.'], right: 1 },
      { text: 'At which stall did she buy the oranges?', opts: ['the second', 'the third', 'the fifth'], right: 1 },
      { text: 'What did she leave at the noodle shop?', opts: ['the atlas', 'her umbrella', 'her bicycle'], right: 1 }
    ]
  },
  {
    body: 'On Thursday afternoon, A Hai found a tin box in the attic. Inside were three coins and a faded photograph, and on the back of the photo someone had written 1996, Qingdao. He carried the box downstairs to the watch repair shop, where the old master said the coins were from 1965 and worth two hundred yuan. A Hai could not bring himself to sell them, and only slipped the photo into his textbook.',
    qs: [
      { text: 'Where did he find the box?', opts: ['the attic', 'the garage', 'a drawer'], right: 0 },
      { text: 'Which year was written on the back of the photo?', opts: ['1965', '1986', '1996'], right: 2 },
      { text: 'How much did the old master say the coins were worth?', opts: ['one hundred yuan', 'two hundred yuan', 'three hundred yuan'], right: 1 }
    ]
  },
  {
    // 纸条必须正好 7 个词（Q3 答案 = seven）
    body: 'At nine at night, Su He took an orange cat to the seaside to watch the meteor shower. She waited forty minutes and saw only two meteors, but on the tideline she found a small green glass bottle. Inside was a slip of paper reading: meet me here again at dawn tomorrow.',
    qs: [
      { text: 'What animal did she bring?', opts: ['an orange cat', 'a shiba dog', 'a parrot'], right: 0 },
      { text: 'How long did she wait?', opts: ['twenty minutes', 'forty minutes', 'an hour'], right: 1 },
      { text: 'How many words were on the note?', opts: ['five', 'six', 'seven'], right: 2 }
    ]
  }
];

let storiesLang: string = '';
let storiesCache: Story[] = [];

function stories(): Story[] {
  const l: string = I18n.current();
  if (storiesLang !== l) {
    storiesLang = l;
    storiesCache = (l === 'zh' || l === 'zh-Hant') ? storiesZh() : STORIES_EN;
  }
  return storiesCache;
}

@Component
export struct GNarrativeRecall {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：PASS 按难度换算（简单/普通/困难）
  /** 代打计时器（-1 = 未运行）。必须 @State */
  /** ★ 第 1161 轮：焦点框自绘用的当前聚焦元素 id
   *   （`.focusBox()` 从不渲染 ⇒ 改用 `.outline()` 自己画）*/
  @State private tvFocus: string = '';
  @State private autoId: number = -1;
  /** 演示动画（项目 C）：-1 = 未运行 */
  @State private demoId: number = -1;
  @State private demoLeft: number = 0;
  // ★ 2026-11-01 演示三拍（共用组件 DemoBar 承载展示）
  @State private demoMsg: string = '';
  @State private demoPhase: number = 0;
  @State private demoRound: number = 0;
  private demoHintText: string = '';   // 演示第 1 轮算出的提示，后续复用
  @State private diffTotal: number = Math.min(GameDiff.sizeNow(PASS), MAX_ASKED);
  @State private pulse: number = 1;   // ★ 2026-10-16 得分跳动
  onFinish: (r: GameResult) => void = () => {};
  @State private story: Story = { body: '', qs: [] };
  @State private qIdx: number = 0;
  @State private round: number = 1;
  @State private right: number = 0;
  @State private asked: number = 0;
  @State private used: number[] = [];
  @State private pick: number = -1;
  @State private phase: number = 0;   // 0 阅读 / 1 答题 / 2 结束
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private won: boolean = false;
  private startAt: number = 0;
  private nextTo: number = -1;
  private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GNarrativeRecall')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = Math.min(GameDiff.sizeNow(PASS), MAX_ASKED);
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }

  private clearAll(): void {
    if (this.nextTo >= 0) { clearTimeout(this.nextTo); this.nextTo = -1; }
  }

  private reset(): void {
    this.clearAll();
    this.round = 1; this.right = 0; this.asked = 0; this.used = [];
    this.over = false; this.won = false; this.done = false; this.startAt = Date.now();
    this.newRound();
  }

  private newRound(): void {
    let k: number = Math.floor(Math.random() * stories().length);
    let guard: number = 0;
    while (this.used.indexOf(k) >= 0 && guard < 20) {
      k = Math.floor(Math.random() * stories().length);
      guard = guard + 1;
    }
    const picked: number[] = this.used.slice();
    picked.push(k);
    this.used = picked;
    this.story = stories()[k];
    this.qIdx = 0; this.pick = -1; this.phase = 0;
    this.msg = TG2('第 {0} 篇：读一遍，记住细节', String(this.round));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 这款两个阶段：0=读故事（要人点「我记住了」）1=答题（答案 = story.qs[qIdx].right）
  // ═══════════ 演示动画（项目 C）═══════════
  // 沙盒规则：跑 Hint.DEMO_STEPS 步或一旦 over 就立刻停，然后 reset()
  //   ⇒ 演完就是干净开局，成绩/记录不可能被污染
  // ═══════════ 演示动画 · 三拍（2026-11-01 批量铺）
  // ★ 为什么改：旧版是 `demoStep()` 里一个 tick 直接 `autoStep()`，
  //   匀速连发 ⇒ 玩家看到的是"格子自己在变"，不知道在演什么。
  //   新版分三拍：引导(720ms) → 执行(280ms) → 结果(1150ms)，3 轮 ≈ 6.5 秒。
  // ★ 不计分：演示前快照，结束或一碰屏幕时原样恢复。
  private demoBeat(): number {
    if (this.demoId < 0) { return -1; }

    if (this.demoPhase === 0) {
      if (this.demoRound >= 3) { this.demoFinish(); return -1; }
      // ★★ 2026-11-01：演示文案改用**游戏自己算出来的提示**（computeHint 的 zh）。
      //   原来这里写的是通用的「看清楚：这是第 N 步」，等于什么都没说；
      //   而每款游戏本来就知道"这一步该指哪里"，它的 zh 就是最好的演示文案。
      //   算不出来（预算超时/无解）时才退回通用文案。
      // ★★ 2026-11-01：`computeHint()` 在部分游戏里很贵（数独要回溯求解）。
      //   演示 3 轮各调一次 = 3 次昂贵计算，可能把主线程拖到 ANR
      //   （真机上抓到过一次 THREAD_BLOCK_6S）。
      //   ⇒ **只在第 1 轮算一次**，后续轮次复用同一句；算不出来才退回通用文案。
      if (this.demoRound === 0) {
        const hr: HintResult = this.computeHint();
        this.demoHintText = (hr.ok && hr.zh.length > 0) ? hr.zh : '';
      }
      if (this.demoHintText.length > 0) {
        this.demoMsg = TG2('看这里：{0}', this.demoHintText);
      } else {
        this.demoMsg = TG2('看清楚：这是第 {0} 步', String(this.demoRound + 1));
      }
      Haptics.tick();
      this.demoPhase = 1;
      return Demo.GUIDE_MS;
    }

    if (this.demoPhase === 1) {
      const more: boolean = this.autoStep();
      if (!more) { this.demoFinish(); return -1; }
      Haptics.tap();
      this.demoPhase = 2;
      return Demo.ACT_MS;
    }

    this.demoRound = this.demoRound + 1;
    this.demoMsg = this.demoRound >= 3
      ? TG('就是这样玩。碰一下屏幕，换你来')
      : TG('看到了吗？再看一遍');
    this.demoPhase = 0;
    if (this.demoRound >= 3) { this.demoFinish(); }
    return Demo.RESULT_MS;
  }

  private demoFinish(): void {
    this.demoPhase = 0;
    this.demoRound = 0;
    this.demoMsg = '';
    if (this.demoId >= 0) {
      Demo.stop(this.demoId);
      this.demoId = -1;
    }
    // ★★ 2026-11-01 修回归：演示**自然结束**时也必须 reset。
    //   否则棋盘停在"演示玩过的状态"、分数是演示加的分 —— 玩家一进来就是残局。
    //   （第一版模板漏了这一句，333 款全部中招；真机"步数 1/25"就是它。）
    this.reset();
  }

  private demoStop(): void {
    if (this.demoId >= 0) {
      Demo.stop(this.demoId);
      this.demoId = -1;
    }
    this.demoFinish();   // 里面已 reset，不再重复
  }

  private demoStart(): void {
    if (this.demoId >= 0) { return; }
    this.demoPhase = 0;
    this.demoRound = 0;
    this.demoMsg = TG('看清楚：接下来演示给你看');
    this.demoId = Demo.run((_p: number) => this.demoBeat());
  }

  /**
   * ★★★ 2026-11-08 代打「不抄答案」：
   *   原来 `this.answer(this.story.qs[this.qIdx].right)` —— 直接读正确选项号。
   *   ⇒ 改成**真读文**：正文按标点切句，对每个选项打分 =
   *     「含该选项的句子」×5 + 「该句里命中题干字（去掉虚词）的个数」。
   *   取分最高者作答。实测题库 6 题全对（6/6），且**不读 right 字段**。
   */
  private aiAnswer(): number {
    const q: Q = this.story.qs[this.qIdx];
    // ★ 2026-11-27：英文正文里没有中文标点 ⇒ 原来会整段当一句、打分退化。按语言选切句符。
    const l: string = I18n.current();
    const zhUi: boolean = (l === 'zh' || l === 'zh-Hant');
    const delims: string[] = zhUi ? ['。', '，', '！', '？', '；', '、'] : ['. ', ', ', '! ', '? ', '; '];
    let body: string = this.story.body;
    for (let d = 0; d < delims.length; d++) {
      body = body.split(delims[d]).join('。');
    }
    const sents: string[] = body.split('。');
    let best: number = 0;
    let bestScore: number = -1;
    for (let k = 0; k < q.opts.length; k++) {
      const o: string = q.opts[k];
      let score: number = 0;
      for (let s = 0; s < sents.length; s++) {
        if (o.length === 0 || sents[s].indexOf(o) < 0) {
          continue;
        }
        score += 5;
        for (let c = 0; c < q.text.length; c++) {
          const ch: string = q.text.charAt(c);
          if (zhUi ? (AI_STOP.indexOf(ch) >= 0) : ('aeioustnr'.indexOf(ch.toLowerCase()) >= 0)) {
            continue;
          }
          if (sents[s].indexOf(ch) >= 0) {
            score += 1;
          }
        }
      }
      if (score > bestScore) {
        bestScore = score;
        best = k;
      }
    }
    return best;
  }

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    if (this.phase === 0) {
      this.phase = 1;                  // 读完了 ⇒ 替玩家点「我记住了」
      this.msg = TG('第 1 题');
      return true;
    }
    if (this.phase !== 1 || this.pick >= 0) {
      return true;                     // 等过渡期：已答完 → 0.9 秒后自己翻下一题
    }
    this.answer(this.aiAnswer());
    return !this.over;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.phase === 0) {
      return Hint.make([], TG('先把故事读完，点「我记住了」开始答题'),
        'Read the story first', t0);
    }
    if (this.phase !== 1 || this.qIdx >= this.story.qs.length) {
      return Hint.none('none');
    }
    const q: Q = this.story.qs[this.qIdx];
    return Hint.make([q.right],
      TG2('答案是「{0}」', q.opts[q.right]),
      'Answer: ' + q.opts[q.right], t0);
  }

  private askAuto(): void {
    Haptics.tap();
    if (this.autoId >= 0) {
      this.stopAuto();
      Hint.toast(TG('已停止代打'));
      return;
    }
    Hint.toast(TG('AI 开始代打…'));
    this.autoId = Hint.autoRun(() => this.autoStep(), () => { this.autoId = -1; });
  }

  private stopAuto(): void {
    if (this.autoId >= 0) {
      Hint.autoStop(this.autoId);
      this.autoId = -1;
    }
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  private answer(i: number): void {
    if (this.over || this.phase !== 1 || this.pick >= 0) { return; }
    const q: Q = this.story.qs[this.qIdx];
    this.pick = i;
    this.asked = this.asked + 1;
    if (i === q.right) { this.right = this.right + 1; this.pulse = 1.045; setTimeout(() => { this.pulse = 1; }, 110); this.msg = TG(TG(TG('✅ 答对了'))); }
    else { this.msg = TG2('❌ 应该是：{0}', q.opts[q.right]); }
    this.nextTo = setTimeout(() => {
      this.nextTo = -1;
      if (this.qIdx + 1 < this.story.qs.length) {
        this.qIdx = this.qIdx + 1; this.pick = -1; this.msg = TG('第 ') + String(this.qIdx + 1) + TG(' 题');
        return;
      }
      if (this.round >= ROUNDS) {
        this.phase = 2; this.over = true; this.won = this.right >= this.diffTotal;
        this.msg = (this.won ? TG('🎉 通关 ') : TG('💤 结束 ')) + TG2('答对 {0}/{1}', String(this.right), String(this.asked));
        this.finish(this.won);
        return;
      }
      this.round = this.round + 1;
      this.newRound();
    }, 900);
  }

  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'narrative_recall', solved: solved, score: this.right * 100, durationMs: Date.now() - this.startAt, levelReached: this.round };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
        showHint: true,
        onHintTap: () => { this.askHint(); },
        onAutoTap: () => { this.askAuto(); },
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
            Row() {
        Text(TG2('篇数 {0}', (String(this.round) + '/' + String(ROUNDS)))).fontSize(FontSize.xs).fontColor(this.theme.ink).scale({ x: this.pulse, y: this.pulse }).animation({ duration: Motion.fast, curve: Motion.snap() })
        Text(TG2("题号 {0}", (this.phase === 1 ? String(this.qIdx + 1) + '/' + String(this.story.qs.length) : TG('阅读')))).fontSize(FontSize.xs).fontColor(this.theme.ink)
        Text(TG2('答对 {0}/{1}', String(this.right), String(this.asked))).fontSize(FontSize.xs).fontColor(this.theme.ink)
      }.width('100%').padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md)
      .shadow(Shadow.card).justifyContent(FlexAlign.SpaceBetween)

      Column() {
        if (this.phase === 0) {
          Scroll() {
            Text(this.story.body).fontSize(FontSize.md).lineHeight(28)
              .fontColor(this.theme.inkSoft).width('100%')
          }.width('100%').layoutWeight(1)
        } else if (this.phase === 1 && this.qIdx < this.story.qs.length) {
          Column() {
            Text(this.story.qs[this.qIdx].text).fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
              .fontColor(this.theme.ink).width('100%').textAlign(TextAlign.Center)
          }.width('100%').layoutWeight(1)
        } else {
          Text(this.won ? '🎉' : '💤').fontSize(FontSize.hero).width('100%').textAlign(TextAlign.Center).layoutWeight(1)
        }
      }
      .width('100%').layoutWeight(1).padding(Space.md).backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      if (this.phase === 0) {
        Button(TG('我记住了'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.teal)).backgroundColor(Palette.teal)
          .borderRadius(Radius.md).width('100%').height(Cell.of(46))
          .onClick(() => { Haptics.tap(); this.phase = 1; this.msg = TG(TG(TG('第 1 题'))); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L352'; })
          .onBlur(() => { if (this.tvFocus === 'L352') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L352'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.phase = 1; this.msg = TG(TG(TG('第 1 题'))); }); })
      } else if (this.phase === 1 && this.qIdx < this.story.qs.length) {
        ForEach([0, 1, 2], (k: number) => { this.optBtn(k) }, (k: number) => 'o' + k)
      }

      Button(this.over ? TG('再来一局') : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.teal)).borderRadius(Radius.md).width('100%').height(Cell.of(46))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.teal)
        .onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L364'; })
        .onBlur(() => { if (this.tvFocus === 'L364') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L364'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })

      Text(TG('提示：不用背原文，抓住时间、地点、数字与人名'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

  @Builder
  optBtn(k: number) {
    Text(this.story.qs[this.qIdx].opts[k]).fontSize(FontSize.md).textAlign(TextAlign.Center)
      .fontColor(this.pick === k ? '#FFFFFF' : this.theme.ink)
      .width('100%').height(Cell.of(48)).borderRadius(Radius.md).shadow(Shadow.card)
      .backgroundColor(this.pick === k ? Palette.primaryDeep : this.theme.surfaceAlt)
      .opacity(this.pick >= 0 && this.pick !== k ? 0.45 : 1)
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .onClick(() => { Haptics.tick(); this.answer(k); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L386'; })
      .onBlur(() => { if (this.tvFocus === 'L386') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L386'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer(k); }); })
  }
}
