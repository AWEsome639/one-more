/**
 * 柠檬水小店 / Lemonade Stand（第 414 款，经典 · 经营决策，自创紧凑版）
 *
 * 规则：7 天夏日季；起手 40 金币；每杯备货成本 1 金币，未售出作废；卖出一杯收入 = 定价（玩家从预设选）。
 *   备货预设 [10,20,30,40] 杯（需备货成本 ≤ 现有现金）；定价预设 [2,3,4,5,6,7] 金币/杯。
 *   每日先看天气与温度：晴天 28–34°（权重 3）、高温 35–40°（2）、多云 24–30°（2）、雨天 20–26°（1）。
 *   预计需求 mean = round( 热度 * 2 * priceFactor )；热度：晴 T−18、高温 T−16、多云 (T−15)*0.7、雨 (T−15)*0.4；
 *   priceFactor = max(0.1, 1.5 − price/10)。实际需求 = max(0, round(mean * U))，U ~ 0.7..1.3 均匀。
 *   sales = min(supply, demand)；profit = sales*price − supply；cash += profit；7 天后 cash > 40 即胜（score = 现金）。
 * AI 顾问（提示）：对每个可负担的预设组合，按 U = 0.7 + 0.01k（k=0..60）数值积分求期望利润，取最大者（并列取先遍历到的），
 *   讲解「建议备 N 份、定价 P 金币：预计需求约 M 份，期望利润约 E 金币」。
 *   若某天结束现金 < 10（无法再进货）且未到第 7 天 → 资金不足提前收摊判负。
 * 自测 LEMONTEST t1..t8；日志 LEMON_ADV / LEMON_DAY / LEMON_END。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';

const LEMON_SUPPLY: number[] = [10, 20, 30, 40];
const LEMON_PRICE: number[] = [2, 3, 4, 5, 6, 7];
const LEMON_START: number = 40;
const LEMON_DAYS: number = 7;

interface LemonDay {
  mean: number;
  demand: number;
  sold: number;
  revenue: number;
  cost: number;
  profit: number;
}

@Component
export struct GLemon {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cash: number = LEMON_START;
  @State private day: number = 1;
  @State private wIdx: number = 0;
  @State private temp: number = 30;
  @State private sIdx: number = 0;
  @State private pIdx: number = 2;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    this.startedAt = Date.now();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); this.startedAt = Date.now(); }

  // ───────── 纯函数 ─────────

  /** 预计需求（整数）：热度 * 2 * 价格因子，四舍五入 */
  private expectedDemand(w: number, temp: number, price: number): number {
    let heat: number = 0;
    if (w === 0) { heat = temp - 18; } else if (w === 1) { heat = temp - 16; } else if (w === 2) { heat = (temp - 15) * 0.7; } else { heat = (temp - 15) * 0.4; }
    if (heat < 0) { heat = 0; }
    const base: number = heat * 2;
    let f: number = 1.5 - price / 10;
    if (f < 0.1) { f = 0.1; }
    return Math.round(base * f);
  }

  /** 单日模拟：u 为随机因子（0.7..1.3） */
  private simulate(w: number, temp: number, price: number, supply: number, u: number): LemonDay {
    const mean: number = this.expectedDemand(w, temp, price);
    const d: number = Math.max(0, Math.round(mean * u));
    const sold: number = Math.min(supply, d);
    const rev: number = sold * price;
    const cost: number = supply;
    const profit: number = rev - cost;
    return { mean: mean, demand: d, sold: sold, revenue: rev, cost: cost, profit: profit };
  }

  /** 某组合的期望利润：U 在 0.7..1.3 上取 61 点数值积分 */
  private expectedProfit(w: number, temp: number, price: number, supply: number): number {
    const mean: number = this.expectedDemand(w, temp, price);
    let tot: number = 0;
    for (let k = 0; k <= 60; k++) {
      const u: number = 0.7 + 0.01 * k;
      const d: number = Math.max(0, Math.round(mean * u));
      const sold: number = Math.min(supply, d);
      tot += sold * price - supply;
    }
    return tot / 61;
  }

  /** 顾问最优：返回 [priceIdx, supplyIdx, 期望利润(四舍五入), 预计需求]；无负担得起的备货时返回 [-1,-1,0,0] */
  private bestPlan(w: number, temp: number, cash: number): number[] {
    let bp: number = -1;
    let bs: number = -1;
    let bv: number = -1e9;
    for (let pi = 0; pi < LEMON_PRICE.length; pi++) {
      for (let si = 0; si < LEMON_SUPPLY.length; si++) {
        const supply: number = LEMON_SUPPLY[si];
        if (supply > cash) { continue; }
        const v: number = this.expectedProfit(w, temp, LEMON_PRICE[pi], supply);
        if (bp < 0 || v > bv) { bp = pi; bs = si; bv = v; }
      }
    }
    if (bp < 0) { return [-1, -1, 0, 0]; }
    return [bp, bs, Math.round(bv), this.expectedDemand(w, temp, LEMON_PRICE[bp])];
  }

  // ───────── 流程 ─────────

  private rollWeather(): void {
    const r: number = Math.random();
    let hi: number = 34;
    let lo: number = 28;
    if (r < 0.375) { this.wIdx = 0; lo = 28; hi = 34; }
    else if (r < 0.625) { this.wIdx = 1; lo = 35; hi = 40; }
    else if (r < 0.875) { this.wIdx = 2; lo = 24; hi = 30; }
    else { this.wIdx = 3; lo = 20; hi = 26; }
    this.temp = lo + Math.floor(Math.random() * (hi - lo + 1));
  }

  private wName(w: number): string {
    if (w === 0) { return TG('晴天'); }
    if (w === 1) { return TG('高温'); }
    if (w === 2) { return TG('多云'); }
    return TG('雨天');
  }

  private reset(): void {
    this.cash = LEMON_START;
    this.day = 1;
    this.over = false;
    this.sIdx = 0;
    this.pIdx = 2;
    this.rollWeather();
    this.msg = TG('共 7 天：每天先看天气预报，选备货与定价再开门。卖出一份收入 = 定价，没卖掉的备货作废（成本 1 金币/份）。起手 40 金币，7 天后多于起手即赚到。');
    this.tickN++;
  }

  private pickSupply(si: number): void {
    if (this.over) { return; }
    if (LEMON_SUPPLY[si] > this.cash) { return; }
    this.sIdx = si;
    Haptics.tap();
    this.tickN++;
  }

  private pickPrice(pi: number): void {
    if (this.over) { return; }
    this.pIdx = pi;
    Haptics.tap();
    this.tickN++;
  }

  private canSupply(si: number): boolean {
    return !this.over && LEMON_SUPPLY[si] <= this.cash;
  }

  private hint(): void {
    if (this.over) { return; }
    const plan: number[] = this.bestPlan(this.wIdx, this.temp, this.cash);
    if (plan[0] < 0) {
      this.msg = TG('现金不足，无法进货');
      console.info('LEMON_ADV day=' + String(this.day) + ' cash=' + String(this.cash) + ' none=true');
      this.tickN++;
      return;
    }
    const price: number = LEMON_PRICE[plan[0]];
    const supply: number = LEMON_SUPPLY[plan[1]];
    this.msg = TG('建议备') + ' ' + String(supply) + ' ' + TG('份、定价') + ' ' + String(price) + ' ' + TG('金币：预计需求约') + ' ' + String(plan[3]) + ' ' + TG('份，期望利润约') + ' ' + String(plan[2]) + ' ' + TG('金币。');
    console.info('LEMON_ADV day=' + String(this.day) + ' w=' + String(this.wIdx) + ' temp=' + String(this.temp) + ' cash=' + String(this.cash)
      + ' price=' + String(price) + ' supply=' + String(supply) + ' ev=' + String(plan[2]) + ' mean=' + String(plan[3]));
    this.tickN++;
  }

  /** 开门营业：随机因子 → 结算当天 → 下一天或结束 */
  private open(): void {
    if (this.over) { return; }
    const supply: number = LEMON_SUPPLY[this.sIdx];
    const price: number = LEMON_PRICE[this.pIdx];
    if (supply > this.cash) { return; }
    const u: number = 0.7 + 0.6 * Math.random();
    const res: LemonDay = this.simulate(this.wIdx, this.temp, price, supply, u);
    this.cash += res.profit;
    Haptics.tap();
    const dayNo: number = this.day;
    console.info('LEMON_DAY day=' + String(dayNo) + ' w=' + String(this.wIdx) + ' temp=' + String(this.temp) + ' price=' + String(price)
      + ' supply=' + String(supply) + ' mean=' + String(res.mean) + ' demand=' + String(res.demand) + ' sold=' + String(res.sold)
      + ' revenue=' + String(res.revenue) + ' cost=' + String(res.cost) + ' profit=' + String(res.profit) + ' cash=' + String(this.cash));
    const line: string = TG('本日') + ' · ' + TG('卖出') + ' ' + String(res.sold) + ' ' + TG('份') + ' · ' + TG('收入') + ' ' + String(res.revenue)
      + ' · ' + TG('成本') + ' ' + String(res.cost) + ' · ' + TG('利润') + ' ' + (res.profit >= 0 ? '+' : '') + String(res.profit)
      + ' · ' + TG('现金') + ' ' + String(this.cash) + ' ' + TG('金币');
    if (dayNo >= LEMON_DAYS) {
      this.finish(this.cash > LEMON_START, dayNo, line + ' · ' + this.finalLine());
      return;
    }
    if (this.cash < LEMON_SUPPLY[0]) {
      this.finish(false, dayNo + 1, TG('资金不足，提前收摊') + ' · ' + TG('现金') + ' ' + String(this.cash) + ' ' + TG('金币'));
      return;
    }
    this.day = dayNo + 1;
    this.rollWeather();
    if (this.sIdx >= 0 && LEMON_SUPPLY[this.sIdx] > this.cash) { this.sIdx = 0; }
    this.msg = line;
    this.tickN++;
  }

  private finalLine(): string {
    const net: number = this.cash - LEMON_START;
    return TG('季末结算') + ' · ' + TG('现金') + ' ' + String(this.cash) + ' ' + TG('金币') + ' · '
      + (net >= 0 ? TG('净赚') + ' +' + String(net) : TG('净亏') + ' ' + String(net)) + ' ' + TG('金币');
  }

  private finish(solved: boolean, daysPlayed: number, finalMsg: string): void {
    if (this.over) { return; }
    this.over = true;
    this.msg = finalMsg;
    this.tickN++;
    if (this.testing) { return; }
    console.info('LEMON_END solved=' + String(solved) + ' cash=' + String(this.cash) + ' days=' + String(daysPlayed));
    LanRace.noteDone();
    const res: GameResult = { gameId: 'lemonade', solved: solved, score: Math.max(0, this.cash), durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    // t1 预计需求基线（w: 0 晴 1 高温 2 多云 3 雨）
    const t1: boolean = this.expectedDemand(0, 30, 5) === 24 && this.expectedDemand(0, 30, 7) === 19
      && this.expectedDemand(1, 36, 5) === 40 && this.expectedDemand(2, 30, 5) === 21 && this.expectedDemand(3, 30, 5) === 12;
    // t2 需求极值/取整
    const t2: boolean = this.expectedDemand(0, 10, 5) === 0 && this.expectedDemand(0, 30, 2) === 31
      && this.expectedDemand(0, 30, 4) === 26 && this.expectedDemand(0, 34, 5) === 32;
    // t3 单日模拟基线（u=1.0 与边界 u=0.7）
    const a: LemonDay = this.simulate(0, 30, 5, 20, 1.0);
    const b: LemonDay = this.simulate(0, 30, 5, 20, 0.7);
    const c: LemonDay = this.simulate(0, 30, 3, 30, 1.0);
    const r1: LemonDay = this.simulate(3, 22, 5, 20, 1.0);
    const r2: LemonDay = this.simulate(3, 22, 7, 30, 0.7);
    const t3: boolean = a.mean === 24 && a.demand === 24 && a.sold === 20 && a.revenue === 100 && a.cost === 20 && a.profit === 80
      && b.demand === 17 && b.sold === 17 && b.revenue === 85 && b.profit === 65
      && c.mean === 29 && c.demand === 29 && c.sold === 29 && c.revenue === 87 && c.profit === 57
      && r1.mean === 6 && r1.profit === 10 && r2.mean === 4 && r2.demand === 3 && r2.profit === -9;
    // t4 顾问最优（Python 独立基线）：晴30→7/20 ev106；高温36→7/40 ev183；晴32→7/30 ev124；雨22→6/10 ev20；多云27→7/20 ev71
    const p1: number[] = this.bestPlan(0, 30, 40);
    const p2: number[] = this.bestPlan(1, 36, 40);
    const p3: number[] = this.bestPlan(0, 32, 40);
    const p4: number[] = this.bestPlan(3, 22, 40);
    const p5: number[] = this.bestPlan(2, 27, 40);
    const t4: boolean = p1[0] === 5 && p1[1] === 1 && p1[2] === 106 && p1[3] === 19
      && p2[0] === 5 && p2[1] === 3 && p2[2] === 183 && p2[3] === 32
      && p3[0] === 5 && p3[1] === 2 && p3[2] === 124 && p3[3] === 22
      && p4[0] === 4 && p4[1] === 0 && p4[2] === 20 && p4[3] === 5
      && p5[0] === 5 && p5[1] === 1 && p5[2] === 71 && p5[3] === 13;
    // t5 预算约束：现金 10 晴30 → 只能备 10 杯 7 金币 ev60；现金 20 高温36 → 只能 20 杯 ev120；现金 5 → 无方案
    const q1: number[] = this.bestPlan(0, 30, 10);
    const q2: number[] = this.bestPlan(1, 36, 20);
    const q3: number[] = this.bestPlan(0, 30, 5);
    const t5: boolean = q1[0] === 5 && q1[1] === 0 && q1[2] === 60 && q2[0] === 5 && q2[1] === 1 && q2[2] === 120 && q3[0] === -1 && q3[1] === -1;
    // t6 7 天季节基线（u=1.0）：每日跟随顾问 → 现金轨迹 164,362,382,453,566,750,782；朴素 4 金币/20 杯 → 348
    const ws: number[] = [0, 1, 3, 2, 0, 1, 3];
    const ts: number[] = [32, 37, 22, 27, 30, 36, 24];
    const expCash: number[] = [164, 362, 382, 453, 566, 750, 782];
    let cashA: number = LEMON_START;
    let trackOk: boolean = true;
    let naiveCash: number = LEMON_START;
    for (let i = 0; i < ws.length; i++) {
      const plan: number[] = this.bestPlan(ws[i], ts[i], cashA);
      const r: LemonDay = this.simulate(ws[i], ts[i], LEMON_PRICE[plan[0]], LEMON_SUPPLY[plan[1]], 1.0);
      cashA += r.profit;
      if (cashA !== expCash[i]) { trackOk = false; }
      const nr: LemonDay = this.simulate(ws[i], ts[i], 4, 20, 1.0);
      naiveCash += nr.profit;
    }
    const t6: boolean = trackOk && cashA === 782 && cashA > LEMON_START && naiveCash === 348 && cashA > naiveCash;
    // t7 单调性：越热/越晴需求越大；价格越高需求越低
    const t7: boolean = this.expectedDemand(0, 30, 5) > this.expectedDemand(3, 30, 5)
      && this.expectedDemand(1, 36, 5) > this.expectedDemand(0, 28, 5)
      && this.expectedDemand(0, 30, 2) > this.expectedDemand(0, 30, 4) && this.expectedDemand(0, 30, 4) > this.expectedDemand(0, 30, 7);
    // t8 顾问期望利润为正且与枚举一致（晴30 现金40：ev(7,20)=106；所有可负担组合最大即 106）；预算 40 下 40 杯方案被计入但非最优
    let maxEv: number = -1e9;
    let bestOk: boolean = false;
    for (let pi = 0; pi < LEMON_PRICE.length; pi++) {
      for (let si = 0; si < LEMON_SUPPLY.length; si++) {
        const v: number = this.expectedProfit(0, 30, LEMON_PRICE[pi], LEMON_SUPPLY[si]);
        if (v > maxEv) { maxEv = v; }
        if (pi === 5 && si === 1 && Math.abs(v - 106) < 0.001) { bestOk = true; }
      }
    }
    const hi40: number = this.bestPlan(1, 36, 40)[1];
    const t8: boolean = bestOk && Math.round(maxEv) === 106 && hi40 === 3 && this.expectedProfit(0, 30, 7, 40) < 106;

    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('LEMONTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private supplyIdxList(): number[] { return [0, 1, 2, 3]; }
  private priceIdxList(): number[] { return [0, 1, 2, 3, 4, 5]; }

  private openEnabled(): boolean { return !this.over && LEMON_SUPPLY[this.sIdx] <= this.cash; }

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('柠檬水小店')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('现金') + ' ' + String(this.cash) + ' ' + TG('金币')).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(TG('今日天气') + ' · ' + this.wName(this.wIdx) + ' ' + String(this.temp) + '°C').fontSize(FontSize.sm).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('天数') + ' ' + String(this.day) + ' / ' + String(LEMON_DAYS)).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')

      Text(TG('备货') + ' (' + TG('份') + ')').fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%')
      Row({ space: Space.xs }) {
        ForEach(this.supplyIdxList(), (si: number) => {
          Button(String(LEMON_SUPPLY[si])).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
            .backgroundColor(this.sIdx === si ? Palette.violet : this.theme.surfaceAlt)
            .fontColor(this.sIdx === si ? '#FFFFFF' : this.theme.ink).height(42).layoutWeight(1)
            .padding({ left: 0, right: 0 })
            .enabled(this.canSupply(si))
            .onClick(() => { this.pickSupply(si); })
        }, (si: number) => 'sup' + String(si))
      }
      .width('100%')

      Text(TG('定价') + ' (' + TG('金币') + ' / ' + TG('份') + ')').fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%')
      Row({ space: Space.xxs }) {
        ForEach(this.priceIdxList(), (pi: number) => {
          Button(String(LEMON_PRICE[pi])).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
            .backgroundColor(this.pIdx === pi ? Palette.emerald : this.theme.surfaceAlt)
            .fontColor(this.pIdx === pi ? '#FFFFFF' : this.theme.ink).height(42).layoutWeight(1)
            .padding({ left: 0, right: 0 })
            .enabled(!this.over)
            .onClick(() => { this.pickPrice(pi); })
        }, (pi: number) => 'prc' + String(pi))
      }
      .width('100%')

      Button(TG('开门营业')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
        .backgroundColor(Palette.amber).height(46).width('100%')
        .enabled(this.openEnabled())
        .onClick(() => { this.open(); })

      Row({ space: Space.xs }) {
        Button(TG('提示')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).layoutWeight(1)
          .enabled(!this.over)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      Text(TG('规则：共 7 天；起手 40 金币；每份备货成本 1 金币，卖出一份收入 = 定价，没卖掉的备货作废；每天可看「提示」：顾问按天气与需求浮动给出期望利润最高的备货与定价。'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(4)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
