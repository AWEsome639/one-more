/**
 * Sim / 涂边 —— 6 个点、15 条边，两人轮流涂一条边（2026-12-09，第 380 款）
 *
 * 规则：
 *  · 6 个点排成正六边形，两点之间都有一条边，共 15 条；
 *  · 两人轮流把一条未涂的边涂成自己的颜色（先手暖色、后手冷色）；
 *  · **谁先涂出自己颜色的三角形，谁就输**（误着制）；
 *  · 由拉姆齐 R(3,3)=6：15 条边全部涂完时不可能没有单色三角形 ⇒ 必有输家，无和棋。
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

const N: number = 6;
const EDGES: number[][] = [
  [0, 1], [0, 2], [0, 3], [0, 4], [0, 5],
  [1, 2], [1, 3], [1, 4], [1, 5],
  [2, 3], [2, 4], [2, 5],
  [3, 4], [3, 5],
  [4, 5]
];

/** 三角形 → 三条边在 EDGES 里的下标 */
const TRI: number[][] = (() => {
  const idx = (a: number, b: number): number => {
    const lo = Math.min(a, b); const hi = Math.max(a, b);
    for (let i = 0; i < EDGES.length; i++) {
      if (EDGES[i][0] === lo && EDGES[i][1] === hi) { return i; }
    }
    return -1;
  };
  const out: number[][] = [];
  for (let a = 0; a < N; a++) {
    for (let b = a + 1; b < N; b++) {
      for (let c = b + 1; c < N; c++) {
        out.push([idx(a, b), idx(a, c), idx(b, c)]);
      }
    }
  }
  return out;
})();

@Component
export struct GSim {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private edges: number[] = [];
  @State private turn: number = 1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hotSeat: boolean = false;
  @State private hintEdge: number = -1;

