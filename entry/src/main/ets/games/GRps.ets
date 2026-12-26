/**
 * 石头剪刀布 / Rock Paper Scissors（第 412 款，聚会·心理博弈）
 *
 * 规则：0=石头(✊)，1=剪刀(✌️)，2=布(✋)；石头赢剪刀、剪刀赢布、布赢石头；同则平局重来；先赢 3 盘者胜（五盘三胜）。
 * AI 三档（只使用「本步之前」的历史，严格不偷看玩家本步）：
 *  · easy  = 随机三选一；
 *  · normal = 统计玩家历史频率 freq[3]，反制最常出的那一种（无历史则随机）；
 *  · hard  = 一阶马尔可夫：记住「你上次出 X 后下一次最常出 Y」（trans[X*3+Y]），预测 Y 并反制；转移无数据时退回频率预测；
 *  · 反制 counter(x) = (x + 2) % 3（能赢 x 的手势）；判定：p===a 平；((p+2)%3)===a 玩家胜；否则电脑胜。
 * 自测 RPSTEST t1..t8；日志 RPSAI / RPSEND。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const WIN_TARGET: number = 3;

@Component
export struct GRps {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private scoreP: number = 0;
  @State private scoreA: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private lastP: number = -1;
  @State private lastA: number = -1;
  @State private tickN: number = 0;

  private hist: number[] = [];
  private freq: number[] = [0, 0, 0];
  private trans: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0];
  private results: string[] = [];
  private testing: boolean = false;
  private forceAi: number = -1;
  private startedAt: number = 0;
  private lanPhase: number = 0;
  private oppCommit: string = '';
  private myCommitted: number = -1;
  private mySalt: number = 0;

  aboutToAppear(): void {
    console.info('LANGBG game=rps lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.startedAt = Date.now();
    // 联机不跑本地自测（自测的 play/reset 会改写联机状态）
    if (!LanMatch.isActive()) { setTimeout(() => { this.runSelfTest(); }, 80); }
  }

  onRestart(): void { this.reset(); this.startedAt = Date.now(); }

  // ───────── 纯函数 ─────────

  /** 能赢 x 的手势：石头(0)→布(2)、剪刀(1)→石头(0)、布(2)→剪刀(1) */
  private counter(x: number): number { return (x + 2) % 3; }

  /** 判定：1 玩家胜，0 平局，-1 电脑胜 */
  private outcome(p: number, a: number): number {
    if (p === a) { return 0; }
    return this.counter(p) === a ? -1 : 1;
  }

  private labelOf(m: number): string {
    if (m === 0) { return TG('✊ 石头'); }
    if (m === 1) { return TG('✌️ 剪刀'); }
    return TG('✋ 布'); 
  }

  /** 按钮用：去掉 emoji 前缀，只留本地化手势词（避免窄屏按钮内 emoji+长词被截断） */
  private wordOf(m: number): string {
    const parts: string[] = this.labelOf(m).split(' ');
    return parts.length > 1 ? parts.slice(1).join(' ') : parts[0];
  }

  /** AI 选择（prev 已含历史；freq/trans 均为本步之前的数据；diff 0/1/2） */
  private aiChoose(prev: number, freq: number[], trans: number[], diff: number): number {
    if (diff === 0) { return Math.floor(Math.random() * 3); }
    let pred: number = -1;
    if (diff === 2 && prev >= 0) {
      let tot: number = 0;
      for (let j = 0; j < 3; j++) { tot += trans[prev * 3 + j]; }
      if (tot > 0) {
        let best: number = 0;
        for (let j = 1; j < 3; j++) { if (trans[prev * 3 + j] > trans[prev * 3 + best]) { best = j; } }
        pred = best;
      }
    }
    if (pred < 0) {
      let tot2: number = 0;
      for (let j = 0; j < 3; j++) { tot2 += freq[j]; }
      if (tot2 === 0) { return Math.floor(Math.random() * 3); }
      let best2: number = 0;
      for (let j = 1; j < 3; j++) { if (freq[j] > freq[best2]) { best2 = j; } }
      pred = best2;
    }
    return this.counter(pred);
  }

  // ───────── 联机（LAN）── 承诺-揭示（同时出拳，后手不可偷看） ─────────

  /** djb2 32 位哈希 → 十六进制（承诺 c<h> = hash(手势:salt)） */
  private commitOf(p: number, salt: number): string {
    const s: string = String(p) + ':' + String(salt);
    let h: number = 5381;
    for (let i = 0; i < s.length; i++) { h = (((h * 33) | 0) ^ s.charCodeAt(i)) >>> 0; }
    return h.toString(16);
  }

  /** 联机文案：把译文里的「电脑」换成「对手」 */
  private lanText(s: string): string {
    if (!LanMatch.isActive()) { return s; }
    return s.split(TG('电脑')).join(TG('对手'));
  }

  private sendLan(act: string): void {
    if (!LanMatch.isActive()) { return; }
    if (!LanMatch.myTurn()) { return; }
    console.info('RPSNET send=' + act);
    LanMatch.record(act);
  }

  /** 联机出拳：先手发承诺 c<h>；后手（已见承诺、未见手势）发 m<p> */
  private lanPlay(p: number): void {
    if (!LanMatch.isActive() || this.over || this.lanPhase !== 0 || p < 0 || p > 2) { return; }
    Haptics.tap();
    if (LanMatch.mySide() === Side.HOST) {
      this.myCommitted = p;
      this.mySalt = 1 + Math.floor(Math.random() * 999999);
      const h: string = this.commitOf(p, this.mySalt);
      this.sendLan('c' + h);
      this.lanPhase = 1;
      this.msg = TG('已出拳，等待对手…');
      this.tickN++;
    } else {
      this.myCommitted = p;
      this.sendLan('m' + String(p));
      this.lanPhase = 1;
      this.msg = TG('已出拳，等待对手…');
      this.tickN++;
    }
  }

  /** 联机一盘结算（p=自己的手势，a=对手的手势；双方各自调用，结果必然一致） */
  private resolveLanRound(p: number, a: number): void {
    if (this.over) { return; }
    const r: number = this.outcome(p, a);
    this.lastP = p;
    this.lastA = a;
    if (r > 0) { this.scoreP += 1; } else if (r < 0) { this.scoreA += 1; }
    this.results.push(r > 0 ? '✅' : (r < 0 ? '❌' : '➖'));
    Haptics.tap();
    const roundMsg: string = this.lanText(TG('你出') + ' ' + this.labelOf(p) + TG('，电脑出') + ' ' + this.labelOf(a)
      + (r > 0 ? ' · ' + TG('你赢了这盘') : (r < 0 ? ' · ' + TG('电脑赢了这盘') : ' · ' + TG('平局，重来'))));
    if (this.scoreP >= WIN_TARGET || this.scoreA >= WIN_TARGET) {
      this.over = true;
      const won: boolean = this.scoreP >= WIN_TARGET;
      this.msg = roundMsg + ' · ' + (won ? TG('你赢了！') : this.lanText(TG('电脑赢了！')));
      this.tickN++;
      console.info('RPSEND solved=' + String(won) + ' score=' + String(this.scoreP) + ':' + String(this.scoreA)
        + ' rounds=' + String(this.results.length) + ' lan=true');
      LanRace.noteDone();
      const res: GameResult = { gameId: 'rps', solved: won, score: won ? 100 + (this.scoreA) * 10 : this.scoreP * 10, durationMs: Date.now() - this.startedAt };
      this.onFinish(res);
      return;
    }
    this.msg = roundMsg;
    this.tickN++;
  }

  /** 联机消息：c<h> 承诺 / m<p> 后手出拳 / r<p:salt> 揭示 / k 回合确认（把发送权交还先手，开启下一盘） */
  private applyRemote(d: string): void {
    console.info('RPSNET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    const mine: boolean = LanMatch.mySide() === Side.HOST;
    if (d.startsWith('c') && !mine) {
      // 后手：收到承诺（看不到手势）→ 轮到自己出拳
      if (this.lanPhase !== 1) { return; }
      this.oppCommit = d.substring(1);
      this.lanPhase = 0;
      this.msg = TG('轮到你了');
      this.tickN++;
      return;
    }
    if (d.startsWith('m') && mine) {
      // 先手：收到后手手势 → 揭示自己的承诺并结算
      const g: number = Number.parseInt(d.substring(1), 10);
      if (isNaN(g) || g < 0 || g > 2) { return; }
      if (this.lanPhase !== 1 || this.myCommitted < 0) { return; }
      const mp: number = this.myCommitted;
      this.sendLan('r' + String(mp) + ':' + String(this.mySalt));
      this.resolveLanRound(mp, g);
      this.lanPhase = 1;
      return;
    }
    if (d.startsWith('r') && !mine) {
      // 后手：收到揭示 → 校验承诺 → 结算；未终局则发 k 开启下一盘
      if (this.lanPhase !== 1 || this.myCommitted < 0) { return; }
      const body: string = d.substring(1);
      const cut: number = body.indexOf(':');
      if (cut <= 0) { return; }
      const hp: number = Number.parseInt(body.substring(0, cut), 10);
      const salt: number = Number.parseInt(body.substring(cut + 1), 10);
      if (isNaN(hp) || hp < 0 || hp > 2 || isNaN(salt)) { return; }
      if (this.commitOf(hp, salt) !== this.oppCommit) {
        console.warn('RPSNET commit mismatch: reveal=' + d + ' commit=' + this.oppCommit);
        return;
      }
      this.resolveLanRound(this.myCommitted, hp);
      if (!this.over) {
        this.sendLan('k');
        this.lanPhase = 1;
      }
      return;
    }
    if (d === 'k' && mine) {
      // 先手：后手确认上一盘已结算 → 开启下一盘（可出拳）
      if (this.over) { return; }
      this.lanPhase = 0;
      this.msg = TG('轮到你了');
      this.tickN++;
      return;
    }
  }

  private reset(): void {
    this.scoreP = 0;
    this.scoreA = 0;
    this.over = false;
    this.lastP = -1;
    this.lastA = -1;
    this.hist = [];
    this.freq = [0, 0, 0];
    this.trans = [0, 0, 0, 0, 0, 0, 0, 0, 0];
    this.results = [];
    this.forceAi = -1;
    this.oppCommit = '';
    this.myCommitted = -1;
    this.mySalt = 0;
    if (LanMatch.isActive()) {
      if (LanMatch.mySide() === Side.HOST) {
        this.lanPhase = 0;
        this.msg = TG('轮到你了');
      } else {
        this.lanPhase = 1;
        this.msg = TG('轮到对手');
      }
      this.tickN++;
      return;
    }
    this.lanPhase = 0;
    this.msg = TG('石头剪刀布：石头赢剪刀、剪刀赢布、布赢石头；先赢 3 盘者胜。高手看习惯——困难档电脑会预测你的下一步！');
    this.tickN++;
  }

  /** 玩家出 p（0/1/2）：AI 只用此前历史选招，再判定、更新历史与比分 */
  private play(p: number): void {
    if (this.over) { return; }
    if (LanMatch.isActive()) { this.lanPlay(p); return; }
    const prev: number = this.hist.length > 0 ? this.hist[this.hist.length - 1] : -1;
    const diff: number = GameDiff.of('rps');
    const ai: number = this.forceAi >= 0 ? this.forceAi : this.aiChoose(prev, this.freq, this.trans, diff);
    // 先判定（用旧历史选择的 ai），再更新历史统计
    const r: number = this.outcome(p, ai);
    if (prev >= 0) { this.trans[prev * 3 + p] += 1; }
    this.freq[p] += 1;
    this.hist.push(p);
    if (this.hist.length > 240) { this.hist.shift(); }
    this.lastP = p;
    this.lastA = ai;
    if (r > 0) { this.scoreP += 1; } else if (r < 0) { this.scoreA += 1; }
    this.results.push(r > 0 ? '✅' : (r < 0 ? '❌' : '➖'));
    Haptics.tap();
    const roundMsg: string = TG('你出') + ' ' + this.labelOf(p) + TG('，电脑出') + ' ' + this.labelOf(ai)
      + (r > 0 ? ' · ' + TG('你赢了这盘') : (r < 0 ? ' · ' + TG('电脑赢了这盘') : ' · ' + TG('平局，重来')));
    if (!this.testing) {
      console.info('RPSAI diff=' + String(diff) + ' prev=' + String(prev) + ' ai=' + String(ai) + ' player=' + String(p)
        + ' result=' + String(r) + ' score=' + String(this.scoreP) + ':' + String(this.scoreA));
    }
    if (this.scoreP >= WIN_TARGET || this.scoreA >= WIN_TARGET) {
      this.over = true;
      const won: boolean = this.scoreP >= WIN_TARGET;
      this.msg = roundMsg + ' · ' + (won ? TG('你赢了！') : TG('电脑赢了！'));
      this.tickN++;
      if (!this.testing) {
        console.info('RPSEND solved=' + String(won) + ' score=' + String(this.scoreP) + ':' + String(this.scoreA)
          + ' rounds=' + String(this.freq[0] + this.freq[1] + this.freq[2]));
        LanRace.noteDone();
        const res: GameResult = { gameId: 'rps', solved: won, score: won ? 100 + (this.scoreA) * 10 : this.scoreP * 10, durationMs: Date.now() - this.startedAt };
        this.onFinish(res);
      }
      return;
    }
    this.msg = roundMsg;
    this.tickN++;
  }

  // ───────── 自测 ─────────

  private eq(a: number[], b: number[]): boolean {
    if (a.length !== b.length) { return false; }
    for (let i = 0; i < a.length; i++) { if (a[i] !== b[i]) { return false; } }
    return true;
  }

  private runSelfTest(): void {
    if (LanMatch.isActive()) { return; }
    this.testing = true;
    // t1 counter / outcome 表
    const t1: boolean = this.counter(0) === 2 && this.counter(1) === 0 && this.counter(2) === 1
      && this.outcome(0, 1) === 1 && this.outcome(1, 2) === 1 && this.outcome(2, 0) === 1
      && this.outcome(0, 2) === -1 && this.outcome(1, 0) === -1 && this.outcome(2, 1) === -1
      && this.outcome(0, 0) === 0 && this.outcome(1, 1) === 0 && this.outcome(2, 2) === 0;
    const noT: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0];
    // t2 easy 随机合法（多次）
    let easyOk: boolean = true;
    for (let i = 0; i < 40; i++) { const m: number = this.aiChoose(-1, this.freq, this.trans, 0); if (m < 0 || m > 2) { easyOk = false; } }
    const t2: boolean = easyOk;
    // t3 normal：频率最多者被反制（石头最多→出布2；剪刀最多→出石头0；布最多→出剪刀1；无历史→随机合法）
    const t3: boolean = this.aiChoose(-1, [3, 1, 1], noT, 1) === 2 && this.aiChoose(-1, [1, 3, 1], noT, 1) === 0
      && this.aiChoose(-1, [1, 1, 3], noT, 1) === 1;
    // t4 hard：转移预测（上次石头后最常接布→预测布→出剪刀1；上次剪刀后最常接石头→出布2）
    const row0: number[] = [0, 0, 4, 0, 0, 0, 0, 0, 0];
    const row1: number[] = [0, 0, 0, 5, 0, 0, 0, 0, 0];
    const t4: boolean = this.aiChoose(0, [9, 9, 1], row0, 2) === 1 && this.aiChoose(1, [1, 9, 9], row1, 2) === 2;
    // t5 hard：对应上一手的转移行为空 → 回退频率（剪刀最多→预测剪刀→出石头0）；均无 → 随机合法
    const t5: boolean = this.aiChoose(1, [0, 4, 0], noT, 2) === 0;
    let fallbackOk: boolean = true;
    for (let i = 0; i < 20; i++) { const m: number = this.aiChoose(2, this.freq, this.trans, 2); if (m < 0 || m > 2) { fallbackOk = false; } }
    const t5b: boolean = fallbackOk;
    // t6 normal 对「永远出石头」：从第 2 盘起 AI 都出布并连胜 → AI 以 3 胜结束（forceAi 关闭=真 AI，diff 通过存储强制 normal）
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'normal');
    this.reset();
    this.forceAi = 1; // 首盘固定 AI 出剪刀（玩家石头胜 1 盘），避免首盘随机性
    this.play(0);
    this.forceAi = -1; // 之后走真实 normal AI：频率反制（预测石头→出布）连赢三盘
    for (let i = 0; i < 5 && !this.over; i++) { this.play(0); }
    const t6: boolean = this.over && this.scoreA === 3 && this.scoreP === 1 && this.lastA === 2;
    // t7 hard 对「石头、剪刀」交替玩家：转移学习后困难档必胜（≤5 盘内 AI 到 3 胜）
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    this.reset();
    for (let i = 0; i < 12 && !this.over; i++) { this.play(i % 2 === 0 ? 0 : 1); }
    const t7: boolean = this.over && this.scoreA >= 3 && this.scoreP <= 2;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    // t8 终局：玩家先到 3 胜（forceAi=剪刀，玩家出石头连胜 3 盘）；电脑先到 3 胜（forceAi=布，玩家出石头）
    this.reset(); this.forceAi = 1;
    this.play(0); this.play(0); this.play(0);
    const winOk: boolean = this.over && this.scoreP === 3 && this.scoreA === 0 && this.msg.indexOf(TG('你赢了！')) >= 0;
    this.reset(); this.forceAi = 2;
    this.play(0); this.play(0); this.play(0);
    const loseOk: boolean = this.over && this.scoreA === 3 && this.scoreP === 0 && this.msg.indexOf(TG('电脑赢了！')) >= 0;
    const t8: boolean = winOk && loseOk;
    // t9 承诺哈希：同输入稳定、换手势/换 salt 即变（djb2 基线由 Python 独立复算）
    const h0: string = this.commitOf(0, 12345);
    const t9: boolean = h0 === 'da4b981e' && h0 === this.commitOf(0, 12345) && h0 !== this.commitOf(1, 12345)
      && h0 !== this.commitOf(0, 12346) && this.commitOf(2, 7) === this.commitOf(2, 7) && this.commitOf(2, 7) !== this.commitOf(2, 8);

    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t5b && t6 && t7 && t8 && t9;
    console.info('RPSTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5)
      + ' t5b=' + String(t5b) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t9=' + String(t9));
  }

  // ───────── 界面 ─────────

  private moves(): number[] { return [0, 1, 2]; }

  private histText(): string {
    const start: number = this.results.length > 12 ? this.results.length - 12 : 0;
    let s: string = '';
    for (let i = start; i < this.results.length; i++) { s = s + this.results[i]; }
    return s;
  }

  private colorOf(m: number): string {
    if (m === 0) { return Palette.amber; }
    if (m === 1) { return Palette.violet; }
    return Palette.emerald;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // RC751：语言文化背景推广批次1——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC746：奥森反馈「底部小插画构图太丑」——原常驻小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；不参与玩法/判定/计分）。
      // RC729：豆包CLI原生原创水粉插画《毯上的猜拳小狗》。常驻按钮下方作无字纯装饰；不参与猜拳、计分或点击。
        Image(LangCultureBg.art($r('app.media.rps_puppies_play_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('石头剪刀布')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('你') + ' ' + String(this.scoreP) + ' : ' + String(this.scoreA) + ' ' + (LanMatch.isActive() ? TG('对手') : TG('电脑'))).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Text(TG('先赢 3 盘者胜')).fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).width('100%')

      Row({ space: Space.sm }) {
        Text(this.lastP >= 0 ? this.labelOf(this.lastP) : '·').fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).width('40%').textAlign(TextAlign.Center)
        Text('VS').fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
        Text(this.lastA >= 0 ? this.labelOf(this.lastA) : '·').fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).width('40%').textAlign(TextAlign.Center)
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      Text(this.histText()).fontSize(FontSize.md).width('100%').textAlign(TextAlign.Center)

      Row({ space: Space.xs }) {
        ForEach(this.moves(), (m: number) => {
          Button(this.wordOf(m)).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
            .backgroundColor(this.colorOf(m)).fontColor('#FFFFFF').height(56).layoutWeight(1)
            .padding({ left: 2, right: 2 })
            .enabled(!this.over && this.lanPhase === 0)
            .onClick(() => { Haptics.tap(); this.play(m); })
        }, (m: number) => 'rps' + String(m))
      }
      .width('100%')
      .opacity((this.over || this.lanPhase === 1) ? 0.55 : 1.0)

      Row({ space: Space.xs }) {
        Button(TG('重开')).fontSize(FontSize.sm)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).layoutWeight(1)
          .onClick(() => { Haptics.tap(); if (LanMatch.isActive()) { LanMatch.requestRestart(); } this.reset(); })
      }
      .width('100%')

    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
    }
    .width('100%').height('100%')
  }
}
