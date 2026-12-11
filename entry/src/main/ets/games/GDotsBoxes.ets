/**
 * 点格棋 / Dots and Boxes —— 5×5 格、6×6 点（2026-12-07，第 376 款）
 *
 * 规则：
 *  · 6×6 个点，相邻点之间可画一条边；共 60 条边（横 30 + 竖 30）；
 *  · 双方轮流画一条未画的边；补上格子第 4 条边者得 1 格，并立刻再走一回合；
 *  · 所有边画完后格子多者胜；25 格为奇数，不会平局；
 *  · AI：优先补格；否则避免送出第 3 条边；再否则随机。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { LanMatch, Side } from '../core/LanMatch';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const DOT: number = 6;
const BOX: number = 5;
const HEDGES: number = BOX * DOT;   // 30
const VEDGES: number = DOT * BOX;   // 30

@Component
export struct GDotsBoxes {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private h: boolean[] = [];     // 横边 r∈0..5, c∈0..4 → r*5+c
  @State private v: boolean[] = [];     // 竖边 r∈0..4, c∈0..5 → r*6+c
  @State private owner: number[] = [];   // 25 格：0 无 / 1 红 / 2 黄
  @State private turn: number = 1;
  @State private scoreR: number = 0;
  @State private scoreY: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hotSeat: boolean = false;
  @State private hintH: number = -1;
  @State private hintC: number = -1;
  @State private hintIsH: boolean = true;

  private cs: number = 52;
  private startedAt: number = 0;
  private aiTimer: number = -1;
  private testing: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Bp.width > 600 ? 96 : 76;
    this.cs = Math.min((Bp.width - 40) / DOT, (Bp.height - 300) / DOT, cap);
    this.startedAt = Date.now();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    if (LanMatch.isActive()) { this.msg = TG('联机对局：等对手'); }
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
  }

  onRestart(): void { this.cancelAi(); this.startedAt = Date.now(); this.reset(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    const h: boolean[] = []; for (let i = 0; i < HEDGES; i++) { h.push(false); }
    const v: boolean[] = []; for (let i = 0; i < VEDGES; i++) { v.push(false); }
    const o: number[] = []; for (let i = 0; i < BOX * BOX; i++) { o.push(0); }
    this.h = h; this.v = v; this.owner = o;
    this.turn = 1; this.scoreR = 0; this.scoreY = 0; this.over = false;
    this.msg = TG('点最近的一条边；补上第 4 边得格并再走一次');
    this.tick++;
    this.draw();
  }

  private tick: number = 0;

  private boxComplete(r: number, c: number): boolean {
    return this.h[r * BOX + c] && this.h[(r + 1) * BOX + c] &&
      this.v[r * DOT + c] && this.v[r * DOT + c + 1];
  }

  private completeCount(): number {
    let n = 0;
    for (let r = 0; r < BOX; r++) { for (let c = 0; c < BOX; c++) { if (this.boxComplete(r, c)) { n++; } } }
    return n;
  }

  /** 返回本次补到的格数（0..2，一画最多补 2 格） */
  private place(isH: boolean, r: number, c: number, side: number): number {
    let gained = 0;
    if (isH) {
      if (this.h[r * BOX + c]) { return -1; }
      const h: boolean[] = this.h.slice(); h[r * BOX + c] = true; this.h = h;
      const rows: number[] = r > 0 ? [r - 1, r] : [r];
      for (let k = 0; k < rows.length; k++) {
        const rr = rows[k];
        if (rr >= 0 && rr < BOX && !this.owner[rr * BOX + c] && this.boxComplete(rr, c)) {
          const o: number[] = this.owner.slice(); o[rr * BOX + c] = side; this.owner = o;
          gained++;
        }
      }
    } else {
      if (this.v[r * DOT + c]) { return -1; }
      const v: boolean[] = this.v.slice(); v[r * DOT + c] = true; this.v = v;
      const cols: number[] = c > 0 ? [c - 1, c] : [c];
      for (let k = 0; k < cols.length; k++) {
        const cc = cols[k];
        if (cc >= 0 && cc < BOX && !this.owner[r * BOX + cc] && this.boxComplete(r, cc)) {
          const o: number[] = this.owner.slice(); o[r * BOX + cc] = side; this.owner = o;
          gained++;
        }
      }
    }
    return gained;
  }

  private edgesLeft(): boolean {
    for (let i = 0; i < HEDGES; i++) { if (!this.h[i]) { return true; } }
    for (let i = 0; i < VEDGES; i++) { if (!this.v[i]) { return true; } }
    return false;
  }

  private tapEdge(isH: boolean, r: number, c: number): void {
    if (this.over) { return; }
    if (LanMatch.isActive() && !LanMatch.myTurn()) { this.msg = TG('等对手画边'); this.tick++; return; }
    if (!this.hotSeat && !LanMatch.isActive() && this.turn !== 1) { return; }
    this.hintH = -1; this.hintC = -1;
    const g: number = this.place(isH, r, c, 1);
    if (g < 0) { return; }
    Haptics.tap();
    if (g > 0) { this.scoreR = this.scoreR + g; this.msg = TG('补到') + ' ' + String(g) + ' ' + TG('格，再走一次'); }
    else { this.turn = 2; this.msg = TG('黄方回合'); }
    if (LanMatch.isActive()) { LanMatch.record((isH ? 'h' : 'v') + String(r) + ',' + String(c)); }
    this.tick++;
    this.draw();
    this.afterMove(g > 0, 2);
  }

  private afterMove(extra: boolean, side: number): void {
    if (this.finishIfDone()) { return; }
    if (!this.hotSeat && !LanMatch.isActive() && this.turn === 2) { this.scheduleAi(); }
  }

  private finishIfDone(): boolean {
    if (this.edgesLeft()) { return false; }
    const r: number = this.scoreR;
    const y: number = this.scoreY;
    const winner: number = r > y ? 1 : (y > r ? 2 : 0);
    this.over = true;
    this.msg = TG('结束') + ' ' + String(r) + ':' + String(y);
    this.tick++;
    this.draw();
    const res: GameResult = {
      gameId: 'dots_boxes', solved: winner === 1,
      score: (winner === 1 ? 400 : (winner === 0 ? 200 : 100)) + r * 20,
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return true; }
LanRace.noteDone();
        this.onFinish(res);
    return true;
  }

  private scheduleAi(): void {
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(); }, 420);
  }

  /** 选点：难度 0 随机、1 贪婪（补格优先）、2 两层（避开送礼） */
  private bestMove(side: number): number[] {
    const acts: number[][] = [];
    for (let r = 0; r < DOT; r++) { for (let c = 0; c < BOX; c++) { if (!this.h[r * BOX + c]) { acts.push([1, r, c]); } } }
    for (let r = 0; r < BOX; r++) { for (let c = 0; c < DOT; c++) { if (!this.v[r * DOT + c]) { acts.push([0, r, c]); } } }
    if (acts.length === 0) { return [-1, 0, 0]; }
    const diff: number = GameDiff.of('dots_boxes');
    if (diff === 0) { return acts[Math.floor(Math.random() * acts.length)]; }
    let best: number[] = acts[0];
    let bestSc: number = -1e9;
    const snapH: boolean[] = this.h.slice();
    const snapV: boolean[] = this.v.slice();
    const snapO: number[] = this.owner.slice();
    for (let i = 0; i < acts.length; i++) {
      this.h = snapH.slice(); this.v = snapV.slice(); this.owner = snapO.slice();
      const g: number = this.place(acts[i][0] === 1, acts[i][1], acts[i][2], side);
      if (g < 0) { continue; }
      let sc: number = g * 100;
      if (g === 0) { sc -= this.giftScore(side) * (diff >= 2 ? 60 : 30); }
      if (sc > bestSc) { bestSc = sc; best = acts[i]; }
    }
    this.h = snapH; this.v = snapV; this.owner = snapO;
    return best;
  }

  /** 一步的「为什么」：补到格子 / 安全落子 / 只能送格（纯函数） */
  private whyDots(code: number): string {
    if (code === 1) { return TG('补到格子'); }
    if (code === 2) { return TG('安全落子'); }
    return TG('只能送格');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyDots(1) === TG('补到格子');
    const b: boolean = this.whyDots(2) === TG('安全落子');
    const c: boolean = this.whyDots(3) === TG('只能送格');
    console.info('DOTSWWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    if (this.over || this.turn !== 2) { return; }
    const best: number[] = this.bestMove(2);
    if (best[0] < 0) { return; }
    const gained: number = this.place(best[0] === 1, best[1], best[2], 2);
    if (gained > 0) {
      this.scoreY = this.scoreY + gained;
      this.msg = TG('AI：') + this.whyDots(1) + ' ' + String(gained) + ' ' + TG('格');
      this.tick++;
      this.draw();
      if (this.finishIfDone()) { return; }
      this.scheduleAi();
      return;
    }
    const gift: number = this.giftScore(1);
    this.turn = 1;
    this.msg = TG('AI：') + this.whyDots(gift > 0 ? 3 : 2);
    this.tick++;
    this.draw();
    this.finishIfDone();
  }

  /** 估算对手下一手能补几格（用于避免送礼） */
  private giftScore(side: number): number {
    let best = 0;
    const opp = 3 - side;
    for (let r = 0; r < DOT; r++) {
      for (let c = 0; c < BOX; c++) {
        if (!this.h[r * BOX + c]) {
          this.h[r * BOX + c] = true;
          let n = 0;
          if (this.boxComplete(r, c)) { n++; }
          this.h[r * BOX + c] = false;
          if (n > best) { best = n; }
        }
      }
    }
    for (let r = 0; r < BOX; r++) {
      for (let c = 0; c < DOT; c++) {
        if (!this.v[r * DOT + c]) {
          this.v[r * DOT + c] = true;
          let n = 0;
          if (c < BOX && this.boxComplete(r, c)) { n++; }
          if (c > 0 && this.boxComplete(r, c - 1)) { n++; }
          this.v[r * DOT + c] = false;
          if (n > best) { best = n; }
        }
      }
    }
    return best;
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'dots_boxes');
    this.reset();
    const a: boolean = this.applyRemoteData('h1,1') && !!this.h[1 * BOX + 1];
    const b: boolean = this.applyRemoteData('v2,3') && !!this.v[2 * DOT + 3];
    LanMatch.end();
    console.info('DOTSLANTEST self=' + ((a && b) ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    let ok: boolean = true;
    this.testing = true;
    this.reset();
    if (this.h.length !== 30 || this.v.length !== 30 || this.owner.length !== 25) { ok = false; }
    // 补一格：红方画 (0,0) 的四条边；最后一条应得 1 格且 owner=1
    this.place(true, 0, 0, 1);
    this.place(false, 0, 0, 1);
    this.place(false, 0, 1, 1);
    const g: number = this.place(true, 1, 0, 1);
    if (g !== 1 || this.owner[0] !== 1) { ok = false; }
    // 同一格不能再得分
    if (this.completeCount() !== 1) { ok = false; }
    // 热座：红落子后轮到黄（不排 AI）
    this.reset();
    this.hotSeat = true;
    this.tapEdge(true, 0, 0);
    if (this.turn !== 2) { ok = false; }
    // 难度 2 时必须先补格
    this.reset();
    this.place(true, 0, 0, 1); this.place(false, 0, 0, 1); this.place(false, 0, 1, 1);
    const bm: number[] = this.bestMove(2);
    if (!(bm[0] === 1 && bm[1] === 1 && bm[2] === 0)) { ok = false; }
    console.log('DOTSAITEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.hotSeat = false;
    this.testing = false;
    this.reset();
    console.log('DOTSTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  private off: number = 10;
  private xs(c: number): number { return this.off + c * this.cs; }
  private ys(r: number): number { return this.off + r * this.cs; }

  /** 按棋盘底色亮度选点线颜色：浅棋盘用深棕，深棋盘用米白（皮肤可换） */
  private lineColor(): string {
    const bg: string = Skin.def().boardLight;
    let r: number = 0, g: number = 0, b: number = 0;
    if (bg.length >= 7 && bg.charAt(0) === '#') {
      r = parseInt(bg.substring(1, 3), 16);
      g = parseInt(bg.substring(3, 5), 16);
      b = parseInt(bg.substring(5, 7), 16);
    }
    const lum: number = (0.299 * r + 0.587 * g + 0.114 * b) / 255;
    return lum > 0.55 ? '#5A4632' : '#EDE4D3';
  }

  private hint(): void {
    if (this.over) { return; }
    const side: number = this.hotSeat ? this.turn : 1;
    if (!this.hotSeat && this.turn !== 1) { return; }
    if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
    const b: number[] = this.bestMove(side);
    if (b[0] < 0) { return; }
    this.hintIsH = b[0] === 1; this.hintH = b[1]; this.hintC = b[2];
    this.msg = TG('建议：') + (b[0] === 1 ? TG('横') : TG('竖')) + ' ' + String(b[1] + 1) + ',' + String(b[2] + 1);
    this.tick++;
    this.draw();
  }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 4) { return; }
    if (!this.applyRemoteData(d)) { return; }
    this.tick++;
    this.draw();
    this.finishIfDone();
  }

  /** 只改状态、不绘制（自测可直接调用） */
  private applyRemoteData(d: string): boolean {
    if (d.length < 4) { return false; }
    const isH: boolean = d.charAt(0) === 'h';
    const parts: string[] = d.substring(1).split(',');
    if (parts.length !== 2) { return false; }
    const r: number = Number.parseInt(parts[0], 10);
    const c: number = Number.parseInt(parts[1], 10);
    const remote: number = LanMatch.mySide() === Side.HOST ? 2 : 1;
    const gained: number = this.place(isH, r, c, remote);
    if (gained < 0) { return false; }
    if (remote === 1) { this.scoreR = this.scoreR + (gained > 0 ? gained : 0); }
    else { this.scoreY = this.scoreY + (gained > 0 ? gained : 0); }
    this.turn = gained > 0 ? remote : (remote === 1 ? 2 : 1);
    if (this.turn === 1) { this.msg = TG('红方回合'); } else { this.msg = TG('黄方回合'); }
    return true;
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const sk = Skin.def();
    const W: number = this.cs * DOT + this.off * 2;
    ctx.clearRect(0, 0, W, W);
    // 格子归属
    for (let r = 0; r < BOX; r++) {
      for (let c = 0; c < BOX; c++) {
        if (this.owner[r * BOX + c] !== 0) {
          ctx.fillStyle = this.owner[r * BOX + c] === 1 ? Palette.rose : Palette.amber;
          ctx.globalAlpha = 0.22;
          ctx.fillRect(this.xs(c), this.ys(r), this.cs, this.cs);
          ctx.globalAlpha = 1;
        }
      }
    }
    // 边
    ctx.strokeStyle = this.lineColor();
    ctx.lineWidth = 4;
    for (let r = 0; r < DOT; r++) {
      for (let c = 0; c < BOX; c++) {
        if (this.h[r * BOX + c]) {
          ctx.beginPath(); ctx.moveTo(this.xs(c), this.ys(r)); ctx.lineTo(this.xs(c + 1), this.ys(r)); ctx.stroke();
        }
      }
    }
    for (let r = 0; r < BOX; r++) {
      for (let c = 0; c < DOT; c++) {
        if (this.v[r * DOT + c]) {
          ctx.beginPath(); ctx.moveTo(this.xs(c), this.ys(r)); ctx.lineTo(this.xs(c), this.ys(r + 1)); ctx.stroke();
        }
      }
    }
    // 提示高亮
    if (this.hintH >= 0) {
      ctx.strokeStyle = Palette.primary;
      ctx.lineWidth = 6;
      ctx.globalAlpha = 0.75;
      if (this.hintIsH) {
        ctx.beginPath(); ctx.moveTo(this.xs(this.hintC), this.ys(this.hintH));
        ctx.lineTo(this.xs(this.hintC + 1), this.ys(this.hintH)); ctx.stroke();
      } else {
        ctx.beginPath(); ctx.moveTo(this.xs(this.hintC), this.ys(this.hintH));
        ctx.lineTo(this.xs(this.hintC), this.ys(this.hintH + 1)); ctx.stroke();
      }
      ctx.globalAlpha = 1;
    }
    // 点
    ctx.fillStyle = this.lineColor();
    for (let r = 0; r < DOT; r++) {
      for (let c = 0; c < DOT; c++) {
        ctx.beginPath(); ctx.arc(this.xs(c), this.ys(r), 3.5, 0, Math.PI * 2); ctx.fill();
      }
    }
  }

  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  private hit(x: number, y: number): number[] {
    let best: number[] = [-1, 0, 0];
    let bd: number = 1e9;
    for (let r = 0; r < DOT; r++) {
      for (let c = 0; c < BOX; c++) {
        const d: number = Math.abs(y - this.ys(r)) + Math.abs(x - (this.xs(c) + this.cs / 2));
        if (d < bd && Math.abs(y - this.ys(r)) < this.cs * 0.3) { bd = d; best = [1, r, c]; }
      }
    }
    for (let r = 0; r < BOX; r++) {
      for (let c = 0; c < DOT; c++) {
        const d: number = Math.abs(x - this.xs(c)) + Math.abs(y - (this.ys(r) + this.cs / 2));
        if (d < bd && Math.abs(x - this.xs(c)) < this.cs * 0.3) { bd = d; best = [0, r, c]; }
      }
    }
    return best;
  }

  build() {
    Column({ space: Space.sm }) {
      Text(this.msg).fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft)).textAlign(TextAlign.Center)
      Row({ space: Space.sm }) {
        Text(TG('红') + ' ' + String(this.scoreR) + ' : ' + String(this.scoreY) + ' ' + TG('黄'))
          .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(Skin.inkColor(this.theme.ink))
        Text(this.hotSeat ? TG('双人') : TG('1 人 + AI'))
          .fontSize(FontSize.xxs).fontColor(Skin.inkColor(this.theme.ink))
          .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt)).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.hotSeat = !this.hotSeat; this.reset(); })
      }.alignItems(VerticalAlign.Center)
      Text(TG('提示'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkColor(this.theme.ink))
        .padding({ left: Space.md, right: Space.md, top: 4, bottom: 4 })
        .backgroundColor(Skin.altBg(this.theme.surfaceAlt)).borderRadius(Radius.full)
        .onClick(() => { Haptics.tap(); this.hint(); })
      Canvas(this.ctx)
        .width(this.cs * DOT + this.off * 2).height(this.cs * DOT + this.off * 2)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Up || e.changedTouches.length === 0) { return; }
          const a: number[] = this.hit(e.changedTouches[0].x - this.off, e.changedTouches[0].y - this.off);
          if (a[0] >= 0) { this.tapEdge(a[0] === 1, a[1], a[2]); }
        })
      Text(TG('点最近的一条边；补上第 4 边得格并再走一次。'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft)).textAlign(TextAlign.Center)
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
