/**
 * 抢三十 / Race to 30（第 411 款，数学·取物博弈）
 *
 * 规则（闭合）：从 1 开始轮流喊数；轮到你时喊「接下来的 1 个、2 个或 3 个连续整数」（必须接着上一个数）；谁喊出 30 谁胜。
 * 等价于 30 个数的「每次取 1–3 个、取到最后一个胜」：必胜位是「你喊完后停在 4k+2」(2,6,10,14,18,22,26,30)。
 * 策略 winTake(next)：剩余数 remaining = 31 − next；r = remaining % 4；r===0 时取 1（对方已占必胜位，只能等失误），否则取 r。
 * AI 三档：easy 随机 1..min(3,remaining)；normal 每次尽量喊 3 个（min(3,remaining)）；hard 用 winTake 抢必胜位。
 * 自测 THIRTYTEST t1..t8；日志 THIRTYAI / THIRTYEND。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

@Component
export struct GThirty {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private next: number = 1;   // 下一个要喊的数（1..30）
  @State private turn: number = 0;   // 0 玩家 1 电脑
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private lastLog: string = '';

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.startedAt = Date.now();
    // 联机不跑本地自测（自测的 say/aiStepWith 会改写状态并走联机分支）
    if (!LanMatch.isActive()) { setTimeout(() => { this.runSelfTest(); }, 80); }
  }

  onRestart(): void { this.cancelAi(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  // ───────── 纯函数 ─────────

  private remaining(): number { return 31 - this.next; }

  // ───────── 联机（LAN）── 逐步回合协议 ─────────

  /** 联机文案：把译文里的「电脑」换成「对手」 */
  private lanText(s: string): string {
    if (!LanMatch.isActive()) { return s; }
    return s.split(TG('电脑')).join(TG('对手'));
  }

  /** 把我这一步（喊了 k 个数）发给对手：m<k>；对手应用后换我；若我喊到 30，对手看到最后一步也判我胜 */
  private sendLanTurn(act: string): void {
    if (!LanMatch.isActive()) { return; }
    if (!LanMatch.myTurn()) { return; }
    console.info('TGNET send=' + act);
    LanMatch.record(act);
  }

  /** 收到对手的一步 m<k>：应用到自己棋盘（对手的回合），喊到 30 则对手胜，否则轮到我 */
  private applyRemote(d: string): void {
    console.info('TGNET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    if (!d.startsWith('m')) { return; }
    const k: number = Number.parseInt(d.substring(1), 10);
    if (isNaN(k) || k < 1 || k > 3) { return; }
    if (this.turn !== 1) { return; }
    const words: string = this.spoken(this.next, k);
    const last: number = this.next + k - 1;
    this.next = last + 1;
    Haptics.tap();
    if (last === 30) {
      this.finish(false);
      return;
    }
    this.turn = 0;
    this.msg = this.lanText(TG('电脑喊了') + ' ' + words + TG('，轮到你了'));
    this.tickN++;
  }

  /** 必胜策略：剩余数 = 31−next；若 remaining%4≠0 取该余数（让已喊到的数停在 4k+2）；否则取 1 等对方失误 */
  private winTake(nextN: number): number {
    const rem: number = 31 - nextN;
    const r: number = rem % 4;
    if (r === 0) { return 1; }
    return r;
  }

  private aiTake(nextN: number, diff: number): number {
    const rem: number = 31 - nextN;
    if (rem <= 0) { return 0; }
    const mx: number = rem < 3 ? rem : 3;
    if (diff === 0) { return 1 + Math.floor(Math.random() * mx); }
    if (diff === 1) { return mx; }
    let k: number = this.winTake(nextN);
    if (k > mx) { k = mx; }
    if (k < 1) { k = 1; }
    return k;
  }

  /** 喊 k 个数会喊出的内容，如 next=5,k=2 → "5 6" */
  private spoken(nextN: number, k: number): string {
    const parts: string[] = [];
    for (let i = 0; i < k; i++) { parts.push(String(nextN + i)); }
    return parts.join(' ');
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cancelAi();
    this.next = 1;
    this.turn = 0;
    this.over = false;
    this.lastLog = '';
    if (LanMatch.isActive()) {
      if (LanMatch.myTurn()) {
        this.turn = 0;
        this.msg = TG('轮流喊数：从 1 开始，每次可以喊 1 到 3 个连续的数（必须接着上一个数）；谁喊到 30 谁赢。');
      } else {
        this.turn = 1;
        this.msg = TG('轮到对手');
      }
      this.tickN++;
      return;
    }
    this.msg = TG('轮流喊数：从 1 开始，每次可以喊 1 到 3 个连续的数（必须接着上一个数）；谁喊到 30 谁赢。');
    this.tickN++;
  }

  /** 玩家喊 k 个数 */
  private say(k: number): void {
    if (this.over || this.turn !== 0) { return; }
    if (k < 1 || k > 3) { return; }
    if (this.next + k - 1 > 30) { return; }
    const words: string = this.spoken(this.next, k);
    const last: number = this.next + k - 1;
    this.next = last + 1;
    Haptics.tap();
    if (LanMatch.isActive()) {
      this.sendLanTurn('m' + String(k));
      if (last === 30) {
        this.finish(true);
        return;
      }
      this.turn = 1;
      this.msg = this.lanText(TG('你说') + ' ' + words + TG('，轮到电脑'));
      this.tickN++;
      return;
    }
    if (last === 30) {
      this.finish(true);
      return;
    }
    this.turn = 1;
    this.msg = TG('你说') + ' ' + words + TG('，轮到电脑');
    this.tickN++;
    this.scheduleAi(650);
  }

  private scheduleAi(delay: number): void {
    if (this.testing || this.over || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  private aiStep(): void { this.aiStepWith(GameDiff.of('thirty')); }

  /** 指定难度的一步 AI（自测用 aiStepWith(2) 固定困难档，不受环境默认难度影响） */
  private aiStepWith(diff: number): void {
    if (this.over || this.turn !== 1) { return; }
    const k: number = this.aiTake(this.next, diff);
    const words: string = this.spoken(this.next, k);
    const last: number = this.next + k - 1;
    console.info('THIRTYAI diff=' + String(diff) + ' next=' + String(this.next) + ' take=' + String(k) + ' says=' + words + ' last=' + String(last));
    this.next = last + 1;
    this.lastLog = words;
    Haptics.tap();
    if (last === 30) {
      this.finish(false);
      return;
    }
    this.turn = 0;
    this.msg = TG('电脑喊了') + ' ' + words + TG('，轮到你了');
    this.tickN++;
  }

  private finish(solved: boolean): void {
    if (this.over) { return; }
    this.over = true;
    this.turn = -1;
    this.cancelAi();
    this.next = 31;
    this.msg = solved ? TG('你说出了 30，赢了！') : this.lanText(TG('电脑说出了 30，电脑赢了！'));
    this.tickN++;
    if (this.testing) { return; }
    console.info('THIRTYEND solved=' + String(solved) + ' aiLast=' + (this.lastLog.length > 0 ? this.lastLog : '-'));
    LanRace.noteDone();
    const res: GameResult = { gameId: 'thirty', solved: solved, score: solved ? 100 : 30, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    const nextN: number = this.next;
    const rem: number = 31 - nextN;
    const r: number = rem % 4;
    if (r === 0) {
      this.msg = TG('提示：对方已占必胜位，只能等对方失误');
    } else {
      const k: number = r;
      this.msg = TG('提示：喊') + ' ' + String(k) + ' ' + TG('个数（让已喊到的数停在 4 的倍数加 2）') + ' → ' + this.spoken(nextN, k);
    }
    this.tickN++;
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    if (LanMatch.isActive()) { return; }
    this.testing = true;
    // t1 初始
    this.reset();
    const t1: boolean = this.next === 1 && this.turn === 0 && !this.over;
    // t2 玩家喊 3 个：1 2 3 → next=4, turn=1, 文案
    this.say(3);
    const t2: boolean = this.next === 4 && this.turn === 1 && this.msg === TG('你说') + ' 1 2 3' + TG('，轮到电脑');
    // t3 喊到 30 获胜 + 越界保护（next=30 时喊 1 个数即说出 30；喊 2 个越界被拦）
    this.reset(); this.next = 30;
    this.say(2);
    const guardOk: boolean = this.next === 30 && !this.over;
    this.say(1);
    const t3: boolean = guardOk && this.over && this.msg === TG('你说出了 30，赢了！');
    // t4 必胜策略 winTake 基线（Python 独立验证）
    const t4: boolean = this.winTake(1) === 2 && this.winTake(2) === 1 && this.winTake(3) === 1 && this.winTake(4) === 3
      && this.winTake(5) === 2 && this.winTake(8) === 3 && this.winTake(27) === 1 && this.winTake(28) === 3
      && this.winTake(29) === 2 && this.winTake(30) === 1;
    // t5 困难档 = winTake
    let hardOk: boolean = true;
    for (let n = 1; n <= 30; n++) {
      if (this.aiTake(n, 2) !== this.winTake(n)) { hardOk = false; }
    }
    const t5: boolean = hardOk && this.aiTake(1, 2) === 2 && this.aiTake(4, 2) === 3 && this.aiTake(29, 2) === 2;
    // t6 简单档合法 / 中等档尽量喊 3 个（受剩余上限）
    let easyOk: boolean = true;
    for (let i = 0; i < 30; i++) {
      const k: number = this.aiTake(1, 0);
      if (k < 1 || k > 3) { easyOk = false; }
      const k29: number = this.aiTake(29, 0);
      if (k29 < 1 || k29 > 2) { easyOk = false; }
    }
    const t6: boolean = easyOk && this.aiTake(1, 1) === 3 && this.aiTake(28, 1) === 3 && this.aiTake(29, 1) === 2 && this.aiTake(30, 1) === 1;
    // t7 玩家按必胜策略 vs 困难 AI：玩家胜（15 手：AI 说 27 后玩家说 28 29 30；8 轮迭代）
    this.reset();
    let guard: number = 0;
    while (!this.over && guard < 25) {
      guard++;
      if (this.turn === 0) { this.say(this.winTake(this.next)); }
      if (this.over) { break; }
      if (this.turn === 1) { this.aiStepWith(2); }
    }
    // 一轮迭代 = 玩家一步 + 电脑一步；玩家 8 手 + 电脑 7 手 = 8 轮，玩家最后说出 28 29 30
    const t7: boolean = this.over && guard === 8 && this.next === 31 && this.msg === TG('你说出了 30，赢了！');
    // t8 玩家每手只喊 1 个 vs 困难 AI：AI 胜（最后 AI 说 28 29 30）
    this.reset();
    guard = 0;
    while (!this.over && guard < 40) {
      guard++;
      if (this.turn === 0) { this.say(1); }
      if (this.over) { break; }
      if (this.turn === 1) { this.aiStepWith(2); }
    }
    const t8: boolean = this.over && this.next === 31 && this.msg === TG('电脑说出了 30，电脑赢了！') && this.lastLog === '28 29 30';

    this.testing = false;
    this.cancelAi();
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('THIRTYTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private canSay(k: number): boolean {
    return !this.over && this.turn === 0 && this.next + k - 1 <= 30;
  }

  private takeList(): number[] { return [1, 2, 3]; }

  private sayLabel(k: number): string {
    if (this.next + k - 1 > 30) { return '—'; }
    return this.spoken(this.next, k);
  }

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('抢三十')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('已喊到') + ' ' + String(this.next > 30 ? 30 : this.next - 1) + ' / 30').fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(4)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')

      Row({ space: Space.xs }) {
        ForEach(this.takeList(), (k: number) => {
          Button(this.sayLabel(k)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
            .backgroundColor(k === 1 ? Palette.violet : (k === 2 ? Palette.emerald : Palette.amber))
            .fontColor('#FFFFFF').height(48).layoutWeight(1)
            .enabled(this.canSay(k))
            .onClick(() => { Haptics.tap(); this.say(k); })
        }, (k: number) => 'take' + String(k))
      }
      .width('100%')
      .opacity(this.turn === 0 && !this.over ? 1.0 : 0.55)

      Text(TG('你要喊几个数？'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).width('100%')

      Row({ space: Space.xs }) {
        Button(TG('提示')).fontSize(FontSize.sm)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).layoutWeight(1)
          .onClick(() => { Haptics.tap(); if (LanMatch.isActive()) { LanMatch.requestRestart(); } this.reset(); })
      }
      .width('100%')

      Text(TG('规则：每次喊 1–3 个连续的数；喊到 30 者胜。必胜位：2、6、10、14、18、22、26、30（4 的倍数加 2）'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(3)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
