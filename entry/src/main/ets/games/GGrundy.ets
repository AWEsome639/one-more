/**
 * 格伦迪分堆 / Grundy's Game（#429，数学·组合博弈 / 无序堆分裂；Sprague–Grundy 精确解）
 *
 * 规则：开局一堆 20 颗石子（堆大小列表，按升序展示）。两人轮流选一堆（至少 3 颗），把它分成两堆【不相等】的正整数。
 *   1 颗或 2 颗的堆不能再拆（2 只能拆成 1+1 不合法；3→1+2；4→1+3，2+2 不允许；5→1+4 或 2+3）。轮到谁没有任何可拆的堆，谁就输（normal play，无和棋）。
 * 精确解：SG 值 g(n)=mex{g(a)^g(b) | a+b=n, 1<=a<b}（n<=20）：
 *   g(1..20) = 0,0,1,0,2,1,0,2,1,0,2,1,3,2,1,3,2,4,3,0；局面异或和 = 各堆 g(h) 的异或；g(20)=0 → 开局是先手必败位（L）。
 * 难度（GameDiff.of('grundy')）：
 *   简单 / 提示 3 / AI 在所有合法拆分（唯一 (堆大小, a) 选项）中随机；
 *   普通 / 提示 2 / AI 总拆最大的一堆，并取最小 a（只拆出 1，如 20→1+19），确定性（并列按 h 升序取第一个）；
 *   困难 / 提示 1 / AI 精确 SG：选使「走后对手局面异或和」最小的拆分；并列取 a 最大（较均衡），再取 h 最小，再 a 最小。
 *   公平性：完全信息；aiChoose(tier, heaps) 只读公开 heaps 与难度；仅简单档用 Math.random 选合法选项。
 * 提示：困难策略 + 讲解：走后异或和 0 → 把必败位留给对手；否则说明当前必败位、对手有必胜应对、这是最稳一手；仅我方回合可用，每次 −1，用尽复用旧文案。
 * 计分：玩家胜 100，负 20；solved=玩家胜（玩家走后对手无合法拆分，或电脑走后玩家无合法拆分）。
 * 日志：GRUNDY_START diff hints heaps；GRUNDY_MOVE who=player heap split heaps nim moves；GRUNDY_AI diff heap split heaps nim moves；GRUNDY_HINT heap split afterNim hintsLeft；GRUNDY_END solved score diff moves winner hintsUsed。
 * 自测：GRUNDYTEST t1..t8（参数/SG 表、异或和夹具、合法拆分、困难夹具、普通+随机合法、移动/排序/计分、SG 递推自洽、四种确定性对局）。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';

@Component
export struct GGrundy {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private heaps: number[] = [20];
  @State private turn: number = 0;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private over: boolean = false;
  @State private moves: number = 0;
  @State private msg: string = '';
  @State private tickN: number = 0;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;

  private diff: number = 2;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiSeq: number = 0;
  private sgArr: number[] = [0, 0, 0, 1, 0, 2, 1, 0, 2, 1, 0, 2, 1, 3, 2, 1, 3, 2, 4, 3, 0];

  aboutToAppear(): void {
    console.info('LANGBG game=grundy lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('grundy');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('grundy');
    console.info('RULESINTRO game=grundy plays=' + String(ProgressStore.playsOf('grundy')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 纯规则 / SG ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private scoreFor(solved: boolean): number { return solved ? 100 : 20; }

  private nimValue(heaps: number[]): number {
    let x: number = 0;
    for (let i = 0; i < heaps.length; i++) { x = x ^ this.sgArr[heaps[i]]; }
    return x;
  }

  private heapsText(heaps: number[]): string {
    const parts: string[] = [];
    for (let i = 0; i < heaps.length; i++) { parts.push(String(heaps[i])); }
    return parts.join('+');
  }

  private sortNums(arr: number[]): number[] {
    const a: number[] = [];
    for (let i = 0; i < arr.length; i++) { a.push(arr[i]); }
    for (let i = 1; i < a.length; i++) {
      const v: number = a[i]; let j: number = i - 1;
      while (j >= 0 && a[j] > v) { a[j + 1] = a[j]; j -= 1; }
      a[j + 1] = v;
    }
    return a;
  }

  /** 全部合法拆分（按堆大小升序、a 升序；同一堆大小只列一次；(h,a,b) 且 a<b） */
  private legalMoves(heaps: number[]): number[][] {
    const out: number[][] = [];
    let lastH: number = -1;
    const sorted: number[] = this.sortNums(heaps);
    for (let i = 0; i < sorted.length; i++) {
      const h: number = sorted[i];
      if (h === lastH) { continue; }
      lastH = h;
      for (let a = 1; a <= Math.floor((h - 1) / 2); a++) {
        const b: number = h - a;
        if (a !== b) { out.push([h, a, b]); }
      }
    }
    return out;
  }

  /** 执行拆分：移除一个 size=heap 的堆，加入 a、b，返回升序新数组（不修改入参） */
  private applyMove(heaps: number[], heap: number, a: number, b: number): number[] {
    const nxt: number[] = [];
    let removed: boolean = false;
    for (let i = 0; i < heaps.length; i++) {
      if (!removed && heaps[i] === heap) { removed = true; continue; }
      nxt.push(heaps[i]);
    }
    nxt.push(a); nxt.push(b);
    return this.sortNums(nxt);
  }

  /** 困难：走后对手异或和最小；并列 a 最大（较均衡），再 h 最小，再 a 最小；无合法返回 [] */
  private hardMove(heaps: number[]): number[] {
    const opts: number[][] = this.legalMoves(heaps);
    if (opts.length === 0) { return []; }
    let best: number[] = opts[0];
    let bestNim: number = 9999; let bestA: number = -1;
    for (let k = 0; k < opts.length; k++) {
      const h: number = opts[k][0]; const a: number = opts[k][1]; const b: number = opts[k][2];
      const after: number = this.nimValue(this.applyMove(heaps, h, a, b));
      let better: boolean = false;
      if (after < bestNim) { better = true; }
      else if (after === bestNim) {
        if (a > bestA) { better = true; }
        else if (a === bestA && h < best[0]) { better = true; }
      }
      if (better) { best = opts[k]; bestNim = after; bestA = a; }
    }
    return best;
  }

  /** 普通：拆最大的一堆，取最小 a（只拆出 1）；确定性 */
  private normalMove(heaps: number[]): number[] {
    const opts: number[][] = this.legalMoves(heaps);
    if (opts.length === 0) { return []; }
    let maxH: number = 0;
    for (let k = 0; k < opts.length; k++) { if (opts[k][0] > maxH) { maxH = opts[k][0]; } }
    for (let k = 0; k < opts.length; k++) { if (opts[k][0] === maxH) { return opts[k]; } }
    return opts[0];
  }

  private easyMove(heaps: number[]): number[] {
    const opts: number[][] = this.legalMoves(heaps);
    if (opts.length === 0) { return []; }
    let idx: number = Math.floor(Math.random() * opts.length);
    if (idx < 0) { idx = 0; }
    if (idx >= opts.length) { idx = opts.length - 1; }
    return opts[idx];
  }

  private aiChoose(tier: number, heaps: number[]): number[] {
    if (tier <= 0) { return this.easyMove(heaps); }
    if (tier === 1) { return this.normalMove(heaps); }
    return this.hardMove(heaps);
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.aiSeq += 1;
    this.diff = GameDiff.of('grundy');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.heaps = [20];
    this.turn = 0;
    this.over = false;
    this.moves = 0;
    this.msg = TG('有 20 颗石子堆成一大堆。你们轮流把它拆开：每次选一堆（至少 3 颗），分成两堆不相等的正整数。轮到谁没有可拆的堆，谁就输！');
    this.startedAt = Date.now();
    this.tickN += 1;
    console.info('GRUNDY_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' heaps=20');
  }

  private onPlayerPick(heap: number, a: number, b: number): void {
    if (this.over || this.turn !== 0) { return; }
    const opts: number[][] = this.legalMoves(this.heaps);
    let ok: boolean = false;
    for (let i = 0; i < opts.length; i++) { if (opts[i][0] === heap && opts[i][1] === a && opts[i][2] === b) { ok = true; } }
    if (!ok) { return; }
    Haptics.tap();
    this.aiSeq += 1;
    const nxt: number[] = this.applyMove(this.heaps, heap, a, b);
    this.heaps = nxt;
    this.moves += 1;
    const nim: number = this.nimValue(nxt);
    console.info('GRUNDY_MOVE who=player heap=' + String(heap) + ' split=' + String(a) + '+' + String(b) + ' heaps=' + this.heapsText(nxt) + ' nim=' + String(nim) + ' moves=' + String(this.moves));
    if (this.legalMoves(nxt).length === 0) { this.finishHand(true); return; }
    this.turn = 1;
    this.msg = TG4('你把 {0} 分成了 {1}+{2}。还剩 {3} 堆。电脑想一想……', heap, a, b, nxt.length);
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
    const mv: number[] = this.aiChoose(this.diff, this.heaps);
    if (mv.length < 3) { this.finishHand(false); return; }
    const heap: number = mv[0]; const a: number = mv[1]; const b: number = mv[2];
    const nxt: number[] = this.applyMove(this.heaps, heap, a, b);
    this.heaps = nxt;
    this.moves += 1;
    const nim: number = this.nimValue(nxt);
    console.info('GRUNDY_AI diff=' + String(this.diff) + ' heap=' + String(heap) + ' split=' + String(a) + '+' + String(b) + ' heaps=' + this.heapsText(nxt) + ' nim=' + String(nim) + ' moves=' + String(this.moves));
    if (this.legalMoves(nxt).length === 0) { this.finishHand(false); return; }
    this.turn = 0;
    this.msg = TG2('电脑把 {0} 分成了 {1}+{2}。轮到你。', heap, a, b);
    this.tickN += 1;
  }

  private finishHand(playerWon: boolean): void {
    this.aiSeq += 1;
    this.over = true;
    this.turn = playerWon ? 0 : 1;
    const score: number = this.scoreFor(playerWon);
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    if (playerWon) { this.msg = TG('你把对手的堆拆到无处可拆，赢了！🎉'); }
    else { this.msg = TG('电脑抢先拆完了最后一手，这次它赢了，再来一局？'); }
    this.tickN += 1;
    console.info('GRUNDY_END solved=' + String(playerWon) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' moves=' + String(this.moves) + ' winner=' + (playerWon ? 'player' : 'ai') + ' hintsUsed=' + String(hintsUsed));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'grundy', solved: playerWon, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN += 1;
      return;
    }
    const chosen: number[] = this.hardMove(this.heaps);
    if (chosen.length < 3) { return; }
    Haptics.tap();
    this.hintsLeft -= 1;
    const heap: number = chosen[0]; const a: number = chosen[1]; const b: number = chosen[2];
    const after: number = this.nimValue(this.applyMove(this.heaps, heap, a, b));
    if (after === 0) {
      this.msg = TG4('提示：把 {0} 分成 {1}+{2}。走后 SG 异或和 = {3}（0 是必败位）——你把必败位留给了电脑！', heap, a, b, after);
    } else {
      this.msg = TG4('提示：把 {0} 分成 {1}+{2}。走后 SG 异或和 = {3}；当前局面是必败位（异或和 0），对手有必胜应对，这是当前最稳的一手，尽力而为！', heap, a, b, after);
    }
    this.tickN += 1;
    console.info('GRUNDY_HINT heap=' + String(heap) + ' split=' + String(a) + '+' + String(b) + ' afterNim=' + String(after) + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 自测 ─────────

  private eqMove(mv: number[], h: number, a: number, b: number): boolean {
    return mv.length === 3 && mv[0] === h && mv[1] === a && mv[2] === b;
  }

  /** 确定性对局：pHard/aHard=true 用困难、false 用普通；返回 "步数|胜者(P/A)|升序终局堆(加号连接)" */
  private playOut(pHard: boolean, aHard: boolean): string {
    let heaps: number[] = [20]; let turn: number = 0; let moves: number = 0;
    for (let k = 0; k < 40; k++) {
      const mv: number[] = turn === 0 ? (pHard ? this.hardMove(heaps) : this.normalMove(heaps)) : (aHard ? this.hardMove(heaps) : this.normalMove(heaps));
      if (mv.length < 3) { break; }
      heaps = this.applyMove(heaps, mv[0], mv[1], mv[2]); moves += 1; turn = 1 - turn;
    }
    const winner: string = turn === 0 ? 'A' : 'P';
    return String(moves) + '|' + winner + '|' + this.heapsText(heaps);
  }

  private runSelfTest(): void {
    this.testing = true;
    // t1 参数 / SG 表 / 初始异或和
    const t1: boolean = this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1
      && this.scoreFor(true) === 100 && this.scoreFor(false) === 20
      && this.sgArr.length === 21 && this.sgArr[1] === 0 && this.sgArr[2] === 0 && this.sgArr[3] === 1 && this.sgArr[4] === 0
      && this.sgArr[5] === 2 && this.sgArr[12] === 1 && this.sgArr[13] === 3 && this.sgArr[18] === 4 && this.sgArr[19] === 3 && this.sgArr[20] === 0
      && this.nimValue([20]) === 0;
    // t2 异或和夹具
    const t2: boolean = this.nimValue([12]) === 1 && this.nimValue([9, 11]) === 3 && this.nimValue([1, 4, 15]) === 1
      && this.nimValue([1, 1, 1]) === 0 && this.nimValue([13, 2, 5]) === 1 && this.nimValue([3, 4]) === 1
      && this.nimValue([5, 7, 8]) === 0 && this.nimValue([]) === 0 && this.nimValue([1, 2]) === 0
      && this.nimValue([3, 9]) === 0 && this.nimValue([4, 16]) === 3 && this.nimValue([1, 12, 7]) === 1;
    // t3 合法拆分
    const m20: number[][] = this.legalMoves([20]); const m12: number[][] = this.legalMoves([12]);
    const t3: boolean = m20.length === 9 && this.eqMove(m20[0], 20, 1, 19) && this.eqMove(m20[8], 20, 9, 11)
      && m12.length === 5 && this.eqMove(m12[0], 12, 1, 11) && this.eqMove(m12[4], 12, 5, 7)
      && this.legalMoves([1, 2]).length === 0 && this.legalMoves([]).length === 0
      && this.legalMoves([3]).length === 1 && this.eqMove(this.legalMoves([3])[0], 3, 1, 2)
      && this.legalMoves([4]).length === 1 && this.eqMove(this.legalMoves([4])[0], 4, 1, 3)
      && this.legalMoves([5]).length === 2 && this.legalMoves([1, 12, 7]).length === 8
      && this.legalMoves([5, 7, 8]).length === 8 && this.legalMoves([3, 9]).length === 5
      && this.legalMoves([9, 11]).length === 9 && this.legalMoves([3, 4, 13]).length === 8;
    // t4 困难夹具（Python 独立镜像）
    const t4: boolean = this.eqMove(this.hardMove([20]), 20, 9, 11) && this.eqMove(this.hardMove([12]), 12, 3, 9)
      && this.eqMove(this.hardMove([16]), 16, 5, 11) && this.eqMove(this.hardMove([1, 19]), 19, 8, 11)
      && this.eqMove(this.hardMove([1, 12, 7]), 7, 3, 4) && this.eqMove(this.hardMove([5, 7, 8]), 7, 3, 4)
      && this.eqMove(this.hardMove([3, 9]), 9, 3, 6) && this.eqMove(this.hardMove([9, 11]), 9, 4, 5)
      && this.eqMove(this.hardMove([3, 4, 13]), 13, 6, 7) && this.eqMove(this.hardMove([2, 5, 13]), 13, 2, 11)
      && this.eqMove(this.hardMove([1, 4, 15]), 15, 6, 9) && this.eqMove(this.hardMove([3, 3, 5, 9]), 9, 4, 5)
      && this.eqMove(this.hardMove([4, 16]), 16, 5, 11) && this.hardMove([1, 1, 1]).length === 0 && this.hardMove([1, 2]).length === 0;
    // t5 普通启发（与困难有区分）与简单随机合法性
    const t5: boolean = this.eqMove(this.normalMove([20]), 20, 1, 19) && this.eqMove(this.normalMove([12]), 12, 1, 11)
      && this.eqMove(this.normalMove([16]), 16, 1, 15) && this.eqMove(this.normalMove([1, 19]), 19, 1, 18)
      && this.eqMove(this.normalMove([1, 12, 7]), 12, 1, 11) && this.eqMove(this.normalMove([5, 7, 8]), 8, 1, 7)
      && this.eqMove(this.normalMove([9, 11]), 11, 1, 10) && this.eqMove(this.normalMove([3, 4, 13]), 13, 1, 12)
      && this.eqMove(this.normalMove([1, 4, 15]), 15, 1, 14) && this.eqMove(this.normalMove([3, 3, 5, 9]), 9, 1, 8)
      && this.eqMove(this.normalMove([4, 16]), 16, 1, 15) && this.normalMove([1, 1]).length === 0
      && this.eqMove(this.aiChoose(2, [20]), 20, 9, 11) && this.eqMove(this.aiChoose(1, [20]), 20, 1, 19);
    let easyOk: boolean = true;
    for (let it = 0; it < 60; it++) {
      const hs: number[] = it % 3 === 0 ? [20] : (it % 3 === 1 ? [9, 11] : [5, 7, 8]);
      const e: number[] = this.easyMove(hs); const opts: number[][] = this.legalMoves(hs);
      let has: boolean = false;
      for (let k = 0; k < opts.length; k++) { if (this.eqMove(e, opts[k][0], opts[k][1], opts[k][2])) { has = true; } }
      if (!has) { easyOk = false; }
    }
    // t6 移动 / 排序 / 终局边界
    const a1: number[] = this.applyMove([20], 20, 9, 11); const a2: number[] = this.applyMove([9, 11], 9, 4, 5); const a3: number[] = this.applyMove([1, 19], 19, 8, 11);
    const t6: boolean = easyOk && a1.length === 2 && a1[0] === 9 && a1[1] === 11
      && a2.length === 3 && a2[0] === 4 && a2[1] === 5 && a2[2] === 11
      && a3.length === 3 && a3[0] === 1 && a3[1] === 8 && a3[2] === 11
      && this.legalMoves(a1).length > 0 && this.heapsText([1, 1, 2]) === '1+1+2'
      && this.nimValue([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2]) === 0;
    // t7 SG 表递推自洽：n=3..20 用全部不等拆分求 mex，等于 sgArr[n]；开局 9 种拆分走后异或和均不为 0（8 种 = 3、20→2+18 = 4）
    let sgOk: boolean = true;
    for (let n = 3; n <= 20; n++) {
      const seen: boolean[] = [];
      for (let z = 0; z < 64; z++) { seen.push(false); }
      for (let a = 1; a <= Math.floor((n - 1) / 2); a++) {
        const b: number = n - a;
        if (a === b) { continue; }
        const v: number = this.sgArr[a] ^ this.sgArr[b];
        if (v < 64) { seen[v] = true; }
      }
      let mex: number = 0;
      while (mex < 64 && seen[mex]) { mex += 1; }
      if (mex !== this.sgArr[n]) { sgOk = false; }
    }
    let openOk: boolean = true; let c3: number = 0; let c4: number = 0;
    for (let k = 0; k < m20.length; k++) {
      const v: number = this.nimValue(this.applyMove([20], m20[k][0], m20[k][1], m20[k][2]));
      if (v === 0) { openOk = false; }
      if (v === 3) { c3 += 1; }
      if (v === 4) { c4 += 1; }
    }
    openOk = openOk && m20.length === 9 && c3 === 8 && c4 === 1;
    const t7: boolean = sgOk && openOk && this.sgArr[3] === 1 && this.sgArr[13] === 3 && this.sgArr[18] === 4 && this.sgArr[20] === 0;
    // t8 确定性对局夹具（Python 同式先算）
    const hh: string = this.playOut(true, true); const hn: string = this.playOut(true, false);
    const nh: string = this.playOut(false, true); const nn: string = this.playOut(false, false);
    const t8: boolean = hh === '14|A|1+1+1+1+1+1+1+1+1+1+2+2+2+2+2'
      && hn === '13|P|1+1+1+1+1+1+1+1+2+2+2+2+2+2'
      && nh === '14|A|1+1+1+1+1+1+1+1+1+1+2+2+2+2+2'
      && nn === '18|A|1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+1+2';
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('GRUNDYTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private heapIndices(): number[] {
    const out: number[] = [];
    for (let i = 0; i < this.heaps.length; i++) { out.push(i); }
    return out;
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC752：语言文化背景推广批次2——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC745：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC725：豆包CLI原生生成的原创水粉插画《棋逢小友》（紫猫头鹰×橙狐）。仅已读紧凑态作思考伙伴填充留白；
      // 纯装饰、无文案/交互/判定，首次展开与手动重开规则时隐藏，不挤长规则。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.grundy_strategy_friends_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('格伦迪分堆')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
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

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        ForEach(this.heapIndices(), (idx: number) => {
          Text(String(this.heaps[idx])).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
            .fontColor(this.heaps[idx] >= 3 ? '#3A2A00' : this.theme.ink)
            .backgroundColor(this.heaps[idx] >= 3 ? Palette.amber : this.theme.surfaceAlt)
            .width(Math.max(30, this.heaps[idx] * 13)).height(38).borderRadius(10).margin({ left: 2, right: 2, bottom: 4 })
        }, (idx: number) => 'hp' + String(idx) + '_' + String(this.heaps[idx]) + '_' + String(this.tickN))
      }
      .width('100%')

      Text(TG2('SG 异或和 = {0}（0 是必败位）', this.nimValue(this.heaps))).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      if (!this.over && this.turn === 0) {
        Text(TG('你的出手（把一堆分成两个不相等的正整数）：')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center)
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(this.legalMoves(this.heaps), (mv: number[]) => {
            Button(String(mv[0]) + '→' + String(mv[1]) + '+' + String(mv[2])).fontSize(11).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .backgroundColor(Palette.violet).height(36).width('23.5%').margin({ bottom: 4 }).padding({ left: 0, right: 0 })
              .onClick(() => { this.onPlayerPick(mv[0], mv[1], mv[2]); })
          }, (mv: number[]) => 'gm' + String(mv[0]) + '_' + String(mv[1]) + '_' + String(mv[2]) + '_' + String(this.tickN))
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
        Text(TG('规则：开局一堆 20 颗石子。两人轮流选一堆（至少 3 颗），把它分成两堆不相等的正整数（如 5→1+4 或 2+3；不能 4→2+2）。1 颗或 2 颗的堆不能再拆。轮到谁没有任何可拆的堆，谁就输——没有和棋。困难电脑与提示使用 Sprague–Grundy 值：每堆 n 颗的 SG 值 g(n) 的异或和决定局面（0 是必败位）；g(1..20)=0,0,1,0,2,1,0,2,1,0,2,1,3,2,1,3,2,4,3,0，所以开局 20 颗的异或和是 0（先手必败位）。困难档总把异或和 0 留给对手；普通档总拆最大的一堆且尽量只拆出 1；简单档随机拆。获胜得 100 分，落败得 20 分。'))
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
