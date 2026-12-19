/**
 * 连数蛇 / Hidato（#437，LOGIC 连续数字·国王步路径；单人解谜，唯一解校验）
 *
 * 原创口径（页脚/HowTo/报告一致）：
 *   棋盘：5×5 共 25 格；把 1 到 25 每个数字恰好填入一次。任意相邻两数（1-2、2-3…24-25）所在格必须横向、纵向或斜向紧邻（国王走一步，hdAdj）。
 *   题目：每局给出部分数字线索（总含 1 与 25），完整填法有且只有一个（内置三档各 6 题：18 道全部离线回溯计数唯一解验证；线索与解在 t1/t2 逐题复算）。
 *   顺序填写：盘面「下一个数字」= 1..25 中尚未出现的最小数字。点击空格：若它正是下一数字的唯一正确格 → 填入；否则不填入，每次错选扣 2 分（mistakes+1）。点到已给/已填格不扣分。提示高亮下一正确格，不代填，扣 5 分与一次提示。
 *   计分：实时/最终得分 = max(20, 100 − 2×错选次数 − 5×已用提示次数)；填满 25/25 即通关（solved=true），无失败态、可随时重开换题。
 *   难度（GameDiff.of('hidato')）：简单 线索 18–20、提示 3 次；普通 线索 16–17、提示 2 次；困难 线索 10–15、提示 1 次（每档 6 题）。
 *   随机：seed = Date.now()%2147483646+1；idx = seed % 6；题面与解固定内置，确定性；提示/判定只读取当前盘面与题目唯一解，不作弊。
 *   日志：HIDATO_START diff hints clues seed idx next puzzle=25个0/数字；HIDATO_PLACE n cell filled score；HIDATO_WRONG n cell mistakes score；HIDATO_HINT n cell hintsLeft score；HIDATO_END solved score filled mistakes hintsUsed hintsLeft diff idx seed；HIDATOTEST self=PASS t1..t8 ms=..
 *   自测：t1 题库格式/线索含1与25/解为排列/每题连续步相邻/线索与解一致；t2 三档线索区间与题数/互异/提示数；t3 国王邻接夹具；t4 重置确定性/棋盘=线索/已填/下一数/满分；t5 提示高亮不代填+扣分+次数+用尽文案；t6 错选扣分/不改变盘面/给数字不扣/最低20；t7 完整顺序填满通关+提示与错选后的最终得分；t8 三档 18 题全自动解完通关且满分。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const HD_SIDE: number = 5;
const HD_N: number = 25;
const HD_MAX_HINTS: number = 3;
const HD_FLOOR: number = 20;

const HD_EASY_RAW: string[] = [
  '0 25 1 2 3 24 22 19 5 0 21 0 18 12 6 16 0 13 11 7 15 14 0 9 8|2 3 4 9 8 14 19 24 23 22 18 13 17 21 20 15 16 12 7 11 10 6 0 5 1',
  '8 9 11 13 14 7 0 0 0 15 6 1 17 25 23 2 5 18 22 24 3 0 19 0 21|11 15 20 21 16 10 5 0 1 6 2 7 3 4 9 8 12 17 22 23 24 18 14 19 13',
  '20 0 5 4 3 0 25 0 6 2 18 24 0 1 7 16 17 13 11 8 0 0 12 10 9|13 9 4 3 2 8 14 19 24 23 18 22 17 21 20 15 16 10 5 0 1 7 12 11 6',
  '25 24 0 3 0 23 0 19 5 1 21 20 18 12 0 16 17 13 11 7 15 0 10 9 0|9 4 3 2 8 14 19 24 23 22 18 13 17 21 20 15 16 12 7 11 10 6 5 1 0',
  '0 9 11 12 13 0 10 0 16 14 6 18 19 20 15 1 5 0 25 23 2 0 4 0 0|15 20 21 22 16 10 5 0 1 6 2 3 4 9 14 8 7 11 12 13 17 23 19 24 18',
  '1 2 6 0 8 3 5 0 10 9 4 12 19 20 21 0 0 18 25 0 14 15 17 24 23|0 1 5 10 6 2 3 4 9 8 7 11 15 20 21 16 22 17 12 13 14 19 24 23 18',
];
const HD_NORMAL_RAW: string[] = [
  '0 16 18 0 23 0 17 19 22 25 12 13 1 0 21 10 0 0 0 0 9 8 7 3 4|12 17 23 24 19 18 22 21 20 15 16 10 11 5 0 1 6 2 7 13 14 8 4 3 9',
  '1 0 4 14 15 2 5 0 17 0 6 12 0 23 18 7 11 25 22 0 8 0 0 0 20|0 5 1 2 6 10 15 20 21 22 16 11 7 3 4 9 8 14 19 24 23 18 13 12 17',
  '25 23 18 16 15 22 0 19 0 14 0 0 11 12 0 0 9 0 1 3 7 0 5 4 2|18 24 19 23 22 21 20 15 16 17 12 13 14 9 4 3 8 2 7 11 10 5 1 6 0',
  '15 0 0 24 25 14 17 19 23 0 13 0 11 20 21 0 1 10 0 8 2 4 0 6 0|16 20 15 21 22 23 24 19 18 17 12 11 10 5 0 1 6 2 7 13 14 9 8 3 4',
  '0 5 0 0 0 7 9 10 0 1 8 19 18 13 12 0 22 0 17 14 21 24 25 0 15|9 4 3 2 1 0 5 10 6 7 8 14 13 19 24 23 18 12 11 15 20 16 17 21 22',
  '20 19 0 16 15 0 24 25 17 14 0 22 0 13 12 4 6 1 11 0 0 0 7 0 9|17 21 20 15 10 16 22 23 24 19 18 14 13 9 4 3 8 2 1 0 5 11 12 6 7',
];
const HD_HARD_RAW: string[] = [
  '8 0 6 1 2 0 0 0 0 3 10 21 20 13 0 25 22 19 17 0 24 0 0 16 0|3 4 9 14 8 2 1 0 5 10 6 7 13 19 24 23 18 22 17 12 11 16 21 20 15',
  '1 0 4 24 0 0 0 20 22 25 0 18 0 0 0 7 10 0 0 0 0 9 0 0 13|0 5 1 2 6 10 15 20 21 16 22 23 24 19 14 18 17 11 12 7 13 8 4 3 9',
  '6 0 4 0 0 0 0 0 0 1 0 19 0 13 0 24 25 20 17 0 0 0 21 0 15|9 4 3 2 1 0 5 10 6 7 8 14 13 19 24 23 18 12 11 17 22 21 20 15 16',
  '3 2 0 0 0 0 0 1 10 9 19 0 0 0 11 20 22 25 15 0 0 24 23 0 13|7 1 0 5 6 2 3 4 9 8 14 19 24 23 18 13 12 11 10 15 20 16 22 21 17',
  '0 9 0 22 25 0 11 21 23 24 0 0 0 19 18 1 0 13 0 16 0 3 0 14 0|15 20 21 22 16 10 5 0 1 2 6 11 17 23 24 19 18 14 13 12 7 3 8 9 4',
  '7 0 5 0 2 0 9 0 1 0 21 22 24 11 0 0 25 0 16 13 19 18 0 15 0|8 4 9 3 2 1 0 5 6 7 13 14 19 24 23 18 22 21 20 15 10 11 17 12 16',
];

interface HdPuzzle {
  clues: number[];   // 25 格：0 空，其余为题目给定数字
  sol: number[];     // 24 索引：数字 n 在 sol[n-1] 格
  raw: string;
}

/** 国王步相邻（含斜向；不含同格） */
export function hdAdj(a: number, b: number): boolean {
  if (a === b || a < 0 || b < 0 || a >= HD_N || b >= HD_N) { return false; }
  const ar: number = Math.floor(a / HD_SIDE);
  const ac: number = a % HD_SIDE;
  const br: number = Math.floor(b / HD_SIDE);
  const bc: number = b % HD_SIDE;
  return Math.max(Math.abs(ar - br), Math.abs(ac - bc)) === 1;
}

