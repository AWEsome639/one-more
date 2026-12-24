/**
 * 抽乌龟 / Old Maid（第 407 款）—— 盲抽对手暗牌的聚会型纸牌（牌类·运气·聚会）
 *
 * 规则（2 人，闭合）：
 *  · 53 张牌：52 张标准牌 + 1 张小丑（🃏，唯一不能成对的牌）；起手 玩家 27 张 / 电脑 26 张；
 *  · 发牌后先把手里**两张同点数的牌**自动成对打出（不管花色）；
 *  · 轮到你：点对手的一张**背面牌**（看不出点数）抽走：抽到的牌若与手里某张同点数 ⇒ 立刻成对打出，并**继续抽**；
 *    抽到的牌不成对 ⇒ 轮到对手；
 *  · 先把手牌出完者胜（对方最后剩下的那张就是「乌龟」小丑牌）。
 *
 * AI：简单档固定抽最左边一张（可被针对）；普通/困难档随机抽一张（盲抽无信息，棋力差别仅在可预测性）。
 * 自测：OLDMAIDTEST（牌堆 53 唯一 / 成对打出 / 盲抽转移 / 抽成对续抽 / 抽不成对换手 / 电脑成对 / 小丑不可成对 / 牌面 / 难度路由）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const SUIT_CH: string[] = ['♠', '♥', '♦', '♣'];
const RANK_CH: string[] = ['A', '2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K'];
const JOKER: number = 52;

/**
 * RC713：抽乌龟电脑选下标。只接收玩家手牌长度、难度、电脑自己是否确定小丑在玩家手里的位置及随机数，
 * 不接收 handP/手牌内容，所以困难档不可能偷看玩家隐藏牌面。
 *  - 简单(diff<=0)：保持旧行为，固定抽最左。
 *  - 普通(diff===1)：保持旧行为，全场均匀随机。
 *  - 困难(diff>=2)：若确定小丑位置且还有其他牌，把随机数等概率映射到“除小丑外的所有位置”，绝不选小丑；
 *    若位置未知或只剩小丑，则仍按原范围随机/唯一选择。普通与简单不使用记牌信息。
 */
function oldMaidAiIndex(len: number, diff: number, jokerKnown: boolean, jokerIdx: number, roll: number): number {
  if (len <= 0) {
    return -1;
  }
  if (diff <= 0) {
    return 0;
  }
  let r: number = roll;
  if (!(r >= 0 && r < 1)) {
    r = 0;
  }
  if (diff >= 2 && jokerKnown && jokerIdx >= 0 && jokerIdx < len) {
    if (len === 1) {
      return 0;
    }
    let pick: number = Math.floor(r * (len - 1));
    if (pick >= jokerIdx) {
      pick = pick + 1;
    }
    return pick;
  }
  return Math.floor(r * len);
}

@Component
export struct GOldMaid {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private handP: number[] = [];
  @State private handA: number[] = [];
  @State private pairsP: number = 0;
  @State private pairsA: number = 0;
  @State private turn: number = 0;           // 0 玩家 / 1 AI
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  /** 联机：确定性洗牌/抽牌的 LCG 状态（共享种子） */
  private rngState: number = 0;
  /** 联机：本回合已抽的下标序列（换手/终局时打包发出） */
  private lanIdx: number[] = [];
  /**
   * RC713：电脑对“小丑在玩家手里哪个位置”的合法记忆，初始未知。
   * 只有小丑从电脑自己的 handA 被玩家抽走（该牌原本属于电脑，且公开显示抽取结果），
   * 电脑才知道它被追加到玩家手牌末尾；之后玩家打对子只更新下标，绝不扫描隐藏牌面来推断。
   */
  private aiJokerKnown: boolean = false;
  private aiJokerIdx: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    LanMatch.setSetupHandler((_s: number) => { this.reset(); });
    if (LanMatch.isActive()) {
      if (LanMatch.mySide() === Side.HOST) { LanMatch.beginSetup(Date.now() % 900000 + 1000); }
      else { LanMatch.requestSetup(); }
    }
    this.reset();
    this.startedAt = Date.now();
    // 联机不跑本地自测：自测里的对局动作/洗牌会走 LAN 分支或扰动 LCG（RC413 Old Maid LAN 抓出）
    if (!LanMatch.isActive()) { setTimeout(() => { this.runSelfTest(); }, 80); }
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

