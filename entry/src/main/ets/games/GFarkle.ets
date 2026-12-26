/**
 * 贪心骰子 / Farkle（第 408 款）—— 六颗骰子的风险取舍（牌类·骰子·概率·聚会）
 *
 * 规则（简化且闭合）：
 *  · 每回合先掷 6 颗骰子；从这一掷里**选出一组能得分的骰子**（可多选/少选，但选中的组合必须整体有分）：
 *    单颗 1 = 100 分，单颗 5 = 50 分；三张同点数：1×3=300、2×3=200、3×3=300、4×3=400、5×3=500、6×3=600；
 *    四张同点数 = 1000，五张 = 2000，六张 = 3000（固定，不再叠加单颗）；一次掷出 1-2-3-4-5-6 顺子 = 1500；三对 = 1500；
 *  · 选中组合后二选一：**停手记分**（本回合累计入总分）或**锁定并再掷**（没锁的骰子重掷；若锁定全部骰子则下一掷重新 6 颗）；
 *  · 新一掷若**没有任何可得分组合 ⇒ 爆了（Farkle）**：本回合已累计的分全部作废，换对方；
 *  · 先让总分达到 5000 分者胜（在自己回合停手记分时判定）。
 *  · 两副三张（如 222444）按两套三条分别计；其余未列组合（四连、小顺等）不单独得分。
 *
 * AI 三档只影响“贪不贪”：简单（累计≥300 就收）、普通（≥500）、困难（≥650 或手里有 ≥1000 的单组就收）；选骰总是选当前可得最高的合法组合。
 * 自测：FARKLETEST（单颗/三条/四五六条/顺子/三对/非法选择/最优选择/爆点/达标/难度路由）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const TARGET: number = 5000;
// RC596：原玩家提示的固定保守门槛（不改成期望最优策略，只把风险讲明白）。
const BANK_LINE: number = 500;
// 穷举 n 枚普通六面骰的全部6^n结果中，按本游戏简化计分规则“没有任何得分组合”的个数。
// 含单1/5、三条及以上；顺子已含1/5不算爆；三对在六骰时按1500得分，故从爆点集合排除。
const FARKLE_BUST_N: number[] = [0, 4, 16, 60, 204, 600, 1080];
const FARKLE_TOTAL_N: number[] = [1, 6, 36, 216, 1296, 7776, 46656];

@Component
export struct GFarkle {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private dice: number[] = [];
  @State private sel: boolean[] = [];
  @State private turnBank: number = 0;
  @State private scoreP: number = 0;
  @State private scoreA: number = 0;
  @State private turn: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private aiTimer: number = -1;
  private aiPending: boolean = false;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    console.info('LANGBG game=farkle lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.startedAt = Date.now();
    // 联机不跑本地自测（自测里的停手/动作会走 LAN 分支或扰动状态——Old Maid RC413 的教训）
    if (!LanMatch.isActive()) {
      this.runWhyTest();
      setTimeout(() => { this.runSelfTest(); }, 80);
    }
  }

  onRestart(): void { this.cancelAi(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  /** 我方座位（0 先手/host；1 后手/AI 或联机客机） */
  private myTurnIndex(): number {
    if (!LanMatch.isActive()) { return 0; }
    return LanMatch.mySide() === Side.HOST ? 0 : 1;
  }

  private isMyTurn(): boolean {
    if (this.over) { return false; }
    if (LanMatch.isActive()) { return LanMatch.myTurn() && this.turn === this.myTurnIndex(); }
    return this.turn === 0;
  }

  /** 联机：把本回合结果发给对方。b<得分>＝我停手记分（末尾 ! 表示我达 5000 获胜）；x＝我爆点本回合 0 分 */
  private sendLanTurn(act: string): void {
    if (!LanMatch.isActive()) { return; }
    if (!LanMatch.myTurn()) { return; }
    console.info('FKNET send=' + act);
    LanMatch.record(act);
  }

  /** 联机：轮到我开始新回合（掷 6 颗；爆点则立即发 x 换对方） */
  private beginLanMyTurn(initial: boolean): void {
    this.turn = this.myTurnIndex();
    this.turnBank = 0;
    this.aiPending = false;
    const nd: number[] = this.roll(6);
    this.dice = nd;
    this.sel = this.maskSel(nd, 0);
    this.tickN++;
    if (this.bestScore(nd) === 0) {
      Haptics.tap();
      if (!LanMatch.myTurn()) { return; }
      this.sendLanTurn('x');
      this.turn = 1 - this.myTurnIndex();
      this.msg = TG('爆了！这一掷没有能得分的骰子，本回合 0 分') + '，' + TG('轮到对手');
      this.tickN++;
      return;
    }
    this.msg = initial ? TG('目标 5000 分：先掷 6 颗，点选能得分的骰子，再选「锁定并再掷」或「停手记分」')
      : TG('轮到你了：点选能得分的骰子（1、5、三张以上同点数、顺子或三对）');
  }

  /** 联机：收到对方回合结果 b<得分>[!] 或 x */
  private applyRemote(d: string): void {
    console.info('FKNET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    if (d === 'x') {
      Haptics.tap();
      this.tickN++;
      this.beginLanMyTurn(false);
      return;
    }
    if (!d.startsWith('b')) { return; }
    let body: string = d.substring(1);
    let ending: boolean = false;
    if (body.length > 0 && body.charAt(body.length - 1) === '!') {
      ending = true;
      body = body.substring(0, body.length - 1);
    }
    const gained: number = Number.parseInt(body, 10);
    if (isNaN(gained) || gained < 0) { return; }
    this.scoreA = this.scoreA + gained;
    Haptics.tap();
    this.tickN++;
    if (ending) { this.finish(false); return; }
    this.beginLanMyTurn(false);
  }

  // ───────── 计分（纯函数） ─────────

  /** 选中骰子的组合分；非法（含不能得分的选中骰）或 0 分返回 -1 */
  private scoreSelection(d: number[], sel: boolean[]): number {
    const picked: number[] = [];
    for (let i = 0; i < d.length; i++) { if (sel[i]) { picked.push(d[i]); } }
    if (picked.length === 0) { return -1; }
    // 顺子 1..6
    if (picked.length === 6) {
      const seen: boolean[] = [false, false, false, false, false, false, false];
      for (let i = 0; i < 6; i++) { seen[picked[i]] = true; }
      let straight: boolean = true;
      for (let f = 1; f <= 6; f++) { if (!seen[f]) { straight = false; } }
      if (straight) { return 1500; }
    }
    const cnt: number[] = [0, 0, 0, 0, 0, 0, 0];
    for (let i = 0; i < picked.length; i++) { cnt[picked[i]]++; }
    // 三对
    if (picked.length === 6) {
      let pairs: number = 0;
      for (let f = 1; f <= 6; f++) { if (cnt[f] === 2) { pairs++; } }
      if (pairs === 3) { return 1500; }
    }
    let total: number = 0;
    for (let f = 1; f <= 6; f++) {
      const c: number = cnt[f];
      if (c === 0) { continue; }
      if (c >= 3) {
        if (c === 3) { total += f === 1 ? 300 : f * 100; }
        else if (c === 4) { total += 1000; }
        else if (c === 5) { total += 2000; }
        else { total += 3000; }
      } else if (f === 1) {
        total += c * 100;
      } else if (f === 5) {
        total += c * 50;
      } else {
        return -1; // 选了不得分的骰子
      }
    }
    return total > 0 ? total : -1;
  }

  /** 这一掷里最高的合法组合分（0 = 没有任何可得分骰子 ⇒ 爆点） */
  private bestScore(d: number[]): number {
    let best: number = 0;
    const n: number = d.length;
    const total: number = 1 << n;
    for (let mask = 1; mask < total; mask++) {
      const s: boolean[] = [];
      for (let i = 0; i < n; i++) { s.push((mask & (1 << i)) !== 0); }
      const sc: number = this.scoreSelection(d, s);
      if (sc > best) { best = sc; }
    }
    return best;
  }

  /** 这一掷里得分最高的选择（返回掩码；并列取选中骰子更少者） */
  private bestMask(d: number[]): number {
    // RC415 真机 t7=false 抓出：这里曾 return best（最高分）而不是掩码 → AI/提示拿到 200 当掩码、下标越界全不选
    let best: number = 0;
    let bestM: number = 0;
    let bestCount: number = 99;
    const n: number = d.length;
    const total: number = 1 << n;
    for (let mask = 1; mask < total; mask++) {
      const s: boolean[] = [];
      let bits: number = 0;
      for (let i = 0; i < n; i++) { const on: boolean = (mask & (1 << i)) !== 0; s.push(on); if (on) { bits++; } }
      const sc: number = this.scoreSelection(d, s);
      if (sc > best || (sc === best && sc > 0 && bits < bestCount)) { best = sc; bestM = mask; bestCount = bits; }
    }
    return bestM;
  }

  private maskSel(d: number[], mask: number): boolean[] {
    const s: boolean[] = [];
    for (let i = 0; i < d.length; i++) { s.push((mask & (1 << i)) !== 0); }
    return s;
  }

  private roll(count: number): number[] {
    const nd: number[] = [];
    for (let i = 0; i < count; i++) { nd.push(1 + Math.floor(Math.random() * 6)); }
    return nd;
  }

  private selScore(): number {
    return this.scoreSelection(this.dice, this.sel);
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cancelAi();
    this.scoreP = 0;
    this.scoreA = 0;
    this.over = false;
    this.turn = 0;
    this.turnBank = 0;
    this.aiPending = false;
    if (LanMatch.isActive()) {
      this.dice = [];
      this.sel = [];
      // 按 LanMatch 真实回合决定：轮到自己才开局（含 requestRestart 后 host 先手；迟挂载客机也可自愈）
      if (LanMatch.myTurn()) { this.beginLanMyTurn(true); }
      else { this.msg = TG('轮到对手'); this.tickN++; }
      return;
    }
    this.startPlayerTurn(true);
    this.tickN++;
  }

  /** 开始玩家回合：掷 6 颗；若整掷无得分 ⇒ 立即爆点换电脑 */
  private startPlayerTurn(initial: boolean): void {
    if (LanMatch.isActive()) { this.beginLanMyTurn(initial); return; }
    this.turn = 0;
    this.turnBank = 0;
    const nd: number[] = this.roll(6);
    this.dice = nd;
    this.sel = this.maskSel(nd, 0);
    this.tickN++;
    if (this.bestScore(nd) === 0) {
      this.msg = TG('爆了！这一掷没有能得分的骰子，本回合 0 分');
      Haptics.tap();
      this.passToAI();
      return;
    }
    this.msg = initial ? TG('目标 5000 分：先掷 6 颗，点选能得分的骰子，再选「锁定并再掷」或「停手记分」')
      : TG('轮到你了：点选能得分的骰子（1、5、三张以上同点数、顺子或三对）');
  }

  private passToAI(): void {
    this.turn = 1;
    this.turnBank = 0;
    this.aiPending = true;
    this.scheduleAi(700);
  }

  private scheduleAi(delay: number): void {
    if (this.testing || this.over || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  private toggleDie(i: number): void {
    if (!this.isMyTurn() || i < 0 || i >= this.dice.length) { return; }
    const ns: boolean[] = this.sel.slice();
    ns[i] = !ns[i];
    this.sel = ns;
    this.tickN++;
  }

  /** 玩家：锁定当前选中的得分组合，把剩下的骰子重掷（全锁则重掷 6 颗） */
  private lockAndRoll(): void {
    if (!this.isMyTurn()) { return; }
    const sc: number = this.selScore();
    if (sc <= 0) {
      this.msg = TG('请至少选择一颗能得分的骰子（1、5、三张及以上同点数、顺子或三对）');
      this.tickN++;
      return;
    }
    let remain: number = 0;
    for (let i = 0; i < this.sel.length; i++) { if (!this.sel[i]) { remain++; } }
    this.turnBank = this.turnBank + sc;
    const count: number = remain > 0 ? remain : 6;
    const nd: number[] = this.roll(count);
    this.dice = nd;
    this.sel = this.maskSel(nd, 0);
    Haptics.tap();
    if (this.bestScore(nd) === 0) {
      this.tickN++;
      if (LanMatch.isActive()) {
        if (!LanMatch.myTurn()) { return; }
        this.sendLanTurn('x');
        this.turn = 1 - this.myTurnIndex();
        this.turnBank = 0; // 爆点清零：否则轮到对手时顶部显示「本回合 对手 +（我爆掉的分数）」
        this.msg = TG('爆了！这一掷没有能得分的骰子，本回合 0 分') + '，' + TG('轮到对手');
        this.tickN++;
        return;
      }
      this.msg = TG('爆了！这一掷没有能得分的骰子，本回合 0 分');
      this.passToAI();
      return;
    }
    this.msg = TG('已锁定') + ' +' + String(sc) + TG('，可以停手或再掷');
    this.tickN++;
  }

  /** 玩家：停手记分（把本回合已锁定 + 当前选中的得分入总分） */
  private bank(): void {
    if (!this.isMyTurn()) { return; }
    const sc: number = this.selScore();
    if (sc <= 0) {
      this.msg = TG('请至少选择一颗能得分的骰子（1、5、三张及以上同点数、顺子或三对）');
      this.tickN++;
      return;
    }
    const gained: number = this.turnBank + sc;
    this.scoreP = this.scoreP + gained;
    this.msg = TG('你停手记分 +') + String(gained);
    Haptics.tap();
    this.tickN++;
    if (this.scoreP >= TARGET) {
      if (LanMatch.isActive()) {
        if (LanMatch.myTurn()) { this.sendLanTurn('b' + String(gained) + '!'); }
      }
      this.finish(true);
      return;
    }
    if (LanMatch.isActive()) {
      if (!LanMatch.myTurn()) { return; }
      this.sendLanTurn('b' + String(gained));
      this.turn = 1 - this.myTurnIndex();
      this.turnBank = 0;
      this.msg = TG('你停手记分 +') + String(gained) + '，' + TG('轮到对手');
      this.tickN++;
      return;
    }
    this.passToAI();
  }

  private aiStep(): void {
    if (this.over || this.turn !== 1) { return; }
    const diff: number = GameDiff.of('farkle');
    if (this.aiPending) {
      this.aiPending = false;
      const nd: number[] = this.roll(6);
      this.dice = nd;
      this.sel = this.maskSel(nd, 0);
      if (this.bestScore(nd) === 0) {
        console.info('FARKLEAI diff=' + String(diff) + ' roll6 bust=true');
        this.msg = TG('电脑爆了！本回合 0 分');
        Haptics.tap();
        this.tickN++;
        this.passToPlayer();
        return;
      }
    }
    const mask: number = this.bestMask(this.dice);
    const s: boolean[] = this.maskSel(this.dice, mask);
    const sc: number = this.scoreSelection(this.dice, s);
    if (sc <= 0) {
      // 理论上不会发生（爆点已在掷后处理）；兜底
      this.passToPlayer();
      return;
    }
    let remain: number = 0;
    for (let i = 0; i < s.length; i++) { if (!s[i]) { remain++; } }
    const threshold: number = diff === 0 ? 300 : (diff === 1 ? 500 : 650);
    const decideBank: boolean = (this.turnBank + sc >= threshold) || (diff === 2 && sc >= 1000);
    if (decideBank) {
      const gained: number = this.turnBank + sc;
      this.scoreA = this.scoreA + gained;
      console.info('FARKLEAI diff=' + String(diff) + ' roll n=' + String(this.dice.length) + ' sel=' + String(sc)
        + ' turnBank=' + String(this.turnBank) + ' decision=bank gained=' + String(gained) + ' scoreA=' + String(this.scoreA));
      this.msg = TG('电脑停手记分 +') + String(gained);
      Haptics.tap();
      this.tickN++;
      if (this.scoreA >= TARGET) {
        this.finish(false);
        return;
      }
      this.passToPlayer();
      return;
    }
    this.turnBank = this.turnBank + sc;
    const count: number = remain > 0 ? remain : 6;
    const nd: number[] = this.roll(count);
    this.dice = nd;
    this.sel = this.maskSel(nd, 0);
    this.tickN++;
    if (this.bestScore(nd) === 0) {
      console.info('FARKLEAI diff=' + String(diff) + ' sel=' + String(sc) + ' turnBank=' + String(this.turnBank) + ' decision=roll -> BUST');
      this.msg = TG('电脑爆了！本回合 0 分');
      Haptics.tap();
      this.tickN++;
      this.passToPlayer();
      return;
    }
    console.info('FARKLEAI diff=' + String(diff) + ' sel=' + String(sc) + ' turnBank=' + String(this.turnBank) + ' decision=roll n=' + String(count));
    this.scheduleAi(650);
  }

  private passToPlayer(): void {
    this.startPlayerTurn(false);
  }

  private finish(solved: boolean): void {
    if (this.over) { return; }
    this.over = true;
    this.cancelAi();
    this.turn = -1;
    this.msg = solved ? TG('你赢了！') : (LanMatch.isActive() ? TG('对手赢了') : TG('电脑赢了！'));
    this.tickN++;
    if (this.testing) { return; }
    console.info('FARKLEEND solved=' + String(solved) + ' p=' + String(this.scoreP) + ' a=' + String(this.scoreA));
    const res: GameResult = {
      gameId: 'farkle', solved: solved, score: solved ? this.scoreP : this.scoreA, durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  /** RC596：原500分/达标门槛建议策略保持，原提示句不改。 */
  private farkleChoice(total: number, scoreP: number): number {
    if (scoreP + total >= TARGET) { return 2; }   // 收手即可达到本局目标
    if (total >= BANK_LINE) { return 1; }        // 已达保守安全线
    return 0;                                     // 未达线，原建议继续掷
  }

  /** RC596：按原规则“未选中则重掷，全锁则恢复六枚”，返回下一掷实际会掷的骰数。 */
  private diceToReroll(sel: boolean[]): number {
    let locked: number = 0;
    for (let i = 0; i < sel.length; i++) {
      if (sel[i]) { locked++; }
    }
    const remain: number = 6 - locked;
    return remain > 0 ? remain : 6;
  }

  /** RC596：n=1..6 爆点概率，一位小数百分数文本；表外返回0.0不虚构。 */
  private bustPercentText(n: number): string {
    if (n < 1 || n > 6) { return '0.0'; }
    return (FARKLE_BUST_N[n] * 100 / FARKLE_TOTAL_N[n]).toFixed(1);
  }

  /** RC596：真实风险参考，只解释门槛建议并披露下一掷精确爆点率；不是期望最优承诺。 */
  private whyFarkle(kind: number, diceNext: number): string {
    if (diceNext < 1 || diceNext > 6) { return ''; }
    const pct: string = this.bustPercentText(diceNext);
    if (kind === 2) {
      return TG2('风险参考：本回合累计已足以达到5000分目标；再掷 {0} 枚仍有约 {1}% 的爆点风险。', diceNext, pct);
    }
    if (kind === 1) {
      return TG2('风险参考：已达500分安全线；再掷 {0} 枚，爆点概率约 {1}%。', diceNext, pct);
    }
    return TG2('风险参考：未到500分安全线；再掷 {0} 枚，爆点概率约 {1}%。', diceNext, pct);
  }

  private hint(): void {
    if (!this.isMyTurn()) { return; }
    const sc: number = this.selScore();
    if (sc <= 0) {
      const mask: number = this.bestMask(this.dice);
      const bsc: number = mask > 0 ? this.scoreSelection(this.dice, this.maskSel(this.dice, mask)) : 0;
      this.msg = TG('建议：先选中能得分的骰子') + (bsc > 0 ? '（+' + String(bsc) + '）' : '');
      this.tickN++;
      return;
    }
    const total: number = this.turnBank + sc;
    const kind: number = this.farkleChoice(total, this.scoreP);
    if (kind === 2) {
      this.msg = TG('建议：停手记分') + '（+' + String(total) + '）';
    } else if (kind === 1) {
      this.msg = TG('建议：停手记分') + '（+' + String(total) + '）';
    } else {
      this.msg = TG('建议：锁定并再掷') + '（+' + String(total) + '）';
    }
    const nextDice: number = this.diceToReroll(this.sel);
    const why: string = this.whyFarkle(kind, nextDice);
    if (why.length > 0) {
      this.msg = this.msg + '\n' + why;
    }
    this.tickN++;
    // 只描述原建议规则与下一掷风险，不记录/额外读取其他隐藏随机结果。
    const kindName: string = kind === 2 ? 'bank_goal' : (kind === 1 ? 'bank_line' : 'roll');
    const bustN: number = (nextDice >= 1 && nextDice <= 6) ? FARKLE_BUST_N[nextDice] : 0;
    const outcomes: number = (nextDice >= 1 && nextDice <= 6) ? FARKLE_TOTAL_N[nextDice] : 0;
    console.info('FARKLE_WHY self=ADVICE kind=' + kindName + ' turnBank=' + String(this.turnBank)
      + ' selectedScore=' + String(sc) + ' turnTotal=' + String(total) + ' playerScore=' + String(this.scoreP)
      + ' nextDice=' + String(nextDice) + ' bustCount=' + String(bustN) + ' outcomes=' + String(outcomes)
      + ' bustPercent=' + this.bustPercentText(nextDice) + ' hintShown=' + String(why.length > 0));
  }

  /**
   * RC596 可复算自测：精确爆点计数/总样本/百分比、三条门槛分支、锁骰数到重掷数、
   * 三种风险句含真实骰数与概率。纯计算，不掷骰、不改选择/分数/提示/联机状态。
   */
  private runWhyTest(): void {
    const started: number = Date.now();
    const counts: number[] = [4, 16, 60, 204, 600, 1080];
    const totals: number[] = [6, 36, 216, 1296, 7776, 46656];
    const percents: string[] = ['66.7', '44.4', '27.8', '15.7', '7.7', '2.3'];
    let t1: boolean = true;
    let t2: boolean = true;
    for (let n = 1; n <= 6; n++) {
      if (FARKLE_BUST_N[n] !== counts[n - 1] || FARKLE_TOTAL_N[n] !== totals[n - 1]) { t1 = false; }
      if (this.bustPercentText(n) !== percents[n - 1]) { t2 = false; }
    }
    t2 = t2 && this.bustPercentText(0) === '0.0' && this.bustPercentText(7) === '0.0';
    const t3: boolean = this.farkleChoice(500, 0) === 1 && this.farkleChoice(700, 0) === 1
      && this.farkleChoice(500, 4500) === 2 && this.farkleChoice(450, 4500) === 0 && this.farkleChoice(450, 0) === 0;
    const s0: boolean[] = [false, false, false, false, false, false];
    const s1: boolean[] = [true, false, false, false, false, false];
    const s5: boolean[] = [true, true, true, true, true, false];
    const s6: boolean[] = [true, true, true, true, true, true];
    const t4: boolean = this.diceToReroll(s0) === 6 && this.diceToReroll(s1) === 5
      && this.diceToReroll(s5) === 1 && this.diceToReroll(s6) === 6;
    const wGoal: string = this.whyFarkle(2, 6);
    const wBank: string = this.whyFarkle(1, 5);
    const wRoll: string = this.whyFarkle(0, 4);
    const t5: boolean = wGoal.length > 0 && wGoal.indexOf('2.3') >= 0 && wGoal.indexOf('6') >= 0
      && wBank.length > 0 && wBank.indexOf('7.7') >= 0 && wBank.indexOf('5') >= 0
      && wRoll.length > 0 && wRoll.indexOf('15.7') >= 0 && wRoll.indexOf('4') >= 0
      && this.whyFarkle(0, 0) === '' && this.whyFarkle(0, 7) === '';
    const ok: boolean = t1 && t2 && t3 && t4 && t5;
    console.info('FARKLEWHYTEST self=' + (ok ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5)
      + ' ms=' + String(Date.now() - started)
      + ' refs=1:4/6=66.7|2:16/36=44.4|3:60/216=27.8|4:204/1296=15.7|5:600/7776=7.7|6:1080/46656=2.3 choices=bank_goal,bank_line,roll');
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    if (LanMatch.isActive()) { return; }
    this.testing = true;
    const S = (d: number[], mask: number): number => this.scoreSelection(d, this.maskSel(d, mask));
    // t1 单颗：1→100, 5→50, [1,5]→150, [1,1,5]→250
    const d1: number[] = [1, 5, 1];
    const t1: boolean = S(d1, 1) === 100 && S(d1, 2) === 50 && S(d1, 3) === 150 && S([1, 1, 5], 7) === 250;
    // t2 三条：111=300, 222=200, 666=600, 333=300, 444=400, 555=500
    const t2: boolean = S([1, 1, 1], 7) === 300 && S([2, 2, 2], 7) === 200 && S([6, 6, 6], 7) === 600
      && S([3, 3, 3], 7) === 300 && S([4, 4, 4], 7) === 400 && S([5, 5, 5], 7) === 500;
    // t3 四条/五条/六条：1000/2000/3000
    const t3: boolean = S([2, 2, 2, 2], 15) === 1000 && S([3, 3, 3, 3, 3], 31) === 2000 && S([4, 4, 4, 4, 4, 4], 63) === 3000
      && S([1, 1, 1, 1], 15) === 1000;
    // t4 顺子 123456 = 1500
    const t4: boolean = S([1, 2, 3, 4, 5, 6], 63) === 1500;
    // t5 三对 224466 = 1500
    const t5: boolean = S([2, 2, 4, 4, 6, 6], 63) === 1500;
    // t6 非法选择：非得分骰混入返回 -1
    const d6: number[] = [2, 1, 2];
    const t6: boolean = S(d6, 1) === -1 && S(d6, 3) === -1 && S(d6, 0) === -1 && S([2, 2, 2, 3], 15) === -1;
    // t7 最优选择：223422 → 222 三条 200；1,5,2,3,4,6 → 顺子 1500（优于 150）
    const t7: boolean = this.bestScore([2, 3, 4, 6, 2, 2]) === 200 && this.bestScore([1, 5, 2, 3, 4, 6]) === 1500
      && this.bestMask([2, 3, 4, 6, 2, 2]) === 49; // 0b110001：三个 2 在下标 0/4/5
    // t8 爆点：没有 1/5/三张以上/顺子/三对 ⇒ 0
    const t8: boolean = this.bestScore([2, 3, 4, 6]) === 0 && this.bestScore([2, 4, 3, 6, 2, 4]) === 0
      && this.bestScore([2, 2, 3, 3, 4, 6]) === 0; // 不是三对（只有两对），且没有 1/5
    // t9 达标判定：4900 + 已锁 50 + 当前选 100 ≥ 5000 停手 ⇒ 胜
    this.scoreP = 4900; this.scoreA = 100; this.turnBank = 50; this.over = false; this.turn = 0;
    this.dice = [1, 2, 3, 4, 6, 2]; this.sel = [true, false, false, false, false, false];
    this.bank();
    const t9: boolean = this.over && this.scoreP === 5050 && this.msg === TG('你赢了！');
    // t10 难度路由
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('farkle') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('farkle') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t10: boolean = hardOk && easyOk;

    this.testing = false;
    this.over = false;
    this.aiPending = false;
    this.cancelAi();
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9 && t10;
    console.info('FARKLETEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5)
      + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t9=' + String(t9) + ' t10=' + String(t10));
  }

  // ───────── 界面 ─────────

  private dieIdx(): number[] {
    const a: number[] = [];
    for (let i = 0; i < this.dice.length; i++) { a.push(i); }
    return a;
  }

  private previewScore(): number {
    const sc: number = this.selScore();
    return sc > 0 ? sc : 0;
  }

  /**
   * 骰子边长（vp）：按 Bp.width 适配。
   * 实际可用宽 = 屏宽 − 72vp（GameHost 外距 20×2 + Column 内距 16×2；onemore7 实测按钮行 [108..972]px = 288vp）。
   * 宽屏：46 骰子 + 52 预览 + 6×6 间距 = 364vp（440vp 屏可用 368）✓
   * 窄屏 360vp：39 骰子 + 40 预览 + 6×2 间距 = 286vp ≤ 288 ✓（RC425 用 42/40/6 仍溢出到屏幕右缘）
   */
  private dieSize(): number {
    const avail: number = Bp.width - 72;
    let wide: number = Math.floor((avail - 52 - 6 * Space.xs) / 6);
    if (wide >= 46) { return 46; }
    let d: number = Math.floor((avail - 40 - 6 * Space.xxs) / 6);
    if (d > 42) { d = 42; }
    if (d < 34) { d = 34; }
    return d;
  }

  private dieGap(): number {
    return this.dieSize() >= 46 ? Space.xs : Space.xxs;
  }

  private previewWidth(): number {
    return this.dieSize() >= 46 ? 52 : 40;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // RC751：语言文化背景推广批次1——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC746：奥森反馈「底部小插画构图太丑」——原常驻小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；不参与玩法/判定/计分）。
      // RC730：豆包CLI原生原创水粉插画《小鸭宝宝的六颗圆点骰子》。常驻规则下方作无字纯装饰；六颗纯圆点木骰不参与骰子结果、计分或爆骰。
        Image(LangCultureBg.art($r('app.media.farkle_ducklings_six_dice_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('贪心骰子')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('目标') + ' ' + String(TARGET)).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(TG('你') + ' ' + String(this.scoreP) + ' : ' + String(this.scoreA) + ' '
          + (LanMatch.isActive() ? TG('对手') : TG('电脑')))
          .fontSize(FontSize.sm).fontColor(Palette.violet).layoutWeight(1)
        Text(TG('本回合') + ' ' + ((LanMatch.isActive() ? this.turn !== this.myTurnIndex() : this.turn === 1) ? (LanMatch.isActive() ? TG('对手') : TG('电脑')) : TG('你')) + ' +' + String(this.turnBank))
          .fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
      }
      .width('100%')

          // RC596：风险参考最多两行，原msg从3行放宽到5行；原文案与控件不变，实拍中/英/德确认全显。
          Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(5)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')

      Row({ space: this.dieGap() }) {
        ForEach(this.dieIdx(), (i: number) => {
          Text(String(this.dice[i])).fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
            .fontColor(this.sel[i] ? '#FFFFFF' : this.theme.ink).textAlign(TextAlign.Center)
            .width(this.dieSize()).height(this.dieSize()).borderRadius(Radius.md)
            .backgroundColor(this.sel[i] ? Palette.violet : Skin.surfaceBg(this.theme.surfaceAlt))
            .onClick(() => { this.toggleDie(i); })
        }, (i: number) => 'd' + String(i))
        Text('+' + String(this.previewScore())).fontSize(this.dieSize() >= 46 ? FontSize.sm : FontSize.xs)
          .fontWeight(FontWeight.Bold).fontColor(Palette.violet).width(this.previewWidth()).textAlign(TextAlign.Center)
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Row({ space: Space.xs }) {
        // RC737：旧RC735包全18语实拍，两枚半宽主按钮用默认水平内边距时，日语锁定并再掷、韩语锁定并再掷、俄语锁定并再掷、波兰语停手记分被省略号截短。保留两行各两枚、字号、高度、颜色、启用条件与处理器，仅给顶排两枚主按钮加左右2vp内边距释放默认留白；底排提示/重开已完整，不改。
        Button(TG('锁定并再掷')).fontSize(FontSize.sm).padding({ left: 2, right: 2 })
          .backgroundColor(Palette.violet).fontColor('#FFFFFF').height(40).layoutWeight(1)
          .enabled(this.isMyTurn() && !this.over && this.previewScore() > 0)
          .onClick(() => { Haptics.tap(); this.lockAndRoll(); })
        Button(TG('停手记分')).fontSize(FontSize.sm).padding({ left: 2, right: 2 })
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(40).layoutWeight(1)
          .enabled(this.isMyTurn() && !this.over && this.previewScore() > 0)
          .onClick(() => { Haptics.tap(); this.bank(); })
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Button(TG('提示')).fontSize(FontSize.xs)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(32).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重开')).fontSize(FontSize.xs)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(32).layoutWeight(1)
          .onClick(() => { Haptics.tap(); if (LanMatch.isActive()) { LanMatch.requestRestart(); } this.reset(); })
      }
      .width('100%')

      Text(TG('选能得分的骰子：单颗 1=100、5=50，三张同点数 200-600，四/五/六条 1000/2000/3000，顺子 1500，三对 1500'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(3)
      Text(TG('爆了本回合 0 分；先到 5000 分者胜'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center)

    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
    }
    .width('100%').height('100%')
  }
}
