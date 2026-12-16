/**
 * 打地鼠 / Whac-a-Mole（第 415 款，反应·街机）
 *
 * 规则：30 秒一轮；3×3 洞口，每次随机冒出一只地鼠（不会连续同一洞），停留 upMs 后缩回，间隔 gapMs 再冒下一只；
 *   冒头时点中 +1 分（立即缩回、更快出下一只）；点空记一次 miss 不扣分；30 秒结束按目标分判定通关（solved），score = hits × 10。
 * 难度（GameDiff.of('whac')）：简单 up 1000ms / gap 700ms / 目标 8；普通 850 / 560 / 12；困难 650 / 420 / 16。
 * 自测 WHACKTEST t1..t8；日志 WHACK_SPAWN / WHACK_HIT / WHACKEND。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';

const WHAC_ROUND: number = 30000;

@Component
export struct GWhac {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private phase: number = 0; // 0 待开始 1 进行中 2 结束
  @State private active: number = -1; // 当前冒头洞口（-1 无）
  @State private hits: number = 0;
  @State private misses: number = 0;
  @State private timeLeftMs: number = WHAC_ROUND;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private spawnTimer: number = -1;
  private hideTimer: number = -1;
  private tickTimer: number = -1;
  private lastHole: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }
  aboutToDisappear(): void { this.clearTimers(); }

  // ───────── 纯函数 ─────────

  /** 难度参数：[地鼠停留 ms, 下一次间隔 ms, 目标分] */
  private params(diff: number): number[] {
    if (diff <= 0) { return [1000, 700, 8]; }
    if (diff === 1) { return [850, 560, 12]; }
    return [650, 420, 16];
  }

  private targetOf(diff: number): number { return this.params(diff)[2]; }
  private isSolved(hits: number, diff: number): boolean { return hits >= this.targetOf(diff); }
  private scoreOf(hits: number): number { return hits * 10; }
  private secLeft(ms: number): number { return Math.max(0, Math.ceil(ms / 1000)); }

  /** 随机选洞：r∈[0,1)，排除上一次的洞 last（-1 表示不排除）；返回 0..8 */
  private pickHole(r: number, last: number): number {
    let idx: number = Math.floor(r * 8);
    if (idx < 0) { idx = 0; }
    if (idx > 7) { idx = 7; }
    let h: number = idx;
    if (last >= 0 && h >= last) { h += 1; }
    return h;
  }

  private cells(): number[] { return [0, 1, 2, 3, 4, 5, 6, 7, 8]; }
  private isMole(i: number): boolean { return this.phase === 1 && this.active === i; }

  // ───────── 计时器 ─────────

  private clearTimers(): void {
    if (this.spawnTimer >= 0) { clearTimeout(this.spawnTimer); this.spawnTimer = -1; }
    if (this.hideTimer >= 0) { clearTimeout(this.hideTimer); this.hideTimer = -1; }
    if (this.tickTimer >= 0) { clearInterval(this.tickTimer); this.tickTimer = -1; }
  }

  private reset(): void {
    this.clearTimers();
    this.phase = 0;
    this.active = -1;
    this.hits = 0;
    this.misses = 0;
    this.timeLeftMs = WHAC_ROUND;
    this.lastHole = -1;
    this.msg = TG('30 秒打地鼠：地鼠会从 3×3 的洞口随机冒头，冒头时点它 +1 分；点空不扣分。达到目标分即通关。难度越高：地鼠留得越短、下一次冒头越快、目标分越高。');
    this.tickN++;
  }

  private start(): void {
    if (this.phase !== 0) { return; }
    this.phase = 1;
    this.hits = 0;
    this.misses = 0;
    this.active = -1;
    this.lastHole = -1;
    this.timeLeftMs = WHAC_ROUND;
    this.startedAt = Date.now();
    this.msg = TG('点击冒头的地鼠！');
    this.tickN++;
    this.tickTimer = setInterval(() => {
      if (this.phase !== 1) { return; }
      this.timeLeftMs = Math.max(0, this.timeLeftMs - 250);
      if (this.timeLeftMs <= 0) { this.finish(); }
    }, 250);
    this.scheduleSpawn(500);
  }

  private scheduleSpawn(delay: number): void {
    if (this.spawnTimer >= 0) { clearTimeout(this.spawnTimer); }
    this.spawnTimer = setTimeout(() => { this.spawnTimer = -1; this.spawnMole(); }, delay);
  }

  private spawnMole(): void {
    if (this.phase !== 1 || this.active >= 0) { return; }
    const diff: number = GameDiff.of('whac');
    const p: number[] = this.params(diff);
    const h: number = this.pickHole(Math.random(), this.lastHole);
    this.lastHole = h;
    this.active = h;
    this.tickN++;
    console.info('WHACK_SPAWN hole=' + String(h) + ' diff=' + String(diff) + ' upMs=' + String(p[0]) + ' gapMs=' + String(p[1]) + ' target=' + String(p[2]));
    if (this.hideTimer >= 0) { clearTimeout(this.hideTimer); }
    this.hideTimer = setTimeout(() => {
      this.hideTimer = -1;
      if (this.phase === 1 && this.active === h) {
        this.active = -1;
        this.tickN++;
        this.scheduleSpawn(p[1]);
      }
    }, p[0]);
  }

  /** 点击第 i 个洞：冒头则命中 +1 并立即缩回；空点 miss 不扣分 */
  private whack(i: number): void {
    if (this.phase !== 1) { return; }
    Haptics.tap();
    if (this.active === i && this.active >= 0) {
      this.hits += 1;
      console.info('WHACK_HIT hole=' + String(i) + ' score=' + String(this.hits) + ' elapsedMs=' + String(Date.now() - this.startedAt));
      if (this.hideTimer >= 0) { clearTimeout(this.hideTimer); this.hideTimer = -1; }
      this.active = -1;
      this.tickN++;
      this.scheduleSpawn(180);
    } else {
      this.misses += 1;
      this.tickN++;
    }
  }

  private finish(): void {
    if (this.phase !== 1) { return; }
    this.clearTimers();
    this.phase = 2;
    this.active = -1;
    const diff: number = GameDiff.of('whac');
    const target: number = this.targetOf(diff);
    const solved: boolean = this.isSolved(this.hits, diff);
    const score: number = this.scoreOf(this.hits);
    this.msg = TG('时间到') + ' · ' + TG('击中') + ' ' + String(this.hits) + ' / ' + String(target) + ' · ' + (solved ? TG('达标！') : TG('未达标'));
    this.tickN++;
    console.info('WHACKEND hits=' + String(this.hits) + ' misses=' + String(this.misses) + ' target=' + String(target) + ' solved=' + String(solved) + ' score=' + String(score) + ' diff=' + String(diff));
    LanRace.noteDone();
    const res: GameResult = { gameId: 'whac', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    // t1 三档参数基线
    const p0: number[] = this.params(0);
    const p1: number[] = this.params(1);
    const p2: number[] = this.params(2);
    const t1: boolean = p0[0] === 1000 && p0[1] === 700 && p0[2] === 8 && p1[0] === 850 && p1[1] === 560 && p1[2] === 12
      && p2[0] === 650 && p2[1] === 420 && p2[2] === 16;
    // t2 难度单调：越高难度停留/间隔越短、目标越高
    const t2: boolean = p0[0] > p1[0] && p1[0] > p2[0] && p0[1] > p1[1] && p1[1] > p2[1] && p0[2] < p1[2] && p1[2] < p2[2];
    // t3 目标分判定边界
    const t3: boolean = !this.isSolved(7, 0) && this.isSolved(8, 0) && !this.isSolved(11, 1) && this.isSolved(12, 1)
      && !this.isSolved(15, 2) && this.isSolved(16, 2) && this.targetOf(0) === 8 && this.targetOf(1) === 12 && this.targetOf(2) === 16;
    // t4 pickHole：排除上一次的洞；8 等分 r 恰好覆盖其余 8 个洞
    let pickOk: boolean = true;
    for (let last = 0; last <= 8; last++) {
      const seen: number[] = [];
      for (let k = 0; k < 8; k++) {
        const h: number = this.pickHole(k / 8, last);
        if (h < 0 || h > 8 || h === last || seen.indexOf(h) >= 0) { pickOk = false; }
        seen.push(h);
      }
      if (seen.length !== 8) { pickOk = false; }
    }
    const t4: boolean = pickOk && this.pickHole(0, 4) === 0 && this.pickHole(0.5, 4) === 5 && this.pickHole(0.99, 4) === 8
      && this.pickHole(0.5, -1) === 4 && this.pickHole(0.99, 0) === 8 && this.pickHole(0, 0) === 1;
    // t5 倒计时秒数显示（向上取整）
    const t5: boolean = this.secLeft(30000) === 30 && this.secLeft(29999) === 30 && this.secLeft(25000) === 25 && this.secLeft(1000) === 1
      && this.secLeft(1) === 1 && this.secLeft(0) === 0;
    // t6 得分公式
    const t6: boolean = this.scoreOf(0) === 0 && this.scoreOf(1) === 10 && this.scoreOf(12) === 120 && this.scoreOf(16) === 160;
    // t7 棋盘与时长常量
    const t7: boolean = this.cells().length === 9 && this.cells()[0] === 0 && this.cells()[8] === 8 && WHAC_ROUND === 30000;
    // t8 各难度 0..20 分：达标只在 hits ≥ target 时翻转
    let flipOk: boolean = true;
    for (let d = 0; d <= 2; d++) {
      const tg: number = this.targetOf(d);
      for (let h = 0; h <= 20; h++) {
        if (this.isSolved(h, d) !== (h >= tg)) { flipOk = false; }
      }
    }
    const t8: boolean = flipOk;
    this.testing = false;
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('WHACKTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('打地鼠')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('击中') + ' ' + String(this.hits) + ' / ' + String(this.targetOf(GameDiff.of('whac')))).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(TG('剩余时间') + ' ' + String(this.secLeft(this.timeLeftMs)) + 's').fontSize(FontSize.sm).fontColor(this.theme.ink).layoutWeight(1)
        Text('🐹 ' + String(this.hits) + '  ·  ✗ ' + String(this.misses)).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      Column({ space: Space.xs }) {
        ForEach(this.rows(), (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(this.cols(), (c: number) => {
              Button(this.isMole(r * 3 + c) ? '🐹' : '🕳️').fontSize(this.isMole(r * 3 + c) ? 34 : 24).fontWeight(FontWeight.Bold)
                .backgroundColor(this.isMole(r * 3 + c) ? Palette.amber : this.theme.surfaceAlt)
                .fontColor(this.isMole(r * 3 + c) ? '#FFFFFF' : this.theme.inkSoft).height(84).layoutWeight(1)
                .enabled(this.phase === 1)
                .onClick(() => { this.whack(r * 3 + c); })
            }, (c: number) => 'cell' + String(r) + '_' + String(c))
          }
          .width('100%')
        }, (r: number) => 'row' + String(r))
      }
      .width('100%')

      if (this.phase === 0) {
        Button(TG('开始游戏')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
          .backgroundColor(Palette.violet).height(46).width('100%')
          .onClick(() => { Haptics.tap(); this.start(); })
      }

      Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).width('100%')
        .onClick(() => { Haptics.tap(); this.reset(); })

      Text(TG('规则：30 秒内点中冒头的地鼠得分，点空不扣分；达到目标分（简单 8 / 普通 12 / 困难 16）即通关。'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(3)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }

  private rows(): number[] { return [0, 1, 2]; }
  private cols(): number[] { return [0, 1, 2]; }
}