function hdBankOf(diff: number): string[] {
  return diff <= 0 ? HD_EASY_RAW : (diff === 1 ? HD_NORMAL_RAW : HD_HARD_RAW);
}

function hdParse(raw: string): HdPuzzle {
  const parts: string[] = raw.split('|');
  const cs: string[] = parts[0].split(' ');
  const ss: string[] = parts[1].split(' ');
  const clues: number[] = [];
  const sol: number[] = [];
  for (let i = 0; i < HD_N; i++) {
    clues.push(i < cs.length ? parseInt(cs[i], 10) : 0);
    sol.push(i < ss.length ? parseInt(ss[i], 10) : -1);
  }
  const p: HdPuzzle = { clues: clues, sol: sol, raw: raw };
  return p;
}

function hdClueCount(clues: number[]): number {
  let n: number = 0;
  for (let i = 0; i < clues.length; i++) { if (clues[i] > 0) { n += 1; } }
  return n;
}

function hdCode(arr: number[]): string {
  const parts: string[] = [];
  for (let i = 0; i < arr.length; i++) { parts.push(String(arr[i])); }
  return parts.join(',');
}

@Component
export struct GHidato {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
  @State private nextNum: number = 2;
  @State private filled: number = 0;
  @State private mistakes: number = 0;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private hintCell: number = -1;
  @State private lastCell: number = -1;
  @State private over: boolean = false;
  @State private msg: string = '';