  private nextRand(): number {
    this.rngState = (Math.imul(this.rngState, 1664525) + 1013904223) >>> 0;
    return this.rngState / 4294967296;
  }

  private rand(): number {
    if (LanMatch.isActive() && this.rngState !== 0) { return this.nextRand(); }
    return Math.random();
  }

  // ───────── 牌面（纯函数） ─────────

  private isJoker(card: number): boolean { return card === JOKER; }
  private suitOf(card: number): number { return Math.floor(card / 13); }
  private rankIdx(card: number): number { return card % 13; }
  private label(card: number): string {
    if (card === JOKER) { return '🃏'; }
    return SUIT_CH[this.suitOf(card)] + RANK_CH[this.rankIdx(card)];
  }
  private isRed(card: number): boolean { const s: number = this.suitOf(card); return s === 1 || s === 2; }

  private shuffled(cards: number[]): number[] {
    const a: number[] = cards.slice();
    for (let i = a.length - 1; i > 0; i--) {
      const j: number = Math.floor(this.rand() * (i + 1));
      const t: number = a[i]; a[i] = a[j]; a[j] = t;
    }
    return a;
  }

  private countRank(hand: number[], r: number): number {
    let n: number = 0;
    for (let i = 0; i < hand.length; i++) {
      if (!this.isJoker(hand[i]) && this.rankIdx(hand[i]) === r) { n++; }
    }
    return n;
  }

  /** 打掉玩家手里所有同点数对子（只移除成对的 2k 张，余数单张保留）；返回打出对数 */
  private stripP(): number {
    // RC409 真机数据抓出 bug：原实现把「≥2 张同点数」的所有牌都丢掉（3 张只算 1 对、白丢 1 张）→ 改为按余数保留
    const allow: number[] = [];
    for (let r = 0; r < 13; r++) { allow.push(this.countRank(this.handP, r) % 2); }
    const kept: number[] = [];
    for (let i = 0; i < this.handP.length; i++) {
      const c: number = this.handP[i];
      if (this.isJoker(c)) { kept.push(c); continue; }
      const r: number = this.rankIdx(c);
      if (allow[r] > 0) { kept.push(c); allow[r] = allow[r] - 1; }
    }
    const pairs: number = (this.handP.length - kept.length) / 2;
    this.handP = kept;
    this.pairsP = this.pairsP + pairs;
    return pairs;
  }

  /** 打掉电脑手里所有同点数对子（同规则：保留余数单张）；返回打出对数 */
  private stripA(): number {
    const allow: number[] = [];
    for (let r = 0; r < 13; r++) { allow.push(this.countRank(this.handA, r) % 2); }
    const kept: number[] = [];
    for (let i = 0; i < this.handA.length; i++) {
      const c: number = this.handA[i];
      if (this.isJoker(c)) { kept.push(c); continue; }
      const r: number = this.rankIdx(c);
      if (allow[r] > 0) { kept.push(c); allow[r] = allow[r] - 1; }
    }
    const pairs: number = (this.handA.length - kept.length) / 2;
    this.handA = kept;
    this.pairsA = this.pairsA + pairs;
    return pairs;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cancelAi();
    this.aiJokerKnown = false;
    this.aiJokerIdx = -1;
    if (LanMatch.isActive()) { this.resetLan(); return; }
    this.rngState = 0;
    const deck: number[] = [];
    for (let i = 0; i <= 52; i++) { deck.push(i); }
    const sh: number[] = this.shuffled(deck);
    this.handP = sh.slice(0, 27);
    this.handA = sh.slice(27, 53);
    this.pairsP = 0;
    this.pairsA = 0;
    this.turn = 0;
    this.over = false;
    this.stripP();
    this.stripA();
    this.msg = TG('轮到你：点对手一张背面牌抽牌；抽到成对的牌会打出，继续抽');
    this.tickN++;
    if (this.handP.length === 0) { this.finish(true); } else if (this.handA.length === 0) { this.finish(false); }
  }

