/**
 * Jacks or Better / 视频扑克（2026-12-09，第 391 款）
 *
 * 规则（9/6 Jacks or Better）：
 *  · 52 张牌洗匀，发 5 张；点牌选择「保留」，其余换掉（只换一次）；
 *  · 按最终牌型赔付（下注 10，赔率按倍率）：皇家同花顺 250、同花顺 50、四条 25、
 *    葫芦 9、同花 6、顺子 4、三条 3、两对 2、一对 J 以上 1、其余 0；
 *  · 每局先扣下注，中奖再加回；筹码 100 起，可随时收手。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';

const SUITS: string[] = ['♠', '♥', '♦', '♣'];
const RANKS: string[] = ['A', '2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K'];

@Component
export struct GVideoPoker {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private hand: number[] = [];
  @State private holds: boolean[] = [false, false, false, false, false];
  @State private deck: number[] = [];
  @State private phase: number = 1;          // 1=选牌 2=结果
  @State private chips: number = 100;
  @State private bet: number = 10;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private lastWin: number = 0;

  private cw: number = 60;
  private ch: number = 86;
  private gap: number = 8;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    console.info('LANGBG game=video_poker lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 24, 420);
    this.cw = Math.max(44, Math.floor((cap - 4 * this.gap) / 5));
    this.ch = Math.floor(this.cw * 1.45);
    this.newSession();
    this.runSelfTest();
    this.runWhyTest();
    this.startedAt = Date.now();
  }

  onRestart(): void { this.testing = false; this.newSession(); this.startedAt = Date.now(); }

  private newSession(): void {
    this.chips = 100;
    this.over = false;
    this.phase = 1;
    this.lastWin = 0;
    this.deal();
  }

  private deal(): void {
    const d: number[] = [];
    for (let i = 0; i < 52; i++) { d.push(i); }
    for (let i = 51; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = d[i]; d[i] = d[j]; d[j] = t;
    }
    const h: number[] = [];
    for (let i = 0; i < 5; i++) { h.push(d.pop() as number); }
    this.deck = d;
    this.hand = h;
    this.holds = [false, false, false, false, false];
    this.phase = 1;
    this.chips = this.chips - this.bet;
    this.lastWin = 0;
    this.msg = TG('点牌保留，再按换牌');
    this.draw();
  }

  private rank(c: number): number { return c % 13 + 1; }
  private suit(c: number): number { return Math.floor(c / 13); }

  private toggleHold(i: number): void {
    if (this.phase !== 1 || this.over) { return; }
    const h: boolean[] = this.holds.slice();
    h[i] = !h[i];
    this.holds = h;
    this.draw();
    Haptics.tap();
  }

  /** 牌型倍率 */
  private payout(hand: number[]): number {
    const ranks: number[] = [];
    const suits: number[] = [];
    for (let i = 0; i < hand.length; i++) { ranks.push(this.rank(hand[i])); suits.push(this.suit(hand[i])); }
    ranks.sort((a: number, b: number) => a - b);
    const flush: boolean = suits[0] === suits[1] && suits[1] === suits[2] && suits[2] === suits[3] && suits[3] === suits[4];
    // 顺子（A 可高可低）
    let straight: boolean = true;
    for (let i = 1; i < 5; i++) { if (ranks[i] !== ranks[i - 1] + 1) { straight = false; } }
    const wheel: boolean = ranks[0] === 1 && ranks[1] === 2 && ranks[2] === 3 && ranks[3] === 4 && ranks[4] === 5;
    if (wheel) { straight = true; }
    // 计数
    const counts: number[] = [];
    for (let r = 1; r <= 13; r++) {
      let n: number = 0;
      for (let i = 0; i < 5; i++) { if (ranks[i] === r) { n++; } }
      counts.push(n);
    }
    let four: boolean = false;
    let three: boolean = false;
    let pairs: number = 0;
    let jacksPair: boolean = false;
    for (let r = 1; r <= 13; r++) {
      if (counts[r - 1] === 4) { four = true; }
      if (counts[r - 1] === 3) { three = true; }
      if (counts[r - 1] === 2) { pairs++; if (r >= 11 || r === 1) { jacksPair = true; } }
    }
    // 皇家同花顺：10-J-Q-K-A 同花（A 高顺，不满足普通连续判定）
    const royal: boolean = flush && ranks[0] === 1 && ranks[1] === 10 && ranks[2] === 11 &&
      ranks[3] === 12 && ranks[4] === 13;
    if (royal) { return 250; }
    if (flush && straight) { return 50; }
    if (four) { return 25; }
    if (three && pairs === 1) { return 9; }
    if (flush) { return 6; }
    if (straight) { return 4; }
    if (three) { return 3; }
    if (pairs === 2) { return 2; }
    if (pairs === 1 && jacksPair) { return 1; }
    return 0;
  }

  private drawPhase(): void {
    if (this.phase !== 1 || this.over) { return; }
    const d: number[] = this.deck.slice();
    const h: number[] = this.hand.slice();
    for (let i = 0; i < 5; i++) {
      if (!this.holds[i]) { h[i] = d.pop() as number; }
    }
    this.deck = d;
    this.hand = h;
    this.phase = 2;
    const mult: number = this.payout(h);
    const win: number = mult * this.bet;
    this.lastWin = win;
    this.chips = this.chips + win;
    this.msg = mult === 0 ? TG('没中，下局再来') : (TG('中奖') + ' ' + String(win));
    this.draw();
    Haptics.tap();
    if (this.chips < this.bet) { this.finish(); }
  }

  private next(): void {
    if (this.over) { return; }
    if (this.chips < this.bet) { this.chips = 100; }
    this.deal();
  }

  /** 保留理由（纯函数，可复算） */
  private whyVp(kind: number): string {
    if (kind === 1) { return TG('对子优先，等成两对或三条'); }
    if (kind === 2) { return TG('四张同花，差一张'); }
    return TG('没有成牌，留高牌博一对');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyVp(1) === TG('对子优先，等成两对或三条');
    const b: boolean = this.whyVp(2) === TG('四张同花，差一张');
    const c: boolean = this.whyVp(3) === TG('没有成牌，留高牌博一对');
    console.log('VPWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL') + ' pair=' + String(a) + ' flush=' + String(b) + ' high=' + String(c));
  }

  private hint(): void {
    if (this.phase !== 1 || this.over) { return; }
    const r: number[] = [];
    for (let i = 0; i < 5; i++) { r.push(this.rank(this.hand[i])); }
    const s: number[] = [];
    for (let i = 0; i < 5; i++) { s.push(this.suit(this.hand[i])); }
    const h: boolean[] = [false, false, false, false, false];
    // 1) 对 J+ / 任意对子 / 三条
    let bestRank: number = -1;
    let bestCount: number = 0;
    for (let rr = 1; rr <= 13; rr++) {
      let n: number = 0;
      for (let i = 0; i < 5; i++) { if (r[i] === rr) { n++; } }
      if (n > bestCount) { bestCount = n; bestRank = rr; }
    }
    if (bestCount >= 2) {
      for (let i = 0; i < 5; i++) { if (r[i] === bestRank) { h[i] = true; } }
    } else {
      // 2) 四张同花
      for (let sf = 0; sf < 4; sf++) {
        const idx: number[] = [];
        for (let i = 0; i < 5; i++) { if (s[i] === sf) { idx.push(i); } }
        if (idx.length === 4) { for (let k = 0; k < idx.length; k++) { h[idx[k]] = true; } }
      }
      const anyHold: boolean = h.indexOf(true) >= 0;
      if (!anyHold) {
        // 3) 高牌 J/Q/K/A
        for (let i = 0; i < 5; i++) { if (r[i] === 1 || r[i] >= 11) { h[i] = true; } }
      }
    }
    this.holds = h;
    const kind: number = bestCount >= 2 ? 1 : (h.indexOf(true) >= 0 ? 2 : 3);
    this.msg = TG('建议：保留高亮的牌') + ' · ' + this.whyVp(kind);
    this.draw();
  }

  private finish(): void {
    this.over = true;
    this.msg = TG('本局收手，筹码') + ' ' + String(Math.max(0, this.chips));
    this.draw();
    const res: GameResult = {
      gameId: 'video_poker', solved: this.chips > 100,
      score: Math.max(0, this.chips),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const W: number = this.boardW();
    const H: number = this.boardH();
    ctx.clearRect(0, 0, W, H);
    ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
    ctx.fillRect(0, 0, W, H);
    const totalW: number = 5 * this.cw + 4 * this.gap;
    const x0: number = (W - totalW) / 2;
    for (let i = 0; i < 5; i++) {
      const x: number = x0 + i * (this.cw + this.gap);
      const y: number = this.holds[i] ? 6 : 18;
      ctx.fillStyle = '#FFFFFF';
      ctx.fillRect(x, y, this.cw, this.ch);
      ctx.strokeStyle = this.holds[i] ? Palette.emerald : Skin.def().ink;
      ctx.lineWidth = this.holds[i] ? 3 : 1;
      ctx.strokeRect(x, y, this.cw, this.ch);
      if (i < this.hand.length) {
        const red: boolean = this.suit(this.hand[i]) === 1 || this.suit(this.hand[i]) === 2;
        ctx.fillStyle = red ? '#C0392B' : Skin.def().ink;
        ctx.font = 'bold ' + Math.floor(this.cw * 0.3) + 'px sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(RANKS[this.rank(this.hand[i]) - 1], x + this.cw / 2, y + this.ch * 0.34);
        ctx.fillText(SUITS[this.suit(this.hand[i])], x + this.cw / 2, y + this.ch * 0.7);
      }
      if (this.holds[i]) {
        ctx.fillStyle = Palette.emerald;
        ctx.font = 'bold ' + Math.floor(this.cw * 0.22) + 'px sans-serif';
        ctx.fillText(TG('保留'), x + this.cw / 2, y + this.ch - 10);
      }
    }
  }

  private boardW(): number { return 5 * this.cw + 4 * this.gap; }
  private boardH(): number { return this.ch + 34; }

  private runSelfTest(): void {
    this.testing = true;
    // A♠ K♠ Q♠ J♠ 10♠ ⇒ 皇家
    const royal: number[] = [0, 12, 11, 10, 9];
    const a: boolean = this.payout(royal) === 250;
    // 同花顺：9♠ 8♠ 7♠ 6♠ 5♠
    const sf: number[] = [8, 7, 6, 5, 4];
    const b: boolean = this.payout(sf) === 50;
    // 四条：K K K K 2
    const four: number[] = [12, 12, 12, 12, 1];
    const c: boolean = this.payout(four) === 25;
    // 两对 J♠ J♥ 3♦ 3♣ 9♠ ⇒ 2（花色不同，避免误判同花）
    const twoPair: number[] = [10, 23, 28, 41, 8];
    const d: boolean = this.payout(twoPair) === 2;
    // 一对 10 不赔：10♠ 10♥ 2♦ 4♣ 6♠
    const lowPair: number[] = [9, 22, 27, 42, 5];
    const e: boolean = this.payout(lowPair) === 0;
    this.testing = false;
    console.info('VPTEST self=' + ((a && b && c && d && e) ? 'PASS' : 'FAIL') + ' ' + String(a) + String(b) + String(c) + String(d) + String(e));
    this.newSession();
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // RC751：语言文化背景推广批次1——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC746：奥森反馈「底部小插画构图太丑」——原常驻小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；不参与玩法/判定/计分）。
      // RC730：豆包CLI原生原创水粉插画《孔雀宝宝的金星纸牌扇》。常驻操作区下方作无字纯装饰；不参与发牌、保留、中奖或筹码。
        Image(LangCultureBg.art($r('app.media.video_poker_peacock_chicks_cards_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(TG('筹码') + ' ' + String(this.chips))
          .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        Text(this.msg)
          .fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
          .maxLines(2).layoutWeight(1).textAlign(TextAlign.End)
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Canvas(this.ctx)
        .width(this.boardW())
        .height(this.boardH())
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Down || this.phase !== 1 || this.over) { return; }
          const x: number = e.touches[0].x;
          const y: number = e.touches[0].y;
          const totalW: number = 5 * this.cw + 4 * this.gap;
          const x0: number = (this.boardW() - totalW) / 2;
          if (y < 4 || y > this.boardH()) { return; }
          const idx: number = Math.floor((x - x0) / (this.cw + this.gap));
          if (idx < 0 || idx >= 5) { return; }
          this.toggleHold(idx);
        })

      // RC735：全18语实拍发现四枚宽按钮用默认内边距时，俄语顶排下一局/底排收手、印尼语顶排下一局被省略号截短。保留两行两枚等宽布局、字号、高度、颜色、启用条件与处理器，仅给四枚按钮加左右2vp内边距释放默认留白，让长译文完整。
      Row({ space: Space.sm }) {
        Button(TG('换牌'))
          .fontSize(FontSize.sm).padding({ left: 2, right: 2 }).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .enabled(this.phase === 1 && !this.over)
          .onClick(() => { Haptics.tap(); this.drawPhase(); })
        Button(TG('下一局'))
          .fontSize(FontSize.sm).padding({ left: 2, right: 2 }).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .enabled(this.phase === 2 && !this.over)
          .onClick(() => { Haptics.tap(); this.next(); })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button(TG('提示'))
          .fontSize(FontSize.xs).padding({ left: 2, right: 2 }).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('收手'))
          .fontSize(FontSize.xs).padding({ left: 2, right: 2 }).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.finish(); })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Text(TG('点牌保留，换一次；一对 J 以上才中奖'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })

    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
    }
    .width('100%').height('100%')
  }
}
