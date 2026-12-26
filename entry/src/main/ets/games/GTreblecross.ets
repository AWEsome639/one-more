/**
 * 连三成线 / Treblecross（#428，数学·组合博弈 / 单排 12 格；精确 W/L/D + 距离逆推）
 *
 * 规则：12 个格子排成一行（位 i = 第 i+1 格已写 X；空格可落）。玩家与电脑轮流在空格写 X（双方都写 X，共用同一排 X）。
 *   谁落子后使横向连续三格都成为 X（位 i,i+1,i+2 全为 1），谁就立即获胜；已落子的格子不能再落。
 *   12 格填满前必然出现三连（最长无三连的 X 串只有 8 个 X 加 4 个空格），所以不存在和棋（代码保留防御性满盘判和，但不可达）。
 * 精确解：N=12 共 2^12=4096 个位掩码，其中无三连的合法状态 1705 个（W=1652、L=53、D=0）。逆推自高向低：
 *   能立即连三 → W、distance=1；否则有子状态 L → W、distance=1+min(L 子 distance)；子状态全 W → L、distance=1+max(W 子 distance)；否则 D。
 *   初始局面（空盘）= L（先手必败位），最优对局 6 步结束（后手胜）。
 * 难度（GameDiff.of('treblecross')）：
 *   简单 / 提示 3 / AI 在所有空格中随机落子；
 *   普通 / 提示 2 / AI：能一步连三立即取最小格；否则选「走后对手立即连三的格子数最少」的空格（并列取最小格）——尽量不把一步连三的机会送给对手；
 *   困难 / 提示 1 / AI：精确 W/L/D + 距离：能立即连三取最小格；W 时在走向 L 子状态的走法里选 distance 最小（最快取胜）；L 时在走向 W 子状态的走法里选子 distance 最大（最顽强拖延）；D 时取能维持 D 的最小格；并列取最小格。
 *   公平性：完全信息（棋盘公开）；aiChoose(tier, boardMask) 只读公开 boardMask 与难度；只有简单档用 Math.random 随机选合法空格。
 * 提示：按困难策略给出落点并解释（立即获胜 / 走后对手必败且最快取胜 / 当前必败时最顽强一手 / 可和）；仅我方回合可用，每次 −1，用尽复用旧文案。
 * 计分：玩家胜 100，负或和 20；solved = 玩家获胜。
 * 日志：TREBLE_START diff hints；TREBLE_MOVE who=player cell boardMask moves [win=1]；TREBLE_AI diff cell boardMask moves [win=1]；TREBLE_HINT cell afterOutcome hintsLeft；TREBLE_END solved score diff moves winner hintsUsed。
 * 自测：TREBLETEST t1..t8（参数/三连/合法空格/困难与普通夹具/随机合法/计分/全表统计与不变量/确定性对局）。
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
export struct GTreblecross {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private boardMask: number = 0;
  @State private turn: number = 0;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;
  @State private over: boolean = false;
  @State private moves: number = 0;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private diff: number = 2;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiSeq: number = 0;
  private tableReady: boolean = false;
  private outArr: number[] = [];
  private distArr: number[] = [];

  aboutToAppear(): void {
    console.info('LANGBG game=treblecross lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('treblecross');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('treblecross');
    console.info('RULESINTRO game=treblecross plays=' + String(ProgressStore.playsOf('treblecross')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 纯规则 / 精确逆推表 ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private scoreFor(solved: boolean): number { return solved ? 100 : 20; }

  private hasTriple(m: number): boolean { return (m & (m >> 1) & (m >> 2)) !== 0; }

  private emptyCells(m: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < 12; i++) { if (((m >> i) & 1) === 0) { out.push(i); } }
    return out;
  }

  /** 在 m 的某个空格落子后立即连成三连的所有格子（升序；不含已有三连的状态） */
  private winCells(m: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < 12; i++) {
      if (((m >> i) & 1) === 0 && this.hasTriple(m | (1 << i))) { out.push(i); }
    }
    return out;
  }

  /** 建表：out=1 W / -1 L / 0 D（对轮到走的人）；dist=最优对局到终局还剩的落子数（步）。含三连的非法状态置 0。 */
  private ensureTable(): void {
    if (this.tableReady) { return; }
    this.outArr = [];
    this.distArr = [];
    for (let i = 0; i < 4096; i++) { this.outArr.push(0); this.distArr.push(0); }
    for (let m = 4095; m >= 0; m--) {
      if (this.hasTriple(m)) { this.outArr[m] = 0; this.distArr[m] = 0; continue; }
      const es: number[] = this.emptyCells(m);
      if (es.length === 0) { this.outArr[m] = 0; this.distArr[m] = 0; continue; }
      let immediate: boolean = false;
      for (let k = 0; k < es.length; k++) {
        if (this.hasTriple(m | (1 << es[k]))) { immediate = true; }
      }
      if (immediate) { this.outArr[m] = 1; this.distArr[m] = 1; continue; }
      let hasL: boolean = false; let allW: boolean = true; let minL: number = 9999; let maxW: number = 0;
      for (let k = 0; k < es.length; k++) {
        const nm: number = m | (1 << es[k]);
        const v: number = this.outArr[nm]; const d: number = this.distArr[nm];
        if (v === -1) { hasL = true; if (d < minL) { minL = d; } }
        if (v === 1) { if (d > maxW) { maxW = d; } } else { allW = false; }
      }
      if (hasL) { this.outArr[m] = 1; this.distArr[m] = 1 + minL; }
      else if (allW) { this.outArr[m] = -1; this.distArr[m] = 1 + maxW; }
      else { this.outArr[m] = 0; this.distArr[m] = 0; }
    }
    this.tableReady = true;
  }

  private outcomeOf(m: number): number { this.ensureTable(); return this.outArr[m]; }

  private outcomeText(v: number): string {
    if (v === 1) { return 'W'; }
    if (v === -1) { return 'L'; }
    return 'D';
  }

  /** 困难：立即连三取最小格；W 走最快取胜（1+min L 子 distance）；L 走最顽强（1+max W 子 distance）；D 维持 D；并列取最小格 */
  private hardMove(m: number): number {
    this.ensureTable();
    const es: number[] = this.emptyCells(m);
    if (es.length === 0) { return -1; }
    for (let k = 0; k < es.length; k++) {
      if (this.hasTriple(m | (1 << es[k]))) { return es[k]; }
    }
    const o: number = this.outArr[m];
    if (o === 1) {
      let best: number = -1; let bestD: number = 9999;
      for (let k = 0; k < es.length; k++) {
        const nm: number = m | (1 << es[k]);
        if (this.outArr[nm] === -1 && this.distArr[nm] < bestD) { bestD = this.distArr[nm]; best = es[k]; }
      }
      return best;
    }
    if (o === -1) {
      let best: number = -1; let bestD: number = -1;
      for (let k = 0; k < es.length; k++) {
        const nm: number = m | (1 << es[k]);
        if (this.outArr[nm] === 1 && this.distArr[nm] > bestD) { bestD = this.distArr[nm]; best = es[k]; }
      }
      return best;
    }
    for (let k = 0; k < es.length; k++) {
      if (this.outArr[m | (1 << es[k])] === 0) { return es[k]; }
    }
    return es[0];
  }

  /** 普通：能立即连三取最小格；否则取「走后对手立即连三格数」最少的空格（并列最小格） */
  private normalMove(m: number): number {
    const es: number[] = this.emptyCells(m);
    if (es.length === 0) { return -1; }
    const wins: number[] = this.winCells(m);
    if (wins.length > 0) { return wins[0]; }
    let best: number = es[0]; let bestCnt: number = 999;
    for (let k = 0; k < es.length; k++) {
      const nm: number = m | (1 << es[k]);
      const cnt: number = this.winCells(nm).length;
      if (cnt < bestCnt) { bestCnt = cnt; best = es[k]; }
    }
    return best;
  }

  private easyMove(m: number): number {
    const es: number[] = this.emptyCells(m);
    if (es.length === 0) { return -1; }
    let idx: number = Math.floor(Math.random() * es.length);
    if (idx < 0) { idx = 0; }
    if (idx >= es.length) { idx = es.length - 1; }
    return es[idx];
  }

  private aiChoose(tier: number, m: number): number {
    if (tier <= 0) { return this.easyMove(m); }
    if (tier === 1) { return this.normalMove(m); }
    return this.hardMove(m);
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.aiSeq += 1;
    this.diff = GameDiff.of('treblecross');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.boardMask = 0;
    this.turn = 0;
    this.over = false;
    this.moves = 0;
    this.msg = TG('十二格排成一行。你们轮流在空格里写 X：谁先连成横向连续的三个 X，谁就赢！');
    this.startedAt = Date.now();
    this.tickN += 1;
    console.info('TREBLE_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax));
  }

  private onPlayerPick(cell: number): void {
    if (this.over || this.turn !== 0) { return; }
    if (cell < 0 || cell >= 12) { return; }
    if (((this.boardMask >> cell) & 1) === 1) { return; }
    Haptics.tap();
    this.aiSeq += 1;
    this.boardMask = this.boardMask | (1 << cell);
    this.moves += 1;
    const nm: number = this.boardMask;
    const winNow: boolean = this.hasTriple(nm);
    console.info('TREBLE_MOVE who=player cell=' + String(cell + 1) + ' boardMask=' + String(nm) + ' moves=' + String(this.moves) + (winNow ? ' win=1' : ''));
    if (winNow) { this.finish('player'); return; }
    if (nm === 4095) { this.finish('draw'); return; }
    this.turn = 1;
    this.msg = TG2('你落在第 {0} 格。电脑想一想……', cell + 1);
    this.tickN += 1;
    this.scheduleAi(650);
  }

  private scheduleAi(delay: number): void {
    const tk: number = this.aiSeq + 1;
    this.aiSeq = tk;
    setTimeout(() => {
      if (tk === this.aiSeq && !this.over && !this.testing && this.turn === 1) { this.aiAct(); }
    }, delay);
  }

  private aiAct(): void {
    if (this.over || this.turn !== 1) { return; }
    const cell: number = this.aiChoose(this.diff, this.boardMask);
    if (cell < 0) { return; }
    this.boardMask = this.boardMask | (1 << cell);
    this.moves += 1;
    const nm: number = this.boardMask;
    const winNow: boolean = this.hasTriple(nm);
    console.info('TREBLE_AI diff=' + String(this.diff) + ' cell=' + String(cell + 1) + ' boardMask=' + String(nm) + ' moves=' + String(this.moves) + (winNow ? ' win=1' : ''));
    if (winNow) { this.finish('ai'); return; }
    if (nm === 4095) { this.finish('draw'); return; }
    this.turn = 0;
    this.msg = TG2('电脑落在第 {0} 格。轮到你。', cell + 1);
    this.tickN += 1;
  }

  private finish(winner: string): void {
    this.aiSeq += 1;
    this.over = true;
    this.turn = winner === 'player' ? 0 : 1;
    const solved: boolean = winner === 'player';
    const score: number = this.scoreFor(solved);
    if (winner === 'player') { this.msg = TG('你连成了三个 X，赢了！🎉'); }
    else if (winner === 'ai') { this.msg = TG('电脑连成了三个 X，这次它赢了，再来一局？'); }
    else { this.msg = TG('棋盘填满了，谁都没连成三连——和棋。'); }
    this.tickN += 1;
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    console.info('TREBLE_END solved=' + String(solved) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' moves=' + String(this.moves) + ' winner=' + winner + ' hintsUsed=' + String(hintsUsed));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'treblecross', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN += 1;
      return;
    }
    this.ensureTable();
    const chosen: number = this.hardMove(this.boardMask);
    if (chosen < 0) { return; }
    Haptics.tap();
    this.hintsLeft -= 1;
    const nm: number = this.boardMask | (1 << chosen);
    const immediate: boolean = this.hasTriple(nm);
    const o: number = this.outArr[this.boardMask];
    if (immediate) {
      this.msg = TG2('提示：下在第 {0} 格。为什么：补上这里正好连成三个 X，立即获胜！', chosen + 1);
    } else if (o === 1) {
      const remaining: number = this.distArr[this.boardMask] - 1;
      this.msg = TG2('提示：下在第 {0} 格。为什么：走后对手局面为必败位（精确逆推），这是最快取胜的一手，按最优还需 {1} 步结束。', chosen + 1, remaining);
    } else if (o === -1) {
      const remaining: number = this.distArr[this.boardMask] - 1;
      this.msg = TG2('提示：下在第 {0} 格。为什么：当前局面对手有必胜应对，这是最顽强的一手（最多还能撑 {1} 步），尽力而为！', chosen + 1, remaining);
    } else {
      this.msg = TG2('提示：下在第 {0} 格。为什么：走后双方最优会下成和棋。', chosen + 1);
    }
    this.tickN += 1;
    const after: string = immediate ? 'WIN' : this.outcomeText(this.outArr[nm]);
    console.info('TREBLE_HINT cell=' + String(chosen + 1) + ' afterOutcome=' + after + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 自测 ─────────

  /** 确定性对局：pHard/aHard 选困难(true)或普通(false)策略；返回 "步数|落点序列(P1,A4,…)|胜者(P/A)|终局boardMask" */
  private playOut(pHard: boolean, aHard: boolean): string {
    let m: number = 0; let turn: number = 0; let moves: number = 0; let seq: string = ''; let winner: string = '';
    for (let k = 0; k < 13; k++) {
      const cell: number = turn === 0 ? (pHard ? this.hardMove(m) : this.normalMove(m)) : (aHard ? this.hardMove(m) : this.normalMove(m));
      if (cell < 0) { break; }
      m = m | (1 << cell); moves += 1;
      if (seq.length > 0) { seq += ','; }
      seq += String(cell + 1);
      if (this.hasTriple(m)) { winner = turn === 0 ? 'P' : 'A'; break; }
      if (m === 4095) { winner = 'D'; break; }
      turn = 1 - turn;
    }
    return String(moves) + '|' + seq + '|' + winner + '|' + String(m);
  }

  private runSelfTest(): void {
    this.testing = true;
    this.ensureTable();
    // t1 参数与初始精确值
    const t1: boolean = this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1
      && this.scoreFor(true) === 100 && this.scoreFor(false) === 20
      && this.outArr[0] === -1 && this.distArr[0] === 6 && this.tableReady;
    // t2 三连判定
    const t2: boolean = this.hasTriple(7) && this.hasTriple(14) && this.hasTriple(4095) && this.hasTriple(0x1C0)
      && !this.hasTriple(0) && !this.hasTriple(11) && !this.hasTriple(1755) && !this.hasTriple(819) && !this.hasTriple(0b101010101010);
    // t3 空格与立即胜点
    const e0: number[] = this.emptyCells(0); const w3: number[] = this.winCells(3); const w21: number[] = this.winCells(21); const w0: number[] = this.winCells(0);
    const t3: boolean = e0.length === 12 && this.emptyCells(4095).length === 0 && this.emptyCells(3).length === 10
      && w0.length === 0 && w3.length === 1 && w3[0] === 2 && w21.length === 2 && w21[0] === 1 && w21[1] === 3
      && this.winCells(1755).length === 4 && this.winCells(4095).length === 0;
    // t4 困难夹具（Python 独立镜像）
    const t4: boolean = this.hardMove(0) === 0 && this.hardMove(1) === 3 && this.hardMove(3) === 2 && this.hardMove(5) === 1
      && this.hardMove(21) === 1 && this.hardMove(2) === 7 && this.hardMove(17) === 9 && this.hardMove(16) === 7
      && this.hardMove(9) === 6 && this.hardMove(585) === 1 && this.hardMove(4095) === -1 && this.hardMove(7) === 3;
    // t5 普通启发（与困难有区分）与简单随机合法性
    const t5: boolean = this.normalMove(0) === 0 && this.normalMove(3) === 2 && this.normalMove(5) === 1
      && this.normalMove(2) === 4 && this.normalMove(17) === 7 && this.normalMove(16) === 0 && this.normalMove(9) === 6
      && this.normalMove(2) !== this.hardMove(2) && this.normalMove(17) !== this.hardMove(17)
      && this.aiChoose(2, 2) === 7 && this.aiChoose(1, 2) === 4 && this.normalMove(4095) === -1;
    let easyOk: boolean = true;
    for (let it = 0; it < 60; it++) {
      const m: number = (it % 3 === 0) ? 2 : ((it % 3 === 1) ? 17 : 4094);
      const e: number = this.easyMove(m);
      if (e < 0 || ((m >> e) & 1) === 1) { easyOk = false; }
    }
    const t6: boolean = easyOk && this.aiChoose(0, 4094) === 0 && this.aiChoose(1, 21) === 1;
    // t7 全表统计与不变量：合法状态 1705（W=1652/L=53/D=0），初始 L、dist=6；逐状态核对 W/L 定义与 distance 递推
    let valid: number = 0; let w: number = 0; let l: number = 0; let d: number = 0; let inv: boolean = true;
    for (let m = 0; m < 4096; m++) {
      if (this.hasTriple(m)) { continue; }
      valid += 1;
      const es: number[] = this.emptyCells(m);
      if (es.length === 0) { d += 1; if (this.outArr[m] !== 0) { inv = false; } continue; }
      const wins: number[] = this.winCells(m);
      if (wins.length > 0) {
        if (this.outArr[m] !== 1 || this.distArr[m] !== 1) { inv = false; }
        w += 1; continue;
      }
      let hasL: boolean = false; let allW: boolean = true; let anyD: boolean = false; let minL: number = 9999; let maxW: number = 0;
      for (let k = 0; k < es.length; k++) {
        const v: number = this.outArr[m | (1 << es[k])]; const dd: number = this.distArr[m | (1 << es[k])];
        if (v === -1) { hasL = true; if (dd < minL) { minL = dd; } }
        if (v === 1) { if (dd > maxW) { maxW = dd; } } else { allW = false; }
        if (v === 0) { anyD = true; }
      }
      if (this.outArr[m] === 1) { w += 1; if (!hasL || this.distArr[m] !== 1 + minL) { inv = false; } }
      else if (this.outArr[m] === -1) { l += 1; if (!allW || this.distArr[m] !== 1 + maxW) { inv = false; } }
      else { d += 1; if (!anyD || hasL) { inv = false; } }
    }
    const t7: boolean = inv && valid === 1705 && w === 1652 && l === 53 && d === 0 && this.distArr[0] === 6 && this.outArr[1755] === 1 && this.distArr[1755] === 1;
    // t8 确定性对局夹具（Python 同式先算）：困难vs困难、普通vs困难、困难vs普通、普通vs普通 均为 6 步后手胜
    const hh: string = this.playOut(true, true); const nh: string = this.playOut(false, true); const hn: string = this.playOut(true, false); const nn: string = this.playOut(false, false);
    const t8: boolean = hh === '6|1,4,7,10,2,3|A|591' && nh === '6|1,4,7,10,2,3|A|591'
      && hn === '6|1,4,7,10,2,3|A|591' && nn === '6|1,4,7,10,2,3|A|591';
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('TREBLETEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private cellIndices(): number[] { return [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]; }

  private isX(i: number): boolean { return ((this.boardMask >> i) & 1) === 1; }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC752：语言文化背景推广批次2——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC745：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC727：豆包CLI原生原创水粉插画《紫、奶白、橙三只小雏鸟与三颗金星》。仅已读紧凑态放按钮下作纯装饰；无文字/点击/判定，展开规则时隐藏，不改变玩法/计分/AI/存档。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.treblecross_chick_trio_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('连三成线')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG2('已走 {0} 手', this.moves)).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(this.over ? TG('本局结束') : (this.turn === 0 ? TG('你的回合') : TG('电脑回合'))).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Row({ space: 2 }) {
        ForEach(this.cellIndices(), (i: number) => {
          Button(this.isX(i) ? 'X' : String(i + 1))
            .fontSize(this.isX(i) ? 18 : 13).fontWeight(FontWeight.Bold)
            .fontColor(this.isX(i) ? '#FFFFFF' : this.theme.ink)
            .backgroundColor(this.isX(i) ? Palette.violet : this.theme.surfaceAlt)
            .border({ width: this.isX(i) ? 0 : 1.3, color: Palette.violet })
            .width('7.5%').height(44).borderRadius(10).padding({ left: 0, right: 0 })
            .enabled(!this.over && this.turn === 0 && !this.isX(i))
            .onClick(() => { this.onPlayerPick(i); })
        }, (i: number) => 'tc' + String(i) + '_' + String(this.boardMask) + '_' + String(this.turn) + '_' + String(this.over) + '_' + String(this.tickN))
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      if (!this.over && this.turn === 0) {
        Text(TG('你的出手：点一个空格落子。')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center)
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
        Text(TG('规则：12 格排成一行，轮流在空格落 X。谁先让横向连续三格都是 X，谁就立即获胜；12 格填满前必然出现三连，所以没有和棋。困难电脑与提示用全部 4096 个状态的精确 W/L/D 逆推（N=12 开局是后手必胜位）：困难会最快取胜、最慢落败；普通档会立即取胜，并尽量不把下一步连三的机会送给对手；简单档随机落子。获胜得 100 分，负或和得 20 分。'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(22)
      }


          }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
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
