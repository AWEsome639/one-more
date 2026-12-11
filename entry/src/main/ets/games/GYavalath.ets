/**
 * Yavalath / 雅瓦拉特 —— 六角棋盘，四连赢、三连输（2026-12-09，第 385 款）
 *
 * 规则（Nestorgames 2007, Stephen Tavener）：
 *  · 六角棋盘（半径 4，共 61 格）；双方轮流在空格落子；
 *  · 先连成 **4 子一线**（六方向）者胜；
 *  · 但若你的落子先形成 **3 子一线**（且不是 4 连），你立刻输 —— 所以不能只顾进攻；
 *  · 棋盘下满仍无人成 4，判和（极罕见）。
 * 来源：https://en.wikipedia.org/wiki/Yavalath / BoardGameGeek "Yavalath"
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

const RADIUS: number = 4;

@Component
export struct GYavalath {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private turn: number = 1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hotSeat: boolean = false;
  @State private hintCell: number = -1;

  private qs: number[] = [];
  private rs: number[] = [];
  private hexR: number = 26;
  private ox: number = 0;
  private oy: number = 0;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    for (let q = -RADIUS; q <= RADIUS; q++) {
      for (let r = -RADIUS; r <= RADIUS; r++) {
        if (Math.abs(q + r) <= RADIUS) { this.qs.push(q); this.rs.push(r); }
      }
    }
    const cap: number = Math.min(Bp.width - 24, Bp.height * 0.55);
    this.hexR = Math.max(16, Math.floor(cap / (RADIUS * 2 + 1) / 1.9));
    const W: number = this.boardW();
    const H: number = this.boardH();
    this.ox = Bp.width / 2;
    this.oy = H / 2 + 6;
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

  private count(): number { return this.qs.length; }

  private reset(): void {
    const c: number[] = [];
    for (let i = 0; i < this.count(); i++) { c.push(0); }
    this.cells = c;
    this.turn = 1; this.over = false; this.hintCell = -1;
    this.msg = TG('落子：四连赢，三连立刻输');
    this.draw();
  }

  private boardW(): number { return this.hexR * Math.sqrt(3) * (RADIUS * 2 + 1); }
  private boardH(): number { return this.hexR * 1.5 * (RADIUS * 2) + this.hexR * 2; }

  private px(i: number): number { return this.ox + this.hexR * Math.sqrt(3) * (this.qs[i] + this.rs[i] / 2); }
  private py(i: number): number { return this.oy + this.hexR * 1.5 * this.rs[i]; }

  private cellAt(q: number, r: number): number {
    for (let i = 0; i < this.count(); i++) { if (this.qs[i] === q && this.rs[i] === r) { return i; } }
    return -1;
  }

  private dirs(): number[][] { return [[1, 0], [0, 1], [1, -1], [-1, 0], [0, -1], [-1, 1]]; }

  /** 以 i 为起点、沿 (dq,dr) 的连续同色数（不含 i） */
  private runFrom(i: number, dq: number, dr: number, who: number): number {
    let n: number = 0;
    let q: number = this.qs[i];
    let r: number = this.rs[i];
    for (let k = 0; k < 5; k++) {
      q += dq; r += dr;
      const j: number = this.cellAt(q, r);
      if (j < 0 || this.cells[j] !== who) { break; }
      n++;
    }
    return n;
  }

  /** 落子后最长连续数 */
  private maxRun(i: number, who: number): number {
    let best: number = 1;
    const ds: number[][] = this.dirs();
    for (let k = 0; k < ds.length; k++) {
      const a: number = this.runFrom(i, ds[k][0], ds[k][1], who);
      const b: number = this.runFrom(i, -ds[k][0], -ds[k][1], who);
      if (1 + a + b > best) { best = 1 + a + b; }
    }
    return best;
  }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 2 || d.charAt(0) !== 'y') { return; }
    const idx: number = Number.parseInt(d.substring(1), 10);
    if (idx < 0 || idx >= this.count() || this.cells[idx] !== 0) { return; }
    const save: number = this.turn;
    this.turn = this.myNum() === 1 ? 2 : 1;
    this.place(idx, false);
    this.turn = this.myNum();
    this.draw();
  }

  private place(i: number, recordAction: boolean = true): void {
    if (this.over || i < 0 || i >= this.count() || this.cells[i] !== 0) { return; }
    if (recordAction && LanMatch.isActive()) { LanMatch.record('y' + String(i)); }
    const c: number[] = this.cells.slice();
    c[i] = this.turn;
    this.cells = c;
    this.hintCell = -1;
    this.draw();
    const run: number = this.maxRun(i, this.turn);
    if (run >= 4) { this.finish(this.turn, true); return; }
    if (run === 3) { this.finish(this.turn === 1 ? 2 : 1, false); return; }
    if (this.cells.indexOf(0) < 0) { this.finish(0, false); return; }
    this.turn = this.turn === 1 ? 2 : 1;
    this.msg = this.turn === 1 ? TG('暖色落子：四连赢，三连输') : TG('冷色落子：四连赢，三连输');
    this.draw();
    if (LanMatch.isActive()) { this.turn = this.myNum(); this.draw(); return; }
    if (!this.hotSeat && this.turn === 2) { this.scheduleAi(); }
  }

  private scheduleAi(): void {
    this.cancelAi();
    const lv: number = GameDiff.of('yavalath');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(lv); }, 380);
  }

  /** 模拟落子后的「四连/三连」判定 */
  private runsFor(i: number, who: number, c: number[]): number {
    const save: number[] = this.cells;
    this.cells = c;
    const n: number = this.maxRun(i, who);
    this.cells = save;
    return n;
  }

  /** 一步的「为什么」：成四获胜 / 堵住四连 / 避免三连（纯函数） */
  private whyYavalath(code: number): string {
    if (code === 1) { return TG('成四获胜'); }
    if (code === 2) { return TG('堵住四连'); }
    return TG('避免三连');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyYavalath(1) === TG('成四获胜');
    const b: boolean = this.whyYavalath(2) === TG('堵住四连');
    const c: boolean = this.whyYavalath(3) === TG('避免三连');
    console.info('YAVALATHWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    const free: number[] = [];
    for (let i = 0; i < this.count(); i++) { if (this.cells[i] === 0) { free.push(i); } }
    if (free.length === 0) { return; }
    // 1) 能成四直接赢
    for (let k = 0; k < free.length; k++) {
      const c: number[] = this.cells.slice();
      c[free[k]] = 2;
      if (this.runsFor(free[k], 2, c) >= 4) {
        this.place(free[k]);
        if (!this.over) { this.msg = TG('AI：') + this.whyYavalath(1); }
        return;
      }
    }
    // 2) 避开自己会成三的格子
    const safe: number[] = [];
    for (let k = 0; k < free.length; k++) {
      const c: number[] = this.cells.slice();
      c[free[k]] = 2;
      if (this.runsFor(free[k], 2, c) < 3) { safe.push(free[k]); }
    }
    const pool: number[] = safe.length > 0 ? safe : free;
    if (level === 0) {
      this.place(pool[Math.floor(Math.random() * pool.length)]);
      if (!this.over) { this.msg = TG('AI：') + this.whyYavalath(3); }
      return;
    }
    // 3) 评分：堵对手的 2 连 / 做自己的 2 连 / 居中
    let best: number = pool[0];
    let bestScore: number = -1e9;
    let bestBlock: boolean = false;
    for (let k = 0; k < pool.length; k++) {
      const i: number = pool[k];
      const c: number[] = this.cells.slice();
      c[i] = 2;
      // 对手在此落子会成 4？堵住价值高
      let block: number = 0;
      const c2: number[] = this.cells.slice();
      c2[i] = 1;
      if (this.runsFor(i, 1, c2) >= 3) { block = 6; }
      const mine: number = this.runsFor(i, 2, c);
      const center: number = 4 - (Math.abs(this.qs[i]) + Math.abs(this.rs[i]) + Math.abs(this.qs[i] + this.rs[i])) / 2;
      const sc: number = block + mine * 2 + center * 0.5 + Math.random() * (level === 1 ? 2 : 0);
      if (sc > bestScore) { bestScore = sc; best = i; bestBlock = block > 0; }
    }
    this.place(best);
    if (!this.over) { this.msg = TG('AI：') + this.whyYavalath(bestBlock ? 2 : 3); }
  }

  private hint(): void {
    if (this.over) { return; }
    if (!this.hotSeat && this.turn !== 1) { return; }
    const free: number[] = [];
    for (let i = 0; i < this.count(); i++) { if (this.cells[i] === 0) { free.push(i); } }
    if (free.length === 0) { return; }
    // 能成四 > 堵对手成四 > 安全且能做二连
    for (let k = 0; k < free.length; k++) {
      const c: number[] = this.cells.slice();
      c[free[k]] = this.turn;
      if (this.runsFor(free[k], this.turn, c) >= 4) {
        this.hintCell = free[k];
        this.msg = TG('建议：成四直接赢');
        this.draw();
        return;
      }
    }
    for (let k = 0; k < free.length; k++) {
      const c: number[] = this.cells.slice();
      c[free[k]] = this.turn === 1 ? 2 : 1;
      if (this.runsFor(free[k], this.turn === 1 ? 2 : 1, c) >= 4) {
        this.hintCell = free[k];
        this.msg = TG('建议：堵住对手的四连');
        this.draw();
        return;
      }
    }
    for (let k = 0; k < free.length; k++) {
      const c: number[] = this.cells.slice();
      c[free[k]] = this.turn;
      if (this.runsFor(free[k], this.turn, c) < 3) {
        this.hintCell = free[k];
        this.msg = TG('建议：安全落子，别做成三连');
        this.draw();
        return;
      }
    }
  }

  private finish(winner: number, byFour: boolean): void {
    this.over = true;
    if (winner === 0) {
      this.msg = TG('棋盘下满，和棋');
    } else if (byFour) {
      this.msg = winner === 1 ? TG('暖色四连，获胜') : TG('冷色四连，获胜');
    } else {
      this.msg = winner === 1 ? TG('冷色被迫三连，暖色获胜') : TG('暖色不慎三连，冷色获胜');
    }
    this.draw();
    const res: GameResult = {
      gameId: 'yavalath', solved: winner === 1,
      score: winner === 1 ? 640 : 150,
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'yavalath');
    this.reset();
    this.applyRemote('y0');
    const ok: boolean = this.cells[0] === 2 && this.turn === 1;
    let emoteOk: boolean = false;
    try {
      LanMatch.receive({ t: 'emote', d: '好棋' });
      LanMatch.sendEmote('好棋');
      emoteOk = LanMatch.emoteLog.indexOf('r:好棋') >= 0 && LanMatch.emoteLog.indexOf('s:好棋') >= 0;
    } catch (err) {
      emoteOk = false;
    }
    LanMatch.end();
    console.info('YAVLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    console.info('YAVEMOTETEST self=' + (emoteOk ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    const n: number = this.count();
    // 1) 横排 4 连 ⇒ maxRun >= 4
    const build = (cells: number[]): void => { this.cells = cells; };
    let c: number[] = [];
    for (let i = 0; i < n; i++) { c.push(0); }
    const a0: number = this.cellAt(-2, 0);
    const a1: number = this.cellAt(-1, 0);
    const a2: number = this.cellAt(0, 0);
    const a3: number = this.cellAt(1, 0);
    c[a0] = 1; c[a1] = 1; c[a2] = 1; c[a3] = 1;
    build(c);
    const four: boolean = this.maxRun(a3, 1) >= 4;
    // 2) 三连 ⇒ 恰好 3（不是 4）
    c = [];
    for (let i = 0; i < n; i++) { c.push(0); }
    c[a0] = 1; c[a1] = 1; c[a2] = 1;
    build(c);
    const three: boolean = this.maxRun(a2, 1) === 3;
    // 3) 空盘不误判
    c = [];
    for (let i = 0; i < n; i++) { c.push(0); }
    build(c);
    const none: boolean = this.maxRun(a2, 1) === 1;
    this.testing = false;
    console.info('YAVTEST self=' + ((four && three && none) ? 'PASS' : 'FAIL'));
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
          .borderWidth(1).borderColor(Skin.def().line).fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(this.hotSeat ? TG('双人') : TG('1 人 + AI'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line).fontColor(this.theme.ink)
          .onClick(() => {
            Haptics.tap();
            this.hotSeat = !this.hotSeat;
            this.reset();
            this.msg = this.hotSeat ? TG('双人：轮流落子') : TG('落子：四连赢，三连立刻输');
          })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Canvas(this.ctx)
        .width(this.boardW())
        .height(this.boardH())
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Down || this.over) { return; }
          if (!this.canAct()) { return; }
          const x: number = e.touches[0].x;
          const y: number = e.touches[0].y;
          let pick: number = -1;
          let best: number = 1e9;
          for (let i = 0; i < this.count(); i++) {
            const dx: number = x - this.px(i);
            const dy: number = y - this.py(i);
            const d: number = dx * dx + dy * dy;
            if (d < best) { best = d; pick = i; }
          }
          if (pick < 0 || best > this.hexR * this.hexR) { return; }
          Haptics.tap();
          this.place(pick);
        })

      Text(TG('四子一线获胜；落子先成三连则立刻输'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const W: number = this.boardW();
    const H: number = this.boardH();
    ctx.clearRect(0, 0, W, H);
    ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
    ctx.fillRect(0, 0, W, H);
    for (let i = 0; i < this.count(); i++) {
      const x: number = this.px(i);
      const y: number = this.py(i);
      const s: number = this.hexR;
      ctx.beginPath();
      for (let k = 0; k < 6; k++) {
        const ang: number = Math.PI / 180 * (60 * k - 30);
        const px: number = x + s * Math.cos(ang);
        const py: number = y + s * Math.sin(ang);
        if (k === 0) { ctx.moveTo(px, py); } else { ctx.lineTo(px, py); }
      }
      ctx.closePath();
      ctx.fillStyle = this.cells[i] === 1 ? Palette.amber : (this.cells[i] === 2 ? Palette.cyan : Skin.altBg(this.theme.surfaceAlt));
      ctx.fill();
      ctx.strokeStyle = Skin.def().line;
      ctx.lineWidth = 1;
      ctx.stroke();
    }
    if (this.hintCell >= 0) {
      const x: number = this.px(this.hintCell);
      const y: number = this.py(this.hintCell);
      ctx.beginPath();
      ctx.arc(x, y, this.hexR * 0.35, 0, Math.PI * 2);
      ctx.strokeStyle = Palette.emerald;
      ctx.lineWidth = 3;
      ctx.stroke();
    }
  }
}
