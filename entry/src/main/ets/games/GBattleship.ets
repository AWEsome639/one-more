/**
 * 海战棋 / Battleship —— 10×10，双方各 5 艘舰（2026-12-09，第 384 款）
 *
 * 规则：
 *  · 10×10 海图；双方各 5 艘舰：5 / 4 / 3 / 3 / 2 格，横竖放置、不重叠、不接触边界；
 *  · 轮流开火一格；命中该格属于某舰则标记命中，否则标记未中；
 *  · 任一方的 17 个舰格全部被命中即落败；玩家先手。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const N: number = 10;
const CELLS: number = 100;
const SIZES: number[] = [5, 4, 3, 3, 2];

@Component
export struct GBattleship {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private shotA: boolean[] = [];     // 玩家轰过的敌方格
  @State private shotP: boolean[] = [];     // AI 轰过的我方格
  @State private over: boolean = false;
  @State private turn: number = 1;
  @State private msg: string = '';
  @State private hintCell: number = -1;

  private shipA: number[][] = [];           // AI 舰队（玩家要打）
  private shipP: number[][] = [];           // 玩家舰队
  private aiQueue: number[] = [];
  private cs: number = 32;
  private off: number = 6;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 40, Bp.height * 0.55, 460);
    this.cs = Math.max(24, Math.floor((cap - this.off * 2) / N));
    this.reset();
    this.runSelfTest();
    this.runWhyTest();
    this.startedAt = Date.now();
  }

  aboutToDisappear(): void { this.cancelAi(); }
  onRestart(): void { this.cancelAi(); this.testing = false; this.reset(); this.startedAt = Date.now(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    const a: boolean[] = [];
    const b: boolean[] = [];
    for (let i = 0; i < CELLS; i++) { a.push(false); b.push(false); }
    this.shotA = a; this.shotP = b;
    this.shipA = this.placeFleet();
    this.shipP = this.placeFleet();
    this.aiQueue = [];
    this.turn = 1; this.over = false; this.hintCell = -1;
    this.msg = TG('点敌方格开火');
    this.draw();
  }

  /** 随机放 5 艘，互不重叠 */
  private placeFleet(): number[][] {
    const used: boolean[] = [];
    for (let i = 0; i < CELLS; i++) { used.push(false); }
    const out: number[][] = [];
    for (let s = 0; s < SIZES.length; s++) {
      const len: number = SIZES[s];
      let placed: boolean = false;
      for (let tries = 0; tries < 500 && !placed; tries++) {
        const horiz: boolean = Math.random() < 0.5;
        const r0: number = Math.floor(Math.random() * (horiz ? N : N - len + 1));
        const c0: number = Math.floor(Math.random() * (horiz ? N - len + 1 : N));
        const cells: number[] = [];
        let ok: boolean = true;
        for (let k = 0; k < len; k++) {
          const r: number = horiz ? r0 : r0 + k;
          const c: number = horiz ? c0 + k : c0;
          const i: number = r * N + c;
          if (used[i]) { ok = false; break; }
          cells.push(i);
        }
        if (!ok) { continue; }
        for (let k = 0; k < cells.length; k++) { used[cells[k]] = true; }
        out.push(cells);
        placed = true;
      }
    }
    return out;
  }

  private isShipHit(ships: number[][], shots: boolean[], i: number): boolean {
    for (let s = 0; s < ships.length; s++) {
      if (ships[s].indexOf(i) >= 0) { return true; }
    }
    return false;
  }

  private allSunk(ships: number[][], shots: boolean[]): boolean {
    for (let s = 0; s < ships.length; s++) {
      for (let k = 0; k < ships[s].length; k++) {
        if (!shots[ships[s][k]]) { return false; }
      }
    }
    return true;
  }

  private xs(c: number): number { return this.off + c * this.cs; }
  private ys(r: number): number { return this.off + r * this.cs; }
  private boardSize(): number { return this.off * 2 + N * this.cs; }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const W: number = this.boardSize();
    ctx.clearRect(0, 0, W, W);
    ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
    ctx.fillRect(0, 0, W, W);
    ctx.strokeStyle = Skin.def().line;
    ctx.lineWidth = 1;
    for (let k = 0; k <= N; k++) {
      ctx.beginPath(); ctx.moveTo(this.off, this.ys(k)); ctx.lineTo(W - this.off, this.ys(k)); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(this.xs(k), this.off); ctx.lineTo(this.xs(k), W - this.off); ctx.stroke();
    }
    for (let i = 0; i < CELLS; i++) {
      if (!this.shotA[i]) { continue; }
      const r: number = Math.floor(i / N);
      const c: number = i % N;
      const cx: number = this.xs(c) + this.cs / 2;
      const cy: number = this.ys(r) + this.cs / 2;
      if (this.isShipHit(this.shipA, this.shotA, i)) {
        ctx.strokeStyle = Palette.rose;
        ctx.lineWidth = 3;
        ctx.beginPath();
        ctx.moveTo(cx - this.cs * 0.22, cy - this.cs * 0.22); ctx.lineTo(cx + this.cs * 0.22, cy + this.cs * 0.22);
        ctx.moveTo(cx + this.cs * 0.22, cy - this.cs * 0.22); ctx.lineTo(cx - this.cs * 0.22, cy + this.cs * 0.22);
        ctx.stroke();
      } else {
        ctx.fillStyle = this.theme.inkSoft;
        ctx.beginPath(); ctx.arc(cx, cy, this.cs * 0.16, 0, Math.PI * 2); ctx.fill();
      }
    }
    if (this.hintCell >= 0) {
      const r: number = Math.floor(this.hintCell / N);
      const c: number = this.hintCell % N;
      ctx.strokeStyle = Palette.emerald;
      ctx.lineWidth = 3;
      ctx.strokeRect(this.xs(c) + 2, this.ys(r) + 2, this.cs - 4, this.cs - 4);
    }
  }

  private fire(i: number): void {
    if (this.over || this.shotA[i]) { return; }
    const s: boolean[] = this.shotA.slice();
    s[i] = true;
    this.shotA = s;
    const hit: boolean = this.isShipHit(this.shipA, s, i);
    this.hintCell = -1;
    this.draw();
    if (hit) { Haptics.success(); this.msg = TG('命中！'); } else { Haptics.tap(); this.msg = TG('未中'); }
    if (this.allSunk(this.shipA, s)) { this.finish(1); return; }
    this.turn = 2;
    this.draw();
    this.scheduleAi();
  }

  private scheduleAi(): void {
    this.cancelAi();
    const lv: number = GameDiff.of('battleship');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiFire(lv); }, 420);
  }

  /** AI：有命中点就四邻试探，否则按棋盘格奇偶随机 */
  /** 一步的「为什么」：补刀 / 搜索 / 试探（纯函数） */
  private whyBattleship(code: number): string {
    if (code === 1) { return TG('补刀'); }
    if (code === 2) { return TG('搜索'); }
    return TG('试探');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyBattleship(1) === TG('补刀');
    const b: boolean = this.whyBattleship(2) === TG('搜索');
    const c: boolean = this.whyBattleship(3) === TG('试探');
    console.info('BSWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiFire(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    const free: number[] = [];
    for (let i = 0; i < CELLS; i++) { if (!this.shotP[i]) { free.push(i); } }
    if (free.length === 0) { this.turn = 1; return; }
    let pick: number = -1;
    let code: number = 3;
    // 命中过但未沉的位置，优先四邻
    const hits: number[] = [];
    for (let i = 0; i < CELLS; i++) {
      if (this.shotP[i] && this.isShipHit(this.shipP, this.shotP, i)) { hits.push(i); }
    }
    for (let k = 0; k < hits.length && pick < 0; k++) {
      const r: number = Math.floor(hits[k] / N);
      const c: number = hits[k] % N;
      const cand: number[] = [];
      if (r > 0) { cand.push((r - 1) * N + c); }
      if (r < N - 1) { cand.push((r + 1) * N + c); }
      if (c > 0) { cand.push(r * N + c - 1); }
      if (c < N - 1) { cand.push(r * N + c + 1); }
      for (let q = 0; q < cand.length; q++) {
        if (!this.shotP[cand[q]]) { pick = cand[q]; code = 1; }
      }
    }
    if (pick < 0) {
      // 奇偶格优先（简单档不加）
      for (let k = 0; k < free.length && pick < 0; k++) {
        const i: number = free[k];
        const r: number = Math.floor(i / N);
        const c: number = i % N;
        if (level === 0 || (r + c) % 2 === 0) { pick = i; code = 2; }
      }
      if (pick < 0) { pick = free[0]; }
    }
    const s: boolean[] = this.shotP.slice();
    s[pick] = true;
    this.shotP = s;
    const hit: boolean = this.isShipHit(this.shipP, s, pick);
    this.draw();
    if (hit) { Haptics.fail(); } else { Haptics.tap(); }
    this.msg = TG('AI：') + this.whyBattleship(code) + (hit ? ' · ' + TG('命中') : '');
    if (this.allSunk(this.shipP, s)) { this.finish(2); return; }
    this.turn = 1;
  }

  private hint(): void {
    if (this.over || this.turn !== 1) { return; }
    // 提示：优先「与已知命中点同行/同列」的未知格（符合海战推理）
    let best: number = -1;
    for (let i = 0; i < CELLS && best < 0; i++) {
      if (this.shotA[i]) { continue; }
      const r: number = Math.floor(i / N);
      const c: number = i % N;
      for (let k = 0; k < N; k++) {
        const a: number = r * N + k;
        const b: number = k * N + c;
        if (a !== i && this.shotA[a] && this.isShipHit(this.shipA, this.shotA, a)) { best = i; break; }
        if (b !== i && this.shotP[b] === false && this.shotA[b] && this.isShipHit(this.shipA, this.shotA, b)) { best = i; break; }
      }
    }
    if (best < 0) {
      for (let i = 0; i < CELLS; i++) {
        if (this.shotA[i]) { continue; }
        const r: number = Math.floor(i / N);
        const c: number = i % N;
        if ((r + c) % 2 === 0) { best = i; break; }
      }
    }
    if (best < 0) { return; }
    this.hintCell = best;
    this.msg = TG('建议：') + String(Math.floor(best / N) + 1) + ',' + String(best % N + 1);
    this.draw();
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 1 ? TG('你击沉了全部敌舰，获胜') : TG('你的舰队全被击沉');
    this.draw();
    const res: GameResult = {
      gameId: 'battleship', solved: winner === 1,
      score: winner === 1 ? 620 : 140,
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runSelfTest(): void {
    this.testing = true;
    const f: number[][] = this.placeFleet();
    // 1) 5 艘、长度 5/4/3/3/2
    let total: number = 0;
    const lens: number[] = [];
    for (let s = 0; s < f.length; s++) { total += f[s].length; lens.push(f[s].length); }
    const okLen: boolean = f.length === 5 && total === 17 &&
      lens.indexOf(5) >= 0 && lens.indexOf(4) >= 0 && lens.indexOf(2) >= 0;
    // 2) 不重叠
    const seen: boolean[] = [];
    for (let i = 0; i < CELLS; i++) { seen.push(false); }
    let overlap: boolean = false;
    for (let s = 0; s < f.length; s++) {
      for (let k = 0; k < f[s].length; k++) {
        if (seen[f[s][k]]) { overlap = true; }
        seen[f[s][k]] = true;
      }
    }
    // 3) 命中判定
    const hit: boolean = this.isShipHit([f[0]], [], f[0][0]) === true &&
      this.isShipHit([f[0]], [], (f[0][0] + 50) % 100) === false;
    this.testing = false;
    console.info('BSTEST self=' + ((okLen && !overlap && hit) ? 'PASS' : 'FAIL'));
    this.reset();
  }

  build() {
    Column({ space: Space.sm }) {
      Text(this.msg)
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
        .maxLines(2).textAlign(TextAlign.Center)
        .padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button(TG('提示'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重新开局'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Canvas(this.ctx)
        .width(this.boardSize())
        .height(this.boardSize())
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Down || this.over || this.turn !== 1) { return; }
          const x: number = e.touches[0].x;
          const y: number = e.touches[0].y;
          const c: number = Math.floor((x - this.off) / this.cs);
          const r: number = Math.floor((y - this.off) / this.cs);
          if (r < 0 || r >= N || c < 0 || c >= N) { return; }
          this.fire(r * N + c);
        })

      Text(TG('各 5 艘舰：5/4/3/3/2 格；先打光对方 17 格者胜'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