  /** 联机发牌：两端同一 seed 生成同一副牌；各端 handP=自己手牌、handA=对手手牌（界面只显示张数） */
  private resetLan(): void {
    this.cancelAi();
    this.aiJokerKnown = false;
    this.aiJokerIdx = -1;
    const seed: number = LanMatch.seedValue();
    const meIdx: number = this.myTurnIndex();
    this.pairsP = 0;
    this.pairsA = 0;
    this.turn = 0;
    this.over = false;
    this.lanIdx = [];
    this.handP = [];
    this.handA = [];
    if (seed <= 0) {
      this.rngState = 0;
      this.msg = meIdx === 0 ? TG('轮到你：点对手一张背面牌抽牌；抽到成对的牌会打出，继续抽') : TG('轮到对手');
      this.tickN++;
      return;
    }
    this.rngState = seed >>> 0;
    LanMatch.setTurn(Side.HOST); // 重发种子视为回到房主先手
    const deck: number[] = [];
    for (let i = 0; i <= 52; i++) { deck.push(i); }
    const sh: number[] = this.shuffled(deck);
    const p0: number[] = sh.slice(0, 27);
    const p1: number[] = sh.slice(27, 53);
    if (meIdx === 0) { this.handP = p0; this.handA = p1; } else { this.handP = p1; this.handA = p0; }
    this.stripP();
    this.stripA();
    this.msg = meIdx === 0 ? TG('轮到你：点对手一张背面牌抽牌；抽到成对的牌会打出，继续抽') : TG('轮到对手');
    this.tickN++;
    if (this.handP.length === 0) { this.finish(true); } else if (this.handA.length === 0) { this.finish(false); }
  }

  /** 联机：把本回合已抽的下标序列发给对方（ending=true 表示本局终局） */
  private sendLanTurn(ending: boolean, winner: number = -1): void {
    if (!LanMatch.isActive()) { return; }
    if (!LanMatch.myTurn()) { return; }
    // 终局包带胜者座位：!0 或 !1（双方同时手空时接收方不能靠本地推断）
    const mv: string = 't' + this.lanIdx.join(',') + (ending ? ('!' + String(winner)) : '');
    this.lanIdx = [];
    console.info('OMNET send=' + mv);
    LanMatch.record(mv);
  }

  /** 联机：对方一次抽牌的重演（对方从我 handP 取第 index 张；成对则对方打出） */
  private remoteDraw(index: number): void {
    if (index < 0 || index >= this.handP.length) { return; }
    const card: number = this.handP[index];
    const np: number[] = this.handP.slice();
    np.splice(index, 1);
    this.handP = np;
    const na: number[] = this.handA.slice();
    na.push(card);
    this.handA = na;
    const paired: boolean = !this.isJoker(card) && this.countRank(this.handA, this.rankIdx(card)) >= 2;
    if (paired) { this.stripA(); }
  }

