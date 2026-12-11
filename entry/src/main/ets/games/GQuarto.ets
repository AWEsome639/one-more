/**
 * 四性棋 / Quarto —— 4×4，16 枚四属性棋子（2026-12-07，第 378 款）
 *
 * 规则：
 *  · 16 枚棋子由 4 个二元属性组合而成：颜色（浅/深）、形状（圆/方）、高矮（矮/高）、空心（实/空）；
 *  · 每回合两步：先把一枚**尚未使用**的棋子交给对手，对手必须把它放到一个空格；
 *    然后轮到对手选棋子给你；
 *  · 任意一行/列/斜线 4 枚棋子只要**共享任意一个属性**即获胜（不必同一属性相同值一致，判同属性即可）；
 *  · 16 格放满未胜判和；
 *  · AI：选子时给对手「最不容易凑成一线」的棋子；落子时先找能立刻成线的位置。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanMatch, Side } from '../core/LanMatch';
import { LanRace } from '../core/LanRace';

const NB: number = 4;

/** 位属性：bit0 颜色深、bit1 方形、bit2 高、bit3 空心 */
@Component
export struct GQuarto {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];     // 16 格，-1 空，否则 0..15
  @State private used: boolean[] = [];     // 16 枚是否已用
  @State private hand: number = -1;        // 当前待落子的棋子（-1 表示要选子）
  @State private turn: number = 1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private sel: number = -1;
  @State private hotSeat: boolean = false;
  @State private hintIdx: number = -1;

  private cs: number = 70;
  private aiTimer: number = -1;
  private testing: boolean = false;
  private tick: number = 0;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Bp.width > 600 ? 120 : 88;
    this.cs = Math.min((Bp.width - 48) / NB, (Bp.height - 400) / NB, cap);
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
    const b: number[] = []; for (let i = 0; i < 16; i++) { b.push(-1); }
    const u: boolean[] = []; for (let i = 0; i < 16; i++) { u.push(false); }
    this.board = b; this.used = u;
    this.hand = -1; this.turn = 1; this.over = false; this.sel = -1; this.hintIdx = -1;
    this.msg = TG('红方先选一枚棋子交给黄方');
    this.tick++;
    this.draw();
  }

  // ── 属性 ──
  private isDark(p: number): boolean { return (p & 1) !== 0; }
  private isSquare(p: number): boolean { return (p & 2) !== 0; }
  private isTall(p: number): boolean { return (p & 4) !== 0; }
  private isHollow(p: number): boolean { return (p & 8) !== 0; }

  private shareLine(a: number, b: number, c: number, d: number): boolean {
    for (let bit = 0; bit < 4; bit++) {
      const mask: number = 1 << bit;
      const same: boolean = ((a & mask) === (b & mask)) && ((b & mask) === (c & mask)) && ((c & mask) === (d & mask));
      if (same) { return true; }
    }
    return false;
  }

  private lineOk(a: number, b: number, c: number, d: number): boolean {
    if (a < 0 || b < 0 || c < 0 || d < 0) { return false; }
    return this.shareLine(a, b, c, d);
  }

  private boardLineWin(): boolean {
    for (let r = 0; r < NB; r++) {
      if (this.lineOk(this.board[r * NB], this.board[r * NB + 1], this.board[r * NB + 2], this.board[r * NB + 3])) { return true; }
    }
    for (let c = 0; c < NB; c++) {
      if (this.lineOk(this.board[c], this.board[NB + c], this.board[2 * NB + c], this.board[3 * NB + c])) { return true; }
    }
    if (this.lineOk(this.board[0], this.board[5], this.board[10], this.board[15])) { return true; }
    if (this.lineOk(this.board[3], this.board[6], this.board[9], this.board[12])) { return true; }
    return false;
  }

  private full(): boolean {
    for (let i = 0; i < 16; i++) { if (this.board[i] < 0) { return false; } }
    return true;
  }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private mySideNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 2) { return; }
    if (!this.applyRemoteData(d)) { return; }
    this.tick++;
    this.draw();
    // 远端落子后同样判胜负（数据层不绘制，胜负留在这里）
    if (this.boardLineWin()) { this.finish(this.turn === 1 ? 2 : 1); return; }
    if (this.full()) { this.finish(0); }
  }

  /** 只改状态、不绘制（自测可直接调用） */
  private applyRemoteData(d: string): boolean {
    if (d.length < 2) { return false; }
    if (d.charAt(0) === 'c') {
      const p: number = Number.parseInt(d.substring(1), 10);
      if (p < 0 || p > 15 || this.used[p]) { return false; }
      const u: boolean[] = this.used.slice(); u[p] = true; this.used = u;
      this.hand = p;
      this.turn = this.mySideNum();
      this.msg = (this.turn === 1 ? TG('红方') : TG('黄方')) + TG('请落子');
    } else if (d.charAt(0) === 'p') {
      const idx: number = Number.parseInt(d.substring(1), 10);
      if (idx < 0 || idx > 15 || this.board[idx] >= 0) { return false; }
      const b: number[] = this.board.slice(); b[idx] = this.hand; this.board = b;
      this.hand = -1;
      this.turn = this.mySideNum();
      this.msg = (this.turn === 1 ? TG('红方') : TG('黄方')) + TG('选一枚给对手');
    }
    return true;
  }

  private choosePiece(p: number, recordAction: boolean = true): void {
    if (this.over || this.hand >= 0) { return; }
    if (this.used[p]) { return; }
    const u: boolean[] = this.used.slice(); u[p] = true; this.used = u;
    this.hand = p;
    if (recordAction && LanMatch.isActive()) { LanMatch.record('c' + String(p)); }
    this.sel = -1;
    this.hintIdx = -1;
    this.turn = 3 - this.turn;
    this.msg = (this.turn === 1 ? TG('红方') : TG('黄方')) + TG('请落子');
    this.tick++;
    this.draw();
    this.scheduleAi();
  }

  private placeAt(idx: number, recordAction: boolean = true): void {
    if (this.over || this.hand < 0) { return; }
    if (this.board[idx] >= 0) { return; }
    const b: number[] = this.board.slice(); b[idx] = this.hand; this.board = b;
    this.hand = -1;
    if (recordAction && LanMatch.isActive()) { LanMatch.record('p' + String(idx)); }
    this.hintIdx = -1;
    Haptics.tap();
    this.tick++;
    this.draw();
    if (this.boardLineWin()) { this.finish(this.turn); return; }
    if (this.full()) { this.finish(0); return; }
    this.msg = (this.turn === 1 ? TG('红方') : TG('黄方')) + TG('选一枚给对手');
    this.tick++;
    this.scheduleAi();
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 0 ? TG('和棋') : ((winner === 1 ? TG('红方') : TG('黄方')) + TG('成线，胜'));
    this.tick++;
    this.draw();
    const res: GameResult = {
      gameId: 'quarto', solved: winner === 1,
      score: winner === 1 ? 500 : (winner === 0 ? 220 : 120),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

    private hint(): void {
    if (this.over) { return; }
    if (!this.hotSeat && this.turn !== 1) { return; }
    if (this.hand < 0) {
      const avail: number[] = this.remaining();
      if (avail.length === 0) { return; }
      const p: number = this.bestGift(avail);
      this.msg = TG('建议：') + this.pieceName(p);
    } else {
      const idx: number = this.bestSpot(GameDiff.of('quarto'));
      if (idx < 0) { return; }
      this.hintIdx = idx;
      this.msg = TG('建议：') + ' ' + String(Math.floor(idx / NB) + 1) + ',' + String(idx % NB + 1);
    }
    this.tick++;
    this.draw();
  }

  private scheduleAi(): void {
    if (this.testing || this.over || this.hotSeat || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(); }, 420);
  }

  /** 一步的「为什么」：给颗难用的 / 成线获胜 / 防守（纯函数） */
  private whyQuarto(code: number): string {
    if (code === 1) { return TG('给颗难用的'); }
    if (code === 2) { return TG('成线获胜'); }
    return TG('防守');
  }

  private wouldWinAt(idx: number, p: number): boolean {
    const b: number[] = this.board.slice();
    b[idx] = p;
    const save: number[] = this.board;
    this.board = b;
    const win: boolean = this.boardLineWin();
    this.board = save;
    return win;
  }

  private runWhyTest(): void {
    const a: boolean = this.whyQuarto(1) === TG('给颗难用的');
    const b: boolean = this.whyQuarto(2) === TG('成线获胜');
    const c: boolean = this.whyQuarto(3) === TG('防守');
    console.info('QUARTOWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    if (this.over || this.turn !== 2) { return; }
    const diff: number = GameDiff.of('quarto');
    if (this.hand < 0) {
      // 选一枚交给红方：优先选「红方最难用」的棋子（简单模式随机）
      const avail: number[] = [];
      for (let p = 0; p < 16; p++) { if (!this.used[p]) { avail.push(p); } }
      if (avail.length === 0) { return; }
      const pick: number = diff === 0 ? avail[Math.floor(Math.random() * avail.length)] : this.bestGift(avail);
      this.choosePiece(pick);
      if (!this.over) { this.msg = TG('AI：') + this.whyQuarto(1); }
    } else {
      const idx: number = this.bestSpot(diff);
      if (idx >= 0) {
        const win: boolean = this.wouldWinAt(idx, this.hand);
        this.placeAt(idx);
        if (!this.over) { this.msg = TG('AI：') + this.whyQuarto(win ? 2 : 3); }
      }
    }
  }

  /** 给对手的棋子：选完后红方可立刻成线的位点最少 */
  private bestGift(avail: number[]): number {
    let best: number = avail[0];
    let bestScore: number = 1e9;
    for (let i = 0; i < avail.length; i++) {
      const b: number[] = this.board.slice();
      let wins: number = 0;
      for (let k = 0; k < 16; k++) {
        if (b[k] >= 0) { continue; }
        b[k] = avail[i];
        if (this.boardLineWin()) { wins++; }
        b[k] = -1;
      }
      if (wins < bestScore) { bestScore = wins; best = avail[i]; }
    }
    return best;
  }

  private bestSpot(diff: number): number {
    let best: number = -1;
    let bestScore: number = -1e9;
    for (let k = 0; k < 16; k++) {
      if (this.board[k] >= 0) { continue; }
      const b: number[] = this.board.slice();
      b[k] = this.hand;
      let sc: number = 0;
      if (this.boardLineWin()) { sc = 10000; }
      else if (diff >= 2) {
        // 困难：避免给红方留下成线位点
        let gifts: number = 0;
        for (let q = 0; q < 16; q++) {
          if (b[q] >= 0) { continue; }
          for (let p = 0; p < 16; p++) {
            if (this.used[p]) { continue; }
            b[q] = p;
            if (this.boardLineWin()) { gifts++; }
            b[q] = -1;
          }
        }
        sc = -gifts;
      }
      if (sc > bestScore) { bestScore = sc; best = k; }
    }
    return best;
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'quarto');
    this.reset();
    const a: boolean = this.applyRemoteData('c7') && this.hand === 7 && !!this.used[7];
    const b: boolean = this.applyRemoteData('p0') && this.board[0] === 7 && this.hand === -1;
    LanMatch.end();
    console.info('QUARTOLANTEST self=' + ((a && b) ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    let ok: boolean = true;
    this.testing = true;
    this.reset();
    for (let i = 0; i < 16; i++) { this.used[i] = true; }
    // 一行共享「深色」属性：1,3,5,7 都是深
    this.board = [1, 3, 5, 7, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1];
    if (!this.boardLineWin()) { ok = false; }
    // 不共享任何属性的一行
    this.board = [0, 7, 10, 13, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1];
    if (this.boardLineWin()) { ok = false; }
    // 提示：三枚深色一字 + 手握第四枚深色，bestSpot 必须成线
    this.board = [1, 3, 5, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1];
    this.hand = 7;
    const spot: number = this.bestSpot(2);
    if (spot !== 3) { ok = false; }
    console.log('QUARTOHINTTEST self=' + (spot === 3 ? 'PASS' : 'FAIL'));
    this.testing = false;
    this.used = [true, true, true, true, true, true, true, true, true, true, true, true, true, true, true, true];
    this.reset();
    console.log('QUARTOTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  // ── 绘制 ──
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private trayReady: boolean = false;
  private trayCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  private trayW(): number { return this.cs * NB + 16; }
  private trayH(): number { return Math.max(96, this.cs * 1.5); }

  private trayCell(): number { return this.trayW() / 8; }

  private drawTray(): void {
    if (!this.trayReady) { return; }
    const ctx = this.trayCtx;
    ctx.clearRect(0, 0, this.trayW(), this.trayH());
    const rem: number[] = this.remaining();
    const cell: number = this.trayCell();
    for (let i = 0; i < rem.length; i++) {
      const col: number = i % 8;
      const row: number = Math.floor(i / 8);
      const x: number = col * cell + cell / 2;
      const y: number = row * cell + cell / 2;
      if (rem[i] === this.hand) {
        ctx.beginPath(); ctx.arc(x, y, cell * 0.42, 0, Math.PI * 2);
        ctx.strokeStyle = Palette.primary; ctx.lineWidth = 2.5; ctx.stroke();
      }
      this.piece(ctx, x, y, rem[i], cell * 0.30);
    }
  }

  private trayPick(x: number, y: number): void {
    if (!this.canAct()) { return; }
    if (this.hand >= 0) { return; }
    const rem: number[] = this.remaining();
    const cell: number = this.trayCell();
    const col: number = Math.floor(x / cell);
    const row: number = Math.floor(y / cell);
    const idx: number = row * 8 + col;
    if (row < 0 || row > 1 || col < 0 || col > 7 || idx >= rem.length) { return; }
    Haptics.tap();
    this.choosePiece(rem[idx]);
  }

  private xs(c: number): number { return c * this.cs + 8; }
  private ys(r: number): number { return r * this.cs + 8; }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const W: number = this.cs * NB + 16;
    ctx.clearRect(0, 0, W, W);
    // 空格线
    ctx.strokeStyle = this.lineColor();
    ctx.lineWidth = 1.5;
    ctx.globalAlpha = 0.35;
    for (let i = 0; i <= NB; i++) {
      ctx.beginPath(); ctx.moveTo(this.xs(0) + i * this.cs, this.ys(0)); ctx.lineTo(this.xs(0) + i * this.cs, this.ys(NB)); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(this.xs(0), this.ys(0) + i * this.cs); ctx.lineTo(this.xs(NB), this.ys(0) + i * this.cs); ctx.stroke();
    }
    ctx.globalAlpha = 1;
    if (this.hintIdx >= 0) {
      const hx: number = this.xs(this.hintIdx % NB) + this.cs / 2;
      const hy: number = this.ys(Math.floor(this.hintIdx / NB)) + this.cs / 2;
      ctx.beginPath(); ctx.arc(hx, hy, this.cs * 0.40, 0, Math.PI * 2);
      ctx.strokeStyle = Palette.primary; ctx.lineWidth = 3; ctx.stroke();
    }
    for (let k = 0; k < 16; k++) {
      if (this.board[k] < 0) { continue; }
      this.piece(ctx, this.xs(k % NB) + this.cs / 2, this.ys(Math.floor(k / NB)) + this.cs / 2, this.board[k], this.cs * 0.36);
    }
    this.drawTray();
  }

  private piece(ctx: CanvasRenderingContext2D, x: number, y: number, p: number, r: number): void {
    const dark: boolean = this.isDark(p);
    const fill: string = dark ? '#3C2E22' : '#EFE3CE';
    const side: string = dark ? '#241A12' : '#CDB99A';
    const stroke: string = dark ? '#1F1712' : '#8A755C';
    const sq: boolean = this.isSquare(p);
    const h: number = (this.isTall(p) ? 0.55 : 0.10) * r;
    // 侧面
    ctx.fillStyle = side;
    ctx.strokeStyle = stroke;
    ctx.lineWidth = 1.5;
    if (sq) {
      ctx.fillRect(x - r, y - h, r * 2, h * 2);
      ctx.strokeRect(x - r, y - h, r * 2, h * 2);
    } else {
      ctx.beginPath(); ctx.rect(x - r, y - h, r * 2, h * 2); ctx.fill();
      ctx.beginPath(); ctx.ellipse(x, y + h, r, r * 0.55, 0, 0, Math.PI * 2); ctx.fill();
    }
    // 顶面
    ctx.fillStyle = fill;
    if (sq) {
      ctx.fillRect(x - r, y - h - r * 0.25, r * 2, r * 0.5);
      ctx.strokeRect(x - r, y - h - r * 0.25, r * 2, r * 0.5);
    } else {
      ctx.beginPath(); ctx.ellipse(x, y - h, r, r * 0.55, 0, 0, Math.PI * 2); ctx.fill(); ctx.stroke();
    }
    // 空心
    if (this.isHollow(p)) {
      ctx.beginPath(); ctx.ellipse(x, y - h, r * 0.38, r * 0.22, 0, 0, Math.PI * 2);
      ctx.fillStyle = dark ? '#15100C' : '#D6C7AE';
      ctx.fill();
    }
  }

  private lineColor(): string {
    const bg: string = Skin.def().boardLight;
    let r: number = 0;
    if (bg.length >= 7 && bg.charAt(0) === '#') { r = parseInt(bg.substring(1, 3), 16); }
    return r > 140 ? '#4A3B2A' : '#E8E2D4';
  }

  build() {
    Column({ space: Space.xs }) {
      Text(this.msg).fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft)).textAlign(TextAlign.Center).maxLines(2)
      Canvas(this.ctx)
        .width(this.cs * NB + 16).height(this.cs * NB + 16)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.md)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Up || e.changedTouches.length === 0) { return; }
          const c: number = Math.floor((e.changedTouches[0].x - 8) / this.cs);
          const r: number = Math.floor((e.changedTouches[0].y - 8) / this.cs);
          if (!this.canAct()) { return; }
          if (c >= 0 && c < NB && r >= 0 && r < NB) { this.placeAt(r * NB + c); }
        })
      Text(TG('待落子：') + (this.hand >= 0 ? this.pieceName(this.hand) : TG('（先选一枚给对手）')))
        .fontSize(FontSize.xs).fontColor(Skin.inkColor(this.theme.ink))
      Text(this.hotSeat ? TG('双人') : TG('1 人 + AI'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkColor(this.theme.ink))
        .padding({ left: Space.md, right: Space.md, top: 4, bottom: 4 })
        .backgroundColor(Skin.altBg(this.theme.surfaceAlt)).borderRadius(Radius.full)
        .onClick(() => { Haptics.tap(); this.hotSeat = !this.hotSeat; this.reset(); })
      Text(TG('提示'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkColor(this.theme.ink))
        .padding({ left: Space.md, right: Space.md, top: 4, bottom: 4 })
        .backgroundColor(Skin.altBg(this.theme.surfaceAlt)).borderRadius(Radius.full)
        .onClick(() => { Haptics.tap(); this.hint(); })
      Canvas(this.trayCtx)
        .width(this.trayW()).height(this.trayH())
        .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
        .borderRadius(Radius.md)
        .onReady(() => { this.trayReady = true; this.drawTray(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Up || e.changedTouches.length === 0) { return; }
          this.trayPick(e.changedTouches[0].x, e.changedTouches[0].y);
        })
      Text(TG('选一枚交给对手，对手必须落子；四人一线共享任一属性即胜'))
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

  private remaining(): number[] {
    const out: number[] = [];
    for (let p = 0; p < 16; p++) { if (!this.used[p]) { out.push(p); } }
    return out;
  }

  private pieceName(p: number): string {
    return (this.isDark(p) ? '●' : '○') + (this.isSquare(p) ? '■' : '◯') +
      (this.isTall(p) ? '↑' : '↓') + (this.isHollow(p) ? '◌' : '•');
  }
}
