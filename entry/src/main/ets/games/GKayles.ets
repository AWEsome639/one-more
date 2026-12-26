/**
 * 凯尔斯保龄球 / Kayles（#426，数学·组合博弈 / 八进制游戏 octal game 0.77；单排 13 瓶；Sprague–Grundy 精确解）
 *
 * 规则：一排 13 只保龄瓶（位掩码 bit i = 第 i+1 只仍立着，全立 = 8191）。玩家与电脑轮流出手：
 *   每次可倒掉 1 只仍立着的瓶，或倒掉相邻的 2 只仍立着的瓶（中间有空隙不算相邻）。
 *   倒掉最后一只瓶的一方获胜（normal play）；倒完即终局，无和棋。
 * 难度（GameDiff.of('kayles')）：
 *   简单 / 提示 3 / AI 在所有合法出手中随机；
 *   普通 / 提示 2 / AI 贪心「尽量多倒」：有相邻两瓶就倒最靠左的一对，否则倒最靠左的一只；
 *   困难 / 提示 1 / AI 用 Sprague–Grundy 精确最优：每段连续立瓶长度 n 的 SG 值 g[n] = mex{ g[i]^g[n−1−i], g[i]^g[n−2−i] }，
 *   局面 SG = 各连续段 g 的异或和；每次选使对手局面异或和最小的走法（能留 0 必留 0；并列取靠左、单瓶优先于双瓶的确定序）。
 *   公平性：完全信息游戏（双方都看得见哪些瓶立着），aiChoose(tier, mask) 只读公开瓶面与难度，不含随机作弊（仅简单档用 Math.random 选合法手）。
 * 提示：困难最优走法 + 走后局面 SG 异或和与讲解（0 = 必败位留给对手）；仅我方回合可用；每次 −1；用尽复用旧文案。
 * 计分：获胜 100 分，落败 20 分；solved = 玩家倒掉最后一只瓶。
 * 日志：KAYLES_START diff hints；KAYLES_MOVE who=player remove mask nim moves；KAYLES_AI diff remove mask nim moves；KAYLES_HINT remove afterNim hintsLeft；KAYLES_END solved score diff moves remainingPins hintsUsed。
 * 自测：KAYLESTEST t1..t8（见 runSelfTest；g 表/异或、合法走法、困难/普通/简单夹具、SG 递推自洽、三组确定性对局）。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';

@Component
export struct GKayles {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pinsMask: number = 8191;
  @State private turn: number = 0;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private over: boolean = false;
  @State private moves: number = 0;
  @State private msg: string = '';
  @State private tickN: number = 0;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;

  private diff: number = 2;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiSeq: number = 0;
  private gArr: number[] = [0, 1, 2, 3, 1, 4, 3, 2, 1, 4, 2, 6, 4, 1, 2, 7, 1, 4, 3, 2];

  aboutToAppear(): void {
    console.info('LANGBG game=kayles lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('kayles');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('kayles');
    console.info('RULESINTRO game=kayles plays=' + String(ProgressStore.playsOf('kayles')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 纯规则 / SG ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private scoreFor(solved: boolean): number { return solved ? 100 : 20; }

  private popcount(mask: number): number {
    let c: number = 0;
    for (let i = 0; i < 13; i++) { if (((mask >> i) & 1) === 1) { c += 1; } }
    return c;
  }

  private pinsText(mask: number): string {
    const parts: string[] = [];
    for (let i = 0; i < 13; i++) { if (((mask >> i) & 1) === 1) { parts.push(String(i + 1)); } }
    return parts.join('+');
  }

  /** 全部合法出手（返回要拿掉的瓶位掩码）：先 13 种单瓶（升序），再 12 种相邻双瓶（升序） */
  private legalMoves(mask: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < 13; i++) { if (((mask >> i) & 1) === 1) { out.push(1 << i); } }
    for (let i = 0; i < 12; i++) {
      if (((mask >> i) & 1) === 1 && ((mask >> (i + 1)) & 1) === 1) { out.push((1 << i) | (1 << (i + 1))); }
    }
    return out;
  }

  /** 局面的 Sprague–Grundy 值：每一段连续立瓶长度 run 的 g[run] 之异或和 */
  private nimValue(mask: number): number {
    let x: number = 0; let i: number = 0;
    while (i < 13) {
      if (((mask >> i) & 1) === 1) {
        let j: number = i;
        while (j < 13 && ((mask >> j) & 1) === 1) { j += 1; }
        x = x ^ this.gArr[j - i];
        i = j;
      } else { i += 1; }
    }
    return x;
  }

  private lowBitIndex(m: number): number {
    for (let i = 0; i < 13; i++) { if (((m >> i) & 1) === 1) { return i; } }
    return 0;
  }

  /** 困难：最小化对手局面的 SG 值；并列取 key 小者（单瓶 key=位序 i，双瓶 key=100+i） */
  private hardMove(mask: number): number {
    const opts: number[] = this.legalMoves(mask);
    if (opts.length === 0) { return 0; }
    let best: number = opts[0]; let bestNim: number = 999; let bestKey: number = 9999;
    for (let k = 0; k < opts.length; k++) {
      const m: number = opts[k];
      const nm: number = this.nimValue(mask & ~m);
      const idx: number = this.lowBitIndex(m);
      const pc: number = this.popcount(m);
      const key: number = pc === 1 ? idx : 100 + idx;
      if (nm < bestNim || (nm === bestNim && key < bestKey)) { best = m; bestNim = nm; bestKey = key; }
    }
    return best;
  }

  /** 普通：有相邻双瓶就倒最靠左的一对，否则倒最靠左的一只 */
  private normalMove(mask: number): number {
    for (let i = 0; i < 12; i++) {
      if (((mask >> i) & 1) === 1 && ((mask >> (i + 1)) & 1) === 1) { return (1 << i) | (1 << (i + 1)); }
    }
    for (let i = 0; i < 13; i++) { if (((mask >> i) & 1) === 1) { return 1 << i; } }
    return 0;
  }

  private easyMove(mask: number): number {
    const opts: number[] = this.legalMoves(mask);
    if (opts.length === 0) { return 0; }
    let idx: number = Math.floor(Math.random() * opts.length);
    if (idx < 0) { idx = 0; }
    if (idx >= opts.length) { idx = opts.length - 1; }
    return opts[idx];
  }

  private aiChoose(tier: number, mask: number): number {
    if (tier <= 0) { return this.easyMove(mask); }
    if (tier === 1) { return this.normalMove(mask); }
    return this.hardMove(mask);
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.aiSeq += 1;
    this.diff = GameDiff.of('kayles');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.pinsMask = 8191;
    this.turn = 0;
    this.over = false;
    this.moves = 0;
    this.msg = TG('桌上有一排 13 只保龄瓶。你们轮流出手：每次倒掉 1 只，或倒掉相邻的 2 只。谁倒掉最后一只瓶，谁就赢！');
    this.startedAt = Date.now();
    this.tickN += 1;
    console.info('KAYLES_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax));
  }

  private onPlayerPick(removeMask: number): void {
    if (this.over || this.turn !== 0) { return; }
    const opts: number[] = this.legalMoves(this.pinsMask);
    let ok: boolean = false;
    for (let i = 0; i < opts.length; i++) { if (opts[i] === removeMask) { ok = true; } }
    if (!ok) { return; }
    Haptics.tap();
    this.aiSeq += 1;
    this.pinsMask = this.pinsMask & ~removeMask;
    this.moves += 1;
    const nm: number = this.pinsMask;
    console.info('KAYLES_MOVE who=player remove=' + this.pinsText(removeMask) + ' mask=' + String(nm) + ' nim=' + String(this.nimValue(nm)) + ' moves=' + String(this.moves));
    if (nm === 0) { this.finishHand(true); return; }
    this.turn = 1;
    this.msg = TG2('你倒掉了 {0}，还剩 {1} 只瓶。电脑想一想……', this.pinsText(removeMask), this.popcount(nm));
    this.tickN += 1;
    this.scheduleAi(650);
  }

  private scheduleAi(delay: number): void {
    const tk: number = this.aiSeq + 1;
    this.aiSeq = tk;
    setTimeout(() => {
      if (tk === this.aiSeq && !this.over && !this.testing && this.turn === 1) { this.aiAct(); }
    }, delay);
  }

  private aiAct(): void {
    if (this.over || this.turn !== 1) { return; }
    const mv: number = this.aiChoose(this.diff, this.pinsMask);
    if (mv === 0) { this.finishHand(false); return; }
    this.pinsMask = this.pinsMask & ~mv;
    this.moves += 1;
    const nm: number = this.pinsMask;
    console.info('KAYLES_AI diff=' + String(this.diff) + ' remove=' + this.pinsText(mv) + ' mask=' + String(nm) + ' nim=' + String(this.nimValue(nm)) + ' moves=' + String(this.moves));
    if (nm === 0) { this.finishHand(false); return; }
    this.turn = 0;
    this.msg = TG2('电脑倒掉了 {0}，还剩 {1} 只瓶。轮到你。', this.pinsText(mv), this.popcount(nm));
    this.tickN += 1;
  }

  private finishHand(playerWon: boolean): void {
    this.aiSeq += 1;
    this.over = true;
    this.turn = playerWon ? 0 : 1;
    const score: number = this.scoreFor(playerWon);
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    if (playerWon) { this.msg = TG('你倒掉了最后一只瓶，赢了！🎉'); }
    else { this.msg = TG('电脑倒掉了最后一只瓶，电脑赢了，再来一局试试？'); }
    this.tickN += 1;
    console.info('KAYLES_END solved=' + String(playerWon) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' moves=' + String(this.moves) + ' remainingPins=' + String(this.popcount(this.pinsMask)) + ' hintsUsed=' + String(hintsUsed));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'kayles', solved: playerWon, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN += 1;
      return;
    }
    const chosen: number = this.hardMove(this.pinsMask);
    if (chosen === 0) { return; }
    Haptics.tap();
    this.hintsLeft -= 1;
    const after: number = this.nimValue(this.pinsMask & ~chosen);
    let tail: string = '';
    if (after === 0) { tail = TG('很好：你把必败位留给了电脑！'); }
    else { tail = TG('没有留 0 的走法，这是当前最稳的一手。'); }
    this.msg = TG2('提示：倒掉 {0}。之后局面的 Grundy 异或和 = {1}（0 是必败位）。', this.pinsText(chosen), String(after)) + ' ' + tail;
    this.tickN += 1;
    console.info('KAYLES_HINT remove=' + this.pinsText(chosen) + ' afterNim=' + String(after) + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 自测 ─────────

  /** 确定性对局模拟（不依赖状态）：pHard/aHard 分别选困难或普通策略；返回 "moves|afterNimSeq|winner(P/A)" */
  private playOut(pHard: boolean, aHard: boolean): string {
    let m: number = 8191; let turn: number = 0; let moves: number = 0; let seq: string = '';
    for (let k = 0; k < 30 && m !== 0; k++) {
      let mv: number = 0;
      if (turn === 0) { mv = pHard ? this.hardMove(m) : this.normalMove(m); }
      else { mv = aHard ? this.hardMove(m) : this.normalMove(m); }
      if (mv === 0) { break; }
      const nm: number = m & ~mv;
      if (seq.length > 0) { seq += ','; }
      seq += String(this.nimValue(nm));
      m = nm; moves += 1; turn = 1 - turn;
    }
    const winner: string = moves % 2 === 1 ? 'P' : 'A';
    return String(moves) + '|' + seq + '|' + winner;
  }

  private runSelfTest(): void {
    this.testing = true;
    // t1 参数与 SG 表
    const t1: boolean = this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1
      && this.gArr.length >= 20 && this.gArr[0] === 0 && this.gArr[1] === 1 && this.gArr[2] === 2 && this.gArr[3] === 3
      && this.gArr[4] === 1 && this.gArr[12] === 4 && this.gArr[13] === 1 && this.gArr[15] === 7;
    // t2 局面的异或和
    const t2: boolean = this.nimValue(0) === 0 && this.nimValue(1) === 1 && this.nimValue(5) === 0 && this.nimValue(21) === 1
      && this.nimValue(7) === 3 && this.nimValue(119) === 0 && this.nimValue(45) === 2 && this.nimValue(8191) === 1;
    // t3 合法走法
    const fullMoves: number[] = this.legalMoves(8191);
    const m119: number[] = this.legalMoves(119);
    const t3: boolean = fullMoves.length === 25 && this.legalMoves(21).length === 3 && m119.length === 10
      && this.legalMoves(0).length === 0 && fullMoves[0] === 1 && fullMoves[12] === 4096 && fullMoves[13] === 3 && fullMoves[24] === 6144
      && this.legalMoves(21)[0] === 1 && this.legalMoves(21)[2] === 16
      && this.popcount(8191) === 13 && this.pinsText(3) === '1+2' && this.pinsText(8191).split('+').length === 13;
    // t4 困难最优夹具：全开 13 瓶先手留 0 → 倒第 3 只（mask 4）；P 位与 N 位选择
    const hFull: number = this.hardMove(8191);
    const t4: boolean = hFull === 4 && this.nimValue(8191 & ~hFull) === 0
      && this.hardMove(5) === 1 && this.hardMove(119) === 1 && this.hardMove(21) === 1 && this.nimValue(21 & ~1) === 0
      && this.hardMove(0) === 0 && this.nimValue(8191) === 1;
    // t5 普通贪心与简单合法：全开倒 1+2（mask 3，走后 nim 6）；无相邻时倒最左单瓶；随机 40 次都合法
    let easyOk: boolean = true;
    for (let it = 0; it < 40; it++) {
      const e: number = this.easyMove(8191); let has: boolean = false;
      for (let i = 0; i < fullMoves.length; i++) { if (fullMoves[i] === e) { has = true; } }
      if (!has) { easyOk = false; }
    }
    const t5: boolean = this.normalMove(8191) === 3 && this.nimValue(8191 & ~3) === 6
      && this.normalMove(21) === 1 && this.normalMove(5) === 1 && this.normalMove(0) === 0
      && this.aiChoose(2, 8191) === 4 && this.aiChoose(1, 8191) === 3 && easyOk;
    // t6 计分与终点：胜 100 / 负 20；倒完最后一只 = mask 0；SG(0)=0
    const t6: boolean = this.scoreFor(true) === 100 && this.scoreFor(false) === 20 && this.nimValue(0) === 0 && this.legalMoves(0).length === 0;
    // t7 SG 递推自洽：对 n=1..13 用单段的所有合法走法（倒 i 单瓶、倒 i,i+1 双瓶）求 mex，应等于 gArr[n]
    let mexOk: boolean = true;
    for (let n = 1; n <= 13; n++) {
      const seen: boolean[] = [];
      for (let z = 0; z < 64; z++) { seen.push(false); }
      for (let i = 0; i < n; i++) { const v: number = this.gArr[i] ^ this.gArr[n - 1 - i]; if (v < 64) { seen[v] = true; } }
      for (let i = 0; i < n - 1; i++) { const v: number = this.gArr[i] ^ this.gArr[n - 2 - i]; if (v < 64) { seen[v] = true; } }
      let mex: number = 0;
      while (mex < 64 && seen[mex]) { mex += 1; }
      if (mex !== this.gArr[n]) { mexOk = false; }
    }
    const t7: boolean = mexOk;
    // t8 确定性对局夹具（Python 同式先算）：困难vs困难 9 手先手胜；困难vs普通 9 手先手胜；普通vs困难 8 手后手 AI 胜
    const hh: string = this.playOut(true, true);
    const hn: string = this.playOut(true, false);
    const nh: string = this.playOut(false, true);
    const t8: boolean = hh === '9|0,1,0,1,0,1,0,2,0|P' && hn === '9|0,2,0,2,0,2,0,1,0|P' && nh === '8|6,0,7,0,2,0,1,0|A';
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('KAYLESTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private pinIndices(): number[] { return [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]; }

  private isStanding(i: number): boolean { return ((this.pinsMask >> i) & 1) === 1; }

  private fallenCount(): number { return 13 - this.popcount(this.pinsMask); }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC752：语言文化背景推广批次2——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC745：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC727：豆包CLI原生原创水粉插画《紫橙小老鼠推木球与木瓶》。仅已读紧凑态放按钮下作纯装饰；无文字/点击/判定，展开规则时隐藏，不改变玩法/计分/AI/存档。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.kayles_mouse_bowlers_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('凯尔斯保龄球')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG2('已倒 {0} / 13 只', this.fallenCount())).fontSize(FontSize.sm).fontColor(Palette.violet)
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

      Row({ space: 2 }) {
        ForEach(this.pinIndices(), (i: number) => {
          Text(String(i + 1)).fontSize(10).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
            .fontColor(this.isStanding(i) ? '#3A2A00' : this.theme.inkSoft)
            .backgroundColor(this.isStanding(i) ? Palette.amber : this.theme.surfaceAlt)
            .width('7%').height(34).borderRadius(10)
        }, (i: number) => 'pin' + String(i) + '_' + String(this.pinsMask))
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      if (!this.over && this.turn === 0) {
        Text(TG('你的出手（倒 1 只或相邻 2 只）：')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center)
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(this.legalMoves(this.pinsMask), (m: number) => {
            Button(this.pinsText(m)).fontSize(11).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .backgroundColor(Palette.violet).height(34).width('15.5%').margin({ bottom: 3 }).padding({ left: 0, right: 0 })
              .onClick(() => { this.onPlayerPick(m); })
          }, (m: number) => 'mv' + String(m) + '_' + String(this.pinsMask) + '_' + String(this.tickN))
        }
        .width('100%')
      }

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
        Text(TG('规则：13 只保龄瓶排成一排。两人轮流出手——每次倒掉 1 只，或倒相邻的 2 只（中间隔着已倒的瓶就不算相邻）。倒掉最后一只瓶者获胜。困难电脑与提示使用 Sprague–Grundy 值：每一段连续瓶子的 SG 值异或和决定局面；把异或和 0（必败位）留给对手就是最优。获胜得 100 分，落败得 20 分。'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(10)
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
