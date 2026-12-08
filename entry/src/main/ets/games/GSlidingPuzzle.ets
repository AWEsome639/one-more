/**
 * 数字华容道 / 15-Puzzle —— 4×4，滑动拼回 1–15（2026-12-09，第 385 款）
 *
 * 规则：
 *  · 4×4 盘，15 个数字块 + 1 个空格；点与空格相邻（上下左右）的数字块即可滑动；
 *  · 目标：把 1–15 按顺序排好、空格留在右下角；
 *  · 打乱由「从完成态随机走 N 步」生成 ⇒ 一定可解（不会出现无解奇偶性）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';

const N: number = 4;
const CELLS: number = 16;

@Component
export struct GSlidingPuzzle {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private tiles: number[] = [];
  @State private moves: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hintTile: number = -1;

  private cs: number = 80;
  private off: number = 8;
  private gap: number = 6;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    const cap: number = Math.min(Bp.width - 44, Bp.height * 0.52, 440);
    this.cs = Math.max(56, Math.floor((cap - this.off * 2 - 3 * this.gap) / N));
    this.reset();
    this.runSelfTest();
    this.startedAt = Date.now();
  }

  onRestart(): void { this.testing = false; this.reset(); this.startedAt = Date.now(); }

  private solvedState(): number[] {
    const s: number[] = [];
    for (let i = 1; i < CELLS; i++) { s.push(i); }
    s.push(0);
    return s;
  }

  private reset(): void {
    const s: number[] = this.solvedState();
    const steps: number = GameDiff.of('sliding_puzzle') >= 2 ? 220 : (GameDiff.of('sliding_puzzle') === 1 ? 140 : 60);
    let blank: number = CELLS - 1;
    for (let k = 0; k < steps; k++) {
      const nb: number[] = this.nbrs(blank);
      const pick: number = nb[Math.floor(Math.random() * nb.length)];
      s[blank] = s[pick];
      s[pick] = 0;
      blank = pick;
    }
    // 极小概率仍为完成态：再走一步
    if (this.isSolved(s)) {
      const nb: number[] = this.nbrs(blank);
      const pick: number = nb[0];
      s[blank] = s[pick]; s[pick] = 0;
    }
    this.tiles = s;
    this.moves = 0; this.over = false; this.hintTile = -1;
    this.msg = TG('点与空格相邻的数字');
    this.draw();
  }

  private nbrs(i: number): number[] {
    const r: number = Math.floor(i / N);
    const c: number = i % N;
    const out: number[] = [];
    if (r > 0) { out.push(i - N); }
    if (r < N - 1) { out.push(i + N); }
    if (c > 0) { out.push(i - 1); }
    if (c < N - 1) { out.push(i + 1); }
    return out;
  }

  private isSolved(t: number[]): boolean {
    const s: number[] = this.solvedState();
    for (let i = 0; i < CELLS; i++) { if (t[i] !== s[i]) { return false; } }
    return true;
  }

  private xs(c: number): number { return this.off + c * (this.cs + this.gap); }
  private ys(r: number): number { return this.off + r * (this.cs + this.gap); }
  private boardSize(): number { return this.off * 2 + N * this.cs + (N - 1) * this.gap; }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const W: number = this.boardSize();
    ctx.clearRect(0, 0, W, W);
    ctx.fillStyle = Skin.altBg(this.theme.surfaceAlt);
    ctx.fillRect(0, 0, W, W);
    for (let i = 0; i < CELLS; i++) {
      const r: number = Math.floor(i / N);
      const c: number = i % N;
      const x: number = this.xs(c);
      const y: number = this.ys(r);
      const v: number = this.tiles[i];
      if (v === 0) {
        ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
        ctx.fillRect(x, y, this.cs, this.cs);
        continue;
      }
      ctx.fillStyle = i === this.hintTile ? Palette.emerald : Palette.amber;
      ctx.fillRect(x, y, this.cs, this.cs);
      ctx.fillStyle = '#FFFFFF';
      ctx.font = 'bold ' + Math.floor(this.cs * 0.38) + 'px sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(String(v), x + this.cs / 2, y + this.cs / 2);
    }
  }

  private tap(i: number): void {
    if (this.over) { return; }
    const blank: number = this.tiles.indexOf(0);
    if (this.nbrs(blank).indexOf(i) < 0) { return; }
    const t: number[] = this.tiles.slice();
    t[blank] = t[i];
    t[i] = 0;
    this.tiles = t;
    this.moves = this.moves + 1;
    this.hintTile = -1;
    this.draw();
    if (this.isSolved(t)) { this.finish(); }
  }

  /** 曼哈顿距离总和 */
  private manhattan(t: number[]): number {
    let sum: number = 0;
    for (let i = 0; i < CELLS; i++) {
      const v: number = t[i];
      if (v === 0) { continue; }
      const goal: number = v - 1;
      sum += Math.abs(Math.floor(i / N) - Math.floor(goal / N)) + Math.abs(i % N - goal % N);
    }
    return sum;
  }

  private hint(): void {
    if (this.over) { return; }
    const blank: number = this.tiles.indexOf(0);
    const cand: number[] = this.nbrs(blank);
    let best: number = -1;
    let bestScore: number = 1e9;
    for (let k = 0; k < cand.length; k++) {
      const t: number[] = this.tiles.slice();
      t[blank] = t[cand[k]];
      t[cand[k]] = 0;
      const sc: number = this.manhattan(t);
      if (sc < bestScore) { bestScore = sc; best = cand[k]; }
    }
    if (best < 0) { return; }
    this.hintTile = best;
    const v: number = this.tiles[best];
    this.msg = TG('建议：移动') + ' ' + String(v) + '（' + TG('离目标更近') + '）';
    this.draw();
  }

  private finish(): void {
    this.over = true;
    this.msg = TG('排好了！用了') + ' ' + String(this.moves) + ' ' + TG('步');
    this.draw();
    const res: GameResult = {
      gameId: 'sliding_puzzle', solved: true,
      score: Math.max(200, 700 - this.moves * 4),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
    this.onFinish(res);
  }

  private runSelfTest(): void {
    this.testing = true;
    // 1) 完成态判定
    const s: number[] = this.solvedState();
    const a: boolean = this.isSolved(s) === true;
    // 2) 走一步后不是完成态
    const t: number[] = s.slice();
    const blank: number = 15;
    const nb: number[] = this.nbrs(blank);
    t[blank] = t[nb[0]]; t[nb[0]] = 0;
    const b: boolean = this.isSolved(t) === false;
    // 3) 可解判据：逆序数 + 空格自下往上的行号，必须为偶
    let inv: number = 0;
    const arr: number[] = [];
    for (let i = 0; i < CELLS; i++) { if (t[i] !== 0) { arr.push(t[i]); } }
    for (let i = 0; i < arr.length; i++) {
      for (let j = i + 1; j < arr.length; j++) { if (arr[i] > arr[j]) { inv++; } }
    }
    let blankPos: number = 0;
    for (let i = 0; i < CELLS; i++) { if (t[i] === 0) { blankPos = i; } }
    const rowFromBottom: number = N - 1 - Math.floor(blankPos / N);
    const solvable: boolean = (inv + rowFromBottom) % 2 === 0;
    this.testing = false;
    console.info('SPTEST self=' + ((a && b && solvable) ? 'PASS' : 'FAIL'));
    this.reset();
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(TG('步数') + ' ' + String(this.moves))
          .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        Text(this.msg)
          .fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
          .maxLines(2).layoutWeight(1).textAlign(TextAlign.End)
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button(TG('提示'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt)).fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('打乱重来'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt)).fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Canvas(this.ctx)
        .width(this.boardSize())
        .height(this.boardSize())
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Down || this.over) { return; }
          const x: number = e.touches[0].x;
          const y: number = e.touches[0].y;
          const c: number = Math.floor((x - this.off) / (this.cs + this.gap));
          const r: number = Math.floor((y - this.off) / (this.cs + this.gap));
          if (r < 0 || r >= N || c < 0 || c >= N) { return; }
          Haptics.tap();
          this.tap(r * N + c);
        })

      Text(TG('把 1–15 按顺序排好，空格留在右下角'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
