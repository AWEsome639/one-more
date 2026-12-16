/**
 * 几A几B / Bulls and Cows（第 413 款，逻辑·演绎推理）
 *
 * 规则：电脑想一个四位不重复数字（首位可为 0）；玩家每次猜四位不重复数字；反馈「aAbB」：
 *   A = 数字与位置都对；B = 数字对但位置错（双方都不重复，B = 公共数字数 − A）；猜中 4A0B 即胜；最多 8 次。
 * 提示（带讲解的解题器，三档 GameDiff）：
 *   · 维护候选集 cands = 与历史所有反馈一致的四位不重复数字（初始 5040 个）；
 *   · easy  : 取候选首个（仍会按反馈筛选）；
 *   · normal: 评估 24 个固定开局池；候选 ≤160 时连同全部候选一起评估；评分（最坏桶小 → 猜中候选优先 → 字典序）；
 *   · hard  : 候选 ≤300 时连同候选评估，并以「桶分布熵更大（Σ c·ln c 更小）」破平；其余同 normal；
 *   · 最坏桶 = 对该猜法反馈后最大一组的候选数（提示告诉玩家「最坏反馈也只会留下 M 个候选」）。
 * 自测 BULLTEST t1..t8；日志 BULLS_GUESS / BULLS_HINT / BULLSEND。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';

const BULLS_MAX: number = 8;
const HINT_POOL: string[] = ['1234', '5678', '9012', '3456', '7890', '1357', '2468', '0246', '1579', '3580', '1470', '2581', '3692', '4703', '5814', '6925', '7036', '8147', '9258', '0369', '0123', '2345', '6789', '4321'];

@Component
export struct GBulls {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private input: string = '';
  @State private history: string[] = [];
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private allCodes: string[] = [];
  private cands: string[] = [];
  private secret: string = '';
  private forceSecret: string = '';
  private lastSolved: boolean = false;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.ensure();
    this.reset();
    this.startedAt = Date.now();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); this.startedAt = Date.now(); }

  // ───────── 数据与纯函数 ─────────

  private ensure(): void {
    if (this.allCodes.length > 0) { return; }
    const out: string[] = [];
    for (let a = 0; a < 10; a++) {
      for (let b = 0; b < 10; b++) {
        if (b === a) { continue; }
        for (let c = 0; c < 10; c++) {
          if (c === a || c === b) { continue; }
          for (let d = 0; d < 10; d++) {
            if (d === a || d === b || d === c) { continue; }
            out.push(String(a) + String(b) + String(c) + String(d));
          }
        }
      }
    }
    this.allCodes = out;
  }

  private aCount(g: string, s: string): number {
    let a: number = 0;
    for (let i = 0; i < 4; i++) { if (g.charAt(i) === s.charAt(i)) { a++; } }
    return a;
  }

  private commonCount(g: string, s: string): number {
    let c: number = 0;
    for (let i = 0; i < 4; i++) { if (s.indexOf(g.charAt(i)) >= 0) { c++; } }
    return c;
  }

  /** 反馈字符串，如 "2A1B" */
  private feedback(g: string, s: string): string {
    const a: number = this.aCount(g, s);
    const b: number = this.commonCount(g, s) - a;
    return String(a) + 'A' + String(b) + 'B';
  }

  private validCode(g: string): boolean {
    if (g.length !== 4) { return false; }
    for (let i = 0; i < 4; i++) {
      const ch: string = g.charAt(i);
      if (ch < '0' || ch > '9') { return false; }
      if (g.indexOf(ch) !== i) { return false; }
    }
    return true;
  }

  /** 对候选集合按反馈筛选，返回新数组 */
  private filterCands(list: string[], g: string, f: string): string[] {
    const out: string[] = [];
    for (let i = 0; i < list.length; i++) {
      if (this.feedback(g, list[i]) === f) { out.push(list[i]); }
    }
    return out;
  }

  /** 猜 g 时最坏一组的候选数 */
  private worstBucket(g: string): number {
    const counts: number[] = this.zeroCounts();
    for (let i = 0; i < this.cands.length; i++) {
      const s: string = this.cands[i];
      const a: number = this.aCount(g, s);
      const b: number = this.commonCount(g, s) - a;
      counts[a * 5 + b] += 1;
    }
    let w: number = 0;
    for (let k = 0; k < 25; k++) { if (counts[k] > w) { w = counts[k]; } }
    return w;
  }

  private zeroCounts(): number[] {
    return [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
  }

  /**
   * 提示选点：返回 [建议猜测, 最坏一组的候选数]。
   * diff 0=easy 候选首个；diff 1=normal；diff 2=hard（熵破平）。
   */
  private pickHint(diff: number): string[] {
    const n: number = this.cands.length;
    if (n <= 0) { return ['', '0']; }
    if (diff === 0 || n <= 2) {
      const g0: string = this.cands[0];
      return [g0, String(this.worstBucket(g0))];
    }
    const cut: number = diff === 1 ? 160 : 300;
    let guesses: string[] = HINT_POOL;
    if (n <= cut) {
      const merged: string[] = [];
      for (let i = 0; i < HINT_POOL.length; i++) { merged.push(HINT_POOL[i]); }
      for (let i = 0; i < n; i++) {
        if (merged.indexOf(this.cands[i]) < 0) { merged.push(this.cands[i]); }
      }
      guesses = merged;
    }
    let bestG: string = guesses[0];
    let bestW: number = 1000000;
    let bestInc: number = 2;
    let bestPen: number = 1e300;
    for (let gi = 0; gi < guesses.length; gi++) {
      const g: string = guesses[gi];
      const counts: number[] = this.zeroCounts();
      let w: number = 0;
      for (let i = 0; i < n; i++) {
        const s: string = this.cands[i];
        const a: number = this.aCount(g, s);
        const b: number = this.commonCount(g, s) - a;
        counts[a * 5 + b] += 1;
      }
      let pen: number = 0;
      for (let k = 0; k < 25; k++) {
        const c: number = counts[k];
        if (c > w) { w = c; }
        if (c > 0) { pen += c * Math.log(c); }
      }
      const inc: number = this.cands.indexOf(g) >= 0 ? 0 : 1;
      let better: boolean = false;
      if (w !== bestW) { better = w < bestW; }
      else if (inc !== bestInc) { better = inc < bestInc; }
      else if (diff === 2 && pen !== bestPen) { better = pen < bestPen; }
      else { better = g < bestG; }
      if (better) { bestG = g; bestW = w; bestInc = inc; bestPen = pen; }
    }
    return [bestG, String(bestW)];
  }

  private remaining(): number { return BULLS_MAX - this.history.length; }

  // ───────── 流程 ─────────

  private reset(): void {
    this.ensure();
    this.secret = this.forceSecret.length > 0 ? this.forceSecret : this.allCodes[Math.floor(Math.random() * this.allCodes.length)];
    this.cands = this.allCodes.slice();
    this.input = '';
    this.history = [];
    this.over = false;
    this.lastSolved = false;
    this.msg = TG('电脑想了一个四位不重复的数字（首位可以是 0）。你每次猜一个四位不重复的数字，电脑回答「几A几B」：A = 数字和位置都对；B = 数字对但位置不对。猜中 4A 即胜；最多 8 次。');
    this.tickN++;
  }

  private tapDigit(d: string): void {
    if (this.over) { return; }
    if (this.input.length >= 4) { return; }
    if (this.input.indexOf(d) >= 0) { return; }
    this.input = this.input + d;
    Haptics.tap();
    this.tickN++;
  }

  private delDigit(): void {
    if (this.over || this.input.length === 0) { return; }
    this.input = this.input.substring(0, this.input.length - 1);
    Haptics.tap();
    this.tickN++;
  }

  private submit(): void {
    if (this.over) { return; }
    const g: string = this.input;
    if (!this.validCode(g)) {
      this.msg = TG('输入需为 4 个不重复的数字');
      this.tickN++;
      return;
    }
    for (let i = 0; i < this.history.length; i++) {
      if (this.history[i].indexOf(g + ' → ') === 0) {
        this.msg = TG('已经猜过这个数字');
        this.tickN++;
        return;
      }
    }
    const f: string = this.feedback(g, this.secret);
    const n: number = this.history.length + 1;
    this.history = this.history.concat([g + ' → ' + f]);
    this.cands = this.filterCands(this.cands, g, f);
    this.input = '';
    Haptics.tap();
    if (f === '4A0B') {
      this.finish(true, n);
      return;
    }
    console.info('BULLS_GUESS guess=' + g + ' feedback=' + f + ' used=' + String(n) + ' candidates=' + String(this.cands.length));
    if (n >= BULLS_MAX) {
      this.finish(false, n);
      return;
    }
    this.msg = TG('反馈：') + f + ' · ' + TG('剩余机会') + ' ' + String(this.remaining()) + ' / ' + String(BULLS_MAX);
    this.tickN++;
  }

  private finish(won: boolean, n: number): void {
    this.over = true;
    this.lastSolved = won;
    if (won) {
      this.msg = TG('猜中了！') + ' ' + this.secret + ' · ' + String(n) + ' / ' + String(BULLS_MAX);
    } else {
      this.msg = TG('机会用完了，答案是') + ' ' + this.secret;
    }
    this.tickN++;
    if (this.testing) { return; }
    console.info('BULLSEND solved=' + String(won) + ' guesses=' + String(n) + ' secret=' + this.secret);
    LanRace.noteDone();
    const res: GameResult = { gameId: 'bulls_cows', solved: won, score: won ? 100 + (BULLS_MAX - n) * 10 : 20, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over) { return; }
    const diff: number = GameDiff.of('bulls_cows');
    const res: string[] = this.pickHint(diff);
    const g: string = res[0];
    const w: number = Number.parseInt(res[1], 10);
    this.msg = TG('提示：候选还有') + ' ' + String(this.cands.length) + TG(' 个。建议猜') + ' ' + g + TG('；最坏反馈也只会留下') + ' ' + String(w) + TG(' 个候选。');
    console.info('BULLS_HINT diff=' + String(diff) + ' candidates=' + String(this.cands.length) + ' guess=' + g + ' worst=' + String(w));
    this.tickN++;
  }

  // ───────── 自测 ─────────

  private typeGuess(g: string): void {
    for (let i = 0; i < g.length; i++) { this.tapDigit(g.charAt(i)); }
  }

  private runSelfTest(): void {
    this.testing = true;
    this.ensure();
    // t1 候选空间 5040 个四位不重复数字
    const t1: boolean = this.allCodes.length === 5040 && this.allCodes[0] === '0123' && this.allCodes[5039] === '9876' && this.allCodes.indexOf('1234') === 568;
    // t2 反馈函数
    const t2: boolean = this.feedback('1234', '1234') === '4A0B' && this.feedback('1234', '1243') === '2A2B'
      && this.feedback('1234', '4321') === '0A4B' && this.feedback('1234', '5678') === '0A0B'
      && this.feedback('1234', '1256') === '2A0B' && this.feedback('0123', '5072') === '0A2B';
    // t3 候选筛选计数（Python 独立基线）
    const t3: boolean = this.filterCands(this.allCodes, '1234', '0A0B').length === 360
      && this.filterCands(this.allCodes, '1234', '2A0B').length === 180
      && this.filterCands(this.allCodes, '1234', '2A2B').length === 6
      && this.filterCands(this.allCodes, '1234', '1A2B').length === 216;
    // t4 输入校验 / 重复拒绝 / 非法提交
    this.forceSecret = '5678';
    this.reset();
    this.typeGuess('1122');
    const inputOk: boolean = this.input === '12';
    this.submit();
    const invalidOk: boolean = !this.over && this.msg === TG('输入需为 4 个不重复的数字') && this.history.length === 0;
    this.typeGuess('34');
    this.submit();
    const firstLine: string = this.history.length === 1 ? this.history[0] : '';
    this.typeGuess('1234');
    this.submit();
    const t4: boolean = inputOk && invalidOk && firstLine === '1234 → 0A0B' && this.history.length === 1 && this.msg === TG('已经猜过这个数字');
    // t5 猜中流程 + 得分
    this.reset();
    this.typeGuess('1234');
    this.submit();
    const midOk: boolean = !this.over && this.msg.indexOf('0A0B') >= 0 && this.remaining() === 7 && this.cands.length === 360;
    this.typeGuess('5678');
    this.submit();
    const t5: boolean = midOk && this.over && this.lastSolved && this.history.length === 2 && this.msg.indexOf(TG('猜中了！')) === 0 && this.msg.indexOf('5678') > 0;
    // t6 8 次用尽告负
    this.forceSecret = '9876';
    this.reset();
    const wrongs: string[] = ['0123', '0124', '0125', '0126', '0127', '0128', '0129', '0134'];
    for (let i = 0; i < wrongs.length; i++) {
      if (this.over) { break; }
      this.typeGuess(wrongs[i]);
      this.submit();
    }
    const t6: boolean = this.over && !this.lastSolved && this.history.length === 8 && this.msg.indexOf(TG('机会用完了，答案是')) === 0 && this.msg.indexOf('9876') > 0;
    // t7 提示基线：初始 normal/hard → 0123（最坏 1440）；1234→1A2B 后 C=216 → easy 0124/80、normal 3456/62、hard 3456/62；C=1 → 该候选
    this.forceSecret = '5072';
    this.reset();
    const h0n: string[] = this.pickHint(1);
    const h0h: string[] = this.pickHint(2);
    this.cands = this.filterCands(this.allCodes, '1234', '1A2B');
    const h1e: string[] = this.pickHint(0);
    const h1n: string[] = this.pickHint(1);
    const h1h: string[] = this.pickHint(2);
    this.cands = ['5072'];
    const h2n: string[] = this.pickHint(1);
    const h2h: string[] = this.pickHint(2);
    const t7: boolean = h0n[0] === '0123' && h0n[1] === '1440' && h0h[0] === '0123' && h0h[1] === '1440'
      && h1e[0] === '0124' && h1e[1] === '80' && h1n[0] === '3456' && h1n[1] === '62' && h1h[0] === '3456' && h1h[1] === '62'
      && h2n[0] === '5072' && h2n[1] === '1' && h2h[0] === '5072' && h2h[1] === '1';
    // t8 跟随 hard 提示自动解题（秘密 5072）：≤8 次必胜
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    this.reset();
    let guard: number = 0;
    while (!this.over && guard < 12) {
      guard++;
      const g: string = this.pickHint(2)[0];
      this.typeGuess(g);
      this.submit();
    }
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t8n: number = this.history.length;
    const t8: boolean = this.over && this.lastSolved && t8n <= BULLS_MAX && this.msg.indexOf('5072') > 0;

    this.testing = false;
    this.forceSecret = '';
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('BULLTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t8guesses=' + String(t8n));
  }

  // ───────── 界面 ─────────

  private digitsRow(lo: number): number[] {
    if (lo === 0) { return [0, 1, 2, 3, 4]; }
    return [5, 6, 7, 8, 9];
  }

  private slot(i: number): string {
    return this.input.length > i ? this.input.charAt(i) : '·';
  }

  private slots(): number[] { return [0, 1, 2, 3]; }

  private halves(): number[] { return [0, 1]; }

  /** 历史记录合成一段文本（自动换行、最多 4 行；避免逐行堆叠把下方按钮挤出窄屏） */
  private historyText(): string {
    let s: string = '';
    for (let i = 0; i < this.history.length; i++) {
      s = s + (i > 0 ? '   ' : '') + String(i + 1) + '. ' + this.history[i];
    }
    return s;
  }

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('几A几B')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('剩余机会') + ' ' + String(this.remaining()) + ' / ' + String(BULLS_MAX)).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Text(TG('你的猜测')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%')
      Row({ space: Space.sm }) {
        ForEach(this.slots(), (i: number) => {
          Text(this.slot(i)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
            .fontColor(this.theme.ink).width(40).height(44).borderRadius(Radius.sm)
            .backgroundColor(this.theme.surfaceAlt)
        }, (i: number) => 'slot' + String(i))
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Text(TG('最近猜测')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%')
      Text(this.historyText()).fontSize(FontSize.xs).fontColor(this.theme.ink).width('100%').textAlign(TextAlign.Center)
        .maxLines(4).textOverflow({ overflow: TextOverflow.Ellipsis })

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      ForEach(this.halves(), (half: number) => {
        Row({ space: Space.xxs }) {
          ForEach(this.digitsRow(half), (d: number) => {
            Button(String(d)).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(42).layoutWeight(1)
              .padding({ left: 0, right: 0 })
              .enabled(!this.over)
              .onClick(() => { this.tapDigit(String(d)); })
          }, (d: number) => 'dg' + String(d))
        }
        .width('100%')
      }, (half: number) => 'half' + String(half))

      Row({ space: Space.xs }) {
        Button(TG('删除')).fontSize(FontSize.sm).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).height(40).layoutWeight(1)
          .enabled(!this.over)
          .onClick(() => { this.delDigit(); })
        Button(TG('确定')).fontSize(FontSize.sm).fontColor('#FFFFFF').backgroundColor(Palette.violet).height(40).layoutWeight(1)
          .enabled(!this.over && this.input.length === 4)
          .onClick(() => { this.submit(); })
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Button(TG('提示')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).layoutWeight(1)
          .enabled(!this.over)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      Text(TG('规则：猜 4 位不重复数字；A=数字与位置都对，B=数字对但位置错；猜中 4A 即胜，最多 8 次。提示会给出建议猜法与最坏候选数。'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(4)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