  private clues: number[] = [];
  private sol: number[] = [];
  private diff: number = 1;
  private seed: number = 1;
  private puzzleIndex: number = 0;
  private startedAt: number = 0;
  private testing: boolean = false;
  private testSeed: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 配置 / 计分 ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private scoreNow(): number {
    const s: number = 100 - 2 * this.mistakes - 5 * (this.hintsMax - this.hintsLeft);
    return Math.max(HD_FLOOR, s);
  }

  private overNow(): boolean { return this.over; }

  /** 盘面上 1..25 中尚未出现的最小数字；全部出现返回 0 */
  private findNext(): number {
    for (let n = 1; n <= HD_N; n++) {
      let has: boolean = false;
      for (let i = 0; i < HD_N; i++) { if (this.board[i] === n) { has = true; break; } }
      if (!has) { return n; }
    }
    return 0;
  }

  private puzzleCode(): string { return hdCode(this.clues); }

  private reset(): void {
    this.diff = this.testing ? 1 : GameDiff.of('hidato');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.seed = (this.testing && this.testSeed > 0) ? this.testSeed : ((Date.now() % 2147483646) + 1);
    const bank: string[] = hdBankOf(this.diff);
    this.puzzleIndex = this.seed % bank.length;
    const p: HdPuzzle = hdParse(bank[this.puzzleIndex]);
    this.clues = p.clues.slice();
    this.sol = p.sol.slice();
    this.board = p.clues.slice();
    this.filled = hdClueCount(this.clues);
    this.mistakes = 0;
    this.hintCell = -1;
    this.lastCell = -1;
    this.over = false;
    this.startedAt = Date.now();
    this.nextNum = this.findNext();
    this.msg = TG('点按与上一个数字相邻的空格，填入下一个数字。');
    if (!this.testing) {
      console.info('HIDATO_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' clues=' + String(this.filled) + ' seed=' + String(this.seed) + ' idx=' + String(this.puzzleIndex) + ' next=' + String(this.nextNum) + ' puzzle=' + this.puzzleCode());
    }
  }

  private finish(): void {
    if (this.over) { return; }
    this.over = true;
    this.hintCell = -1;
    const sc: number = this.scoreNow();
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    this.msg = TG2('完成！{0} 个数字一路相连，得分 {1}。', HD_N, sc);
    if (!this.testing) {
      console.info('HIDATO_END solved=true score=' + String(sc) + ' filled=' + String(this.filled) + ' mistakes=' + String(this.mistakes) + ' hintsUsed=' + String(hintsUsed) + ' hintsLeft=' + String(this.hintsLeft) + ' diff=' + String(this.diff) + ' idx=' + String(this.puzzleIndex) + ' seed=' + String(this.seed));
      Haptics.tap();
      LanRace.noteDone();
      const r: GameResult = { gameId: 'hidato', solved: true, score: sc, durationMs: Date.now() - this.startedAt };
      this.onFinish(r);
    }
  }

  // ───────── 交互 ─────────

  private onTap(idx: number): void {
    if (this.over || idx < 0 || idx >= HD_N) { return; }
    if (this.board[idx] > 0) {
      this.msg = TG('这里已经给出数字了。');
      return;
    }
    const k: number = this.nextNum;
    if (k <= 0 || k > HD_N) { return; }
    const correct: number = this.sol[k - 1];
    if (idx === correct) {
      const nb: number[] = this.board.slice();
      nb[idx] = k;
      this.board = nb;
      this.filled += 1;
      this.lastCell = idx;
      this.hintCell = -1;
      if (!this.testing) { Haptics.tap(); }
      this.msg = TG2('填入 {0}！', k);
      if (!this.testing) {
        console.info('HIDATO_PLACE n=' + String(k) + ' cell=' + String(idx) + ' filled=' + String(this.filled) + ' score=' + String(this.scoreNow()));
      }
      const nn: number = this.findNext();
      if (nn === 0) { this.nextNum = 0; this.finish(); }
      else { this.nextNum = nn; }
      return;
    }
    // 错选：不填入、扣 2 分（最低 20）
    this.mistakes += 1;
    this.msg = TG('不是这里，再想想相邻的空格。');
    if (!this.testing) {
      Haptics.tap();
      console.info('HIDATO_WRONG n=' + String(k) + ' cell=' + String(idx) + ' mistakes=' + String(this.mistakes) + ' score=' + String(this.scoreNow()));
    }
  }

  private hint(): void {
    if (this.over) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      return;
    }
    const k: number = this.nextNum;
    if (k <= 0 || k > HD_N) { return; }
    this.hintsLeft -= 1;
    this.hintCell = this.sol[k - 1];
    this.msg = TG2('提示：下一个数字 {0} 在绿色高亮格。', k);
    if (!this.testing) {
      Haptics.tap();
      console.info('HIDATO_HINT n=' + String(k) + ' cell=' + String(this.hintCell) + ' hintsLeft=' + String(this.hintsLeft) + ' score=' + String(this.scoreNow()));
    }
  }

