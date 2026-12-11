/**
 * 圣托里尼 / Santorini —— 5×5、造塔登顶（2026-12-09，第 386 款，基础版无神祇）
 *
 * 规则（Roxley / Gordon Hamilton 的抽象棋）：
 *  · 5×5 棋盘，双方各 2 个工人；
 *  · 开局轮流放置工人（暖色、冷色、暖色、冷色）；
 *  · 每回合：选一个自己的工人走一步（八方向，只能上 1 层，不能进圆顶），
 *    再在相邻八格中选一格造一层（该格不能有人/圆顶）；
 *  · 任一工人走到第 3 层即获胜；自己回合无合法走法/建造则输。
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

const N: number = 5;
const CELLS: number = 25;
const PLACE: number = 1;
const MOVE: number = 2;
const BUILD: number = 3;

@Component
export struct GSantorini {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private levels: number[] = [];
  @State private workers: number[] = [];      // 下标 0..1 暖色，2..3 冷色
  @State private turn: number = 1;
  @State private phase: number = PLACE;
  @State private sel: number = -1;            // 选中的工人（0..3）
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hotSeat: boolean = false;
  @State private hintCell: number = -1;
  @State private placed: number = 0;

  private lastFrom: number = -1;
  private lastTo: number = -1;
  private remoteApplying: boolean = false;

  private cs: number = 62;
  private off: number = 8;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 44, Bp.height * 0.5, 420);
    this.cs = Math.max(44, Math.floor((cap - this.off * 2) / N));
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
    const lv: number[] = [];
    for (let i = 0; i < CELLS; i++) { lv.push(0); }
    this.levels = lv;
    this.workers = [-1, -1, -1, -1];
    this.turn = 1; this.phase = PLACE; this.sel = -1; this.over = false; this.hintCell = -1;
    this.placed = 0;
    this.msg = TG('先放工人：点空格放置');
    this.draw();
  }


  private xs(c: number): number { return this.off + c * this.cs; }
  private ys(r: number): number { return this.off + r * this.cs; }
  private boardSize(): number { return this.off * 2 + N * this.cs; }

  private nbrs(i: number): number[] {
    const r: number = Math.floor(i / N);
    const c: number = i % N;
    const out: number[] = [];
    for (let dr = -1; dr <= 1; dr++) {
      for (let dc = -1; dc <= 1; dc++) {
        if (dr === 0 && dc === 0) { continue; }
        const rr: number = r + dr;
        const cc: number = c + dc;
        if (rr >= 0 && rr < N && cc >= 0 && cc < N) { out.push(rr * N + cc); }
      }
    }
    return out;
  }

  private occupied(i: number): boolean { return this.workers.indexOf(i) >= 0; }

  private myWorkerIndices(turn: number): number[] {
    return turn === 1 ? [0, 1] : [2, 3];
  }

  private canMoveTo(from: number, to: number): boolean {
    if (this.occupied(to) || this.levels[to] >= 4) { return false; }
    return this.levels[to] <= this.levels[from] + 1;
  }

  private canBuildAt(i: number): boolean {
    return !this.occupied(i) && this.levels[i] < 4;
  }

  private hasAnyMove(turn: number): boolean {
    const ws: number[] = this.myWorkerIndices(turn);
    for (let k = 0; k < ws.length; k++) {
      const from: number = this.workers[ws[k]];
      if (from < 0) { continue; }
      const ns: number[] = this.nbrs(from);
      for (let q = 0; q < ns.length; q++) {
        if (!this.canMoveTo(from, ns[q])) { continue; }
        // 移动后至少还要有一个可建造格
        const ns2: number[] = this.nbrs(ns[q]);
        for (let p = 0; p < ns2.length; p++) {
          if (!this.occupied(ns2[p]) && this.levels[ns2[p]] < 4) { return true; }
        }
      }
    }
    return false;
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const W: number = this.boardSize();
    ctx.clearRect(0, 0, W, W);
    ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
    ctx.fillRect(0, 0, W, W);
    for (let i = 0; i < CELLS; i++) {
      const r: number = Math.floor(i / N);
      const c: number = i % N;
      const x: number = this.xs(c);
      const y: number = this.ys(r);
      const lv: number = this.levels[i];
      // 层数用明度表示；颜色取自当前皮肤，保证换肤后棋盘一起变
      const sk = Skin.def();
      const shades: string[] = [
        Skin.surfaceBg(this.theme.surface), sk.surface, sk.line, sk.inkSoft, sk.ink
      ];
      ctx.fillStyle = shades[Math.min(lv, 4)];
      ctx.fillRect(x + 2, y + 2, this.cs - 4, this.cs - 4);
      ctx.strokeStyle = Skin.def().line;
      ctx.lineWidth = 1;
      ctx.strokeRect(x + 2, y + 2, this.cs - 4, this.cs - 4);
      if (lv > 0) {
        ctx.fillStyle = '#FFFFFF';
        ctx.font = 'bold ' + Math.floor(this.cs * 0.24) + 'px sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(lv === 4 ? '●' : String(lv), x + this.cs - 12, y + 12);
      }
      if (this.hintCell >= 0 && this.hintCell === i) {
        ctx.strokeStyle = Palette.emerald;
        ctx.lineWidth = 3;
        ctx.strokeRect(x + 4, y + 4, this.cs - 8, this.cs - 8);
      }
    }
    for (let w = 0; w < 4; w++) {
      const p: number = this.workers[w];
      if (p < 0) { continue; }
      const r: number = Math.floor(p / N);
      const c: number = p % N;
      const cx: number = this.xs(c) + this.cs / 2;
      const cy: number = this.ys(r) + this.cs / 2;
      ctx.beginPath();
      ctx.arc(cx, cy, this.cs * 0.22, 0, Math.PI * 2);
      ctx.fillStyle = w < 2 ? Palette.amber : Palette.cyan;
      ctx.fill();
      if (w === this.sel) {
        ctx.strokeStyle = '#FFFFFF';
        ctx.lineWidth = 3;
        ctx.stroke();
      }
    }
  }

  private endTurn(): void {
    if (!this.hasAnyMove(this.turn === 1 ? 2 : 1)) {
      this.finish(this.turn === 1 ? 2 : 1);
      return;
    }
    this.turn = this.turn === 1 ? 2 : 1;
    this.phase = MOVE;
    this.sel = -1;
    this.msg = this.turn === 1 ? TG('暖色：选工人走一步') : TG('冷色：选工人走一步');
    if (LanMatch.isActive()) { this.turn = this.myNum(); }
    this.draw();
    if (!this.hotSeat && this.turn === 2 && !LanMatch.isActive()) { this.scheduleAi(); }
  }

  private tap(i: number): void {
    if (this.over) { return; }
    if (this.phase === PLACE) {
      if (this.occupied(i)) { return; }
      // 暖色占 0/1，冷色占 2/3
      const wIdx: number = this.turn === 1 ? (this.workers[0] < 0 ? 0 : 1) : (this.workers[2] < 0 ? 2 : 3);
      if (this.workers[wIdx] >= 0) { return; }
      const ws: number[] = this.workers.slice();
      ws[wIdx] = i;
      this.workers = ws;
      this.placed = this.placed + 1;
      this.hintCell = -1;
      if (!this.remoteApplying && LanMatch.isActive()) { LanMatch.record('p' + String(i)); }
      if (this.placed >= 4) {
        this.turn = 1; this.phase = MOVE;
        this.msg = TG('暖色：选工人走一步');
      } else {
        this.turn = this.turn === 1 ? 2 : 1;
        this.msg = this.turn === 1 ? TG('先放工人：点空格放置') : TG('冷色：放最后一个工人');
      }
      this.draw();
      if (LanMatch.isActive()) { this.turn = this.myNum(); this.draw(); return; }
      if (!this.hotSeat && this.turn === 2) { this.scheduleAi(); }
      return;
    }
    if (this.phase === MOVE) {
      const mine: number[] = this.myWorkerIndices(this.turn);
      if (mine.indexOf(this.workerIdxAt(i)) >= 0) {
        this.sel = this.workerIdxAt(i);
        this.msg = TG('再点相邻格移动（最多上 1 层）');
        this.draw();
        return;
      }
      if (this.sel < 0) { return; }
      const from: number = this.workers[this.sel];
      if (!this.nbrs(from).includes(i) || !this.canMoveTo(from, i)) { return; }
      const ws: number[] = this.workers.slice();
      ws[this.sel] = i;
      this.workers = ws;
      this.lastFrom = from;
      this.lastTo = i;
      if (this.levels[i] === 3) {
        if (!this.remoteApplying && LanMatch.isActive()) { LanMatch.record('m' + String(from) + ',' + String(i) + ',-1'); }
        this.finish(this.turn);
        return;
      }
      this.phase = BUILD;
      this.hintCell = -1;
      this.msg = TG('再点相邻格造一层');
      this.draw();
      return;
    }
    if (this.phase === BUILD) {
      const from: number = this.workers[this.sel];
      if (!this.nbrs(from).includes(i) || !this.canBuildAt(i)) { return; }
      const lv: number[] = this.levels.slice();
      lv[i] = lv[i] + 1;
      this.levels = lv;
      if (!this.remoteApplying && LanMatch.isActive()) {
        LanMatch.record('m' + String(this.lastFrom) + ',' + String(this.lastTo) + ',' + String(i));
      }
      this.endTurn();
    }
  }

  private workerIdxAt(i: number): number { return this.workers.indexOf(i); }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 2) { return; }
    const saveTurn: number = this.turn;
    this.remoteApplying = true;
    this.turn = this.myNum() === 1 ? 2 : 1;
    if (d.charAt(0) === 'p') {
      const i: number = Number.parseInt(d.substring(1), 10);
      if (i >= 0 && i < CELLS) { this.tap(i); }
    } else if (d.charAt(0) === 'm') {
      const parts: string[] = d.substring(1).split(',');
      if (parts.length === 3) {
        const from: number = Number.parseInt(parts[0], 10);
        const to: number = Number.parseInt(parts[1], 10);
        const b: number = Number.parseInt(parts[2], 10);
        const wIdx: number = this.workerIdxAt(from);
        if (wIdx >= 0) {
          this.sel = wIdx;
          this.tap(to);
          if (!this.over && b >= 0) { this.tap(b); }
        }
      }
    }
    this.remoteApplying = false;
    this.turn = this.myNum();
    this.sel = -1;
    this.draw();
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'santorini');
    this.reset();
    this.applyRemote('p12');
    let placedOk: boolean = false;
    for (let k = 0; k < 4; k++) { if (this.workers[k] === 12) { placedOk = true; } }
    const ok: boolean = placedOk && this.turn === 1;
    LanMatch.end();
    console.info('SANTLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private scheduleAi(): void {
    this.cancelAi();
    const lv: number = GameDiff.of('santorini');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(lv); }, 380);
  }

  /** 一步的「为什么」（纯函数，可复算） */
  private whySantorini(code: number): string {
    if (code === 1) { return TG('登顶获胜'); }
    if (code === 2) { return TG('爬上更高层'); }
    if (code === 4) { return TG('封住登顶位'); }
    return TG('造塔');
  }

  private runWhyTest(): void {
    const a: boolean = this.whySantorini(1) === TG('登顶获胜');
    const b: boolean = this.whySantorini(2) === TG('爬上更高层');
    const c: boolean = this.whySantorini(3) === TG('造塔');
    const d: boolean = this.whySantorini(4) === TG('封住登顶位');
    console.info('SANTORINIWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL'));
  }

  /** AI 一步（放置 / 走 / 造）；内部串起完整回合 */
  private aiStep(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    if (this.phase === PLACE) {
      const free: number[] = [];
      for (let i = 0; i < CELLS; i++) { if (!this.occupied(i)) { free.push(i); } }
      if (free.length === 0) { return; }
      // 靠近中心优先
      let best: number = free[0];
      let bestD: number = 99;
      for (let k = 0; k < free.length; k++) {
        const r: number = Math.floor(free[k] / N);
        const c: number = free[k] % N;
        const d: number = Math.abs(r - 2) + Math.abs(c - 2);
        if (d < bestD) { bestD = d; best = free[k]; }
      }
      this.tap(best);
      if (this.phase === PLACE && !this.hotSeat && this.turn === 2) { this.scheduleAi(); }
      return;
    }
    // 走：优先直接上 3 层
    let reason: number = 3;
    const mine: number[] = [2, 3];
    let moveFrom: number = -1;
    let moveTo: number = -1;
    let bestScore: number = -1e9;
    for (let w = 0; w < mine.length; w++) {
      const from: number = this.workers[mine[w]];
      if (from < 0) { continue; }
      const ns: number[] = this.nbrs(from);
      for (let q = 0; q < ns.length; q++) {
        const to: number = ns[q];
        if (!this.canMoveTo(from, to)) { continue; }
        let sc: number = this.levels[to] * 10;
        if (this.levels[to] === 3) { sc = 1000; }
        if (level === 0) { sc += Math.random() * 5; }
        if (sc > bestScore) { bestScore = sc; moveFrom = from; moveTo = to; }
      }
    }
    if (moveTo < 0) { return; }
    const fromLv: number = this.levels[moveFrom];
    const toLv: number = this.levels[moveTo];
    if (toLv === 3) { reason = 1; } else if (toLv > fromLv) { reason = 2; }
    this.sel = mine[0] === this.workers.indexOf(moveFrom) ? mine[0] : mine[1];
    this.tap(moveTo);
    if (this.over) { return; }
    // 造：优先堵对手登顶位 / 造高自己
    const from2: number = this.workers[this.sel];
    const cand: number[] = this.nbrs(from2);
    let bestB: number = -1;
    let bestBScore: number = -1e9;
    for (let k = 0; k < cand.length; k++) {
      const b: number = cand[k];
      if (!this.canBuildAt(b)) { continue; }
      let sc: number = this.levels[b];
      // 若对手工人能走到这里登顶，堵的价值高
      for (let w = 0; w < 2; w++) {
        const op: number = this.workers[w];
        if (op < 0) { continue; }
        if (this.nbrs(op).includes(b) && this.levels[b] === 2) { sc += 30; if (this.levels[b] === 2) { reason = 4; } }
      }
      sc += Math.random() * (level === 0 ? 6 : 2);
      if (sc > bestBScore) { bestBScore = sc; bestB = b; }
    }
    if (bestB >= 0) { this.tap(bestB); }
    if (!this.over) {
      this.msg = TG('AI：') + this.whySantorini(reason);
    }
  }

  private hint(): void {
    if (this.over) { return; }
    if (this.phase === PLACE) { this.msg = TG('建议：工人靠中心'); this.draw(); return; }
    if (this.phase === MOVE) {
      const mine: number[] = this.myWorkerIndices(this.turn);
      for (let w = 0; w < mine.length; w++) {
        const from: number = this.workers[mine[w]];
        if (from < 0) { continue; }
        const ns: number[] = this.nbrs(from);
        for (let q = 0; q < ns.length; q++) {
          if (this.levels[ns[q]] === 3 && this.canMoveTo(from, ns[q])) {
            this.hintCell = ns[q];
            this.msg = TG('建议：走上 3 层直接获胜');
            this.draw();
            return;
          }
        }
      }
      // 其次：能上 2 层
      for (let w = 0; w < mine.length; w++) {
        const from: number = this.workers[mine[w]];
        if (from < 0) { continue; }
        const ns: number[] = this.nbrs(from);
        for (let q = 0; q < ns.length; q++) {
          if (this.levels[ns[q]] === 2 && this.canMoveTo(from, ns[q])) {
            this.hintCell = ns[q];
            this.msg = TG('建议：先上 2 层');
            this.draw();
            return;
          }
        }
      }
      return;
    }
    this.msg = TG('建议：在对手旁边造高');
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 1 ? TG('暖色登顶，获胜') : TG('冷色登顶，获胜');
    this.draw();
    const res: GameResult = {
      gameId: 'santorini', solved: winner === 1,
      score: winner === 1 ? 660 : 150,
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runSelfTest(): void {
    this.testing = true;
    // 1) 3 层 + 走到 3 层 ⇒ 判胜（模拟 finish 条件）
    const lv: number[] = [];
    for (let i = 0; i < CELLS; i++) { lv.push(0); }
    lv[12] = 3;
    this.levels = lv;
    this.workers = [7, -1, -1, 11];
    const okWin: boolean = this.levels[12] === 3 && this.canMoveTo(11, 12) === false; // 3 层不能从 0 上
    lv[11] = 2;
    this.levels = lv;
    const okWin2: boolean = this.canMoveTo(11, 12) === true;   // 2 层可上 3
    // 2) 圆顶不可进入
    lv[13] = 4;
    this.levels = lv;
    const okDome: boolean = this.canMoveTo(12, 13) === false;
    // 3) 有人的格子不能建造
    const okOcc: boolean = this.canBuildAt(7) === false && this.canBuildAt(0) === true;
    this.testing = false;
    console.info('SANTEST self=' + ((okWin && okWin2 && okDome && okOcc) ? 'PASS' : 'FAIL'));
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
            this.cancelAi();
            this.reset();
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

      Text(TG('走一步再造一层；先登上 3 层者胜'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
