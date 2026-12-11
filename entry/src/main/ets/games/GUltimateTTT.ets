/**
 * 终极井字棋 / Ultimate Tic-Tac-Toe —— 9 个 3×3 小盘嵌套成大盘（2026-12-08，第 379 款）
 *
 * 规则：
 *  · 9 个小盘排成 3×3；先手 X、后手 O；
 *  · 你落在哪个小盘的哪一格，对手下一步就必须去对应的小盘（第 0 格 → 左上小盘）；
 *    如果那个小盘已经分出胜负或下满，对手可以下任意未结束的小盘；
 *  · 小盘里连成三子者赢下该小盘；大盘里赢得三个小盘连成一线者获胜；
 *  · 全部小盘结束仍未分胜负判和。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanMatch, Side } from '../core/LanMatch';
import { LanRace } from '../core/LanRace';

const N: number = 3;
const MAC: number = 9;
const CELLS: number = 81;
const LINES: number[][] = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8],
  [0, 3, 6], [1, 4, 7], [2, 5, 8],
  [0, 4, 8], [2, 4, 6]
];

/** 某 3×3 区段是否三连（0 无，1 X，2 O，3 满） */
function localResult(cells: number[], base: number): number {
  const v: number[] = [cells[base], cells[base + 1], cells[base + 2], cells[base + 3], cells[base + 4],
    cells[base + 5], cells[base + 6], cells[base + 7], cells[base + 8]];
  for (let i = 0; i < LINES.length; i++) {
    const L: number[] = LINES[i];
    const a: number = v[L[0]];
    if (a !== 0 && a === v[L[1]] && a === v[L[2]]) { return a; }
  }
  for (let k = 0; k < 9; k++) { if (v[k] === 0) { return 0; } }
  return 3;
}

/** 大盘是否三连（0 无，1 X，2 O） */
function macroWin(mac: number[]): number {
  for (let i = 0; i < LINES.length; i++) {
    const L: number[] = LINES[i];
    const a: number = mac[L[0]];
    if ((a === 1 || a === 2) && a === mac[L[1]] && a === mac[L[2]]) { return a; }
  }
  return 0;
}

@Component
export struct GUltimateTTT {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private mac: number[] = [];
  @State private turn: number = 1;
  @State private target: number = -1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hotSeat: boolean = false;
  @State private hintCell: number = -1;

