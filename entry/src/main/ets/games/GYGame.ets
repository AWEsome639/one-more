/**
 * Y —— 三角连线棋（2026-12-09，第 389 款）
 *
 * 规则（Craige Schensted & Charles Titus, 1953）：
 *  · 三角形棋盘，每边 9 格（共 45 点）；双方轮流在空点落子；
 *  · 先把**自己的三条边连成一体**（同色连通块同时接触左、右、下三条边）者获胜；
 *  · 不存在和棋（理论）；若棋盘下满仍无三边连通，判和。
 * 来源：https://en.wikipedia.org/wiki/Y_(game)
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Anim } from '../core/Anim';
import { LanMatch, Side } from '../core/LanMatch';
import { LanRace } from '../core/LanRace';

const R: number = 9;

function offset(r: number): number { return r * (r + 1) / 2; }
function total(): number { return R * (R + 1) / 2; }

@Component
export struct GYGame {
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

  private cs: number = 30;
  private off: number = 8;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private animTimer: number = -1;
  private animStart: number = 0;
  private animCell: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 32, Bp.height * 0.55);
    this.cs = Math.max(16, Math.floor(cap / R / 1.05));
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) { this.msg = TG('联机对局：等对手'); }
    this.startedAt = Date.now();
  }

  aboutToDisappear(): void { this.cancelAi(); this.stopPop(); }
  onRestart(): void { this.cancelAi(); this.stopPop(); this.testing = false; this.reset(); this.startedAt = Date.now(); }

  private stopPop(): void {
    if (this.animTimer >= 0) { clearInterval(this.animTimer); this.animTimer = -1; }
    this.animCell = -1;
  }

  private popAt(i: number): void {
    this.stopPop();
    this.animCell = i;
    this.animStart = Date.now();
    this.animTimer = setInterval(() => {
      if (Anim.progress(this.animStart, 160) >= 1) { this.stopPop(); }
      this.draw();
    }, 16);
  }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    const c: number[] = [];
    for (let i = 0; i < total(); i++) { c.push(0); }
    this.cells = c;
    this.turn = 1; this.over = false; this.hintCell = -1;
    this.msg = TG('暖色先落子：连起三条边即胜');
    this.draw();
  }

  private rowOf(i: number): number {
    let r: number = 0;
    while (offset(r + 1) <= i) { r++; }
    return r;
  }

  private colOf(i: number): number { return i - offset(this.rowOf(i)); }

  private nbrs(i: number): number[] {
    const r: number = this.rowOf(i);
    const c: number = this.colOf(i);
    const out: number[] = [];
    const cand: number[][] = [[r, c - 1], [r, c + 1], [r - 1, c - 1], [r - 1, c], [r + 1, c], [r + 1, c + 1]];
    for (let k = 0; k < cand.length; k++) {
      const rr: number = cand[k][0];
      const cc: number = cand[k][1];
      if (rr >= 0 && rr < R && cc >= 0 && cc <= rr) { out.push(offset(rr) + cc); }
    }
    return out;
  }

  private touches(i: number, side: number): boolean {
    const r: number = this.rowOf(i);
    const c: number = this.colOf(i);
    if (side === 0) { return c === 0; }        // 左
    if (side === 1) { return c === r; }        // 右
    return r === R - 1;                        // 底
  }

  /** 自己颜色从 i 出发的连通块是否同时接触三边 */
  private connectsThree(who: number): boolean {
    const seen: boolean[] = [];
    for (let i = 0; i < total(); i++) { seen.push(false); }
    for (let s = 0; s < total(); s++) {
      if (this.cells[s] !== who || seen[s]) { continue; }
      const q: number[] = [s];
      seen[s] = true;
      let l: boolean = false;
      let rr: boolean = false;
      let b: boolean = false;
      while (q.length > 0) {
        const cur: number = q.shift() as number;
        if (this.touches(cur, 0)) { l = true; }
        if (this.touches(cur, 1)) { rr = true; }
        if (this.touches(cur, 2)) { b = true; }
        const ns: number[] = this.nbrs(cur);
        for (let k = 0; k < ns.length; k++) {
          const n: number = ns[k];
          if (!seen[n] && this.cells[n] === who) { seen[n] = true; q.push(n); }
        }
      }
      if (l && rr && b) { return true; }
    }
    return false;
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const W: number = this.boardW();
    const H: number = this.boardH();
    ctx.clearRect(0, 0, W, H);
    ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
    ctx.fillRect(0, 0, W, H);
    for (let i = 0; i < total(); i++) {
      const r: number = this.rowOf(i);
      const c: number = this.colOf(i);
      const x: number = this.px(r, c);
      const y: number = this.py(r);
      const pop: number = i === this.animCell
        ? (0.55 + 0.45 * Anim.easeOutBack(Anim.progress(this.animStart, 160)))
        : 1;
      ctx.beginPath();
      ctx.arc(x, y, this.cs * 0.42 * pop, 0, Math.PI * 2);
      ctx.fillStyle = this.cells[i] === 1 ? Palette.amber : (this.cells[i] === 2 ? Palette.cyan : Skin.altBg(this.theme.surfaceAlt));
      ctx.fill();
      ctx.strokeStyle = Skin.def().line;
      ctx.lineWidth = 1;
      ctx.stroke();
      if (i === this.hintCell) {
        ctx.beginPath();
        ctx.arc(x, y, this.cs * 0.5, 0, Math.PI * 2);
        ctx.strokeStyle = Palette.emerald;
        ctx.lineWidth = 3;
        ctx.stroke();
      }
    }
  }

  private boardW(): number { return this.off * 2 + (R + 0.5) * this.cs; }
  private boardH(): number { return this.off * 2 + (R + 0.5) * this.cs * 0.9; }
  private px(r: number, c: number): number { return this.off + this.cs * 0.6 + (c + (R - 1 - r) * 0.5) * this.cs; }
  private py(r: number): number { return this.off + this.cs * 0.5 + r * this.cs * 0.86; }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 2 || d.charAt(0) !== 'y') { return; }
    const idx: number = Number.parseInt(d.substring(1), 10);
    if (idx < 0 || idx >= total() || this.cells[idx] !== 0) { return; }
    this.turn = 2;
    this.place(idx, false);
    this.turn = this.myNum();
    this.draw();
  }

  private place(i: number, recordAction: boolean = true): void {
    if (this.over || i < 0 || i >= total() || this.cells[i] !== 0) { return; }
    if (recordAction && LanMatch.isActive()) { LanMatch.record('y' + String(i)); }
    const c: number[] = this.cells.slice();
    c[i] = this.turn;
    this.cells = c;
    this.hintCell = -1;
    this.popAt(i);
    this.draw();
    Haptics.tap();
    if (this.connectsThree(this.turn)) { this.finish(this.turn); return; }
    if (this.cells.indexOf(0) < 0) { this.finish(0); return; }
    this.turn = this.turn === 1 ? 2 : 1;
    this.msg = this.turn === 1 ? TG('暖色：连起三条边即胜') : TG('冷色：连起三条边即胜');
    if (LanMatch.isActive()) { this.turn = this.myNum(); }
    this.draw();
    if (!this.hotSeat && this.turn === 2 && !LanMatch.isActive()) { this.scheduleAi(); }
  }

  /** 距离评估：把「敌方占格」当墙，「空点」当代价 1，「我方」当 0，求到三边的最小代价和 */
  private sideCost(who: number, c: number[]): number {
    const dist: number[] = [];
    const sideL: boolean[] = [];
    const sideR: boolean[] = [];
    const sideB: boolean[] = [];
    for (let i = 0; i < total(); i++) {
      dist.push(999);
      sideL.push(false); sideR.push(false); sideB.push(false);
    }
    // 多源 Dijkstra：从三边分别出发太繁；近似用「空格数到三边」的 BFS 代价
    const q: number[] = [];
    for (let i = 0; i < total(); i++) {
      if (c[i] === (who === 1 ? 2 : 1)) { continue; }
      dist[i] = c[i] === who ? 0 : 1;
      q.push(i);
    }
    while (q.length > 0) {
      let bi: number = 0;
      for (let k = 1; k < q.length; k++) { if (dist[q[k]] < dist[q[bi]]) { bi = k; } }
      const cur: number = q.splice(bi, 1)[0];
      const ns: number[] = this.nbrs(cur);
      for (let k = 0; k < ns.length; k++) {
        const n: number = ns[k];
        if (c[n] === (who === 1 ? 2 : 1)) { continue; }
        const w: number = c[n] === who ? 0 : 1;
        if (dist[cur] + w < dist[n]) { dist[n] = dist[cur] + w; q.push(n); }
      }
    }
    let dl: number = 999; let dr: number = 999; let db: number = 999;
    for (let i = 0; i < total(); i++) {
      if (this.touches(i, 0) && dist[i] < dl) { dl = dist[i]; }
      if (this.touches(i, 1) && dist[i] < dr) { dr = dist[i]; }
      if (this.touches(i, 2) && dist[i] < db) { db = dist[i]; }
    }
    return dl + dr + db;
  }

  private bestMove(who: number, level: number): number {
    const free: number[] = [];
    for (let i = 0; i < total(); i++) { if (this.cells[i] === 0) { free.push(i); } }
    if (free.length === 0) { return -1; }
    let best: number = free[0];
    let bestSc: number = 1e9;
    for (let k = 0; k < free.length; k++) {
      const i: number = free[k];
      const c: number[] = this.cells.slice();
      c[i] = who;
      const my: number = this.sideCost(who, c);
      const opp: number = this.sideCost(who === 1 ? 2 : 1, c);
      const sc: number = my * 2 - opp + Math.random() * (level === 0 ? 4 : 0.5);
      if (sc < bestSc) { bestSc = sc; best = i; }
    }
    return best;
  }

  private scheduleAi(): void {
    this.cancelAi();
    const lv: number = GameDiff.of('y_game');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(lv); }, 380);
  }

  /** 一步的「为什么」：挡路 / 连成一片 / 扩大地盘（纯函数） */
  private whyY(code: number): string {
    if (code === 1) { return TG('挡住你的路'); }
    if (code === 2) { return TG('连成一片'); }
    return TG('扩大地盘');
  }

  private whyCodeY(i: number): number {
    const ns: number[] = this.nbrs(i);
    for (let k = 0; k < ns.length; k++) {
      if (this.cells[ns[k]] === 1) { return 1; }
    }
    for (let k = 0; k < ns.length; k++) {
      if (this.cells[ns[k]] === 2) { return 2; }
    }
    return 3;
  }

  private runWhyTest(): void {
    const a: boolean = this.whyY(1) === TG('挡住你的路');
    const b: boolean = this.whyY(2) === TG('连成一片');
    const c: boolean = this.whyY(3) === TG('扩大地盘');
    console.info('YWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    const i: number = this.bestMove(2, level);
    if (i >= 0) {
      const code: number = this.whyCodeY(i);
      this.place(i);
      if (!this.over) { this.msg = TG('AI：') + this.whyY(code); }
    }
  }

  private hint(): void {
    if (this.over || this.turn !== 1) { return; }
    const i: number = this.bestMove(1, 0);
    if (i < 0) { return; }
    this.hintCell = i;
    this.msg = TG('建议：这里最接近连边');
    this.draw();
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 0 ? TG('棋盘已满，和棋') :
      (winner === 1 ? TG('暖色连起三边，获胜') : TG('冷色连起三边，获胜'));
    this.draw();
    const res: GameResult = {
      gameId: 'y_game', solved: winner === 1,
      score: winner === 1 ? 640 : (winner === 0 ? 250 : 140),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'y_game');
    this.reset();
    this.applyRemote('y21');
    const ok: boolean = this.cells[21] === 2 && this.turn === 1;
    LanMatch.end();
    console.info('YGLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    // 1) 空盘不连通
    this.reset();
    const a: boolean = this.connectsThree(1) === false;
    // 2) 左列 + 底行 ⇒ 同色连通块同时接触三边
    const c: number[] = [];
    for (let i = 0; i < total(); i++) { c.push(0); }
    for (let r = 0; r < R; r++) { c[offset(r) + 0] = 1; }
    for (let col = 0; col < R; col++) { c[offset(R - 1) + col] = 1; }
    this.cells = c;
    const b: boolean = this.connectsThree(1) === true;
    // 3) 只贴左边、且避开两个角（顶角同时属左/右，底角属左/底）⇒ 不应判胜
    const d: number[] = [];
    for (let i = 0; i < total(); i++) { d.push(0); }
    d[offset(1) + 0] = 1;   // (1,0)
    d[offset(2) + 0] = 1;   // (2,0)
    this.cells = d;
    const e: boolean = this.connectsThree(1) === false;
    const easeOk: boolean = Math.abs(Anim.easeOutCubic(0)) < 0.0001 &&
      Math.abs(Anim.easeOutCubic(1) - 1) < 0.0001 &&
      Math.abs(Anim.easeOutBack(1) - 1) < 0.0001;
    this.testing = false;
    console.info('YGTEST self=' + ((a && b && e) ? 'PASS' : 'FAIL'));
    console.info('ANIMTEST self=' + (easeOk ? 'PASS' : 'FAIL'));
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
          .onClick(() => { Haptics.tap(); this.hotSeat = !this.hotSeat; this.cancelAi(); this.reset(); })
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
          for (let i = 0; i < total(); i++) {
            const r: number = this.rowOf(i);
            const c: number = this.colOf(i);
            const dx: number = x - this.px(r, c);
            const dy: number = y - this.py(r);
            const d: number = dx * dx + dy * dy;
            if (d < best) { best = d; pick = i; }
          }
          if (pick < 0 || best > this.cs * this.cs) { return; }
          Haptics.tap();
          this.place(pick);
        })

      Text(TG('连起左、右、下三条边；Y 没有和棋'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
