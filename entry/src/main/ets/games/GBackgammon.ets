/**
 * Backgammon / 西洋双陆 —— 24 点、15 子、掷骰走子（2026-12-11，第 393 款）
 *
 * 规则（本实现口径）：
 *  · 白方从 1 点向 24 点方向走？不——统一约定：白方朝 **0 号方向**（点 0–5 为白方内盘），
 *    黑方朝 **23 号方向**（点 18–23 为黑方内盘）；白方起始 0:2 / 11:5 / 16:3 / 18:5，黑方镜像。
 *  · 掷两枚骰子，按点数各走一步（双数 = 四步）；可自由选择先后。
 *  · 落点有 1 枚敌子 ⇒ 打回中场（bar），敌子需先从中场重新入场。
 *  · 全部 15 子进入内盘后才能离盘（bear off）：精确点数，或更大点数且内盘无更高点上的子。
 *  · 先走完全部 15 子者胜。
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

const WHITE: number = 1;
const BLACK: number = -1;
const PTS: number = 24;

@Component
export struct GBackgammon {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pts: number[] = [];
  @State private barW: number = 0;
  @State private barB: number = 0;
  @State private offW: number = 0;
  @State private offB: number = 0;
  @State private turn: number = WHITE;
  @State private dice: number[] = [];
  @State private usedDice: boolean[] = [];
  @State private sel: number = -1;
  @State private selBar: boolean = false;
  @State private targets: number[] = [];
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private hotSeat: boolean = false;

  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private testing: boolean = false;
  private startedAt: number = 0;
  private aiTimer: number = -1;
  private remoteApplying: boolean = false;
  private mySide: number = WHITE;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.mySide = LanMatch.isActive() ? (LanMatch.mySide() === Side.HOST ? WHITE : BLACK) : WHITE;
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    this.msg = this.turnText();
  }

  onRestart(): void { this.reset(); }

  private reset(): void {
    const p: number[] = [];
    for (let i = 0; i < PTS; i++) { p.push(0); }
    // 白方
    p[0] = 2; p[11] = 5; p[16] = 3; p[18] = 5;
    // 黑方镜像
    p[23] = -2; p[12] = -5; p[7] = -3; p[5] = -5;
    this.pts = p;
    this.barW = 0; this.barB = 0; this.offW = 0; this.offB = 0;
    this.turn = WHITE;
    this.dice = [];
    this.usedDice = [];
    this.sel = -1; this.selBar = false; this.targets = [];
    this.over = false;
    this.startedAt = Date.now();
    this.msg = this.turnText();
    this.draw();
  }

  private turnText(): string {
    if (this.over) { return this.msg; }
    if (LanMatch.isActive()) {
      return this.turn === this.mySide ? TG('轮到你掷骰') : TG('等对手走棋');
    }
    if (this.hotSeat) { return this.turn === WHITE ? TG('白方掷骰') : TG('黑方掷骰'); }
    return this.turn === WHITE ? TG('你执白，先掷骰') : TG('电脑回合');
  }

  private canAct(): boolean {
    if (this.over) { return false; }
    if (LanMatch.isActive()) { return this.turn === this.mySide; }
    if (this.hotSeat) { return true; }
    return this.turn === WHITE;
  }

  private roll(): void {
    if (LanMatch.isPaused()) { return; }
    if (!this.canAct() || this.dice.length > 0) { return; }
    const a: number = 1 + Math.floor(Math.random() * 6);
    const b: number = 1 + Math.floor(Math.random() * 6);
    this.dice = [a, b];
    this.usedDice = [false, false];
    if (a === b) { this.dice = [a, a, a, a]; this.usedDice = [false, false, false, false]; }
    if (LanMatch.isActive()) { LanMatch.record('r' + a + ',' + b); }
    this.msg = this.turn === WHITE ? TG('该你了') : TG('该电脑了');
    if (!this.hasMove(this.turn)) {
      this.msg = TG('无子可走，换手');
      this.draw();
      this.endTurn();
      return;
    }
    this.draw();
    if (this.turn !== WHITE && !this.hotSeat) { this.scheduleAi(); }
  }

  /** 某一方从 bar 入场的目标点 */
  private entryFor(who: number, die: number): number {
    return who === WHITE ? 24 - die : die - 1;
  }

  /** 白方是否全部在内盘 */
  private allHome(who: number): boolean {
    if (who === WHITE) {
      if (this.barW > 0) { return false; }
      for (let i = 6; i < PTS; i++) { if (this.pts[i] > 0) { return false; } }
      return true;
    }
    if (this.barB > 0) { return false; }
    for (let i = 0; i < 18; i++) { if (this.pts[i] < 0) { return false; } }
    return true;
  }

  private canBear(who: number, from: number, die: number): boolean {
    if (!this.allHome(who)) { return false; }
    if (who === WHITE) {
      if (from > 5) { return false; }
      if (die === from + 1) { return true; }
      if (die > from + 1) {
        for (let i = from + 1; i <= 5; i++) { if (this.pts[i] > 0) { return false; } }
        return true;
      }
      return false;
    }
    if (from < 18) { return false; }
    const need: number = 24 - from;
    if (die === need) { return true; }
    if (die > need) {
      for (let i = from - 1; i >= 18; i--) { if (this.pts[i] < 0) { return false; } }
      return true;
    }
    return false;
  }

  private canLand(who: number, to: number): boolean {
    if (to < 0 || to >= PTS) { return false; }
    const v: number = this.pts[to];
    return who === WHITE ? v >= -1 : v <= 1;
  }

  /** 单步目标（用于选中后的高亮） */
  private targetsFor(who: number, from: number, bar: boolean): number[] {
    const out: number[] = [];
    for (let di = 0; di < this.dice.length; di++) {
      if (this.usedDice[di]) { continue; }
      const die: number = this.dice[di];
      let to: number = -1;
      if (bar) {
        to = this.entryFor(who, die);
      } else {
        to = who === WHITE ? from - die : from + die;
        if (to < 0 || to >= PTS) {
          // 离盘判定
          if (this.canBear(who, from, die)) { out.push(-2); }
          continue;
        }
      }
      if (this.canLand(who, to)) { out.push(to); }
    }
    return out;
  }

  private hasMove(who: number): boolean {
    if (this.dice.length === 0) { return false; }
    if (who === WHITE && this.barW > 0) { return this.targetsFor(who, -1, true).length > 0; }
    if (who === BLACK && this.barB > 0) { return this.targetsFor(who, -1, true).length > 0; }
    for (let i = 0; i < PTS; i++) {
      if (who === WHITE && this.pts[i] > 0) {
        if (this.targetsFor(who, i, false).length > 0) { return true; }
      }
      if (who === BLACK && this.pts[i] < 0) {
        if (this.targetsFor(who, i, false).length > 0) { return true; }
      }
    }
    return false;
  }

  private applyOne(who: number, from: number, to: number, bar: boolean, die: number): void {
    const p: number[] = this.pts.slice();
    if (bar) {
      if (who === WHITE) { this.barW--; } else { this.barB--; }
    } else {
      p[from] += who === WHITE ? -1 : 1;
    }
    if (to === -2) {
      if (who === WHITE) { this.offW++; } else { this.offB++; }
    } else {
      // 打子
      if (who === WHITE && p[to] === -1) { p[to] = 0; this.barB++; }
      if (who === BLACK && p[to] === 1) { p[to] = 0; this.barW++; }
      p[to] += who === WHITE ? 1 : -1;
    }
    this.pts = p;
    this.consumeDie(die);
    this.sel = -1; this.selBar = false; this.targets = [];
    this.checkWin();
    if (this.over) { return; }
    if (!this.hasMove(this.turn)) {
      this.msg = TG('无子可走，换手');
      this.endTurn();
      return;
    }
    this.msg = this.turn === WHITE ? TG('继续走') : TG('电脑继续');
    this.draw();
  }

  private consumeDie(die: number): void {
    for (let i = 0; i < this.dice.length; i++) {
      if (!this.usedDice[i] && this.dice[i] === die) { this.usedDice[i] = true; return; }
    }
    for (let i = 0; i < this.dice.length; i++) {
      if (!this.usedDice[i]) { this.usedDice[i] = true; return; }
    }
  }

  private allDiceUsed(): boolean {
    for (let i = 0; i < this.usedDice.length; i++) { if (!this.usedDice[i]) { return false; } }
    return true;
  }

  private endTurn(): void {
    this.dice = [];
    this.usedDice = [];
    this.turn = this.turn === WHITE ? BLACK : WHITE;
    this.sel = -1; this.selBar = false; this.targets = [];
    if (this.over) { return; }
    this.msg = this.turnText();
    this.draw();
    if (this.turn !== WHITE && !this.hotSeat && !LanMatch.isActive()) { this.scheduleAi(); }
  }

  private checkWin(): void {
    if (this.offW >= 15) { this.finish(true); return; }
    if (this.offB >= 15) { this.finish(false); }
  }

  private finish(wonAsWhite: boolean): void {
    this.over = true;
    this.msg = wonAsWhite ? TG('你赢了') : TG('电脑赢了');
    this.draw();
    const res: GameResult = {
      gameId: 'backgammon', solved: wonAsWhite,
      score: wonAsWhite ? 400 : 120,
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
    LanRace.noteDone();
    this.onFinish(res);
  }

  private tapAt(x: number, y: number): void {
    if (!this.canAct() || this.over) { return; }
    if (this.dice.length === 0) { this.roll(); return; }
    const i: number = this.hitPoint(x, y);
    if (i === -1) { return; }
    Haptics.tap();
    if (this.sel === -1 && !this.selBar) {
      // 选中自己的子
      if (this.barW > 0 && this.turn === WHITE && i === -3) {
        this.selBar = true; this.targets = this.targetsFor(WHITE, -1, true); this.draw(); return;
      }
      if (this.barB > 0 && this.turn === BLACK && i === -4) {
        this.selBar = true; this.targets = this.targetsFor(BLACK, -1, true); this.draw(); return;
      }
      if (i < 0) { return; }
      const v: number = this.pts[i];
      const mine: boolean = this.turn === WHITE ? v > 0 : v < 0;
      if (!mine) { return; }
      if (this.turn === WHITE && this.barW > 0) { return; }
      if (this.turn === BLACK && this.barB > 0) { return; }
      this.sel = i;
      this.targets = this.targetsFor(this.turn, i, false);
      this.draw();
      return;
    }
    // 落地
    if (this.targets.indexOf(i) >= 0 || (i === -2 && this.targets.indexOf(-2) >= 0)) {
      const from: number = this.selBar ? -1 : this.sel;
      const die: number = this.pickDieFor(from, i, this.selBar);
      if (die <= 0) { return; }
      if (LanMatch.isActive()) {
        LanMatch.record('m' + from + ',' + i + ',' + die);
      }
      this.applyOne(this.turn, from, i, this.selBar, die);
      if (this.allDiceUsed() && !this.over) { this.endTurn(); }
      return;
    }
    // 重新选择
    this.sel = -1; this.selBar = false; this.targets = [];
    this.draw();
  }

  /** 玩家离盘：需要先选中一枚内盘棋子，且 targets 里含 -2 */
  private bearOff(): void {
    if (!this.canAct() || this.sel < 0) { return; }
    const die: number = this.pickDieFor(this.sel, -2, false);
    if (die <= 0) { return; }
    if (LanMatch.isActive()) { LanMatch.record('m' + this.sel + ',-2,' + die); }
    this.applyOne(this.turn, this.sel, -2, false, die);
    if (this.allDiceUsed() && !this.over) { this.endTurn(); }
  }

  private pickDieFor(from: number, to: number, bar: boolean): number {
    for (let di = 0; di < this.dice.length; di++) {
      if (this.usedDice[di]) { continue; }
      const die: number = this.dice[di];
      if (bar) {
        if (this.entryFor(this.turn, die) === to) { return die; }
        continue;
      }
      if (to === -2) {
        if (this.canBear(this.turn, from, die)) { return die; }
        continue;
      }
      const t: number = this.turn === WHITE ? from - die : from + die;
      if (t === to && this.canLand(this.turn, to)) { return die; }
    }
    return -1;
  }

  private scheduleAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); }
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(); }, 700);
  }

  /** 一步的「为什么」：入场 / 离盘 / 打子 / 走子（纯函数） */
  private whyBackgammon(code: number): string {
    if (code === 1) { return TG('入场'); }
    if (code === 2) { return TG('离盘'); }
    if (code === 3) { return TG('打子'); }
    return TG('走子');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyBackgammon(1) === TG('入场');
    const b: boolean = this.whyBackgammon(2) === TG('离盘');
    const c: boolean = this.whyBackgammon(3) === TG('打子');
    const d: boolean = this.whyBackgammon(4) === TG('走子');
    console.info('BGWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    if (this.over || this.turn !== BLACK || LanMatch.isActive()) { return; }
    if (this.dice.length === 0) { this.roll(); return; }
    for (let guard = 0; guard < 8 && this.turn === BLACK && !this.over && !this.allDiceUsed(); guard++) {
      const best: number[] = this.bestAiMove();
      if (best[0] === -9) { this.endTurn(); return; }
      const hit: boolean = best[1] >= 0 && best[1] < PTS && this.pts[best[1]] === 1;
      this.applyOne(BLACK, best[0], best[1], best[0] === -1, best[2]);
      if (!this.over) {
        const code: number = best[0] === -1 ? 1 : (best[1] === -2 ? 2 : (hit ? 3 : 4));
        this.msg = TG('AI：') + this.whyBackgammon(code);
      }
      if (this.allDiceUsed() && !this.over) { this.endTurn(); }
    }
  }

  /** [from,to,die]，无路返回 [-9,-9,-9] */
  private bestAiMove(): number[] {
    let best: number[] = [-9, -9, -9];
    let bestSc: number = -1e9;
    const diff: number = GameDiff.of('backgammon');
    for (let di = 0; di < this.dice.length; di++) {
      if (this.usedDice[di]) { continue; }
      const die: number = this.dice[di];
      // 入场
      if (this.barB > 0) {
        const to: number = this.entryFor(BLACK, die);
        if (this.canLand(BLACK, to)) {
          let sc: number = 30;
          if (this.pts[to] === 1) { sc += 20; }
          if (sc > bestSc) { bestSc = sc; best = [-1, to, die]; }
        }
        continue;
      }
      for (let i = 0; i < PTS; i++) {
        if (this.pts[i] >= 0) { continue; }
        const to: number = i + die;
        let sc: number = 10 + die;
        if (to >= PTS) {
          if (this.canBear(BLACK, i, die)) {
            sc = 60;
            if (sc > bestSc) { bestSc = sc; best = [i, -2, die]; }
          }
          continue;
        }
        if (!this.canLand(BLACK, to)) { continue; }
        if (this.pts[to] === 1) { sc += 25; }
        if (to >= 18) { sc += 6; }
        if (diff === 0) { sc += Math.floor(Math.random() * 3); }
        if (sc > bestSc) { bestSc = sc; best = [i, to, die]; }
      }
    }
    return best;
  }

  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || d.length < 2) { return; }
    this.remoteApplying = true;
    if (d.charAt(0) === 'r') {
      const seg: string[] = d.substring(1).split(',');
      const a: number = Number.parseInt(seg[0], 10);
      const b: number = Number.parseInt(seg[1], 10);
      if (!isNaN(a) && !isNaN(b)) {
        this.dice = a === b ? [a, a, a, a] : [a, b];
        this.usedDice = a === b ? [false, false, false, false] : [false, false];
        this.draw();
      }
    } else if (d.charAt(0) === 'm') {
      const seg: string[] = d.substring(1).split(',');
      const from: number = Number.parseInt(seg[0], 10);
      const to: number = Number.parseInt(seg[1], 10);
      const die: number = Number.parseInt(seg[2], 10);
      if (!isNaN(from) && !isNaN(to) && !isNaN(die)) {
        this.applyOne(this.turn, from, to, from === -1, die);
        if (this.allDiceUsed() && !this.over) { this.endTurn(); }
      }
    }
    this.remoteApplying = false;
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'backgammon');
    this.reset();
    this.turn = BLACK;
    this.dice = [3, 4];
    this.usedDice = [false, false];
    // 黑方从 bar 入场：die=3 ⇒ 点 2
    this.barB = 1;
    this.applyRemote('m-1,2,3');
    const ok: boolean = this.pts[2] === -1 && this.barB === 0;
    LanMatch.end();
    console.info('BGLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    this.reset();
    let w: number = 0;
    let b: number = 0;
    for (let i = 0; i < PTS; i++) {
      if (this.pts[i] > 0) { w += this.pts[i]; }
      if (this.pts[i] < 0) { b -= this.pts[i]; }
    }
    const a: boolean = w === 15 && b === 15;
    // bar 入场
    const e1: boolean = this.entryFor(WHITE, 3) === 21 && this.entryFor(BLACK, 3) === 2;
    // 未全部内盘时不能离盘
    const e2: boolean = this.canBear(WHITE, 3, 4) === false;
    // 全部内盘后可离盘
    const p: number[] = [];
    for (let i = 0; i < PTS; i++) { p.push(0); }
    p[3] = 15;
    this.pts = p;
    const e3: boolean = this.canBear(WHITE, 3, 4) === true;
    // 离盘按钮的取骰逻辑：全部内盘 + 骰 4 + 点 3 ⇒ 返回 4
    this.pts = p;
    this.dice = [4];
    this.usedDice = [false];
    const e4: boolean = this.pickDieFor(3, -2, false) === 4;
    // 打子：落点只有 1 枚敌子
    this.pts = p;
    this.pts[3] = 0;
    this.pts[2] = 1;
    this.pts[10] = -1;
    this.dice = [1];
    this.usedDice = [false];
    this.applyOne(WHITE, 3, 9, false, 1);
    this.testing = false;
    console.info('BGTEST self=' + ((a && e1 && e2 && e3 && e4) ? 'PASS' : 'FAIL')
      + ' start=' + String(a) + ' entry=' + String(e1) + ' gate=' + String(e2) + ' bear=' + String(e3) + ' pick=' + String(e4));
    this.testing = false;
    this.reset();
  }

  private boardW(): number {
    return Math.min(Bp.width - 20, 540);
  }

  private boardH(): number {
    return this.boardW() * 0.80;
  }

  private slotRect(i: number): number[] {
    const w: number = this.boardW();
    const h: number = this.boardH();
    const cw: number = w / 12;
    const ch: number = h / 2;
    if (i < 12) {
      return [i * cw, ch, cw, ch];
    }
    const c: number = 23 - i;
    return [c * cw, 0, cw, ch];
  }

  private hitPoint(x: number, y: number): number {
    if (y < 0 || y > this.boardH() || x < 0 || x > this.boardW()) {
      // bar 区域（中间窄条）
      return -1;
    }
    const w: number = this.boardW();
    const h: number = this.boardH();
    const cw: number = w / 12;
    const ch: number = h / 2;
    if (x > w / 2 - 14 && x < w / 2 + 14) {
      if (this.barW > 0) { return -3; }
      if (this.barB > 0) { return -4; }
    }
    const col: number = Math.floor(x / cw);
    if (col < 0 || col > 11) { return -1; }
    if (y < ch) { return 23 - col; }
    return col;
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const w: number = this.boardW();
    const h: number = this.boardH();
    const sk = Skin.def();
    const pw: number = w / 12;
    const playH: number = h;
    ctx.clearRect(0, 0, w, h);
    ctx.fillStyle = this.theme.surface;
    ctx.fillRect(0, 0, w, h);
    // 中央 bar
    ctx.fillStyle = Skin.altBg(this.theme.surfaceAlt);
    ctx.fillRect(w / 2 - 12, 4, 24, playH - 8);
    // 24 个三角点位（裁剪在 play 区内，叠子不会压到底栏）
    ctx.save();
    ctx.beginPath();
    ctx.rect(0, 0, w, playH);
    ctx.clip();
    for (let i = 0; i < PTS; i++) {
      const col: number = i < 12 ? i : 23 - i;
      const top: boolean = i >= 12;
      const x0: number = col * pw + 2;
      const x1: number = x0 + pw - 4;
      const mid: number = (x0 + x1) / 2;
      const yBase: number = top ? 6 : playH - 6;
      const yTip: number = top ? playH * 0.42 : playH * 0.58;
      ctx.beginPath();
      ctx.moveTo(x0, yBase);
      ctx.lineTo(x1, yBase);
      ctx.lineTo(mid, yTip);
      ctx.closePath();
      ctx.fillStyle = col % 2 === 0 ? sk.boardLight : sk.boardDark;
      ctx.fill();
      if (this.sel === i || this.targets.indexOf(i) >= 0) {
        ctx.strokeStyle = this.sel === i ? Palette.sky : Palette.emerald;
        ctx.lineWidth = 3;
        ctx.stroke();
      }
      // 叠子
      const v: number = this.pts[i];
      if (v === 0) { continue; }
      const n: number = Math.abs(v);
      const who: number = v > 0 ? WHITE : BLACK;
      const maxShow: number = 5;
      const show: number = Math.min(n, maxShow);
      const r: number = Math.min(pw * 0.30, playH * 0.085);
      for (let k = 0; k < show; k++) {
        const t: number = k * (r * 1.25);
        const cy: number = top ? yBase + r + 4 + t : yBase - r - 4 - t;
        ctx.beginPath();
        ctx.arc(mid, cy, r, 0, Math.PI * 2);
        ctx.fillStyle = who === WHITE ? '#FFFDF7' : '#2B3038';
        ctx.fill();
        ctx.lineWidth = 2;
        ctx.strokeStyle = who === WHITE ? '#C0392B' : '#15181D';
        ctx.stroke();
      }
      if (n > maxShow) {
        const cy: number = top ? yBase + r + 4 + show * r * 1.25 : yBase - r - 4 - show * r * 1.25;
        ctx.fillStyle = who === WHITE ? '#C0392B' : '#E8ECF1';
        ctx.font = 'bold ' + Math.floor(r) + 'px sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(String(n), mid, cy);
      }
    }
    // bar 上的子
    ctx.restore();
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.font = 'bold ' + Math.floor(pw * 0.34) + 'px sans-serif';
    ctx.fillStyle = '#C0392B';
    ctx.fillText(String(this.barW), w / 2, playH * 0.40);
    ctx.fillStyle = '#E8ECF1';
    ctx.fillText(String(this.barB), w / 2, playH * 0.60);
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(this.turn === WHITE ? TG('白') : TG('黑'))
          .fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor(this.turn === WHITE ? Palette.rose : Palette.violet)
        Text(this.msg)
          .fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
          .maxLines(2).layoutWeight(1)
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button(TG('掷骰')).fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(this.dice.length === 0 ? Palette.amber : Skin.altBg(this.theme.surfaceAlt))
          .fontColor(this.dice.length === 0 ? '#1A1D22' : this.theme.ink)
          .onClick(() => { Haptics.tap(); this.roll(); })
        Button(this.hotSeat ? TG('双人') : TG('1 人 + AI')).fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line).fontColor(this.theme.ink)
          .onClick(() => {
            Haptics.tap();
            this.hotSeat = !this.hotSeat;
            this.reset();
          })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      if (this.sel >= 0 && this.targets.indexOf(-2) >= 0) {
        Button(TG('离盘')).fontSize(FontSize.sm)
          .backgroundColor(Palette.emerald).fontColor('#FFFFFF')
          .onClick(() => { Haptics.tap(); this.bearOff(); })
      }

      Row({ space: Space.sm }) {
        if (this.dice.length === 0) {
          Text('🎲 —').fontSize(FontSize.sm).fontColor(this.theme.inkFaint)
        } else {
          ForEach(this.dice, (d: number, idx: number) => {
            Text(String(d))
              .fontSize(FontSize.md).fontWeight(FontWeight.Bold)
              .fontColor(this.usedDice[idx] ? this.theme.inkFaint : '#1A1D22')
              .backgroundColor(this.usedDice[idx] ? Skin.altBg(this.theme.surfaceAlt) : Palette.amber)
              .width(28).height(28).textAlign(TextAlign.Center)
              .borderRadius(Radius.sm)
          }, (d: number, idx: number) => String(idx))
        }
        Text(TG('离盘') + ' ' + String(this.offW) + ' : ' + String(this.offB))
          .fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
      }.width('100%').justifyContent(FlexAlign.Center)

      Canvas(this.ctx)
        .width(this.boardW())
        .height(this.boardH())
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Down) { return; }
          this.tapAt(e.touches[0].x, e.touches[0].y);
        })

      Text(TG('掷骰') + ' · ' + TG('点自己的子，再点落点'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
