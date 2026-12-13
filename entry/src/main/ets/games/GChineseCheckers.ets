/**
 * 中国跳棋（Chinese Checkers）—— 2–6 人，热座 + 空位 AI
 *
 * 规则：
 *  · 六角星棋盘 121 孔；每人 10 子占据一角（尖端）；
 *  · 走子：走到相邻空孔，或跳过相邻的任意一子落到其后的空孔；
 *  · 跳可以连续进行（一次走子内任意多次），可中途停下；
 *  · 先把 10 子全部走进对角（正对面）者胜；
 *  · 人数 2–6 自由：2 人取对角，3 人隔角，4 人两对，5/6 人依次补位。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const NEIGH: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1], [1, -1], [-1, 1]];
const SEAT_COLORS: string[] = ['#D73753', '#027CBB', '#65A30D', '#B26205', '#8558EC', '#0C857A'];
const PLAYER_CHOICES: number[] = [2, 3, 4, 6];

@Component
export struct GChineseCheckers {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[][] = [];
  @State private pieces: number[] = [];
  @State private tips: number[][] = [];
  @State private seats: number[] = [0, 1, 2, 3];
  @State private playerCount: number = 2;
  @State private current: number = 0;
  private remoteApplying: boolean = false; // 座位在 seats 里的下标
  @State private selected: number = -1;
  @State private targets: number[] = [];
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private boardSize: number = 320;

  private indexOf: number[] = [];   // key -> cell idx (-1)
  private cellX: number[] = [];
  private cellY: number[] = [];
  private unit: number = 1;
  private offX: number = 0;
  private offY: number = 0;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private startedAt: number = 0;
  private timer: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.boardSize = this.calcBoard();
    this.buildBoard();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.runWhyTest();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    if (LanMatch.isActive()) {
      this.current = this.mySeat();
      this.msg = this.mySeat() === 0 ? TG('红方走') : TG('等红方开局');
    }
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); }
  }

  onRestart(): void { this.reset(); }

  private ckey(q: number, r: number): number { return (q + 20) * 64 + (r + 20); }

  private calcBoard(): number {
    const w: number = Bp.width - Space.md * 2;
    const h: number = Bp.height - 300;
    return Math.min(w, h * 24 / 14);
  }

  /** 生成 121 个孔 + 6 个角 */
  private buildBoard(): void {
    const map: number[] = [];
    for (let i = 0; i < 64 * 64; i++) { map.push(-1); }
    const qs: number[] = [];
    const rs: number[] = [];
    const tips: number[][] = [];
    let index: number = 0;
    const add = (q: number, r: number): number => {
      const k: number = this.ckey(q, r);
      if (map[k] >= 0) { return map[k]; }
      map[k] = index;
      qs.push(q);
      rs.push(r);
      index++;
      return map[k];
    };
    // 中心六边形 R=4（cube: x=q, y=-q-r, z=r）
    for (let q = -4; q <= 4; q++) {
      for (let r = -4; r <= 4; r++) {
        const x: number = q;
        const z: number = r;
        const y: number = -x - z;
        if (Math.max(Math.abs(x), Math.abs(y), Math.abs(z)) <= 4) { add(q, r); }
      }
    }
    // 6 个三角尖：沿 cube 轴向外 4 步
    const orders: number[][] = [[0, 1, 2], [1, 2, 0], [2, 0, 1]];
    for (let a = 0; a < 3; a++) {
      for (let s = 1; s >= -1; s -= 2) {
        const tip: number[] = [];
        for (let k = 1; k <= 4; k++) {
          const fixed: number = s * (4 + k);
          const vals: number[] = [];
          if (s > 0) {
            for (let j = -4; j <= -k; j++) { vals.push(j); }
          } else {
            for (let j = k; j <= 4; j++) { vals.push(j); }
          }
          for (let vi = 0; vi < vals.length; vi++) {
            const j: number = vals[vi];
            const c: number[] = [0, 0, 0];
            c[a] = fixed;
            c[(a + 1) % 3] = j;
            c[(a + 2) % 3] = -fixed - j;
            tip.push(add(c[0], c[2]));
          }
        }
        tips.push(tip);
      }
    }
    this.cells = [];
    for (let i = 0; i < qs.length; i++) { this.cells.push([qs[i], rs[i]]); }
    this.indexOf = map;
    this.tips = tips;
    // 像素坐标（轴向 → 平面）
    let minX = 1e9; let maxX = -1e9; let minY = 1e9; let maxY = -1e9;
    this.cellX = [];
    this.cellY = [];
    for (let i = 0; i < qs.length; i++) {
      const px: number = qs[i] + rs[i] * 0.5;
      const py: number = rs[i] * 0.8660254;
      this.cellX.push(px);
      this.cellY.push(py);
      if (px < minX) { minX = px; }
      if (px > maxX) { maxX = px; }
      if (py < minY) { minY = py; }
      if (py > maxY) { maxY = py; }
    }
    const spanX: number = maxX - minX + 2;
    const spanY: number = maxY - minY + 2;
    this.unit = Math.min(this.boardSize / spanX, this.boardSize * 0.866 / spanY);
    this.offX = (this.boardSize - (maxX - minX) * this.unit) / 2 - minX * this.unit;
    this.offY = (maxY - minY) * this.unit / 2 + this.unit;
  }

  private reset(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
    const pc: number = this.playerCount;
    const seatMap: number[][] = [[0, 1], [0, 2, 4], [0, 1, 2, 3], [0, 2, 4, 1, 3, 5], [0, 1, 2, 3, 4, 5]];
    this.seats = [];
    const pick: number[] = pc === 2 ? seatMap[0] : (pc === 3 ? seatMap[1] : (pc === 4 ? seatMap[2] : (pc === 6 ? seatMap[4] : seatMap[3])));
    for (let i = 0; i < pc; i++) { this.seats.push(pick[i]); }
    const ps: number[] = [];
    for (let i = 0; i < this.cells.length; i++) { ps.push(0); }
    for (let s = 0; s < this.seats.length; s++) {
      const tip: number[] = this.tips[this.seats[s]];
      for (let k = 0; k < tip.length; k++) { ps[tip[k]] = s + 1; }
    }
    this.pieces = ps;
    this.current = 0;
    this.selected = -1;
    this.targets = [];
    this.over = false;
    this.msg = TG('你执红先走');
    this.startedAt = Date.now();
    if (this.playerCount > 2) {
      this.msg = TG('红方走');
    }
    this.scheduleDraw();
  }

  private tipOfSeat(seatIndex: number): number {
    return this.seats[seatIndex];
  }
  private targetTip(seatIndex: number): number[] {
    return this.tips[this.tipOfSeat(seatIndex) ^ 1];
  }

  private isNeighborEmpty(i: number, j: number): boolean {
    return this.pieces[j] === 0;
  }

  /** 单步可走 + 连跳终点 */
  private movesFor(cell: number): number[] {
    const out: number[] = [];
    const q: number = this.cells[cell][0];
    const r: number = this.cells[cell][1];
    // 相邻空位
    for (let d = 0; d < 6; d++) {
      const k: number = this.ckey(q + NEIGH[d][0], r + NEIGH[d][1]);
      const j: number = (k >= 0 && k < this.indexOf.length) ? this.indexOf[k] : -1;
      if (j >= 0 && this.isNeighborEmpty(cell, j)) { out.push(j); }
    }
    // 连跳（BFS）
    const seen: boolean[] = [];
    for (let i = 0; i < this.cells.length; i++) { seen.push(false); }
    seen[cell] = true;
    let frontier: number[] = [cell];
    while (frontier.length > 0) {
      const next: number[] = [];
      for (let f = 0; f < frontier.length; f++) {
        const cur: number = frontier[f];
        const cq: number = this.cells[cur][0];
        const cr: number = this.cells[cur][1];
        for (let d = 0; d < 6; d++) {
          const k1: number = this.ckey(cq + NEIGH[d][0], cr + NEIGH[d][1]);
          const j1: number = (k1 >= 0 && k1 < this.indexOf.length) ? this.indexOf[k1] : -1;
          if (j1 < 0 || this.pieces[j1] === 0) { continue; }
          const k2: number = this.ckey(cq + NEIGH[d][0] * 2, cr + NEIGH[d][1] * 2);
          const j2: number = (k2 >= 0 && k2 < this.indexOf.length) ? this.indexOf[k2] : -1;
          if (j2 < 0 || this.pieces[j2] !== 0 || seen[j2]) { continue; }
          seen[j2] = true;
          out.push(j2);
          next.push(j2);
        }
      }
      frontier = next;
    }
    return out;
  }

  /** 我的座位下标：单机恒 0；联机房主 0、加入方 1 */
  private mySeat(): number {
    if (!LanMatch.isActive()) { return 0; }
    return LanMatch.mySide() === Side.HOST ? 0 : 1;
  }

  /** 收到对方走子：from,to */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 2) { return; }
    const seg: string[] = d.split(',');
    if (seg.length < 2) { return; }
    const f: number = Number.parseInt(seg[0], 10);
    const to: number = Number.parseInt(seg[1], 10);
    if (isNaN(f) || isNaN(to) || f < 0 || to < 0 || f >= this.pieces.length || to >= this.pieces.length) { return; }
    const opp: number = 1 - this.mySeat();
    this.remoteApplying = true;
    this.pieces[f] = 0;
    this.pieces[to] = opp + 1;
    this.scheduleDraw();
    if (this.checkWin(opp)) { this.endGame(opp); this.remoteApplying = false; return; }
    this.current = this.mySeat();
    this.msg = TG('红方走');
    this.remoteApplying = false;
    this.scheduleDraw();
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'chinese_checkers');
    this.reset();
    const pick: number[] = this.chooseAiMove(1);
    let ok: boolean = pick[0] >= 0 && pick[1] >= 0;
    if (ok) {
      this.remoteApplying = true;
      this.applyRemote(String(pick[0]) + ',' + String(pick[1]));
      this.remoteApplying = false;
      ok = this.current === 0 && this.over === false;
    }
    LanMatch.end();
    console.log('CCLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private tap(x: number, y: number): void {
    if (LanMatch.isPaused()) { return; }
    if (this.over || this.current !== this.mySeat()) { return; }
    let best: number = -1;
    let bestD: number = 1e9;
    for (let i = 0; i < this.cells.length; i++) {
      const cx: number = this.cellX[i] * this.unit + this.offX;
      const cy: number = this.cellY[i] * this.unit + this.offY;
      const dd: number = (cx - x) * (cx - x) + (cy - y) * (cy - y);
      if (dd < bestD) { bestD = dd; best = i; }
    }
    if (best < 0 || bestD > (this.unit * 0.55) * (this.unit * 0.55)) { return; }
    if (this.pieces[best] === this.mySeat() + 1) {
      this.selected = best;
      this.targets = this.movesFor(best);
      this.scheduleDraw();
      return;
    }
    if (this.selected >= 0 && this.targets.indexOf(best) >= 0) {
      Haptics.tap();
      if (LanMatch.isActive() && !this.remoteApplying) {
        LanMatch.record(String(this.selected) + ',' + String(best));
      }
      this.pieces[this.selected] = 0;
      this.pieces[best] = this.mySeat() + 1;
      this.selected = -1;
      this.targets = [];
      this.scheduleDraw();
      if (this.checkWin(this.mySeat())) { this.endGame(this.mySeat()); return; }
      if (LanMatch.isActive()) {
        this.current = 1 - this.mySeat();
        this.msg = TG('等对方走子');
        this.scheduleDraw();
        return;
      }
      this.current = 1;
      this.msg = TG('AI 走子');
      this.scheduleDraw();
      this.timer = setTimeout(() => { this.timer = -1; this.aiTurn(); }, 500);
    }
  }

  private checkWin(seat: number): boolean {
    const tip: number[] = this.targetTip(seat);
    for (let i = 0; i < tip.length; i++) {
      if (this.pieces[tip[i]] !== seat + 1) { return false; }
    }
    return true;
  }

  private endGame(winnerSeat: number): void {
    this.over = true;
    const human: boolean = winnerSeat === this.mySeat();
    this.msg = human ? TG('你赢了') : TG('你输了');
    this.scheduleDraw();
    const r: GameResult = {
      gameId: 'chinese_checkers', solved: human,
      score: human ? 300 : 30, durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  /** 纯选着：返回 [from,to]；无着法 [-1,-1]。供 aiTurn 与自测共用 */
  /** 一步的「为什么」：进目标区 / 跳过去 / 向前走（纯函数） */
  private whyCC(code: number): string {
    if (code === 1) { return TG('进目标区'); }
    if (code === 2) { return TG('跳过去'); }
    return TG('向前走');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyCC(1) === TG('进目标区');
    const b: boolean = this.whyCC(2) === TG('跳过去');
    const c: boolean = this.whyCC(3) === TG('向前走');
    console.info('CCWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private chooseAiMove(seat: number): number[] {
    const tip: number[] = this.targetTip(seat);
    let tcx: number = 0;
    let tcy: number = 0;
    for (let i2 = 0; i2 < tip.length; i2++) { tcx += this.cellX[tip[i2]]; tcy += this.cellY[tip[i2]]; }
    tcx /= tip.length;
    tcy /= tip.length;
    const distTo = (cell: number): number => {
      const dx: number = this.cellX[cell] - tcx;
      const dy: number = this.cellY[cell] - tcy;
      return dx * dx + dy * dy;
    };
    let myPieces: number[] = [];
    for (let i2 = 0; i2 < this.cells.length; i2++) {
      if (this.pieces[i2] === seat + 1) { myPieces.push(i2); }
    }
    let bestFrom: number = -1;
    let bestTo: number = -1;
    let bestSc: number = -1e18;
    for (let pi = 0; pi < myPieces.length; pi++) {
      const i: number = myPieces[pi];
      const ms: number[] = this.movesFor(i);
      for (let k = 0; k < ms.length; k++) {
        const j2: number = ms[k];
        let sc: number = distTo(i) - distTo(j2);
        if (this.pieces[j2] === 0 && tip.indexOf(j2) >= 0) { sc += 40; }
        if (sc > bestSc) { bestSc = sc; bestFrom = i; bestTo = j2; }
      }
    }
    return [bestFrom, bestTo];
  }

  private aiTurn(): void {
    if (this.over) { return; }
    if (LanMatch.isActive()) { return; }
    if (this.current >= this.seats.length) { this.current = 0; }
    const seat: number = this.current;
    if (seat === 0) {
      this.msg = TG('红方走');
      this.scheduleDraw();
      return;
    }
    const pick: number[] = this.chooseAiMove(seat);
    const bestFrom: number = pick[0];
    const bestTo: number = pick[1];
    if (bestFrom >= 0) {
      const tip: number[] = this.targetTip(seat);
      const inTip: boolean = tip.indexOf(bestTo) >= 0;
      const jump: boolean = (Math.abs(this.cellX[bestTo] - this.cellX[bestFrom])
        + Math.abs(this.cellY[bestTo] - this.cellY[bestFrom])) > 1;
      this.pieces[bestFrom] = 0;
      this.pieces[bestTo] = seat + 1;
      this.msg = TG('AI：') + this.whyCC(inTip ? 1 : (jump ? 2 : 3));
    }
    this.scheduleDraw();
    if (this.checkWin(seat)) { this.endGame(seat); return; }
    this.current = (seat + 1) % this.seats.length;
    if (this.current === 0) {
      this.msg = TG('红方走');
      this.scheduleDraw();
    } else {
      this.timer = setTimeout(() => { this.timer = -1; this.aiTurn(); }, 400);
    }
  }

  private scheduleDraw(): void { if (this.ready) { this.draw(); } }

  private draw(): void {
    const ctx = this.ctx;
    const s: number = this.boardSize;
    const sk = Skin.def();
    ctx.clearRect(0, 0, s, s);
    ctx.fillStyle = sk.boardLight;
    ctx.fillRect(0, 0, s, s);
    // 目标区淡色
    for (let t = 0; t < this.tips.length; t++) {
      const tip: number[] = this.tips[t];
      ctx.fillStyle = 'rgba(120,120,120,0.07)';
      for (let i = 0; i < tip.length; i++) {
        const cx: number = this.cellX[tip[i]] * this.unit + this.offX;
        const cy: number = this.cellY[tip[i]] * this.unit + this.offY;
        ctx.beginPath();
        ctx.arc(cx, cy, this.unit * 0.42, 0, Math.PI * 2);
        ctx.fill();
      }
    }
    for (let i = 0; i < this.cells.length; i++) {
      const cx: number = this.cellX[i] * this.unit + this.offX;
      const cy: number = this.cellY[i] * this.unit + this.offY;
      ctx.beginPath();
      ctx.arc(cx, cy, this.unit * 0.20, 0, Math.PI * 2);
      ctx.fillStyle = '#FFFFFF';
      ctx.fill();
      ctx.strokeStyle = sk.boardLine;
      ctx.lineWidth = 1;
      ctx.stroke();
    }
    for (let i = 0; i < this.pieces.length; i++) {
      const p: number = this.pieces[i];
      if (p === 0) { continue; }
      const cx: number = this.cellX[i] * this.unit + this.offX;
      const cy: number = this.cellY[i] * this.unit + this.offY;
      ctx.beginPath();
      ctx.arc(cx, cy, this.unit * 0.34, 0, Math.PI * 2);
      ctx.fillStyle = SEAT_COLORS[p - 1];
      ctx.fill();
      ctx.strokeStyle = 'rgba(0,0,0,0.25)';
      ctx.lineWidth = 1;
      ctx.stroke();
    }
    if (this.selected >= 0) {
      const cx: number = this.cellX[this.selected] * this.unit + this.offX;
      const cy: number = this.cellY[this.selected] * this.unit + this.offY;
      ctx.beginPath();
      ctx.arc(cx, cy, this.unit * 0.40, 0, Math.PI * 2);
      ctx.strokeStyle = '#1F6FEB';
      ctx.lineWidth = 3;
      ctx.stroke();
    }
    for (let k = 0; k < this.targets.length; k++) {
      const t: number = this.targets[k];
      const cx: number = this.cellX[t] * this.unit + this.offX;
      const cy: number = this.cellY[t] * this.unit + this.offY;
      ctx.beginPath();
      ctx.arc(cx, cy, this.unit * 0.14, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(31,111,235,0.55)';
      ctx.fill();
    }
  }

  private runSelfTest(): void {
    console.log('CCTEST cells=' + (this.cells.length === 121 ? 'PASS' : 'FAIL'));
    console.log('CCTEST tips=' + (this.tips.length === 6 && this.tips[0].length === 10 ? 'PASS' : 'FAIL'));
    console.log('CCTEST neighbors=' + (this.movesFor(this.tips[0][0]).length > 0 ? 'PASS' : 'FAIL'));
    const mvAi: number[] = this.chooseAiMove(1);
    const okAi: boolean = mvAi[0] >= 0 && mvAi[1] >= 0 && this.pieces[mvAi[0]] === 2;
    console.log('CCTEST aiMove=' + (okAi ? 'PASS' : 'FAIL'));
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.xs }) {
        ForEach(PLAYER_CHOICES, (n: number) => {
          Text(String(n) + ' ' + TG('人'))
            .fontSize(FontSize.xs)
            .fontColor(this.playerCount === n ? Accent.inkOn(Palette.primary) : this.theme.inkSoft)
            .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
            .backgroundColor(this.playerCount === n ? Palette.primary : this.theme.surfaceAlt)
            .borderRadius(Radius.full)
            .onClick(() => {
              Haptics.tap();
              this.playerCount = n;
              this.reset();
            })
        }, (n: number) => String(n))
        Text(this.msg).fontSize(FontSize.xs).fontColor(this.theme.ink)
          .layoutWeight(1).textAlign(TextAlign.End).maxLines(1)
      }
      .width('100%')

      Canvas(this.ctx)
        .width(this.boardSize).height(this.boardSize)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            this.tap(e.changedTouches[0].x, e.changedTouches[0].y);
          }
        })

      Text(this.over ? this.msg : TG('点自己的棋子，再点蓝点落子'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .width('100%').textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
