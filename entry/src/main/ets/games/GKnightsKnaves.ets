/**
 * 骑士与无赖 / Knights & Knaves（第 420 款，逻辑·真假话演绎）
 *
 * 规则：岛上有 n 位居民，每人要么是永远说真话的骑士（knight），要么是永远说假话的无赖（knave）。
 *   每人说一句关于彼此身份的话（4 种句式，见 truthOf）；每条陈述的真假必须与说话者身份一致：骑士的话为真、无赖的话为假。
 *   玩家为每位居民选定「骑士 / 无赖」后点「提交」；全部判定正确即通关（solved=true，没有“判负”：答错可修改再交）。
 *   出题：带种子 LCG 随机生成陈述，穷举 2^n 个身份分配，仅接受「恰好 1 个模型」的题目（保证唯一解）；失败时使用手工兜底题库。
 * 难度（GameDiff.of('knights_knaves')）：简单 3 人 3 句 提示 3 次；普通 4 人 4 句 提示 2 次；困难 5 人 6 句 提示 1 次。
 * AI 提示：按「第一个尚未判对且未被提示过」的居民揭示其真实身份并说明（不消耗在已全部判对或已提示完的情形）；score = max(20, 100 − 15×答错提交次数 − 15×已用提示次数)。
 * 自测 KNAVETEST t1..t8；日志 KNAVE_GEN / KNAVE_STMT / KNAVE_HINT / KNAVE_SUBMIT / KNAVEEND。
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
export struct GKnightsKnaves {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private n: number = 4;
  @State private m: number = 4;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private wrong: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private guess: number[] = []; // -1 未知 / 1 骑士 / 0 无赖
  @State private spk: number[] = [];
  @State private kind: number[] = [];
  @State private tgt: number[] = [];
  @State private tickN: number = 0;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;

  private diff: number = 1;
  private solMask: number = 0; // 真实答案位掩码（bit i = 1 表示第 i 人是骑士）
  private hintedMask: number = 0;
  private rngState: number = 1;
  private modelCountTmp: number = 0;
  private modelMask: number = 0;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    console.info('LANGBG game=knights_knaves lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('knights_knaves');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('knights_knaves');
    console.info('RULESINTRO game=knights_knaves plays=' + String(ProgressStore.playsOf('knights_knaves')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 参数 ─────────

  private nOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 4 : 5); }
  private mOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 4 : 6); }
  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
  private letterOf(i: number): string { return String.fromCharCode(65 + i); }
  private bitOf(mask: number, i: number): boolean { return ((mask >> i) & 1) === 1; }

  // ───────── 纯逻辑 ─────────

  /** 句式真值（给定身份分配）：0 X 是骑士 / 1 X 是无赖 / 2 我和 X 同类 / 3 我和 X 不同类 */
  private truthOf(mask: number, spk: number, kind: number, tgt: number): boolean {
    const me: boolean = this.bitOf(mask, spk);
    const other: boolean = this.bitOf(mask, tgt);
    if (kind === 0) { return other; }
    if (kind === 1) { return !other; }
    if (kind === 2) { return me === other; }
    return me !== other;
  }

  /** 在该身份分配下，第 idx 条陈述是否满足“说话者身份 = 陈述真值” */
  private stmtHolds(mask: number, spk: number, kind: number, tgt: number): boolean {
    return this.bitOf(mask, spk) === this.truthOf(mask, spk, kind, tgt);
  }

  /** 该身份分配是否与全部陈述一致 */
  private consistent(mask: number, spk: number[], kind: number[], tgt: number[]): boolean {
    for (let i = 0; i < spk.length; i++) {
      if (!this.stmtHolds(mask, spk[i], kind[i], tgt[i])) { return false; }
    }
    return true;
  }

  /** 穷举 n 人所有身份分配，返回一致模型个数；modelMask 记录最后一个一致模型 */
  private countModels(n: number, spk: number[], kind: number[], tgt: number[]): number {
    let cnt: number = 0;
    const total: number = 1 << n;
    for (let mask = 0; mask < total; mask++) {
      if (this.consistent(mask, spk, kind, tgt)) {
        cnt++;
        this.modelMask = mask;
      }
    }
    this.modelCountTmp = cnt;
    return cnt;
  }

  /** 下一个应提示的人：第一个“尚未判对且未被提示过”的居民；无则 -1 */
  private hintIndex(guess: number[], sol: number, hintedMask: number): number {
    for (let i = 0; i < guess.length; i++) {
      const real: number = this.bitOf(sol, i) ? 1 : 0;
      if (guess[i] !== real && ((hintedMask >> i) & 1) === 0) { return i; }
    }
    return -1;
  }

  private allAssigned(guess: number[]): boolean {
    for (let i = 0; i < guess.length; i++) {
      if (guess[i] !== 0 && guess[i] !== 1) { return false; }
    }
    return true;
  }

  private isCorrect(guess: number[], sol: number): boolean {
    if (!this.allAssigned(guess)) { return false; }
    for (let i = 0; i < guess.length; i++) {
      const real: number = this.bitOf(sol, i) ? 1 : 0;
      if (guess[i] !== real) { return false; }
    }
    return true;
  }

  private scoreOf(wrong: number, hintsUsed: number): number {
    const s: number = 100 - 15 * wrong - 15 * hintsUsed;
    return s < 20 ? 20 : s;
  }

  // ───────── 出题（保证唯一解） ─────────

  private nextRand(): number {
    this.rngState = (this.rngState * 1664525 + 1013904223) % 4294967296;
    return this.rngState / 4294967296;
  }

  private fallback(diff: number): void {
    if (diff <= 0) {
      this.spk = [1, 0, 0]; this.kind = [3, 3, 0]; this.tgt = [2, 1, 2]; this.solMask = 0;
    } else if (diff === 1) {
      this.spk = [1, 0, 3, 3]; this.kind = [0, 3, 3, 3]; this.tgt = [2, 3, 1, 0]; this.solMask = 0;
    } else {
      this.spk = [0, 3, 3, 4, 4, 1]; this.kind = [3, 3, 2, 2, 0, 1]; this.tgt = [2, 2, 0, 3, 1, 0]; this.solMask = 9;
    }
  }

  /** 以 seed 生成唯一解题目（写入 spk/kind/tgt/solMask；不写日志） */
  private generatePuzzle(diff: number, seed: number): void {
    const n: number = this.nOf(diff);
    const m: number = this.mOf(diff);
    this.rngState = (seed >>> 0) === 0 ? 1 : (seed >>> 0);
    for (let attempt = 0; attempt < 400; attempt++) {
      const spk: number[] = [];
      const kind: number[] = [];
      const tgt: number[] = [];
      const used: number[] = [];
      let guard: number = 0;
      while (spk.length < m && guard < 400) {
        guard++;
        const s: number = Math.floor(this.nextRand() * n) % n;
        const k: number = Math.floor(this.nextRand() * 4) % 4;
        const t: number = Math.floor(this.nextRand() * n) % n;
        if (t === s) { continue; }
        const key: number = s * 100 + k * 10 + t;
        let dup: boolean = false;
        for (let j = 0; j < used.length; j++) { if (used[j] === key) { dup = true; } }
        if (dup) { continue; }
        used.push(key);
        spk.push(s); kind.push(k); tgt.push(t);
      }
      if (spk.length !== m) { continue; }
      if (this.countModels(n, spk, kind, tgt) === 1) {
        this.spk = spk; this.kind = kind; this.tgt = tgt; this.solMask = this.modelMask;
        return;
      }
    }
    this.fallback(diff);
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.diff = GameDiff.of('knights_knaves');
    this.n = this.nOf(this.diff);
    this.m = this.mOf(this.diff);
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.wrong = 0;
    this.over = false;
    this.hintedMask = 0;
    const seed: number = Math.floor(Math.random() * 4294967295) + 1;
    this.generatePuzzle(this.diff, seed);
    const g: number[] = [];
    for (let i = 0; i < this.n; i++) { g.push(-1); }
    this.guess = g;
    this.msg = TG2('岛上有 {0} 位居民，每人不是永远说真话的骑士，就是永远说假话的无赖。读一读下面每个人的话，推断他们各自的身份，为每人选定「骑士」或「无赖」后点「提交」。', this.n);
    this.startedAt = Date.now();
    this.tickN++;
    console.info('KNAVE_GEN n=' + String(this.n) + ' m=' + String(this.m) + ' diff=' + String(this.diff) + ' seed=' + String(seed));
    for (let i = 0; i < this.spk.length; i++) {
      console.info('KNAVE_STMT i=' + String(i) + ' spk=' + String(this.spk[i]) + ' kind=' + String(this.kind[i]) + ' tgt=' + String(this.tgt[i]));
    }
  }

  private tapPerson(i: number): void {
    if (this.over) { return; }
    Haptics.tap();
    const cur: number = this.guess[i];
    const nxt: number = cur === -1 ? 1 : (cur === 1 ? 0 : -1);
    const g: number[] = [];
    for (let j = 0; j < this.guess.length; j++) { g.push(j === i ? nxt : this.guess[j]); }
    this.guess = g;
    this.tickN++;
  }

  private hint(): void {
    if (this.over) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      return;
    }
    const idx: number = this.hintIndex(this.guess, this.solMask, this.hintedMask);
    if (idx < 0) {
      if (this.isCorrect(this.guess, this.solMask)) {
        this.msg = TG('你已经把每个人都判对了，直接点「提交」验证吧！');
      } else {
        this.msg = TG('提示已经把所有还没判对的人都点名过啦，再想想他们的话吧。');
      }
      this.tickN++;
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    this.hintedMask = this.hintedMask | (1 << idx);
    const isKnight: boolean = this.bitOf(this.solMask, idx);
    this.msg = TG2('提示：{0} 是{1}。', this.letterOf(idx), isKnight ? TG('骑士') : TG('无赖'));
    this.tickN++;
    console.info('KNAVE_HINT i=' + String(idx) + ' type=' + (isKnight ? 'knight' : 'knave') + ' hintsLeft=' + String(this.hintsLeft));
  }

  private submit(): void {
    if (this.over) { return; }
    if (!this.allAssigned(this.guess)) {
      this.msg = TG('还有居民没判定身份（显示「？」），先把每个人都选成骑士或无赖再提交。');
      this.tickN++;
      return;
    }
    if (this.isCorrect(this.guess, this.solMask)) {
      Haptics.tap();
      this.over = true;
      const hintsUsed: number = this.hintsMax - this.hintsLeft;
      const score: number = this.scoreOf(this.wrong, hintsUsed);
      this.msg = TG('真相大白！所有居民的身份都推断正确。');
      this.tickN++;
      console.info('KNAVE_SUBMIT ok=true wrong=' + String(this.wrong) + ' hintsUsed=' + String(hintsUsed));
      if (this.testing) { return; }
      console.info('KNAVEEND solved=true score=' + String(score) + ' n=' + String(this.n) + ' wrong=' + String(this.wrong) + ' hintsUsed=' + String(hintsUsed) + ' diff=' + String(this.diff));
      LanRace.noteDone();
      const res: GameResult = { gameId: 'knights_knaves', solved: true, score: score, durationMs: Date.now() - this.startedAt };
      this.onFinish(res);
    } else {
      this.wrong += 1;
      this.msg = TG('不对哦：在你当前的判定下，至少有一句话的真假与说话者的身份不符（骑士句句为真，无赖句句为假）。再检查一下，改完再提交。');
      this.tickN++;
      console.info('KNAVE_SUBMIT ok=false wrong=' + String(this.wrong));
    }
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    // t1 三档参数
    const t1: boolean = this.nOf(0) === 3 && this.nOf(1) === 4 && this.nOf(2) === 5
      && this.mOf(0) === 3 && this.mOf(1) === 4 && this.mOf(2) === 6
      && this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1;
    // t2 居民字母
    const t2: boolean = this.letterOf(0) === 'A' && this.letterOf(2) === 'C' && this.letterOf(4) === 'E' && this.letterOf(5) === 'F';
    // t3 穷举模型：3 人夹具唯一解全无赖；4 人夹具唯一解全无赖；单句 2 解；矛盾 0 解
    let c1: number = this.countModels(3, [1, 0, 0], [3, 3, 0], [2, 1, 2]);
    const ok1: boolean = c1 === 1 && this.modelMask === 0;
    let c2: number = this.countModels(4, [1, 0, 3, 3], [0, 3, 3, 3], [2, 3, 1, 0]);
    const ok2: boolean = c2 === 1 && this.modelMask === 0;
    let c3: number = this.countModels(2, [0], [0], [1]);
    let c4: number = this.countModels(2, [0, 1], [0, 1], [1, 0]);
    const t3: boolean = ok1 && ok2 && c3 === 2 && c4 === 0;
    // t4 5 人 6 句混合身份夹具：唯一解 (T,F,F,T,F) = mask 9；逐句成立；翻转 A 或 C 即出现矛盾
    const hS: number[] = [0, 3, 3, 4, 4, 1];
    const hK: number[] = [3, 3, 2, 2, 0, 1];
    const hT: number[] = [2, 2, 0, 3, 1, 0];
    let c5: number = this.countModels(5, hS, hK, hT);
    let allHold: boolean = true;
    for (let i = 0; i < hS.length; i++) { if (!this.stmtHolds(9, hS[i], hK[i], hT[i])) { allHold = false; } }
    const t4: boolean = c5 === 1 && this.modelMask === 9 && allHold && this.consistent(9, hS, hK, hT)
      && !this.consistent(8, hS, hK, hT) && !this.consistent(13, hS, hK, hT);
    // t5 提示选人：优先第一个未判对且未提示过的人；已全部判对或已全部提示过返回 -1
    const allUnknown: number[] = [-1, -1, -1, -1, -1];
    const correctGuess: number[] = [1, 0, 0, 1, 0];
    const t5: boolean = this.hintIndex(allUnknown, 9, 0) === 0 && this.hintIndex(allUnknown, 9, 1) === 1
      && this.hintIndex(allUnknown, 9, 3) === 2 && this.hintIndex(allUnknown, 9, 7) === 3
      && this.hintIndex(allUnknown, 9, 31) === -1
      && this.hintIndex(correctGuess, 9, 0) === -1;
    // t6 计分与判定边界
    const t6: boolean = this.scoreOf(0, 0) === 100 && this.scoreOf(1, 0) === 85 && this.scoreOf(0, 1) === 85
      && this.scoreOf(1, 2) === 55 && this.scoreOf(3, 1) === 40 && this.scoreOf(6, 0) === 20 && this.scoreOf(0, 9) === 20
      && this.isCorrect(correctGuess, 9) && !this.isCorrect([1, 0, 0, 0, 0], 9) && !this.isCorrect(allUnknown, 9)
      && !this.allAssigned(allUnknown) && this.allAssigned(correctGuess);
    // t7 生成器：三档各若干 seed 均得到唯一解，且同一 seed 可复现同样题目；句数符合参数
    let genOk: boolean = true;
    let genCount: number = 0;
    for (let d = 0; d < 3; d++) {
      for (let s = 1; s <= 4; s++) {
        this.generatePuzzle(d, s);
        const n: number = this.nOf(d);
        const sig: string = this.spk.join(',') + '|' + this.kind.join(',') + '|' + this.tgt.join(',');
        const cnt: number = this.countModels(n, this.spk, this.kind, this.tgt);
        const sol: number = this.modelMask;
        this.generatePuzzle(d, s);
        const sig2: string = this.spk.join(',') + '|' + this.kind.join(',') + '|' + this.tgt.join(',');
        if (cnt !== 1 || sig !== sig2 || this.spk.length !== this.mOf(d) || this.solMask !== sol) { genOk = false; }
        genCount++;
      }
    }
    const t7: boolean = genOk && genCount === 12;
    // t8 生成器压力：三档各 10 个种子全部唯一解、句数正确、解在合法范围
    let stressOk: boolean = true;
    for (let d = 0; d < 3; d++) {
      for (let s = 11; s <= 20; s++) {
        this.generatePuzzle(d, s);
        const n: number = this.nOf(d);
        if (this.countModels(n, this.spk, this.kind, this.tgt) !== 1) { stressOk = false; }
        if (this.spk.length !== this.mOf(d) || this.spk.length !== this.kind.length || this.spk.length !== this.tgt.length) { stressOk = false; }
        if (this.solMask < 0 || this.solMask >= (1 << n)) { stressOk = false; }
        for (let i = 0; i < this.spk.length; i++) {
          if (this.spk[i] < 0 || this.spk[i] >= n || this.tgt[i] < 0 || this.tgt[i] >= n || this.spk[i] === this.tgt[i]) { stressOk = false; }
        }
      }
    }
    const t8: boolean = stressOk;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('KNAVETEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  /** 某条陈述的内容（不带说话人前缀） */
  private utterance(idx: number): string {
    const k: number = this.kind[idx];
    const t: string = this.letterOf(this.tgt[idx]);
    if (k === 0) { return TG2('{0} 是骑士。', t); }
    if (k === 1) { return TG2('{0} 是无赖。', t); }
    if (k === 2) { return TG2('我和 {0} 是同一类人。', t); }
    return TG2('我和 {0} 不是同一类人。', t);
  }

  /** 第 i 位居民说出的陈述下标列表（按生成顺序） */
  private stmtsOf(i: number): number[] {
    const a: number[] = [];
    for (let j = 0; j < this.spk.length; j++) {
      if (this.spk[j] === i) { a.push(j); }
    }
    return a;
  }

  private guessLabel(i: number): string {
    const g: number = this.guess[i];
    if (g === 1) { return TG('骑士'); }
    if (g === 0) { return TG('无赖'); }
    return '？';
  }

  private guessBg(i: number): string {
    const g: number = this.guess[i];
    if (g === 1) { return Palette.violet; }
    if (g === 0) { return Palette.amber; }
    return this.theme.surfaceAlt;
  }

  private guessFg(i: number): string {
    return this.guess[i] === 1 ? '#FFFFFF' : this.theme.ink;
  }

  private indices(cnt: number): number[] {
    const a: number[] = [];
    for (let i = 0; i < cnt; i++) { a.push(i); }
    return a;
  }

  private assignedCount(): number {
    let c: number = 0;
    for (let i = 0; i < this.guess.length; i++) { if (this.guess[i] === 0 || this.guess[i] === 1) { c++; } }
    return c;
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC753：语言文化背景推广批次3——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC747：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC728：豆包CLI原生原创水粉插画《纸盔小骑士与放大镜侦探》。只在已读紧凑态置于操作区下方作无字纯装饰；不参与规则/判定/点击，展开长规则时隐藏。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.knights_hamster_knight_sleuth_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('骑士与无赖')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG2('岛民 {0} 人', this.n)).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(TG('骑士说真话 · 无赖说假话')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).layoutWeight(1)
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      Column({ space: Space.xs }) {
        ForEach(this.indices(this.n), (i: number) => {
          Row({ space: Space.xs }) {
            Text(this.letterOf(i)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).width(22).textAlign(TextAlign.Center)
            Button(this.guessLabel(i)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
              .backgroundColor(this.guessBg(i)).fontColor(this.guessFg(i)).height(44).width(74)
              .enabled(!this.over)
              .onClick(() => { this.tapPerson(i); })
            Column({ space: 2 }) {
              ForEach(this.stmtsOf(i), (idx: number) => {
                Text(this.utterance(idx)).fontSize(FontSize.sm).fontColor(this.theme.ink).fontWeight(FontWeight.Medium)
                  .width('100%').textAlign(TextAlign.Start)
              }, (idx: number) => 'u' + String(i) + '_' + String(idx))
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            .justifyContent(FlexAlign.Center)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }, (i: number) => 'person' + String(i))
      }
      .width('100%')

      // RC723：三按钮同排会让意大利语 Suggerimento (1)、法语 Recommencer、俄语 Подсказка (1) 等被视觉省略。
      // 通用布局：主操作提交独占整行；提示/重开共享下一行两等份，宽度不再由语言分支硬调，所有随包语言均可完整显示。
      Button(TG('提交')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
        .backgroundColor(Palette.violet).height(40).width('100%').padding({ left: 2, right: 2 })
        .enabled(!this.over)
        .onClick(() => { this.submit(); })
      Row({ space: Space.xs }) {
        Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(40).layoutWeight(1).padding({ left: 2, right: 2 })
          .enabled(!this.over)
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.xs).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(40).layoutWeight(1).padding({ left: 2, right: 2 })
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      if (this.showHelp) {
        Text(TG('规则：每人不是永远说真话的骑士，就是永远说假话的无赖。每条陈述都出自某位居民本人；为每人选定身份后点「提交」，全部正确即通关。答错可改，每次答错或使用提示扣 15 分。'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(4)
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
