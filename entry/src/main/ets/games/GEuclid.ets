/**
 * 欧几里得游戏 / Euclid's Game（第 422 款，数学·两数博弈）
 *
 * 规则：两数初始为正整数。每步把较大的数减去较小数的任意正倍数 k（1 ≤ k ≤ floor(大/小)，结果 ≥ 0）；若把某个数减到 0，走出这一步的人立即获胜（若两数相等，减 1 倍即得 0 获胜）。没有和棋。
 * 数学：记大数 H ≥ 小数 L。H = L 时为必胜位（直接减到 0）；H > L 时：必败态（P 位）⇔ H / L < φ（φ=(1+√5)/2≈1.618）。P 位只能减 1 倍且必回必胜位；H / L ≥ φ 时必有一步（减某 k 倍）把局面交给 P 位。
 * 难度（GameDiff.of('euclid')）：简单 初始 (7,2) / 提示 3 次 / AI 随机合法 k；普通 初始 (12,5) / 提示 2 次 / AI 贪心（能整除立刻减到 0，否则固定取最大倍数 q=floor(H/L)——非完美，如 (18,5) 取 k=3 会留下 (3,5)=(5,3) 给对手胜势）；困难 初始 (18,5) / 提示 1 次 / AI 完美（有到 0 或到 P 位的 k 就取之，否则只能减 1 倍）。
 * AI 提示：大数能被小数整除 → 「直接减 q 倍到 0 立刻获胜」；否则当前为必胜位 → 给出 hardK 并解释必败态比值 φ；当前为必败态 → 说明只能减 1 倍、无必胜着；提示用尽复用旧文案。
 * 计分：玩家获胜 solved=true score=100；失败 solved=false score=玩家本局步数 × 10。
 * 自测 EUCLIDTEST t1..t8；日志 EUCLIDSTART / EUCLID_HINT / EUCLIDPLAYER / EUCLIDAI / EUCLIDEND。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';

@Component
export struct GEuclid {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private a: number = 18;
  @State private b: number = 5;
  @State private hintsMax: number = 1;
  @State private hintsLeft: number = 1;
  @State private turn: number = 0; // 0 玩家 1 电脑思考
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;

  private diff: number = 2;
  private turnsByPlayer: number = 0;
  private aiToken: number = 0;
  private startedAt: number = 0;
  private winTbl: boolean[][] = [];
  private testing: boolean = false;

  aboutToAppear(): void {
    console.info('LANGBG game=euclid lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('euclid');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('euclid');
    console.info('RULESINTRO game=euclid plays=' + String(ProgressStore.playsOf('euclid')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.buildTable();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 参数与基础 ─────────

  private initA(diff: number): number { return diff <= 0 ? 7 : (diff === 1 ? 12 : 18); }
  private initB(diff: number): number { return diff <= 0 ? 2 : 5; }
  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private bigOf(a: number, b: number): number { return a >= b ? a : b; }
  private smallOf(a: number, b: number): number { return a >= b ? b : a; }
  private maxKOf(a: number, b: number): number {
    if (a <= 0 || b <= 0) { return 0; }
    const big: number = this.bigOf(a, b);
    const small: number = this.smallOf(a, b);
    return Math.floor(big / small);
  }

  private isLegalK(a: number, b: number, k: number): boolean {
    const q: number = this.maxKOf(a, b);
    return k >= 1 && k <= q && Math.floor(k) === k;
  }

  /** 执行减 k 倍：只动较大数（相等时动 A），返回 [新 a, 新 b] */
  private applyK(a: number, b: number, k: number): number[] {
    if (a >= b) { return [a - k * b, b]; }
    return [a, b - k * a];
  }

  private scoreOf(solved: boolean, turns: number): number { return solved ? 100 : turns * 10; }

  // ───────── DP 与 φ 判定 ─────────

  private buildTable(): void {
    const N: number = 36;
    const tbl: boolean[][] = [];
    for (let i = 0; i <= N; i++) {
      const row: boolean[] = [];
      for (let j = 0; j <= N; j++) { row.push(false); }
      tbl.push(row);
    }
    for (let big = 1; big <= N; big++) {
      for (let small = 1; small <= big; small++) {
        const q: number = Math.floor(big / small);
        let w: boolean = false;
        for (let k = 1; k <= q && !w; k++) {
          const r: number = big - k * small;
          if (r === 0) { w = true; }
          else {
            const nb: number = r >= small ? r : small;
            const ns: number = r >= small ? small : r;
            if (!tbl[nb][ns]) { w = true; }
          }
        }
        tbl[big][small] = w;
        tbl[small][big] = w;
      }
    }
    this.winTbl = tbl;
  }

  private winOf(a: number, b: number): boolean { return this.winTbl[a][b]; }

  /** 必败态公式：两数不等且 大/小 < φ */
  private isP(a: number, b: number): boolean {
    if (a === b) { return false; }
    const big: number = this.bigOf(a, b);
    const small: number = this.smallOf(a, b);
    return big < 1.618033988749895 * small;
  }

  // ───────── AI ─────────

  /** 困难：有立刻到 0 的 k（>=q，仅当整除时 q 可行）或能交给 P 位的 k 就取；必败态只有 1 倍可选 */
  private hardK(a: number, b: number): number {
    const big: number = this.bigOf(a, b);
    const small: number = this.smallOf(a, b);
    const q: number = Math.floor(big / small);
    for (let k = 1; k <= q; k++) {
      const r: number = big - k * small;
      if (r === 0) { return k; }
      if (this.isP(r, small)) { return k; }
    }
    return 1;
  }

  /** 普通：能整除就减到 0；否则贪心取最大倍数 q（会错失部分必胜着） */
  private normalK(a: number, b: number): number {
    return this.maxKOf(a, b);
  }

  /** 简单：在 1..q 中均匀随机 */
  private easyK(a: number, b: number): number {
    const q: number = this.maxKOf(a, b);
    let k: number = Math.floor(Math.random() * q) + 1;
    if (k < 1) { k = 1; }
    if (k > q) { k = q; }
    return k;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.diff = GameDiff.of('euclid');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.a = this.initA(this.diff);
    this.b = this.initB(this.diff);
    this.turn = 0;
    this.over = false;
    this.turnsByPlayer = 0;
    this.aiToken++;
    this.msg = TG2('两数分别为 {0} 与 {1}。每步把较大数减去较小数的任意正倍数（结果不能为负）；把任一数变成 0 就获胜。轮到你了！', this.a, this.b);
    this.startedAt = Date.now();
    this.tickN++;
    console.info('EUCLIDSTART diff=' + String(this.diff) + ' a=' + String(this.a) + ' b=' + String(this.b) + ' hints=' + String(this.hintsMax));
  }

  private options(): number[] {
    const out: number[] = [];
    if (this.a <= 0 || this.b <= 0) { return out; }
    const q: number = this.maxKOf(this.a, this.b);
    for (let k = 1; k <= q; k++) { out.push(k); }
    return out;
  }

  private isImmediate(k: number): boolean {
    const big: number = this.bigOf(this.a, this.b);
    const small: number = this.smallOf(this.a, this.b);
    return big - k * small === 0;
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    const big: number = this.bigOf(this.a, this.b);
    const small: number = this.smallOf(this.a, this.b);
    const q: number = Math.floor(big / small);
    if (big % small === 0) {
      this.msg = TG2('提示：大数正好是小数的 {0} 倍——直接减 {0} 倍把它变成 0，立刻获胜！', q);
      console.info('EUCLID_HINT immediate q=' + String(q) + ' hintsLeft=' + String(this.hintsLeft));
    } else if (this.isP(this.a, this.b)) {
      this.msg = TG('提示：当前两数之比 < φ≈1.618，是必败态——只能减 1 倍，之后对手会拿到必胜位。如果对手不是完美 AI，仍可能失误，走一步看看。');
      console.info('EUCLID_HINT win=false piles=' + String(this.a) + ',' + String(this.b) + ' hintsLeft=' + String(this.hintsLeft));
    } else {
      const k: number = this.hardK(this.a, this.b);
      const r: number[] = this.applyK(this.a, this.b, k);
      this.msg = TG2('提示：减 {0} 倍！两数之比小于 φ≈1.618（黄金比例）且两数不等时是必败态；当前大数 ≥ φ×小数，你有必胜着。', k);
      console.info('EUCLID_HINT win=true k=' + String(k) + ' next=' + String(r[0]) + ',' + String(r[1]) + ' hintsLeft=' + String(this.hintsLeft));
    }
    this.tickN++;
  }

  private playerMove(k: number): void {
    if (this.turn !== 0 || this.over) { return; }
    if (!this.isLegalK(this.a, this.b, k)) { return; }
    Haptics.tap();
    const r: number[] = this.applyK(this.a, this.b, k);
    this.a = r[0];
    this.b = r[1];
    this.turnsByPlayer += 1;
    this.tickN++;
    console.info('EUCLID_PLAYER diff=' + String(this.diff) + ' k=' + String(k) + ' a=' + String(this.a) + ' b=' + String(this.b) + ' turns=' + String(this.turnsByPlayer));
    if (this.a === 0 || this.b === 0) {
      this.over = true;
      this.turn = 0;
      this.msg = TG('漂亮！你把其中一个数减到了 0，赢了电脑！');
      this.tickN++;
      this.finish(true);
      return;
    }
    this.turn = 1;
    this.msg = TG2('你：减 {0} 倍。电脑思考中…', k);
    this.tickN++;
    const tk: number = ++this.aiToken;
    setTimeout(() => { if (tk === this.aiToken) { this.aiPlay(); } }, 600);
  }

  private aiPlay(): void {
    if (this.over || this.turn !== 1) { return; }
    const q: number = this.maxKOf(this.a, this.b);
    let k: number = 1;
    if (this.diff <= 0) { k = this.easyK(this.a, this.b); }
    else if (this.diff === 1) { k = this.normalK(this.a, this.b); }
    else { k = this.hardK(this.a, this.b); }
    if (!this.isLegalK(this.a, this.b, k)) { k = 1; }
    const r: number[] = this.applyK(this.a, this.b, k);
    this.a = r[0];
    this.b = r[1];
    this.tickN++;
    console.info('EUCLID_AI diff=' + String(this.diff) + ' k=' + String(k) + ' a=' + String(this.a) + ' b=' + String(this.b));
    if (this.a === 0 || this.b === 0) {
      this.over = true;
      this.turn = 0;
      this.msg = TG2('电脑：减 {0} 倍，把数减到了 0。你输了这一局。', k);
      this.tickN++;
      this.finish(false);
      return;
    }
    this.turn = 0;
    this.msg = TG2('电脑：减 {0} 倍。现在轮到你了，两数还有 ({1}, {2})。', k, this.a, this.b);
    this.tickN++;
  }

  private finish(solved: boolean): void {
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const score: number = this.scoreOf(solved, this.turnsByPlayer);
    if (this.testing) { return; }
    console.info('EUCLIDEND solved=' + String(solved) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' turns=' + String(this.turnsByPlayer) + ' hintsUsed=' + String(hintsUsed));
    LanRace.noteDone();
    const res: GameResult = { gameId: 'euclid', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    // t1 三档初始盘面与提示次数
    const t1: boolean = this.initA(0) === 7 && this.initB(0) === 2 && this.initA(1) === 12 && this.initB(1) === 5
      && this.initA(2) === 18 && this.initB(2) === 5 && this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1;
    // t2 φ 公式 vs DP 全表（1..24 共 576 状态）+ 已知 P/N 位
    let cross: boolean = true;
    for (let x = 1; x <= 24; x++) {
      for (let y = 1; y <= 24; y++) {
        if (this.isP(x, y) !== !this.winOf(x, y)) { cross = false; }
      }
    }
    const t2: boolean = cross && this.isP(3, 2) && this.isP(4, 3) && this.isP(5, 4) && this.isP(7, 5) && this.isP(8, 5)
      && this.isP(21, 13) && !this.isP(13, 8) && !this.isP(34, 21) && !this.isP(5, 3) && !this.isP(12, 7)
      && !this.isP(1, 1) && !this.isP(4, 4);
    // t3 倍数上限、合法性、执行
    const r1: number[] = this.applyK(18, 5, 2);
    const r2: number[] = this.applyK(5, 18, 1);
    const r3: number[] = this.applyK(12, 5, 2);
    const r4: number[] = this.applyK(7, 2, 3);
    const r5: number[] = this.applyK(4, 4, 1);
    const t3: boolean = this.maxKOf(18, 5) === 3 && this.maxKOf(7, 2) === 3 && this.maxKOf(12, 5) === 2
      && this.maxKOf(2, 1) === 2 && this.maxKOf(3, 2) === 1 && this.maxKOf(5, 18) === 3
      && r1[0] === 8 && r1[1] === 5 && r2[0] === 5 && r2[1] === 13 && r3[0] === 2 && r3[1] === 5
      && r4[0] === 1 && r4[1] === 2 && r5[0] === 0 && r5[1] === 4
      && this.isLegalK(18, 5, 1) && this.isLegalK(18, 5, 3) && !this.isLegalK(18, 5, 0)
      && !this.isLegalK(18, 5, 4) && !this.isLegalK(3, 2, 2) && this.isLegalK(2, 1, 2);
    // t4 DP 关键值
    const t4: boolean = this.winOf(7, 2) && this.winOf(12, 5) && this.winOf(18, 5) && !this.winOf(3, 2) && !this.winOf(4, 3)
      && !this.winOf(7, 5) && !this.winOf(8, 5) && this.winOf(2, 1) && this.winOf(4, 4) && !this.winOf(5, 4)
      && this.winOf(9, 4) && !this.winOf(21, 13) && this.winOf(34, 21);
    // t5 困难 AI：1..24 全部状态合法；N 位必到 0 或到 P 位；P 位只能减 1 倍且必回 N 位；核首着
    let hardOk: boolean = true;
    for (let x = 1; x <= 24; x++) {
      for (let y = 1; y <= 24; y++) {
        const k: number = this.hardK(x, y);
        if (!this.isLegalK(x, y, k)) { hardOk = false; continue; }
        const r: number[] = this.applyK(x, y, k);
        if (this.winOf(x, y)) {
          if (r[0] !== 0 && r[1] !== 0) {
            const nb: number = this.bigOf(r[0], r[1]);
            const ns: number = this.smallOf(r[0], r[1]);
            if (this.winOf(nb, ns)) { hardOk = false; }
          }
        } else {
          if (k !== 1) { hardOk = false; }
          if (r[0] !== 0 && r[1] !== 0) {
            const nb: number = this.bigOf(r[0], r[1]);
            const ns: number = this.smallOf(r[0], r[1]);
            if (!this.winOf(nb, ns)) { hardOk = false; }
          }
        }
      }
    }
    const t5: boolean = hardOk && this.hardK(7, 2) === 2 && this.hardK(12, 5) === 1 && this.hardK(18, 5) === 2
      && this.hardK(2, 1) === 2 && this.hardK(4, 4) === 1 && this.hardK(8, 5) === 1 && this.hardK(3, 2) === 1
      && this.hardK(13, 5) === 1;
    // t6 普通 AI：固定取最大倍数 q；能整除立即到 0；确认它在非整除时可能错失必胜着
    const nr1: number[] = this.applyK(18, 5, this.normalK(18, 5));
    const nr2: number[] = this.applyK(7, 2, this.normalK(7, 2));
    const nr3: number[] = this.applyK(12, 5, this.normalK(12, 5));
    const t6: boolean = this.normalK(7, 2) === 3 && this.normalK(12, 5) === 2 && this.normalK(18, 5) === 3
      && this.normalK(13, 5) === 2 && this.normalK(17, 3) === 5 && this.normalK(2, 1) === 2 && this.normalK(3, 2) === 1
      && this.normalK(8, 4) === 2 && nr1[0] === 3 && nr1[1] === 5 && nr2[0] === 1 && nr2[1] === 2 && nr3[0] === 2 && nr3[1] === 5
      && this.winOf(5, 3) && this.winOf(2, 1) && this.winOf(5, 2) && this.normalK(18, 5) !== this.hardK(18, 5)
      && this.normalK(7, 2) !== this.hardK(7, 2) && this.normalK(12, 5) !== this.hardK(12, 5);
    // t7 简单 AI：随机返回值在 1..q 且总数严格减少；四次样本状态各 25 次
    let easyOk: boolean = true;
    const ea: number[] = [18, 7, 2, 3];
    const eb: number[] = [5, 2, 1, 2];
    for (let s = 0; s < 4; s++) {
      for (let i = 0; i < 25; i++) {
        const x: number = ea[s];
        const y: number = eb[s];
        const k: number = this.easyK(x, y);
        if (!this.isLegalK(x, y, k)) { easyOk = false; continue; }
        const r: number[] = this.applyK(x, y, k);
        if (r[0] < 0 || r[1] < 0 || r[0] + r[1] >= x + y) { easyOk = false; }
      }
    }
    const t7: boolean = easyOk;
    // t8 计分与首着结论：三档初始盘面皆 N（玩家先手可胜）且困难首着都到 P 位；得分规则
    const h1: number[] = this.applyK(7, 2, this.hardK(7, 2));
    const h2: number[] = this.applyK(12, 5, this.hardK(12, 5));
    const h3: number[] = this.applyK(18, 5, this.hardK(18, 5));
    const t8: boolean = this.winOf(7, 2) && this.winOf(12, 5) && this.winOf(18, 5)
      && this.isP(h1[0], h1[1]) && this.isP(h2[0], h2[1]) && this.isP(h3[0], h3[1])
      && this.maxKOf(1, 0) === 0 && this.maxKOf(0, 5) === 0 && this.maxKOf(0, 0) === 0
      && this.scoreOf(true, 3) === 100 && this.scoreOf(false, 0) === 0 && this.scoreOf(false, 3) === 30 && this.scoreOf(false, 4) === 40;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('EUCLIDTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private bigNumber(): number { return this.bigOf(this.a, this.b); }
  private smallNumber(): number { return this.smallOf(this.a, this.b); }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC752：语言文化背景推广批次2——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC745：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC727：豆包CLI原生原创水粉插画《紫橙小松鼠分装浆果》。仅已读紧凑态放按钮下作纯装饰；无文字/点击/判定，展开规则时隐藏，不改变玩法/计分/AI/存档。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.euclid_squirrels_berries_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('欧几里得游戏')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text('φ ≈ 1.618').fontSize(FontSize.sm).fontColor(Palette.amber)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(this.turn === 0 ? ('🧮 ' + TG('你的回合')) : ('🤖 ' + TG('电脑思考中…'))).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).layoutWeight(1)
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
          Text('A').fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
          Text(String(this.a)).fontSize(46).fontWeight(FontWeight.Bold).fontColor(this.a === 0 ? this.theme.inkSoft : Palette.violet)
        }
        .layoutWeight(1).padding({ top: 8, bottom: 8 }).backgroundColor(this.theme.surfaceAlt).borderRadius(14)

        Column({ space: 2 }) {
          Text('B').fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
          Text(String(this.b)).fontSize(46).fontWeight(FontWeight.Bold).fontColor(this.b === 0 ? this.theme.inkSoft : Palette.violet)
        }
        .layoutWeight(1).padding({ top: 8, bottom: 8 }).backgroundColor(this.theme.surfaceAlt).borderRadius(14)
      }
      .width('100%')

      if (!this.over) {
        Text(TG2('把大数 {0} 减去小数 {1} 的倍数：', this.bigNumber(), this.smallNumber())).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
          .width('100%').textAlign(TextAlign.Center)

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(this.options(), (k: number) => {
            Button(TG2('减 {0} 倍', k)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .backgroundColor(this.isImmediate(k) ? Palette.emerald : Palette.violet)
              .height(40).width('48%').margin({ bottom: 4 }).padding({ left: 2, right: 2 })
              .enabled(this.turn === 0 && !this.over)
              .onClick(() => { this.playerMove(k); })
          }, (k: number) => 'opt' + String(k) + '_' + String(this.a) + '_' + String(this.b))
        }
        .width('100%')
      }

      Row({ space: Space.xs }) {
        Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .padding({ left: 2, right: 2 })
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .enabled(!this.over && this.turn === 0)
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      if (this.showHelp) {
        Text(TG('规则：两数正整数；每步把较大数减去较小数的任意正倍数（结果≥0）；谁把任一数减到 0 谁获胜。两数之比 ≥ φ≈1.618（且不等）时是必胜位，可一步交给必败态；困难电脑每步都这样走。'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(6)
      }


          }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.lg })
    .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .align(Alignment.Center)
    }
    .width('100%').height('100%')
  }
}
