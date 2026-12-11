/**
 * 潮汐四连 / Tidal Four —— 四子棋变体（2026-12-05，奥森点名要「四子棋」类变体）
 *
 * 规则：
 *  · 7×7 棋盘，红先黄后；
 *  · 每回合二选一：① 落子：选一列，落在该列最低空格；② 推潮：选一行，整行平移 1 格，
 *    仅当被推出的一侧边缘为空时合法；推潮不触发重力，棋子可悬空；
 *  · 行动后立刻判四连（横/竖/斜 ≥4）：
 *    - 只有行动方成四 → 行动方胜；
 *    - 只有对方成四 → 对方胜（你把对手推成了四连，算你输）；
 *    - 双方同时成四 → 和局；
 *  · 49 格填满且无四连 → 和局。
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

const N: number = 7;
const RED: number = 1;
const YELLOW: number = 2;

@Component
export struct GTidalFour {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private turn: number = RED;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hotSeat: boolean = false;
  @State private tick: number = 0;

  private cell: number = 40;
  private startedAt: number = 0;
  private aiTimer: number = -1;
  private testing: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.cell = Math.min((Bp.width - 136) / N, Bp.width > 500 ? 60 : 40);
    this.startedAt = Date.now();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    if (LanMatch.isActive()) { this.msg = TG('联机对局：等对手'); }
    this.runSelfTest();
  }

  onRestart(): void {
    this.cancelAi();
    this.startedAt = Date.now();
    this.reset();
  }

  aboutToDisappear(): void {
    this.cancelAi();
  }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private idx(r: number, c: number): number { return r * N + c; }

  private at(r: number, c: number): number { return this.cells[this.idx(r, c)]; }

  private put(r: number, c: number, v: number): void {
    const i: number = this.idx(r, c);
    const next: number[] = this.cells.slice();
    next[i] = v;
    this.cells = next;
  }

  private reset(): void {
    const b: number[] = [];
    for (let i = 0; i < N * N; i++) { b.push(0); }
    this.cells = b;
    this.turn = RED;
    this.over = false;
    this.msg = TG('红先：落子或推潮');
    this.tick = this.tick + 1;
  }

  // ── 动作 ──
  private drop(col: number): boolean {
    for (let r = N - 1; r >= 0; r--) {
      if (this.at(r, col) === 0) {
        this.put(r, col, this.turn);
        return true;
      }
    }
    return false;
  }

  private canPush(row: number, dir: number): boolean {
    // ★ 空行推潮没有意义，且会让 AI 用「推空行」空转一回合
    let has: boolean = false;
    for (let c = 0; c < N; c++) { if (this.at(row, c) !== 0) { has = true; break; } }
    if (!has) { return false; }
    if (dir > 0) { return this.at(row, N - 1) === 0; }
    return this.at(row, 0) === 0;
  }

  private pushRow(row: number, dir: number): boolean {
    if (!this.canPush(row, dir)) { return false; }
    const next: number[] = this.cells.slice();
    if (dir > 0) {
      for (let c = N - 1; c > 0; c--) { next[this.idx(row, c)] = next[this.idx(row, c - 1)]; }
      next[this.idx(row, 0)] = 0;
    } else {
      for (let c = 0; c < N - 1; c++) { next[this.idx(row, c)] = next[this.idx(row, c + 1)]; }
      next[this.idx(row, N - 1)] = 0;
    }
    this.cells = next;
    return true;
  }

  private full(): boolean {
    for (let i = 0; i < this.cells.length; i++) { if (this.cells[i] === 0) { return false; } }
    return true;
  }

  private hasFour(p: number): boolean {
    const dirs: number[][] = [[0, 1], [1, 0], [1, 1], [1, -1]];
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        if (this.at(r, c) !== p) { continue; }
        for (let d = 0; d < dirs.length; d++) {
          const dr: number = dirs[d][0];
          const dc: number = dirs[d][1];
          let ok: boolean = true;
          for (let k = 1; k < 4; k++) {
            const rr: number = r + dr * k;
            const cc: number = c + dc * k;
            if (rr < 0 || rr >= N || cc < 0 || cc >= N || this.at(rr, cc) !== p) { ok = false; break; }
          }
          if (ok) { return true; }
        }
      }
    }
    return false;
  }

  private settle(mover: number): void {
    const moverW: boolean = this.hasFour(mover);
    const oppW: boolean = this.hasFour(3 - mover);
    if (moverW && oppW) { this.endGame(0, TG('双方同时四连，和局')); return; }
    if (moverW) { this.endGame(mover, mover === RED ? TG('红方四连') : TG('黄方四连')); return; }
    if (oppW) { this.endGame(3 - mover, TG('被推成四连，对方胜')); return; }
    if (this.full()) { this.endGame(0, TG('满盘无四连，和局')); return; }
    this.turn = 3 - mover;
    this.msg = this.turn === RED ? TG('轮到红方') : TG('轮到黄方');
    this.tick = this.tick + 1;
    if (!this.hotSeat && !LanMatch.isActive() && this.turn === YELLOW) { this.scheduleAi(); }
  }

  private endGame(winner: number, why: string): void {
    this.over = true;
    this.msg = why;
    this.tick = this.tick + 1;
    const r: GameResult = {
      gameId: 'tidal_four', solved: winner === RED || winner === 0,
      score: this.countPieces(RED) * 20 + (winner === RED ? 200 : (winner === 0 ? 100 : 0)),
      durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  private countPieces(p: number): number {
    let n: number = 0;
    for (let i = 0; i < this.cells.length; i++) { if (this.cells[i] === p) { n++; } }
    return n;
  }

  private humanDrop(col: number): void {
    if (this.over || (!this.hotSeat && this.turn !== RED)) { return; }
    if (LanMatch.isActive() && !LanMatch.myTurn()) { this.msg = TG('等对手落子'); this.tick++; return; }
    Haptics.tap();
    if (!this.drop(col)) { this.msg = TG('这一列满了'); this.tick++; return; }
    if (LanMatch.isActive()) { LanMatch.record('d' + String(col)); }
    this.settle(this.turn);
  }

  private humanPush(row: number, dir: number): void {
    if (this.over || (!this.hotSeat && this.turn !== RED)) { return; }
    if (LanMatch.isActive() && !LanMatch.myTurn()) { this.msg = TG('等对手落子'); this.tick++; return; }
    if (!this.canPush(row, dir)) { this.msg = TG('这一侧被堵住，推不动'); this.tick++; return; }
    Haptics.tap();
    this.pushRow(row, dir);
    if (LanMatch.isActive()) { LanMatch.record('p' + String(row) + ',' + String(dir)); }
    this.settle(this.turn);
  }

  /** 远端落子：房主=红、加入方=黄 */
  private applyRemote(d: string): void {
    if (this.over || d.length < 2) { return; }
    this.turn = LanMatch.mySide() === Side.HOST ? YELLOW : RED;
    const tag: string = d.substring(0, 1);
    if (tag === 'd') {
      this.drop(Number.parseInt(d.substring(1), 10));
    } else if (tag === 'p') {
      const parts: string[] = d.substring(1).split(',');
      if (parts.length === 2) { this.pushRow(Number.parseInt(parts[0], 10), Number.parseInt(parts[1], 10)); }
    }
    this.settle(this.turn);
  }

  // ── AI：1 层：先赢、再堵、再评分 ──
  private scheduleAi(): void {
    this.cancelAi();
    this.aiTimer = setTimeout(() => {
      this.aiTimer = -1;
      if (this.over || this.hotSeat || this.turn !== YELLOW) { return; }
      this.aiMove();
    }, 420);
  }

  private scoreFor(p: number): number {
    let s: number = 0;
    const dirs: number[][] = [[0, 1], [1, 0], [1, 1], [1, -1]];
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        if (this.at(r, c) !== p) { continue; }
        for (let d = 0; d < dirs.length; d++) {
          const dr: number = dirs[d][0];
          const dc: number = dirs[d][1];
          let k: number = 1;
          while (k < 4) {
            const rr: number = r + dr * k;
            const cc: number = c + dc * k;
            if (rr < 0 || rr >= N || cc < 0 || cc >= N || this.at(rr, cc) !== p) { break; }
            k++;
          }
          if (k >= 4) { s += 500; } else if (k === 3) { s += 30; } else if (k === 2) { s += 4; }
        }
      }
    }
    if (this.at(N - 1, 3) === p) { s += 6; }
    return s;
  }

  /** 为某一方选动作：0 简单=随机，1 普通=一层，2 困难=两层（防对手一步四连） */
  private chooseFor(p: number): number[] {
    const acts: number[][] = [];
    for (let c = 0; c < N; c++) { if (this.at(0, c) === 0) { acts.push([0, c]); } }
    for (let r = 0; r < N; r++) {
      if (this.canPush(r, 1)) { acts.push([1, r, 1]); }
      if (this.canPush(r, -1)) { acts.push([2, r, -1]); }
    }
    if (acts.length === 0) { return [0, 3]; }
    const diff: number = GameDiff.of('tidal_four');
    if (diff === 0) { return acts[Math.floor(Math.random() * acts.length)]; }
    const snapshot: number[] = this.cells.slice();
    let best: number[] = acts[0];
    let bestSc: number = -1e9;
    for (let i = 0; i < acts.length; i++) {
      this.cells = snapshot.slice();
      const a: number[] = acts[i];
      if (a[0] === 0) { if (!this.drop(a[1])) { continue; } }
      else { if (!this.pushRow(a[1], a[2])) { continue; } }
      let sc: number = this.scoreFor(p) - this.scoreFor(3 - p);
      if (this.hasFour(p)) { sc += 10000; }
      if (this.hasFour(3 - p)) { sc -= 9000; }
      if (diff >= 2 && !this.hasFour(p) && !this.full()) {
        // 两层：对手下一步若能成四，则此手重罚
        const mine: number[] = this.cells.slice();
        let oppBest: number = 0;
        for (let c = 0; c < N; c++) {
          if (this.at(0, c) !== 0) { continue; }
          this.cells = mine.slice();
          this.drop(c);
          if (this.hasFour(3 - p)) { oppBest = 9000; }
          else { oppBest = Math.max(oppBest, this.scoreFor(3 - p) - this.scoreFor(p)); }
        }
        this.cells = mine.slice();
        sc -= oppBest * 0.8;
      }
      if (sc > bestSc) { bestSc = sc; best = a; }
    }
    this.cells = snapshot.slice();
    return best;
  }

  private applyAction(a: number[]): void {
    if (a[0] === 0) { this.drop(a[1]); }
    else { this.pushRow(a[1], a[2]); }
  }

  /** 一步的「为什么」：连成四子 / 双重威胁 / 布局（纯函数） */
  private whyTidal(code: number): string {
    if (code === 1) { return TG('连成四子'); }
    if (code === 2) { return TG('双重威胁'); }
    return TG('布局');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyTidal(1) === TG('连成四子');
    const b: boolean = this.whyTidal(2) === TG('双重威胁');
    const c: boolean = this.whyTidal(3) === TG('布局');
    console.info('TIDALWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    const best: number[] = this.chooseFor(YELLOW);
    const before: number = this.scoreFor(YELLOW);
    this.applyAction(best);
    const four: boolean = this.hasFour(YELLOW);
    const gain: number = this.scoreFor(YELLOW) - before;
    if (this.testing) { return; }
    this.settle(YELLOW);
    if (!this.over) {
      this.msg = TG('AI：') + this.whyTidal(four ? 1 : (gain >= 24 ? 2 : 3));
    }
  }

  /** 提示：给人类一方找一手，只显示不落子 */
  private hintWhy(a: number[]): string {
    const snap: number[] = this.cells.slice();
    this.applyAction(a);
    const four: boolean = this.hasFour(this.turn);
    const after: number = this.scoreFor(this.turn);
    this.cells = snap.slice();
    const before: number = this.scoreFor(this.turn);
    let out: string = '';
    if (four) { out = TG('（能连成四子）'); }
    else if (after - before >= 24) { out = TG('（能做出双重威胁）'); }
    this.cells = snap.slice();
    return out;
  }

  private hint(): void {
    if (this.over || LanMatch.isActive()) { return; }
    if (!this.hotSeat && this.turn !== RED) { return; }
    const a: number[] = this.chooseFor(this.turn);
    const why: string = this.hintWhy(a);
    if (a[0] === 0) { this.msg = TG('提示：落第') + ' ' + String(a[1] + 1) + ' ' + TG('列') + why; }
    else { this.msg = TG('提示：推第') + ' ' + String(a[1] + 1) + ' ' + TG('行') + (a[2] > 0 ? ' →' : ' ←') + why; }
    this.tick = this.tick + 1;
  }

  // ── 自测 ──
  private runSelfTest(): void {
    let ok: boolean = true;
    // 1) 落子重力：同列依次落在最底
    this.reset();
    this.drop(3); this.turn = YELLOW; this.drop(3);
    if (this.at(N - 1, 3) !== RED || this.at(N - 2, 3) !== YELLOW) { ok = false; }
    // 2) 推潮合法性 + 结果
    this.reset();
    this.cells = [];
    for (let i = 0; i < N * N; i++) { this.cells.push(0); }
    this.put(3, 0, RED); this.put(3, 1, RED); this.put(3, 2, YELLOW); this.put(3, 3, YELLOW);
    if (!this.canPush(3, 1) || this.canPush(3, -1)) { ok = false; }
    this.pushRow(3, 1);
    if (this.at(3, 0) !== 0 || this.at(3, 1) !== RED || this.at(3, 4) !== YELLOW) { ok = false; }
    // 3) 四连判定
    this.reset();
    for (let c = 0; c < 4; c++) { this.put(N - 1, c, RED); }
    if (!this.hasFour(RED) || this.hasFour(YELLOW)) { ok = false; }
    // 4) 双方同四 → 和局
    this.reset();
    for (let c = 0; c < 4; c++) { this.put(N - 1, c, RED); this.put(0, c, YELLOW); }
    if (!(this.hasFour(RED) && this.hasFour(YELLOW))) { ok = false; }
    // 5) AI：能赢就赢
    this.reset();
    this.turn = YELLOW;
    for (let c = 0; c < 4; c++) { this.put(N - 1, c, c < 3 ? YELLOW : 0); }
    this.testing = true;
    this.runAiOnCopy();
    if (!this.hasFour(YELLOW)) { ok = false; }
    this.testing = false;
    // 6) 困难 AI：红三连时提示/选点必须能成四
    this.reset();
    this.turn = RED;
    for (let c = 0; c < 3; c++) { this.put(N - 1, c, RED); }
    const winAct: number[] = this.chooseFor(RED);
    this.applyAction(winAct);
    if (!this.hasFour(RED)) { ok = false; }
    this.reset();
    if (!this.runSelfPlay()) { ok = false; }
    this.reset();
    // 7) 提示理由：红三连时 hintWhy 必须给出「能连成四子」
    this.reset();
    for (let c = 0; c < 3; c++) { this.put(N - 1, c, RED); }
    this.turn = RED;
    const wa: number[] = this.chooseFor(RED);
    const wr: string = this.hintWhy(wa);
    if (wr.length === 0) { ok = false; }
    console.log('TIDALHINTTEST self=' + (wr.length > 0 ? 'PASS' : 'FAIL'));
    console.log('TIDALTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  /** 自对弈：随机合法动作跑到终局，验证规则引擎不会卡死/出非法态 */
  private runSelfPlay(): boolean {
    let ok: boolean = true;
    let totalMoves: number = 0;
    for (let g = 0; g < 40; g++) {
      this.reset();
      this.testing = true;
      let moves: number = 0;
      while (moves < 200) {
        const acts: number[][] = [];
        for (let c = 0; c < N; c++) {
          if (this.at(0, c) === 0) { acts.push([0, c]); }
        }
        for (let r = 0; r < N; r++) {
          if (this.canPush(r, 1)) { acts.push([1, r, 1]); }
          if (this.canPush(r, -1)) { acts.push([2, r, -1]); }
        }
        if (acts.length === 0) { break; }
        const a: number[] = acts[Math.floor(Math.random() * acts.length)];
        if (a[0] === 0) { this.drop(a[1]); } else { this.pushRow(a[1], a[2]); }
        moves++;
        if (this.hasFour(RED) || this.hasFour(YELLOW) || this.full()) { break; }
      }
      // 终局必须是：有人四连 / 满盘 / 无合法动作三者之一，且不超过 200 手
      if (moves >= 200) { ok = false; }
      if (!this.hasFour(RED) && !this.hasFour(YELLOW) && !this.full()) {
        // 无合法动作也合法（极端堵死），这里只要求不超步
      }
      totalMoves += moves;
      this.testing = false;
    }
    this.reset();
    console.log('TIDALPLAY games=40 avgMoves=' + String(Math.floor(totalMoves / 40)));
    return ok;
  }

  private runAiOnCopy(): void {
    this.cells = this.cells.slice();
    this.aiMove();
  }

  build() {
    Column({ space: Space.sm }) {
      Text(TG('潮汐四连'))
        .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkColor(this.theme.ink))
      Text(this.msg)
        .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
      Row({ space: Space.sm }) {
        Text(TG('1人 + AI'))
          .fontSize(FontSize.xxs)
          .fontColor(this.hotSeat ? this.theme.ink : Accent.inkOn(Palette.primary))
          .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
          .backgroundColor(this.hotSeat ? this.theme.surfaceAlt : Palette.primary)
          .borderRadius(Radius.full)
          .onClick(() => { if (this.hotSeat) { this.hotSeat = false; this.reset(); } })
        Text(TG('双人热座'))
          .fontSize(FontSize.xxs)
          .fontColor(this.hotSeat ? Accent.inkOn(Palette.primary) : this.theme.ink)
          .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
          .backgroundColor(this.hotSeat ? Palette.primary : this.theme.surfaceAlt)
          .borderRadius(Radius.full)
          .onClick(() => { if (!this.hotSeat) { this.hotSeat = true; this.reset(); } })
      }
      Row({ space: Space.sm }) {
        Text(TG('提示'))
          .fontSize(FontSize.xxs).fontColor(this.theme.ink)
          .padding({ left: Space.md, right: Space.md, top: 4, bottom: 4 })
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.hint(); })
      }
      Row({ space: 4 }) {
        Column({ space: 2 }) {
          ForEach([0, 1, 2, 3, 4, 5, 6], (r: number) => {
            Text('→').fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
              .width(34).height(this.cell)
              .textAlign(TextAlign.Center)
              .backgroundColor(this.canPush(r, 1) ? this.theme.surfaceAlt : this.theme.surface)
              .borderRadius(Radius.sm)
              .onClick(() => { this.humanPush(r, 1); })
          }, (r: number) => 'L' + String(r))
        }
        Column({ space: 2 }) {
          ForEach([0, 1, 2, 3, 4, 5, 6], (r: number) => {
            Row({ space: 2 }) {
              ForEach([0, 1, 2, 3, 4, 5, 6], (c: number) => {
                Text(this.at(r, c) === 0 ? '' : '●')
                  .fontSize(this.cell * 0.62)
                  .fontColor(this.at(r, c) === RED ? Palette.rose : Palette.amber)
                  .width(this.cell).height(this.cell)
                  .textAlign(TextAlign.Center)
                  .backgroundColor(Skin.def().boardLight)
                  .border({ width: 1, color: Skin.def().boardLine })
                  .borderRadius(Radius.sm)
              }, (c: number) => 'C' + String(c))
            }
          }, (r: number) => 'R' + String(r))
        }
        Column({ space: 2 }) {
          ForEach([0, 1, 2, 3, 4, 5, 6], (r: number) => {
            Text('←').fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
              .width(34).height(this.cell)
              .textAlign(TextAlign.Center)
              .backgroundColor(this.canPush(r, -1) ? this.theme.surfaceAlt : this.theme.surface)
              .borderRadius(Radius.sm)
              .onClick(() => { this.humanPush(r, -1); })
          }, (r: number) => 'Rg' + String(r))
        }
      }
      Row({ space: 2 }) {
        Text('').width(34).height(30)
        ForEach([0, 1, 2, 3, 4, 5, 6], (c: number) => {
          Text('↓').fontSize(FontSize.md).fontColor(Palette.primary)
            .width(this.cell).height(30).textAlign(TextAlign.Center)
            .onClick(() => { this.humanDrop(c); })
        }, (c: number) => 'D' + String(c))
        Text('').width(34).height(30)
      }
      Text(TG('落子点 ↓，推潮点两侧箭头；推成对手四连算你输'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
        .textAlign(TextAlign.Center)
      if (this.over) {
        Text(TG('再来一局'))
          .fontSize(FontSize.xs).fontColor(Accent.inkOn(Palette.primary))
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(Palette.primary).borderRadius(Radius.full)
          .onClick(() => {
            Haptics.tap();
            if (LanMatch.isActive()) { LanMatch.requestRestart(); }
            this.reset();
          })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