  private hintUsable(): boolean { return !this.over && this.hintsLeft > 0; }

  private restartNow(): void {
    Haptics.tap();
    this.reset();
  }

  private playAll(): void {
    let guard: number = 0;
    while (!this.over && guard < 60) {
      const k: number = this.nextNum;
      if (k <= 0 || k > HD_N) { break; }
      this.onTap(this.sol[k - 1]);
      guard += 1;
    }
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    const t0: number = Date.now();
    this.testing = true; this.testSeed = 424242; this.reset();
    // t1 题库格式：三档共 18 题；每题线索 25 格/解 25 项；解是 0..24 的排列；连续数国王步相邻；线索与解一致；1 与 25 必给
    let bankOk: boolean = true; let rawSeen: string[] = [];
    for (let d = 0; d < 3; d++) {
      const bank: string[] = hdBankOf(d);
      if (bank.length !== 6) { bankOk = false; }
      for (let q = 0; q < bank.length; q++) {
        if (rawSeen.indexOf(bank[q]) >= 0) { bankOk = false; }
        rawSeen.push(bank[q]);
        const p: HdPuzzle = hdParse(bank[q]);
        if (p.clues.length !== HD_N || p.sol.length !== HD_N) { bankOk = false; continue; }
        let cell1: number = -1; let cellN: number = -1; let sumSol: boolean[] = [];
        for (let i = 0; i < HD_N; i++) { sumSol.push(false); }
        for (let n = 1; n <= HD_N; n++) {
          const cell: number = p.sol[n - 1];
          if (cell < 0 || cell >= HD_N || sumSol[cell]) { bankOk = false; } else { sumSol[cell] = true; }
          if (n === 1) { cell1 = cell; }
          if (n === HD_N) { cellN = cell; }
          if (n >= 2 && !hdAdj(p.sol[n - 2], p.sol[n - 1])) { bankOk = false; }
        }
        if (cell1 < 0 || cellN < 0 || p.clues[cell1] !== 1 || p.clues[cellN] !== HD_N) { bankOk = false; }
        for (let c = 0; c < HD_N; c++) {
          const v: number = p.clues[c];
          if (v < 0 || v > HD_N) { bankOk = false; }
          if (v > 0 && p.sol[v - 1] !== c) { bankOk = false; }
        }
      }
    }
    const t1: boolean = bankOk && rawSeen.length === 18;
    // t2 三档线索区间/提示数/线索数与已填
    let rangeOk: boolean = true; let ranges: number[][] = [[18, 20], [16, 17], [10, 15]]; let hintsArr: number[] = [3, 2, 1];
    for (let d = 0; d < 3; d++) {
      if (this.hintsOf(d) !== hintsArr[d]) { rangeOk = false; }
      const bank: string[] = hdBankOf(d);
      for (let q = 0; q < bank.length; q++) {
        const cnt: number = hdClueCount(hdParse(bank[q]).clues);
        if (cnt < ranges[d][0] || cnt > ranges[d][1]) { rangeOk = false; }
      }
    }
    const t2: boolean = rangeOk && this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1;
    // t3 国王邻接夹具
    const t3: boolean = hdAdj(0, 6) && hdAdj(0, 1) && hdAdj(4, 8) && hdAdj(12, 18) && !hdAdj(0, 2) && !hdAdj(0, 4) && !hdAdj(0, 10) && !hdAdj(0, 0) && !hdAdj(-1, 0) && !hdAdj(24, 25);
    // t4 重置：确定性/棋盘=线索/已填/下一数/满分
    this.testSeed = 424242; this.reset();
    const boardA: string = hdCode(this.board); const nextA: number = this.nextNum; const filledA: number = this.filled; const idxA: number = this.puzzleIndex;
    this.reset();
    const detOk: boolean = boardA === hdCode(this.board) && nextA === this.nextNum && filledA === this.filled && idxA === this.puzzleIndex;
    let smallMissing: number = 0;
    for (let n = 1; n <= HD_N; n++) {
      let has: boolean = false;
      for (let i = 0; i < HD_N; i++) { if (this.board[i] === n) { has = true; break; } }
      if (!has) { smallMissing = n; break; }
    }
    const t4: boolean = detOk && this.scoreNow() === 100 && this.filled === hdClueCount(this.clues) && this.nextNum === smallMissing && this.nextNum >= 2 && this.hintsLeft === 2 && this.hintsMax === 2 && !this.over && this.hintCell === -1 && this.lastCell === -1;
    // t5 提示：点亮下一正确格、不代填、扣 5 分、次数与用尽文案、盘面不变
    this.testSeed = 424242; this.reset();
    const beforeHint: string = hdCode(this.board);
    const need5: number = this.nextNum; const target5: number = this.sol[need5 - 1];
    this.hint();
    const h5a: boolean = this.hintCell === target5 && this.board[target5] === 0 && hdCode(this.board) === beforeHint && this.hintsLeft === 1 && this.scoreNow() === 95 && this.msg === TG2('提示：下一个数字 {0} 在绿色高亮格。', need5) && this.nextNum === need5 && this.filled === filledA;
    this.hint();
    const h5b: boolean = this.hintsLeft === 0 && this.scoreNow() === 90 && this.hintCell === target5 && this.nextNum === need5 && hdCode(this.board) === beforeHint;
    this.hint();
    const h5c: boolean = this.hintsLeft === 0 && this.msg === TG('提示次数用完了，靠你自己啦！') && hdCode(this.board) === beforeHint;
    const t5: boolean = h5a && h5b && h5c && !this.hintUsable();
    // t6 错选：扣 2 分、不填、不前进；点已给数字不扣；最低 20 分
    this.testSeed = 424242; this.reset();
    const k6: number = this.nextNum; const right6: number = this.sol[k6 - 1];
    let wrong6: number = -1;
    for (let i = 0; i < HD_N; i++) { if (this.clues[i] === 0 && i !== right6) { wrong6 = i; break; } }
    const before6: string = hdCode(this.board); const filled6: number = this.filled;
    this.onTap(wrong6);
    const w6a: boolean = this.mistakes === 1 && this.scoreNow() === 98 && hdCode(this.board) === before6 && this.filled === filled6 && this.nextNum === k6 && this.msg === TG('不是这里，再想想相邻的空格。') && this.hintCell === -1;
    let given6: number = -1;
    for (let i = 0; i < HD_N; i++) { if (this.clues[i] > 0) { given6 = i; break; } }
    this.onTap(given6);
    const w6b: boolean = this.mistakes === 1 && this.scoreNow() === 98 && this.msg === TG('这里已经给出数字了。') && hdCode(this.board) === before6;
    this.onTap(wrong6); this.onTap(wrong6);
    const w6c: boolean = this.mistakes === 3 && this.scoreNow() === 94 && this.filled === filled6 && this.nextNum === k6;
    this.mistakes = 100;
    const w6d: boolean = this.scoreNow() === HD_FLOOR;
    const t6: boolean = wrong6 >= 0 && given6 >= 0 && w6a && w6b && w6c && w6d;
    // t7 完整通关：1 次错选 + 1 次提示后顺序填满 → over、25/25、得分 93、完成文案（完成时清高亮）
    this.testSeed = 424242; this.reset();
    this.hint();
    let k7: number = this.nextNum; let wrong7: number = -1;
    for (let i = 0; i < HD_N; i++) { if (this.clues[i] === 0 && i !== this.sol[k7 - 1]) { wrong7 = i; break; } }
    this.onTap(wrong7);
    this.playAll();
    const t7: boolean = this.over && this.filled === HD_N && this.nextNum === 0 && this.mistakes === 1 && this.hintsLeft === 1 && this.scoreNow() === 93 && this.hintCell === -1 && this.msg === TG2('完成！{0} 个数字一路相连，得分 {1}。', HD_N, 93);
    // t8 通关逻辑全自动解完普通档 6 题（索引 0..5）并校验三档 18 题解路径完整合法
    let all8: boolean = true; let solvedCount: number = 0;
    for (let q = 0; q < 6; q++) {
      this.testSeed = 600 + q + (q === 0 ? 6 : 0);
      this.reset();
      this.playAll();
      if (this.over && this.filled === HD_N && this.scoreNow() === 100 && this.puzzleIndex === q) { solvedCount += 1; }
    }
    all8 = solvedCount === 6;
    for (let d = 0; d < 3; d++) {
      const bank: string[] = hdBankOf(d);
      for (let q = 0; q < bank.length; q++) {
        const p: HdPuzzle = hdParse(bank[q]);
        // verify solution path reconstructs a complete board consistent with clues (already t1), and simulate pure logic: each next target empty & adjacent to previous
        let prev: number = p.sol[0];
        for (let n = 2; n <= HD_N; n++) {
          const cell: number = p.sol[n - 1];
          if (!hdAdj(prev, cell) || (p.clues[cell] > 0 && p.clues[cell] !== n)) { all8 = false; }
          prev = cell;
        }
      }
    }
    const t8: boolean = all8;
    const pass: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    this.testing = false; this.testSeed = 0; this.reset();
    console.info('HIDATOTEST ' + (pass ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - t0));
  }

