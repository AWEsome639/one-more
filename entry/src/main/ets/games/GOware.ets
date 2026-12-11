/**
 * 奥瓦雷 / Oware —— 2×6 播棋（2026-12-09，第 387 款）
 *
 * 规则（Abapa 标准）：
 *  · 双方各 6 个坑，每坑 4 颗种子；逆时针播种：拿起一坑全部种子，逐坑各放一颗；
 *  · 最后一颗落在对方坑、且该坑恰好 2 或 3 颗 ⇒ 收走；再往前一坑若也是对方且 2/3 颗，连续收；
 *  · 若一步会把对方全部种子收光（"大满贯"），则这一步不允许；
 *  · 对方一侧无种可播时，你必须优先选择能给对方送种的走法（喂子规则）；
 *  · 一方无种可播即结束，比谁收得多（>24 颗获胜）。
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

class SowResult {
  pits: number[] = [];
  captured: number[] = [];

  constructor(p: number[], c: number[]) {
    this.pits = p;
    this.captured = c;
  }
}

const PITS: number = 12;
const HALF: number = 6;

@Component
export struct GOware {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pits: number[] = [];
  @State private captured: number[] = [0, 0];
  @State private turn: number = 1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hotSeat: boolean = false;
  @State private hintPit: number = -1;

  private cs: number = 54;
  private off: number = 10;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 44, Bp.height * 0.4, 420);
    this.cs = Math.max(42, Math.floor((cap - this.off * 2) / HALF));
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
    const p: number[] = [];
    for (let i = 0; i < PITS; i++) { p.push(4); }
    this.pits = p;
    this.captured = [0, 0];
    this.turn = 1; this.over = false; this.hintPit = -1;
    this.msg = TG('暖色：点自己一侧的坑播种');
    this.draw();
  }

  /** 坑的顺时针坐标（i 0..5 上排为冷色，6..11 下排为暖色） */
  private minePits(turn: number): number[] {
    const out: number[] = [];
    if (turn === 1) {
      for (let i = 6; i < 12; i++) { out.push(i); }
    } else {
      for (let i = 0; i < 6; i++) { out.push(i); }
    }
    return out;
  }

  private ownSide(turn: number, i: number): boolean {
    return turn === 1 ? (i >= 6 && i < 12) : (i >= 0 && i < 6);
  }

  private sideTotal(turn: number): number {
    let s: number = 0;
    const ps: number[] = this.minePits(turn);
    for (let k = 0; k < ps.length; k++) { s += this.pits[ps[k]]; }
    return s;
  }

  private xs(c: number): number { return this.off + c * this.cs; }
  private ys(r: number): number { return this.off + r * this.cs; }
  private boardW(): number { return this.off * 2 + HALF * this.cs; }
  private boardH(): number { return this.off * 2 + 2 * this.cs; }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const W: number = this.boardW();
    const H: number = this.boardH();
    ctx.clearRect(0, 0, W, H);
    ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
    ctx.fillRect(0, 0, W, H);
    for (let i = 0; i < PITS; i++) {
      const top: boolean = i < 6;
      const col: number = top ? 5 - i : i - 6;   // 逆时针排布：上排从右往左
      const r: number = top ? 0 : 1;
      const x: number = this.xs(col);
      const y: number = this.ys(r);
      ctx.fillStyle = Skin.altBg(this.theme.surfaceAlt);
      ctx.fillRect(x + 3, y + 3, this.cs - 6, this.cs - 6);
      ctx.strokeStyle = Skin.def().line;
      ctx.lineWidth = 1;
      ctx.strokeRect(x + 3, y + 3, this.cs - 6, this.cs - 6);
      // 种子数
      ctx.fillStyle = i === this.hintPit ? Palette.emerald : this.theme.ink;
      ctx.font = 'bold ' + Math.floor(this.cs * 0.34) + 'px sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(String(this.pits[i]), x + this.cs / 2, y + this.cs / 2);
    }
  }

  private sow(i: number): SowResult {
    const p: number[] = this.pits.slice();
    const cap: number[] = this.captured.slice();
    let seeds: number = p[i];
    p[i] = 0;
    let idx: number = i;
    while (seeds > 0) {
      idx = (idx + 1) % PITS;
      p[idx] = p[idx] + 1;
      seeds--;
    }
    // 收子：最后一颗落在对方坑，2/3 颗可收；连续往前
    const me: number = this.turn;
    const capturedTotal: number = cap[me - 1];
    let gained: number = 0;
    let cur: number = idx;
    while (!this.ownSide(me, cur) && (p[cur] === 2 || p[cur] === 3)) {
      gained += p[cur];
      p[cur] = 0;
      cur = (cur - 1 + PITS) % PITS;
    }
    // 大满贯禁止：若收完对方全空 ⇒ 本步不合法
    const opp: number = me === 1 ? 2 : 1;
    let oppLeft: number = 0;
    const ops: number[] = this.minePits(opp);
    for (let k = 0; k < ops.length; k++) { oppLeft += p[ops[k]]; }
    if (gained > 0 && oppLeft === 0) {
      return new SowResult(this.pits.slice(), this.captured.slice());
    }
    cap[me - 1] = capturedTotal + gained;
    return new SowResult(p, cap);
  }

  private legalMoves(turn: number): number[] {
    const out: number[] = [];
    const ps: number[] = this.minePits(turn);
    for (let k = 0; k < ps.length; k++) {
      if (this.pits[ps[k]] > 0) { out.push(ps[k]); }
    }
    if (out.length === 0) { return out; }
    // 喂子规则：对方一侧全空时，只能走能送种的坑
    let oppTotal: number = 0;
    const ops: number[] = this.minePits(turn === 1 ? 2 : 1);
    for (let k = 0; k < ops.length; k++) { oppTotal += this.pits[ops[k]]; }
    if (oppTotal === 0) {
      const feed: number[] = [];
      for (let k = 0; k < out.length; k++) {
        if (this.pits[out[k]] >= HALF) { feed.push(out[k]); }
      }
      if (feed.length > 0) { return feed; }
    }
    return out;
  }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 2 || d.charAt(0) !== 's') { return; }
    const i: number = Number.parseInt(d.substring(1), 10);
    if (i < 0 || i >= PITS || this.pits[i] <= 0) { return; }
    const save: number = this.turn;
    this.turn = this.myNum() === 1 ? 2 : 1;
    this.play(i, false);
    this.turn = this.myNum();
    this.draw();
  }

  private play(i: number, recordAction: boolean = true): void {
    if (this.over) { return; }
    if (this.legalMoves(this.turn).indexOf(i) < 0) { return; }
    if (recordAction && LanMatch.isActive()) { LanMatch.record('s' + String(i)); }
    const before: number[] = this.captured.slice();
    const res = this.sow(i);
    this.pits = res.pits;
    this.captured = res.captured;
    this.hintPit = -1;
    this.draw();
    Haptics.tap();
    const gained: number = this.captured[this.turn - 1] - before[this.turn - 1];
    if (gained > 0) { this.msg = TG('收下') + ' ' + String(gained); }
    this.turn = this.turn === 1 ? 2 : 1;
    if (this.sideTotal(this.turn) === 0) { this.finish(); return; }
    this.msg = this.turn === 1 ? TG('暖色：点自己一侧的坑播种') : TG('冷色：点自己一侧的坑播种');
    if (LanMatch.isActive()) { this.turn = this.myNum(); }
    this.draw();
    if (!this.hotSeat && this.turn === 2 && !LanMatch.isActive()) { this.scheduleAi(); }
  }

  private scheduleAi(): void {
    this.cancelAi();
    const lv: number = GameDiff.of('oware');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(lv); }, 420);
  }

  /** 一步的「为什么」：收子 / 防守 / 播种（纯函数，可复算） */
  private whyOware(code: number, n: number): string {
    if (code === 1) { return TG('收子') + String(n) + TG('颗'); }
    if (code === 2) { return TG('防守'); }
    return TG('播种');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyOware(1, 3).indexOf(TG('收子')) >= 0;
    const b: boolean = this.whyOware(2, 0) === TG('防守');
    const c: boolean = this.whyOware(3, 0) === TG('播种');
    console.info('OWAREWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    const moves: number[] = this.legalMoves(2);
    if (moves.length === 0) { this.finish(); return; }
    if (level === 0) { this.play(moves[Math.floor(Math.random() * moves.length)]); return; }
    let best: number = moves[0];
    let bestScore: number = -1e9;
    let chosenGain: number = 0;
    let chosenOpp: number = 0;
    for (let k = 0; k < moves.length; k++) {
      const i: number = moves[k];
      const saveP: number[] = this.pits;
      const saveC: number[] = this.captured;
      const before: number = this.captured[1];
      const res = this.sow(i);
      this.pits = res.pits; this.captured = res.captured;
      const gained: number = this.captured[1] - before;
      // 对手下一步最多能收多少
      let oppBest: number = 0;
      const oppMoves: number[] = this.legalMoves(1);
      const saveTurn: number = this.turn;
      this.turn = 1;
      for (let q = 0; q < oppMoves.length; q++) {
        const b2: number = this.captured[0];
        const r2 = this.sow(oppMoves[q]);
        if (r2.captured[0] - b2 > oppBest) { oppBest = r2.captured[0] - b2; }
      }
      this.turn = saveTurn;
      this.pits = saveP; this.captured = saveC;
      const sc: number = gained * 2 - oppBest + Math.random() * (level === 1 ? 1.5 : 0.4);
      if (sc > bestScore) { bestScore = sc; best = i; chosenGain = gained; chosenOpp = oppBest; }
    }
    this.play(best);
    if (!this.over) {
      let code: number = 3;
      if (chosenGain > 0) { code = 1; } else if (chosenOpp === 0) { code = 2; }
      this.msg = TG('AI：') + this.whyOware(code, chosenGain);
    }
  }

  private hint(): void {
    if (this.over || this.turn !== 1) { return; }
    const moves: number[] = this.legalMoves(1);
    if (moves.length === 0) { return; }
    let best: number = moves[0];
    let bestGain: number = -1;
    for (let k = 0; k < moves.length; k++) {
      const saveP: number[] = this.pits;
      const saveC: number[] = this.captured;
      const before: number = this.captured[0];
      const res = this.sow(moves[k]);
      this.pits = res.pits; this.captured = res.captured;
      const gain: number = this.captured[0] - before;
      this.pits = saveP; this.captured = saveC;
      if (gain > bestGain) { bestGain = gain; best = moves[k]; }
    }
    this.hintPit = best;
    this.msg = bestGain > 0 ? (TG('建议：这里能收') + ' ' + String(bestGain)) : TG('建议：这坑先播种');
    this.draw();
  }

  private finish(): void {
    this.over = true;
    const a: number = this.captured[0];
    const b: number = this.captured[1];
    this.msg = a > b ? TG('暖色收得更多，获胜') : (b > a ? TG('冷色收得更多，获胜') : TG('收子相同，和棋'));
    this.draw();
    const res: GameResult = {
      gameId: 'oware', solved: a > b,
      score: a * 10,
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'oware');
    this.reset();
    this.applyRemote('s0');
    const ok: boolean = this.pits[1] === 5 && this.pits[2] === 5 && this.turn === 1;
    LanMatch.end();
    console.info('OWLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    // 1) 播种：从 6 号坑 4 颗 ⇒ 7,8,9,10 各 +1
    this.pits = [];
    for (let i = 0; i < PITS; i++) { this.pits.push(4); }
    this.captured = [0, 0];
    this.turn = 1;
    let r = this.sow(6);
    const okSow: boolean = r.pits[6] === 0 && r.pits[7] === 5 && r.pits[8] === 5 && r.pits[9] === 5 && r.pits[10] === 5;
    // 2) 收子：让 5 号坑 3 颗、6 号坑留 1 颗 ⇒ 从 6 播一颗落在 7? 直接构造：从 11 播 1 颗到 0
    this.pits = [];
    for (let i = 0; i < PITS; i++) { this.pits.push(0); }
    this.pits[11] = 1;
    this.pits[0] = 2;
    this.pits[1] = 1;      // 留一颗，避免触发「大满贯禁令」
    this.captured = [0, 0];
    this.turn = 1;
    r = this.sow(11);
    const okCap: boolean = r.captured[0] === 3 && r.pits[0] === 0;
    // 3) 大满贯禁止：对方只有 2 颗且恰好会被收 ⇒ 选择应被拒绝（返回原状态）
    this.pits = [];
    for (let i = 0; i < PITS; i++) { this.pits.push(0); }
    this.pits[11] = 1;
    this.pits[0] = 2;
    this.pits[6] = 5;
    this.captured = [0, 0];
    this.turn = 1;
    r = this.sow(11);
    const okNoSlam: boolean = r.captured[0] === 0;
    this.testing = false;
    console.info('OWTEST self=' + ((okSow && okCap && okNoSlam) ? 'PASS' : 'FAIL'));
    this.reset();
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(TG('暖色') + ' ' + String(this.captured[0]))
          .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(Palette.amber)
        Text(TG('冷色') + ' ' + String(this.captured[1]))
          .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(Palette.cyan)
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Text(this.msg)
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
        .maxLines(2).textAlign(TextAlign.Center)
        .width('100%').padding({ left: Space.md, right: Space.md })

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
          const col: number = Math.floor((x - this.off) / this.cs);
          const row: number = Math.floor((y - this.off) / this.cs);
          if (col < 0 || col >= HALF || row < 0 || row > 1) { return; }
          const i: number = row === 0 ? (5 - col) : (6 + col);
          Haptics.tap();
          this.play(i);
        })

      Text(TG('逆时针播种；落在对方坑 2–3 颗即收走'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
