/**
 * Hex / 六角连 —— 11×11 菱形棋盘，两边相连（2026-12-09，第 383 款）
 *
 * 规则：
 *  · 11×11 菱形棋盘；先手暖色要把它的一条边（左→右）连起来，
 *    后手冷色要把另一条边（上→下）连起来；
 *  · 每回合在任意空格落一子；同色相邻（六方向）形成连通块；
 *  · 先把自己两条对边连成一体者获胜；Hex 无和棋（由六角格拓扑保证）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { promptAction } from '@kit.ArkUI';
import { Skin } from '../core/Skin';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanMatch, Side } from '../core/LanMatch';
import { LanRace } from '../core/LanRace';

const N: number = 11;
const CELLS: number = N * N;

@Component
export struct GHex {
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
  private off: number = 6;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private history: number[] = [];
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 32, Bp.height * 0.6);
    this.cs = Math.max(22, Math.floor((cap - this.off * 2) / (N + (N - 1) * 0.5)));
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    LanMatch.setUndoHandlers(() => { this.askLanUndo(); }, (ok: boolean) => { if (ok) { this.applyLanUndo(); } });
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) { this.msg = TG('联机对局：等对手'); }
    this.startedAt = Date.now();
  }

  aboutToDisappear(): void { this.cancelAi(); }

  onRestart(): void { this.cancelAi(); this.testing = false; this.reset(); this.startedAt = Date.now(); }

  private canLanUndo(): boolean {
    if (!LanMatch.isActive() || this.over || this.history.length === 0) { return false; }
    const last: number = this.history[this.history.length - 1];
    return last >= 0 && this.cells[last] === this.myNum();
  }

  private askLanUndo(): void {
    promptAction.showDialog({
      title: TG('悔棋'),
      message: TG('对手请求悔棋，同意吗？'),
      buttons: [{ text: TG('拒绝'), color: '#888888' }, { text: TG('同意'), color: '#2E7D32' }]
    }).then((res: promptAction.ShowDialogSuccessResponse) => {
      if (res.index === 1) {
        this.applyLanUndo();
        LanMatch.answerUndo(true);
      } else {
        LanMatch.answerUndo(false);
      }
    }).catch(() => { LanMatch.answerUndo(false); });
  }

  private applyLanUndo(): void {
    if (this.history.length === 0) { return; }
    const idx: number = this.history[this.history.length - 1];
    const removed: number = this.cells[idx];
    this.history.splice(this.history.length - 1, 1);
    const c: number[] = this.cells.slice();
    if (idx >= 0 && idx < c.length) { c[idx] = 0; }
    this.cells = c;
    this.over = false;
    this.turn = this.myNum();
    const owner: Side = removed === this.myNum() ? LanMatch.mySide()
      : (LanMatch.mySide() === Side.HOST ? Side.GUEST : Side.HOST);
    LanMatch.setTurn(owner);
    this.msg = TG('已同意悔棋，该你落子');
    this.draw();
  }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    const c: number[] = [];
    for (let i = 0; i < CELLS; i++) { c.push(0); }
    this.cells = c;
    this.history = [];
    this.turn = 1; this.over = false; this.hintCell = -1;
    this.msg = TG('暖色：把左右两边连起来');
    this.draw();
  }

  private cx(c: number, r: number): number { return this.off + (c + r * 0.5) * this.cs + this.cs / 2; }
  private cy(c: number, r: number): number { return this.off + r * this.cs * 0.9 + this.cs / 2; }
  private boardW(): number { return this.off * 2 + (N + (N - 1) * 0.5) * this.cs; }
  private boardH(): number { return this.off * 2 + (N * 0.9 + 0.1) * this.cs; }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const W: number = this.boardW();
    const H: number = this.boardH();
    ctx.clearRect(0, 0, W, H);
    ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
    ctx.fillRect(0, 0, W, H);
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        const i: number = r * N + c;
        const x: number = this.cx(c, r);
        const y: number = this.cy(c, r);
        ctx.beginPath();
        ctx.moveTo(x, y - this.cs * 0.42);
        ctx.lineTo(x + this.cs * 0.46, y - this.cs * 0.2);
        ctx.lineTo(x + this.cs * 0.46, y + this.cs * 0.2);
        ctx.lineTo(x, y + this.cs * 0.42);
        ctx.lineTo(x - this.cs * 0.46, y + this.cs * 0.2);
        ctx.lineTo(x - this.cs * 0.46, y - this.cs * 0.2);
        ctx.closePath();
        ctx.fillStyle = this.cells[i] === 1 ? Palette.amber : (this.cells[i] === 2 ? Palette.cyan : Skin.altBg(this.theme.surfaceAlt));
        ctx.fill();
        ctx.strokeStyle = Skin.def().line;
        ctx.lineWidth = 1;
        ctx.stroke();
      }
    }
    if (this.hintCell >= 0) {
      const r: number = Math.floor(this.hintCell / N);
      const c: number = this.hintCell % N;
      ctx.beginPath();
      ctx.arc(this.cx(c, r), this.cy(c, r), this.cs * 0.46, 0, Math.PI * 2);
      ctx.strokeStyle = Palette.emerald;
      ctx.lineWidth = 3;
      ctx.stroke();
    }
  }

  /** 六方向邻居 */
  private nbrs(i: number): number[] {
    const r: number = Math.floor(i / N);
    const c: number = i % N;
    const out: number[] = [];
    const d: number[][] = [[0, -1], [0, 1], [-1, 0], [-1, 1], [1, -1], [1, 0]];
    for (let k = 0; k < d.length; k++) {
      const rr: number = r + d[k][0];
      const cc: number = c + d[k][1];
      if (rr >= 0 && rr < N && cc >= 0 && cc < N) { out.push(rr * N + cc); }
    }
    return out;
  }

  private connected(who: number): boolean {
    const seen: boolean[] = [];
    for (let i = 0; i < CELLS; i++) { seen.push(false); }
    const q: number[] = [];
    // 暖色：从左列出发，连到右列
    if (who === 1) {
      for (let r = 0; r < N; r++) {
        const i: number = r * N;
        if (this.cells[i] === 1) { q.push(i); seen[i] = true; }
      }
      while (q.length > 0) {
        const cur: number = q.shift() as number;
        if (cur % N === N - 1) { return true; }
        const ns: number[] = this.nbrs(cur);
        for (let k = 0; k < ns.length; k++) {
          const n: number = ns[k];
          if (!seen[n] && this.cells[n] === 1) { seen[n] = true; q.push(n); }
        }
      }
      return false;
    }
    // 冷色：从上排出发，连到下排
    for (let c = 0; c < N; c++) {
      const i: number = c;
      if (this.cells[i] === 2) { q.push(i); seen[i] = true; }
    }
    while (q.length > 0) {
      const cur: number = q.shift() as number;
      if (Math.floor(cur / N) === N - 1) { return true; }
      const ns: number[] = this.nbrs(cur);
      for (let k = 0; k < ns.length; k++) {
        const n: number = ns[k];
        if (!seen[n] && this.cells[n] === 2) { seen[n] = true; q.push(n); }
      }
    }
    return false;
  }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 2 || d.charAt(0) !== 'c') { return; }
    const idx: number = Number.parseInt(d.substring(1), 10);
    if (idx < 0 || idx >= CELLS || this.cells[idx] !== 0) { return; }
    const save: number = this.turn;
    this.turn = this.myNum() === 1 ? 2 : 1;
    this.place(idx, false);
    this.turn = this.myNum();
    this.draw();
  }

  private place(i: number, recordAction: boolean = true): void {
    if (this.over || i < 0 || i >= CELLS || this.cells[i] !== 0) { return; }
    if (recordAction && LanMatch.isActive()) { LanMatch.record('c' + String(i)); }
    const c: number[] = this.cells.slice();
    c[i] = this.turn;
    this.cells = c;
    this.history.push(i);
    this.hintCell = -1;
    this.draw();
    if (this.connected(this.turn)) { this.finish(this.turn); return; }
    this.turn = this.turn === 1 ? 2 : 1;
    this.msg = this.turn === 1 ? TG('暖色：把左右两边连起来') : TG('冷色：把上下两边连起来');
    this.draw();
    if (LanMatch.isActive()) { this.turn = this.myNum(); this.draw(); return; }
    if (!this.hotSeat && this.turn === 2) { this.scheduleAi(); }
  }

  private scheduleAi(): void {
    this.cancelAi();
    const lv: number = GameDiff.of('hex');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(lv); }, 360);
  }

  /** 用「到目标边的连通距离」评分：自己越近越好、对手越远越好 */
  private distTo(who: number, side: number): number {
    // side 1 = 暖色左→右；2 = 冷色上→下；空位可走（代价 1），异色不可走
    const dist: number[] = [];
    const seen: number[] = [];
    for (let i = 0; i < CELLS; i++) { dist.push(9999); seen.push(9999); }
    const q: number[] = [];
    if (who === 1) {
      for (let r = 0; r < N; r++) {
        const i: number = r * N;
        if (this.cells[i] !== 2) { dist[i] = this.cells[i] === 1 ? 0 : 1; q.push(i); }
      }
    } else {
      for (let c = 0; c < N; c++) {
        const i: number = c;
        if (this.cells[i] !== 1) { dist[i] = this.cells[i] === 2 ? 0 : 1; q.push(i); }
      }
    }
    // 简单 Dijkstra（边权 0/1）
    while (q.length > 0) {
      let bi: number = 0;
      for (let k = 1; k < q.length; k++) { if (dist[q[k]] < dist[q[bi]]) { bi = k; } }
      const cur: number = q.splice(bi, 1)[0];
      const ns: number[] = this.nbrs(cur);
      for (let k = 0; k < ns.length; k++) {
        const n: number = ns[k];
        if (this.cells[n] === (who === 1 ? 2 : 1)) { continue; }
        const w: number = this.cells[n] === who ? 0 : 1;
        if (dist[cur] + w < dist[n]) { dist[n] = dist[cur] + w; q.push(n); }
      }
    }
    let best: number = 9999;
    if (who === 1) {
      for (let r = 0; r < N; r++) {
        const i: number = r * N + (N - 1);
        if (dist[i] < best) { best = dist[i]; }
      }
    } else {
      for (let c = 0; c < N; c++) {
        const i: number = (N - 1) * N + c;
        if (dist[i] < best) { best = dist[i]; }
      }
    }
    return best;
  }

  /** 一步的「为什么」（纯函数，可复算） */
  private whyHex(code: number): string {
    if (code === 1) { return TG('缩短连接'); }
    if (code === 2) { return TG('挡住你的路'); }
    return TG('扩张');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyHex(1) === TG('缩短连接');
    const b: boolean = this.whyHex(2) === TG('挡住你的路');
    const c: boolean = this.whyHex(3) === TG('扩张');
    console.log('HEXWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL') + ' own=' + String(a) + ' block=' + String(b));
  }

  private aiMove(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    const free: number[] = [];
    for (let i = 0; i < CELLS; i++) { if (this.cells[i] === 0) { free.push(i); } }
    if (free.length === 0) { return; }
    if (level === 0) { this.place(free[Math.floor(Math.random() * free.length)]); return; }
    let best: number = free[0];
    let bestScore: number = -1e9;
    for (let k = 0; k < free.length; k++) {
      const i: number = free[k];
      const c: number[] = this.cells.slice();
      c[i] = 2;
      // 临时落子评分
      const save: number[] = this.cells;
      this.cells = c;
      const mine: number = this.distTo(2, 2);
      const theirs: number = this.distTo(1, 1);
      this.cells = save;
      const sc: number = -mine * 2 - theirs + Math.random() * (level === 1 ? 2 : 0);
      if (sc > bestScore) { bestScore = sc; best = i; }
    }
    const mineBefore: number = this.distTo(2, 2);
    const theirsBefore: number = this.distTo(1, 1);
    this.place(best);
    if (!this.over) {
      const mineAfter: number = this.distTo(2, 2);
      const theirsAfter: number = this.distTo(1, 1);
      let code: number = 3;
      if (mineAfter < mineBefore) { code = 1; } else if (theirsAfter > theirsBefore) { code = 2; }
      this.msg = TG('AI：') + this.whyHex(code);
    }
  }

  private hint(): void {
    if (this.over) { return; }
    if (!this.hotSeat && this.turn !== 1) { return; }
    const save: number[] = this.cells;
    let best: number = -1;
    let bestScore: number = -1e9;
    for (let i = 0; i < CELLS; i++) {
      if (this.cells[i] !== 0) { continue; }
      const c: number[] = this.cells.slice();
      c[i] = this.turn;
      this.cells = c;
      const mine: number = this.distTo(this.turn, this.turn);
      const theirs: number = this.distTo(this.turn === 1 ? 2 : 1, this.turn === 1 ? 2 : 1);
      this.cells = save;
      const sc: number = -mine * 2 - theirs;
      if (sc > bestScore) { bestScore = sc; best = i; }
    }
    if (best < 0) { return; }
    this.hintCell = best;
    this.msg = TG('建议：') + String(Math.floor(best / N) + 1) + ',' + String(best % N + 1);
    this.draw();
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 1 ? TG('左右连通，暖色获胜') : TG('上下连通，冷色获胜');
    this.draw();
    const res: GameResult = {
      gameId: 'hex', solved: winner === 1,
      score: winner === 1 ? 600 : 140,
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'hex');
    this.reset();
    this.applyRemote('c60');
    const ok: boolean = this.cells[60] === 2 && this.turn === 1;
    LanMatch.end();
    console.info('HEXLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    const c: number[] = [];
    for (let i = 0; i < CELLS; i++) { c.push(0); }
    // 暖色一条横贯：每行第 0 列都放 1 不够（左列 → 需要连到右列）
    // 直接铺一整行：第 0 行全暖 ⇒ 左列到右列连通
    for (let k = 0; k < N; k++) { c[k] = 1; }
    this.cells = c;
    const a: boolean = this.connected(1) === true;
    // 冷色未连
    const b: boolean = this.connected(2) === false;
    // 空盘不连通
    this.cells = [];
    for (let i = 0; i < CELLS; i++) { this.cells.push(0); }
    const d: boolean = this.connected(1) === false && this.connected(2) === false;
    this.testing = false;
    console.info('HEXTEST self=' + ((a && b && d) ? 'PASS' : 'FAIL'));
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
        Button(TG('悔棋'))
          .visibility(LanMatch.isActive() ? Visibility.Visible : Visibility.None)
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => {
            if (!LanMatch.isActive() || !this.canLanUndo()) { return; }
            Haptics.tap();
            LanMatch.requestUndo();
          })

        Button(this.hotSeat ? TG('双人') : TG('1 人 + AI'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => {
            Haptics.tap();
            this.hotSeat = !this.hotSeat;
            this.reset();
            this.msg = this.hotSeat ? TG('双人：轮流落子') : TG('暖色：把左右两边连起来');
          })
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
          for (let r = 0; r < N; r++) {
            for (let c = 0; c < N; c++) {
              const dx: number = x - this.cx(c, r);
              const dy: number = y - this.cy(c, r);
              const d: number = dx * dx + dy * dy;
              if (d < best) { best = d; pick = r * N + c; }
            }
          }
          if (pick < 0 || best > this.cs * this.cs) { return; }
          Haptics.tap();
          this.place(pick);
        })

      Text(TG('先把自己两条对边连成一线；Hex 没有和棋'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
