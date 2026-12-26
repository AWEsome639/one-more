/**
 * 关盒 / Shut the Box（第 410 款，经典骰子·概率·凑数对决）
 *
 * 规则（对决版，闭合）：
 *  · 双方各有 1–9 共 9 张翻开的牌（位掩码 bit i = 数字 i+1，初始 511）。
 *  · 轮流（玩家先）：轮到自己时反复掷两颗骰子（点数和 2–12）；每次掷出后必须从自己仍翻开的牌里选
 *    「一张等于点数和」或「若干张之和等于点数和」的牌合上（翻下）；合上后继续掷骰。
 *  · 若某次掷出的点数没有任何合法组合 ⇒ 爆点（bust）：本人本回合结束，最终剩余点数 = 还翻开的牌的数字和。
 *  · 先合完全部九张牌（掩码 0）者立即获胜（无论对方是否已爆）。
 *  · 双方都爆点：剩余点数和较小者胜；相等为平局。
 *  · 最优策略（单人期望）：E[0]=0；E[mask]=Σ_r P(r)·( 有解 ? min_{sub} E[mask^sub] : openSum(mask) )；P(r) 为 2d6 分布。
 *    基线：E[511]=11.1575、E[255]=7.6237、E[127]=5.5344、E[384]=14.6265、E[256]=8.0000、E[509]=15.8389、E[502]=19.7584。
 *  · AI 三档（只影响选牌；骰子双方都用 Math.random，不共享）：easy 随机合法组合；normal 张数最少、并列取最大牌更大；
 *    hard 选使 E[mask^sub] 最小的组合（EXACT EV）。
 *  · 自测 SHUTTEST t1..t8；日志 SHUTPLAYER / SHUTAI / SHUTEND。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const FULL: number = 511;

@Component
export struct GShutBox {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private openP: number = FULL;
  @State private openA: number = FULL;
  @State private phase: number = 0; // 0=玩家掷骰 1=玩家选牌 2=电脑回合(自动) 3=结束
  @State private d1: number = 0;
  @State private d2: number = 0;
  @State private target: number = 0;
  @State private pending: number = 0;
  @State private hintMask: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private pBusted: boolean = false;
  private pSum: number = 0;
  private lanOppLeft: number = -1;
  private sums: number[] = [];
  private ev: number[] = [];

  aboutToAppear(): void {
    console.info('LANGBG game=shutbox lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.ensureTables();
    this.reset();
    this.startedAt = Date.now();
    // 联机不跑本地自测（自测的 roll/finish 会走联机分支并改写状态）
    if (!LanMatch.isActive()) { setTimeout(() => { this.runSelfTest(); }, 80); }
  }

  onRestart(): void { this.cancelAi(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  // ───────── 纯函数：子集和 / 合法组合 / EV 表 ─────────

  private ensureTables(): void {
    if (this.sums.length === 512) { return; }
    const sums: number[] = [0];
    for (let m = 1; m < 512; m++) {
      const lb: number = m & (-m);
      let idx: number = 0;
      let v: number = lb;
      while (v > 1) { v = v >> 1; idx++; }
      sums.push(sums[m & (m - 1)] + (idx + 1));
    }
    this.sums = sums;
    const p: number[] = [0, 0, 1 / 36, 2 / 36, 3 / 36, 4 / 36, 5 / 36, 6 / 36, 5 / 36, 4 / 36, 3 / 36, 2 / 36, 1 / 36];
    const ev: number[] = [0];
    for (let m = 1; m < 512; m++) {
      let tot: number = 0;
      for (let r = 2; r <= 12; r++) {
        const ch: number[] = this.subsets(m, r);
        if (ch.length > 0) {
          let best: number = Number.MAX_VALUE;
          for (let k = 0; k < ch.length; k++) {
            const v: number = ev[m ^ ch[k]];
            if (v < best) { best = v; }
          }
          tot += p[r] * best;
        } else {
          tot += p[r] * sums[m];
        }
      }
      ev.push(tot);
    }
    this.ev = ev;
  }

  /** mask 中数字和等于 target 的所有非空子集（保持为位掩码） */
  private subsets(mask: number, target: number): number[] {
    const out: number[] = [];
    let sub: number = mask;
    while (sub > 0) {
      if (this.sums[sub] === target) { out.push(sub); }
      sub = (sub - 1) & mask;
    }
    return out;
  }

  private openSum(mask: number): number { return this.sums[mask]; }

  private labelOfSub(sub: number): string {
    const parts: string[] = [];
    for (let i = 0; i < 9; i++) {
      if (((sub >> i) & 1) !== 0) { parts.push(String(i + 1)); }
    }
    return parts.join(' + ');
  }

  private rollDie(): number { return 1 + Math.floor(Math.random() * 6); }

  /** 初始说明：联机时把译文里的「电脑」换成「对手」（运行时替换，无需另建 17 语键） */
  private introMsg(): string {
    const base: string = TG('你先掷骰：两颗骰子点数和就是目标；用你桌上还翻开的牌来合上它（一张等于和，或几张相加等于和）；掷出合不上的点数就爆了，换电脑；先合完九张获胜；双方都爆则比剩余点数和，少者胜，相等平局');
    if (!LanMatch.isActive()) { return base; }
    return base.split(TG('电脑')).join(TG('对手'));
  }

  // ───────── 联机（LAN）── 回合结果协议 ─────────

  /** 联机：把本回合结果发给对手。w＝我合完九张（我获胜）；b<剩余点数和>＝我爆点；双方都收到 b 后各自结算，结果必一致（无额外消息） */
  private sendLanTurn(act: string): void {
    if (!LanMatch.isActive()) { return; }
    if (!LanMatch.myTurn()) { return; }
    console.info('SBNET send=' + act);
    LanMatch.record(act);
  }

  private beginLanMyTurn(): void {
    this.phase = 0;
    this.pending = 0;
    this.hintMask = 0;
    this.d1 = 0;
    this.d2 = 0;
    this.target = 0;
    this.msg = this.introMsg();
    this.tickN++;
  }

  private applyRemote(d: string): void {
    console.info('SBNET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    if (d === 'w') {
      this.finish(false, TG('对手合上了全部九张牌，对手赢了！'), 20);
      return;
    }
    if (!d.startsWith('b')) { return; }
    const v: number = Number.parseInt(d.substring(1), 10);
    if (isNaN(v) || v < 0) { return; }
    this.lanOppLeft = v;
    if (this.phase === 5) {
      // 我已爆点（phase 5）在等对手：现在对手也爆了 ⇒ 比较双方剩余点数和
      this.resolveDuelLan(this.pSum, v);
      return;
    }
    // phase 4（等对手先手的客机）或其它等待态：对手先爆点 ⇒ 轮到我的回合开始
    this.beginLanMyTurn();
  }

  /** 联机都爆点结算（对手措辞） */
  private resolveDuelLan(myLeft: number, oppLeft: number): void {
    if (this.over) { return; }
    if (myLeft < oppLeft) {
      this.finish(true, TG('双方都爆了：你剩') + ' ' + String(myLeft) + ' ' + TG('点，对手剩') + ' ' + String(oppLeft) + ' ' + TG('点，你赢了！'), 100 + (oppLeft - myLeft));
    } else if (oppLeft < myLeft) {
      this.finish(false, TG('双方都爆了：你剩') + ' ' + String(myLeft) + ' ' + TG('点，对手剩') + ' ' + String(oppLeft) + ' ' + TG('点，对手赢了！'), 10);
    } else {
      this.finish(false, TG('平局！双方都剩下') + ' ' + String(oppLeft) + ' ' + TG('点'), 50);
    }
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cancelAi();
    this.ensureTables();
    this.openP = FULL;
    this.openA = FULL;
    this.phase = 0;
    this.d1 = 0;
    this.d2 = 0;
    this.target = 0;
    this.pending = 0;
    this.hintMask = 0;
    this.over = false;
    this.pBusted = false;
    this.pSum = 0;
    this.lanOppLeft = -1;
    if (LanMatch.isActive()) {
      if (LanMatch.myTurn()) {
        this.phase = 0;
        this.msg = this.introMsg();
      } else {
        this.phase = 4;
        this.msg = TG('轮到对手');
      }
      this.tickN++;
      return;
    }
    this.msg = this.introMsg();
    this.tickN++;
  }

  private rollPlayer(): void {
    if (this.over || this.phase !== 0) { return; }
    this.d1 = this.rollDie();
    this.d2 = this.rollDie();
    this.target = this.d1 + this.d2;
    this.pending = 0;
    this.hintMask = 0;
    Haptics.tap();
    const ch: number[] = this.subsets(this.openP, this.target);
    if (ch.length === 0) {
      this.pBusted = true;
      this.pSum = this.openSum(this.openP);
      console.info('SHUTPLAYER roll=' + String(this.target) + ' bust=true left=' + String(this.pSum));
      if (LanMatch.isActive()) {
        this.sendLanTurn('b' + String(this.pSum));
        if (this.lanOppLeft >= 0) {
          this.resolveDuelLan(this.pSum, this.lanOppLeft);
        } else {
          this.phase = 5; // 我已爆点，等待对手回合结果（与 phase 4「等对手先手/行动」区分）
          this.msg = TG('爆了！你剩下') + ' ' + String(this.pSum) + ' ' + TG('点，轮到对手');
          this.tickN++;
        }
        return;
      }
      this.phase = 2;
      this.msg = TG('爆了！你剩下') + ' ' + String(this.pSum) + ' ' + TG('点，轮到电脑');
      this.tickN++;
      this.scheduleAi(850);
      return;
    }
    this.phase = 1;
    this.msg = TG('掷出') + ' ' + String(this.target) + ' ' + TG('：点你桌上翻开的牌来合上（可多选，和要等于点数）');
    this.tickN++;
  }

  private toggleTile(i: number): void {
    if (this.over || this.phase !== 1) { return; }
    const bit: number = 1 << i;
    if ((this.openP & bit) === 0) { return; }
    const np: number = this.pending ^ bit;
    if (this.sums[np] > this.target) {
      this.msg = TG('和超过点数了，换几张吧');
      this.tickN++;
      return;
    }
    this.pending = np;
    this.hintMask = 0;
    Haptics.tap();
    if (this.sums[np] === this.target) {
      this.closePending();
      return;
    }
    this.tickN++;
  }

  private closePending(): void {
    const sub: number = this.pending;
    if (sub === 0 || this.sums[sub] !== this.target) { return; }
    this.openP = this.openP & (~sub);
    this.pending = 0;
    this.hintMask = 0;
    console.info('SHUTPLAYER close=' + this.labelOfSub(sub) + ' roll=' + String(this.target) + ' left=' + String(this.openSum(this.openP)));
    if (this.openP === 0) {
      if (LanMatch.isActive()) { this.sendLanTurn('w'); }
      this.finish(true, TG('你合上了全部九张牌，赢了！'), 100 + this.openSum(this.openA) * 3);
      return;
    }
    this.phase = 0;
    this.msg = TG('合上了') + ' ' + this.labelOfSub(sub) + ' ' + TG('，继续掷骰');
    this.tickN++;
  }

  private hint(): void {
    if (this.over || this.phase !== 1) { return; }
    const pick: number = this.aiPick(this.openP, this.target, 2);
    if (pick === 0) { return; }
    this.hintMask = pick;
    this.msg = TG('提示：合上') + ' ' + this.labelOfSub(pick);
    Haptics.tap();
    this.tickN++;
  }

  private scheduleAi(delay: number): void {
    if (this.testing || this.over || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  /** AI 选牌：diff 0=简单随机；1=中等（张数最少，并列取最大牌更大）；2=困难（EXACT EV 最小） */
  private aiPick(mask: number, target: number, diff: number): number {
    const ch: number[] = this.subsets(mask, target);
    if (ch.length === 0) { return 0; }
    if (diff === 0) { return ch[Math.floor(Math.random() * ch.length)]; }
    if (diff === 1) {
      let best: number = ch[0];
      let bestCnt: number = 10;
      let bestMax: number = -1;
      for (let k = 0; k < ch.length; k++) {
        const s: number = ch[k];
        let cnt: number = 0;
        let mx: number = 0;
        for (let i = 0; i < 9; i++) {
          if (((s >> i) & 1) !== 0) { cnt++; mx = i + 1; }
        }
        if (cnt < bestCnt || (cnt === bestCnt && mx > bestMax)) { best = s; bestCnt = cnt; bestMax = mx; }
      }
      return best;
    }
    let best: number = ch[0];
    let bestV: number = this.ev[mask ^ best];
    for (let k = 1; k < ch.length; k++) {
      const v: number = this.ev[mask ^ ch[k]];
      if (v < bestV) { best = ch[k]; bestV = v; }
    }
    return best;
  }

  private aiStep(): void {
    if (this.over || this.phase !== 2) { return; }
    const diff: number = GameDiff.of('shutbox');
    this.d1 = this.rollDie();
    this.d2 = this.rollDie();
    this.target = this.d1 + this.d2;
    this.pending = 0;
    this.hintMask = 0;
    Haptics.tap();
    const ch: number[] = this.subsets(this.openA, this.target);
    if (ch.length === 0) {
      const aSum: number = this.openSum(this.openA);
      console.info('SHUTAI diff=' + String(diff) + ' roll=' + String(this.target) + ' bust=true left=' + String(aSum));
      this.resolveDuel(aSum);
      return;
    }
    const pick: number = this.aiPick(this.openA, this.target, diff);
    this.openA = this.openA & (~pick);
    const left: number = this.openSum(this.openA);
    let evTxt: string = '-';
    if (diff === 2) { evTxt = this.ev[left].toFixed(3); }
    console.info('SHUTAI diff=' + String(diff) + ' roll=' + String(this.target) + ' pick=' + this.labelOfSub(pick)
      + ' left=' + String(left) + ' evNext=' + evTxt);
    if (this.openA === 0) {
      this.finish(false, TG('电脑合上了全部九张牌，电脑赢了！'), 20);
      return;
    }
    this.msg = TG('电脑合上了') + ' ' + this.labelOfSub(pick) + ' ' + TG('，继续…');
    this.tickN++;
    this.scheduleAi(650);
  }

  /** 双方都爆点后比较剩余点数和（调用前 pBusted=true 且 AI 已爆） */
  private resolveDuel(aSum: number): void {
    if (this.over) { return; }
    if (this.pSum < aSum) {
      this.finish(true, TG('双方都爆了：你剩') + ' ' + String(this.pSum) + ' ' + TG('点，电脑剩') + ' ' + String(aSum) + ' ' + TG('点，你赢了！'),
        100 + (aSum - this.pSum));
    } else if (aSum < this.pSum) {
      this.finish(false, TG('双方都爆了：你剩') + ' ' + String(this.pSum) + ' ' + TG('点，电脑剩') + ' ' + String(aSum) + ' ' + TG('点，电脑赢了！'), 10);
    } else {
      this.finish(false, TG('平局！双方都剩下') + ' ' + String(aSum) + ' ' + TG('点'), 50);
    }
  }

  private finish(solved: boolean, msg: string, score: number): void {
    if (this.over) { return; }
    this.over = true;
    this.phase = 3;
    this.cancelAi();
    this.msg = msg;
    this.tickN++;
    if (this.testing) { return; }
    console.info('SHUTEND solved=' + String(solved) + ' p=' + String(this.openSum(this.openP)) + ' a=' + String(this.openSum(this.openA))
      + ' pBusted=' + String(this.pBusted) + ' score=' + String(score));
    LanRace.noteDone();
    const res: GameResult = { gameId: 'shutbox', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  // ───────── 自测 ─────────

  private has(arr: number[], v: number): boolean {
    for (let i = 0; i < arr.length; i++) { if (arr[i] === v) { return true; } }
    return false;
  }

  private runSelfTest(): void {
    if (LanMatch.isActive()) { return; }
    this.testing = true;
    this.ensureTables();
    const S: number[] = this.sums;
    const E: number[] = this.ev;
    // t1 子集和枚举（mask {1,2,3}=7）：target3→{3},{1,2}；target2→{2}；target4→{1,3}；target6→{1,2,3}
    const c3: number[] = this.subsets(7, 3);
    const t1: boolean = c3.length === 2 && this.has(c3, 3) && this.has(c3, 4)
      && this.subsets(7, 2).length === 1 && this.subsets(7, 2)[0] === 2
      && this.subsets(7, 4).length === 1 && this.subsets(7, 4)[0] === 5
      && this.subsets(7, 6).length === 1 && this.subsets(7, 6)[0] === 7;
    // t2 满牌 511：掷 7 → 5 种组合（64/33/18/12/11）；掷 2 → 仅 {2}=2；掷 12 → 12 种且含 {3,9}=260
    const c7: number[] = this.subsets(FULL, 7);
    const c12: number[] = this.subsets(FULL, 12);
    const t2: boolean = c7.length === 5 && this.has(c7, 64) && this.has(c7, 33) && this.has(c7, 18) && this.has(c7, 12) && this.has(c7, 11)
      && this.subsets(FULL, 2).length === 1 && this.subsets(FULL, 2)[0] === 2
      && c12.length === 12 && this.has(c12, 260);
    // t3 数字和与合牌：S[511]=45、S[7]=6、S[260]=12；合上 {1,2,4}（掩码 11，和 7）→ S[mask]=38
    const m3: number = FULL & (~11);
    const t3: boolean = S[0] === 0 && S[7] === 6 && S[FULL] === 45 && S[260] === 12
      && S[m3] === S[FULL] - S[11] && S[m3] === 38;
    // t4 EV 基线（Python 独立复算）
    const t4: boolean = E[0] === 0 && Math.abs(E[FULL] - 11.1575) < 0.001 && Math.abs(E[255] - 7.6237) < 0.001
      && Math.abs(E[127] - 5.5344) < 0.001 && Math.abs(E[384] - 14.6265) < 0.001 && Math.abs(E[256] - 8.0) < 0.001
      && Math.abs(E[509] - 15.8389) < 0.001 && Math.abs(E[502] - 19.7584) < 0.001;
    // t5 困难档选择：满牌 roll7→{7}=64（ev 10.8250 最小）；roll6→{6}=32；roll12→{3,9}=260；roll2→{2}=2
    const h7: number = this.aiPick(FULL, 7, 2);
    const h6: number = this.aiPick(FULL, 6, 2);
    const h12: number = this.aiPick(FULL, 12, 2);
    const t5: boolean = h7 === 64 && h6 === 32 && h12 === 260 && this.aiPick(FULL, 2, 2) === 2
      && this.has(c7, h7) && this.has(c12, h12)
      && Math.abs(E[FULL ^ h7] - 10.8250) < 0.001 && Math.abs(E[FULL ^ h12] - 9.9362) < 0.001;
    // t6 中等/简单：normal 选张数最少、并列取最大牌更大（roll7→7=64；roll12→{3,9}=260）；easy 恒为合法组合
    let easyOk: boolean = true;
    for (let k = 0; k < 24; k++) {
      if (!this.has(c7, this.aiPick(FULL, 7, 0))) { easyOk = false; }
    }
    const t6: boolean = this.aiPick(FULL, 7, 1) === 64 && this.aiPick(FULL, 12, 1) === 260 && this.aiPick(FULL, 2, 1) === 2 && easyOk;
    // t7 玩家合完获胜：仅剩 {2}（掩码 2），掷 2 选 2 → 结束且文案为胜利
    this.reset();
    this.openP = 2;
    this.phase = 1;
    this.target = 2;
    this.pending = 2;
    this.closePending();
    const t7: boolean = this.over && this.openP === 0 && this.msg === TG('你合上了全部九张牌，赢了！');
    // t8 双方爆点比较：3 < 8 玩家胜；10 > 4 电脑胜；5 = 5 平局
    this.reset(); this.pBusted = true; this.pSum = 3; this.openA = 16;
    this.resolveDuel(8);
    const w1: boolean = this.over && this.msg === TG('双方都爆了：你剩') + ' 3 ' + TG('点，电脑剩') + ' 8 ' + TG('点，你赢了！');
    this.reset(); this.pBusted = true; this.pSum = 10; this.openA = 32;
    this.resolveDuel(4);
    const w2: boolean = this.over && this.msg === TG('双方都爆了：你剩') + ' 10 ' + TG('点，电脑剩') + ' 4 ' + TG('点，电脑赢了！');
    this.reset(); this.pBusted = true; this.pSum = 5; this.openA = 16;
    this.resolveDuel(5);
    const w3: boolean = this.over && this.msg === TG('平局！双方都剩下') + ' 5 ' + TG('点');
    const t8: boolean = w1 && w2 && w3;

    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('SHUTTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8)
      + ' ev511=' + E[FULL].toFixed(4) + ' ev255=' + E[255].toFixed(4));
  }

  // ───────── 界面 ─────────

  private idx(): number[] { return [0, 1, 2, 3, 4, 5, 6, 7, 8]; }

  private tileW(): number {
    const avail: number = Bp.width - 72;
    let w: number = Math.floor((avail - 8 * Space.xxs) / 9);
    if (w > 36) { w = 36; }
    if (w < 24) { w = 24; }
    return w;
  }

  private isOpenP(i: number): boolean { return ((this.openP >> i) & 1) !== 0; }
  private isOpenA(i: number): boolean { return ((this.openA >> i) & 1) !== 0; }
  private isPending(i: number): boolean { return ((this.pending >> i) & 1) !== 0; }
  private isHint(i: number): boolean { return ((this.hintMask >> i) & 1) !== 0; }

  private pTileBg(i: number): string {
    if (!this.isOpenP(i)) { return Skin.surfaceBg(this.theme.surfaceAlt); }
    return this.isPending(i) ? Palette.violet : Palette.amber;
  }

  private pTileFg(i: number): string {
    return this.isOpenP(i) ? '#FFFFFF' : this.theme.inkSoft;
  }

  private pTileBorder(i: number): string {
    return this.isHint(i) ? Palette.primary : this.theme.surfaceAlt;
  }

  private aTileBg(i: number): string {
    return this.isOpenA(i) ? Palette.emerald : Skin.surfaceBg(this.theme.surfaceAlt);
  }

  private aTileFg(i: number): string {
    return this.isOpenA(i) ? '#FFFFFF' : this.theme.inkSoft;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // RC751：语言文化背景推广批次1——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC746：奥森反馈「底部小插画构图太丑」——原常驻小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；不参与玩法/判定/计分）。
      // RC729：豆包CLI原生原创水粉插画《小刺猬的两颗骰子与翻片木盒》。常驻操作区下方作无字纯装饰；不参与掷骰、翻盒或判定。
        Image(LangCultureBg.art($r('app.media.shutbox_hedgehogs_dice_box_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      Column({ space: Space.xs }) {
      Text(TG('关盒')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).width('100%')

      Text(TG('剩余点数和') + '  ' + TG('你') + ' ' + String(this.openSum(this.openP)) + ' · '
        + (LanMatch.isActive() ? (TG('对手') + ' ' + (this.lanOppLeft >= 0 ? String(this.lanOppLeft) : '…')) : (TG('电脑') + ' ' + String(this.openSum(this.openA)))))
        .fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(8)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')

      Row({ space: Space.xs }) {
        Text(this.d1 > 0 ? String(this.d1) : '·').fontSize(FontSize.lg).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
          .width(38).height(38).borderRadius(Radius.sm).backgroundColor(this.phase === 2 ? Palette.emerald : Palette.violet)
          .fontColor('#FFFFFF')
        Text(this.d2 > 0 ? String(this.d2) : '·').fontSize(FontSize.lg).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
          .width(38).height(38).borderRadius(Radius.sm).backgroundColor(this.phase === 2 ? Palette.emerald : Palette.violet)
          .fontColor('#FFFFFF')
        Text(TG('目标和') + ' ' + (this.target > 0 ? String(this.target) : '—')).fontSize(FontSize.sm).fontColor(this.theme.ink).margin({ left: Space.xs })
        Text(this.phase === 1 ? (TG('已选') + ' ' + String(this.openSum(this.pending)) + ' / ' + String(this.target)) : '')
          .fontSize(FontSize.sm).fontColor(Palette.primary)
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Text(TG('你的牌')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%')
      Row({ space: Space.xxs }) {
        ForEach(this.idx(), (i: number) => {
          Text(String(i + 1)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
            .fontColor(this.pTileFg(i)).width(this.tileW()).height(this.tileW()).borderRadius(Radius.sm)
            .backgroundColor(this.pTileBg(i))
            .border({ width: 2, color: this.pTileBorder(i) })
            .onClick(() => { this.toggleTile(i); })
        }, (i: number) => 'pt' + String(i))
      }
      .width('100%').justifyContent(FlexAlign.Center)

      if (!LanMatch.isActive()) {
        Text(TG('电脑的牌')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%')
        Row({ space: Space.xxs }) {
          ForEach(this.idx(), (i: number) => {
            Text(String(i + 1)).fontSize(FontSize.micro).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
              .fontColor(this.aTileFg(i)).width(this.tileW()).height(22).borderRadius(Radius.xs)
              .backgroundColor(this.aTileBg(i))
          }, (i: number) => 'at' + String(i))
        }
        .width('100%').justifyContent(FlexAlign.Center)
      }

      // RC733：全18语实拍发现等权三按钮仅92vp宽时，日/韩/法/西/葡/俄/意/越/印尼/荷/波等投骰、俄/意/波提示、8语重开被省略号截短。保留同一行与38vp高度，改为按译文长度分配权重的三列，并统一xs字号/左右2vp内边距；不改文案、颜色、可用条件或操作。
      Row({ space: Space.xxs }) {
        Button(TG('掷骰')).fontSize(FontSize.xs).padding({ left: 2, right: 2 })
          .backgroundColor(Palette.violet).fontColor('#FFFFFF').height(38).layoutWeight(1.15)
          .enabled(this.phase === 0 && !this.over)
          .onClick(() => { Haptics.tap(); this.rollPlayer(); })
        Button(TG('提示')).fontSize(FontSize.xs).padding({ left: 2, right: 2 })
          .backgroundColor(Palette.violet).fontColor('#FFFFFF').height(38).layoutWeight(1)
          .enabled(this.phase === 1 && !this.over)
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.xs).padding({ left: 2, right: 2 })
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1.05)
          .onClick(() => { Haptics.tap(); if (LanMatch.isActive()) { LanMatch.requestRestart(); } this.reset(); })
      }
      .width('100%')

      Text(TG('规则：先合完 1–9 九张者胜；都爆点比剩余点数和，少者胜'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(3)

    }
    .width('100%')
    // RC733：外层页头已提供20vp侧边距；本页左右再叠16vp会把操作行压到288vp，长译文没有足够宽度。本页内边距收为2vp，仅让内容/按钮行更宽；顶部间距不变。
    .padding({ left: Space.xxs, right: Space.xxs, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
    }
    .width('100%').height('100%')
  }
}