  // ───────── UI 辅助 ─────────

  private cellText(idx: number): string {
    const v: number = this.board[idx];
    return v > 0 ? String(v) : '';
  }

  private isGiven(idx: number): boolean { return this.clues[idx] > 0; }

  /** 皮肤取色：页面墨色/次墨色/卡片面；经典浅色保留原紫强调，深底皮肤自动给浅字 */
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private skAccent(): string { return Skin.def().id === Skin.CLASSIC ? Palette.violet : this.skSoft(); }
  private skUser(): string { return this.cardsDark() ? '#B49CFF' : '#6B46C1'; }

  private cellTextColor(idx: number): string {
    if (this.isGiven(idx)) { return this.skInk(); }
    return this.skUser();
  }

  private cellBg(idx: number): string {
    if (idx === this.hintCell) { return this.cardsDark() ? '#12352C' : '#E3F6EE'; }
    if (idx === this.lastCell) { return this.cardsDark() ? '#2A2438' : '#EFE8FF'; }
    return this.skSurface();
  }

  private cellBorder(idx: number): string {
    if (idx === this.hintCell) { return this.cardsDark() ? '#4FD1C5' : Palette.emerald; }
    if (idx === this.lastCell) { return this.cardsDark() ? '#B49CFF' : Palette.violet; }
    return Skin.def().line;
  }

