/**
 * 一笔画 / One Line —— 欧拉路径小游戏（2026-12-05，大胆做游戏）
 *
 * 规则：
 *  · 棋盘是一张网格图，边随机生成但保证存在一条「一笔走完」的路径；
 *  · 从高亮起点出发，只能走相邻且没走过的边；
 *  · 走完全部边即通关；走错可撤销，也可换一题。
 *  · 图由一次随机游走生成，游走序列本身就是一组解（可自测复算）。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';

@Component
export struct GOneLine {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private level: number = 1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private usedCount: number = 0;
  @State private totalEdges: number = 0;
  @State private uiTick: number = 0;

  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private boardSize: number = 320;
  private n: number = 4;
  private edges: number[] = [];
  private used: number[] = [];
  private sol: number[] = [];
  private start: number = 0;
  private cur: number = 0;
  private undoStack: number[] = [];
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.boardSize = Math.min(Bp.width - 48, 420);
    this.startedAt = Date.now();
    this.reset();
    this.runSelfTest();
  }

  onRestart(): void {
    this.level = 1;
    this.over = false;
    this.startedAt = Date.now();
    this.reset();
  }

  private nodeCount(): number { return this.n * this.n; }

  private eIdx(a: number, b: number): number { return a * this.n * this.n + b; }

  private neighbors(i: number): number[] {
    const x: number = i % this.n;
    const y: number = Math.floor(i / this.n);
    const out: number[] = [];
    if (x > 0) { out.push(i - 1); }
    if (x < this.n - 1) { out.push(i + 1); }
    if (y > 0) { out.push(i - this.n); }
    if (y < this.n - 1) { out.push(i + this.n); }
    return out;
  }

  private reset(): void {
    this.startedAt = Date.now();   // ★ 换一题也重置，否则时长从进游戏开始累计
    this.n = this.level <= 2 ? 4 : 5;
    this.boardSize = Math.min(Bp.width - 48, 420);
    const nn: number = this.n * this.n;
    this.edges = [];
    this.used = [];
    for (let i = 0; i < nn * nn; i++) {
      this.edges.push(0);
      this.used.push(0);
    }
    this.sol = [];
    this.undoStack = [];
    this.usedCount = 0;
    this.over = false;
    this.msg = TG('从起点出发，一笔走完所有线');
    this.buildGraph();
    this.cur = this.start;
    this.totalEdges = this.countEdges();
    console.log('ONELINE sol=' + this.sol.join(','));
    this.uiTick = this.uiTick + 1;
    this.scheduleDraw();
  }

  /** 随机游走建图：边只加一次，游走序列即一组解 */
  private buildGraph(): void {
    const nn: number = this.n * this.n;
    let cur: number = Math.floor(Math.random() * nn);
    this.start = cur;
    const path: number[] = [cur];
    const target: number = Math.min(18, (this.n === 4 ? 7 : 10) + this.level * 2);
    let count: number = 0;
    let guard: number = 0;
    while (count < target && guard < 240) {
      guard++;
      const nb: number[] = this.neighbors(cur);
      const cand: number[] = [];
      for (let k = 0; k < nb.length; k++) {
        if (this.edges[this.eIdx(cur, nb[k])] === 0) { cand.push(nb[k]); }
      }
      if (cand.length === 0) { break; }
      const nx: number = cand[Math.floor(Math.random() * cand.length)];
      this.edges[this.eIdx(cur, nx)] = 1;
      this.edges[this.eIdx(nx, cur)] = 1;
      cur = nx;
      path.push(nx);
      count++;
    }
    this.sol = path;
  }

  private countEdges(): number {
    let c: number = 0;
    const nn: number = this.n * this.n;
    for (let a = 0; a < nn; a++) {
      const nb: number[] = this.neighbors(a);
      for (let k = 0; k < nb.length; k++) {
        if (this.edges[this.eIdx(a, nb[k])] === 1) { c++; }
      }
    }
    return Math.floor(c / 2);
  }

  private nodeXY(i: number): number[] {
    const margin: number = 34;
    const step: number = (this.boardSize - margin * 2) / (this.n - 1);
    const x: number = margin + (i % this.n) * step;
    const y: number = margin + Math.floor(i / this.n) * step;
    return [x, y];
  }

  private tap(x: number, y: number): void {
    if (this.over) { return; }
    let best: number = -1;
    let bestD: number = 1e9;
    const nn: number = this.n * this.n;
    for (let i = 0; i < nn; i++) {
      const p: number[] = this.nodeXY(i);
      const d: number = (p[0] - x) * (p[0] - x) + (p[1] - y) * (p[1] - y);
      if (d < bestD) { bestD = d; best = i; }
    }
    const step: number = (this.boardSize - 68) / (this.n - 1);
    if (bestD > (step * 0.45) * (step * 0.45)) { return; }
    if (best === this.cur) { return; }
    if (this.edges[this.eIdx(this.cur, best)] === 0) {
      this.msg = TG('只能走相邻的线');
      this.uiTick = this.uiTick + 1;
      return;
    }
    if (this.used[this.eIdx(this.cur, best)] === 1) {
      this.msg = TG('这条线已经走过');
      this.uiTick = this.uiTick + 1;
      return;
    }
    Haptics.tap();
    this.used[this.eIdx(this.cur, best)] = 1;
    this.used[this.eIdx(best, this.cur)] = 1;
    this.undoStack.push(this.cur);
    this.undoStack.push(best);
    this.cur = best;
    this.usedCount = this.usedCount + 1;
    this.msg = TG('好，继续');
    this.uiTick = this.uiTick + 1;
    this.draw();
    if (this.usedCount >= this.totalEdges) { this.win(); }
  }

  private undo(): void {
    if (this.over || this.undoStack.length < 2) { return; }
    const b: number = this.undoStack.pop() as number;
    const a: number = this.undoStack.pop() as number;
    this.used[this.eIdx(a, b)] = 0;
    this.used[this.eIdx(b, a)] = 0;
    this.cur = a;
    this.usedCount = Math.max(0, this.usedCount - 1);
    this.msg = TG('撤回一步');
    this.uiTick = this.uiTick + 1;
    this.draw();
  }

  private win(): void {
    this.over = true;
    this.msg = TG('一笔完成');
    this.uiTick = this.uiTick + 1;
    this.draw();
    const r: GameResult = {
      gameId: 'one_line', solved: true,
      score: this.totalEdges * 20 + this.level * 10,
      durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  private nextLevel(): void {
    if (this.over) {
      this.level = this.level + 1;
      this.startedAt = Date.now();
      this.reset();
    }
  }

  // ── 自测 ──
  private runSelfTest(): void {
    let ok: boolean = true;
    const oldLevel: number = this.level;
    for (let lv = 1; lv <= 3; lv++) {
      this.level = lv;
      this.reset();
      const total: number = this.totalEdges;
      if (total < 4 || this.sol.length !== total + 1) { ok = false; }
      // 解序列必须每步相邻、边未重复，并覆盖全部边
      let valid: boolean = true;
      for (let i = 1; i < this.sol.length; i++) {
        const a: number = this.sol[i - 1];
        const b: number = this.sol[i];
        const ei: number = this.eIdx(a, b);
        if (this.edges[ei] !== 1) { valid = false; break; }
      }
      if (!valid) { ok = false; }
      // ★ 真覆盖率：边不重复、且数量等于总边数
      const seen: number[] = [];
      for (let i = 1; i < this.sol.length; i++) {
        const key: number = this.eIdx(this.sol[i - 1], this.sol[i]);
        if (seen.indexOf(key) >= 0) { valid = false; break; }
        seen.push(key);
      }
      if (seen.length !== total) { ok = false; }
      if (this.sol[0] !== this.start) { ok = false; }
    }
    this.level = oldLevel;
    this.reset();
    console.log('ONLINETEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  private scheduleDraw(): void { if (this.ready) { this.draw(); } }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const s: number = this.boardSize;
    const sk = Skin.def();
    ctx.clearRect(0, 0, s, s);
    const step: number = (s - 68) / (this.n - 1);
    const nn: number = this.n * this.n;
    // 边
    for (let a = 0; a < nn; a++) {
      const nb: number[] = this.neighbors(a);
      for (let k = 0; k < nb.length; k++) {
        const b: number = nb[k];
        if (b < a) { continue; }
        if (this.edges[this.eIdx(a, b)] === 0) { continue; }
        const pa: number[] = this.nodeXY(a);
        const pb: number[] = this.nodeXY(b);
        const use: boolean = this.used[this.eIdx(a, b)] === 1;
        ctx.beginPath();
        ctx.moveTo(pa[0], pa[1]);
        ctx.lineTo(pb[0], pb[1]);
        ctx.lineWidth = use ? step * 0.16 : step * 0.07;
        ctx.strokeStyle = use ? Palette.primary : sk.boardLine;
        ctx.stroke();
      }
    }
    // 节点
    for (let i = 0; i < nn; i++) {
      const p: number[] = this.nodeXY(i);
      const r: number = step * 0.18;
      ctx.beginPath();
      ctx.arc(p[0], p[1], r, 0, Math.PI * 2);
      ctx.fillStyle = i === this.start ? Palette.primary : (i === this.cur ? Palette.primaryDeep : sk.surface);
      ctx.fill();
      ctx.lineWidth = 2;
      ctx.strokeStyle = sk.line;
      ctx.stroke();
    }
  }

  build() {
    Column({ space: Space.sm }) {
      Text(TG('一笔画'))
        .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkColor(this.theme.ink))
      Text(this.msg)
        .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
        .textAlign(TextAlign.Center)
      Text(TG('已走') + ' ' + String(this.usedCount) + ' / ' + String(this.totalEdges))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
      Canvas(this.ctx)
        .width(this.boardSize).height(this.boardSize)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            this.tap(e.changedTouches[0].x, e.changedTouches[0].y);
          }
        })
      Row({ space: Space.md }) {
        Text(TG('撤销'))
          .fontSize(FontSize.xs).fontColor(this.theme.ink)
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.undo(); })
        Text(TG('换一题'))
          .fontSize(FontSize.xs).fontColor(this.theme.ink)
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.reset(); })
        if (this.over) {
          Text(TG('下一题'))
            .fontSize(FontSize.xs).fontColor(Accent.inkOn(Palette.primary))
            .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
            .backgroundColor(Palette.primary).borderRadius(Radius.full)
            .onClick(() => { Haptics.tap(); this.nextLevel(); })
        }
      }
      Text(TG('从起点出发，一笔走完所有线'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .height('100%')
    .alignItems(HorizontalAlign.Center)
    .justifyContent(FlexAlign.Center)
  }
}
