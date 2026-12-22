/**
 * RC592: Whac新增第十三选择 origami「折纸风铃·九窝探头」；原创虚构纸艺手作风第三宿主；亮奶油和纸/浅桃纸窝靛蓝印，暗深靛外壳/蓝靛纸窝珊瑚印；r6计数纸笺/按钮、r14纸窝；全18语；纯展示不改随机九窝/30秒/目标/命中空点/计分/WHACK日志。
 * RC565: 把 RC557 原创全龄复古街坊茶餐厅「茶餐厅·伙记手记」diner 宇宙跨到第二款 Whac-a-Mole：新题「茶餐厅·九笼早市」；展示层暖奶白/烤棕/奶茶金/瓷青配色、徽章、圆角仅diner分支；不改30秒/九洞/目标/AI/计分/日志。
 * RC563: 把 RC562 原创全龄「潮汐手记·灯塔守夜」tide 宇宙跨到第二款 Whac-a-Mole：新题「潮汐手记·九窗灯语」；展示层配色/徽章/排版仅tide分支，不改30秒/九洞/目标/AI/计分/日志。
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
import { GameStyle } from '../core/GameStyle';
import { BaghStyle } from '../core/BaghStyle';
import { WhacStyle } from '../core/WhacStyle';

const WHAC_ROUND: number = 30000;

@Component
export struct GWhac {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @StorageProp('style_whac') private styleRaw: string = 'standard';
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
  @State private pickerOpen: boolean = false;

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

  // ───────── 风格包（RC542 第二款游戏竖切片；仅展示层，不改玩法/计分/日志）─────────
  // 非标准包按 phase/hits/misses/timeLeftMs 实时渲染，切换风格立即换语气且不打断计时；standard 走原版原始界面。

  private pack(): string { return GameStyle.normalize('whac', this.styleRaw); }
  private isStd(): boolean { return this.pack() === 'standard'; }
  private curTarget(): number { return this.targetOf(GameDiff.of('whac')); }
  private solvedNow(): boolean { return this.isSolved(this.hits, GameDiff.of('whac')); }

  private skInk(): string { if (this.pack() === 'origami') { return this.cardsDark() ? '#FBF1DB' : '#14213D'; } if (this.pack() === 'jungle') { return this.cardsDark() ? '#F8FBEA' : '#1C2B1E'; } if (this.pack() === 'tide') { return this.cardsDark() ? '#F8FBEA' : '#1C2B1E'; } if (this.pack() === 'diner') { return this.cardsDark() ? '#FFF3D0' : '#2B1B12'; } return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { if (this.pack() === 'origami') { return this.cardsDark() ? '#C9D4E2' : '#4F5D73'; } if (this.pack() === 'jungle') { return this.cardsDark() ? '#D9E9D0' : '#3F5647'; } if (this.pack() === 'tide') { return this.cardsDark() ? '#D9E9D0' : '#3F5647'; } if (this.pack() === 'diner') { return this.cardsDark() ? '#E8D5B5' : '#6B4F3A'; } return Skin.inkSoftColor(this.theme.inkSoft); }
  private skSurface(): string { if (this.pack() === 'origami') { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)) ? '#14213D' : '#FBF1DB'; } return Skin.surfaceBg(this.theme.surface); }
  private skPanel(): string { if (this.pack() === 'origami') { return this.cardsDark() ? '#172A46' : '#FDE3C8'; } if (this.pack() === 'jungle') { return this.cardsDark() ? '#13271F' : '#F8F3D4'; } if (this.pack() === 'tide') { return this.cardsDark() ? '#0D2530' : '#E4F5F2'; } if (this.pack() === 'diner') { return this.cardsDark() ? '#2A1C16' : '#FFF3D0'; } return Skin.altBg(this.theme.surfaceAlt); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }

  private accentFor(p: string): string {
    if (p === 'origami') { return this.cardsDark() ? '#FF8A75' : '#1F4E79'; }
    if (p === 'brat') { return this.cardsDark() ? '#F9A8D4' : '#BE185D'; }
    if (p === 'nonsense') { return this.cardsDark() ? '#C7D2FE' : '#3730A3'; }
    if (p === 'chibi') { return this.cardsDark() ? '#5EEAD4' : '#0F766E'; }
    if (p === 'bulletin') { return this.cardsDark() ? '#FDA4AF' : '#9F1239'; }
    if (p === 'chuuni') { return this.cardsDark() ? '#FCA5A5' : '#B91C1C'; }
    if (p === 'jianghu') { return this.cardsDark() ? '#FCD34D' : '#92400E'; }
    if (p === 'cyber') { return this.cardsDark() ? '#38BDF8' : '#0369A1'; }
    if (p === 'maid') { return this.cardsDark() ? '#A3E635' : '#3F6212'; }
    if (p === 'buzz') { return this.cardsDark() ? '#F0ABFC' : '#A21CAF'; }
    if (p === 'jungle') { return this.cardsDark() ? '#D9E86B' : '#176B4D'; }
    if (p === 'tide') { return this.cardsDark() ? '#FFD27A' : '#0B5F73'; }
    if (p === 'diner') { return this.cardsDark() ? '#FFD166' : '#8A4B2A'; }
    return this.cardsDark() ? '#C4B5FD' : '#6D28D9';
  }
  private styAccent(): string { return this.accentFor(this.pack()); }
  private onAccent(): string {
    if (this.pack() === 'origami') { return this.cardsDark() ? '#14213D' : '#FFF9EC'; }
    if (!this.cardsDark()) { return '#FFFFFF'; }
    const p: string = this.pack();
    if (p === 'brat') { return '#3B0A1E'; }
    if (p === 'nonsense') { return '#1E1B4B'; }
    if (p === 'chibi') { return '#053B37'; }
    if (p === 'bulletin') { return '#3B0713'; }
    if (p === 'chuuni') { return '#3B0A0A'; }
    if (p === 'jianghu') { return '#3B2405'; }
    if (p === 'cyber') { return '#06263D'; }
    if (p === 'maid') { return '#1A2E05'; }
    if (p === 'buzz') { return '#3B0A3B'; }
    if (p === 'jungle') { return '#142B1E'; }
    if (p === 'tide') { return '#10242C'; }
    if (p === 'diner') { return '#2B1B12'; }
    return '#1E1B4B';
  }
  private badgeOf(pid: string): Resource {
    if (pid === 'brat') { return $r('app.media.sbagh_brat'); }
    if (pid === 'nonsense') { return $r('app.media.sbagh_nonsense'); }
    if (pid === 'chibi') { return $r('app.media.sbagh_chibi'); }
    if (pid === 'bulletin') { return $r('app.media.sbagh_bulletin'); }
    if (pid === 'chuuni') { return $r('app.media.sbagh_chuuni'); }
    if (pid === 'jianghu') { return $r('app.media.sbagh_jianghu'); }
    if (pid === 'cyber') { return $r('app.media.sbagh_cyber'); }
    if (pid === 'maid') { return $r('app.media.sbagh_maid'); }
    if (pid === 'buzz') { return $r('app.media.sbagh_buzz'); }
    if (pid === 'jungle') { return $r('app.media.sbagh_jungle'); }
    if (pid === 'tide') { return $r('app.media.sbagh_tide'); }
    if (pid === 'diner') { return $r('app.media.sbagh_diner'); }
    if (pid === 'origami') { return $r('app.media.sbagh_origami'); }
    return $r('app.media.sbagh_standard');
  }
  private titleText(): string { return this.isStd() ? TG('打地鼠') : WhacStyle.tpl(this.pack(), 'title'); }
  private tagText(): string { return this.isStd() ? '' : WhacStyle.tpl(this.pack(), 'tagline'); }
  private startText(): string { return this.isStd() ? TG('开始游戏') : WhacStyle.tpl(this.pack(), 'btn_start'); }
  private restartText(): string { return this.isStd() ? TG('重开') : WhacStyle.tpl(this.pack(), 'btn_restart'); }
  private ruleText(): string {
    if (this.isStd()) { return TG('规则：30 秒内点中冒头的地鼠得分，点空不扣分；达到目标分（简单 8 / 普通 12 / 困难 16）即通关。'); }
    return WhacStyle.line(this.pack(), 'msg_rule', this.curTarget());
  }
  private msgText(): string {
    const p: string = this.pack();
    if (p === 'standard') { return this.msg; }
    const t: number = this.curTarget();
    if (this.phase === 0) { return WhacStyle.line(p, 'msg_idle', t); }
    if (this.phase === 1) { return WhacStyle.tpl(p, 'msg_go'); }
    if (this.solvedNow()) { return WhacStyle.line(p, 'msg_win', this.hits, t); }
    return WhacStyle.line(p, 'msg_lose', this.hits, t);
  }
  private titleSize(): number {
    const p: string = this.pack();
    if (p === 'brat' || p === 'chibi' || p === 'jungle') { return FontSize.lg; }
    return FontSize.md;
  }
  private titleItalic(): boolean { const p: string = this.pack(); return p === 'brat' || p === 'nonsense' || p === 'chuuni' || p === 'cyber'; }
  private tagItalic(): boolean { const p: string = this.pack(); return p === 'brat' || p === 'nonsense' || p === 'chuuni'; }
  private msgItalic(): boolean { return this.pack() === 'nonsense'; }
  private msgSize(): number { return this.pack() === 'nonsense' ? FontSize.xs : FontSize.sm; }
  private titleSpacing(): number { const p: string = this.pack(); return p === 'jianghu' ? 1.2 : (p === 'bulletin' ? 1.0 : (p === 'nonsense' || p === 'cyber' || p === 'jungle' || p === 'tide' || p === 'diner' || p === 'origami' ? 0.8 : (p === 'chuuni' || p === 'buzz' ? 0.6 : 0.4))); }
  private pillRadius(): number {
    const p: string = this.pack();
    if (p === 'origami') { return 6; }
    if (p === 'brat') { return 14; }
    if (p === 'nonsense') { return 3; }
    if (p === 'chibi') { return 22; }
    if (p === 'bulletin') { return 4; }
    if (p === 'chuuni') { return 10; }
    if (p === 'jianghu') { return 2; }
    if (p === 'cyber') { return 6; }
    if (p === 'maid') { return 18; }
    if (p === 'buzz') { return 6; }
    if (p === 'jungle' || p === 'tide') { return 20; }
    if (p === 'diner') { return 18; }
    return 12;
  }
  private pillBorderW(): number {
    const p: string = this.pack();
    if (p === 'origami') { return 1.8; }
    if (p === 'jungle' || p === 'tide' || p === 'diner') { return 2.0; }
    if (p === 'chuuni') { return 1.8; }
    if (p === 'brat' || p === 'cyber') { return 1.6; }
    if (p === 'chibi' || p === 'buzz') { return 1.5; }
    if (p === 'maid') { return 1.3; }
    return 1.4;
  }
  private btnRadius(): number {
    const p: string = this.pack();
    if (p === 'origami') { return 6; }
    if (p === 'brat') { return 14; }
    if (p === 'nonsense') { return 4; }
    if (p === 'chibi') { return 22; }
    if (p === 'bulletin') { return 4; }
    if (p === 'chuuni') { return 10; }
    if (p === 'jianghu') { return 4; }
    if (p === 'cyber') { return 6; }
    if (p === 'maid') { return 18; }
    if (p === 'buzz') { return 6; }
    if (p === 'jungle' || p === 'tide') { return 20; }
    if (p === 'diner') { return 14; }
    return 12;
  }
  private holeRadius(): number {
    const p: string = this.pack();
    if (p === 'origami') { return 14; }
    if (p === 'brat') { return 14; }
    if (p === 'nonsense') { return 4; }
    if (p === 'chibi') { return 24; }
    if (p === 'bulletin') { return 4; }
    if (p === 'chuuni') { return 10; }
    if (p === 'jianghu') { return 4; }
    if (p === 'cyber') { return 6; }
    if (p === 'maid') { return 20; }
    if (p === 'buzz') { return 6; }
    if (p === 'jungle' || p === 'tide') { return 20; }
    return 12;
  }
  private chooseStyle(pid: string): void {
    if (pid !== this.pack()) { Haptics.tap(); }
    GameStyle.set('whac', pid);
    this.pickerOpen = false;
  }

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
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
        if (this.isStd()) {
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
        } else {
          Row({ space: 6 }) {
            Image(this.badgeOf(this.pack())).width(30).height(30).objectFit(ImageFit.Contain).borderRadius(8)
            Text(this.titleText()).fontSize(this.titleSize()).fontWeight(FontWeight.Bold)
              .fontStyle(this.titleItalic() ? FontStyle.Italic : FontStyle.Normal).letterSpacing(this.titleSpacing())
    .fontColor(this.pack() === 'origami' ? this.styAccent() : this.skInk()).textAlign(TextAlign.Center).maxLines(4).constraintSize({ maxWidth: '86%' })
          }
          .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(this.tagText()).fontSize(FontSize.xs)
            .fontStyle(this.tagItalic() ? FontStyle.Italic : FontStyle.Normal)
    .fontColor(this.styAccent()).textAlign(TextAlign.Center).width('100%').maxLines(4)

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
            Text(WhacStyle.line(this.pack(), 'pill_time', this.secLeft(this.timeLeftMs)))
              .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(2).constraintSize({ maxWidth: '100%' })
              .padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 })
              .backgroundColor(this.skPanel()).border({ width: this.pillBorderW(), color: this.styAccent() }).borderRadius(this.pillRadius())
            Text(WhacStyle.line(this.pack(), 'pill_hit', this.hits, this.curTarget()))
              .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(2).constraintSize({ maxWidth: '100%' })
              .padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 })
              .backgroundColor(this.skPanel()).border({ width: this.pillBorderW(), color: this.styAccent() }).borderRadius(this.pillRadius())
            Text(WhacStyle.line(this.pack(), 'pill_miss', this.misses))
              .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(2).constraintSize({ maxWidth: '100%' })
              .padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 })
              .backgroundColor(this.skPanel()).border({ width: this.pillBorderW(), color: this.styAccent() }).borderRadius(this.pillRadius())
          }
          .width('100%')
        }

        Text(this.msgText())
          .fontSize(this.isStd() ? FontSize.sm : this.msgSize())
          .fontStyle(this.isStd() ? FontStyle.Normal : (this.msgItalic() ? FontStyle.Italic : FontStyle.Normal))
          .fontWeight(this.isStd() ? FontWeight.Normal : FontWeight.Medium)
          .fontColor(this.isStd() ? this.theme.inkSoft : this.skInk())
          .maxLines(this.isStd() ? 6 : 8)
          .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

        Column({ space: Space.xs }) {
          ForEach(this.rows(), (r: number) => {
            Row({ space: Space.xs }) {
              ForEach(this.cols(), (c: number) => {
                if (this.isStd()) {
                  Button(this.isMole(r * 3 + c) ? '🐹' : '🕳️').fontSize(this.isMole(r * 3 + c) ? 34 : 24).fontWeight(FontWeight.Bold)
                    .backgroundColor(this.isMole(r * 3 + c) ? Palette.amber : this.theme.surfaceAlt)
                    .fontColor(this.isMole(r * 3 + c) ? '#FFFFFF' : this.theme.inkSoft).height(84).layoutWeight(1)
                    .enabled(this.phase === 1)
                    .onClick(() => { this.whack(r * 3 + c); })
                } else {
                  Button(this.isMole(r * 3 + c) ? '🐹' : '🕳️').fontSize(this.isMole(r * 3 + c) ? 34 : 24).fontWeight(FontWeight.Bold)
                    .backgroundColor(this.isMole(r * 3 + c) ? this.styAccent() : this.skPanel())
                    .fontColor(this.isMole(r * 3 + c) ? this.onAccent() : this.skSoft()).height(84).layoutWeight(1)
                    .borderRadius(this.holeRadius())
                    .border({ width: this.isMole(r * 3 + c) ? 0 : 1.3, color: this.styAccent() })
                    .enabled(this.phase === 1)
                    .onClick(() => { this.whack(r * 3 + c); })
                }
              }, (c: number) => 'cell' + String(r) + '_' + String(c))
            }
            .width('100%')
          }, (r: number) => 'row' + String(r))
        }
        .width('100%')

        if (this.phase === 0) {
          if (this.isStd()) {
            Button(TG('开始游戏')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .backgroundColor(Palette.violet).height(46).width('100%')
              .onClick(() => { Haptics.tap(); this.start(); })
          } else {
            Button(this.startText()).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.onAccent())
              .backgroundColor(this.styAccent()).borderRadius(this.btnRadius()).height(42).width('100%')
              .onClick(() => { Haptics.tap(); this.start(); })
          }
        }

        if (this.isStd()) {
          Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).width('100%')
            .onClick(() => { Haptics.tap(); this.reset(); })
        } else {
          Button(this.restartText()).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).backgroundColor(this.skSurface()).fontColor(this.styAccent())
            .border({ width: 1.4, color: this.styAccent() }).borderRadius(this.btnRadius()).height(38).width('100%')
            .onClick(() => { Haptics.tap(); this.reset(); })
        }

        Text(this.ruleText())
    .fontSize(FontSize.xxs).fontColor(this.isStd() ? this.theme.inkSoft : this.skSoft()).textAlign(TextAlign.Center).maxLines(this.isStd() ? 3 : 8)

        // 风格包入口（随时可换；仅展示层，不重置地鼠/倒计时/命中与日志）
        Row({ space: 4 }) {
          Text(BaghStyle.pickerTitle() + ' · ' + BaghStyle.packName(this.pack()) + ' ▾')
            .fontSize(FontSize.xxs).fontColor(this.isStd() ? this.theme.inkSoft : this.skSoft()).maxLines(2).textAlign(TextAlign.Center)
        }
        .padding({ left: 10, right: 10, top: 4, bottom: 4 }).margin({ top: 2 })
        .backgroundColor(this.isStd() ? this.theme.surfaceAlt : this.skPanel()).borderRadius(this.pack() === 'jungle' ? 20 : 12)
        .onClick(() => { this.pickerOpen = true; })
        }
        .width('100%')
        .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: 12 })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      if (this.pickerOpen) {
        Column() {
          Column({ space: 6 }) {
            Row({ space: 6 }) {
              Text(BaghStyle.pickerTitle()).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1)
              Button('✕').fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.skPanel()).width(32).height(32).padding(0).borderRadius(16)
                .onClick(() => { this.pickerOpen = false; })
            }
            .width('100%').alignItems(VerticalAlign.Center)
            Text(BaghStyle.pickerDesc()).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(4).width('100%')
            Scroll() {
              Column({ space: 6 }) {
                ForEach(WhacStyle.IDS, (pid: string) => {
                  Row({ space: 8 }) {
                    if (pid === 'standard') {
                      Text('🐹').fontSize(22).width(32).height(32).lineHeight(32).textAlign(TextAlign.Center)
                    } else {
                      Image(this.badgeOf(pid)).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    }
                    Column({ space: 2 }) {
                      Text(BaghStyle.packName(pid)).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(2).width('100%')
        Text(WhacStyle.packDesc(pid)).fontSize(FontSize.xxs).fontColor(this.skSoft()).width('100%')
                    }
                    .layoutWeight(1).alignItems(HorizontalAlign.Start)
                    Text(this.pack() === pid ? '✓' : '').fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.accentFor(pid)).width(20).textAlign(TextAlign.End)
                  }
                  .width('100%').padding({ left: 9, right: 9, top: 6, bottom: 6 }).borderRadius(11)
                  .backgroundColor(this.pack() === pid ? this.skPanel() : this.skSurface())
                  .border({ width: 1, color: this.pack() === pid ? this.accentFor(pid) : Skin.def().line })
                  .onClick(() => { this.chooseStyle(pid); })
                }, (pid: string) => pid)
              }
              .width('100%')
            }
            .width('100%')
            .constraintSize({ maxHeight: 360 })
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
          }
          .width('90%').constraintSize({ maxWidth: 380 }).padding(12)
          .backgroundColor(this.skSurface()).borderRadius(18).border({ width: 1, color: Skin.def().line })
        }
        .width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        .backgroundColor('#99000000')
        .onClick(() => { this.pickerOpen = false; })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.pack() === 'origami' ? this.skSurface() : '#00000000')
    .alignContent(Alignment.Top)
  }

  private rows(): number[] { return [0, 1, 2]; }
  private cols(): number[] { return [0, 1, 2]; }
}
