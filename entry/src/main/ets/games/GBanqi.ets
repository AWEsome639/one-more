/**
 * 暗棋 / Banqi —— 4×8 半盘象棋暗棋（2026-12-06，第 369 款）
 *
 * 规则（本实现锁定的版本，规则页同文）：
 *  · 4 列 × 8 行，32 枚象棋棋子全部背面朝下洗匀；红黑各 16：
 *    帥/將 1、士 2、象 2、車 2、馬 2、炮 2、兵/卒 5；
 *  · 先手先翻一枚，翻出的颜色即先手方；另一方执另一色；
 *  · 每回合三选一：① 翻一枚暗子（翻出即亮）；② 走自己一枚明子，上下左右一格到空格；
 *    ③ 吃相邻的对方明子；
 *  · 吃子等级：帥/將 > 士 > 象 > 車 > 馬 > 炮 > 兵/卒；兵/卒可吃帥/將，帥/將不能吃兵/卒；
 *  · 炮吃子特殊：必须沿直线隔恰好一个「炮架」（任意明子）跳过去吃，不能吃相邻子；
 *  · 暗子不能被吃（必须先翻）；把对方吃到 0 子即胜；连续 60 手无吃子为和局。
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

const W: number = 4;
const H: number = 8;
const RED: number = 1;
const BLK: number = 2;

/** 棋子编码：side*100 + rank；rank 1兵 2炮 3馬 4車 5象 6士 7將 */
function code(side: number, rank: number): number { return side * 100 + rank; }
function sideOf(p: number): number { return Math.floor(p / 100); }
function rankOf(p: number): number { return p % 100; }
function pieceName(p: number): string {
  const s: number = sideOf(p);
  const r: number = rankOf(p);
  if (s === RED) {
    const names: string[] = ['', '兵', '炮', '馬', '車', '象', '士', '帥'];
    return names[r];
  }
  const names: string[] = ['', '卒', '砲', '傌', '俥', '相', '仕', '將'];
  return names[r];
}

@Component
export struct GBanqi {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private hidden: boolean[] = [];
  private remoteApplying: boolean = false;
  private rngState: number = 0;
  @State private turn: number = 0;        // 0 = 还没定色；1 红；2 黑
  @State private mySide: number = 0;      // 玩家颜色（先手翻出）
  @State private selected: number = -1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tick: number = 0;