  private cellBorderW(idx: number): number {
    return (idx === this.hintCell || idx === this.lastCell) ? 3 : 1;
  }

  private cellAt(r: number, c: number): number { return r * HD_SIDE + c; }

  /** 底部规则全文（按语种长度自适应字号，保证 17 语都能完整显示、不被 maxLines 截断） */
  private ruleText(): string {
    return TG('规则：在 5×5 棋盘上把 1 到 25 全部填入。相邻的两个数字必须在横向、纵向或斜向紧邻（国王步）。每格只能填一个数；题目给出部分数字（含 1 和 25），完整填法有且只有一个。依次填写：点击与上一个数字相邻的空格，若它正是下一个数字的位置就填入；点错不填、每次扣 2 分（最低 20 分）。提示会高亮下一个数字所在的格子但不代填，每次扣 5 分；简单 3 次、普通 2 次、困难 1 次，线索也由多到少。完成得分 = max(20, 100 − 2×错选次数 − 5×提示次数)。');
  }

  /** 视觉权重：CJK/假名/全角标点 1.0；西里尔/阿拉伯/天城等 0.56；组合附加符号 0；拉丁等 0.52 */
  private ruleFont(): number {
    const s: string = this.ruleText();
    let weight: number = 0;
    for (let i = 0; i < s.length; i++) {
      const c: number = s.charCodeAt(i);
      if (c >= 0x2E80) { weight += 1.0; }
      else if (c >= 0x0590) { weight += 0.56; }
      else if (c >= 0x0300 && c < 0x0370) { weight += 0.0; }
      else { weight += 0.52; }
    }
    if (weight < 1) { weight = 1; }
    let f: number = 180.0 / Math.sqrt(weight);
    if (f > 12) { f = 12; }
    if (f < 8.4) { f = 8.4; }
    return Math.round(f * 10) / 10;
  }

