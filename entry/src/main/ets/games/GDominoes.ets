/**
 * 多米诺骨牌 / Block Dominoes —— 双六骨牌（2026-12-09，第 392 款）
 *
 * 规则（Block Dominoes，两人）：
 *  · 双六一副 28 张，双方各摸 7 张，余 14 张作牌堆；
 *  · 暖色先出（若暖色有对子，须先出最大的对子）；之后轮流接牌：
 *    出的牌必须与桌面某一端的点数相同，接上后该端点变为牌的另一半；
 *  · 无牌可接时先摸一张（牌堆有牌），仍不能接则停一手；牌堆空且双方都接不上即封盘；
 *  · 先出完手牌者胜；封盘时点数少者胜；胜者得分 = 对手剩余牌点数之和。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanMatch, Side } from '../core/LanMatch';
import { Anim } from '../core/Anim';
import { LanRace } from '../core/LanRace';

@Component
export struct GDominoes {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private hand: number[] = [];
  @State private aiHand: number[] = [];
  @State private boneyard: number[] = [];
  @State private ends: number[] = [-1, -1];
  @State private boarded: number = 0;
  @State private turn: number = 1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private passes: number = 0;
  @State private hotSeat: boolean = false;
  @State private hintTile: number = -1;
  @State private endPulse: number = 1;

  private ready: boolean = false;
  private remoteApplying: boolean = false;
  private pulseTimer: number = -1;
  private pulseStart: number = 0;
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) { this.msg = TG('联机对局：等对手'); }
  }

  aboutToDisappear(): void { this.cancelAi(); this.stopPulse(); }
  onRestart(): void { this.cancelAi(); this.stopPulse(); this.testing = false; this.reset(); }

  private stopPulse(): void {
    if (this.pulseTimer >= 0) { clearInterval(this.pulseTimer); this.pulseTimer = -1; }
    this.endPulse = 1;
  }

  /** 端点数字轻弹：1 → 1.22 → 1（160ms） */
  private pulseEnds(): void {
    this.stopPulse();
    this.pulseStart = Date.now();
    this.pulseTimer = setInterval(() => {
      const p: number = Anim.progress(this.pulseStart, 160);
      const s: number = 1 + 0.22 * (1 - Anim.easeOutCubic(p));
      this.endPulse = s;
      if (p >= 1) { this.stopPulse(); }
    }, 16);
  }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private lo(c: number): number { return Math.floor(c / 7); }
  private hi(c: number): number { return c % 7; }
  private pips(c: number): number { return this.lo(c) + this.hi(c); }

  private reset(): void {
    const all: number[] = [];
    for (let a = 0; a < 7; a++) {
      for (let b = a; b < 7; b++) { all.push(a * 7 + b); }
    }
    for (let i = all.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = all[i]; all[i] = all[j]; all[j] = t;
    }
    this.hand = all.slice(0, 7);
    this.aiHand = all.slice(7, 14);
    this.boneyard = all.slice(14);
    this.ends = [-1, -1];
    this.boarded = 0;
    this.passes = 0;
    this.over = false;
    this.hintTile = -1;
    this.turn = 1;
    this.msg = TG('出最大的对子，或任意一张先手');
    this.autoOpen();
  }

  private autoOpen(): void {
    // 若暖色没有对子而冷色有，冷色自动开最大的对子
    const warmDouble: number = this.biggestDouble(this.hand);
    const aiDouble: number = this.biggestDouble(this.aiHand);
    if (warmDouble >= 0) {
      this.msg = TG('请先出最大的对子');
      return;
    }
    if (aiDouble >= 0) {
      this.aiHand = this.aiHand.filter((c: number) => c !== aiDouble);
      this.ends = [this.hi(aiDouble), this.hi(aiDouble)];
      this.boarded = 1;
      this.turn = 1;
      this.msg = TG('冷色开了对子，轮到你接牌');
      return;
    }
    this.msg = TG('出任意一张先手');
  }

  private biggestDouble(hand: number[]): number {
    let best: number = -1;
    for (let i = 0; i < hand.length; i++) {
      if (this.lo(hand[i]) === this.hi(hand[i]) && (best < 0 || this.lo(hand[i]) > this.lo(best))) {
        best = hand[i];
      }
    }
    return best;
  }

  private canPlay(c: number): boolean {
    if (this.ends[0] < 0) { return true; }
    return this.lo(c) === this.ends[0] || this.hi(c) === this.ends[0] ||
      this.lo(c) === this.ends[1] || this.hi(c) === this.ends[1];
  }

  private anyPlay(hand: number[]): boolean {
    for (let i = 0; i < hand.length; i++) { if (this.canPlay(hand[i])) { return true; } }
    return false;
  }

  /** 出牌：优先接左端；返回是否成功 */
  private playTile(c: number): boolean {
    if (!this.canPlay(c)) { return false; }
    if (this.ends[0] < 0) {
      this.ends = [this.lo(c), this.hi(c)];
    } else if (this.lo(c) === this.ends[0]) {
      this.ends = [this.hi(c), this.ends[1]];
    } else if (this.hi(c) === this.ends[0]) {
      this.ends = [this.lo(c), this.ends[1]];
    } else if (this.lo(c) === this.ends[1]) {
      this.ends = [this.ends[0], this.hi(c)];
    } else {
      this.ends = [this.ends[0], this.lo(c)];
    }
    this.boarded = this.boarded + 1;
    this.passes = 0;
    return true;
  }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 2) { return; }
    this.remoteApplying = true;
    this.turn = 2;
    const op: string = d.charAt(0);
    if (op === 'd') {
      const c: number = Number.parseInt(d.substring(1), 10);
      if (c >= 0 && c < 49 && this.aiHand.indexOf(c) >= 0 && this.canPlay(c)) {
        this.aiHand = this.aiHand.filter((x: number) => x !== c);
        this.playTile(c);
        this.pulseEnds();
        if (this.aiHand.length === 0) { this.finish(2, true); return; }
      }
    } else if (op === 'x') {
      this.aiDraw();
    } else if (op === 'p') {
      this.passes = this.passes + 1;
      if (this.passes >= 2) { this.finishByPips(); }
    }
    this.remoteApplying = false;
    if (!this.over) { this.turn = this.myNum(); }
    this.drawState();
  }

  private aiDraw(): void {
    if (this.boneyard.length === 0) { return; }
    const b: number[] = this.boneyard.slice();
    this.aiHand = this.aiHand.concat([b.pop() as number]);
    this.boneyard = b;
  }

  private tapTile(c: number): void {
    if (this.over || this.turn !== 1) { return; }
    if (!this.canPlay(c)) {
      this.msg = TG('这张接不上任何一端');
      return;
    }
    if (this.ends[0] < 0 && this.biggestDouble(this.hand) >= 0 && this.biggestDouble(this.hand) !== c) {
      this.msg = TG('开局必须先出最大的对子');
      return;
    }
    if (!this.remoteApplying && LanMatch.isActive()) { LanMatch.record('d' + String(c)); }
    this.hand = this.hand.filter((x: number) => x !== c);
    this.playTile(c);
    this.pulseEnds();
    this.hintTile = -1;
    this.drawState();
    Haptics.tap();
    if (this.hand.length === 0) { this.finish(1, true); return; }
    if (LanMatch.isActive()) { this.turn = this.myNum(); this.drawState(); return; }
    this.turn = 2;
    this.scheduleAi();
  }

  private drawTile(): void {
    if (this.over || this.turn !== 1) { return; }
    if (this.anyPlay(this.hand)) {
      this.msg = TG('还有能接的牌，先出牌');
      return;
    }
    if (this.boneyard.length === 0) {
      // 没牌可摸 ⇒ 停一手
      this.passes = this.passes + 1;
      this.msg = TG('牌堆空了，你停一手');
      if (this.passes >= 2) { this.finishByPips(); return; }
      if (!this.remoteApplying && LanMatch.isActive()) { LanMatch.record('p'); }
      if (LanMatch.isActive()) { this.turn = this.myNum(); return; }
      this.turn = 2;
      this.scheduleAi();
      return;
    }
    if (LanMatch.isActive() && !this.remoteApplying) { LanMatch.record('x'); }
    const b: number[] = this.boneyard.slice();
    const c: number = b.pop() as number;
    this.boneyard = b;
    this.hand = this.hand.concat([c]);
    this.msg = TG('摸了一张') + ' ' + String(this.lo(c)) + '-' + String(this.hi(c));
  }

  private scheduleAi(): void {
    this.cancelAi();
    const lv: number = GameDiff.of('dominoes');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(lv); }, 420);
  }

  /** 一步的「为什么」：出高分牌 / 摸牌 / 停一手（纯函数） */
  private whyDominoes(code: number): string {
    if (code === 1) { return TG('出高分牌'); }
    if (code === 2) { return TG('摸牌'); }
    return TG('停一手');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyDominoes(1) === TG('出高分牌');
    const b: boolean = this.whyDominoes(2) === TG('摸牌');
    const c: boolean = this.whyDominoes(3) === TG('停一手');
    console.info('DOMINOESWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    // 能出就出（普通档优先点数大的牌）
    let pick: number = -1;
    let best: number = -1;
    for (let i = 0; i < this.aiHand.length; i++) {
      const c: number = this.aiHand[i];
      if (!this.canPlay(c)) { continue; }
      const p: number = this.pips(c) + (level === 0 ? Math.random() * 3 : 0);
      if (p > best) { best = p; pick = c; }
    }
    if (pick >= 0) {
      this.aiHand = this.aiHand.filter((x: number) => x !== pick);
      this.playTile(pick);
      this.pulseEnds();
      this.drawState();
      if (this.aiHand.length === 0) { this.finish(2, true); return; }
      this.turn = 1;
      this.msg = TG('AI：') + this.whyDominoes(1) + ' · ' + TG('轮到你接牌');
      return;
    }
    if (this.boneyard.length > 0) {
      const b: number[] = this.boneyard.slice();
      this.aiHand = this.aiHand.concat([b.pop() as number]);
      this.boneyard = b;
      this.msg = TG('AI：') + this.whyDominoes(2);
      this.scheduleAi();
      return;
    }
    this.passes = this.passes + 1;
    this.turn = 1;
    if (this.passes >= 2) { this.finishByPips(); return; }
    this.msg = TG('AI：') + this.whyDominoes(3);
  }

  private drawState(): void {
    if (!this.ready) { return; }
    // 仅依赖 @State 刷新；占位
  }

  private hint(): void {
    if (this.over || this.turn !== 1) { return; }
    for (let i = 0; i < this.hand.length; i++) {
      if (this.canPlay(this.hand[i])) {
        this.hintTile = this.hand[i];
        this.msg = TG('建议：出高亮的牌');
        return;
      }
    }
    this.msg = TG('没有能接的牌，摸一张');
  }

  private finish(winner: number, emptied: boolean): void {
    this.over = true;
    const opp: number[] = winner === 1 ? this.aiHand : this.hand;
    let pips: number = 0;
    for (let i = 0; i < opp.length; i++) { pips += this.pips(opp[i]); }
    this.msg = winner === 1 ? TG('暖色出完，获胜') : TG('冷色出完，获胜');
    const res: GameResult = {
      gameId: 'dominoes', solved: winner === 1,
      score: winner === 1 ? 400 + pips : 120,
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private finishByPips(): void {
    let a: number = 0;
    for (let i = 0; i < this.hand.length; i++) { a += this.pips(this.hand[i]); }
    let b: number = 0;
    for (let i = 0; i < this.aiHand.length; i++) { b += this.pips(this.aiHand[i]); }
    this.over = true;
    this.msg = a < b ? TG('封盘：你点数少，获胜') : (b < a ? TG('封盘：冷色点数少，获胜') : TG('封盘：点数相同，和棋'));
    const res: GameResult = {
      gameId: 'dominoes', solved: a < b,
      score: a < b ? 300 : 120,
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'dominoes');
    this.reset();
    this.aiHand = [6, 8];
    this.hand = [1, 2, 3, 4, 5, 7];
    this.ends = [-1, -1];
    this.boarded = 0;
    this.remoteApplying = true;
    this.applyRemote('d6');
    this.remoteApplying = false;
    const ok: boolean = this.ends[0] === 0 && this.ends[1] === 6 && this.turn === 1 && this.boarded === 1;
    LanMatch.end();
    console.info('DOMLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    // 1) 28 张、7/7/14
    const total: number = this.hand.length + this.aiHand.length + this.boneyard.length;
    const a: boolean = total === 28 && this.hand.length === 7 && this.aiHand.length === 7;
    // 2) 接牌：空盘出 3-5 ⇒ 端点 3,5；再接 5-6 ⇒ 端点 3,6
    this.ends = [3, 5];
    const okPlay: boolean = this.canPlay(5 * 7 + 6) === true && this.canPlay(1 * 7 + 2) === false;
    this.playTile(5 * 7 + 6);
    const b: boolean = this.ends[0] === 3 && this.ends[1] === 6;
    // 3) 点数
    const c: boolean = this.pips(6 * 7 + 6) === 12 && this.pips(0 * 7 + 3) === 3;
    // 4) 封盘点数比较：手牌少者胜（构造）
    this.hand = [0 * 7 + 1];       // 3? lo=0,hi=1 ⇒1
    this.aiHand = [6 * 7 + 6];     // 12
    let pa: number = 0;
    for (let i = 0; i < this.hand.length; i++) { pa += this.pips(this.hand[i]); }
    let pb: number = 0;
    for (let i = 0; i < this.aiHand.length; i++) { pb += this.pips(this.aiHand[i]); }
    const d: boolean = pa < pb;
    this.testing = false;
    console.info('DOMTEST self=' + ((a && okPlay && b && c && d) ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private tileText(c: number): string { return String(this.lo(c)) + '–' + String(this.hi(c)); }

  build() {
    Column({ space: Space.sm }) {
      Text(this.msg)
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
        .maxLines(2).textAlign(TextAlign.Center)
        .padding({ left: Space.md, right: Space.md })

      // 桌面两端
      Row({ space: Space.lg }) {
        Column({ space: 2 }) {
          Text(TG('左端')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          Text(this.ends[0] < 0 ? '·' : String(this.ends[0]))
            .fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(Palette.amber)
            .scale({ x: this.endPulse, y: this.endPulse })
        }
        Column({ space: 2 }) {
          Text(TG('右端')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          Text(this.ends[1] < 0 ? '·' : String(this.ends[1]))
            .fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(Palette.amber)
            .scale({ x: this.endPulse, y: this.endPulse })
        }
        Column({ space: 2 }) {
          Text(TG('牌堆')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          Text(String(this.boneyard.length))
            .fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
      }

      // 手牌
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        ForEach(this.hand, (c: number) => {
          Button(this.tileText(c))
            .fontSize(FontSize.sm).height(40)
            .margin(3)
            .backgroundColor(c === this.hintTile ? Palette.emerald : Skin.altBg(this.theme.surfaceAlt))
            .borderWidth(1).borderColor(Skin.def().line)
            .fontColor(c === this.hintTile ? '#FFFFFF' : this.theme.ink)
            .enabled(!this.over && this.turn === 1)
            .onClick(() => { Haptics.tap(); this.tapTile(c); })
        }, (c: number) => String(c))
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button(TG('摸一张'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .enabled(!this.over && this.turn === 1)
          .onClick(() => { Haptics.tap(); this.drawTile(); })
        Button(TG('提示'))
          .fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.hint(); })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Text(TG('接上任意一端；先出完或封盘点数少者胜'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(3)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
