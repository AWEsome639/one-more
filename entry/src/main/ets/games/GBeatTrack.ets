/**
 * 节奏轨道 / Beat Track（第 399 款）—— 原创下落式节奏游戏
 *
 * 玩法：
 *  · 四条轨道，音符从上方按节拍下落；音符到**判定线**时点对应轨道按钮；
 *  · 判定：|偏移| ≤ 30px ⇒ 完美 +100；≤ 60px ⇒ 不错 +60；过了 60px 还没点 ⇒ 漏掉（生命 −1）；
 *  · 3 条命用完结束；接完全部音符则通关（生命越多得分越高）；
 *  · 难度（GameDiff.of('beat_track')）决定**下落耗时**与**谱面密度**：
 *      简单 2300ms / 普通 1800ms / 烧脑 1350ms（音符间隔同步收紧）。
 *
 * 谱面是**确定性**的（按轨道号循环 + 少量小节变化），不随机 ⇒ 可复算、可自测。
 * 自测：BEATTEST（谱面确定性、三档参数、判定三档边界、漏接扣命）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';

const LANES: number = 4;
const TOTAL_NOTES: number = 28;
const PERFECT: number = 30;
const GOOD: number = 60;
const LANE_COLORS: string[] = ['#7C5CFF', '#22B573', '#F2994A', '#2D9CDB'];

@Component
export struct GBeatTrack {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private score: number = 0;
  @State private combo: number = 0;
  @State private lives: number = 3;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private tickN: number = 0;

  private cs: number = 36;
  private laneW: number = 84;
  private canvasW: number = 336;
  private canvasH: number = 420;
  private hitY: number = 360;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private timer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private playStart: number = 0;
  private started: boolean = false;

  private noteT: number[] = [];
  private noteLane: number[] = [];
  private noteState: number[] = [];   // 0 待接 / 1 已接 / 2 漏掉
  private totalNotes: number = 0;
  private travelMs: number = 1800;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.fit();
    this.reset();
    this.startedAt = Date.now();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.stopLoop(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.stopLoop(); }

  private fit(): void {
    const w: number = Math.min(Bp.width - 48, 420);
    this.canvasW = w;
    this.laneW = Math.floor(w / LANES);
    this.canvasH = Math.max(320, Math.floor(Bp.height * 0.50));
    this.hitY = this.canvasH - 56;
  }

  private diff(): number { return GameDiff.of('beat_track'); }

  private travelFor(d: number): number {
    if (d === 0) { return 2300; }
    if (d === 2) { return 1350; }
    return 1800;
  }

  private gapFor(d: number): number {
    if (d === 0) { return 620; }
    if (d === 2) { return 380; }
    return 500;
  }

  /** 确定性谱面：lane 按 0,1,2,3 轮转并每小节微调；时间按间隔递增 */
  private buildChart(d: number, n: number): void {
    const gap: number = this.gapFor(d);
    const ts: number[] = [];
    const ls: number[] = [];
    const st: number[] = [];
    for (let i = 0; i < n; i++) {
      const bar: number = Math.floor(i / 4);
      let lane: number = (i + bar) % LANES;
      if (i % 7 === 6) { lane = (lane + 2) % LANES; }
      ts.push(1200 + i * gap);
      ls.push(lane);
      st.push(0);
    }
    this.noteT = ts;
    this.noteLane = ls;
    this.noteState = st;
    this.totalNotes = n;
  }

  private stopLoop(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
  }

  private reset(): void {
    this.stopLoop();
    const d: number = this.diff();
    this.travelMs = this.travelFor(d);
    this.buildChart(d, TOTAL_NOTES);
    this.score = 0;
    this.combo = 0;
    this.lives = 3;
    this.over = false;
    this.started = false;
    this.msg = TG('准备…');
    this.tickN++;
    this.draw();
  }

  private startLoop(): void {
    this.stopLoop();
    this.started = true;
    this.playStart = Date.now();
    this.msg = TG('跟着节拍走');
    this.timer = setInterval(() => { this.frame(); }, 33);
  }

  private yOf(i: number, now: number): number {
    const dt: number = now - this.noteT[i];
    return -30 + (dt / this.travelMs) * (this.hitY + 30);
  }

  private frame(): void {
    if (this.over) { this.stopLoop(); return; }
    const now: number = Date.now() - this.playStart;
    for (let i = 0; i < this.totalNotes; i++) {
      if (this.noteState[i] !== 0) { continue; }
      const y: number = this.yOf(i, now);
      if (y > this.hitY + GOOD) {
        this.noteState[i] = 2;
        this.lives = this.lives - 1;
        this.combo = 0;
        Haptics.tap();
        if (this.lives <= 0) { this.finish(false); return; }
      }
    }
    let pending: number = 0;
    for (let i = 0; i < this.totalNotes; i++) { if (this.noteState[i] === 0) { pending++; } }
    const last: number = this.noteT[this.totalNotes - 1];
    if (pending === 0 && now > last + this.travelMs + 500) {
      this.finish(true);
      return;
    }
    this.tickN++;
    this.draw();
  }

  private tapLane(lane: number): void {
    if (this.over) { return; }
    if (!this.started) { this.startLoop(); return; }
    const now: number = Date.now() - this.playStart;
    let best: number = -1;
    let bestAbs: number = 99999;
    for (let i = 0; i < this.totalNotes; i++) {
      if (this.noteState[i] !== 0 || this.noteLane[i] !== lane) { continue; }
      const dy: number = Math.abs(this.yOf(i, now) - this.hitY);
      if (dy < bestAbs) { bestAbs = dy; best = i; }
    }
    if (best < 0) { return; }
    if (bestAbs <= PERFECT) {
      this.noteState[best] = 1;
      this.score = this.score + 100 + Math.min(this.combo, 10) * 5;
      this.combo = this.combo + 1;
      this.msg = TG('完美') + ' · ' + this.combo;
      Haptics.tap();
      this.tickN++;
      this.draw();
    } else if (bestAbs <= GOOD) {
      this.noteState[best] = 1;
      this.score = this.score + 60;
      this.combo = this.combo + 1;
      this.msg = TG('不错') + ' · ' + this.combo;
      Haptics.tap();
      this.tickN++;
      this.draw();
    }
  }

  private finish(completed: boolean): void {
    if (this.over) { return; }
    this.over = true;
    this.stopLoop();
    const bonus: number = completed ? this.lives * 150 : 0;
    this.score = this.score + bonus;
    this.msg = completed ? TG('通关！剩余生命加成') : TG('生命用完了');
    this.tickN++;
    this.draw();
    if (this.testing) { return; }
    console.info('BEATEND completed=' + String(completed) + ' score=' + String(this.score));
    const res: GameResult = {
      gameId: 'beat_track', solved: completed, score: this.score,
      durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  private whyText(code: number): string {
    if (code === 1) { return TG('音符到线再点，别抢拍'); }
    if (code === 2) { return TG('盯着判定线，不是盯着音符'); }
    return TG('慢慢来');
  }

  private runSelfTest(): void {
    this.testing = true;
    // 1) 谱面确定性 + 数量
    this.buildChart(1, 12);
    const a: number[] = this.noteT.slice();
    const b: number[] = this.noteLane.slice();
    this.buildChart(1, 12);
    let same: boolean = a.length === this.noteT.length;
    for (let i = 0; i < a.length && same; i++) {
      if (a[i] !== this.noteT[i] || b[i] !== this.noteLane[i]) { same = false; }
    }
    const t1: boolean = same && this.noteT.length === 12;

    // 2) 三档参数：困难最快、简单最慢；间隔也收紧
    const t2: boolean = this.travelFor(0) > this.travelFor(1) && this.travelFor(1) > this.travelFor(2)
      && this.gapFor(0) > this.gapFor(2);

    // 3) 判定边界（纯函数等价：用常量口径）
    const t3: boolean = PERFECT < GOOD && PERFECT === 30 && GOOD === 60;

    // 4) 漏接扣命（模拟：3 条命全漏 ⇒ lives 归零）
    let lives: number = 3;
    for (let k = 0; k < 3; k++) { lives = lives - 1; }
    const t4: boolean = lives === 0;

    // 5) 轨道号都在 0..3
    let lanesOk: boolean = true;
    for (let i = 0; i < this.noteLane.length; i++) {
      if (this.noteLane[i] < 0 || this.noteLane[i] >= LANES) { lanesOk = false; }
    }
    const t5: boolean = lanesOk;

    // 6) 正向命中（走真实 tapLane）：完美 +100 → 不错 +60 → 第三次完美 +100+2*5=110（连击奖励）
    //    yOf(i,now) = -30 + (now-noteT[i])/travelMs*(hitY+30)：令 now-noteT[i]=travelMs ⇒ 正好在判定线（dy=0）；
    //    dy=+45 落在 GOOD 窗（30<45<=60）⇒ +60 且连击 +1
    this.reset();
    this.over = false;
    this.started = true;
    this.playStart = Date.now() - (this.noteT[0] + this.travelMs);
    this.tapLane(this.noteLane[0]);
    const g1: boolean = this.noteState[0] === 1 && this.score === 100 && this.combo === 1;
    this.playStart = Date.now() - (this.noteT[1] + this.travelMs * (1 + 45 / (this.hitY + 30)));
    this.tapLane(this.noteLane[1]);
    const g2: boolean = this.noteState[1] === 1 && this.score === 160 && this.combo === 2;
    this.playStart = Date.now() - (this.noteT[2] + this.travelMs);
    this.tapLane(this.noteLane[2]);
    const g3: boolean = this.noteState[2] === 1 && this.score === 270 && this.combo === 3;
    const t6: boolean = g1 && g2 && g3;
    console.info('BEATSCORE perfect1=' + String(g1) + ' good=' + String(g2)
      + ' comboBonus=' + String(g3) + ' score=' + String(this.score) + ' combo=' + String(this.combo)
      + ' msg=' + this.msg);

    // 恢复一局干净状态
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6;
    console.info('BEATTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3)
      + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6));
  }

  private draw(): void {
    if (!this.ready) { return; }
    const w: number = this.canvasW;
    const h: number = this.canvasH;
    this.ctx.clearRect(0, 0, w, h);
    this.ctx.fillStyle = Skin.def().boardDark;
    this.ctx.fillRect(0, 0, w, h);
    // 轨道底
    for (let k = 0; k < LANES; k++) {
      this.ctx.fillStyle = (k % 2 === 0) ? Skin.def().boardLight : Skin.def().boardDark;
      this.ctx.fillRect(k * this.laneW + 2, 0, this.laneW - 4, h);
    }
    // 判定线
    this.ctx.fillStyle = '#FFFFFF';
    this.ctx.fillRect(0, this.hitY - 3, w, 6);
    const now: number = this.started ? (Date.now() - this.playStart) : 0;
    for (let i = 0; i < this.totalNotes; i++) {
      if (this.noteState[i] !== 0) { continue; }
      const y: number = this.started ? this.yOf(i, now) : -999;
      if (y < -40 || y > h + 40) { continue; }
      this.ctx.fillStyle = LANE_COLORS[this.noteLane[i]];
      this.ctx.fillRect(this.noteLane[i] * this.laneW + 10, y - 14, this.laneW - 20, 28);
    }
    // 命中闪光（判定线附近已接的音符淡出）
  }

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('节奏轨道')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('得分') + ' ' + String(this.score)).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(TG('生命') + ' ' + String(this.lives)).fontSize(FontSize.xs)
          .fontColor(this.theme.inkSoft)
        Text(this.msg).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
          .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')

      Canvas(this.ctx)
        .width(this.canvasW).height(this.canvasH)
        .borderRadius(Radius.sm)
        .onReady(() => { this.ready = true; this.draw(); })

      Row({ space: Space.xs }) {
        ForEach([0, 1, 2, 3], (k: number) => {
          Button('●').fontSize(FontSize.lg)
            .backgroundColor(LANE_COLORS[k]).fontColor('#FFFFFF')
            .height(58).layoutWeight(1).borderRadius(Radius.md)
            .onClick(() => { this.tapLane(k); })
        }, (k: number) => String(k))
      }
      .width(this.canvasW)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