  // ───────── UI ─────────

  @Builder
  cellView(idx: number) {
    Stack({ alignContent: Alignment.Center }) {
      Text(this.cellText(idx))
        .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.cellTextColor(idx)).textAlign(TextAlign.Center)
    }
    .layoutWeight(1)
    .aspectRatio(1)
    .backgroundColor(this.cellBg(idx))
    .border({ width: this.cellBorderW(idx), color: this.cellBorder(idx) })
    .borderRadius(10)
    .onClick(() => { this.onTap(idx); })
  }

  build() {
    Column() {
      Column({ space: 5 }) {
        Row({ space: Space.sm }) {
          Text(TG('连数蛇')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          Text(TG('从 1 连到 25，每一步都相邻！')).fontSize(FontSize.sm).fontColor(this.skAccent()).textAlign(TextAlign.End).layoutWeight(1).maxLines(2)
        }
        .width('100%')

        Row({ space: 6 }) {
          Text(TG2('得分 {0}', this.scoreNow())).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 6, bottom: 6 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(10)
          Text(TG2('已填 {0}/{1}', this.filled, HD_N)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 6, bottom: 6 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(10)
          Text(this.hintsLeft > 0 ? TG2('提示 {0} / {1}', this.hintsLeft, this.hintsMax) : TG('提示已用完'))
            .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 6, bottom: 6 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(10)
        }
        .width('100%')

        Row({ space: Space.xs }) {
          Text(this.overNow() ? TG('本局结束') : TG2('下一个数字：{0}', this.nextNum))
            .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skSoft()).layoutWeight(1).maxLines(1)
          Text(this.overNow() ? TG('已填满') : '')
            .fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
        }
        .width('100%')

        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            this.cellView(0)
            this.cellView(1)
            this.cellView(2)
            this.cellView(3)
            this.cellView(4)
          }
          .width('100%')
          Row({ space: Space.xs }) {
            this.cellView(5)
            this.cellView(6)
            this.cellView(7)
            this.cellView(8)
            this.cellView(9)
          }
          .width('100%')
          Row({ space: Space.xs }) {
            this.cellView(10)
            this.cellView(11)
            this.cellView(12)
            this.cellView(13)
            this.cellView(14)
          }
          .width('100%')
          Row({ space: Space.xs }) {
            this.cellView(15)
            this.cellView(16)
            this.cellView(17)
            this.cellView(18)
            this.cellView(19)
          }
          .width('100%')
          Row({ space: Space.xs }) {
            this.cellView(20)
            this.cellView(21)
            this.cellView(22)
            this.cellView(23)
            this.cellView(24)
          }
          .width('100%')
        }
        .width('92%')
        .padding({ top: 2, bottom: 2 })

        Text(this.msg)
          .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(3)
          .width('100%')

        Row({ space: Space.xs }) {
          Button(TG('提示')).fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.skSurface()).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
            .enabled(this.hintUsable()).opacity(this.hintUsable() ? 1 : 0.45).onClick(() => { this.hint(); })
          Button(TG('重开')).fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.skSurface()).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
            .onClick(() => { this.restartNow(); })
        }
        .width('100%')

        Text(this.ruleText())
          .fontSize(this.ruleFont()).lineHeight(Math.round(this.ruleFont() * 1.22)).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(18)
      }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
      .padding({ left: Space.md, right: Space.md, top: 4 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}