  /** 联机：收到对方整回合 t<下标,…>[!] */
  private applyRemote(d: string): void {
    console.info('OMNET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    if (!d.startsWith('t')) { return; }
    let body: string = d.substring(1);
    let ending: boolean = false;
    let winner: number = -1;
    const bang: number = body.indexOf('!');
    if (bang >= 0) {
      ending = true;
      const w: string = body.substring(bang + 1);
      if (w.length > 0) { winner = Number.parseInt(w, 10); }
      body = body.substring(0, bang);
    }
    if (body.length > 0) {
      const parts: string[] = body.split(',');
      for (let i = 0; i < parts.length; i++) {
        const idx: number = Number.parseInt(parts[i], 10);
        if (isNaN(idx) || idx < 0) { return; }
        this.remoteDraw(idx);
      }
    }
    Haptics.tap();
    this.tickN++;
    if (ending) {
      if (winner >= 0) { this.finish(winner === this.myTurnIndex()); }
      else if (this.handP.length === 0) { this.finish(true); } else { this.finish(false); }
      return;
    }
    this.turn = this.myTurnIndex();
    this.lanIdx = [];
    this.msg = TG('轮到你：点对手一张背面牌抽牌；抽到成对的牌会打出，继续抽');
    this.tickN++;
  }

  private scheduleAi(delay: number): void {
    if (this.testing || this.over || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  /** 玩家点对手的一张背面牌（index 为对手手牌位置，牌面不可见）抽走 */
  private tapHidden(index: number): void {
    if (this.over || !this.isMyTurn()) { return; }
    if (index < 0 || index >= this.handA.length) { return; }
    const card: number = this.handA[index];
    const na: number[] = this.handA.slice();
    na.splice(index, 1);
    this.handA = na;
    const np: number[] = this.handP.slice();
    np.push(card);
    this.handP = np;
    const paired: boolean = !this.isJoker(card) && this.countRank(this.handP, this.rankIdx(card)) >= 2;
    // RC713：小丑原本在电脑手里，被玩家公开抽走后追加到玩家末尾；这是电脑凭自己的手牌即可知道的合法信息。
    if (this.isJoker(card)) {
      this.aiJokerKnown = true;
      this.aiJokerIdx = this.handP.length - 1;
    }
    if (paired) {
      this.stripP();
      // 玩家打出对子会移除两张牌，电脑已知的小丑位置随玩家手牌收缩而左移；只维护已知下标，不据此窥牌。
      if (this.aiJokerKnown) {
        const movedJoker: number = this.handP.indexOf(JOKER);
        this.aiJokerKnown = movedJoker >= 0;
        this.aiJokerIdx = movedJoker;
      }
      this.msg = TG('抽到') + ' ' + this.label(card) + TG('，成对打出！继续抽');
      Haptics.tap();
      this.tickN++;
      if (LanMatch.isActive()) { this.lanIdx.push(index); }
      if (this.handP.length === 0) { this.sendLanTurn(true, this.myTurnIndex()); this.finish(true); return; }
      // RC411 整局抓出的边界：我把对手最后一张抽走了（对手手牌先空）⇒ 对手先出完，对手胜（不再继续抽）
      if (this.handA.length === 0) { this.sendLanTurn(true, 1 - this.myTurnIndex()); this.finish(false); return; }
      return; // 成对打出后继续抽
    }
    if (LanMatch.isActive()) {
      this.lanIdx.push(index);
      this.msg = TG('抽到') + ' ' + this.label(card) + '，' + TG('轮到对手');
      Haptics.tap();
      this.tickN++;
      if (this.handA.length === 0) { this.sendLanTurn(true, 1 - this.myTurnIndex()); this.finish(false); return; }
      this.sendLanTurn(false);
      this.turn = 1 - this.myTurnIndex();
      this.tickN++;
      return;
    }
    this.msg = TG('抽到') + ' ' + this.label(card) + TG('，不成对，轮到电脑');
    Haptics.tap();
    this.tickN++;
    if (this.handA.length === 0) { this.finish(false); return; }
    this.turn = 1;
    this.scheduleAi(520);
  }

  private aiStep(): void {
    if (this.over || this.turn !== 1) { return; }
    if (this.handA.length === 0) { this.finish(false); return; }
    if (this.handP.length === 0) { this.finish(true); return; }
    const diff: number = GameDiff.of('old_maid');
    // RC713：选择函数只得到长度/难度/电脑自己记下的小丑位置/随机数，看不到玩家隐藏牌；抽出后才读取被抽牌执行规则。
    const idx: number = oldMaidAiIndex(this.handP.length, diff, this.aiJokerKnown, this.aiJokerIdx, Math.random());
    const card: number = this.handP[idx];
    const np: number[] = this.handP.slice();
    np.splice(idx, 1);
    this.handP = np;
    const na: number[] = this.handA.slice();
    na.push(card);
    this.handA = na;
    if (this.isJoker(card)) {
      // 电脑抽到了它，小丑转入电脑自己手里，不再位于玩家手牌。
      this.aiJokerKnown = false;
      this.aiJokerIdx = -1;
    } else if (this.aiJokerKnown) {
      // 安全牌被抽走并配对，小丑仍在玩家手里；电脑按自己记住的位置随下标前移。
      const remainJoker: number = this.handP.indexOf(JOKER);
      this.aiJokerKnown = remainJoker >= 0;
      this.aiJokerIdx = remainJoker;
    }
    const paired: boolean = !this.isJoker(card) && this.countRank(this.handA, this.rankIdx(card)) >= 2;
    if (paired) {
      this.stripA();
      console.info('OLDMAIDAI diff=' + String(diff) + ' draw=' + this.label(card) + ' paired=true pairsA=' + String(this.pairsA)
        + ' rememberJoker=' + String(this.aiJokerKnown) + ' jokerIdx=' + String(this.aiJokerIdx)
        + ' handA=' + String(this.handA.length) + ' handP=' + String(this.handP.length));
      this.msg = TG('电脑抽走了你的') + ' ' + this.label(card) + TG('，成对打出，电脑继续');
      Haptics.tap();
      this.tickN++;
      if (this.handA.length === 0) { this.finish(false); return; }
      // 对称边界：电脑抽走我最后一张并成对打出 ⇒ 我先出完手牌，我胜
      if (this.handP.length === 0) { this.finish(true); return; }
      this.scheduleAi(650);
      return;
    }
    console.info('OLDMAIDAI diff=' + String(diff) + ' draw=' + this.label(card) + ' paired=false pairsA=' + String(this.pairsA)
      + ' rememberJoker=' + String(this.aiJokerKnown) + ' jokerIdx=' + String(this.aiJokerIdx)
      + ' handA=' + String(this.handA.length) + ' handP=' + String(this.handP.length));
    this.msg = TG('电脑抽走了你的') + ' ' + this.label(card) + TG('，不成对，轮到你了');
    Haptics.tap();
    this.tickN++;
    if (this.handP.length === 0) { this.finish(true); return; }
    this.turn = 0;
    this.tickN++;
  }

  private finish(solved: boolean): void {
    if (this.over) { return; }
    this.over = true;
    this.cancelAi();
    this.turn = -1;
    this.msg = solved ? TG('你赢了！') : (LanMatch.isActive() ? TG('对手赢了') : TG('电脑赢了！'));
    this.tickN++;
    if (this.testing) { return; }
    console.info('OLDMAIDEND solved=' + String(solved) + ' p=' + String(this.pairsP) + ' a=' + String(this.pairsA)
      + ' handP=' + String(this.handP.length) + ' handA=' + String(this.handA.length));
    const res: GameResult = {
      gameId: 'old_maid', solved: solved, score: solved ? 100 + this.pairsP * 10 : this.pairsP * 10, durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || !this.isMyTurn()) { return; }
    this.msg = TG('抽到能成对的牌会立刻打出并继续；不成对就换对手');
    this.tickN++;
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    if (LanMatch.isActive()) { return; }
    this.testing = true;
    // t1 牌堆 53 张唯一（含 🃏=52）
    const seen: boolean[] = [];
    for (let i = 0; i <= 52; i++) { seen.push(false); }
    const deck: number[] = [];
    for (let i = 0; i <= 52; i++) { deck.push(i); }
    const sh: number[] = this.shuffled(deck);
    let dup: boolean = false;
    for (let i = 0; i < 53; i++) { if (seen[sh[i]]) { dup = true; } seen[sh[i]] = true; }
    const t1: boolean = sh.length === 53 && !dup;

    // t2 成对打出：♠5 ♥5 ♣9 ♦9 ♠Q ⇒ 只剩 ♠Q，打出 2 对
    this.handP = [4, 17, 47, 34, 11]; this.handA = []; this.pairsP = 0; this.pairsA = 0; this.over = false; this.turn = 0;
    const formed2: number = this.stripP();
    const t2: boolean = formed2 === 2 && this.handP.length === 1 && this.handP[0] === 11 && this.pairsP === 2;

    // t3 盲抽不成对：玩家 [♠Q]，对手 [♠7, ♣9] → 抽位置 0 得 ♠7 ⇒ 手牌 2 张、对手 1 张、换手
    this.handP = [11]; this.handA = [6, 47]; this.turn = 0; this.over = false; this.pairsP = 0; this.pairsA = 0;
    this.tapHidden(0);
    const t3: boolean = this.handP.length === 2 && this.handA.length === 1 && this.turn === 1 && !this.over;

    // t4 抽成对并打完：玩家 [♠5]，对手 [♥5, ♣9] → 抽 ♥5 成对打出 ⇒ 手牌空 ⇒ 胜
    this.handP = [4]; this.handA = [17, 47]; this.turn = 0; this.over = false; this.pairsP = 0; this.pairsA = 0;
    this.tapHidden(0);
    const t4: boolean = this.over && this.handP.length === 0 && this.pairsP === 1 && this.msg === TG('你赢了！');

    // t5 抽成对但手里还有牌 ⇒ 继续抽（turn 仍 0）
    this.handP = [4, 47]; this.handA = [17, 6]; this.turn = 0; this.over = false; this.pairsP = 0; this.pairsA = 0;
    this.tapHidden(0);
    const t5: boolean = !this.over && this.handP.length === 1 && this.handP[0] === 47 && this.turn === 0 && this.pairsP === 1;

    // t6 电脑抽牌：简单档固定抽最左 —— 电脑 [♠5]，玩家 [♥5, ♥9] ⇒ 抽 ♥5 配对打出、电脑手空 ⇒ 电脑胜
    this.handP = [17, 21]; this.handA = [4]; this.turn = 1; this.over = false; this.pairsP = 0; this.pairsA = 0;
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    this.aiStep();
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t6: boolean = this.over && this.handA.length === 0 && this.pairsA === 1 && this.msg === TG('电脑赢了！');

    // t7 小丑不可成对
    this.handP = [52, 13]; this.handA = []; this.over = false; this.pairsP = 0;
    const f7: number = this.stripP();
    const t7: boolean = f7 === 0 && this.handP.length === 2 && this.pairsP === 0;

    // t8 牌面
    const t8: boolean = this.label(0) === '♠A' && this.label(9) === '♠10' && this.label(52) === '🃏';

    // t10 三张同点数只打出一对、余 1 张保留（RC409 真机抓出的丢牌 bug 回归用例）
    this.handP = [4, 17, 30, 47]; this.handA = []; this.pairsP = 0; this.pairsA = 0;
    const f10: number = this.stripP();
    let five: number = 0;
    for (let i = 0; i < this.handP.length; i++) { if (this.rankIdx(this.handP[i]) === 4) { five++; } }
    const t10: boolean = f10 === 1 && this.handP.length === 2 && five === 1 && this.pairsP === 1;

    // t11 边界：玩家抽走电脑最后一张（不成对）⇒ 电脑手牌先空，电脑胜（RC411 整局死锁 bug 的回归）
    this.handP = [11]; this.handA = [1]; this.turn = 0; this.over = false; this.pairsP = 0; this.pairsA = 0;
    this.tapHidden(0);
    const t11: boolean = this.over && this.handA.length === 0 && this.msg === TG('电脑赢了！');

    // t12 对称边界：电脑（简单档抽最左）抽走玩家最后一张并成对打出 ⇒ 玩家手牌先空，玩家胜
    this.handP = [17]; this.handA = [4, 6]; this.turn = 1; this.over = false; this.pairsP = 0; this.pairsA = 0;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    this.aiStep();
    AppStorage.setOrCreate<string>('forcedDiff', '');
    const t12: boolean = this.over && this.handP.length === 0 && this.pairsA === 1 && this.msg === TG('你赢了！');

    // t9 难度路由
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('old_maid') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('old_maid') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t9: boolean = hardOk && easyOk;

    // RC713 t13：纯选择器只按难度/电脑自己记下的位置/随机数决策；困难档等概率映射到“除已知小丑外的所有位置”。
    const pUnknown: number = oldMaidAiIndex(5, 2, false, 2, 0.5);
    const pSkip: number = oldMaidAiIndex(5, 2, true, 2, 0.5);
    const pLow: number = oldMaidAiIndex(5, 2, true, 2, 0.0);
    const pHigh: number = oldMaidAiIndex(5, 2, true, 2, 0.999999);
    const pLeft: number = oldMaidAiIndex(3, 2, true, 0, 0.99);
    const pOnly: number = oldMaidAiIndex(1, 2, true, 0, 0.4);
    const pNormal: number = oldMaidAiIndex(5, 1, true, 2, 0.5);
    const pEasy: number = oldMaidAiIndex(5, 0, true, 0, 0.5);
    const t13: boolean = pUnknown === 2 && pSkip === 3 && pLow === 0 && pHigh === 4 && pLeft === 2 &&
      pOnly === 0 && pNormal === 2 && pEasy === 0;

    // RC713 t14：玩家从电脑手里公开抽走小丑 ⇒ 困难电脑只知道它被追加到末尾；下一抽避开它并清空自己手牌获胜。
    this.handP = [4]; this.handA = [JOKER, 17]; this.turn = 0; this.over = false; this.pairsP = 0; this.pairsA = 0;
    this.aiJokerKnown = false; this.aiJokerIdx = -1;
    this.tapHidden(0);
    const trackedPublicDraw: boolean = this.aiJokerKnown && this.aiJokerIdx === 1 && this.turn === 1 &&
      this.handP.length === 2 && this.handP[1] === JOKER && this.handA.length === 1;
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    this.aiStep();
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t14: boolean = trackedPublicDraw && this.over && this.pairsA === 1 && this.handA.length === 0 &&
      this.handP.length === 1 && this.handP[0] === JOKER;

    // RC713 t15：困难电脑已记小丑在中间，连续两抽都避开它；每次移除后位置随下标前移，最终电脑清空手牌。
    this.handP = [17, JOKER, 21]; this.handA = [4, 8]; this.turn = 1; this.over = false; this.pairsP = 0; this.pairsA = 0;
    this.aiJokerKnown = true; this.aiJokerIdx = 1;
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    this.aiStep();
    const afterOneSafe: boolean = !this.over && this.pairsA === 1 && this.handA.length === 1 && this.handP.length === 2 &&
      this.aiJokerKnown && this.handP.indexOf(JOKER) >= 0 && this.aiJokerIdx === this.handP.indexOf(JOKER);
    this.aiStep();
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t15: boolean = afterOneSafe && this.over && this.pairsA === 2 && this.handA.length === 0 &&
      this.handP.length === 1 && this.handP[0] === JOKER;

    this.testing = false;
    this.over = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9 && t10 && t11 && t12 && t13 && t14 && t15;
    console.info('OLDMAIDTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5)
      + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t9=' + String(t9) + ' t10=' + String(t10)
      + ' t11=' + String(t11) + ' t12=' + String(t12) + ' t13=' + String(t13) + ' t14=' + String(t14) + ' t15=' + String(t15)
      + ' skip=' + String(pSkip) + ' low=' + String(pLow) + ' high=' + String(pHigh) + ' normal=' + String(pNormal));
  }

  // ───────── 界面 ─────────

  private cardFg(card: number): string {
    if (this.isRed(card)) { return '#D64545'; }
    return this.theme.ink;
  }

  private hideIdx(): number[] {
    const a: number[] = [];
    for (let i = 0; i < this.handA.length; i++) { a.push(i); }
    return a;
  }

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('抽乌龟')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('你') + ' ' + String(this.handP.length) + ' ' + TG('张') + ' : '
          + (LanMatch.isActive() ? TG('对手') : TG('电脑')) + ' ' + String(this.handA.length) + ' ' + TG('张'))
          .fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(TG('打出对子') + ' ' + TG('你') + ' ' + String(this.pairsP) + ' : ' + String(this.pairsA) + ' '
          + (LanMatch.isActive() ? TG('对手') : TG('电脑')))
          .fontSize(FontSize.xs).fontColor(Palette.violet).layoutWeight(1)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')

      Row({ space: Space.sm }) {
        Button(TG('提示')).fontSize(FontSize.sm)
          .backgroundColor(Palette.violet).fontColor('#FFFFFF').height(38).width(160)
          .enabled(this.isMyTurn())
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).width(160)
          .onClick(() => { Haptics.tap(); if (LanMatch.isActive()) { if (LanMatch.mySide() === Side.HOST) { LanMatch.beginSetup(Date.now() % 900000 + 1000); } LanMatch.requestRestart(); } this.reset(); })
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Text(TG('对手') + ' ' + String(this.handA.length) + ' ' + TG('张') + TG('：点一张背面牌抽走'))
        .fontSize(FontSize.xs).fontColor(this.theme.inkSoft)

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        ForEach(this.hideIdx(), (i: number) => {
          Button('?').fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
            .backgroundColor(this.isMyTurn() ? Palette.violet : Skin.surfaceBg(this.theme.surfaceAlt))
            .fontColor(this.isMyTurn() ? '#FFFFFF' : this.theme.inkSoft)
            .height(52).width(44).margin({ left: 2, right: 2, top: 3 })
            .enabled(this.isMyTurn())
            .onClick(() => { this.tapHidden(i); })
        }, (i: number) => 'h' + String(i))
      }
      .width('100%')

      Text(TG('你的手牌') + '（' + String(this.handP.length) + ' ' + TG('张') + '）')
        .fontSize(FontSize.xs).fontColor(this.theme.inkSoft).margin({ top: Space.xs })

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        ForEach(this.handP, (card: number) => {
          Text(this.label(card)).fontSize(this.label(card).length > 2 ? FontSize.xs : FontSize.sm).fontWeight(FontWeight.Bold)
            .fontColor(this.cardFg(card)).textAlign(TextAlign.Center)
            .backgroundColor(Skin.surfaceBg(this.theme.surfaceAlt))
            .borderRadius(Radius.sm).height(40).width(52).margin({ left: 3, right: 3, top: 3 })
        }, (card: number) => 'p' + String(card))
      }
      .width('100%')

      Text(TG('抽到成对的牌立刻打出并继续；不成对就换手；先出完手牌者胜'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(2).margin({ top: Space.xs })
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