  private cell: number = 60;
  private startedAt: number = 0;
  private noCapture: number = 0;
  private aiTimer: number = -1;
  private testing: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    LanMatch.setSetupHandler((_s: number) => { this.reset(); });
    this.cell = Math.min((Bp.width - 36) / W, (Bp.height - 250) / H, 78);
    this.startedAt = Date.now();
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) {
      if (LanMatch.mySide() === undefined) { /* noop */ }
      if (LanMatch.mySide() === Side.HOST) {
        LanMatch.beginSetup(Date.now() % 900000 + 1000);
        this.reset();
      } else {
        LanMatch.requestSetup();
        this.msg = TG('等房主发牌…');
      }
    }
  }

  onRestart(): void { this.cancelAi(); this.startedAt = Date.now(); this.reset(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private rnd(): number {
    if (this.rngState === 0) { return Math.random(); }
    let x: number = this.rngState >>> 0;
    x = (x ^ (x << 13)) >>> 0;
    x = (x ^ (x >>> 17)) >>> 0;
    x = (x ^ (x << 5)) >>> 0;
    this.rngState = x === 0 ? 1 : x;
    return this.rngState / 4294967296;
  }

  private reset(): void {
    this.rngState = (LanMatch.isActive() && LanMatch.seedValue() > 0) ? (LanMatch.seedValue() >>> 0) : 0;
    const pool: number[] = [];
    for (let s = 1; s <= 2; s++) {
      const counts: number[] = [0, 5, 2, 2, 2, 2, 2, 1];
      for (let r = 1; r <= 7; r++) {
        for (let k = 0; k < counts[r]; k++) { pool.push(code(s, r)); }
      }
    }
    for (let i = pool.length - 1; i > 0; i--) {
      const j: number = Math.floor(this.rnd() * (i + 1));
      const tmp: number = pool[i]; pool[i] = pool[j]; pool[j] = tmp;
    }
    const b: number[] = [];
    const h: boolean[] = [];
    for (let i = 0; i < W * H; i++) { b.push(pool[i]); h.push(true); }
    this.cells = b; this.hidden = h;
    this.turn = 0; this.mySide = 0; this.selected = -1; this.over = false;
    this.noCapture = 0;
    this.msg = TG('先翻一枚定颜色');
    this.tick = this.tick + 1;
  }

  private idx(r: number, c: number): number { return r * W + c; }
  private rowOf(i: number): number { return Math.floor(i / W); }
  private colOf(i: number): number { return i % W; }
  private inb(r: number, c: number): boolean { return r >= 0 && r < H && c >= 0 && c < W; }

  private neighbor(i: number): number[] {
    const r: number = this.rowOf(i); const c: number = this.colOf(i);
    const out: number[] = [];
    if (this.inb(r - 1, c)) { out.push(this.idx(r - 1, c)); }
    if (this.inb(r + 1, c)) { out.push(this.idx(r + 1, c)); }
    if (this.inb(r, c - 1)) { out.push(this.idx(r, c - 1)); }
    if (this.inb(r, c + 1)) { out.push(this.idx(r, c + 1)); }
    return out;
  }

  /** 普通吃子（不含炮隔子） */
  private beats(att: number, def: number): boolean {
    const ar: number = rankOf(att);
    const dr: number = rankOf(def);
    if (ar === 1 && dr === 7) { return true; }
    if (ar === 7 && dr === 1) { return false; }
    return ar >= dr;
  }

  /** 炮：同排/同列，隔恰好一个明子，吃任意明子；不能吃相邻 */
  private cannonTargets(from: number, targets: number[]): void {
    const r: number = this.rowOf(from); const c: number = this.colOf(from);
    const dirs: number[][] = [[0, 1], [0, -1], [1, 0], [-1, 0]];
    for (let d = 0; d < 4; d++) {
      let rr: number = r + dirs[d][0]; let cc: number = c + dirs[d][1];
      let screen: number = 0;
      while (this.inb(rr, cc)) {
        const i: number = this.idx(rr, cc);
        if (this.cells[i] !== 0) {
          if (screen === 0) { screen = 1; }
          else {
            if (!this.hidden[i] && sideOf(this.cells[i]) !== sideOf(this.cells[from])) { targets.push(i); }
            screen = 2; // 之后的行不再算
            break;
          }
        }
        rr += dirs[d][0]; cc += dirs[d][1];
      }
    }
  }

  private canCapture(from: number, to: number): boolean {
    if (this.hidden[to] || this.cells[to] === 0) { return false; }
    if (sideOf(this.cells[from]) === sideOf(this.cells[to])) { return false; }
    if (rankOf(this.cells[from]) === 2) {
      const ts: number[] = [];
      this.cannonTargets(from, ts);
      return ts.indexOf(to) >= 0;
    }
    const adjacent: boolean = this.neighbor(from).indexOf(to) >= 0;
    if (!adjacent) { return false; }
    return this.beats(this.cells[from], this.cells[to]);
  }

  /** 收到对方动作：f,i / m,from,to / c,from,to */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 3) { return; }
    const seg: string[] = d.split(',');
    const op: string = seg[0];
    this.remoteApplying = true;
    if (op === 'f' && seg.length >= 2) {
      const i: number = Number.parseInt(seg[1], 10);
      if (!isNaN(i) && i >= 0 && i < this.cells.length && this.hidden[i]) {
        const h: boolean[] = this.hidden.slice();
        h[i] = false;
        this.hidden = h;
        const col: number = sideOf(this.cells[i]);
        if (this.turn === 0) {
          this.mySide = col === RED ? BLK : RED;
          this.turn = col;
          this.msg = TG('对手已定色');
        } else {
          this.turn = this.mySide;
        }
        this.tick = this.tick + 1;
      }
    } else if ((op === 'm' || op === 'c') && seg.length >= 3) {
      const f: number = Number.parseInt(seg[1], 10);
      const to: number = Number.parseInt(seg[2], 10);
      if (!isNaN(f) && !isNaN(to)) {
        this.cells[to] = this.cells[f];
        this.cells[f] = 0;
        this.selected = -1;
        if (op === 'c') { this.noCapture = 0; } else { this.noCapture = this.noCapture + 1; }
        this.turn = this.mySide;
        this.tick = this.tick + 1;
      }
    }
    this.remoteApplying = false;
    this.draw();
  }

  private runLanTest(): void {
    LanMatch.begin(false, (_d: string) => {}, 'banqi');
    LanMatch.beginSetup(424242);
    this.reset();
    this.remoteApplying = true;
    this.applyRemote('f,0');
    this.remoteApplying = false;
    const ok: boolean = this.hidden[0] === false && this.mySide !== 0 && this.turn !== 0 && this.over === false;
    LanMatch.end();
    console.log('BQLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.rngState = 0;
    this.reset();
  }

  private flip(i: number): void {
    if (LanMatch.isPaused()) { return; }
    if (!this.hidden[i]) { return; }
    if (LanMatch.isActive() && !this.remoteApplying) { LanMatch.record('f,' + String(i)); }
    this.hidden[i] = false;
    const p: number = this.cells[i];
    if (this.turn === 0) {
      this.mySide = sideOf(p);
      this.turn = sideOf(p);
      this.msg = this.mySide === RED ? TG('你执红，继续') : TG('你执黑，继续');
      this.draw();
      this.endTurn(true);
      return;
    }
    this.hidden = this.hidden.slice();
    this.msg = TG('翻开') + pieceName(p);
    this.tick++;
    this.endTurn(false);
  }

  private moveTo(from: number, to: number): void {
    if (LanMatch.isActive() && !this.remoteApplying) { LanMatch.record('m,' + String(from) + ',' + String(to)); }
    this.cells[to] = this.cells[from];
    this.cells[from] = 0;
    const wasCapture: boolean = this.wasCapture;
    if (!wasCapture) { this.noCapture++; } else { this.noCapture = 0; }
    this.selected = -1;
    this.tick++;
    this.endTurn(false);
  }

  private wasCapture: boolean = false;

  private tryCapture(from: number, to: number): boolean {
    if (!this.canCapture(from, to)) { return false; }
    if (LanMatch.isActive() && !this.remoteApplying) { LanMatch.record('c,' + String(from) + ',' + String(to)); }
    this.cells[to] = this.cells[from];
    this.cells[from] = 0;
    this.selected = -1;
    this.noCapture = 0;
    this.wasCapture = true;
    this.tick++;
    this.msg = TG('吃掉') + pieceName(this.cells[to]);
    this.checkNoPieces();
    if (!this.over) { this.endTurn(false); }
    return true;
  }

  private countSide(s: number): number {
    let n: number = 0;
    for (let i = 0; i < this.cells.length; i++) { if (this.cells[i] !== 0 && sideOf(this.cells[i]) === s) { n++; } }
    return n;
  }

  private checkNoPieces(): void {
    if (this.countSide(3 - this.turn) === 0) {
      this.finish(this.turn, TG('对方无子'));
    }
  }

  private endTurn(keepTurn: boolean): void {
    if (this.over) { return; }
    this.wasCapture = false;
    if (this.noCapture >= 60) { this.finish(0, TG('六十手无吃子，和局')); return; }
    if (!keepTurn) { this.turn = this.turn === RED ? BLK : RED; }
    this.msg = this.turn === this.mySide ? TG('轮到你') : TG('AI 思考中…');
    this.tick++;
    this.draw();
    if (!this.over && this.turn !== this.mySide && !LanMatch.isActive()) { this.scheduleAi(); }
  }

  private finish(winner: number, why: string): void {
    this.over = true;
    this.msg = why;
    this.tick++;
    this.draw();
    const r: GameResult = {
      gameId: 'banqi', solved: winner === this.mySide,
      score: this.countSide(this.mySide) * 40 + (winner === this.mySide ? 300 : (winner === 0 ? 120 : 0)),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(r);
  }

  private tap(i: number): void {
    if (this.over) { return; }
    if (this.turn !== this.mySide && this.turn !== 0) { return; }
    if (this.hidden[i]) {
      if (this.turn === 0 || this.turn === this.mySide) { Haptics.tap(); this.flip(i); }
      return;
    }
    if (this.cells[i] !== 0 && sideOf(this.cells[i]) === this.mySide) {
      this.selected = i;
      this.msg = TG('点相邻空格或可吃的子');
      this.tick++;
      this.draw();
      return;
    }
    if (this.selected >= 0) {
      if (this.cells[i] === 0 && this.neighbor(this.selected).indexOf(i) >= 0) {
        Haptics.tap();
        this.moveTo(this.selected, i);
        return;
      }
      if (this.cells[i] !== 0 && this.tryCapture(this.selected, i)) { Haptics.tap(); return; }
      this.msg = TG('这一步不合法');
      this.tick++;
    }
  }

  // ── AI ──
  private scheduleAi(): void {
    this.cancelAi();
    this.aiTimer = setTimeout(() => {
      this.aiTimer = -1;
      if (this.over || this.turn === this.mySide) { return; }
      this.aiMove();
    }, 450);
  }

  /** 一步的「为什么」：吃大子 / 吃子 / 翻子 / 调子（纯函数） */
  private whyBanqi(code: number): string {
    if (code === 1) { return TG('吃大子'); }
    if (code === 2) { return TG('吃子'); }
    if (code === 3) { return TG('翻子'); }
    return TG('调子');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyBanqi(1) === TG('吃大子');
    const b: boolean = this.whyBanqi(2) === TG('吃子');
    const c: boolean = this.whyBanqi(3) === TG('翻子');
    const d: boolean = this.whyBanqi(4) === TG('调子');
    console.info('BANQIWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    const ai: number = this.turn;
    let best: number[] = [-1, -1]; // [from,to]; from=-1 → flip
    let bestSc: number = -1e9;
    const diff: number = GameDiff.of('banqi');
    // 吃子候选
    for (let i = 0; i < this.cells.length; i++) {
      if (this.cells[i] === 0 || this.hidden[i] || sideOf(this.cells[i]) !== ai) { continue; }
      for (let j = 0; j < this.cells.length; j++) {
        if (i === j) { continue; }
        if (this.canCapture(i, j)) {
          const sc: number = 100 + rankOf(this.cells[j]) * 5;
          if (sc > bestSc) { bestSc = sc; best = [i, j]; }
        }
      }
    }
    if (diff === 0) {
      bestSc = -1e9;
    }
    if (best[0] < 0) {
      // 走子或翻子
      for (let i = 0; i < this.cells.length; i++) {
        if (this.hidden[i]) {
          const sc: number = diff === 0 ? Math.random() * 10 : 5 + Math.random() * 3;
          if (sc > bestSc) { bestSc = sc; best = [-1, i]; }
          continue;
        }
        if (this.cells[i] === 0 || sideOf(this.cells[i]) !== ai) { continue; }
        const nb: number[] = this.neighbor(i);
        for (let k = 0; k < nb.length; k++) {
          if (this.cells[nb[k]] === 0) {
            const sc: number = diff === 0 ? Math.random() * 10 : 8 + (rankOf(this.cells[i]) <= 2 ? 3 : 0);
            if (sc > bestSc) { bestSc = sc; best = [i, nb[k]]; }
          }
        }
      }
    }
    if (best[0] < 0 && best[1] < 0) { this.finish(this.mySide, TG('AI 无子可动')); return; }
    if (best[0] < 0) {
      this.flip(best[1]);
      if (!this.over) { this.msg = TG('AI：') + this.whyBanqi(3); }
      return;
    }
    if (this.cells[best[1]] !== 0) {
      const big: boolean = rankOf(this.cells[best[1]]) >= 5;
      this.tryCapture(best[0], best[1]);
      if (!this.over) { this.msg = TG('AI：') + this.whyBanqi(big ? 1 : 2); }
    } else {
      this.moveTo(best[0], best[1]);
      if (!this.over) { this.msg = TG('AI：') + this.whyBanqi(4); }
    }
  }

  // ── 自测 ──
  private runSelfTest(): void {
    let ok: boolean = true;
    this.testing = true;
    // 子力数量
    this.reset();
    if (this.countSide(RED) !== 16 || this.countSide(BLK) !== 16) { ok = false; }
    for (let i = 0; i < 32; i++) { if (!this.hidden[i]) { ok = false; } }
    // 等级
    if (!this.beats(code(RED, 1), code(BLK, 7))) { ok = false; }   // 兵吃將
    if (this.beats(code(RED, 7), code(BLK, 1))) { ok = false; }    // 將不能吃兵
    if (!this.beats(code(RED, 4), code(BLK, 3))) { ok = false; }   // 車吃馬
    // 炮隔子
    this.reset();
    this.cells[5] = code(RED, 2); this.hidden[5] = false;  // 炮
    this.cells[6] = code(BLK, 1); this.hidden[6] = false;  // 炮架
    this.cells[7] = code(BLK, 7); this.hidden[7] = false;  // 目标
    if (!this.canCapture(5, 7)) { ok = false; }
    if (this.canCapture(5, 6)) { ok = false; }             // 不能吃相邻
    // 炮不能隔两个
    this.cells[4] = code(BLK, 1); this.hidden[4] = false;
    if (this.canCapture(4, 7)) { ok = false; }
    // 暗子不可吃
    this.reset();
    this.cells[0] = code(RED, 4); this.hidden[0] = false;
    this.cells[1] = code(BLK, 1); this.hidden[1] = true;
    if (this.canCapture(0, 1)) { ok = false; }
    // 无子判胜
    this.reset();
    for (let i = 0; i < 32; i++) { this.cells[i] = 0; }
    this.turn = RED; this.mySide = RED;
    this.cells[0] = code(RED, 7); this.hidden[0] = false;
    this.checkNoPieces();
    if (!this.over) { ok = false; }
    this.testing = false;
    this.reset();
    console.log('BANQITEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const sk = Skin.def();
    ctx.clearRect(0, 0, this.cell * W, this.cell * H);
    for (let i = 0; i < W * H; i++) {
      const r: number = this.rowOf(i); const c: number = this.colOf(i);
      const x: number = c * this.cell; const y: number = r * this.cell;
      ctx.fillStyle = (r + c) % 2 === 0 ? sk.boardLight : sk.boardDark;
      ctx.fillRect(x, y, this.cell, this.cell);
      const p: number = this.cells[i];
      if (p === 0) { continue; }
      if (this.hidden[i]) {
        ctx.beginPath();
        ctx.arc(x + this.cell / 2, y + this.cell / 2, this.cell * 0.34, 0, Math.PI * 2);
        ctx.fillStyle = sk.pieceBlack;
        ctx.fill();
        ctx.strokeStyle = sk.line;
        ctx.lineWidth = 2;
        ctx.stroke();
        continue;
      }
      const rad: number = this.cell * 0.4;
      ctx.beginPath();
      ctx.arc(x + this.cell / 2, y + this.cell / 2, rad, 0, Math.PI * 2);
      ctx.fillStyle = sideOf(p) === RED ? Palette.rose : Palette.primary;
      ctx.fill();
      if (this.selected === i) {
        ctx.strokeStyle = Accent.inkOn(Palette.primary);
        ctx.lineWidth = 3;
        ctx.stroke();
      }
      ctx.fillStyle = '#FFFFFF';
      ctx.font = Math.floor(this.cell * 0.42) + 'px sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(pieceName(p), x + this.cell / 2, y + this.cell / 2 + 1);
    }
  }

  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  build() {
    Column({ space: Space.sm }) {
      Text(TG('暗棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkColor(this.theme.ink))
      Text(this.msg).fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
      Text(TG('你') + ' ' + String(this.countSide(this.mySide === 0 ? RED : this.mySide)) +
        '  ·  ' + TG('AI') + ' ' + String(this.countSide(this.mySide === 0 ? BLK : 3 - this.mySide)))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
      Canvas(this.ctx)
        .width(this.cell * W).height(this.cell * H)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            const c: number = Math.floor(e.changedTouches[0].x / this.cell);
            const r: number = Math.floor(e.changedTouches[0].y / this.cell);
            if (this.inb(r, c)) { this.tap(this.idx(r, c)); }
          }
        })
      if (this.over) {
        Text(TG('再来一局')).fontSize(FontSize.xs).fontColor(Accent.inkOn(Palette.primary))
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(Palette.primary).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      Text(TG('先翻定色；兵吃將，炮隔一子吃；吃光对方胜')).fontSize(FontSize.xxs)
        .fontColor(Skin.inkSoftColor(this.theme.inkSoft)).textAlign(TextAlign.Center)
    }
    .width('100%').height('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
