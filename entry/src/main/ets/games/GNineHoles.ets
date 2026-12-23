/**
 * 九孔棋 / Nine Holes —— 3×3、各 3 子、先摆后走（2026-12-09，第 382 款）
 *
 * 规则：
 *  · 3×3 棋盘，双方各 3 枚棋子；
 *  · 先在空格摆子（各摆 3 枚）；摆满后进入走子阶段；
 *  · 走子只能走到**相邻的空格**（上下左右，不走斜）；
 *  · 先在任意一行/列/斜线连成 3 子者获胜；无子可走且未成线判和。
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

const N: number = 3;
const CELLS: number = 9;
const LINES: number[][] = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8],
  [0, 3, 6], [1, 4, 7], [2, 5, 8],
  [0, 4, 8], [2, 4, 6]
];

@Component
export struct GNineHoles {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private placed: number[] = [0, 0];   // 双方已摆子数
  @State private turn: number = 1;
  @State private sel: number = -1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hotSeat: boolean = false;
  @State private hintCell: number = -1;

  private cs: number = 96;
  private off: number = 10;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 48, Bp.height * 0.5, 380);
    this.cs = Math.max(64, Math.floor((cap - this.off * 2) / N));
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
    this.placed = [0, 0];
    this.turn = 1; this.sel = -1; this.over = false; this.hintCell = -1;
    this.msg = TG('摆子阶段：先摆 3 枚');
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
    ctx.lineWidth = 2;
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
      ctx.beginPath();
      ctx.arc(cx, cy, this.cs * 0.3, 0, Math.PI * 2);
      ctx.fillStyle = v === 1 ? Palette.amber : Palette.cyan;
      ctx.fill();
    }
    if (this.sel >= 0) {
      const r: number = Math.floor(this.sel / N);
      const c: number = this.sel % N;
      ctx.beginPath();
      ctx.arc(this.xs(c) + this.cs / 2, this.ys(r) + this.cs / 2, this.cs * 0.4, 0, Math.PI * 2);
      ctx.strokeStyle = Palette.primary;
      ctx.lineWidth = 3;
      ctx.stroke();
    }
    if (this.hintCell >= 0) {
      const r: number = Math.floor(this.hintCell / N);
      const c: number = this.hintCell % N;
      ctx.beginPath();
      ctx.arc(this.xs(c) + this.cs / 2, this.ys(r) + this.cs / 2, this.cs * 0.44, 0, Math.PI * 2);
      ctx.strokeStyle = Palette.emerald;
      ctx.lineWidth = 3;
      ctx.stroke();
    }
  }

  private winOf(c: number[], who: number): boolean {
    for (let i = 0; i < LINES.length; i++) {
      const L: number[] = LINES[i];
      if (c[L[0]] === who && c[L[1]] === who && c[L[2]] === who) { return true; }
    }
    return false;
  }

  private adjacent(a: number, b: number): boolean {
    const ar: number = Math.floor(a / N);
    const ac: number = a % N;
    const br: number = Math.floor(b / N);
    const bc: number = b % N;
    return Math.abs(ar - br) + Math.abs(ac - bc) === 1;
  }

  private placement(): boolean { return this.placed[0] < 3 || this.placed[1] < 3; }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 2) { return; }
    const save: number = this.turn;
    this.turn = this.myNum() === 1 ? 2 : 1;
    if (d.charAt(0) === 'p') {
      this.tap(Number.parseInt(d.substring(1), 10), false);
    } else if (d.charAt(0) === 'm') {
      const parts: string[] = d.substring(1).split(',');
      if (parts.length === 2) {
        this.sel = Number.parseInt(parts[0], 10);
        this.tap(Number.parseInt(parts[1], 10), false);
      }
    }
    this.turn = this.myNum();
    this.draw();
  }

  private tap(i: number, recordAction: boolean = true): void {
    if (this.over) { return; }
    if (recordAction && LanMatch.isActive()) {
      // 走子需要 from,to；这里在选中/落子两个分支分别记录
    }
    if (this.placement()) {
      if (this.cells[i] !== 0) { return; }
      if (this.placed[this.turn - 1] >= 3) { return; }
      const c: number[] = this.cells.slice();
      c[i] = this.turn;
      this.cells = c;
      if (recordAction && LanMatch.isActive()) { LanMatch.record('p' + String(i)); }
      const p: number[] = this.placed.slice();
      p[this.turn - 1] = p[this.turn - 1] + 1;
      this.placed = p;
      if (this.winOf(c, this.turn)) { this.finish(this.turn); return; }
      this.turn = this.turn === 1 ? 2 : 1;
      this.msg = this.placement() ? TG('摆子阶段：先摆 3 枚') : TG('走子：点自己的子，再点相邻空格');
      this.draw();
      if (LanMatch.isActive()) { this.turn = this.myNum(); this.draw(); return; }
      if (LanMatch.isActive()) { this.turn = this.myNum(); this.draw(); return; }
      if (!this.hotSeat && this.turn === 2) { this.scheduleAi(); }
      return;
    }
    // 走子阶段
    if (this.cells[i] === this.turn) {
      this.sel = i;
      this.draw();
      return;
    }
    if (this.sel >= 0 && this.cells[i] === 0 && this.adjacent(this.sel, i)) {
      const c: number[] = this.cells.slice();
      c[this.sel] = 0;
      c[i] = this.turn;
      const from: number = this.sel;
      this.cells = c;
      this.sel = -1;
      if (recordAction && LanMatch.isActive()) { LanMatch.record('m' + String(from) + ',' + String(i)); }
      if (this.winOf(c, this.turn)) { this.finish(this.turn); return; }
      this.turn = this.turn === 1 ? 2 : 1;
      this.msg = TG('走子：点自己的子，再点相邻空格');
      this.draw();
      if (!this.hotSeat && this.turn === 2) { this.scheduleAi(); }
    }
  }

  private scheduleAi(): void {
    this.cancelAi();
    const lv: number = GameDiff.of('nine_holes');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(lv); }, 360);
  }

  /** 一步的「为什么」：连成三子 / 挡住你的三 / 占中心 / 改善位置 */
  private whyNineHoles(code: number): string {
    if (code === 1) { return TG('连成三子'); }
    if (code === 2) { return TG('挡住你的三'); }
    if (code === 3) { return TG('占中心'); }
    return TG('改善位置');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyNineHoles(1) === TG('连成三子');
    const b: boolean = this.whyNineHoles(2) === TG('挡住你的三');
    const c: boolean = this.whyNineHoles(3) === TG('占中心');
    const d: boolean = this.whyNineHoles(4) === TG('改善位置');
    console.info('NINEWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL'));
  }

  private aiMove(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    // 摆子阶段：中心 > 角 > 边
    if (this.placement()) {
      const order: number[] = [4, 0, 2, 6, 8, 1, 3, 5, 7];
      for (let k = 0; k < order.length; k++) {
        const i: number = order[k];
        if (this.cells[i] === 0 && this.placed[1] < 3) {
          this.tap(i);
          if (!this.over) { this.msg = TG('AI：') + (i === 4 ? TG('占中心') : TG('这是当前评估给出的选择')); }
          return;
        }
      }
      return;
    }
    // 走子：先找能赢的，再堵对手，最后随机合法
    const mf: number[] = [];
    const mt: number[] = [];
    for (let from = 0; from < CELLS; from++) {
      if (this.cells[from] !== 2) { continue; }
      for (let to = 0; to < CELLS; to++) {
        if (this.cells[to] !== 0 || !this.adjacent(from, to)) { continue; }
        mf.push(from); mt.push(to);
      }
    }
    if (mf.length === 0) { this.finish(0); return; }
    for (let k = 0; k < mf.length; k++) {
      const c: number[] = this.cells.slice();
      c[mf[k]] = 0; c[mt[k]] = 2;
      if (this.winOf(c, 2)) {
        this.cells = c; this.sel = -1; this.finish(2); return;
      }
    }
    if (level > 0) {
      for (let k = 0; k < mf.length; k++) {
        const c: number[] = this.cells.slice();
        c[mf[k]] = 0; c[mt[k]] = 2;
        // 对手下一步能赢？尽量不走这步
        let dangerous: boolean = false;
        for (let f = 0; f < CELLS; f++) {
          if (c[f] !== 1) { continue; }
          for (let t = 0; t < CELLS; t++) {
            if (c[t] !== 0 || !this.adjacent(f, t)) { continue; }
            const cc: number[] = c.slice();
            cc[f] = 0; cc[t] = 1;
            if (this.winOf(cc, 1)) { dangerous = true; }
          }
        }
        if (!dangerous) {
          this.cells = c;
          this.sel = -1;
          this.turn = 1;
          this.msg = TG('AI：') + TG('这是当前评估给出的选择');
          this.draw();
          return;
        }
      }
    }
    const pick: number = Math.floor(Math.random() * mf.length);
    const c: number[] = this.cells.slice();
    c[mf[pick]] = 0; c[mt[pick]] = 2;
    this.cells = c;
    this.sel = -1;
    if (this.winOf(c, 2)) { this.finish(2); return; }
    this.turn = 1;
    this.msg = TG('AI：') + TG('这是当前评估给出的选择');
    this.draw();
  }

  private hint(): void {
    if (this.over) { return; }
    if (!this.hotSeat && this.turn !== 1) { return; }
    let best: number = -1;
    if (this.placement()) {
      this.hintCell = 4;
      this.msg = TG('建议：先占中心');
      this.draw();
      return;
    }
    // 走子：能赢 > 堵 > 任意
    for (let from = 0; from < CELLS; from++) {
      if (this.cells[from] !== this.turn) { continue; }
      for (let to = 0; to < CELLS; to++) {
        if (this.cells[to] !== 0 || !this.adjacent(from, to)) { continue; }
        const c: number[] = this.cells.slice();
        c[from] = 0; c[to] = this.turn;
        if (this.winOf(c, this.turn)) { best = to; }
      }
    }
    if (best < 0) {
      for (let from = 0; from < CELLS; from++) {
        if (this.cells[from] !== this.turn) { continue; }
        for (let to = 0; to < CELLS; to++) {
          if (this.cells[to] !== 0 || !this.adjacent(from, to)) { continue; }
          best = to;
        }
      }
    }
    if (best < 0) { return; }
    this.hintCell = best;
    this.msg = TG('建议：') + String(Math.floor(best / N) + 1) + ',' + String(best % N + 1);
    this.draw();
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 0 ? TG('和棋') : (winner === 1 ? TG('暖色成三，获胜') : TG('冷色成三，获胜'));
    this.draw();
    const res: GameResult = {
      gameId: 'nine_holes', solved: winner === 1,
      score: winner === 1 ? 440 : (winner === 0 ? 200 : 120),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'nine_holes');
    this.reset();
    this.applyRemote('p4');
    const ok: boolean = this.cells[4] === 2 && this.turn === 1;
    LanMatch.end();
    console.info('NHLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    this.reset();
    // 1) 横向三连
    let c: number[] = [1, 1, 1, 0, 0, 0, 0, 0, 0];
    const a: boolean = this.winOf(c, 1) === true;
    // 2) 斜线三连
    c = [2, 0, 0, 0, 2, 0, 0, 0, 2];
    const b: boolean = this.winOf(c, 2) === true;
    // 3) 不相邻不能走
    const d: boolean = this.adjacent(0, 4) === false && this.adjacent(0, 1) === true;
    this.testing = false;
    console.info('NHTEST self=' + ((a && b && d) ? 'PASS' : 'FAIL'));
    this.reset();
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(this.turn === 1 ? TG('暖色') : TG('冷色'))
          .fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor(this.turn === 1 ? Palette.amber : Palette.cyan)
        Text(this.msg)
          .fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
          .maxLines(2).layoutWeight(1)
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button(TG('提示'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(this.hotSeat ? TG('双人') : TG('1 人 + AI'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => {
            Haptics.tap();
            this.hotSeat = !this.hotSeat;
            this.reset();
            this.msg = this.hotSeat ? TG('双人：轮流摆子走子') : TG('摆子阶段：先摆 3 枚');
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
          this.tap(r * N + c);
        })

      Text(TG('各 3 子，先摆后走；连成三子获胜'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