  private cs: number = 76;
  private off: number = 8;
  private gap: number = 8;
  private ready: boolean = false;
  private canvasCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private tick: number = 0;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 32, Bp.height * 0.62);
    this.cs = Math.max(34, Math.floor((cap - 2 * this.gap) / 9));
    this.off = 8;
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    if (LanMatch.isActive()) { this.msg = TG('联机对局：等对手'); }
    this.startedAt = Date.now();
  }

  aboutToDisappear(): void { this.cancelAi(); }

  onRestart(): void {
    this.cancelAi();
    this.testing = false;
    this.reset();
    this.startedAt = Date.now();
  }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    const c: number[] = [];
    for (let i = 0; i < CELLS; i++) { c.push(0); }
    const m: number[] = [];
    for (let i = 0; i < MAC; i++) { m.push(0); }
    this.cells = c; this.mac = m;
    this.turn = 1; this.target = -1; this.over = false; this.hintCell = -1;
    this.msg = TG('X 先手：点任意一格开始');
    this.tick = 0;
    this.draw();
  }

  private xs(col: number): number { return this.off + col * this.cs + Math.floor(col / 3) * this.gap; }
  private ys(row: number): number { return this.off + row * this.cs + Math.floor(row / 3) * this.gap; }

  private boardSize(): number { return this.off * 2 + 9 * this.cs + 2 * this.gap; }

  private onReady(): void { this.ready = true; this.draw(); }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.canvasCtx;
    const W: number = this.boardSize();
    ctx.clearRect(0, 0, W, W);
    ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
    ctx.fillRect(0, 0, W, W);
    ctx.strokeStyle = Skin.def().line;
    ctx.lineWidth = 1;
    ctx.strokeRect(0.5, 0.5, W - 1, W - 1);
    // 细格线
    ctx.strokeStyle = Skin.def().line;
    ctx.lineWidth = 1;
    for (let k = 1; k < 9; k++) {
      if (k === 3 || k === 6) { continue; }
      const gx: number = this.off + k * this.cs + (k > 3 ? this.gap : 0);
      ctx.beginPath(); ctx.moveTo(gx, this.off); ctx.lineTo(gx, W - this.off); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(this.off, gx); ctx.lineTo(W - this.off, gx); ctx.stroke();
    }
    // 粗分组线
    ctx.lineWidth = 3;
    ctx.strokeStyle = Skin.def().line;
    for (let k = 1; k < 3; k++) {
      const gx: number = this.xs(k * 3) - this.gap / 2;
      ctx.beginPath(); ctx.moveTo(gx, this.off); ctx.lineTo(gx, W - this.off); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(this.off, gx); ctx.lineTo(W - this.off, gx); ctx.stroke();
    }
    // 已赢下的小盘：半透明覆盖 + 大符号
    for (let mb = 0; mb < MAC; mb++) {
      const lr: number = this.mac[mb];
      if (lr !== 1 && lr !== 2) { continue; }
      const r0: number = Math.floor(mb / 3);
      const c0: number = mb % 3;
      const bx: number = this.xs(c0 * 3) - this.gap / 2;
      const by: number = this.ys(r0 * 3) - this.gap / 2;
      const bw: number = this.cs * 3 + this.gap;
      ctx.globalAlpha = 0.18;
      ctx.fillStyle = lr === 1 ? Palette.primary : Palette.amber;
      ctx.fillRect(bx, by, bw, bw);
      ctx.globalAlpha = 1;
      ctx.fillStyle = lr === 1 ? Palette.primary : Palette.amber;
      ctx.font = 'bold ' + Math.floor(this.cs * 1.5) + 'px sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(lr === 1 ? 'X' : 'O', bx + bw / 2, by + bw / 2);
    }
    // 棋子
    for (let i = 0; i < CELLS; i++) {
      const v: number = this.cells[i];
      if (v === 0) { continue; }
      const r: number = Math.floor(i / 9);
      const c: number = i % 9;
      const cx: number = this.xs(c) + this.cs / 2;
      const cy: number = this.ys(r) + this.cs / 2;
      ctx.strokeStyle = v === 1 ? Palette.primary : Palette.amber;
      ctx.lineWidth = Math.max(2, this.cs * 0.1);
      const s: number = this.cs * 0.24;
      if (v === 1) {
        ctx.beginPath(); ctx.moveTo(cx - s, cy - s); ctx.lineTo(cx + s, cy + s);
        ctx.moveTo(cx + s, cy - s); ctx.lineTo(cx - s, cy + s); ctx.stroke();
      } else {
        ctx.beginPath(); ctx.arc(cx, cy, s, 0, Math.PI * 2); ctx.stroke();
      }
    }
    // 提示环
    if (this.hintCell >= 0) {
      const r: number = Math.floor(this.hintCell / 9);
      const c: number = this.hintCell % 9;
      ctx.beginPath();
      ctx.arc(this.xs(c) + this.cs / 2, this.ys(r) + this.cs / 2, this.cs * 0.38, 0, Math.PI * 2);
      ctx.strokeStyle = Palette.emerald;
      ctx.lineWidth = 3;
      ctx.stroke();
    }
  }

  private canPlay(mb: number): boolean { return this.mac[mb] === 0; }

  private legal(i: number): boolean {
    if (this.over || i < 0 || i >= CELLS || this.cells[i] !== 0) { return false; }
    const mb: number = Math.floor(i / 9);
    if (!this.canPlay(mb)) { return false; }
    if (this.target >= 0 && mb !== this.target) { return false; }
    return true;
  }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 2 || d.charAt(0) !== 'm') { return; }
    const idx: number = Number.parseInt(d.substring(1), 10);
    if (idx < 0 || idx >= CELLS || this.cells[idx] !== 0) { return; }
    const save: number = this.turn;
    this.turn = this.myNum() === 1 ? 2 : 1;
    this.play(idx, false);
    this.turn = this.myNum();
    this.draw();
  }

  private play(i: number, recordAction: boolean = true): void {
    if (!this.legal(i)) { return; }
    const mb: number = Math.floor(i / 9);
    const c: number[] = this.cells.slice();
    c[i] = this.turn;
    this.cells = c;
    if (recordAction && LanMatch.isActive()) { LanMatch.record('m' + String(i)); }
    const res: number = localResult(c, mb * 9);
    if (res !== 0) {
      const m: number[] = this.mac.slice();
      m[mb] = res;
      this.mac = m;
    }
    // 下一手的目标小盘 = 本格在小盘里的位置
    const local: number = i % 9;
    this.target = this.mac[local] === 0 ? local : -1;
    this.hintCell = -1;
    const w: number = macroWin(this.mac);
    this.tick++;
    this.draw();
    if (w !== 0) { this.finish(w === 1 ? 1 : 2); return; }
    let all: boolean = true;
    for (let k = 0; k < MAC; k++) { if (this.mac[k] === 0) { all = false; } }
    if (all) { this.finish(0); return; }
    this.turn = this.turn === 1 ? 2 : 1;
    this.draw();
    if (LanMatch.isActive()) { this.turn = this.myNum(); this.draw(); return; }
    if (!this.hotSeat && this.turn === 2) { this.scheduleAi(); }
  }

  private scheduleAi(): void {
    this.cancelAi();
    const level: number = GameDiff.of('ultimate_tic_tac_toe');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(level); }, 360);
  }

  /** AI：先找能直接赢下大盘/小盘的点，再按中心偏好挑 */
  private aiMove(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    const cands: number[] = [];
    for (let i = 0; i < CELLS; i++) { if (this.legal(i)) { cands.push(i); } }
    if (cands.length === 0) { return; }
    let best: number = cands[0];
    let bestScore: number = -1e9;
    for (let k = 0; k < cands.length; k++) {
      const i: number = cands[k];
      const c: number[] = this.cells.slice();
      c[i] = 2;
      const mb: number = Math.floor(i / 9);
      const m: number[] = this.mac.slice();
      const lr: number = localResult(c, mb * 9);
      if (lr === 2) { m[mb] = 2; }
      let sc: number = 0;
      if (macroWin(m) === 2) { sc += 100000; }
      if (lr === 2) { sc += 500; }
      // 给对手留的下一盘是否对他有利
      const local: number = i % 9;
      if (this.mac[local] === 0) {
        const opp: number[] = c.slice();
        const om: number[] = m.slice();
        let oppBest: boolean = false;
        for (let t = 0; t < 9; t++) {
          const j: number = local * 9 + t;
          if (opp[j] !== 0) { continue; }
          const cc: number[] = opp.slice(); cc[j] = 1;
          if (localResult(cc, local * 9) === 1) { oppBest = true; }
        }
        if (oppBest) { sc -= 400; }
      }
      // 中心偏好
      const r: number = Math.floor(i / 9);
      const cix: number = i % 9;
      if (mb === 4) { sc += 30; }
      if (cix === 4) { sc += 12; }
      if (cix === 0 || cix === 2 || cix === 6 || cix === 8) { sc += 6; }
      // 难度：简单档加噪声
      sc += Math.floor(Math.random() * (level === 0 ? 600 : (level === 1 ? 120 : 0)));
      if (sc > bestScore) { bestScore = sc; best = i; }
    }
    this.play(best);
  }

  private hint(): void {
    if (this.over) { return; }
    if (!this.hotSeat && this.turn !== 1) { return; }
    let best: number = -1;
    let bestScore: number = -1e9;
    for (let i = 0; i < CELLS; i++) {
      if (!this.legal(i)) { continue; }
      const c: number[] = this.cells.slice();
      c[i] = this.turn;
      const mb: number = Math.floor(i / 9);
      const m: number[] = this.mac.slice();
      const lr: number = localResult(c, mb * 9);
      if (lr === this.turn) { m[mb] = this.turn; }
      let sc: number = 0;
      if (macroWin(m) === this.turn) { sc += 10000; }
      if (lr === this.turn) { sc += 200; }
      if (mb === 4) { sc += 20; }
      if (i % 9 === 4) { sc += 8; }
      if (sc > bestScore) { bestScore = sc; best = i; }
    }
    if (best < 0) { return; }
    this.hintCell = best;
    // 为什么这一步：能赢大盘 > 能赢小盘 > 占中 > 其他
    let why: string = TG('限制对手');
    const c2: number[] = this.cells.slice();
    c2[best] = this.turn;
    const mb2: number = Math.floor(best / 9);
    const m2: number[] = this.mac.slice();
    if (localResult(c2, mb2 * 9) === this.turn) { m2[mb2] = this.turn; }
    if (macroWin(m2) === this.turn) {
      why = TG('赢下整盘');
    } else if (m2[mb2] === this.turn) {
      why = TG('赢下小盘');
    } else if (mb2 === 4) {
      why = TG('占住中盘');
    }
    this.msg = TG('建议：') + String(Math.floor(best / 9) + 1) + ',' + String(best % 9 + 1) + '（' + why + '）';
    this.draw();
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 0 ? TG('和棋') : (winner === 1 ? TG('X 赢了') : TG('O 赢了'));
    this.tick++;
    this.draw();
    const res: GameResult = {
      gameId: 'ultimate_tic_tac_toe', solved: winner === 1,
      score: winner === 1 ? 560 : (winner === 0 ? 240 : 140),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'ultimate_tic_tac_toe');
    this.reset();
    this.applyRemote('m40');
    const ok: boolean = this.cells[40] === 2 && this.turn === 1;
    LanMatch.end();
    console.info('UTTTLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    this.reset();
    // 1) 大盘三连判定
    const w: number = macroWin([1, 1, 1, 0, 0, 0, 0, 0, 0]);
    // 2) 强制目标：target=4 时，4 号盘的格子合法，0 号盘不合法
    this.target = 4;
    const inTarget: boolean = this.legal(36);
    const offTarget: boolean = this.legal(0);
    // 3) 小盘三连判定
    const c: number[] = this.cells.slice();
    c[0] = 1; c[1] = 1; c[2] = 1;
    const local: number = localResult(c, 0);
    this.testing = false;
    const ok: boolean = w === 1 && inTarget && !offTarget && local === 1;
    console.info('UTTTTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(this.turn === 1 ? 'X' : 'O')
          .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.turn === 1 ? Palette.primary : Palette.amber)
        Text(this.msg)
          .fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
          .maxLines(2).layoutWeight(1)
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button(TG('提示'))
          .fontSize(FontSize.sm).layoutWeight(1)
            .backgroundColor(Skin.surfaceBg(this.theme.surface))
          .fontColor(Skin.inkColor(this.theme.ink))
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(this.hotSeat ? TG('双人') : TG('1 人 + AI'))
          .fontSize(FontSize.sm).layoutWeight(1)
            .backgroundColor(Skin.surfaceBg(this.theme.surface))
          .fontColor(Skin.inkColor(this.theme.ink))
          .onClick(() => {
            Haptics.tap();
            this.hotSeat = !this.hotSeat;
            this.reset();
            this.msg = this.hotSeat ? TG('双人：轮流落子') : TG('X 先手：点任意一格开始');
          })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Canvas(this.canvasCtx)
        .width(this.boardSize())
        .height(this.boardSize())
        .onReady(() => { this.onReady(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Down) { return; }
          if (!this.canAct()) { return; }
          const x: number = e.touches[0].x;
          const y: number = e.touches[0].y;
          // 反算行列
          let col: number = -1;
          let row: number = -1;
          for (let c = 0; c < 9; c++) {
            if (x >= this.xs(c) - this.gap / 2 && x < this.xs(c) + this.cs + this.gap / 2) { col = c; }
          }
          for (let r = 0; r < 9; r++) {
            if (y >= this.ys(r) - this.gap / 2 && y < this.ys(r) + this.cs + this.gap / 2) { row = r; }
          }
          if (row < 0 || col < 0) { return; }
          const i: number = row * 9 + col;
          if (!this.legal(i)) { Haptics.fail(); return; }
          Haptics.tap();
          this.play(i);
        })

      Text(TG('落子决定对手下一盘；先赢下三个小盘连成一线'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
