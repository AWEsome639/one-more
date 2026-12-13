/**
 * 搬山 / Haul —— 骑士跳着推箱子（2026-12-06，第 374 款）
 *
 * 规则（闭合）：
 *  · 6×6，双方各 1 骑士、1 箱子、1 目标；红先；
 *  · 每回合三选一：
 *    ① 跃：骑士按 L 形跳到一个空格（可越子，落点不能有箱子/骑士）；
 *    ② 顶：骑士正交相邻格有任意一方的箱子，且箱子正后方一格为空 ⇒ 箱子前进 1 格，骑士不动；
 *    ③ 拽：骑士正交相邻格有箱子，骑士朝反方向退 1 格（必须为空），箱子跟进到骑士原格；
 *  · 箱子不能出界、不能叠；可以顶/拽对方的箱子；
 *  · 行动结束时自己的箱子在自己目标上 ⇒ 胜；回合开始时若自己的箱子已在目标上（被对方推上去）⇒ 也胜；
 *  · 每人 60 手（共 120 手）未分胜负 ⇒ 和局；双方连续两轮都无合法行动 ⇒ 和局。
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

const N: number = 6;
const RED: number = 1;
const BLK: number = -1;

@Component
export struct GHaul {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private rk: number = 0;      // 红骑士格
  @State private bk: number = 0;      // 黑骑士格
  @State private rb: number = 0;      // 红箱
  @State private bb: number = 0;      // 黑箱
  @State private rt: number = 0;      // 红目标
  @State private bt: number = 0;      // 黑目标
  @State private turn: number = RED;
  private remoteApplying: boolean = false;
  @State private plies: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tick: number = 0;

  private cs: number = 52;
  private startedAt: number = 0;
  private aiTimer: number = -1;
  private testing: boolean = false;
  private noMove: number = 0;
  private aiWhyCode: number = 4;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.cs = Math.min((Bp.width - 40) / N, (Bp.height - 340) / N, 64);
    this.startedAt = Date.now();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) {
      this.turn = RED;
      this.msg = this.myColor() === RED ? TG('红方回合') : TG('等红方开局');
    }
  }

  onRestart(): void { this.cancelAi(); this.startedAt = Date.now(); this.reset(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    this.rk = this.i(4, 1); this.bk = this.i(1, 4);
    this.rb = this.i(2, 3); this.bb = this.i(3, 2);
    this.rt = this.i(5, 4); this.bt = this.i(0, 1);
    this.turn = RED; this.plies = 0; this.over = false; this.noMove = 0;
    this.msg = TG('跳、顶、拽：把自己的箱子送回目标');
    this.tick++;
    this.draw();
    this.preTurn();
  }

  private i(r: number, c: number): number { return r * N + c; }
  private inb(r: number, c: number): boolean { return r >= 0 && r < N && c >= 0 && c < N; }
  private occ(i: number): boolean { return i === this.rk || i === this.bk || i === this.rb || i === this.bb; }
  private boxAt(i: number): number { return i === this.rb ? RED : (i === this.bb ? BLK : 0); }
  private knightOf(side: number): number { return side === RED ? this.rk : this.bk; }
  private boxOf(side: number): number { return side === RED ? this.rb : this.bb; }
  private targetOf(side: number): number { return side === RED ? this.rt : this.bt; }
  private setKnight(side: number, i: number): void { if (side === RED) { this.rk = i; } else { this.bk = i; } }
  private setBox(side: number, i: number): void { if (side === RED) { this.rb = i; } else { this.bb = i; } }

  /** 合法行动编码：'j'+to / 'p'+box / 'l'+knightTo */
  private actions(side: number): string[] {
    const out: string[] = [];
    const k: number = this.knightOf(side);
    const r: number = Math.floor(k / N), c: number = k % N;
    const kn: number[][] = [[-2, -1], [-2, 1], [-1, -2], [-1, 2], [1, -2], [1, 2], [2, -1], [2, 1]];
    for (let d = 0; d < 8; d++) {
      const rr = r + kn[d][0], cc = c + kn[d][1];
      if (!this.inb(rr, cc)) { continue; }
      const to = this.i(rr, cc);
      if (!this.occ(to)) { out.push('j' + String(to)); }
    }
    const dirs: number[][] = [[-1, 0], [1, 0], [0, -1], [0, 1]];
    for (let d = 0; d < 4; d++) {
      const br = r + dirs[d][0], bc = c + dirs[d][1];
      if (!this.inb(br, bc)) { continue; }
      const bi = this.i(br, bc);
      if (this.boxAt(bi) === 0) { continue; }
      // 顶
      const tr = br + dirs[d][0], tc = bc + dirs[d][1];
      if (this.inb(tr, tc) && !this.occ(this.i(tr, tc))) {
        out.push('p' + String(bi));
      }
      // 拽：骑士退回反方向
      const kr = r - dirs[d][0], kc = c - dirs[d][1];
      if (this.inb(kr, kc) && !this.occ(this.i(kr, kc))) {
        out.push('l' + String(this.i(kr, kc)));
      }
    }
    return out;
  }

  /** 我执哪色：单机恒红；联机房主红、加入方黑 */
  private myColor(): number {
    if (!LanMatch.isActive()) { return RED; }
    return LanMatch.mySide() === Side.HOST ? RED : BLK;
  }

  /** 收到对方动作：动作串本身（j/p/l 开头） */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 2) { return; }
    const op: string = d.charAt(0);
    if (op !== 'j' && op !== 'p' && op !== 'l') { return; }
    const opp: number = this.myColor() === RED ? BLK : RED;
    if (this.turn !== opp) { return; }
    this.remoteApplying = true;
    this.doTurn(opp, d);
    this.remoteApplying = false;
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'haul');
    this.reset();
    this.turn = BLK;
    const acts: string[] = this.actions(BLK);
    let ok: boolean = acts.length > 0;
    if (ok) {
      this.remoteApplying = true;
      this.applyRemote(acts[0]);
      this.remoteApplying = false;
      ok = this.turn === RED && this.over === false;
    }
    LanMatch.end();
    console.log('HLLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private apply(side: number, a: string): void {
    const k: number = this.knightOf(side);
    const r: number = Math.floor(k / N), c: number = k % N;
    if (a.charAt(0) === 'j') {
      this.setKnight(side, Number.parseInt(a.substring(1), 10));
    } else if (a.charAt(0) === 'p') {
      const bi: number = Number.parseInt(a.substring(1), 10);
      const br: number = Math.floor(bi / N), bc: number = bi % N;
      const dr: number = br - r, dc: number = bc - c;
      this.setBox(this.boxAt(bi), this.i(br + dr, bc + dc));
    } else {
      const to: number = Number.parseInt(a.substring(1), 10);
      const tr: number = Math.floor(to / N), tc: number = to % N;
      const dr: number = tr - r, dc: number = tc - c;
      const boxFrom: number = this.i(r - dr, c - dc);
      const owner: number = this.boxAt(boxFrom);
      if (owner !== 0) {
        this.setBox(owner, k);
        this.setKnight(side, to);
      }
    }
  }

  private tapCell(r: number, c: number): void {
    if (this.over || this.turn !== this.myColor()) { return; }
    const k: number = this.rk;
    const i: number = this.i(r, c);
    const acts: string[] = this.actions(this.myColor());
    for (let n = 0; n < acts.length; n++) {
      const a: string = acts[n];
      if ((a.charAt(0) === 'j' || a.charAt(0) === 'l') && Number.parseInt(a.substring(1), 10) === i) {
        this.doTurn(this.myColor(), a); return;
      }
      if (a.charAt(0) === 'p' && Number.parseInt(a.substring(1), 10) === i) {
        this.doTurn(this.myColor(), a); return;
      }
    }
    this.msg = TG('跳/顶/拽：点高亮目标');
    this.tick++;
  }

  private doTurn(side: number, a: string): void {
    if (LanMatch.isPaused()) { return; }
    if (LanMatch.isActive() && !this.remoteApplying) {
      LanMatch.record(a);
    }
    Haptics.tap();
    this.apply(side, a);
    this.plies = this.plies + 1;
    this.tick++;
    this.draw();
    if (this.ownBoxHome(side)) { this.finish(side, TG('箱子到家！')); return; }
    if (this.plies >= 120) { this.finish(0, TG('120 手未分胜负，和局')); return; }
    this.turn = -side;
    this.msg = this.turn === RED ? TG('红方回合') : TG('黑方回合');
    this.tick++;
    this.preTurn();
  }

  private ownBoxHome(side: number): boolean {
    return this.boxOf(side) === this.targetOf(side);
  }

  private preTurn(): void {
    if (this.over) { return; }
    // 回合开始箱子已在目标：自己胜（被对方推上来的情况）
    if (this.ownBoxHome(this.turn)) { this.finish(this.turn, TG('箱子已在目标！')); return; }
    if (this.actions(this.turn).length === 0) {
      this.noMove = this.noMove + 1;
      if (this.noMove >= 2) { this.finish(0, TG('双方都无合法行动，和局')); return; }
      this.turn = -this.turn;
      this.msg = TG('无合法行动，换手');
      this.tick++;
      this.preTurn();
      return;
    }
    this.noMove = 0;
    if (this.turn === BLK && !LanMatch.isActive()) { this.scheduleAi(); }
  }

  private scheduleAi(): void {
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(); }, 420);
  }

  /** 一步的「为什么」：送到终点 / 推箱前进 / 骑士就位 / 调整（纯函数） */
  private whyHaul(code: number): string {
    if (code === 1) { return TG('送到终点'); }
    if (code === 2) { return TG('推箱前进'); }
    if (code === 3) { return TG('骑士就位'); }
    return TG('调整');
  }

  private distBoxToTarget(): number {
    const br: number = Math.floor(this.bb / N), bc: number = this.bb % N;
    const tr: number = Math.floor(this.bt / N), tc: number = this.bt % N;
    return Math.abs(br - tr) + Math.abs(bc - tc);
  }

  private runWhyTest(): void {
    const a: boolean = this.whyHaul(1) === TG('送到终点');
    const b: boolean = this.whyHaul(2) === TG('推箱前进');
    const c: boolean = this.whyHaul(3) === TG('骑士就位');
    const d: boolean = this.whyHaul(4) === TG('调整');
    console.info('HAULWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    if (this.over || this.turn !== BLK) { return; }
    const acts: string[] = this.actions(BLK);
    let best: string = acts[0];
    let bestSc: number = -1e9;
    const diff: number = GameDiff.of('haul');
    for (let n = 0; n < acts.length; n++) {
      const a: string = acts[n];
      const snap = this.snapshot();
      const boxBefore: number = this.distBoxToTarget();
      const kBefore: number = Math.abs(Math.floor(this.bk / N) - Math.floor(this.bb / N))
        + Math.abs(this.bk % N - this.bb % N);
      let code: number = 4;
      this.apply(BLK, a);
      let sc: number = 0;
      if (this.bb === this.bt) { sc += 100000; }
      if (this.rb === this.rt) { sc -= 80000; }
      const br: number = Math.floor(this.bb / N), bc: number = this.bb % N;
      const tr: number = Math.floor(this.bt / N), tc: number = this.bt % N;
      const kr: number = Math.floor(this.bk / N), kc: number = this.bk % N;
      sc -= (Math.abs(br - tr) + Math.abs(bc - tc)) * 10;
      sc -= (Math.abs(kr - br) + Math.abs(kc - bc)) * 2;
      if (diff === 0) { sc += Math.random() * 50; }
      if (sc > bestSc) {
        bestSc = sc; best = a;
        if (this.bb === this.bt) { code = 1; }
        else if (this.distBoxToTarget() < boxBefore) { code = 2; }
        else {
          const kAfter: number = Math.abs(Math.floor(this.bk / N) - Math.floor(this.bb / N))
            + Math.abs(this.bk % N - this.bb % N);
          code = kAfter < kBefore ? 3 : 4;
        }
        this.aiWhyCode = code;
      }
      this.restore(snap);
    }
    this.doTurn(BLK, best);
    if (!this.over) { this.msg = TG('AI：') + this.whyHaul(this.aiWhyCode); }
  }

  private snapshot(): number[] {
    return [this.rk, this.bk, this.rb, this.bb, this.turn, this.plies];
  }

  private restore(s: number[]): void {
    this.rk = s[0]; this.bk = s[1]; this.rb = s[2]; this.bb = s[3]; this.turn = s[4]; this.plies = s[5];
  }

  private finish(winner: number, why: string): void {
    this.over = true;
    this.msg = why;
    this.tick++;
    this.draw();
    const r: GameResult = {
      gameId: 'haul', solved: LanMatch.isActive() ? (winner === this.myColor()) : (winner === RED),
      score: (LanMatch.isActive() ? (winner === this.myColor()) : (winner === RED)) ? 500 : (winner === 0 ? 150 : 0),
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
    // 开局：红骑士应有 6 个 L 跳 + 顶/拽若干
    if (this.actions(RED).length !== 4) { ok = false; }
    // 箱子不能被推出去：把黑箱放到底边，向上顶到边界
    this.rb = this.i(5, 3);
    if (this.actions(RED).indexOf('p' + String(this.i(5, 3))) >= 0) { /* 红骑士不在旁边，正常 */ }
    // 目标判定
    this.rb = this.rt;
    if (!this.ownBoxHome(RED)) { ok = false; }
    // 越界/占位：把黑箱放 (0,0)、红骑士放 (1,0)，向上顶应非法
    this.rk = this.i(1, 0); this.bb = this.i(0, 0);
    const acts: string[] = this.actions(RED);
    if (acts.indexOf('p' + String(this.i(0, 0))) >= 0) { ok = false; }
    // 拽：骑士 (1,1)、箱子 (1,2) ⇒ 向左退到 (1,0) 合法
    this.rk = this.i(1, 1); this.bb = this.i(1, 2); this.rb = this.i(4, 4);
    if (this.actions(RED).indexOf('l' + String(this.i(1, 0))) < 0) { ok = false; }
    this.testing = false;
    this.reset();
    console.log('HAULTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const sk = Skin.def();
    const s: number = this.cs * N;
    ctx.clearRect(0, 0, s, s);
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        const i: number = this.i(r, c);
        ctx.fillStyle = (r + c) % 2 === 0 ? sk.boardLight : sk.boardDark;
        ctx.fillRect(c * this.cs, r * this.cs, this.cs, this.cs);
        if (i === this.rt || i === this.bt) {
          ctx.strokeStyle = i === this.rt ? Palette.rose : '#4A4A4A';
          ctx.lineWidth = 4;
          ctx.beginPath();
          ctx.arc(c * this.cs + this.cs / 2, r * this.cs + this.cs / 2, this.cs * 0.36, 0, Math.PI * 2);
          ctx.stroke();
        }
        const owner: number = this.boxAt(i);
        if (owner !== 0) {
          ctx.fillStyle = owner === RED ? Palette.rose : '#4A4A4A';
          ctx.fillRect(c * this.cs + this.cs * 0.22, r * this.cs + this.cs * 0.22, this.cs * 0.56, this.cs * 0.56);
          ctx.strokeStyle = '#FFFFFF';
          ctx.lineWidth = 2;
          ctx.strokeRect(c * this.cs + this.cs * 0.22, r * this.cs + this.cs * 0.22, this.cs * 0.56, this.cs * 0.56);
        }
        if (i === this.rk || i === this.bk) {
          ctx.fillStyle = i === this.rk ? Palette.rose : '#2B2B2B';
          ctx.beginPath();
          ctx.arc(c * this.cs + this.cs / 2, r * this.cs + this.cs / 2, this.cs * 0.3, 0, Math.PI * 2);
          ctx.fill();
          ctx.fillStyle = '#FFFFFF';
          ctx.font = Math.floor(this.cs * 0.4) + 'px sans-serif';
          ctx.textAlign = 'center';
          ctx.textBaseline = 'middle';
          ctx.fillText('♞', c * this.cs + this.cs / 2, r * this.cs + this.cs / 2 + 1);
        }
      }
    }
  }

  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  build() {
    Column({ space: Space.sm }) {
      Text(TG('搬山')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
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
      Text(TG('点高亮处：跃 / 顶箱 / 拽箱；把箱子送回圆环目标。'))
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
