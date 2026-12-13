/**
 * 推转五子 / Pentago —— 6×6 落子 + 转象限（2026-12-06，第 370 款）
 *
 * 规则：
 *  · 6×6 棋盘分为四个 3×3 象限；
 *  · 每回合两步：① 在任意空格落一子；② 任选一个象限，顺时针或逆时针转 90°（必须转）；
 *  · 两步都完成后判五连（横/竖/斜，≥5）；
 *  · 只有行动方达成五连 → 行动方胜；若旋转后双方都成五 → 行动方胜；
 *  · 棋盘下满且无人五连 → 和局。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const N: number = 6;
const RED: number = 1;
const YEL: number = 2;

@Component
export struct GPentago {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private turn: number = RED;
  private remoteApplying: boolean = false;
  @State private phase: string = 'place';   // place / rotate / over
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private tick: number = 0;

  private cell: number = 52;
  private startedAt: number = 0;
  private aiTimer: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.cell = Bp.width > 500
      ? Math.min((Bp.width - 40) / N, (Bp.height - 380) / N, 92)
      : Math.min((Bp.width - 40) / N, (Bp.height - 300) / N, 62);
    this.startedAt = Date.now();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) {
      this.turn = RED;
      this.msg = this.myColor() === RED ? TG('红方落子') : TG('等红方落子');
    }
  }

  onRestart(): void { this.cancelAi(); this.startedAt = Date.now(); this.reset(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    const b: number[] = [];
    for (let i = 0; i < N * N; i++) { b.push(0); }
    this.cells = b;
    this.turn = RED;
    this.phase = 'place';
    this.over = false;
    this.msg = TG('落一子，再转一个象限');
    this.tick = this.tick + 1;
  }

  private at(r: number, c: number): number { return this.cells[r * N + c]; }

  private put(r: number, c: number, v: number): void {
    const i: number = r * N + c;
    const b: number[] = this.cells.slice();
    b[i] = v;
    this.cells = b;
  }

  /** 象限内旋转：q 0=左上 1=右上 2=左下 3=右下；dir 1=顺时针 -1=逆时针 */
  private twist(q: number, dir: number): void {
    const r0: number = (q >= 2 ? 3 : 0);
    const c0: number = (q % 2 === 1 ? 3 : 0);
    const b: number[] = this.cells.slice();
    const tmp: number[][] = [[0, 0, 0], [0, 0, 0], [0, 0, 0]];
    for (let r = 0; r < 3; r++) {
      for (let c = 0; c < 3; c++) { tmp[r][c] = b[(r0 + r) * N + c0 + c]; }
    }
    for (let r = 0; r < 3; r++) {
      for (let c = 0; c < 3; c++) {
        const v: number = dir > 0 ? tmp[2 - c][r] : tmp[c][2 - r];
        b[(r0 + r) * N + c0 + c] = v;
      }
    }
    this.cells = b;
    this.tick = this.tick + 1;
    this.draw();
  }

  private hasFive(p: number): boolean {
    const dirs: number[][] = [[0, 1], [1, 0], [1, 1], [1, -1]];
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        if (this.at(r, c) !== p) { continue; }
        for (let d = 0; d < dirs.length; d++) {
          let ok: boolean = true;
          for (let k = 1; k < 5; k++) {
            const rr: number = r + dirs[d][0] * k;
            const cc: number = c + dirs[d][1] * k;
            if (rr < 0 || rr >= N || cc < 0 || cc >= N || this.at(rr, cc) !== p) { ok = false; break; }
          }
          if (ok) { return true; }
        }
      }
    }
    return false;
  }

  private full(): boolean {
    for (let i = 0; i < this.cells.length; i++) { if (this.cells[i] === 0) { return false; } }
    return true;
  }

  private settle(): void {
    const me: number = this.turn;
    const opp: number = 3 - me;
    const mw: boolean = this.hasFive(me);
    const ow: boolean = this.hasFive(opp);
    if (mw) { this.finish(me, TG('五连！')); return; }
    if (ow) { this.finish(opp, TG('被对手连成五')); return; }
    if (this.full()) { this.finish(0, TG('满盘无五连，和局')); return; }
    this.turn = opp;
    this.phase = 'place';
    this.msg = this.turn === RED ? TG('红方落子') : TG('黄方落子');
    this.tick = this.tick + 1;
    this.draw();
    if (!this.over && !this.hotSeat() && this.turn === YEL && !LanMatch.isActive()) { this.scheduleAi(); }
  }

  private hotSeatVal: boolean = false;
  private hotSeat(): boolean { return this.hotSeatVal; }

  private finish(winner: number, why: string): void {
    this.over = true;
    this.phase = 'over';
    this.msg = why;
    this.tick = this.tick + 1;
    this.draw();
    const r: GameResult = {
      gameId: 'pentago', solved: LanMatch.isActive() ? (winner === this.myColor() || winner === 0) : (winner === RED || winner === 0),
      score: (LanMatch.isActive() ? ((winner === this.myColor()) ? 400 : (winner === 0 ? 150 : 0)) : (winner === RED ? 400 : (winner === 0 ? 150 : 0))) + this.count(this.myColor()) * 10,
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(r);
  }

  private testing: boolean = false;

  private count(p: number): number {
    let n: number = 0;
    for (let i = 0; i < this.cells.length; i++) { if (this.cells[i] === p) { n++; } }
    return n;
  }

  private myColor(): number {
    if (!LanMatch.isActive()) { return RED; }
    return LanMatch.mySide() === Side.HOST ? RED : YEL;
  }

  /** 收到对方动作：p<r>,<c> 或 r<q>,<dir> */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 2) { return; }
    const op: string = d.charAt(0);
    const seg: string[] = d.substring(1).split(',');
    this.remoteApplying = true;
    if (op === 'p' && this.phase === 'place' && seg.length >= 2) {
      const r: number = Number.parseInt(seg[0], 10);
      const c: number = Number.parseInt(seg[1], 10);
      if (!isNaN(r) && !isNaN(c) && r >= 0 && r < N && c >= 0 && c < N && this.at(r, c) === 0) {
        this.put(r, c, this.turn);
        this.phase = 'rotate';
        this.msg = TG('对手落子，正在转象限');
        this.tick = this.tick + 1;
        this.draw();
      }
    } else if (op === 'r' && this.phase === 'rotate' && seg.length >= 2) {
      const q: number = Number.parseInt(seg[0], 10);
      const dir: number = Number.parseInt(seg[1], 10);
      if (!isNaN(q) && !isNaN(dir) && q >= 0 && q < 4) {
        this.twist(q, dir);
        this.settle();
      }
    }
    this.remoteApplying = false;
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'pentago');
    this.reset();
    this.turn = YEL;
    this.phase = 'place';
    this.remoteApplying = true;
    this.applyRemote('p2,2');
    this.remoteApplying = false;
    const placed: boolean = this.cells[2 * N + 2] === YEL && this.phase === 'rotate';
    this.remoteApplying = true;
    this.applyRemote('r0,1');
    this.remoteApplying = false;
    const ok: boolean = placed && this.turn === RED && this.phase === 'place' && this.over === false;
    LanMatch.end();
    console.log('PTGLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private tapCell(r: number, c: number): void {
    if (LanMatch.isPaused()) { return; }
    if (this.over || this.phase !== 'place') { return; }
    if (!this.hotSeatVal && this.turn !== this.myColor()) { return; }
    if (this.at(r, c) !== 0) { return; }
    Haptics.tap();
    if (LanMatch.isActive() && !this.remoteApplying) { LanMatch.record('p' + String(r) + ',' + String(c)); }
    this.put(r, c, this.turn);
    this.phase = 'rotate';
    this.msg = TG('转一个象限（必须转）');
    this.tick = this.tick + 1;
    this.draw();
  }

  private tapRotate(q: number, dir: number): void {
    if (this.over || this.phase !== 'rotate') { return; }
    if (!this.hotSeatVal && this.turn !== this.myColor()) { return; }
    if (LanMatch.isActive() && !this.remoteApplying) { LanMatch.record('r' + String(q) + ',' + String(dir)); }
    if (this.hotSeatVal) {
      this.twist(q, dir);
      this.settle();
      return;
    }
    this.twist(q, dir);
    this.settle();
  }

  // ── AI ──
  private scheduleAi(): void {
    this.cancelAi();
    this.aiTimer = setTimeout(() => {
      this.aiTimer = -1;
      if (this.over || this.turn !== YEL) { return; }
      this.aiMove();
    }, 450);
  }

  /** 一步的「为什么」：连成五子 / 挡住五连 / 调整转盘（纯函数） */
  private whyPentago(code: number): string {
    if (code === 1) { return TG('连成五子'); }
    if (code === 2) { return TG('挡住五连'); }
    return TG('调整转盘');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyPentago(1) === TG('连成五子');
    const b: boolean = this.whyPentago(2) === TG('挡住五连');
    const c: boolean = this.whyPentago(3) === TG('调整转盘');
    console.info('PENTAGOWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    const diff: number = GameDiff.of('pentago');
    const cells: number[] = [];
    for (let i = 0; i < this.cells.length; i++) { if (this.cells[i] === 0) { cells.push(i); } }
    let bestCell: number = cells[Math.floor(Math.random() * cells.length)];
    let bestQ: number = 0;
    let bestD: number = 1;
    let bestSc: number = -1e9;
    let bestWin: boolean = false;
    let bestBlock: boolean = false;
    if (diff === 0) {
      bestQ = Math.floor(Math.random() * 4);
      bestD = Math.random() < 0.5 ? 1 : -1;
    } else {
      const snap: number[] = this.cells.slice();
      for (let i = 0; i < cells.length; i++) {
        for (let q = 0; q < 4; q++) {
          for (let d = -1; d <= 1; d += 2) {
            this.cells = snap.slice();
            this.cells[cells[i]] = YEL;
            this.twist(q, d);
            let sc: number = this.lineScore(YEL) - this.lineScore(RED);
            const mWin: boolean = this.hasFive(YEL);
            const mBlock: boolean = this.hasFive(RED) === false;
            if (mWin) { sc += 10000; }
            if (!mBlock) { sc -= 9000; }
            if (sc > bestSc) { bestSc = sc; bestCell = cells[i]; bestQ = q; bestD = d; bestWin = mWin; bestBlock = mBlock; }
          }
        }
      }
      this.cells = snap;
    }
    if (this.cells[bestCell] !== 0) {
      for (let i = 0; i < this.cells.length; i++) { if (this.cells[i] === 0) { bestCell = i; break; } }
    }
    this.put(Math.floor(bestCell / N), bestCell % N, YEL);
    this.twist(bestQ, bestD);
    this.settle();
    if (!this.over) { this.msg = TG('AI：') + this.whyPentago(bestWin ? 1 : (bestBlock ? 2 : 3)); }
  }

  private lineScore(p: number): number {
    let s: number = 0;
    const dirs: number[][] = [[0, 1], [1, 0], [1, 1], [1, -1]];
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        if (this.at(r, c) !== p) { continue; }
        for (let d = 0; d < dirs.length; d++) {
          let k: number = 1;
          while (k < 5) {
            const rr: number = r + dirs[d][0] * k;
            const cc: number = c + dirs[d][1] * k;
            if (rr < 0 || rr >= N || cc < 0 || cc >= N || this.at(rr, cc) !== p) { break; }
            k++;
          }
          if (k >= 5) { s += 200; } else if (k === 4) { s += 30; } else if (k === 3) { s += 8; }
        }
      }
    }
    return s;
  }

  // ── 自测 ──
  private runSelfTest(): void {
    let ok: boolean = true;
    this.testing = true;
    // 旋转：左上角顺时针 → 原 [0,0] 到 [0,2]
    this.reset();
    this.put(0, 0, RED); this.put(0, 1, YEL);
    this.twist(0, 1);
    if (this.at(0, 2) !== RED) { ok = false; }
    if (this.at(1, 2) !== YEL) { ok = false; }
    // 逆时针回正
    this.twist(0, -1);
    if (this.at(0, 0) !== RED || this.at(0, 1) !== YEL) { ok = false; }
    // 五连
    this.reset();
    for (let c = 0; c < 5; c++) { this.put(2, c, RED); }
    if (!this.hasFive(RED) || this.hasFive(YEL)) { ok = false; }
    // 四连不算
    this.reset();
    for (let c = 0; c < 4; c++) { this.put(2, c, RED); }
    if (this.hasFive(RED)) { ok = false; }
    // 满盘和局判定
    this.reset();
    for (let i = 0; i < 36; i++) { this.cells[i] = (i % 2 === 0 ? RED : YEL); }
    if (!this.full()) { ok = false; }
    this.testing = false;
    this.reset();
    console.log('PENTAGOTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const sk = Skin.def();
    const s: number = this.cell * N;
    ctx.clearRect(0, 0, s, s);
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        ctx.fillStyle = (r + c) % 2 === 0 ? sk.boardLight : sk.boardDark;
        ctx.fillRect(c * this.cell, r * this.cell, this.cell, this.cell);
        const v: number = this.at(r, c);
        if (v !== 0) {
          ctx.beginPath();
          ctx.arc(c * this.cell + this.cell / 2, r * this.cell + this.cell / 2, this.cell * 0.34, 0, Math.PI * 2);
          ctx.fillStyle = v === RED ? Palette.rose : Palette.amber;
          ctx.fill();
          ctx.strokeStyle = sk.line;
          ctx.lineWidth = 2;
          ctx.stroke();
        }
      }
    }
    // 象限分隔线
    ctx.strokeStyle = sk.boardLine;
    ctx.lineWidth = 5;
    ctx.beginPath();
    ctx.moveTo(3 * this.cell, 0); ctx.lineTo(3 * this.cell, s);
    ctx.moveTo(0, 3 * this.cell); ctx.lineTo(s, 3 * this.cell);
    ctx.stroke();
  }

  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  build() {
    Column({ space: Space.sm }) {
      Text(TG('推转五子')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkColor(this.theme.ink))
      Text(this.msg).fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
      Canvas(this.ctx)
        .width(this.cell * N).height(this.cell * N)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            const c: number = Math.floor(e.changedTouches[0].x / this.cell);
            const r: number = Math.floor(e.changedTouches[0].y / this.cell);
            if (r >= 0 && r < N && c >= 0 && c < N) { this.tapCell(r, c); }
          }
        })
      if (this.phase === 'rotate' || this.over) {
        Row({ space: 4 }) {
          ForEach([0, 1, 2, 3], (q: number) => {
            Text('↻' + String(q + 1))
              .fontSize(FontSize.xxs).fontColor(this.theme.ink)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.full)
              .onClick(() => { this.tapRotate(q, 1); })
          }, (q: number) => 'cw' + String(q))
        }
        Row({ space: 4 }) {
          ForEach([0, 1, 2, 3], (q: number) => {
            Text('↺' + String(q + 1))
              .fontSize(FontSize.xxs).fontColor(this.theme.ink)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 })
              .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.full)
              .onClick(() => { this.tapRotate(q, -1); })
          }, (q: number) => 'ccw' + String(q))
        }
      }
      Text(TG('落子后必须转一个象限；先连成五子者胜（旋转后判）'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
        .textAlign(TextAlign.Center)
      if (this.over) {
        Text(TG('再来一局')).fontSize(FontSize.xs).fontColor(Accent.inkOn(Palette.primary))
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(Palette.primary).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
    }
    .width('100%').height('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
