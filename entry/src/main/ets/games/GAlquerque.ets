/**
 * 阿尔克克 / Alquerque —— 5×5、八方向走子、跳吃（2026-12-09，第 388 款）
 *
 * 规则（经典 Alquerque）：
 *  · 5×5 共 25 点，每个点与周围八方向的点相连（含斜线）；
 *  · 双方各 10 子：暖色占下两行、冷色占上两行，中间一行空；
 *  · 走子：沿连线走到相邻空点；跳吃：越过相邻敌子落到其后的空点，敌子被吃；
 *  · **有吃必须吃**（不能放着跳吃不走）；吃光对方或无子可动即胜；40 步无吃判和。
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

@Component
export struct GAlquerque {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private turn: number = 1;
  @State private sel: number = -1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hotSeat: boolean = false;
  @State private hintCell: number = -1;
  @State private quiet: number = 0;
  private remoteHack: boolean = false;

  private cs: number = 74;
  private off: number = 10;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 44, Bp.height * 0.5, 420);
    this.cs = Math.max(52, Math.floor((cap - this.off * 2) / N));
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
    for (let i = 0; i < CELLS; i++) {
      if (i < 10) { c.push(2); } else if (i >= 15) { c.push(1); } else { c.push(0); }
    }
    this.cells = c;
    this.turn = 1; this.sel = -1; this.over = false; this.hintCell = -1; this.quiet = 0;
    this.msg = TG('暖色先走：点自己的子，再点目标点');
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

  /** 从 i 沿方向 (dr,dc) 走 k 步的点；越界返回 -1 */
  private step(i: number, dr: number, dc: number, k: number): number {
    const r: number = Math.floor(i / N) + dr * k;
    const c: number = i % N + dc * k;
    if (r < 0 || r >= N || c < 0 || c >= N) { return -1; }
    return r * N + c;
  }

  private dirs(): number[][] {
    return [[-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, -1], [1, 0], [1, 1]];
  }

  private capturesFrom(i: number, me: number): number[] {
    // 返回可跳到的落点
    const out: number[] = [];
    const ds: number[][] = this.dirs();
    for (let k = 0; k < ds.length; k++) {
      const mid: number = this.step(i, ds[k][0], ds[k][1], 1);
      const dst: number = this.step(i, ds[k][0], ds[k][1], 2);
      if (mid < 0 || dst < 0) { continue; }
      if (this.cells[mid] === (me === 1 ? 2 : 1) && this.cells[dst] === 0) { out.push(dst); }
    }
    return out;
  }

  private capturesFor(who: number): number {
    let n: number = 0;
    for (let i = 0; i < CELLS; i++) {
      if (this.cells[i] !== who) { continue; }
      n += this.capturesFrom(i, who).length;
    }
    return n;
  }

  private movesFor(i: number, who: number): number[] {
    const out: number[] = [];
    const ns: number[] = this.nbrs(i);
    for (let k = 0; k < ns.length; k++) { if (this.cells[ns[k]] === 0) { out.push(ns[k]); } }
    return out;
  }

  private anyMove(who: number): boolean {
    for (let i = 0; i < CELLS; i++) {
      if (this.cells[i] !== who) { continue; }
      if (this.capturesFrom(i, who).length > 0) { return true; }
      if (this.movesFor(i, who).length > 0) { return true; }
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
    // 连线：横竖 + 斜
    ctx.strokeStyle = Skin.def().line;
    ctx.lineWidth = 1;
    for (let r = 0; r < N; r++) {
      ctx.beginPath(); ctx.moveTo(this.xs(0) + this.cs / 2, this.ys(r) + this.cs / 2);
      ctx.lineTo(this.xs(N - 1) + this.cs / 2, this.ys(r) + this.cs / 2); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(this.xs(r) + this.cs / 2, this.ys(0) + this.cs / 2);
      ctx.lineTo(this.xs(r) + this.cs / 2, this.ys(N - 1) + this.cs / 2); ctx.stroke();
    }
    for (let r = 0; r < N - 1; r++) {
      for (let c = 0; c < N - 1; c++) {
        const a: number = r * N + c;
        const b: number = (r + 1) * N + c + 1;
        ctx.beginPath(); ctx.moveTo(this.xs(c) + this.cs / 2, this.ys(r) + this.cs / 2);
        ctx.lineTo(this.xs(c + 1) + this.cs / 2, this.ys(r + 1) + this.cs / 2); ctx.stroke();
        const d: number = r * N + c + 1;
        const e: number = (r + 1) * N + c;
        ctx.beginPath(); ctx.moveTo(this.xs(c + 1) + this.cs / 2, this.ys(r) + this.cs / 2);
        ctx.lineTo(this.xs(c) + this.cs / 2, this.ys(r + 1) + this.cs / 2); ctx.stroke();
      }
    }
    for (let i = 0; i < CELLS; i++) {
      const r: number = Math.floor(i / N);
      const c: number = i % N;
      const cx: number = this.xs(c) + this.cs / 2;
      const cy: number = this.ys(r) + this.cs / 2;
      if (this.cells[i] !== 0) {
        ctx.beginPath();
        ctx.arc(cx, cy, this.cs * 0.3, 0, Math.PI * 2);
        ctx.fillStyle = this.cells[i] === 1 ? Palette.amber : Palette.cyan;
        ctx.fill();
      } else {
        ctx.beginPath();
        ctx.arc(cx, cy, this.cs * 0.08, 0, Math.PI * 2);
        ctx.fillStyle = Skin.def().line;
        ctx.fill();
      }
      if (i === this.sel) {
        ctx.strokeStyle = '#FFFFFF';
        ctx.lineWidth = 3;
        ctx.beginPath(); ctx.arc(cx, cy, this.cs * 0.36, 0, Math.PI * 2); ctx.stroke();
      }
      if (i === this.hintCell) {
        ctx.strokeStyle = Palette.emerald;
        ctx.lineWidth = 3;
        ctx.beginPath(); ctx.arc(cx, cy, this.cs * 0.38, 0, Math.PI * 2); ctx.stroke();
      }
    }
  }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 3 || d.charAt(0) !== 'a') { return; }
    const parts: string[] = d.substring(1).split(',');
    if (parts.length !== 2) { return; }
    const from: number = Number.parseInt(parts[0], 10);
    const to: number = Number.parseInt(parts[1], 10);
    if (this.cells[from] !== 2) { return; }
    const save: number = this.turn;
    this.turn = 2;
    this.sel = from;
    this.tap(to);
    this.turn = this.myNum();
    this.sel = -1;
    this.draw();
  }

  private tap(i: number): void {
    if (this.over) { return; }
    if (this.sel < 0) {
      if (this.cells[i] === this.turn) {
        this.sel = i;
        this.msg = TG('再点目标点（有吃必须吃）');
        this.draw();
      }
      return;
    }
    if (this.cells[i] === this.turn) { this.sel = i; this.draw(); return; }
    const from: number = this.sel;
    const ns: number[] = this.nbrs(from);
    const caps: number[] = this.capturesFrom(from, this.turn);
    let jumped: number = -1;
    if (caps.indexOf(i) >= 0) {
      // 找被跳过的敌子
      for (let k = 0; k < ns.length; k++) {
        const mid: number = ns[k];
        if (this.cells[mid] !== (this.turn === 1 ? 2 : 1)) { continue; }
        const dr: number = Math.floor(mid / N) - Math.floor(from / N);
        const dc: number = mid % N - from % N;
        if (this.step(from, dr, dc, 2) === i) { jumped = mid; }
      }
    } else if (this.capturesFor(this.turn) > 0) {
      this.msg = TG('有吃必须吃：只能点带跳吃的落点');
      return;
    } else if (ns.indexOf(i) < 0 || this.cells[i] !== 0) {
      return;
    }
    if (!this.remoteHack && LanMatch.isActive()) { LanMatch.record('a' + String(from) + ',' + String(i)); }
    const c: number[] = this.cells.slice();
    c[i] = this.turn;
    c[from] = 0;
    if (jumped >= 0) { c[jumped] = 0; this.quiet = 0; } else { this.quiet = this.quiet + 1; }
    this.cells = c;
    this.sel = -1;
    this.hintCell = -1;
    this.draw();
    Haptics.tap();
    if (this.turn === 1 && this.countOf(2) === 0) { this.finish(1); return; }
    if (this.turn === 2 && this.countOf(1) === 0) { this.finish(2); return; }
    if (this.quiet >= 40) { this.finish(0); return; }
    this.turn = this.turn === 1 ? 2 : 1;
    if (!this.anyMove(this.turn)) { this.finish(this.turn === 1 ? 2 : 1); return; }
    this.msg = this.turn === 1 ? TG('暖色：点自己的子，再点目标点') : TG('冷色：点自己的子，再点目标点');
    if (LanMatch.isActive()) { this.turn = this.myNum(); }
    this.draw();
    if (!this.hotSeat && this.turn === 2 && !LanMatch.isActive()) { this.scheduleAi(); }
  }

  private countOf(who: number): number {
    let n: number = 0;
    for (let i = 0; i < CELLS; i++) { if (this.cells[i] === who) { n++; } }
    return n;
  }

  private scheduleAi(): void {
    this.cancelAi();
    const lv: number = GameDiff.of('alquerque');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(lv); }, 360);
  }

  /** 一步的「为什么」：跳吃 / 占中心 / 调整位置（纯函数，可复算） */
  private whyAlquerque(code: number): string {
    if (code === 1) { return TG('跳吃这枚'); }
    if (code === 2) { return TG('占中心'); }
    return TG('调整位置');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyAlquerque(1) === TG('跳吃这枚');
    const b: boolean = this.whyAlquerque(2) === TG('占中心');
    const c: boolean = this.whyAlquerque(3) === TG('调整位置');
    console.info('ALQUERQUEWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    const caps: number[] = [];
    for (let i = 0; i < CELLS; i++) {
      if (this.cells[i] !== 2) { continue; }
      const cs: number[] = this.capturesFrom(i, 2);
      for (let k = 0; k < cs.length; k++) { caps.push(i * 100 + cs[k]); }
    }
    if (caps.length > 0) {
      const pick: number = caps[Math.floor(Math.random() * caps.length)];
      const from: number = Math.floor(pick / 100);
      const to: number = pick % 100;
      this.sel = from;
      this.tap(to);
      if (!this.over) { this.msg = TG('AI：') + this.whyAlquerque(1); }
      return;
    }
    // 普通走：随机（简单）或朝中心
    const moves: number[] = [];
    for (let i = 0; i < CELLS; i++) {
      if (this.cells[i] !== 2) { continue; }
      const ms: number[] = this.movesFor(i, 2);
      for (let k = 0; k < ms.length; k++) { moves.push(i * 100 + ms[k]); }
    }
    if (moves.length === 0) { this.finish(1); return; }
    let pick: number = moves[0];
    if (level > 0) {
      let best: number = -1e9;
      for (let k = 0; k < moves.length; k++) {
        const to: number = moves[k] % 100;
        const r: number = Math.floor(to / N);
        const c: number = to % N;
        const sc: number = -(Math.abs(r - 2) + Math.abs(c - 2)) + Math.random();
        if (sc > best) { best = sc; pick = moves[k]; }
      }
    } else {
      pick = moves[Math.floor(Math.random() * moves.length)];
    }
    this.sel = Math.floor(pick / 100);
    this.tap(pick % 100);
    if (!this.over) { this.msg = TG('AI：') + this.whyAlquerque(level > 0 ? 2 : 3); }
  }

  private hint(): void {
    if (this.over || this.turn !== 1) { return; }
    const caps: number[] = [];
    for (let i = 0; i < CELLS; i++) {
      if (this.cells[i] !== 1) { continue; }
      const cs: number[] = this.capturesFrom(i, 1);
      for (let k = 0; k < cs.length; k++) { caps.push(i * 100 + cs[k]); }
    }
    if (caps.length > 0) {
      const pick: number = caps[0];
      this.sel = Math.floor(pick / 100);
      this.hintCell = pick % 100;
      this.msg = TG('建议：跳吃这枚');
      this.draw();
      return;
    }
    for (let i = 0; i < CELLS; i++) {
      if (this.cells[i] !== 1) { continue; }
      const ms: number[] = this.movesFor(i, 1);
      if (ms.length > 0) {
        this.sel = i; this.hintCell = ms[0];
        this.msg = TG('建议：走到这个点');
        this.draw();
        return;
      }
    }
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 0 ? TG('40 步无吃，和棋') : (winner === 1 ? TG('暖色吃光/困住对手，获胜') : TG('冷色吃光/困住对手，获胜'));
    this.draw();
    const res: GameResult = {
      gameId: 'alquerque', solved: winner === 1,
      score: winner === 1 ? 600 : (winner === 0 ? 250 : 140),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'alquerque');
    this.reset();
    this.remoteHack = true;
    this.applyRemote('a5,10');
    this.remoteHack = false;
    const ok: boolean = this.cells[10] === 2 && this.cells[5] === 0 && this.turn === 1;
    LanMatch.end();
    console.info('ALQLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    // 1) 初始各 10 子、中行空
    this.reset();
    const a: boolean = this.countOf(1) === 10 && this.countOf(2) === 10 && this.cells[12] === 0;
    // 2) 跳吃：构造 暖11 冷6 暖? 用 1 在 11、2 在 6、跳向 1
    const c: number[] = [];
    for (let i = 0; i < CELLS; i++) { c.push(0); }
    c[11] = 1; c[6] = 2; c[1] = 0;
    this.cells = c;
    const caps: number[] = this.capturesFrom(11, 1);
    const b: boolean = caps.indexOf(1) >= 0;
    // 3) 有吃检测
    const d: boolean = this.capturesFor(1) === 1;
    // 4) 无子可动：把暖色堵死
    const e: number[] = [];
    for (let i = 0; i < CELLS; i++) { e.push(2); }
    e[24] = 1; e[18] = 2; e[19] = 2; e[23] = 2;
    this.cells = e;
    const blocked: boolean = this.anyMove(1) === false;
    this.testing = false;
    console.info('ALQTEST self=' + ((a && b && d && blocked) ? 'PASS' : 'FAIL'));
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

      Text(TG('八方向走子；有吃必须吃；吃光或困住对手即胜'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