  private cs: number = 320;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 48, Bp.height * 0.56, 520);
    this.cs = Math.max(220, Math.floor(cap));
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
    const e: number[] = [];
    for (let i = 0; i < EDGES.length; i++) { e.push(0); }
    this.edges = e;
    this.turn = 1; this.over = false; this.hintEdge = -1;
    this.msg = TG('先手：涂一条边');
    this.draw();
  }

  private px(i: number): number {
    const ang: number = -Math.PI / 2 + i * Math.PI / 3;
    return this.cs / 2 + Math.cos(ang) * this.cs * 0.38;
  }

  private py(i: number): number {
    const ang: number = -Math.PI / 2 + i * Math.PI / 3;
    return this.cs / 2 + Math.sin(ang) * this.cs * 0.38;
  }

  private draw(): void {
    if (!this.ready) { return; }
    const c = this.ctx;
    const W: number = this.cs;
    c.clearRect(0, 0, W, W);
    // 未涂边（细）与已涂边（粗）
    for (let i = 0; i < EDGES.length; i++) {
      const a: number = EDGES[i][0];
      const b: number = EDGES[i][1];
      c.beginPath();
      c.moveTo(this.px(a), this.py(a));
      c.lineTo(this.px(b), this.py(b));
      if (this.edges[i] === 1) {
        c.strokeStyle = Palette.amber; c.lineWidth = 6;
      } else if (this.edges[i] === 2) {
        c.strokeStyle = Palette.cyan; c.lineWidth = 6;
      } else {
        c.strokeStyle = Skin.def().line; c.lineWidth = 2;
      }
      c.stroke();
    }
    // 点
    for (let i = 0; i < N; i++) {
      c.beginPath();
      c.arc(this.px(i), this.py(i), 7, 0, Math.PI * 2);
      c.fillStyle = Skin.inkColor(this.theme.ink);
      c.fill();
    }
    // 提示边
    if (this.hintEdge >= 0) {
      const a: number = EDGES[this.hintEdge][0];
      const b: number = EDGES[this.hintEdge][1];
      c.beginPath();
      c.moveTo(this.px(a), this.py(a));
      c.lineTo(this.px(b), this.py(b));
      c.strokeStyle = Palette.emerald;
      c.lineWidth = 3;
      c.stroke();
    }
  }

  private completes(i: number, who: number): boolean {
    for (let t = 0; t < TRI.length; t++) {
      const T: number[] = TRI[t];
      if (T.indexOf(i) < 0) { continue; }
      let ok: boolean = true;
      for (let k = 0; k < 3; k++) {
        const e: number = T[k];
        const v: number = e === i ? who : this.edges[e];
        if (v !== who) { ok = false; }
      }
      if (ok) { return true; }
    }
    return false;
  }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 2 || d.charAt(0) !== 'e') { return; }
    const idx: number = Number.parseInt(d.substring(1), 10);
    if (idx < 0 || idx >= EDGES.length || this.edges[idx] !== 0) { return; }
    const save: number = this.turn;
    this.turn = this.myNum() === 1 ? 2 : 1;
    this.play(idx, false);
    this.turn = this.myNum();
    this.draw();
  }

  private play(i: number, recordAction: boolean = true): void {
    if (this.over || i < 0 || i >= EDGES.length || this.edges[i] !== 0) { return; }
    if (recordAction && LanMatch.isActive()) { LanMatch.record('e' + String(i)); }
    const e: number[] = this.edges.slice();
    e[i] = this.turn;
    this.edges = e;
    this.hintEdge = -1;
    this.draw();
    if (this.completes(i, this.turn)) {
      this.finish(this.turn === 1 ? 2 : 1);
      return;
    }
    let full: boolean = true;
    for (let k = 0; k < e.length; k++) { if (e[k] === 0) { full = false; } }
    if (full) { this.finish(0); return; }
    this.turn = this.turn === 1 ? 2 : 1;
    this.msg = this.turn === 1 ? TG('暖色回合：涂一条边') : TG('冷色回合：涂一条边');
    this.draw();
    if (LanMatch.isActive()) { this.turn = this.myNum(); this.draw(); return; }
    if (!this.hotSeat && this.turn === 2) { this.scheduleAi(); }
  }

  private scheduleAi(): void {
    this.cancelAi();
    const lv: number = GameDiff.of('sim');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(lv); }, 360);
  }

  /** AI：先保命（不涂出自家三角），再尽量少给对手做三角的机会 */
  /** 一步的「为什么」：避开三角 / 只能涂了 / 安全涂边（纯函数） */
  private whySim(code: number): string {
    if (code === 1) { return TG('避开三角'); }
    if (code === 2) { return TG('只能涂了'); }
    return TG('安全涂边');
  }

  private runWhyTest(): void {
    const a: boolean = this.whySim(1) === TG('避开三角');
    const b: boolean = this.whySim(2) === TG('只能涂了');
    const c: boolean = this.whySim(3) === TG('安全涂边');
    console.info('SIMWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    const free: number[] = [];
    for (let i = 0; i < EDGES.length; i++) { if (this.edges[i] === 0) { free.push(i); } }
    if (free.length === 0) { return; }
    const safe: number[] = [];
    for (let k = 0; k < free.length; k++) {
      if (!this.completes(free[k], 2)) { safe.push(free[k]); }
    }
    const pool: number[] = safe.length > 0 ? safe : free;
    // 简单档随机；普通/困难偏好"给对手留下更少安全点"的走法
    if (level === 0) {
      this.play(pool[Math.floor(Math.random() * pool.length)]);
      if (!this.over) { this.msg = TG('AI：') + this.whySim(3); }
      return;
    }
    let best: number = pool[0];
    let bestScore: number = 1e9;
    for (let k = 0; k < pool.length; k++) {
      const i: number = pool[k];
      const e: number[] = this.edges.slice();
      e[i] = 2;
      let oppSafe: number = 0;
      for (let j = 0; j < e.length; j++) {
        if (e[j] !== 0) { continue; }
        let bad: boolean = false;
        for (let t = 0; t < TRI.length; t++) {
          const T: number[] = TRI[t];
          if (T.indexOf(j) < 0) { continue; }
          if (e[T[0]] === 1 && e[T[1]] === 1 && e[T[2]] === 1) { bad = true; }
        }
        // 对手把 j 涂成 1 后是否仍安全
        let loses: boolean = false;
        for (let t = 0; t < TRI.length; t++) {
          const T: number[] = TRI[t];
          if (T.indexOf(j) < 0) { continue; }
          let ok: boolean = true;
          for (let q = 0; q < 3; q++) {
            const v: number = T[q] === j ? 1 : e[T[q]];
            if (v !== 1) { ok = false; }
          }
          if (ok) { loses = true; }
        }
        if (!loses) { oppSafe++; }
      }
      const score: number = oppSafe + Math.floor(Math.random() * (level === 1 ? 3 : 0));
      if (score < bestScore) { bestScore = score; best = i; }
    }
    this.play(best);
    if (!this.over) { this.msg = TG('AI：') + this.whySim(safe.length > 0 ? 1 : 2); }
  }

  private hint(): void {
    if (this.over) { return; }
    if (!this.hotSeat && this.turn !== 1) { return; }
    let safe: number = -1;
    for (let i = 0; i < EDGES.length; i++) {
      if (this.edges[i] !== 0) { continue; }
      if (!this.completes(i, this.turn)) { safe = i; break; }
    }
    if (safe < 0) {
      for (let i = 0; i < EDGES.length; i++) { if (this.edges[i] === 0) { safe = i; break; } }
    }
    if (safe < 0) { return; }
    this.hintEdge = safe;
    this.msg = TG('建议：') + String(EDGES[safe][0] + 1) + '–' + String(EDGES[safe][1] + 1) + '（' + TG('不会立刻成三角') + '）';
    this.draw();
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 0 ? TG('和棋') : (winner === 1 ? TG('暖色获胜') : TG('冷色获胜'));
    this.draw();
    const res: GameResult = {
      gameId: 'sim', solved: winner === 1,
      score: winner === 1 ? 480 : (winner === 0 ? 220 : 120),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'sim');
    this.reset();
    this.applyRemote('e3');
    const ok: boolean = this.edges[3] === 2 && this.turn === 1;
    LanMatch.end();
    console.info('SIMLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    this.reset();
    // 1) 三角检测：边 0(0-1)/5(1-2)/1(0-2) 全暖 ⇒ 成三角
    this.edges = [1, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    const a: boolean = this.completes(1, 1) === true;
    // 2) 再涂一条即输的判定
    this.edges = [1, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0];
    const b: boolean = this.completes(5, 1) === true;
    // 3) 空盘开局不应成三角
    this.reset();
    const c: boolean = this.completes(1, 1) === false;
    this.testing = false;
    console.info('SIMTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
    this.reset();
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(this.turn === 1 ? '●' : '●')
          .fontSize(FontSize.sm)
          .fontColor(this.turn === 1 ? Palette.amber : Palette.cyan)
        Text(this.msg)
          .fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
          .maxLines(2).layoutWeight(1)
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button(TG('提示'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(this.hotSeat ? TG('双人') : TG('1 人 + AI'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .fontColor(this.theme.ink)
          .onClick(() => {
            Haptics.tap();
            this.hotSeat = !this.hotSeat;
            this.reset();
            this.msg = this.hotSeat ? TG('双人：轮流涂边') : TG('先手：涂一条边');
          })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Canvas(this.ctx)
        .width(this.cs)
        .height(this.cs)
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Down) { return; }
          if (!this.canAct()) { return; }
          if (this.over) { return; }
          const x: number = e.touches[0].x;
          const y: number = e.touches[0].y;
          let pick: number = -1;
          let best: number = 30;
          for (let i = 0; i < EDGES.length; i++) {
            const ax: number = this.px(EDGES[i][0]);
            const ay: number = this.py(EDGES[i][0]);
            const bx: number = this.px(EDGES[i][1]);
            const by: number = this.py(EDGES[i][1]);
            const dx: number = bx - ax;
            const dy: number = by - ay;
            const len2: number = dx * dx + dy * dy;
            let t: number = ((x - ax) * dx + (y - ay) * dy) / len2;
            t = Math.max(0, Math.min(1, t));
            const qx: number = ax + dx * t;
            const qy: number = ay + dy * t;
            const d: number = Math.sqrt((x - qx) * (x - qx) + (y - qy) * (y - qy));
            if (d < best) { best = d; pick = i; }
          }
          if (pick < 0) { return; }
          Haptics.tap();
          this.play(pick);
        })

      Text(TG('涂出自己颜色的三角形就输；15 条边涂完必分胜负'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
