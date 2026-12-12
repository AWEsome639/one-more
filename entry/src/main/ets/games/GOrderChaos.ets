/**
 * 秩序与混沌 / Order and Chaos —— 6×6，连五对抗（2026-12-09，第 381 款）
 *
 * 规则：
 *  · 6×6 棋盘；双方都可以在任意空格放下 **X 或 O**（每步自选符号）；
 *  · 秩序方（先手）：棋盘上只要出现任意一条 **五连**（横/竖/斜，不区分 X/O），秩序立即获胜；
 *  · 混沌方（后手）：只要棋盘填满仍没有五连，混沌获胜；
 *  · AI 默认执混沌：优先阻止秩序下一步成五，其次压低「半成型线」的数量。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanMatch, Side } from '../core/LanMatch';
import { LanRace } from '../core/LanRace';

const N: number = 6;
const CELLS: number = 36;
const WIN: number = 5;

/** 所有长度 5 的直线（横/竖/两斜） */
const LINES: number[][] = (() => {
  const out: number[][] = [];
  const dirs: number[][] = [[0, 1], [1, 0], [1, 1], [1, -1]];
  for (let r = 0; r < N; r++) {
    for (let c = 0; c < N; c++) {
      for (let d = 0; d < dirs.length; d++) {
        const dr: number = dirs[d][0];
        const dc: number = dirs[d][1];
        const er: number = r + dr * (WIN - 1);
        const ec: number = c + dc * (WIN - 1);
        if (er < 0 || er >= N || ec < 0 || ec >= N) { continue; }
        const L: number[] = [];
        for (let k = 0; k < WIN; k++) { L.push((r + dr * k) * N + (c + dc * k)); }
        out.push(L);
      }
    }
  }
  return out;
})();

@Component
export struct GOrderChaos {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private turn: number = 1;      // 1 秩序、2 混沌
  @State private selSym: number = 1;    // 1 X、2 O
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hotSeat: boolean = false;
  @State private hintIdx: number = -1;

