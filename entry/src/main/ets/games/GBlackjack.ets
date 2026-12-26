/**
 * 21 点 / Blackjack —— 牌类（2026-12-09，第 390 款）
 *
 * 规则（经典 21 点，简化：无分牌/无保险/无双倍）：
 *  · 52 张牌洗匀；玩家与庄家各发 2 张，庄家第二张暗牌；
 *  · 玩家可「要牌」直到停牌或爆牌（>21 立刻输）；
 *  · 停牌后庄家亮牌并补到 17 点（软 17 停）；
 *  · 比点数：爆牌输；点数高者胜；相同为平局；起手 21 点（Blackjack）按 1.5 倍赔；
 *  · 筹码 100 起，每局 10；输光可重新充值，主动「收手」结算。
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
export struct GBlackjack {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private deck: number[] = [];
  @State private player: number[] = [];
  @State private dealer: number[] = [];
  @State private hidden: boolean = true;
  @State private phase: number = 1;          // 1=玩家 2=庄家 3=结束
  @State private chips: number = 100;
  @State private bet: number = 10;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hintOn: boolean = false;

  private cw: number = 54;
  private ch: number = 78;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    console.info('LANGBG game=blackjack lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    // 画布宽 = 0.8cw + 6*(cw+8) = 6.8cw + 48，必须 ≤ 屏宽 − 24
    const cap: number = Math.min(Bp.width - 24, 400);
    this.cw = Math.max(30, Math.floor((cap - 48) / 6.8));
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
    this.hintOn = false;
    this.dealRound();
  }

  private dealRound(): void {
    const d: number[] = [];
    for (let i = 0; i < 52; i++) { d.push(i); }
    // 洗牌
    for (let i = 51; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = d[i]; d[i] = d[j]; d[j] = t;
    }
    this.deck = d;
    this.player = [d.pop() as number, d.pop() as number];
    this.dealer = [d.pop() as number, d.pop() as number];
    this.hidden = true;
    this.phase = 1;
    this.msg = TG('要牌，还是停牌？');
    this.draw();
    if (this.value(this.player) === 21) { this.stand(); }
  }

  private rank(c: number): number { return c % 13 + 1; }
  private suit(c: number): number { return Math.floor(c / 13); }

  private value(hand: number[]): number {
    let sum: number = 0;
    let aces: number = 0;
    for (let i = 0; i < hand.length; i++) {
      const r: number = this.rank(hand[i]);
      if (r === 1) { aces++; sum += 11; } else if (r >= 11) { sum += 10; } else { sum += r; }
    }
    while (sum > 21 && aces > 0) { sum -= 10; aces--; }
    return sum;
  }

  private isBlackjack(hand: number[]): boolean { return hand.length === 2 && this.value(hand) === 21; }

  private hit(): void {
    if (this.over || this.phase !== 1) { return; }
    const d: number[] = this.deck.slice();
    const c: number = d.pop() as number;
    const p: number[] = this.player.slice();
    p.push(c);
    this.deck = d; this.player = p;
    this.hintOn = false;
    Haptics.tap();
    this.draw();
    if (this.value(p) > 21) {
      this.settle(-1);
    } else if (this.value(p) === 21) {
      this.stand();
    }
  }

  private stand(): void {
    if (this.over || this.phase !== 1) { return; }
    this.hidden = false;
    this.phase = 2;
    // 庄家补到 17（软 17 停）
    const d: number[] = this.deck.slice();
    let dh: number[] = this.dealer.slice();
    while (this.value(dh) < 17) {
      dh.push(d.pop() as number);
    }
    this.deck = d; this.dealer = dh;
    this.draw();
    this.settle(1);
  }

  /** result: -1 玩家爆牌 / 1 正常结算 */
  private settle(kind: number): void {
    const pv: number = this.value(this.player);
    const dv: number = this.value(this.dealer);
    let delta: number = 0;
    let text: string = '';
    if (kind === -1) {
      delta = -this.bet;
      text = TG('爆牌，输了这局');
    } else if (this.isBlackjack(this.player) && !this.isBlackjack(this.dealer)) {
      delta = Math.floor(this.bet * 1.5);
      text = TG('Blackjack！1.5 倍');
    } else if (dv > 21) {
      delta = this.bet;
      text = TG('庄家爆牌，你赢');
    } else if (pv > dv) {
      delta = this.bet;
      text = TG('点数更大，你赢');
    } else if (pv < dv) {
      delta = -this.bet;
      text = TG('庄家更大，你输');
    } else {
      delta = 0;
      text = TG('平局，退回下注');
    }
    this.chips = this.chips + delta;
    this.phase = 3;
    this.msg = text + '（' + String(this.chips) + '）';
    this.draw();
    if (this.chips <= 0) { this.finish(); }
  }

  private nextRound(): void {
    if (this.over) { return; }
    if (this.chips < this.bet) { this.chips = 100; }
    this.dealRound();
  }

  private cashOut(): void { this.finish(); }

  private finish(): void {
    this.over = true;
    this.msg = TG('本局收手，筹码') + ' ' + String(Math.max(0, this.chips));
    this.draw();
    const res: GameResult = {
      gameId: 'blackjack', solved: this.chips > 100,
      score: Math.max(0, this.chips),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  /** 建议理由（纯函数，可复算） */
  private whyBj(pv: number, up: number): string {
    if (pv === 21) { return TG('已到 21 点，别再加'); }
    if (pv >= 17) { return TG('17 点以上，再要容易爆'); }
    if (pv >= 12 && up >= 2 && up <= 6) { return TG('庄家明牌弱，等他爆'); }
    if (pv <= 11) { return TG('点数还低，要牌不会爆'); }
    return TG('庄家明牌强，必须搏一张');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyBj(18, 10) === TG('17 点以上，再要容易爆');
    const b: boolean = this.whyBj(14, 6) === TG('庄家明牌弱，等他爆');
    const c: boolean = this.whyBj(10, 10) === TG('点数还低，要牌不会爆');
    console.log('BJWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL') + ' hi=' + String(a) + ' weak=' + String(b) + ' low=' + String(c));
  }

  private hint(): void {
    if (this.over || this.phase !== 1) { return; }
    this.hintOn = true;
    const pv: number = this.value(this.player);
    const up: number = this.rank(this.dealer[0]);
    // 简化基本策略：≤11 要牌；12–16 对庄家 2–6 停、对 7+ 要；17+ 停
    let textKey: string = '要牌';
    if (pv >= 17) { textKey = '停牌'; }
    else if (pv >= 12 && up >= 2 && up <= 6) { textKey = '停牌'; }
    else if (pv === 21) { textKey = '停牌'; }
    this.msg = TG('建议：') + TG(textKey) + ' · ' + this.whyBj(pv, up);
    this.draw();
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const W: number = this.boardW();
    const H: number = this.boardH();
    ctx.clearRect(0, 0, W, H);
    ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
    ctx.fillRect(0, 0, W, H);
    // 两侧手牌居中
    const gap: number = 8;
    const dw: number = this.dealer.length * this.cw + (this.dealer.length - 1) * gap;
    const pw: number = this.player.length * this.cw + (this.player.length - 1) * gap;
    const dx0: number = (this.boardW() - dw) / 2;
    const px0: number = (this.boardW() - pw) / 2;
    for (let i = 0; i < this.dealer.length; i++) {
      this.card(ctx, dx0 + i * (this.cw + gap), this.ch * 0.15, this.dealer[i], i === 1 && this.hidden);
    }
    for (let i = 0; i < this.player.length; i++) {
      this.card(ctx, px0 + i * (this.cw + gap), this.ch * 1.5, this.player[i], false);
    }
  }

  private card(ctx: CanvasRenderingContext2D, x: number, y: number, c: number, faceDown: boolean): void {
    ctx.fillStyle = faceDown ? Skin.def().line : '#FFFFFF';
    ctx.fillRect(x, y, this.cw, this.ch);
    ctx.strokeStyle = Skin.def().ink;
    ctx.lineWidth = 1;
    ctx.strokeRect(x, y, this.cw, this.ch);
    if (faceDown) { return; }
    const red: boolean = this.suit(c) === 1 || this.suit(c) === 2;
    ctx.fillStyle = red ? '#C0392B' : Skin.def().ink;
    ctx.font = 'bold ' + Math.floor(this.cw * 0.34) + 'px sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(RANKS[this.rank(c) - 1], x + this.cw / 2, y + this.ch * 0.34);
    ctx.fillText(SUITS[this.suit(c)], x + this.cw / 2, y + this.ch * 0.7);
  }

  private boardW(): number { return this.cw * 0.8 + 6 * (this.cw + 8); }
  private boardH(): number { return this.ch * 3.1; }

  private runSelfTest(): void {
    this.testing = true;
    // 1) 点数：A+9=20；A+A+9=21（一张 A 当 1）
    const a: boolean = this.value([0 /*A♠*/, 8 /*9♣*/]) === 20;
    const ace1: number = 0, ace2: number = 13; // A♠, A♥
    const nine: number = 34;                    // 9?
    const b: boolean = this.value([ace1, ace2, nine]) === 21;
    // 2) 两张 21 视为 Blackjack
    const c: boolean = this.isBlackjack([0, 9]) === true; // A + 10
    // 3) 庄家补牌：16 点会补到 ≥17（构造 16 点两张 8）
    this.dealer = [7, 7];
    const sixteen: boolean = this.value(this.dealer) === 16;
    // 4) 爆牌判定
    const bust: boolean = this.value([9, 10, 11]) === 30;
    this.testing = false;
    console.info('BJTEST self=' + ((a && b && c && sixteen && bust) ? 'PASS' : 'FAIL'));
    this.newSession();
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // RC751：语言文化背景推广批次1——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC746：奥森反馈「底部小插画构图太丑」——原常驻小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；不参与玩法/判定/计分）。
      // RC730：豆包CLI原生原创水粉插画《蝴蝶结小海豹的空白纸牌》。常驻操作区下方作无字纯装饰；不参与点值、要牌、停牌、筹码或判定。
        Image(LangCultureBg.art($r('app.media.blackjack_seal_pups_cards_art')))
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

      Row({ space: Space.sm }) {
        Button(TG('要牌'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .enabled(this.phase === 1 && !this.over)
          .onClick(() => { Haptics.tap(); this.hit(); })
        Button(TG('停牌'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .enabled(this.phase === 1 && !this.over)
          .onClick(() => { Haptics.tap(); this.stand(); })
      }.width('100%').padding({ left: Space.xxs, right: Space.xxs })

      // RC734：全18语实拍发现底部提示/下一局/收手仅89vp宽且用xs13+默认内边距时，11语17处被截。三按钮仍单行、高度/颜色/处理器不改；收窄左右内边距与间距，统一xxs12+左右2vp内边距。首版等权后俄语下一局/收手与印尼语下一局仍截，故按实际字宽分配权重：提示0.88、下一局1.14、收手1.10（总宽仍312vp），给长译文留足余量。
      Row({ space: Space.xxs }) {
        Button(TG('提示'))
          .fontSize(FontSize.xxs).padding({ left: 2, right: 2 }).layoutWeight(0.88)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('下一局'))
          .fontSize(FontSize.xxs).padding({ left: 2, right: 2 }).layoutWeight(1.14)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .enabled(this.phase === 3 && !this.over)
          .onClick(() => { Haptics.tap(); this.nextRound(); })
        Button(TG('收手'))
          .fontSize(FontSize.xxs).padding({ left: 2, right: 2 }).layoutWeight(1.10)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.cashOut(); })
      }.width('100%').padding({ left: Space.xxs, right: Space.xxs })

      Text(TG('庄家 17 点停；起手 21 点按 1.5 倍赔'))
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
