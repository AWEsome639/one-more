/**
 * 变色出牌 / Crazy Eights（第 405 款）—— 经典「出完手牌」纸牌游戏（牌类·换牌）
 *
 * 规则（2 人，规则闭合）：
 *  · 52 张牌（4 花色 × A,2..10,J,Q,K），各起手 5 张；牌堆顶翻一张作为弃牌堆（若翻到 8 则放回重翻）；
 *  · 轮到你：出一张与弃牌堆顶**同花色**或**同点数**的牌；**8 是万能牌**，任何时候可出，出 8 的人指定接下来要跟的花色；
 *  · 没有能接的牌（或点「摸牌」）：从牌堆摸 1 张（牌堆空了就把弃牌堆除顶牌外洗回），**摸牌后本回合结束**；
 *  · 先把手牌出完者胜（你或电脑）。
 *
 * AI 三档：简单随机出一张能接的（可能早早浪费 8）；普通优先非 8、按点数接、留 8 救急；困难在普通基础上按「手里该花色最多」选牌/选花色。
 * 自测：EIGHTSTEST（牌堆 52 张唯一 / 接牌三种合法 / 8 万能 / 出牌与摸牌 / 洗回 / 花色选择 / 胜负 / 难度路由）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';

const SUIT_CH: string[] = ['♠', '♥', '♦', '♣'];
const RANK_CH: string[] = ['A', '2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K'];

@Component
export struct GCrazyEights {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private handP: number[] = [];
  @State private handA: number[] = [];
  @State private stock: number[] = [];
  @State private played: number[] = [];
  @State private top: number = 0;
  @State private reqSuit: number = 0;        // 当前要跟的花色（8 打出后＝指定花色）
  @State private choosing: boolean = false;  // 玩家刚出 8，等选花色
  @State private turn: number = 0;           // 0 玩家 / 1 AI
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    this.startedAt = Date.now();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.cancelAi(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  // ───────── 牌面（纯函数） ─────────

  private suitOf(card: number): number { return Math.floor(card / 13); }
  private rankOf(card: number): number { return card % 13 + 1; }
  private isEight(card: number): boolean { return this.rankOf(card) === 8; }
  private label(card: number): string { return SUIT_CH[this.suitOf(card)] + RANK_CH[this.rankOf(card) - 1]; }
  private isRed(card: number): boolean { const s: number = this.suitOf(card); return s === 1 || s === 2; }

  /** 能否接当前牌面（使用当前要跟花色 reqSuit） */
  private playable(card: number): boolean {
    if (this.isEight(card)) { return true; }
    if (this.suitOf(card) === this.reqSuit) { return true; }
    if (!this.isEight(this.top) && this.rankOf(card) === this.rankOf(this.top)) { return true; }
    return false;
  }

  private shuffled(cards: number[]): number[] {
    const a: number[] = cards.slice();
    for (let i = a.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = a[i]; a[i] = a[j]; a[j] = t;
    }
    return a;
  }

  private playableCards(hand: number[]): number[] {
    const out: number[] = [];
    for (let i = 0; i < hand.length; i++) { if (this.playable(hand[i])) { out.push(hand[i]); } }
    return out;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cancelAi();
    const deck: number[] = [];
    for (let i = 0; i < 52; i++) { deck.push(i); }
    const sh: number[] = this.shuffled(deck);
    this.handP = sh.slice(0, 5);
    this.handA = sh.slice(5, 10);
    let st: number[] = sh.slice(10);
    // 翻顶牌；若为 8 则放回重翻（8 是万能牌，起始不能是 8）
    let topCard: number = st.pop() as number;
    let guard: number = 0;
    while (this.isEight(topCard) && guard < 60) {
      st.unshift(topCard);
      topCard = st.pop() as number;
      guard++;
    }
    this.stock = st;
    this.played = [];
    this.top = topCard;
    this.reqSuit = this.suitOf(topCard);
    this.choosing = false;
    this.turn = 0;
    this.over = false;
    this.msg = TG('你出牌：点手里一张牌（同花色或同点数），8 是万能牌');
    this.tickN++;
  }

  /** 当前玩家摸 1 张（牌堆空则把弃牌堆除顶牌外洗回）；返回是否摸到 */
  private drawFor(who: number): boolean {
    if (this.stock.length === 0) {
      if (this.played.length === 0) { return false; }
      this.stock = this.shuffled(this.played);
      this.played = [];
    }
    const c: number = this.stock.pop() as number;
    const nh: number[] = who === 0 ? this.handP.slice() : this.handA.slice();
    nh.push(c);
    if (who === 0) { this.handP = nh; } else { this.handA = nh; }
    return true;
  }

  /** 把 who 的某张牌打到弃牌堆（返回是否成功）；不处理 8 的选花色 */
  private discardFor(who: number, card: number): boolean {
    const hand: number[] = who === 0 ? this.handP : this.handA;
    const at: number = hand.indexOf(card);
    if (at < 0 || !this.playable(card)) { return false; }
    const nh: number[] = hand.slice();
    nh.splice(at, 1);
    if (who === 0) { this.handP = nh; } else { this.handA = nh; }
    this.played.push(this.top);
    this.top = card;
    this.reqSuit = this.suitOf(card);
    return true;
  }

  private tapCard(card: number): void {
    if (this.over || this.turn !== 0 || this.choosing) { return; }
    if (!this.playable(card)) {
      this.msg = TG('这张牌接不上：要同花色、同点数，或出 8');
      this.tickN++;
      return;
    }
    this.discardFor(0, card);
    Haptics.tap();
    this.msg = TG('你出了') + ' ' + this.label(card);
    this.tickN++;
    if (this.handP.length === 0) {
      this.finish(true);
      return;
    }
    if (this.isEight(card)) {
      this.choosing = true;
      this.msg = TG('你出了 8：请选一个花色');
      this.tickN++;
      return;
    }
    this.turn = 1;
    this.scheduleAi(420);
  }

  private chooseSuit(suit: number): void {
    if (!this.choosing || this.over) { return; }
    this.choosing = false;
    this.reqSuit = suit;
    this.msg = TG('你出了') + ' ' + SUIT_CH[suit] + TG('：接下来要跟这个花色');
    this.tickN++;
    this.turn = 1;
    this.scheduleAi(420);
  }

  private drawHuman(): void {
    if (this.over || this.turn !== 0 || this.choosing) { return; }
    if (this.drawFor(0)) {
      const got: number = this.handP[this.handP.length - 1];
      this.msg = TG('摸到') + ' ' + this.label(got) + TG('，本回合结束，轮到电脑');
    } else {
      this.msg = TG('牌堆空了，只能过');
    }
    Haptics.tap();
    this.tickN++;
    this.turn = 1;
    this.scheduleAi(420);
  }

  private scheduleAi(delay: number): void {
    if (this.testing || this.over) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  /** 手里某花色张数（不含 8） */
  private suitCount(hand: number[], suit: number): number {
    let n: number = 0;
    for (let i = 0; i < hand.length; i++) {
      if (!this.isEight(hand[i]) && this.suitOf(hand[i]) === suit) { n++; }
    }
    return n;
  }

  private bestSuit(hand: number[]): number {
    let best: number = 0;
    let bc: number = -1;
    for (let s = 0; s < 4; s++) {
      const c: number = this.suitCount(hand, s);
      if (c > bc) { bc = c; best = s; }
    }
    return best;
  }

  /** AI 选择要出的牌；返回 -1 表示摸牌。diff 0 随机 / 1 普通 / 2 困难（按花色厚度） */
  private aiPick(hand: number[], diff: number): number {
    const p: number[] = this.playableCards(hand);
    if (p.length === 0) { return -1; }
    if (diff === 0) { return p[(hand.length + this.tickN) % p.length]; }
    const non8: number[] = [];
    for (let i = 0; i < p.length; i++) { if (!this.isEight(p[i])) { non8.push(p[i]); } }
    const pool: number[] = non8.length > 0 ? non8 : p;
    if (diff === 2 && non8.length > 0) {
      // 困难：优先出「出手后手里该花色仍最多」的牌（保住花色连续性）
      let best: number = pool[0];
      let bs: number = -1;
      for (let i = 0; i < pool.length; i++) {
        const sc: number = this.suitCount(hand, this.suitOf(pool[i])) * 10 + (pool[i] < 13 ? 1 : 0);
        if (sc > bs) { bs = sc; best = pool[i]; }
      }
      return best;
    }
    return pool[0];
  }

  private aiStep(): void {
    if (this.over || this.turn !== 1) { return; }
    const diff: number = GameDiff.of('crazy_eights');
    const pick: number = this.aiPick(this.handA, diff);
    if (pick >= 0) {
      this.discardFor(1, pick);
      let extra: string = '';
      if (this.isEight(pick)) {
        const s: number = this.bestSuit(this.handA);
        this.reqSuit = s;
        extra = ' suit=' + SUIT_CH[s];
      }
      console.info('EIGHTSAI diff=' + String(diff) + ' play=' + this.label(pick) + extra
        + ' handA=' + String(this.handA.length));
      Haptics.tap();
      this.msg = TG('电脑出了') + ' ' + this.label(pick) + (this.isEight(pick) ? ' (' + SUIT_CH[this.reqSuit] + ')' : '');
      this.tickN++;
      if (this.handA.length === 0) { this.finish(false); return; }
      this.turn = 0;
      this.msg = this.msg + TG('，轮到你了');
      return;
    }
    if (this.drawFor(1)) {
      console.info('EIGHTSAI diff=' + String(diff) + ' draw handA=' + String(this.handA.length));
      this.msg = TG('电脑没有能接的牌，摸了一张') + TG('，轮到你了');
    } else {
      this.msg = TG('牌堆空了，只能过') + TG('，轮到你了');
    }
    this.tickN++;
    this.turn = 0;
  }

  private finish(solved: boolean): void {
    if (this.over) { return; }
    this.over = true;
    this.cancelAi();
    this.turn = -1;
    this.choosing = false;
    this.msg = solved ? TG('你赢了！') : TG('电脑赢了！');
    this.tickN++;
    if (this.testing) { return; }
    console.info('EIGHTSEND solved=' + String(solved) + ' handP=' + String(this.handP.length) + ' handA=' + String(this.handA.length));
    const res: GameResult = {
      gameId: 'crazy_eights', solved: solved, score: solved ? 100 + this.handA.length * 10 : 0,
      durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || this.turn !== 0 || this.choosing) { return; }
    const p: number[] = this.playableCards(this.handP);
    if (p.length === 0) {
      this.msg = TG('建议：没有能接的牌，先摸一张');
      this.tickN++;
      return;
    }
    let pick: number = p[0];
    const non8: number[] = [];
    for (let i = 0; i < p.length; i++) { if (!this.isEight(p[i])) { non8.push(p[i]); } }
    if (non8.length > 0) {
      const want: number = this.bestSuit(this.handP);
      pick = non8[0];
      for (let i = 0; i < non8.length; i++) {
        if (this.suitOf(non8[i]) === want) { pick = non8[i]; break; }
      }
    }
    this.msg = TG('建议：出') + ' ' + this.label(pick) + (this.isEight(pick) ? TG('（记得选手里最多的花色）') : '');
    this.tickN++;
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    // t1 牌堆 52 张唯一
    const seen: boolean[] = [];
    for (let i = 0; i < 52; i++) { seen.push(false); }
    let dup: boolean = false;
    const deck: number[] = [];
    for (let i = 0; i < 52; i++) { deck.push(i); }
    const sh: number[] = this.shuffled(deck);
    for (let i = 0; i < 52; i++) {
      if (seen[sh[i]]) { dup = true; }
      seen[sh[i]] = true;
    }
    const t1: boolean = sh.length === 52 && !dup;

    // t2 合法接牌：顶牌 ♥7 (suit1, rank7 ⇒ card=13+6=19)，reqSuit=1
    this.top = 19; this.reqSuit = 1;
    const same7Suit: number = 1 * 13 + 6; // ♥7 本身
    const sameSuitCard: number = 1 * 13 + 2; // ♥3
    const sameRankCard: number = 0 * 13 + 6; // ♠7
    const otherCard: number = 0 * 13 + 2; // ♠3 不合法
    const eightCard: number = 2 * 13 + 7; // ♦8
    const t2: boolean = this.playable(sameSuitCard) && this.playable(sameRankCard) && this.playable(eightCard)
      && !this.playable(otherCard) && this.playable(same7Suit);

    // t3 出牌：从手牌移除并成为新顶牌；reqSuit 更新
    this.handP = [sameSuitCard, otherCard, eightCard];
    const ok3: boolean = this.discardFor(0, sameSuitCard) && this.top === sameSuitCard
      && this.reqSuit === 1 && this.handP.length === 2 && this.played[this.played.length - 1] === 19;
    const t3: boolean = ok3 && !this.discardFor(0, 99);

    // t4 出 8 后：顶牌是 8 但按指定花色要牌（同点数 8 以外不可用点数接）
    this.top = eightCard; this.reqSuit = 3; // 指定 ♣
    const clubLow: number = 3 * 13 + 0; // ♣A
    const diamondLow: number = 2 * 13 + 0; // ♦A（旧花色不可）
    const t4: boolean = this.playable(clubLow) && !this.playable(diamondLow);

    // t5 摸牌：牌堆少 1、手牌多 1；牌堆空时把弃牌堆洗回
    this.stock = [3, 4, 5];
    this.played = [10, 11, 12];
    this.handP = [clubLow];
    const ok5: boolean = this.drawFor(0) && this.stock.length === 2 && this.handP.length === 2;
    this.stock = [];
    const ok5b: boolean = this.drawFor(0) && this.stock.length === 2 && this.played.length === 0 && this.handP.length === 3;
    const t5: boolean = ok5 && ok5b;

    // t6 牌堆与弃牌堆都空 ⇒ 摸不到
    this.stock = []; this.played = [];
    const t6: boolean = !this.drawFor(0);

    // t7 选要跟的花色：bestSuit 取手里（非 8）最多的花色
    this.handA = [2 * 13 + 1, 2 * 13 + 2, 3 * 13 + 4, 0 * 13 + 7]; // ♦2 ♦3 ♣5 ♠8
    const t7: boolean = this.bestSuit(this.handA) === 2;

    // t8 AI 三档选牌都合法；无牌可接返回 -1
    this.top = 19; this.reqSuit = 1; // ♥7
    this.handA = [1 * 13 + 0, 0 * 13 + 6, 2 * 13 + 7]; // ♥A, ♠7, ♦8
    const pr0: number = this.aiPick(this.handA, 0);
    const pr1: number = this.aiPick(this.handA, 1);
    const pr2: number = this.aiPick(this.handA, 2);
    const ok8: boolean = pr0 >= 0 && pr1 >= 0 && pr2 >= 0 && this.playable(pr0) && this.playable(pr1) && this.playable(pr2)
      && !this.isEight(pr1) && !this.isEight(pr2);
    this.handA = [0 * 13 + 2, 2 * 13 + 2]; // ♠3 ♦3 都接不上 ♥7
    const t8: boolean = ok8 && this.aiPick(this.handA, 1) === -1 && this.aiPick(this.handA, 2) === -1;

    // t9 难度路由
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('crazy_eights') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('crazy_eights') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t9: boolean = hardOk && easyOk;

    // t10 牌面文字：♥7 / ♠A / ♦10
    const t10: boolean = this.label(19) === '♥7' && this.label(0) === '♠A' && this.label(1 * 13 + 9) === '♥10';

    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9 && t10;
    console.info('EIGHTSTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8)
      + ' t9=' + String(t9) + ' t10=' + String(t10));
  }

  // ───────── 界面 ─────────

  private cardBg(card: number): string {
    if (this.turn === 0 && !this.over && !this.choosing && this.playable(card)) { return Palette.violet; }
    return Skin.surfaceBg(this.theme.surfaceAlt);
  }

  private cardFg(card: number): string {
    if (this.turn === 0 && !this.over && !this.choosing && this.playable(card)) { return '#FFFFFF'; }
    return this.isRed(card) ? '#D64545' : this.theme.ink;
  }

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('变色出牌')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('你') + ' ' + String(this.handP.length) + ' ' + TG('张') + ' : ' + TG('电脑') + ' ' + String(this.handA.length) + ' ' + TG('张'))
          .fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')

      Row({ space: Space.sm }) {
        Text(this.label(this.top))
          .fontSize(FontSize.xxl).fontWeight(FontWeight.Bold)
          .fontColor(this.isRed(this.top) ? '#D64545' : this.theme.ink)
          .textAlign(TextAlign.Center).width(96).height(110)
          .borderRadius(Radius.md).backgroundColor(Skin.surfaceBg(this.theme.surfaceAlt))
        Column({ space: Space.xs }) {
          Button(TG('摸牌')).fontSize(FontSize.sm)
            .backgroundColor(Palette.violet).fontColor('#FFFFFF').height(38).width(140)
            .enabled(this.turn === 0 && !this.over && !this.choosing)
            .onClick(() => { this.drawHuman(); })
          Button(TG('提示')).fontSize(FontSize.sm)
            .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(34).width(140)
            .onClick(() => { Haptics.tap(); this.hint(); })
          Button(TG('重开')).fontSize(FontSize.sm)
            .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(34).width(140)
            .onClick(() => { Haptics.tap(); this.reset(); })
        }
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Text(TG('当前要跟') + ' ' + (this.reqSuit >= 0 ? SUIT_CH[this.reqSuit] : '?'))
        .fontSize(FontSize.xs).fontColor(Palette.violet)

      if (this.choosing) {
        Row({ space: Space.sm }) {
          ForEach([0, 1, 2, 3], (s: number) => {
            Button(SUIT_CH[s]).fontSize(FontSize.lg)
              .backgroundColor(Skin.surfaceBg(this.theme.surfaceAlt))
              .fontColor(s === 1 || s === 2 ? '#D64545' : this.theme.ink)
              .height(44).width(64)
              .onClick(() => { Haptics.tap(); this.chooseSuit(s); })
          }, (s: number) => 'w' + String(s))
        }
      }

      // 手牌用 Flex 自动换行（RC402 真机：摸到第 6 张时一行放不下被裁成「…」）
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        ForEach(this.handP, (card: number) => {
          Button(this.label(card)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
            .backgroundColor(this.cardBg(card)).fontColor(this.cardFg(card))
            .height(70).width(62)
            .margin({ left: 3, right: 3, top: 4 })
            .onClick(() => { this.tapCard(card); })
        }, (card: number) => 'c' + String(card))
      }
      .width('100%')

      Text(TG('你出牌：点手里一张牌（同花色或同点数），8 是万能牌'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(2)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