  private cs: number = 84;
  private off: number = 8;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 40, Bp.height * 0.58, 520);
    this.cs = Math.max(38, Math.floor((cap - this.off * 2) / N));
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) { this.msg = TG('联机对局：等对手'); }
    this.startedAt = Date.now();
  }

  aboutToDisappear(): void { this.cancelAi(); }

  onRestart(): void { this.cancelAi(); this.testing = false; this.reset(); this.startedAt = Date.now(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    const c: number[] = [];
    for (let i = 0; i < CELLS; i++) { c.push(0); }
    this.cells = c;
    this.turn = 1; this.selSym = 1; this.over = false; this.hintIdx = -1;
    this.msg = TG('秩序先手：放 X 或 O');
    this.draw();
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
    for (let r = 0; r <= N; r++) {
      ctx.beginPath(); ctx.moveTo(this.off, this.ys(r)); ctx.lineTo(W - this.off, this.ys(r)); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(this.xs(r), this.off); ctx.lineTo(this.xs(r), W - this.off); ctx.stroke();
    }
    for (let i = 0; i < CELLS; i++) {
      const v: number = this.cells[i];
      if (v === 0) { continue; }
      const r: number = Math.floor(i / N);
      const c: number = i % N;
      const cx: number = this.xs(c) + this.cs / 2;
      const cy: number = this.ys(r) + this.cs / 2;
      ctx.strokeStyle = v === 1 ? Palette.primary : Palette.amber;
      ctx.lineWidth = Math.max(2, this.cs * 0.1);
      const s: number = this.cs * 0.26;
      if (v === 1) {
        ctx.beginPath();
        ctx.moveTo(cx - s, cy - s); ctx.lineTo(cx + s, cy + s);
        ctx.moveTo(cx + s, cy - s); ctx.lineTo(cx - s, cy + s);
        ctx.stroke();
      } else {
        ctx.beginPath(); ctx.arc(cx, cy, s, 0, Math.PI * 2); ctx.stroke();
      }
    }
    if (this.hintIdx >= 0) {
      const r: number = Math.floor(this.hintIdx / N);
      const c: number = this.hintIdx % N;
      ctx.beginPath();
      ctx.arc(this.xs(c) + this.cs / 2, this.ys(r) + this.cs / 2, this.cs * 0.4, 0, Math.PI * 2);
      ctx.strokeStyle = Palette.emerald;
      ctx.lineWidth = 3;
      ctx.stroke();
    }
  }

  private hasFive(c: number[]): boolean {
    for (let l = 0; l < LINES.length; l++) {
      const L: number[] = LINES[l];
      const a: number = c[L[0]];
      if (a === 0) { continue; }
      if (a === c[L[1]] && a === c[L[2]] && a === c[L[3]] && a === c[L[4]]) { return true; }
    }
    return false;
  }

  private full(): boolean {
    for (let i = 0; i < CELLS; i++) { if (this.cells[i] === 0) { return false; } }
    return true;
  }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 3) { return; }
    const sym: number = Number.parseInt(d.charAt(1), 10);
    const idx: number = Number.parseInt(d.substring(2), 10);
    if (idx < 0 || idx >= CELLS || this.cells[idx] !== 0 || (sym !== 1 && sym !== 2)) { return; }
    const save: number = this.turn;
    this.turn = this.myNum() === 1 ? 2 : 1;
    this.place(idx, sym, false);
    this.turn = this.myNum();
    this.draw();
  }

  private place(i: number, sym: number, recordAction: boolean = true): void {
    if (this.over || i < 0 || i >= CELLS || this.cells[i] !== 0 || (sym !== 1 && sym !== 2)) { return; }
    if (recordAction && LanMatch.isActive()) { LanMatch.record('s' + String(sym) + String(i)); }
    const c: number[] = this.cells.slice();
    c[i] = sym;
    this.cells = c;
    this.hintIdx = -1;
    this.draw();
    if (this.hasFive(c)) { this.finish(1); return; }
    if (this.full()) { this.finish(2); return; }
    this.turn = this.turn === 1 ? 2 : 1;
    this.msg = this.turn === 1 ? TG('秩序：放 X 或 O') : TG('混沌：放 X 或 O');
    this.draw();
    if (LanMatch.isActive()) { this.turn = this.myNum(); this.draw(); return; }
    if (!this.hotSeat && this.turn === 2) { this.scheduleAi(); }
  }

  private scheduleAi(): void {
    this.cancelAi();
    const lv: number = GameDiff.of('order_chaos');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(lv); }, 380);
  }

  /** 混沌 AI：先堵「下一步成五」，再压低半成型线 */
  /** 一步的「为什么」：堵死五连 / 搅乱局面（混沌方视角） */
  private whyOrderChaos(code: number): string {
    if (code === 1) { return TG('堵死五连'); }
    return TG('搅乱局面');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyOrderChaos(1) === TG('堵死五连');
    const b: boolean = this.whyOrderChaos(2) === TG('搅乱局面');
    console.info('ORDERCHAOSWHYTEST self=' + ((a && b) ? 'PASS' : 'FAIL'));
  }

  private aiMove(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    const empties: number[] = [];
    for (let i = 0; i < CELLS; i++) { if (this.cells[i] === 0) { empties.push(i); } }
    if (empties.length === 0) { return; }
    if (level === 0) {
      const i: number = empties[Math.floor(Math.random() * empties.length)];
      this.place(i, Math.random() < 0.5 ? 1 : 2);
      if (!this.over) { this.msg = TG('AI：') + this.whyOrderChaos(2); }
      return;
    }
    let best: number = empties[0];
    let bestSym: number = 1;
    let bestScore: number = 1e9;
    let bestRisk: number = 0;
    for (let k = 0; k < empties.length; k++) {
      for (let sym = 1; sym <= 2; sym++) {
        const c: number[] = this.cells.slice();
        c[empties[k]] = sym;
        if (this.hasFive(c)) { continue; }   // 这步会立刻让秩序赢
        // 统计「再填 n 个就能成五」的线：空位越少威胁越大
        let risk: number = 0;
        for (let l = 0; l < LINES.length; l++) {
          const L: number[] = LINES[l];
          let empty: number = 0;
          let kinds: number = 0;
          let first: number = 0;
          for (let q = 0; q < WIN; q++) {
            const v: number = c[L[q]];
            if (v === 0) { empty++; continue; }
            if (first === 0) { first = v; kinds = 1; }
            else if (v !== first) { kinds = 2; }
          }
          if (kinds <= 1 && empty > 0 && empty <= 2) { risk += (3 - empty) * (3 - empty); }
        }
        const score: number = risk * 10 + Math.floor(Math.random() * (level === 1 ? 6 : 0));
        if (score < bestScore) { bestScore = score; best = empties[k]; bestSym = sym; bestRisk = risk; }
      }
    }
    this.place(best, bestSym);
    if (!this.over) { this.msg = TG('AI：') + this.whyOrderChaos(bestRisk > 0 ? 1 : 2); }
  }

  private hint(): void {
    if (this.over) { return; }
    if (!this.hotSeat && this.turn !== 1) { return; }
    let best: number = -1;
    let bestSym: number = 1;
    let bestScore: number = -1e9;
    for (let i = 0; i < CELLS; i++) {
      if (this.cells[i] !== 0) { continue; }
      for (let sym = 1; sym <= 2; sym++) {
        const c: number[] = this.cells.slice();
        c[i] = sym;
        let sc: number = 0;
        if (this.hasFive(c)) { sc += 10000; }
        // 半成型线：空位 1~2 的线越多越好
        for (let l = 0; l < LINES.length; l++) {
          const L: number[] = LINES[l];
          let empty: number = 0;
          let kinds: number = 0;
          let first: number = 0;
          for (let q = 0; q < WIN; q++) {
            const v: number = c[L[q]];
            if (v === 0) { empty++; continue; }
            if (first === 0) { first = v; kinds = 1; }
            else if (v !== first) { kinds = 2; }
          }
          if (kinds <= 1 && empty > 0 && empty <= 2) { sc += (3 - empty) * 5; }
        }
        if (sc > bestScore) { bestScore = sc; best = i; bestSym = sym; }
      }
    }
    if (best < 0) { return; }
    this.hintIdx = best;
    this.selSym = bestSym;
    // 为什么：能直接成五 > 做出四连 > 压低对手的线
    const cc: number[] = this.cells.slice();
    cc[best] = bestSym;
    let why: string = TG('压低威胁');
    if (this.hasFive(cc)) {
      why = TG('直接成五');
    } else {
      for (let l = 0; l < LINES.length; l++) {
        const L: number[] = LINES[l];
        let four: boolean = true;
        for (let q = 0; q < WIN; q++) {
          const v: number = cc[L[q]];
          if (v !== bestSym) { four = false; }
        }
        if (four) { why = TG('做出四连'); break; }
      }
    }
    this.msg = TG('建议：放') + (bestSym === 1 ? ' X ' : ' O ') + String(Math.floor(best / N) + 1) + ',' + String(best % N + 1) + '（' + why + '）';
    this.draw();
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 1 ? TG('五连出现，秩序获胜') : TG('棋盘填满仍无五连，混沌获胜');
    this.draw();
    const res: GameResult = {
      gameId: 'order_chaos', solved: winner === 1,
      score: winner === 1 ? 520 : 140,
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'order_chaos');
    this.reset();
    this.applyRemote('s120');
    const ok: boolean = this.cells[20] === 1 && this.turn === 1;
    LanMatch.end();
    console.info('OCLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    this.reset();
    // 1) 横五连
    const a: number[] = this.cells.slice();
    for (let k = 0; k < 5; k++) { a[k] = 1; }
    const h: boolean = this.hasFive(a) === true;
    // 2) 竖五连
    const b: number[] = this.cells.slice();
    for (let k = 0; k < 5; k++) { b[k * N] = 2; }
    const v: boolean = this.hasFive(b) === true;
    // 3) 只有四连不算
    const c: number[] = this.cells.slice();
    for (let k = 0; k < 4; k++) { c[k] = 1; }
    const four: boolean = this.hasFive(c) === false;
    this.testing = false;
    console.info('OCTEST self=' + ((h && v && four) ? 'PASS' : 'FAIL'));
    this.reset();
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(this.turn === 1 ? TG('秩序') : TG('混沌'))
          .fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor(this.turn === 1 ? Palette.primary : Palette.amber)
        Text(this.msg)
          .fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
          .maxLines(2).layoutWeight(1)
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button('X')
          .fontSize(FontSize.md).fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .backgroundColor(this.selSym === 1 ? Palette.primary : Skin.altBg(this.theme.surfaceAlt))
          .fontColor(this.selSym === 1 ? '#FFFFFF' : this.theme.ink)
          .onClick(() => { Haptics.tap(); this.selSym = 1; this.draw(); })
        Button('O')
          .fontSize(FontSize.md).fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .backgroundColor(this.selSym === 2 ? Palette.amber : Skin.altBg(this.theme.surfaceAlt))
          .fontColor(this.selSym === 2 ? '#FFFFFF' : this.theme.ink)
          .onClick(() => { Haptics.tap(); this.selSym = 2; this.draw(); })
        Button(TG('提示'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.hint(); })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button(this.hotSeat ? TG('双人') : TG('1 人 + AI'))
          .fontSize(FontSize.xs).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => {
            Haptics.tap();
            this.hotSeat = !this.hotSeat;
            this.reset();
            this.msg = this.hotSeat ? TG('双人：轮流放子，符号自选') : TG('秩序先手：放 X 或 O');
          })
      }.width('100%').padding({ left: Space.md, right: Space.md })


      Canvas(this.ctx)
        .width(this.boardSize())
        .height(this.boardSize())
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Down || this.over) { return; }
          if (!this.canAct()) { return; }
          const x: number = e.touches[0].x;
          const y: number = e.touches[0].y;
          const c: number = Math.floor((x - this.off) / this.cs);
          const r: number = Math.floor((y - this.off) / this.cs);
          if (r < 0 || r >= N || c < 0 || c >= N) { return; }
          Haptics.tap();
          this.place(r * N + c, this.selSym);
        })


      Text(TG('出现五连秩序赢；填满仍无五连混沌赢'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
