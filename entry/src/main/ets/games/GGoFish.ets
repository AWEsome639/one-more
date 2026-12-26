/**
 * 钓鱼 / Go Fish（第 406 款）—— 经典「问牌·凑四张」纸牌游戏（牌类·记忆·聚会）
 *
 * 规则（2 人，规则闭合）：
 *  · 52 张牌（4 花色 × A,2..K），各起手 7 张，余下为牌堆；手里凑齐 4 张同点数立即自动「成书」（打出不计手牌）；
 *  · 轮到你：点手里任意一张牌，向对手「要」这个点数的全部牌：
 *      - 对手有 → 全部给你；成书入账；你继续要牌（手里还有牌时）；
 *      - 对手没有 → 你从牌堆摸 1 张；若摸到的正是所问点数 → 可以继续要；否则轮到对手；
 *  · 轮到某人时其手里无牌：牌堆不空先摸 1 张，牌堆也空则本局结束；
 *  · 牌堆空且轮到无手牌者时结束：成书（4 张同点数）多者胜，相等和棋。
 *
 * AI 三档：简单随机从手里挑一个点数问；普通问手里张数最多的点数；困难同普通、并列时轮换选择；
 * 自测：GOFISHTEST（牌堆唯一 / 给牌转移 / 摸到同点数继续 / 摸到别的换手 / 摸成书 / AI 选点数 / 终局判定 / 牌面 / 难度路由）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { LengthMetrics } from '@kit.ArkUI';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const SUIT_CH: string[] = ['♠', '♥', '♦', '♣'];
const RANK_CH: string[] = ['A', '2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K'];

@Component
export struct GGoFish {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private handP: number[] = [];
  @State private handA: number[] = [];
  @State private stock: number[] = [];
  @State private booksP: number = 0;
  @State private booksA: number = 0;
  @State private turn: number = 0;           // 0 玩家 / 1 AI
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  /** 联机：确定性洗牌/摸牌的 LCG 状态（共享种子初始化，两端序列一致） */
  private rngState: number = 0;
  /** 联机：本回合已做的问牌（a<点数>），换手时打包成一条消息发出 */
  private lanAsks: string[] = [];
  /** 联机：本回合开局因手空先摸了 1 张（消息加 d 前缀，供对方镜像） */
  private lanStartDrew: boolean = false;

  aboutToAppear(): void {
    console.info('LANGBG game=go_fish lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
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

  private suitOf(card: number): number { return Math.floor(card / 13); }
  private rankIdx(card: number): number { return card % 13; }          // 0..12 = A..K
  private label(card: number): string { return SUIT_CH[this.suitOf(card)] + RANK_CH[this.rankIdx(card)]; }
  private rankName(r: number): string { return RANK_CH[r]; }
  private isRed(card: number): boolean { const s: number = this.suitOf(card); return s === 1 || s === 2; }

  private countRank(hand: number[], r: number): number {
    let n: number = 0;
    for (let i = 0; i < hand.length; i++) { if (this.rankIdx(hand[i]) === r) { n++; } }
    return n;
  }

  private shuffled(cards: number[]): number[] {
    const a: number[] = cards.slice();
    for (let i = a.length - 1; i > 0; i--) {
      const j: number = Math.floor(this.rand() * (i + 1));
      const t: number = a[i]; a[i] = a[j]; a[j] = t;
    }
    return a;
  }

  private ranksInHand(hand: number[]): number[] {
    const out: number[] = [];
    for (let r = 0; r < 13; r++) { if (this.countRank(hand, r) > 0) { out.push(r); } }
    return out;
  }

  // ───────── 成书与转移 ─────────

  /** 手里凑齐 4 张同点数立即成书；返回本次成书数 */
  private normalizeP(): number {
    let formed: number = 0;
    for (let r = 0; r < 13; r++) {
      if (this.countRank(this.handP, r) >= 4) {
        const rest: number[] = [];
        for (let i = 0; i < this.handP.length; i++) { if (this.rankIdx(this.handP[i]) !== r) { rest.push(this.handP[i]); } }
        this.handP = rest;
        this.booksP = this.booksP + 1;
        formed++;
      }
    }
    return formed;
  }

  private normalizeA(): number {
    let formed: number = 0;
    for (let r = 0; r < 13; r++) {
      if (this.countRank(this.handA, r) >= 4) {
        const rest: number[] = [];
        for (let i = 0; i < this.handA.length; i++) { if (this.rankIdx(this.handA[i]) !== r) { rest.push(this.handA[i]); } }
        this.handA = rest;
        this.booksA = this.booksA + 1;
        formed++;
      }
    }
    return formed;
  }

  /** AI 把某个点数的全部牌交给玩家；返回交出张数 */
  private giveFromAI(r: number): number {
    const rest: number[] = [];
    const got: number[] = [];
    for (let i = 0; i < this.handA.length; i++) {
      if (this.rankIdx(this.handA[i]) === r) { got.push(this.handA[i]); } else { rest.push(this.handA[i]); }
    }
    if (got.length === 0) { return 0; }
    this.handA = rest;
    const nh: number[] = this.handP.slice();
    for (let i = 0; i < got.length; i++) { nh.push(got[i]); }
    this.handP = nh;
    return got.length;
  }

  /** 玩家把某个点数的全部牌交给 AI；返回交出张数 */
  private giveFromPlayer(r: number): number {
    const rest: number[] = [];
    const got: number[] = [];
    for (let i = 0; i < this.handP.length; i++) {
      if (this.rankIdx(this.handP[i]) === r) { got.push(this.handP[i]); } else { rest.push(this.handP[i]); }
    }
    if (got.length === 0) { return 0; }
    this.handP = rest;
    const nh: number[] = this.handA.slice();
    for (let i = 0; i < got.length; i++) { nh.push(got[i]); }
    this.handA = nh;
    return got.length;
  }

  /** 从牌堆摸 1 张给 who（0 玩家 / 1 AI）；牌堆空返回 -1 */
  private drawCard(who: number): number {
    if (this.stock.length === 0) { return -1; }
    const c: number = this.stock.pop() as number;
    if (who === 0) {
      const nh: number[] = this.handP.slice();
      nh.push(c);
      this.handP = nh;
    } else {
      const nh: number[] = this.handA.slice();
      nh.push(c);
      this.handA = nh;
    }
    return c;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cancelAi();
    if (LanMatch.isActive()) { this.resetLan(); return; }
    this.rngState = 0;
    const deck: number[] = [];
    for (let i = 0; i < 52; i++) { deck.push(i); }
    const sh: number[] = this.shuffled(deck);
    this.handP = sh.slice(0, 7);
    this.handA = sh.slice(7, 14);
    this.stock = sh.slice(14);
    this.booksP = 0;
    this.booksA = 0;
    this.normalizeP();
    this.normalizeA();
    this.turn = 0;
    this.over = false;
    this.msg = TG('轮到你了：点一张手里的牌，问对手有没有同点数的牌');
    this.tickN++;
  }

  /** 联机发牌：两端同一 seed 生成同一副牌；各端 handP=自己手牌、handA=对手手牌（界面只显示张数） */
  private resetLan(): void {
    this.cancelAi();
    const seed: number = LanMatch.seedValue();
    const meIdx: number = this.myTurnIndex();
    this.over = false;
    this.turn = 0;
    this.booksP = 0;
    this.booksA = 0;
    this.handP = [];
    this.handA = [];
    this.stock = [];
    this.lanAsks = [];
    this.lanStartDrew = false;
    if (seed <= 0) {
      this.rngState = 0;
      this.msg = meIdx === 0 ? TG('轮到你了：点一张手里的牌，问对手有没有同点数的牌') : TG('轮到对手');
      this.tickN++;
      return;
    }
    this.rngState = seed >>> 0;
    LanMatch.setTurn(Side.HOST); // 重发种子视为回到房主先手
    const deck: number[] = [];
    for (let i = 0; i < 52; i++) { deck.push(i); }
    const sh: number[] = this.shuffled(deck);
    const p0: number[] = sh.slice(0, 7);
    const p1: number[] = sh.slice(7, 14);
    if (meIdx === 0) { this.handP = p0; this.handA = p1; } else { this.handP = p1; this.handA = p0; }
    this.stock = sh.slice(14);
    this.normalizeP();
    this.normalizeA();
    this.msg = meIdx === 0 ? TG('轮到你了：点一张手里的牌，问对手有没有同点数的牌') : TG('轮到对手');
    this.tickN++;
  }

  /** 联机：把本回合已做的问牌打包发给对方（ending=true 表示本回合结束后本局终局） */
  private sendLanTurn(ending: boolean): void {
    if (!LanMatch.isActive()) { return; }
    if (!LanMatch.myTurn()) { return; }
    const mv: string = (this.lanStartDrew ? 'd' : '') + 't' + this.lanAsks.join(',') + (ending ? '!' : '');
    this.lanAsks = [];
    this.lanStartDrew = false;
    console.info('GFNET send=' + mv);
    LanMatch.record(mv);
  }

  /** 联机：我方回合开始（手空先摸 1 张；牌堆空且手空 ⇒ 终局并通知对方） */
  private beginMyLanTurn(): void {
    this.turn = this.myTurnIndex();
    this.lanAsks = [];
    if (this.handP.length === 0) {
      if (this.stock.length > 0) {
        const c: number = this.drawCard(0);
        this.lanStartDrew = true; // 让对方镜像这一次开局摸牌（否则两端牌堆错位）
        this.normalizeP();
        this.msg = TG('你摸到') + ' ' + this.label(c) + TG('，现在轮到你了');
      } else {
        this.sendLanTurn(true);
        this.finishByBooks();
        return;
      }
    } else {
      this.msg = TG('轮到你了：点一张手里的牌，问对手有没有同点数的牌');
    }
    this.tickN++;
  }

  /** 联机：我方问牌（本地立即生效并累积到手牌包，换手时才发） */
  private lanAsk(r: number): void {
    const R: string = this.rankName(r);
    const given: number = this.giveFromAI(r);
    this.lanAsks.push('a' + String(r));
    if (given > 0) {
      const formed: number = this.normalizeP();
      this.msg = TG('对手给了你') + ' ' + String(given) + ' ' + TG('张') + ' ' + R
        + (formed > 0 ? TG('，成书') + ' +' + String(formed) : TG('，继续问'));
      Haptics.tap();
      this.tickN++;
      if (this.handP.length === 0) {
        if (this.stock.length > 0) {
          const c: number = this.drawCard(0);
          this.normalizeP();
          this.msg = this.msg + '，' + TG('你摸到') + ' ' + this.label(c);
          this.tickN++;
          return;
        }
        // 手空且牌堆空：本局结束，把本轮（含终局标记）发给对方
        this.sendLanTurn(true);
        this.finishByBooks();
        return;
      }
      return;
    }
    const c: number = this.drawCard(0);
    if (c >= 0) {
      const formed: number = this.normalizeP();
      const matched: boolean = this.rankIdx(c) === r;
      const cont: boolean = matched && this.handP.length > 0;
      this.msg = TG('对手说没有') + '，' + TG('你摸到') + ' ' + this.label(c)
        + (formed > 0 ? TG('，成书') + ' +' + String(formed) : '')
        + (cont ? TG('，可以继续问') : TG('，轮到对手'));
      Haptics.tap();
      this.tickN++;
      if (cont) { return; }
      this.sendLanTurn(false);
      this.turn = 1 - this.myTurnIndex();
      this.tickN++;
      return;
    }
    this.msg = TG('牌堆空了，只能过') + TG('，轮到对手');
    this.tickN++;
    this.sendLanTurn(false);
    this.turn = 1 - this.myTurnIndex();
    this.tickN++;
  }

  /** 联机：对方一条回合消息内的单次问牌（以对方为行动者镜像复演；牌堆/摸牌确定性一致） */
  private remoteAsk(r: number): void {
    const given: number = this.giveFromPlayer(r);
    if (given > 0) {
      this.normalizeA();
      if (this.handA.length === 0 && this.stock.length > 0) {
        this.drawCard(1);
        this.normalizeA();
      }
    } else {
      const c: number = this.drawCard(1);
      if (c >= 0) { this.normalizeA(); }
    }
  }

  /** 联机：收到对方整回合 t<a0,a4,...>[!] */
  private applyRemote(d: string): void {
    console.info('GFNET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    let msg: string = d;
    if (msg.startsWith('d')) {
      // 对方回合开局空手摸的那 1 张：先镜像摸入对方手牌 handA，再回放问牌
      msg = msg.substring(1);
      const c0: number = this.drawCard(1);
      if (c0 >= 0) { this.normalizeA(); }
    }
    if (!msg.startsWith('t')) { return; }
    let body: string = msg.substring(1);
    let ending: boolean = false;
    if (body.length > 0 && body.charAt(body.length - 1) === '!') {
      ending = true;
      body = body.substring(0, body.length - 1);
    }
    if (body.length > 0) {
      const parts: string[] = body.split(',');
      for (let i = 0; i < parts.length; i++) {
        const part: string = parts[i];
        if (!part.startsWith('a')) { return; }
        const r: number = Number.parseInt(part.substring(1), 10);
        if (isNaN(r) || r < 0 || r > 12) { return; }
        this.remoteAsk(r);
      }
    }
    Haptics.tap();
    this.tickN++;
    if (ending) {
      this.finishByBooks();
      return;
    }
    this.beginMyLanTurn();
  }

  private scheduleAi(delay: number): void {
    if (this.testing || this.over || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  /** 轮到玩家：手里无牌时先摸 1 张，牌堆也空则终局 */
  private beginPlayerTurn(): void {
    this.turn = 0;
    if (this.handP.length === 0) {
      if (this.stock.length > 0) {
        const c: number = this.drawCard(0);
        this.normalizeP();
        this.msg = TG('你摸到') + ' ' + this.label(c) + TG('，现在轮到你了');
      } else {
        this.finishByBooks();
        return;
      }
    } else {
      this.msg = TG('轮到你了：点一张手里的牌，问对手有没有同点数的牌');
    }
    this.tickN++;
  }

  private passToAI(): void {
    this.turn = 1;
    this.scheduleAi(480);
  }

  /** 玩家点手里一张牌 ⇒ 问这个点数 */
  private tapCard(card: number): void {
    if (!this.isMyTurn()) { return; }
    if (this.handP.indexOf(card) < 0) { return; }
    if (LanMatch.isActive()) { this.lanAsk(this.rankIdx(card)); return; }
    this.playerAsk(this.rankIdx(card));
  }

  private playerAsk(r: number): void {
    const R: string = this.rankName(r);
    const given: number = this.giveFromAI(r);
    if (given > 0) {
      const formed: number = this.normalizeP();
      this.msg = TG('对手给了你') + ' ' + String(given) + ' ' + TG('张') + ' ' + R
        + (formed > 0 ? TG('，成书') + ' +' + String(formed) : TG('，继续问'));
      Haptics.tap();
      this.tickN++;
      if (this.handP.length === 0) {
        if (this.stock.length > 0) {
          const c: number = this.drawCard(0);
          this.normalizeP();
          this.msg = this.msg + '，' + TG('你摸到') + ' ' + this.label(c);
          this.tickN++;
        } else {
          this.finishByBooks();
          return;
        }
      }
      return; // 拿到牌继续要
    }
    // 对手没有：摸 1 张
    const c: number = this.drawCard(0);
    if (c >= 0) {
      const formed: number = this.normalizeP();
      const matched: boolean = this.rankIdx(c) === r;
      this.msg = TG('对手说没有') + '，' + TG('你摸到') + ' ' + this.label(c)
        + (formed > 0 ? TG('，成书') + ' +' + String(formed) : '')
        + (matched ? TG('，可以继续问') : TG('，轮到对手'));
      Haptics.tap();
      this.tickN++;
      if (matched && this.handP.length > 0) { return; }
      this.passToAI();
      return;
    }
    this.msg = TG('牌堆空了，只能过') + TG('，轮到对手');
    this.tickN++;
    this.passToAI();
  }

  /** AI 选择要问的点数：0 随机 / 1 手里最多 / 2 同最多、并列轮换 */
  private aiPickRank(hand: number[], diff: number): number {
    const cand: number[] = this.ranksInHand(hand);
    if (cand.length === 0) { return -1; }
    if (diff === 0) { return cand[(hand.length + this.tickN) % cand.length]; }
    let best: number = 0;
    const tie: number[] = [];
    for (let i = 0; i < cand.length; i++) {
      const c: number = this.countRank(hand, cand[i]);
      if (c > best) { best = c; tie.length = 0; tie.push(cand[i]); }
      else if (c === best) { tie.push(cand[i]); }
    }
    if (diff === 2) { return tie[this.tickN % tie.length]; }
    return tie[0];
  }

  private aiStep(): void {
    if (this.over || this.turn !== 1) { return; }
    const diff: number = GameDiff.of('go_fish');
    if (this.handA.length === 0) {
      if (this.stock.length > 0) {
        const c: number = this.drawCard(1);
        this.normalizeA();
        console.info('GFAI diff=' + String(diff) + ' empty-draw=' + this.label(c) + ' booksA=' + String(this.booksA));
        this.scheduleAi(520);
        return;
      }
      this.finishByBooks();
      return;
    }
    const r: number = this.aiPickRank(this.handA, diff);
    const R: string = this.rankName(r);
    const n: number = this.countRank(this.handP, r);
    if (n > 0) {
      this.giveFromPlayer(r);
      const formed: number = this.normalizeA();
      console.info('GFAI diff=' + String(diff) + ' ask=' + R + ' got=' + String(n) + ' booksA=' + String(this.booksA) + ' handA=' + String(this.handA.length));
      this.msg = TG('对手问：有没有') + ' ' + R + '？' + TG('你给了对手') + ' ' + String(n) + ' ' + TG('张') + ' ' + R
        + (formed > 0 ? TG('，成书') + ' +' + String(formed) : TG('，对手继续'));
      Haptics.tap();
      this.tickN++;
      this.scheduleAi(650);
      return;
    }
    const c: number = this.drawCard(1);
    let matched: boolean = false;
    if (c >= 0) {
      this.normalizeA();
      matched = this.rankIdx(c) === r;
    }
    console.info('GFAI diff=' + String(diff) + ' ask=' + R + ' gofish=' + (c >= 0 ? this.label(c) : '-')
      + ' matched=' + String(matched) + ' booksA=' + String(this.booksA) + ' handA=' + String(this.handA.length));
    this.msg = TG('对手问：有没有') + ' ' + R + '？' + TG('你没有') + ' ' + R
      + (c >= 0 ? TG('，对手摸了一张') : '，' + TG('牌堆空了，只能过'));
    this.tickN++;
    if (matched && this.handA.length > 0) { this.scheduleAi(650); return; }
    this.beginPlayerTurn();
  }

  private finishByBooks(): void {
    if (this.over) { return; }
    this.over = true;
    this.cancelAi();
    this.turn = -1;
    const solved: boolean = this.booksP > this.booksA;
    this.msg = solved ? TG('你赢了！') : (this.booksP === this.booksA ? TG('和棋')
      : (LanMatch.isActive() ? TG('对手赢了') : TG('电脑赢了！')));
    this.tickN++;
    if (this.testing) { return; }
    console.info('GOFISHEND solved=' + String(solved) + ' p=' + String(this.booksP) + ' a=' + String(this.booksA)
      + ' handP=' + String(this.handP.length) + ' handA=' + String(this.handA.length) + ' stock=' + String(this.stock.length));
    const res: GameResult = {
      gameId: 'go_fish', solved: solved, score: this.booksP * 100 + this.booksA * 10, durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  private hint(): void {
    if (!this.isMyTurn()) { return; }
    const cands: number[] = this.ranksInHand(this.handP);
    if (cands.length === 0) { this.msg = TG('手里没有牌，先等下一轮摸牌'); this.tickN++; return; }
    let best: number = cands[0];
    let bc: number = -1;
    for (let i = 0; i < cands.length; i++) {
      const c: number = this.countRank(this.handP, cands[i]);
      if (c > bc) { bc = c; best = cands[i]; }
    }
    this.msg = TG('建议：问有没有') + ' ' + this.rankName(best) + TG('（你手里有') + ' ' + String(bc) + ' ' + TG('张）');
    this.tickN++;
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    if (LanMatch.isActive()) { return; }
    this.testing = true;
    // t1 牌堆 52 张唯一
    const seen: boolean[] = [];
    for (let i = 0; i < 52; i++) { seen.push(false); }
    const deck: number[] = [];
    for (let i = 0; i < 52; i++) { deck.push(i); }
    const sh: number[] = this.shuffled(deck);
    let dup: boolean = false;
    for (let i = 0; i < 52; i++) { if (seen[sh[i]]) { dup = true; } seen[sh[i]] = true; }
    const t1: boolean = sh.length === 52 && !dup;

    // t2 给牌 + 成书：玩家有 ♠5(4) ♥5(17) ♣9(47)；AI 有 ♦5(30) ♣5(43) ♠A(0) ♠2(1)
    this.handP = [4, 17, 47]; this.handA = [30, 43, 0, 1]; this.booksP = 0; this.booksA = 0; this.turn = 0; this.over = false; this.stock = [];
    this.playerAsk(4);
    const t2: boolean = this.handP.length === 1 && this.handP[0] === 47 && this.handA.length === 2 && this.booksP === 1 && this.turn === 0;

    // t3 对手没有 + 摸到所问点数 ⇒ 继续（turn 仍 0）
    this.handP = [8, 42]; this.handA = [0]; this.booksP = 0; this.booksA = 0; this.turn = 0; this.over = false; this.stock = [21];
    this.playerAsk(8);
    const t3: boolean = this.stock.length === 0 && this.handP.length === 3 && this.turn === 0;

    // t4 对手没有 + 摸到别的点数 ⇒ 换手（turn=1）
    this.handP = [8]; this.handA = [0]; this.booksP = 0; this.booksA = 0; this.turn = 0; this.over = false; this.stock = [14];
    this.playerAsk(8);
    const t4: boolean = this.handP.length === 2 && this.turn === 1;

    // t5 摸到第 4 张同点数 ⇒ 自动成书、手牌空 ⇒ 换手
    this.handP = [8, 21, 34]; this.handA = [0]; this.booksP = 0; this.booksA = 0; this.turn = 0; this.over = false; this.stock = [47];
    this.playerAsk(8);
    const t5: boolean = this.booksP === 1 && this.handP.length === 0 && this.turn === 1;

    // t6 玩家给 AI 牌：玩家有 ♠6(5) ♥6(18) ♣6(44) ♦5(30)；AI 有 ♦6(31) ♣9(47) ♠A(0)
    // （RC406 真机 t6=false：旧夹具把 ♠6(5) 同时放进两家、又把 ♣6(44) 当成别的点数 → 改为互不重复的合法牌）
    this.handP = [5, 18, 30, 44]; this.handA = [31, 47, 0]; this.booksP = 0; this.booksA = 0;
    const given6: number = this.giveFromPlayer(5);
    const t6: boolean = given6 === 3 && this.handP.length === 1 && this.handP[0] === 30 && this.handA.length === 6;

    // t7 AI 选点数：普通/困难选手里最多的点数，简单也在手里
    this.handA = [4, 17, 47, 0];
    const a1: number = this.aiPickRank(this.handA, 1);
    const a2: number = this.aiPickRank(this.handA, 2);
    const a0: number = this.aiPickRank(this.handA, 0);
    const t7: boolean = a1 === 4 && a2 === 4 && a0 >= 0 && this.countRank(this.handA, a0) > 0;

    // t8 终局判定（成书比较：胜 / 和 / 负）
    this.booksP = 2; this.booksA = 1; this.over = false; this.finishByBooks();
    const w1: boolean = this.over && this.msg === TG('你赢了！');
    this.booksP = 1; this.booksA = 1; this.over = false; this.finishByBooks();
    const w2: boolean = this.over && this.msg === TG('和棋');
    this.booksP = 0; this.booksA = 2; this.over = false; this.finishByBooks();
    const w3: boolean = this.over && this.msg === TG('电脑赢了！');
    const t8: boolean = w1 && w2 && w3;

    // t9 牌面 / 点数名
    const t9: boolean = this.label(0) === '♠A' && this.label(9) === '♠10' && this.label(47) === '♣9' && this.rankName(8) === '9';

    // t10 难度路由
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('go_fish') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('go_fish') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t10: boolean = hardOk && easyOk;

    this.testing = false;
    this.over = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9 && t10;
    console.info('GOFISHTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8)
      + ' t9=' + String(t9) + ' t10=' + String(t10));
  }

  // ───────── 界面 ─────────

  private cardBg(card: number): string {
    if (this.isMyTurn()) { return Palette.violet; }
    return Skin.surfaceBg(this.theme.surfaceAlt);
  }

  private cardFg(card: number): string {
    if (this.isMyTurn()) { return '#FFFFFF'; }
    return this.isRed(card) ? '#D64545' : this.theme.ink;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // RC751：语言文化背景推广批次1——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC746：奥森反馈「底部小插画构图太丑」——原常驻小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；不参与玩法/判定/计分）。
      // RC729：豆包CLI原生原创水粉插画《渔夫帽企鹅的纸牌钓鱼》。手牌不多时作无字纯装饰；手牌超过12张让位给牌面，避免拥挤/裁切，不参与玩法或判定。
      if (this.handP.length <= 12) {
        Image(LangCultureBg.art($r('app.media.go_fish_penguins_fishing_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Column({ space: Space.xs }) {
      // RC742：旧包全18语真拍发现 pt「Pesc/a」、id「Meman/cing」被窄列从词中拆行，ar 标题被挤成两行。改为可换行的 Flex：官方标题保持单行原字号，名额文本有整行空间；只有两者确实无法并排时才把整段计数移到下一行。SpaceBetween 保持可并排时标题靠起始边、计数靠末边（RTL自动镜像），不改变原有两端对齐。
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween, alignItems: ItemAlign.Center,
        space: { main: LengthMetrics.vp(Space.sm), cross: LengthMetrics.vp(Space.xs) } }) {
        Text(TG('钓鱼')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).maxLines(1).flexShrink(0)
        Text(TG('你') + ' ' + String(this.handP.length) + ' ' + TG('张') + ' : '
          + (LanMatch.isActive() ? TG('对手') : TG('电脑')) + ' ' + String(this.handA.length) + ' ' + TG('张'))
          .fontSize(FontSize.sm).fontColor(Palette.violet).maxLines(1).flexShrink(0)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(TG('成书') + ' ' + TG('你') + ' ' + String(this.booksP) + ' : ' + String(this.booksA) + ' '
          + (LanMatch.isActive() ? TG('对手') : TG('电脑')))
          .fontSize(FontSize.xs).fontColor(Palette.violet).layoutWeight(1)
        Text(TG('牌堆') + ' ' + String(this.stock.length)).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
      }
      .width('100%')

      // RC742：旧包真拍 fr/pt/ru/id/nl 仅两行就出现省略号，漏掉“valeur/número/же ранга/yang sama/waarde”等回合说明尾词。固定最多两行，只对放不下的长文案自动缩到可完整容纳的字号；短文案保持14fp。
      Text(this.msg).fontColor(this.theme.inkSoft).maxLines(2)
        .maxFontSize(FontSize.sm).minFontSize(FontSize.micro)
        .heightAdaptivePolicy(TextHeightAdaptivePolicy.MAX_LINES_FIRST)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')

      // RC742：旧包两枚固定160vp宽钮共溢出内容区126px，LTR右钮右缘/阿语RTL左钮左缘被屏边切平18px。两张等权分满可用宽度，保留高度、颜色、字号、启用条件与处理器。
      Row({ space: Space.sm }) {
        Button(TG('提示')).fontSize(FontSize.sm)
          .backgroundColor(Palette.violet).fontColor('#FFFFFF').height(38).layoutWeight(1)
          .enabled(this.isMyTurn())
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); if (LanMatch.isActive()) { if (LanMatch.mySide() === Side.HOST) { LanMatch.beginSetup(Date.now() % 900000 + 1000); } LanMatch.requestRestart(); } this.reset(); })
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        ForEach(this.handP, (card: number) => {
          Button(this.label(card)).fontSize(this.label(card).length > 2 ? FontSize.xs : FontSize.sm).fontWeight(FontWeight.Bold)
            .padding({ left: 0, right: 0, top: 0, bottom: 0 })
            .backgroundColor(this.cardBg(card)).fontColor(this.cardFg(card))
            .height(70).width(66)
            .margin({ left: 3, right: 3, top: 4 })
            .onClick(() => { this.tapCard(card); })
        }, (card: number) => 'c' + String(card))
      }
      .width('100%')

      Text(TG('四张同点数自动成书，成书多者获胜'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(2)

    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
    }
    .width('100%').height('100%')
  }
}
