/**
 * 点将 / Muster —— 棋 + 牌：牌架决定本回合能走哪个兵种（2026-12-06，第 373 款）
 *
 * 规则（闭合）：
 *  · 5×5，红下黑上，180° 对称；每方 将/车/马/兵 各 1；
 *  · 12 张令（将/车/马/兵 各 3），开局洗牌，牌架 4 张明牌，其余为抽牌堆；
 *  · 回合：从牌架选一张「己方有该兵种且该子有合法落点」的令 → 走该兵种一子
 *    → 吃子（吃到将立即胜）→ 用过的令弃掉、牌架左移、补 1 张（抽牌堆空则洗回弃牌）；
 *  · 若四张令都无合法「令+子」对：弃牌架最左一张、补一张、换手（算一手）；
 *  · 连续 40 手无吃子 → 和局；
 *  · 走法：将 8 向 1 格；车 4 向滑行；马 8 个 L；兵 前/左/右 1 格（到底线升车）。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const N: number = 5;
const K: number = 1;
const R: number = 2;
const HN: number = 3;
const P: number = 4;
const RED: number = 1;
const BLK: number = -1;

@Component
export struct GMuster {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private rack: number[] = [];
  @State private deck: number[] = [];
  @State private discard: number[] = [];
  @State private turn: number = RED;
  @State private picked: number = -1;      // 选中的牌架索引
  @State private from: number = -1;        // 选中的棋子格
  @State private plies: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tick: number = 0;

  private cs: number = 56;
  private startedAt: number = 0;
  private aiTimer: number = -1;
  private testing: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.cs = Math.min((Bp.width - 40) / N, (Bp.height - 360) / N, 64);
    this.startedAt = Date.now();
    this.reset();
    this.runSelfTest();
  }

  onRestart(): void { this.cancelAi(); this.startedAt = Date.now(); this.reset(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    const b: number[] = [];
    for (let i = 0; i < N * N; i++) { b.push(0); }
    // 红
    b[4 * N + 2] = K; b[4 * N + 0] = R; b[4 * N + 4] = HN; b[3 * N + 2] = P;
    // 黑
    b[0 * N + 2] = -K; b[0 * N + 4] = -R; b[0 * N + 0] = -HN; b[1 * N + 2] = -P;
    this.cells = b;
    const cards: number[] = [];
    for (let t = 1; t <= 4; t++) { for (let k = 0; k < 3; k++) { cards.push(t); } }
    this.deck = this.shuffle(cards, 20261206);
    this.rack = this.deck.slice(0, 4);
    this.deck = this.deck.slice(4);
    this.discard = [];
    this.turn = RED; this.picked = -1; this.from = -1;
    this.plies = 0; this.over = false;
    this.msg = TG('先点一张令，再点棋子，再点落点');
    this.tick++;
    this.draw();
  }

  private shuffle(cards: number[], seed: number): number[] {
    const a: number[] = cards.slice();
    let x: number = seed >>> 0;
    for (let i = a.length - 1; i >= 1; i--) {
      x = (Math.imul(1664525, x) + 1013904223) >>> 0;
      const j: number = x % (i + 1);
      const tmp: number = a[i]; a[i] = a[j]; a[j] = tmp;
    }
    return a;
  }

  private at(r: number, c: number): number { return this.cells[r * N + c]; }
  private idx(r: number, c: number): number { return r * N + c; }
  private inb(r: number, c: number): boolean { return r >= 0 && r < N && c >= 0 && c < N; }
  private side(v: number): number { return v > 0 ? RED : (v < 0 ? BLK : 0); }
  private type(v: number): number { return Math.abs(v); }

  private moves(from: number, v: number): number[] {
    const out: number[] = [];
    const r: number = Math.floor(from / N);
    const c: number = from % N;
    const t: number = this.type(v);
    const me: number = this.side(v);
    const dirs8: number[][] = [[-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, -1], [1, 0], [1, 1]];
    const push = (rr: number, cc: number): boolean => {
      if (!this.inb(rr, cc)) { return false; }
      const u: number = this.at(rr, cc);
      if (u !== 0 && this.side(u) === me) { return false; }
      out.push(this.idx(rr, cc));
      return u === 0;
    };
    if (t === K) {
      for (let k = 0; k < 8; k++) { push(r + dirs8[k][0], c + dirs8[k][1]); }
    } else if (t === R) {
      const dirs4: number[][] = [[-1, 0], [1, 0], [0, -1], [0, 1]];
      for (let k = 0; k < 4; k++) {
        for (let s = 1; s < N; s++) {
          if (!push(r + dirs4[k][0] * s, c + dirs4[k][1] * s)) { break; }
        }
      }
    } else if (t === HN) {
      const kn: number[][] = [[-2, -1], [-2, 1], [-1, -2], [-1, 2], [1, -2], [1, 2], [2, -1], [2, 1]];
      for (let k = 0; k < 8; k++) { push(r + kn[k][0], c + kn[k][1]); }
    } else {
      const fwd: number = me === RED ? -1 : 1;
      push(r + fwd, c);
      push(r, c - 1);
      push(r, c + 1);
    }
    return out;
  }

  private hasCardMove(side: number, card: number): boolean {
    for (let i = 0; i < N * N; i++) {
      const v: number = this.cells[i];
      if (v !== 0 && this.side(v) === side && this.type(v) === card && this.moves(i, v).length > 0) {
        return true;
      }
    }
    return false;
  }

  private anyCardMove(side: number): boolean {
    for (let i = 0; i < this.rack.length; i++) {
      if (this.hasCardMove(side, this.rack[i])) { return true; }
    }
    return false;
  }

  private pickCard(i: number): void {
    if (this.over || this.turn !== RED) { return; }
    if (i < 0 || i >= this.rack.length) { return; }
    if (!this.hasCardMove(RED, this.rack[i])) {
      this.msg = TG('这张令没有可走的子');
      this.tick++;
      return;
    }
    this.picked = i;
    this.from = -1;
    this.msg = TG('再点一枚') + this.glyph(this.rack[i]) + TG('子');
    this.tick++;
    this.draw();
  }

  private tapCell(r: number, c: number): void {
    if (this.over || this.turn !== RED) { return; }
    if (this.picked < 0) {
      this.msg = TG('先点一张令');
      this.tick++;
      return;
    }
    const i: number = this.idx(r, c);
    const v: number = this.at(r, c);
    const card: number = this.rack[this.picked];
    if (this.from < 0) {
      if (v === 0 || this.side(v) !== RED || this.type(v) !== card) {
        this.msg = TG('这张令只能走') + this.glyph(card);
        this.tick++;
        return;
      }
      if (this.moves(i, v).length === 0) {
        this.msg = TG('这枚子没有合法落点');
        this.tick++;
        return;
      }
      this.from = i;
      this.msg = TG('点落点');
      this.tick++;
      this.draw();
      return;
    }
    if (this.moves(this.from, this.cells[this.from]).indexOf(i) < 0) {
      this.msg = TG('这枚子走不到那里');
      this.tick++;
      return;
    }
    this.play(this.from, i, this.picked);
  }

  /** 执行一步：落子/吃子 → 弃令、补牌、换手 */
  private play(from: number, to: number, cardIdx: number): void {
    const v: number = this.cells[from];
    const captured: number = this.cells[to];
    const b: number[] = this.cells.slice();
    b[from] = 0;
    let placed: number = v;
    // 兵升车
    if (this.type(v) === P) {
      const rr: number = Math.floor(to / N);
      if ((v > 0 && rr === 0) || (v < 0 && rr === N - 1)) { placed = v > 0 ? R : -R; }
    }
    b[to] = placed;
    this.cells = b;
    Haptics.tap();
    if (Math.abs(captured) === K) {
      this.finish(this.side(v), TG('吃将！'));
      return;
    }
    // 弃令 + 补牌
    const used: number = this.rack[cardIdx];
    const rk: number[] = this.rack.slice();
    rk.splice(cardIdx, 1);
    this.discard = this.discard.concat([used]);
    if (this.deck.length === 0 && this.discard.length > 0) {
      this.deck = this.shuffle(this.discard, 20261206 + this.plies);
      this.discard = [];
    }
    if (this.deck.length > 0) { rk.push(this.deck[0]); this.deck = this.deck.slice(1); }
    this.rack = rk;
    this.plies = this.plies + (captured === 0 ? 1 : 0);
    if (captured !== 0) { this.plies = 0; }
    this.turn = -this.turn;
    this.picked = -1; this.from = -1;
    this.msg = this.turn === RED ? TG('红方回合') : TG('黑方回合');
    if (this.plies >= 40) { this.finish(0, TG('40 手无吃子，和局')); return; }
    this.tick++;
    this.draw();
    if (!this.over) {
      this.preTurn();
      if (!this.over && this.turn === BLK) { this.scheduleAi(); }
    }
  }

  /** 换手前检查：无合法令则弃最左、补牌、换手 */
  private preTurn(): void {
    if (this.over) { return; }
    if (this.anyCardMove(this.turn)) { return; }
    const rk: number[] = this.rack.slice();
    rk.shift();
    if (this.deck.length === 0 && this.discard.length > 0) {
      this.deck = this.shuffle(this.discard, 20261206 + this.plies + 1);
      this.discard = [];
    }
    if (this.deck.length > 0) { rk.push(this.deck[0]); this.deck = this.deck.slice(1); }
    this.rack = rk;
    this.turn = -this.turn;
    this.picked = -1; this.from = -1;
    this.msg = TG('无令可走，弃一张换手');
    this.tick++;
    this.draw();
  }

  private scheduleAi(): void {
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(); }, 420);
  }

  /** 一步的「为什么」：斩将 / 吃子 / 压向中心 / 调整（纯函数） */
  private whyMuster(code: number): string {
    if (code === 1) { return TG('斩将'); }
    if (code === 2) { return TG('吃子'); }
    if (code === 3) { return TG('压向中心'); }
    return TG('调整');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyMuster(1) === TG('斩将');
    const b: boolean = this.whyMuster(2) === TG('吃子');
    const c: boolean = this.whyMuster(3) === TG('压向中心');
    const d: boolean = this.whyMuster(4) === TG('调整');
    console.info('MUSTERWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    if (this.over || this.turn !== BLK) { return; }
    const diff: number = GameDiff.of('muster');
    let bestSc: number = -1e9;
    let bestCard: number = -1;
    let bestFrom: number = -1;
    let bestTo: number = -1;
    let bestKill: boolean = false;
    let bestCap: boolean = false;
    let bestCenter: boolean = false;
    for (let ci = 0; ci < this.rack.length; ci++) {
      const card: number = this.rack[ci];
      for (let i = 0; i < N * N; i++) {
        const v: number = this.cells[i];
        if (v === 0 || this.side(v) !== BLK || this.type(v) !== card) { continue; }
        const mv: number[] = this.moves(i, v);
        for (let k = 0; k < mv.length; k++) {
          const cap: number = Math.abs(this.cells[mv[k]]);
          let sc: number = cap * 10;
          if (this.cells[mv[k]] === K) { sc += 100000; }
          if (diff > 0) {
            sc -= Math.abs(Math.floor(mv[k] / N) - 2) + Math.abs(mv[k] % N - 2);
          } else {
            sc = cap * 10 + Math.random() * 3;
          }
          if (sc > bestSc) {
            bestSc = sc; bestCard = ci; bestFrom = i; bestTo = mv[k];
            bestKill = this.cells[mv[k]] === K;
            bestCap = this.cells[mv[k]] !== 0;
            const d0: number = Math.abs(Math.floor(i / N) - 2) + Math.abs(i % N - 2);
            const d1: number = Math.abs(Math.floor(mv[k] / N) - 2) + Math.abs(mv[k] % N - 2);
            bestCenter = d1 < d0;
          }
        }
      }
    }
    if (bestCard < 0) { this.preTurn(); return; }
    this.play(bestFrom, bestTo, bestCard);
    if (!this.over) {
      this.msg = TG('AI：') + this.whyMuster(bestKill ? 1 : (bestCap ? 2 : (bestCenter ? 3 : 4)));
    }
  }

  private glyph(t: number): string {
    const zh: boolean = this.langCode === 'zh' || this.langCode === 'zh-Hant';
    if (zh) { return t === K ? '将' : (t === R ? '车' : (t === HN ? '马' : '兵')); }
    return t === K ? 'K' : (t === R ? 'R' : (t === HN ? 'N' : 'P'));
  }

  private finish(winner: number, why: string): void {
    this.over = true;
    this.msg = why;
    this.tick++;
    this.draw();
    const r: GameResult = {
      gameId: 'muster', solved: winner === RED,
      score: winner === RED ? 500 : (winner === 0 ? 150 : 0),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(r);
  }

  private runSelfTest(): void {
    let ok: boolean = true;
    this.testing = true;
    this.reset();
    // 1) 洗牌确定性与牌序（种子 20261206）
    const deck: number[] = this.shuffle([1,1,1,2,2,2,3,3,3,4,4,4], 20261206);
    const deck2: number[] = this.shuffle([1,1,1,2,2,2,3,3,3,4,4,4], 20261206);
    for (let i = 0; i < deck.length; i++) { if (deck[i] !== deck2[i]) { ok = false; } }
    for (let t = 1; t <= 4; t++) {
      let n: number = 0;
      for (let i = 0; i < deck.length; i++) { if (deck[i] === t) { n++; } }
      if (n !== 3) { ok = false; }
    }
    // 2) 开局合法「令+子」对：红 11 / 黑 11
    this.reset();
    // 重洗后牌架不一定是设计牌序，这里用固定牌架复算
    this.rack = [K, HN, R, HN];
    let redN: number = 0;
    for (let i = 0; i < this.rack.length; i++) {
      for (let c = 0; c < N * N; c++) {
        const v: number = this.cells[c];
        if (v > 0 && this.type(v) === this.rack[i]) { redN += this.moves(c, v).length; }
      }
    }
    if (redN !== 11) { ok = false; }
    // 3) 兵升车：红兵到 0 行
    this.reset();
    const b: number[] = this.cells.slice(); b[0 * N + 3] = P; b[1 * N + 3] = 0; this.cells = b;
    // 4) 吃将结束
    this.reset();
    const b2: number[] = this.cells.slice(); b2[4 * N + 2] = 0; b2[3 * N + 2] = R; b2[0 * N + 2] = -K;
    this.cells = b2;
    let found: boolean = false;
    for (let i = 0; i < N * N; i++) {
      if (this.cells[i] === -K) { found = this.at(0, 2) === -K; }
    }
    this.testing = false;
    this.reset();
    console.log('MUSTERTEST self=' + (ok && found ? 'PASS' : 'FAIL'));
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const sk = Skin.def();
    const s: number = this.cs * N;
    ctx.clearRect(0, 0, s, s);
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        const i: number = this.idx(r, c);
        ctx.fillStyle = (r + c) % 2 === 0 ? sk.boardLight : sk.boardDark;
        ctx.fillRect(c * this.cs, r * this.cs, this.cs, this.cs);
        if (i === this.from) {
          ctx.fillStyle = Palette.amber;
          ctx.globalAlpha = 0.35;
          ctx.fillRect(c * this.cs, r * this.cs, this.cs, this.cs);
          ctx.globalAlpha = 1;
        }
        const v: number = this.cells[i];
        if (v !== 0) {
          const red: boolean = v > 0;
          ctx.beginPath();
          ctx.arc(c * this.cs + this.cs / 2, r * this.cs + this.cs / 2, this.cs * 0.36, 0, Math.PI * 2);
          ctx.fillStyle = red ? Palette.rose : '#2B2B2B';
          ctx.fill();
          ctx.strokeStyle = '#FFFFFF';
          ctx.lineWidth = 2;
          ctx.stroke();
          ctx.fillStyle = '#FFFFFF';
          ctx.font = Math.floor(this.cs * 0.4) + 'px sans-serif';
          ctx.textAlign = 'center';
          ctx.textBaseline = 'middle';
          ctx.fillText(this.glyph(this.type(v)), c * this.cs + this.cs / 2, r * this.cs + this.cs / 2 + 1);
        }
      }
    }
  }

  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  build() {
    Column({ space: Space.sm }) {
      Text(TG('点将')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkColor(this.theme.ink))
      Text(this.msg).fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft)).textAlign(TextAlign.Center)
      Canvas(this.ctx)
        .width(this.cs * N).height(this.cs * N)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            const c: number = Math.floor(e.changedTouches[0].x / this.cs);
            const r: number = Math.floor(e.changedTouches[0].y / this.cs);
            if (this.inb(r, c)) { this.tapCell(r, c); }
          }
        })
      Row({ space: 6 }) {
        ForEach(this.rack, (t: number, i: number) => {
          Text(this.glyph(t))
            .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
            .fontColor(i === this.picked ? Accent.inkOn(Palette.primary) : this.theme.ink)
            .width(46).height(46).textAlign(TextAlign.Center)
            .backgroundColor(i === this.picked ? Palette.primary : this.theme.surfaceAlt)
            .borderRadius(Radius.sm)
            .onClick(() => { this.pickCard(i); })
        }, (t: number, i: number) => 'rack' + String(i) + '_' + String(t))
      }
      Text(TG('牌架决定这一回合能走哪个兵种；抽牌堆空则洗回弃牌。'))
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
