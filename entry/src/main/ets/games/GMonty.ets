/**
 * 三门问题 / Monty Hall（第 419 款，数学·概率）
 *
 * 规则：3 扇门后藏 1 辆汽车与 2 只山羊（每轮等概率随机）。玩家先选一扇门（pick）；知道答案的主持人一定打开另一扇、后面是山羊的门（hostOpens：绝不打开玩家所选、也绝不打开汽车门；当玩家已选中汽车时在两扇山羊门中随机开一扇）。
 *   随后玩家选择「保持原门」或「换到剩下的那扇门」；揭晓汽车位置并记一轮胜负。共 R 轮，赢够目标胜场即通关（solved=true），score=胜场×10。
 * 难度（GameDiff.of('monty_hall')）：简单 10 轮 / 赢 5 轮 / 提示 4 次；普通 12 / 8 / 2；困难 18 / 12 / 1。
 * 理论：初选中汽车概率 1/3、山羊 2/3；换门在初选山羊时必胜（主持人必开另一扇山羊门，剩下那扇就是汽车）→ 换门胜率 2/3，坚持 1/3。AI 提示（MONTY_HINT）按阶段讲解该条件概率并建议换门。
 * 自测 MONTYTEST t1..t8；日志 MONTY_PICK / MONTY_HOST / MONTY_HINT / MONTY_CHOICE / MONTYEND。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

@Component
export struct GMonty {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private phase: number = 0; // 0 选门 1 主持人已开山羊门/待决策 2 已揭晓
  @State private round: number = 1;
  @State private rounds: number = 12;
  @State private wins: number = 0;
  @State private target: number = 8;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private pick: number = -1;
  @State private opened: number = -1;
  @State private car: number = -1;
  @State private switched: boolean = false;
  @State private lastWin: boolean = false;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private diff: number = 1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    console.info('LANGBG game=monty_hall lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 纯函数 ─────────

  private roundsOf(diff: number): number {
    if (diff <= 0) { return 10; }
    if (diff === 1) { return 12; }
    return 18;
  }

  private targetOf(diff: number): number {
    if (diff <= 0) { return 5; }
    if (diff === 1) { return 8; }
    return 12;
  }

  private hintsOf(diff: number): number {
    if (diff <= 0) { return 4; }
    if (diff === 1) { return 2; }
    return 1;
  }

  private scoreOf(wins: number): number { return wins * 10; }
  private isSolved(wins: number, diff: number): boolean { return wins >= this.targetOf(diff); }

  /** 主持人开山羊门：绝不打开 pick 与 car；若玩家已选中汽车（两扇可选山羊门）按 r∈[0,1) 随机选一扇 */
  private hostOpens(car: number, pick: number, r: number): number {
    const cand: number[] = [];
    for (let d = 0; d < 3; d++) {
      if (d !== pick && d !== car) { cand.push(d); }
    }
    if (cand.length === 0) { return -1; }
    let idx: number = Math.floor(r * cand.length);
    if (idx < 0) { idx = 0; }
    if (idx >= cand.length) { idx = cand.length - 1; }
    return cand[idx];
  }

  /** 除 pick 与 opened 外的第三扇门（0+1+2=3） */
  private otherClosed(pick: number, opened: number): number { return 3 - pick - opened; }

  /** 玩家最终留下的门：保持 → pick；换门 → 另一扇未开的门 */
  private finalDoor(pick: number, opened: number, switched: boolean): number {
    return switched ? this.otherClosed(pick, opened) : pick;
  }

  private winRateText(switched: boolean): string { return switched ? '2/3' : '1/3'; }
  private recommendSwitch(): boolean { return true; }

  // ───────── 流程 ─────────

  private reset(): void {
    this.diff = GameDiff.of('monty_hall');
    this.rounds = this.roundsOf(this.diff);
    this.target = this.targetOf(this.diff);
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.round = 1;
    this.wins = 0;
    this.phase = 0;
    this.pick = -1;
    this.opened = -1;
    this.car = -1;
    this.switched = false;
    this.lastWin = false;
    this.over = false;
    this.msg = TG('三门问题：门后有 1 辆汽车和 2 只山羊。你先选一扇，知道答案的主持人会打开另一扇山羊门；之后你决定保持原门还是换到剩下那扇门。换门赢率 2/3，坚持只有 1/3。赢够目标胜场即通关；点「提示」看讲解。');
    this.startedAt = Date.now();
    this.tickN++;
  }

  private chooseDoor(d: number): void {
    if (this.phase !== 0 || this.over) { return; }
    Haptics.tap();
    let c: number = Math.floor(Math.random() * 3);
    if (c < 0) { c = 0; }
    if (c > 2) { c = 2; }
    const o: number = this.hostOpens(c, d, Math.random());
    this.pick = d;
    this.car = c;
    this.opened = o;
    this.phase = 1;
    this.msg = TG2('你选了 {0} 号门。主持人打开了 {1} 号门——后面是山羊 🐐！现在：保持原门，还是换到另一扇门？', d + 1, o + 1);
    this.tickN++;
    console.info('MONTY_PICK round=' + String(this.round) + ' pick=' + String(d + 1) + ' car=' + String(c + 1));
    console.info('MONTY_HOST round=' + String(this.round) + ' opened=' + String(o + 1));
  }

  private hint(): void {
    if (this.over) { return; }
    if (this.phase === 2) {
      this.msg = TG('提示：本轮已经揭晓啦，点「下一轮」继续。');
      this.tickN++;
      return;
    }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    if (this.phase === 0) {
      this.msg = TG('提示：此刻 3 扇门后有汽车的概率都是 1/3。先任选一扇门——选好后主持人会打开一扇山羊门，那时换门与坚持的胜率就不再一样了。');
      console.info('MONTY_HINT round=' + String(this.round) + ' phase=0 hintsLeft=' + String(this.hintsLeft));
    } else {
      this.msg = TG('提示：选「换到」另一扇门！你第一步选中山羊的概率是 2/3；主持人知道汽车在哪，必定打开另一扇山羊门，所以剩下那扇门后有汽车的概率是 2/3，而坚持原门只有 1/3。');
      console.info('MONTY_HINT round=' + String(this.round) + ' phase=1 hintsLeft=' + String(this.hintsLeft) + ' recommend=' + String(this.recommendSwitch()) + ' switchProb=' + this.winRateText(true) + ' stayProb=' + this.winRateText(false));
    }
    this.tickN++;
  }

  private decide(doSwitch: boolean): void {
    if (this.phase !== 1 || this.over) { return; }
    Haptics.tap();
    const final: number = this.finalDoor(this.pick, this.opened, doSwitch);
    const win: boolean = final === this.car;
    this.switched = doSwitch;
    this.lastWin = win;
    if (win) { this.wins += 1; }
    this.phase = 2;
    this.msg = TG4('揭晓：汽车在 {0} 号门。{1} {2}', this.car + 1, (win ? TG('你赢了这一轮！🎉') : TG('这一轮没赢。')), (doSwitch ? TG('（你选择了换门。）') : TG('（你选择了保持原门。）')));
    this.tickN++;
    console.info('MONTY_CHOICE round=' + String(this.round) + ' switch=' + String(doSwitch) + ' final=' + String(final + 1) + ' car=' + String(this.car + 1) + ' win=' + String(win) + ' wins=' + String(this.wins));
    if (this.round >= this.rounds) {
      this.finish();
    }
  }

  private nextRound(): void {
    if (this.phase !== 2 || this.over) { return; }
    Haptics.tap();
    this.round += 1;
    this.phase = 0;
    this.pick = -1;
    this.opened = -1;
    this.car = -1;
    this.switched = false;
    this.lastWin = false;
    this.msg = TG('点 1、2、3 号门中的一扇；主持人知道汽车在哪，会打开一扇山羊门。');
    this.tickN++;
  }

  private finish(): void {
    if (this.over) { return; }
    this.over = true;
    const solved: boolean = this.isSolved(this.wins, this.diff);
    const summary: string = TG2('共 {0} 轮：赢 {1} 轮，目标 {2} 胜', this.rounds, this.wins, this.target) + ' · ' + (solved ? TG('达标！') : TG('未达标'));
    this.msg = this.msg + ' · ' + summary;
    this.tickN++;
    if (this.testing) { return; }
    const score: number = this.scoreOf(this.wins);
    console.info('MONTYEND solved=' + String(solved) + ' wins=' + String(this.wins) + ' rounds=' + String(this.rounds) + ' target=' + String(this.target) + ' score=' + String(score) + ' diff=' + String(this.diff));
    LanRace.noteDone();
    const res: GameResult = { gameId: 'monty_hall', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    // t1 三档轮数 / 目标胜场 / 提示次数
    const t1: boolean = this.roundsOf(0) === 10 && this.roundsOf(1) === 12 && this.roundsOf(2) === 18
      && this.targetOf(0) === 5 && this.targetOf(1) === 8 && this.targetOf(2) === 12
      && this.hintsOf(0) === 4 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1;
    // t2 主持人规则：永不打开玩家所选/汽车门；玩家未选中汽车时只剩唯一山羊门可开
    let hostOk: boolean = true;
    for (let pick = 0; pick < 3; pick++) {
      for (let car = 0; car < 3; car++) {
        for (let k = 0; k < 5; k++) {
          const r: number = k / 4.0 - 0.001;
          const o: number = this.hostOpens(car, pick, r);
          if (o < 0 || o > 2 || o === pick || o === car) { hostOk = false; }
          if (pick !== car && o !== this.otherClosed(pick, car)) { hostOk = false; }
        }
      }
    }
    const t2: boolean = hostOk && this.hostOpens(0, 2, 0) === 1 && this.hostOpens(2, 0, 0.99) === 1;
    // t3 另一扇未开的门与最终门
    const t3: boolean = this.otherClosed(0, 2) === 1 && this.otherClosed(1, 0) === 2 && this.otherClosed(2, 1) === 0
      && this.finalDoor(0, 2, false) === 0 && this.finalDoor(0, 2, true) === 1;
    // t4 穷举 9 种等概率 (初选, 汽车)：坚持赢 3 次（1/3），换门赢 6 次（2/3）；换门在初选山羊时必胜
    let stayWins: number = 0;
    let switchWins: number = 0;
    let switchRuleOk: boolean = true;
    for (let pick = 0; pick < 3; pick++) {
      for (let car = 0; car < 3; car++) {
        const o: number = this.hostOpens(car, pick, 0.5);
        if (this.finalDoor(pick, o, false) === car) { stayWins++; }
        if (this.finalDoor(pick, o, true) === car) { switchWins++; }
        if ((pick !== car) !== (this.finalDoor(pick, o, true) === car)) { switchRuleOk = false; }
      }
    }
    const t4: boolean = stayWins === 3 && switchWins === 6 && switchRuleOk;
    // t5 概率讲解 / 推荐
    const t5: boolean = this.winRateText(true) === '2/3' && this.winRateText(false) === '1/3' && this.recommendSwitch();
    // t6 计分与通关边界
    const t6: boolean = this.scoreOf(0) === 0 && this.scoreOf(5) === 50 && this.scoreOf(8) === 80 && this.scoreOf(12) === 120
      && this.isSolved(5, 0) && !this.isSolved(4, 0) && this.isSolved(8, 1) && !this.isSolved(7, 1)
      && this.isSolved(12, 2) && !this.isSolved(11, 2) && !this.isSolved(8, 2) && this.isSolved(10, 0);
    // t7 策略模拟：普通 12 轮、固定选 1 号门、汽车按 round%3 轮转 → 总换门赢 8 次（达标），总坚持赢 4 次（未达标）
    let simSwitch: number = 0;
    let simStay: number = 0;
    for (let r = 0; r < 12; r++) {
      const c: number = r % 3;
      const o: number = this.hostOpens(c, 0, 0.37);
      if (this.finalDoor(0, o, true) === c) { simSwitch++; }
      if (this.finalDoor(0, o, false) === c) { simStay++; }
    }
    const t7: boolean = simSwitch === 8 && simStay === 4 && this.isSolved(simSwitch, 1) && !this.isSolved(simStay, 1);
    // t8 已选中汽车时随机开两扇山羊门之一（r=0 取第一扇、r≈1 取第二扇）；两个开法都是山羊门
    const a0: number = this.hostOpens(1, 1, 0);
    const a1: number = this.hostOpens(1, 1, 0.999);
    const t8: boolean = a0 === 0 && a1 === 2 && this.hostOpens(1, 0, 0.999) === 2 && this.hostOpens(1, 0, 0) === 2
      && this.hostOpens(2, 2, 0) === 0 && this.hostOpens(2, 2, 0.999) === 1;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('MONTYTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private doorFace(d: number): string {
    if (this.phase === 0) { return String(d + 1); }
    if (this.phase === 1) {
      if (d === this.opened) { return '🐐'; }
      return '🚪';
    }
    return d === this.car ? '🚗' : '🐐';
  }

  private doorBg(d: number): string {
    if (this.phase === 0) { return this.theme.surfaceAlt; }
    if (this.phase === 1) {
      if (d === this.opened) { return Palette.amber; }
      if (d === this.pick) { return Palette.violet; }
      return this.theme.surfaceAlt;
    }
    return d === this.car ? Palette.emerald : this.theme.surfaceAlt;
  }

  private doors(): number[] { return [0, 1, 2]; }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // RC751：语言文化背景推广批次1——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC746：奥森反馈「底部小插画构图太丑」——原常驻小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；不参与玩法/判定/计分）。
      // RC729：豆包CLI原生原创水粉插画《三门后的小山羊与红车》。常驻作无字纯装饰，给三扇门和概率添一点童话气；不参与开奖、提示或计分。
        Image(LangCultureBg.art($r('app.media.monty_hall_goats_three_doors_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('三门问题')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG2('轮次 {0} / {1}', this.round, this.rounds)).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text('🏆 ' + TG2('已赢 {0} / {1}', this.wins, this.target)).fontSize(FontSize.sm).fontColor(Palette.emerald).layoutWeight(1)
        Text(TG('提示') + ' ' + String(this.hintsLeft) + ' / ' + String(this.hintsMax)).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(7)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      Row({ space: Space.sm }) {
        ForEach(this.doors(), (d: number) => {
          Button(this.doorFace(d)).fontSize(30).fontWeight(FontWeight.Bold)
            .backgroundColor(this.doorBg(d)).fontColor(this.theme.ink).height(104).layoutWeight(1)
            .enabled(this.phase === 0 && !this.over)
            .onClick(() => { this.chooseDoor(d); })
        }, (d: number) => 'door' + String(d))
      }
      .width('100%')

      if (this.phase === 1 && !this.over) {
        // RC739：全18语phase1运行态实拍，两枚半宽14fp决策钮用默认留白时，11语共16处带门编号的动态译文被省略号截短（右钮紫色为换门，左钮主题浅底为保持）。
        // 保留两行各两枚/等宽/44vp高/原配色与decide处理器，只释放左右内边距并用既有的单行自适应字号（14fp上限、10fp下限）；真实放不下才省略，不改任何译文或逻辑。
        Row({ space: Space.xs }) {
          Button(TG2('保持 {0} 号门', this.pick + 1)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
            .padding({ left: 2, right: 2 })
            .labelStyle({
              minFontSize: 10,
              maxFontSize: FontSize.sm,
              maxLines: 1,
              overflow: TextOverflow.Ellipsis,
              heightAdaptivePolicy: TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST
            })
            .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(44).layoutWeight(1)
            .onClick(() => { this.decide(false); })
          Button(TG2('换到 {0} 号门', this.otherClosed(this.pick, this.opened) + 1)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
            .padding({ left: 2, right: 2 })
            .labelStyle({
              minFontSize: 10,
              maxFontSize: FontSize.sm,
              maxLines: 1,
              overflow: TextOverflow.Ellipsis,
              heightAdaptivePolicy: TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST
            })
            .backgroundColor(Palette.violet).fontColor('#FFFFFF').height(44).layoutWeight(1)
            .onClick(() => { this.decide(true); })
        }
        .width('100%')
      }

      if (this.phase === 2 && !this.over) {
        Button(TG('下一轮')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
          .backgroundColor(Palette.violet).height(44).width('100%')
          .onClick(() => { this.nextRound(); })
      }

      Row({ space: Space.xs }) {
        Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .padding({ left: 2, right: 2 })
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .enabled(!this.over)
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      Text(TG('规则：1 辆汽车、2 只山羊藏在 3 扇门后。主持人知道答案，必会打开一扇你没选的山羊门；之后保持原门或换到另一扇门，达到目标胜场数即通关。换门胜率 2/3，坚持 1/3。'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(5)

    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
    }
    .width('100%').height('100%')
  }
}
