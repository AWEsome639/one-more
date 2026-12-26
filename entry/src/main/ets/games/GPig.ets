/**
 * 猪骰子 / Pig（#430，经典骰子·push-your-luck 竞速；单骰）
 *
 * 规则：双方从 0 分开始轮流掷一颗骰子，先到 100 分者胜（无和棋）。
 *   我方回合：可「掷骰子」或「收手」。掷出 2–6：点数累加到本回合得分，可继续掷或收手；掷出 1：本回合得分全部作废并轮到电脑。
 *   收手：把本回合得分永久加到总分；若总分 ≥100 立即获胜。电脑回合按难度收手线自动进行（同样受掷出 1 清零规则约束）。
 * 难度（GameDiff.of('pig')）：简单/提示3，AI 收手线 10；普通/提示2，收手线 15；困难/提示1，收手线 20。
 *   AI 决策（aiWantsHold，只读公开状态：自己总分、本回合分、难度，无作弊）：本回合分 ≥ 收手线，或本回合已够到 100 分则收手；否则再掷。
 * 提示：按 20 分收手线给建议——本回合分 ≥20 或 总分+本回合分≥100 → 建议收手（再掷 1/6 爆掉）；否则建议再掷并说明距 20 分还差多少（2–6 平均 +3.33，1/6 爆掉）。仅我方回合可点，每次 −1；用尽复用旧文案。
 * 计分：玩家胜 100，负 20；solved=玩家胜。
 * 日志：PIG_START diff hints p a target；PIG_ROLL who=player die turn p a rolls；PIG_BUST who=player turn p a rolls；PIG_HOLD who=player gain p a rolls；
 *   PIG_AI diff action=roll die turn p a rolls 或 action=hold gain p a rolls 或 action=bust turn p a rolls；PIG_HINT action turn p a hintsLeft；PIG_END solved score diff rolls winner hintsUsed。
 * 自测：PIGTEST t1..t8（参数/收手线；提示建议边界；AI 收手判定；骰子 1..6；确定性骰序列对局；爆骰清零；更多对局夹具；Park–Miller LCG 400 局实力对照）。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';

@Component
export struct GPig {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pScore: number = 0;
  @State private aScore: number = 0;
  @State private turnTotal: number = 0;
  @State private turn: number = 0;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private dieShown: number = 0;
  @State private rolls: number = 0;
  @State private tickN: number = 0;

  private diff: number = 2;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiSeq: number = 0;
  private testMode: boolean = false;
  private testDie: number = 0;

  aboutToAppear(): void {
    console.info('LANGBG game=pig lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('pig');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('pig');
    console.info('RULESINTRO game=pig plays=' + String(ProgressStore.playsOf('pig')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 纯函数：阈值 / 建议 / 骰子 ─────────

  private thresholdOf(diff: number): number { return diff <= 0 ? 10 : (diff === 1 ? 15 : 20); }

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private scoreFor(solved: boolean): number { return solved ? 100 : 20; }

  /** 提示建议：收手线 20；总分+本回合分已够 100 必收；本回合 0 分时只能再掷 */
  private adviceHold(score: number, aiScore: number, turnTotal: number): boolean {
    if (turnTotal <= 0) { return false; }
    return turnTotal >= 20 || (score + turnTotal >= 100);
  }

  /** AI 收手判定（只读公开状态）：本回合分 ≥ 收手线 或 本回合已够 100 分 */
  private aiWantsHold(diff: number, aiScore: number, turnTotal: number): boolean {
    if (turnTotal <= 0) { return false; }
    return turnTotal >= this.thresholdOf(diff) || (aiScore + turnTotal >= 100);
  }

  private rollDie(): number {
    if (this.testMode) { return this.testDie; }
    return Math.floor(Math.random() * 6) + 1;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.aiSeq += 1;
    this.diff = GameDiff.of('pig');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.pScore = 0;
    this.aScore = 0;
    this.turnTotal = 0;
    this.turn = 0;
    this.over = false;
    this.rolls = 0;
    this.dieShown = 0;
    this.msg = TG('轮流掷一颗骰子，比赛谁先攒够 100 分。掷出 2–6 累加到本回合得分，可继续掷或随时「收手」把本回合分永久加进总分；掷出 1 则本回合分清零，轮到对方。');
    this.startedAt = Date.now();
    this.tickN += 1;
    console.info('PIG_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' p=0 a=0 target=100');
  }

  private onRoll(): void {
    if (this.over || this.turn !== 0) { return; }
    Haptics.tap();
    this.aiSeq += 1;
    const d: number = this.rollDie();
    this.dieShown = d;
    this.rolls += 1;
    if (d === 1) {
      const lost: number = this.turnTotal;
      this.turnTotal = 0;
      console.info('PIG_BUST who=player turn=' + String(lost) + ' p=' + String(this.pScore) + ' a=' + String(this.aScore) + ' rolls=' + String(this.rolls));
      this.msg = TG2('掷出 1 点，本回合 {0} 分全没了！轮到电脑。', lost);
      this.turn = 1;
      this.tickN += 1;
      this.scheduleAi(650);
      return;
    }
    this.turnTotal += d;
    console.info('PIG_ROLL who=player die=' + String(d) + ' turn=' + String(this.turnTotal) + ' p=' + String(this.pScore) + ' a=' + String(this.aScore) + ' rolls=' + String(this.rolls));
    this.msg = TG2('掷出 {0} 点，本回合共 {1} 分。再掷还是收手？', d, this.turnTotal);
    this.tickN += 1;
  }

  private onHold(): void {
    if (this.over || this.turn !== 0 || this.turnTotal <= 0) { return; }
    Haptics.tap();
    this.aiSeq += 1;
    const gain: number = this.turnTotal;
    this.pScore += gain;
    this.turnTotal = 0;
    console.info('PIG_HOLD who=player gain=' + String(gain) + ' p=' + String(this.pScore) + ' a=' + String(this.aScore) + ' rolls=' + String(this.rolls));
    if (this.pScore >= 100) { this.finishHand(true); return; }
    this.msg = TG2('收手！本回合 {0} 分落袋，你现在 {1} 分。轮到电脑。', gain, this.pScore);
    this.turn = 1;
    this.tickN += 1;
    this.scheduleAi(650);
  }

  private scheduleAi(delay: number): void {
    const tk: number = this.aiSeq + 1;
    this.aiSeq = tk;
    setTimeout(() => {
      if (tk === this.aiSeq && !this.over && !this.testing && this.turn === 1) { this.aiStep(); }
    }, delay);
  }

  private aiStep(): void {
    if (this.over || this.turn !== 1) { return; }
    if (this.aiWantsHold(this.diff, this.aScore, this.turnTotal)) {
      const gain: number = this.turnTotal;
      this.aScore += gain;
      this.turnTotal = 0;
      console.info('PIG_AI diff=' + String(this.diff) + ' action=hold gain=' + String(gain) + ' p=' + String(this.pScore) + ' a=' + String(this.aScore) + ' rolls=' + String(this.rolls));
      if (this.aScore >= 100) { this.finishHand(false); return; }
      this.turn = 0;
      this.msg = TG2('电脑收手，拿下 {0} 分，总分 {1} 分。轮到你。', gain, this.aScore);
      this.tickN += 1;
      return;
    }
    const d: number = this.rollDie();
    this.dieShown = d;
    this.rolls += 1;
    if (d === 1) {
      const lost: number = this.turnTotal;
      this.turnTotal = 0;
      console.info('PIG_AI diff=' + String(this.diff) + ' action=bust turn=' + String(lost) + ' p=' + String(this.pScore) + ' a=' + String(this.aScore) + ' rolls=' + String(this.rolls));
      this.turn = 0;
      this.msg = TG2('电脑掷出 1 点，本回合 {0} 分作废！轮到你。', lost);
      this.tickN += 1;
      return;
    }
    this.turnTotal += d;
    console.info('PIG_AI diff=' + String(this.diff) + ' action=roll die=' + String(d) + ' turn=' + String(this.turnTotal) + ' p=' + String(this.pScore) + ' a=' + String(this.aScore) + ' rolls=' + String(this.rolls));
    this.msg = TG2('电脑掷出 {0} 点，本回合共 {1} 分。', d, this.turnTotal);
    this.tickN += 1;
    this.scheduleAi(600);
  }

  private finishHand(playerWon: boolean): void {
    this.aiSeq += 1;
    this.over = true;
    this.turn = playerWon ? 0 : 1;
    const score: number = this.scoreFor(playerWon);
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    if (playerWon) { this.msg = TG('你率先攒够 100 分，赢了！🎉'); }
    else { this.msg = TG('电脑率先攒够 100 分，这次它赢了，再来一局？'); }
    this.tickN += 1;
    console.info('PIG_END solved=' + String(playerWon) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' rolls=' + String(this.rolls) + ' winner=' + (playerWon ? 'player' : 'ai') + ' hintsUsed=' + String(hintsUsed));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'pig', solved: playerWon, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN += 1;
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    let action: string = 'roll';
    if (this.adviceHold(this.pScore, this.aScore, this.turnTotal)) {
      action = 'hold';
      this.msg = TG4('提示：建议收手，把本回合的 {0} 分落袋为安。再掷一次有 1/6 的概率掷出 1，整回合分归零；当前你 {1} 分、电脑 {2} 分。', this.turnTotal, this.pScore, this.aScore);
    } else {
      const need: number = 20 - this.turnTotal;
      this.msg = TG4('提示：建议再掷一次（本回合已 {0} 分，距收手线 20 分还差 {1} 分）。每次掷骰的期望点数增益为 (2+3+4+5+6)/6 = 3.33 分（掷出 1 时该次增益为 0，未计爆骰损失的回合分；若不爆骰，2–6 的条件均值为 4 分），另有 1/6 概率掷出 1 而丢掉本回合已攒的分；当前你 {2} 分、电脑 {3} 分。', this.turnTotal, need, this.pScore, this.aScore);
    }
    this.tickN += 1;
    console.info('PIG_HINT action=' + action + ' turn=' + String(this.turnTotal) + ' p=' + String(this.pScore) + ' a=' + String(this.aScore) + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 自测 ─────────

  /** 确定性模拟（玩家按 pHold 收手线自动掷/收；AI 按 diff 阈值）；返回 "胜者(P/A)|玩家分|电脑分|总掷骰次数" */
  private simGame(diff: number, dice: number[], pHold: number): string {
    let di: number = 0; let p: number = 0; let a: number = 0; let turn: number = 0; let tt: number = 0; let rolls: number = 0;
    for (let g = 0; g < 2000; g++) {
      if (turn === 0) {
        if (tt > 0 && (tt >= pHold || p + tt >= 100)) {
          p += tt; tt = 0;
          if (p >= 100) { return 'P|' + String(p) + '|' + String(a) + '|' + String(rolls); }
          turn = 1; continue;
        }
        const d: number = dice[di % dice.length]; di += 1; rolls += 1;
        if (d === 1) { tt = 0; turn = 1; } else { tt += d; }
      } else {
        if (this.aiWantsHold(diff, a, tt)) {
          a += tt; tt = 0;
          if (a >= 100) { return 'A|' + String(p) + '|' + String(a) + '|' + String(rolls); }
          turn = 0; continue;
        }
        const d: number = dice[di % dice.length]; di += 1; rolls += 1;
        if (d === 1) { tt = 0; turn = 0; } else { tt += d; }
      }
    }
    return 'D|' + String(p) + '|' + String(a) + '|' + String(rolls);
  }

  /** 单局 Park–Miller LCG 模拟：双方各按难度阈值（dp 先手、da 后手）；返回 'P'/'A'/'D' */
  private simOneAi(dp: number, da: number, seed: number): string {
    let st: number = seed; let p: number = 0; let a: number = 0; let turn: number = 0; let tt: number = 0;
    for (let g = 0; g < 20000; g++) {
      if (turn === 0) {
        if (tt > 0 && (tt >= this.thresholdOf(dp) || p + tt >= 100)) {
          p += tt; tt = 0;
          if (p >= 100) { return 'P'; }
          turn = 1; continue;
        }
        st = (st * 16807) % 2147483647;
        const d: number = (st % 6) + 1;
        if (d === 1) { tt = 0; turn = 1; } else { tt += d; }
      } else {
        if (tt > 0 && (tt >= this.thresholdOf(da) || a + tt >= 100)) {
          a += tt; tt = 0;
          if (a >= 100) { return 'A'; }
          turn = 0; continue;
        }
        st = (st * 16807) % 2147483647;
        const d: number = (st % 6) + 1;
        if (d === 1) { tt = 0; turn = 0; } else { tt += d; }
      }
    }
    return 'D';
  }

  private simBatch(dp: number, da: number, n: number): string {
    let wp: number = 0; let wa: number = 0; let wd: number = 0;
    for (let s = 1; s <= n; s++) {
      const r: string = this.simOneAi(dp, da, s);
      if (r === 'P') { wp += 1; } else if (r === 'A') { wa += 1; } else { wd += 1; }
    }
    return String(wp) + '/' + String(wa) + '/' + String(wd);
  }

  private runSelfTest(): void {
    this.testing = true;
    // t1 参数
    const t1: boolean = this.thresholdOf(0) === 10 && this.thresholdOf(1) === 15 && this.thresholdOf(2) === 20
      && this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1
      && this.scoreFor(true) === 100 && this.scoreFor(false) === 20 && this.thresholdOf(2) > this.thresholdOf(1) && this.thresholdOf(1) > this.thresholdOf(0);
    // t2 提示建议边界
    const t2: boolean = this.adviceHold(0, 0, 0) === false && this.adviceHold(0, 0, 19) === false && this.adviceHold(0, 0, 20) === true
      && this.adviceHold(95, 0, 5) === true && this.adviceHold(80, 60, 19) === false && this.adviceHold(80, 60, 20) === true && this.adviceHold(99, 50, 1) === true;
    // t3 AI 收手判定
    const t3: boolean = this.aiWantsHold(0, 0, 9) === false && this.aiWantsHold(0, 0, 10) === true && this.aiWantsHold(0, 95, 5) === true
      && this.aiWantsHold(1, 0, 14) === false && this.aiWantsHold(1, 0, 15) === true
      && this.aiWantsHold(2, 0, 19) === false && this.aiWantsHold(2, 0, 20) === true && this.aiWantsHold(2, 85, 15) === true
      && this.aiWantsHold(0, 0, 0) === false && this.aiWantsHold(1, 0, 0) === false && this.aiWantsHold(2, 0, 0) === false;
    // t4 骰子注入 1..6
    let t4: boolean = true; this.testMode = true;
    for (let d = 1; d <= 6; d++) { this.testDie = d; if (this.rollDie() !== d) { t4 = false; } }
    this.testMode = false;
    // t5 确定性对局（骰序列 A=[5,5,5,5,6,6,6,6]）
    const A: number[] = [5, 5, 5, 5, 6, 6, 6, 6];
    const t5: boolean = this.simGame(2, A, 20) === 'P|100|96|36' && this.simGame(1, A, 20) === 'P|104|66|31' && this.simGame(0, A, 20) === 'P|103|44|27';
    // t6 爆骰清零与不同难度（骰序列 C=[1,6,6,6,6,6,6,6]）
    const C: number[] = [1, 6, 6, 6, 6, 6, 6, 6, 6];
    const t6: boolean = this.simGame(0, C, 20) === 'A|96|102|38' && this.simGame(2, C, 20) === 'A|96|102|38'
      && this.simGame(1, C, 20) === 'P|102|72|36' && this.simGame(1, C, 10) === 'A|36|102|26';
    // t7 更多对局夹具（B 十面序列、D 二十面序列；不同收手线）
    const B: number[] = [4, 6, 3, 5, 2, 2, 6, 5, 4, 3];
    const D: number[] = [2, 3, 4, 5, 6, 1, 6, 6, 5, 5, 4, 4, 3, 3, 2, 2, 6, 6, 6, 5];
    const t7: boolean = this.simGame(1, B, 20) === 'P|105|65|42' && this.simGame(2, B, 20) === 'P|100|80|45'
      && this.simGame(2, B, 10) === 'A|61|103|41' && this.simGame(2, D, 20) === 'P|103|48|40' && this.simGame(0, D, 20) === 'P|100|46|39';
    // t8 LCG 400 局实力对照（Park–Miller 16807；与 Python 独立镜像同式）
    const b20: string = this.simBatch(2, 0, 400); const b21: string = this.simBatch(2, 1, 400);
    const b10: string = this.simBatch(1, 0, 400); const b22: string = this.simBatch(2, 2, 400); const b02: string = this.simBatch(0, 2, 400);
    const t8: boolean = b20 === '294/106/0' && b21 === '240/160/0' && b10 === '275/125/0' && b22 === '206/194/0' && b02 === '135/265/0';
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('PIGTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC752：语言文化背景推广批次2——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC745：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC726：第二张豆包CLI原生原创水粉插画《吹气助阵》。只在已读紧凑态作掷骰伙伴填留白；
      // 纯装饰、无文字/交互/判定，首次展开或手动重开规则时隐藏，不挤长规则。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.pig_dice_friends_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('猪骰子')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('目标 100 分')).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Text(TG2('你 {0} 分', this.pScore)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 8, bottom: 8 }).backgroundColor(this.theme.surfaceAlt).borderRadius(12)
        Text(TG2('电脑 {0} 分', this.aScore)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 8, bottom: 8 }).backgroundColor(this.theme.surfaceAlt).borderRadius(12)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(this.over ? TG('本局结束') : (this.turn === 0 ? TG('你的回合') : TG('电脑回合'))).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Text(this.dieShown === 0 ? '🎲' : String(this.dieShown))
        .fontSize(40).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center).fontColor(this.dieShown === 0 ? this.theme.ink : '#3A2A00')
        .backgroundColor(this.dieShown === 0 ? this.theme.surfaceAlt : Palette.amber).width(90).height(90).borderRadius(20).margin({ top: 2, bottom: 2 })

      Text(TG2('本回合得分 {0}', this.turnTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(9)
        .width('100%').textAlign(TextAlign.Center)

      Row({ space: Space.xs }) {
        Button(TG('掷骰子')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor(Palette.violet)
          .height(46).layoutWeight(1).enabled(!this.over && this.turn === 0)
          .onClick(() => { this.onRoll(); })
        Button(TG('收手')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#3A2A00').backgroundColor(Palette.amber)
          .height(46).layoutWeight(1).enabled(!this.over && this.turn === 0 && this.turnTotal > 0)
          .onClick(() => { this.onHold(); })
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .padding({ left: 2, right: 2 })
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .enabled(!this.over && this.turn === 0)
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      if (this.showHelp) {
        Text(TG('规则：一颗骰子，目标 100 分。轮到你时选「掷骰子」或「收手」：2–6 累加到本回合得分（可继续掷或收手）；1 使本回合分清零并轮到电脑；收手把本回合分永久加进总分。先到 100 分者胜，无和棋。电脑收手线：简单 10（提示 3）、普通 15（提示 2）、困难 20（提示 1）。提示按 20 分线建议掷/收：每次掷骰的期望点数增益为 3.33 分（掷出 1 时该次增益为 0，未计爆骰损失的回合分），但 1/6 概率爆骰并丢掉本回合已攒的分。胜 100 分，负 20 分。'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(24)
      }


          }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
      .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.lg })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .align(Alignment.Center)
    }
    .width('100%').height('100%')
  }
}
