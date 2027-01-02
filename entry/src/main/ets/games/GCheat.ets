/**
 * #461 吹牛牌 Cheat（I Doubt It 快节奏版，原创 ArkTS 实现，第 112 轮 RC825 新增）
 *
 * 规则来源与边界（英文维基 Cheat (game) / Pagat『Cheat / I Doubt It』；本作口径 = 经典吹牛牌的「每手一张」快节奏版本）：
 *   · 4 人牌局：你 + 3 个电脑，标准 52 张牌全部发完，每人 13 张；你先出牌。
 *   · 叫牌点数按 A → 2 → 3 → … → 10 → J → Q → K → A 循环：开局第一手叫 A，之后每出一次牌，点数前进一位。
 *   · 轮到你时，从手牌点 1 张、再点「出牌」暗盖出去，并叫当前点数；可以照实出（手里正好有这张点数），也可以吹牛。
 *   · 在你出牌之前，若桌上有牌，也可以改点「质疑」翻开上一张核对：
 *       - 上一张与叫的点数不符 → 质疑成立：出牌的人收走桌上全部牌；
 *       - 上一张正是叫的点数   → 质疑失败：质疑的人收走桌上全部牌；
 *     质疑后由被质疑者的下家接着出牌，叫下一个点数（Pagat 轮转口径），桌上牌清空。
 *   · 谁先出完手牌立即获胜（最后一手不可质疑，出完即胜）。
 *   · 连续 100 手（每出一张牌或每质疑一次算一手）仍无人出完：手牌最少者获胜，并列最少判和。
 *   · 计分：胜 = max(20, 100 − 5×提示次数)，负或和 = 20；提示次数：简单 3 / 普通 2 / 困难 1。
 *   · AI 三档（只用公开信息 + 自己的手牌，不偷看别人的手牌；难度 = 质疑阈值 + 吹牛选牌策略；RC828 重标定）：
 *       - 简单 diff<=0：有叫的点数就照实出，没有就随机吹一张；质疑阈值 0.10（只在自己拿走 3~4 张同点数、几乎可以确定对方造假时才质疑）。
 *       - 普通 diff=1：被迫吹牛时优先打掉自己重复点数的牌；质疑阈值 0.16。
 *       - 困难 diff=2：未来轮次感知吹牌——优先打掉重复点数；其余牌里打「距离自己下次能如实叫牌最远」的那张：k = ((q − claim) × 10) mod 13（0 记 13；4 人局里自己每轮叫牌点数 +4，而 4⁻¹ ≡ 10 mod 13，k 越大越晚才轮到这个点数）；质疑阈值 0.20。并对曾被翻出假牌的玩家加重怀疑。
 *     RC828 离线 4 席轮转对照（特殊席位均衡基线 25%）：普通 31.7% / 困难 34.2% / 困难对普通 34.2%；纯策略池真话出牌率：随机 58.9% → 重复优先 65.7% → 未来轮次感知 69.9%。
 *     质疑概率 p = 被质疑者（出牌前手牌数 H）手里至少有一张所叫点数的概率 = 1 − C(U-remain, H)/C(U, H)，
 *     U = 52 − 自己手牌数，remain = 4 − 自己手里该点数张数；只依赖自己的手牌与公开手牌数/公开翻牌记录。
 *   · RC829 可拖动难度条：页内 Slider（0..100，步长 5，默认 50，持久化 prefs `cheatLevel`）。连续映射：质疑阈值 thr = 0.08 + 0.0016 × L（0→0.08 / 50→0.16 / 75→0.20 / 100→0.24）；吹牛选牌策略 L<34 随机 / L<67 重复优先 / 其余 未来轮次感知；提示数 L<34→3 / L<67→2 / 其余→1。拖动即写 ProgressStore.setCheatLevel + setDiff(最近档)；reset 时若页头三档被改或 `--ps diff` 强制则按最近档同步（简单 15 / 普通 50 / 困难 85）。日志 CHEAT_LEVEL；自测 22 项（lvlthr / lvlpol / lvlchoose / lvldoubt）。
 *   · 日志：CHEAT_START / CHEAT_PLAY / CHEAT_AI_DOUBT / CHEAT_AI_CHOOSE / CHEAT_DOUBT / CHEAT_HINT / CHEAT_LEVEL / CHEAT_END / CHEATTEST。
 *   · 自测：CHEATTEST（18 项：牌面映射 / 概率单调 / 三档阈值边界 ×3 / 历史修正 / 照实选牌 / 吹牛选牌 / 选牌确定性 / 未来轮次感知选牌 / 手牌最少 / 三档整局模拟 / 18 局种子扫描）。
 */
import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';
import { ProgressStore } from '../core/ProgressStore';
import { howToOf, HowTo } from '../core/GameHowTo';
import { toTrad } from '../core/I18n';

const CH_PLAYERS: number = 4;
const CH_DRAW: number = 100;
const CH_RANK_CH: string[] = ['A', '2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K'];
const CH_SUIT_CH: string[] = ['♠', '♥', '♦', '♣'];

interface ChSimResult { winner: number; reason: string; plays: number; }

function chRank(c: number): number { return Math.floor(c / 4); }
function chSuit(c: number): number { return c % 4; }
function chNextRank(r: number): number { return r >= 12 ? 0 : r + 1; }
function chNextSeat(s: number): number { return s >= CH_PLAYERS - 1 ? 0 : s + 1; }

/** 手牌最少者：唯一最少返回座位号，并列最少返回 -1 */
function chFewest(counts: number[]): number {
  let best: number = 999;
  let who: number = -1;
  let ties: number = 0;
  for (let i = 0; i < counts.length; i++) {
    if (counts[i] < best) { best = counts[i]; who = i; ties = 1; }
    else if (counts[i] === best) { ties = ties + 1; }
  }
  return ties === 1 ? who : -1;
}

/** 质疑成功率模型（只用自己的手牌与公开信息）：被质疑者出牌前有 H 张手牌，剩余 remain 张所叫点数散落在 U 张未知牌里 */
function chDoubtProb(myHand: number[], lastRank: number, lastN: number, accusedAfter: number, bLast: number, tLast: number): number {
  let mine: number = 0;
  for (let i = 0; i < myHand.length; i++) {
    if (chRank(myHand[i]) === lastRank) { mine = mine + 1; }
  }
  const remain: number = 4 - mine;
  if (remain < lastN) { return 0; }
  const before: number = accusedAfter + lastN;
  const U: number = 52 - myHand.length;
  if (U <= 0 || before <= 0) { return 0; }
  const h: number = before > U ? U : before;
  let none: number = 1;
  for (let i = 0; i < h; i++) {
    const left: number = U - remain - i;
    if (left <= 0) { none = 0; break; }
    none = none * left / (U - i);
  }
  let p: number = 1 - none;
  if (p < 0) { p = 0; }
  if (bLast > tLast) { p = p * 0.72; }
  else if (tLast >= 2 && bLast === 0) { p = p * 1.12; if (p > 1) { p = 1; } }
  return p;
}

/** RC828 重标定：按离线实测校准（p<0.10 时真话率 2%、p∈[0.10,0.20)≈47%、p∈[0.20,0.30)≈59%）后取 0.10 / 0.16 / 0.20 */
function chDoubtThreshold(diff: number): number {
  if (diff <= 0) { return 0.10; }
  if (diff === 1) { return 0.16; }
  return 0.20;
}

/** AI 是否质疑上一手（只读自己的手牌、上一手点数/张数、被质疑者公开手牌数、其公开被翻牌记录、难度） */
function chAiDoubt(myHand: number[], lastRank: number, lastN: number, accusedAfter: number, bLast: number, tLast: number, diff: number): boolean {
  const p: number = chDoubtProb(myHand, lastRank, lastN, accusedAfter, bLast, tLast);
  return p < chDoubtThreshold(diff);
}

/** AI 出牌：手里有叫的点数就照实出；否则吹一张（普通/困难优先打掉重复点数的牌） */
function chAiChoose(myHand: number[], claim: number, diff: number, salt: number): number {
  const n: number = myHand.length;
  if (n <= 0) { return -1; }
  for (let i = 0; i < n; i++) {
    if (chRank(myHand[i]) === claim) { return i; }
  }
  const s: number = salt < 0 ? -salt : salt;
  if (diff <= 0) { return s % n; }
  const cnt: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
  for (let i = 0; i < n; i++) { cnt[chRank(myHand[i])] = cnt[chRank(myHand[i])] + 1; }
  if (diff === 1) {
    const dup: number[] = [];
    for (let i = 0; i < n; i++) {
      if (cnt[chRank(myHand[i])] >= 2) { dup.push(i); }
    }
    if (dup.length > 0) { return dup[s % dup.length]; }
    return s % n;
  }
  // 困难档：未来轮次感知——重复牌优先（1000），否则选距离自己下次如实叫牌最远的点数（k 越大越晚）
  const best: number[] = [];
  let bestSc: number = -1000000;
  for (let i = 0; i < n; i++) {
    const q: number = chRank(myHand[i]);
    let k: number = ((q - claim) * 10) % 13;
    if (k <= 0) { k = k + 13; }
    const sc: number = (cnt[q] >= 2 ? 1000 : 0) + k;
    if (sc > bestSc) { bestSc = sc; best.length = 0; best.push(i); }
    else if (sc === bestSc) { best.push(i); }
  }
  return best[s % best.length];
}

/** RC829：连续难度条夹取到 0..100 并取整 */
function chLevelClamp(lv: number): number {
  if (lv < 0) { return 0; }
  if (lv > 100) { return 100; }
  return Math.round(lv);
}

/** RC829：连续阈值 thr = 0.08 + 0.0016 × L（0→0.08 / 50→0.16 / 75→0.20 / 100→0.24）；保留 4 位小数避免浮点误差 */
function chLevelThreshold(lv: number): number {
  const L: number = chLevelClamp(lv);
  return Math.round((0.08 + 0.0016 * L) * 10000) / 10000;
}

/** RC829：吹牛选牌策略分段：L<34 随机(0) / L<67 重复优先(1) / 其余 未来轮次感知(2)；同时作为页头三档的最近档位 */
function chLevelPolicy(lv: number): number {
  const L: number = chLevelClamp(lv);
  if (L < 34) { return 0; }
  if (L < 67) { return 1; }
  return 2;
}

/** RC829：提示次数分段：L<34→3 / L<67→2 / 其余→1（默认 50 → 2 次） */
function chLevelHints(lv: number): number {
  const L: number = chLevelClamp(lv);
  if (L < 34) { return 3; }
  if (L < 67) { return 2; }
  return 1;
}

/** RC829：按连续难度条质疑（p < chLevelThreshold(L)） */
function chAiDoubtLvl(myHand: number[], lastRank: number, lastN: number, accusedAfter: number, bLast: number, tLast: number, level: number): boolean {
  const p: number = chDoubtProb(myHand, lastRank, lastN, accusedAfter, bLast, tLast);
  return p < chLevelThreshold(level);
}

/** RC829：按连续难度条选牌（有叫的点数照实出；否则按策略 随机 / 重复优先 / 未来轮次感知） */
function chAiChooseLvl(myHand: number[], claim: number, level: number, salt: number): number {
  const n: number = myHand.length;
  if (n <= 0) { return -1; }
  for (let i = 0; i < n; i++) {
    if (chRank(myHand[i]) === claim) { return i; }
  }
  const s: number = salt < 0 ? -salt : salt;
  const pol: number = chLevelPolicy(level);
  if (pol === 0) { return s % n; }
  const cnt: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
  for (let i = 0; i < n; i++) { cnt[chRank(myHand[i])] = cnt[chRank(myHand[i])] + 1; }
  if (pol === 1) {
    const dup: number[] = [];
    for (let i = 0; i < n; i++) {
      if (cnt[chRank(myHand[i])] >= 2) { dup.push(i); }
    }
    if (dup.length > 0) { return dup[s % dup.length]; }
    return s % n;
  }
  const best: number[] = [];
  let bestSc: number = -1000000;
  for (let i = 0; i < n; i++) {
    const q: number = chRank(myHand[i]);
    let k: number = ((q - claim) * 10) % 13;
    if (k <= 0) { k = k + 13; }
    const sc: number = (cnt[q] >= 2 ? 1000 : 0) + k;
    if (sc > bestSc) { bestSc = sc; best.length = 0; best.push(i); }
    else if (sc === bestSc) { best.push(i); }
  }
  return best[s % best.length];
}

/** 纯函数整局模拟（自测用：规则流 + 三档 AI 都能跑到终局） */
function chSimGame(diffs: number[], seed: number): ChSimResult {
  const deck: number[] = [];
  for (let i = 0; i < 52; i++) { deck.push(i); }
  let st: number = (seed * 16807) % 2147483647;
  if (st <= 0) { st = 12345; }
  for (let i = 51; i > 0; i--) {
    st = (st * 16807) % 2147483647;
    const j: number = st % (i + 1);
    const t: number = deck[i];
    deck[i] = deck[j];
    deck[j] = t;
  }
  const hands: number[][] = [[], [], [], []];
  for (let i = 0; i < 52; i++) { hands[i % 4].push(deck[i]); }
  const pile: number[] = [];
  const bluffs: number[] = [0, 0, 0, 0];
  const truths: number[] = [0, 0, 0, 0];
  let claim: number = 0;
  let turn: number = 0;
  let plays: number = 0;
  let lastBy: number = -1;
  let lastRank: number = 0;
  let lastCard: number = -1;
  let salt: number = seed + 5;
  let guard: number = 0;
  while (guard < 3000) {
    guard = guard + 1;
    const seat: number = turn;
    salt = (salt * 16807) % 2147483647;
    if (pile.length > 0 && lastBy >= 0 && lastBy !== seat) {
      if (chAiDoubt(hands[seat].slice(), lastRank, 1, hands[lastBy].length, bluffs[lastBy], truths[lastBy], diffs[seat])) {
        const lied: boolean = chRank(lastCard) !== lastRank;
        if (lied) { bluffs[lastBy] = bluffs[lastBy] + 1; } else { truths[lastBy] = truths[lastBy] + 1; }
        const taker: number = lied ? lastBy : seat;
        for (let k = 0; k < pile.length; k++) { hands[taker].push(pile[k]); }
        pile.splice(0, pile.length);
        plays = plays + 1;
        if (plays >= CH_DRAW) {
          const cts: number[] = [hands[0].length, hands[1].length, hands[2].length, hands[3].length];
          const w: number = chFewest(cts);
          return { winner: w, reason: w >= 0 ? 'fewest' : 'draw', plays: plays };
        }
        claim = chNextRank(lastRank);
        turn = chNextSeat(lastBy);
        lastBy = -1;
        continue;
      }
    }
    const idx: number = chAiChoose(hands[seat].slice(), claim, diffs[seat], salt);
    if (idx < 0) { return { winner: -1, reason: 'stuck', plays: plays }; }
    const card: number = hands[seat][idx];
    hands[seat].splice(idx, 1);
    pile.push(card);
    lastCard = card;
    lastBy = seat;
    lastRank = claim;
    claim = chNextRank(claim);
    plays = plays + 1;
    if (hands[seat].length === 0) { return { winner: seat, reason: 'out', plays: plays }; }
    if (plays >= CH_DRAW) {
      const cts: number[] = [hands[0].length, hands[1].length, hands[2].length, hands[3].length];
      const w: number = chFewest(cts);
      return { winner: w, reason: w >= 0 ? 'fewest' : 'draw', plays: plays };
    }
    turn = chNextSeat(seat);
  }
  return { winner: -1, reason: 'guard', plays: plays };
}

@Component
export struct GCheat {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  @StorageProp('lang') langCode: string = 'zh';
  onFinish: (r: GameResult) => void = () => {};

  @State private hands: number[][] = [[], [], [], []];
  @State private pileN: number = 0;
  @State private lastBy: number = -1;
  @State private lastN: number = 0;
  @State private lastRank: number = 0;
  @State private claim: number = 0;
  @State private turn: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private sel: number = -1;
  @State private reveal: number[] = [];
  @State private revealLie: boolean = false;
  @State private revealOpen: boolean = false;
  @State private hintsLeft: number = 2;
  @State private hintsUsed: number = 0;
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;
  @State private playsN: number = 0;
  @State private level: number = 50;

  private diff: number = 1;
  private pile: number[] = [];
  private lastCards: number[] = [];
  private bluffs: number[] = [0, 0, 0, 0];
  private truths: number[] = [0, 0, 0, 0];
  private rngS: number = 1;
  private aiSalt: number = 1;
  private aiTimer: number = -1;
  private playsTotal: number = 0;
  private startedAt: number = 0;
  private testing: boolean = false;

  aboutToAppear(): void {
    this.runSelfTest();
    this.reset();
  }

  aboutToDisappear(): void {
    this.clearTimer();
  }

  onRestart(): void {
    this.reset();
  }

  private clearTimer(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private nextRand(): number {
    this.rngS = (this.rngS * 16807) % 2147483647;
    return this.rngS;
  }

  private reset(): void {
    this.clearTimer();
    LanRace.noteStart();
    const savedLv: number = this.loadLevel();
    const rawTier: number = GameDiff.of('cheat');
    if (GameDiff.forced() !== '' || rawTier !== chLevelPolicy(savedLv)) {
      this.level = rawTier <= 0 ? 15 : (rawTier === 1 ? 50 : 85);
      ProgressStore.setCheatLevel(this.level);
    } else {
      this.level = savedLv;
    }
    this.diff = rawTier;
    this.hintsLeft = chLevelHints(this.level);
    this.hintsUsed = 0;
    this.playsTotal = 0;
    this.playsN = 0;
    this.bluffs = [0, 0, 0, 0];
    this.truths = [0, 0, 0, 0];
    this.aiSalt = (Date.now() % 100000) + 1;
    this.startedAt = Date.now();
    this.pile = [];
    this.lastCards = [];
    this.pileN = 0;
    this.lastBy = -1;
    this.lastN = 0;
    this.lastRank = 0;
    this.claim = 0;
    this.turn = 0;
    this.over = false;
    this.sel = -1;
    this.reveal = [];
    this.revealLie = false;
    this.revealOpen = false;
    this.showHelp = false;
    const deck: number[] = [];
    for (let i = 0; i < 52; i++) { deck.push(i); }
    this.rngS = (Date.now() % 2000000000) + 17;
    for (let i = 51; i > 0; i--) {
      const j: number = this.nextRand() % (i + 1);
      const t: number = deck[i];
      deck[i] = deck[j];
      deck[j] = t;
    }
    const hs: number[][] = [[], [], [], []];
    for (let i = 0; i < 52; i++) { hs[i % 4].push(deck[i]); }
    for (let i = 0; i < 4; i++) { hs[i].sort((a: number, b: number): number => a - b); }
    this.hands = hs;
    this.msg = TG('轮到你出牌：点一张牌选中，再点「出牌」。');
    this.tickN = this.tickN + 1;
    console.info('CHEAT_START diff=' + String(this.diff) + ' lvl=' + String(this.level) + ' thr=' + String(chLevelThreshold(this.level)) + ' policy=' + String(chLevelPolicy(this.level)) + ' hints=' + String(this.hintsLeft) + ' hands=' + String(hs[0].length) + ',' + String(hs[1].length) + ',' + String(hs[2].length) + ',' + String(hs[3].length));
  }

  private cpuName(seat: number): string {
    const base: string = TG('电脑');
    const lg: string = this.langCode;
    if (lg === 'zh' || lg === 'zh-Hant' || lg === 'ja') { return base + String(seat); }
    return base + ' ' + String(seat);
  }

  private seatName(seat: number): string {
    return seat === 0 ? TG('你') : this.cpuName(seat);
  }

  private statusText(): string {
    if (this.over) { return TG('已结束'); }
    return this.turn === 0 ? TG('轮到你了') : TG('电脑思考中…');
  }

  private claimText(): string {
    return TG2('这手叫 {0}', CH_RANK_CH[this.claim]);
  }

  private revealLabel(): string {
    if (this.reveal.length === 0) { return ''; }
    const ss: string[] = [];
    for (let i = 0; i < this.reveal.length; i++) { ss.push(this.cardLabel(this.reveal[i])); }
    return TG2('翻牌：{0}', ss.join(' '));
  }

  private cardLabel(c: number): string { return CH_RANK_CH[chRank(c)] + CH_SUIT_CH[chSuit(c)]; }
  private isRed(c: number): boolean { const s: number = chSuit(c); return s === 1 || s === 2; }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(Skin.inkSoftColor(this.theme.inkSoft)); }
  private accentInk(): string { return Skin.inkSoftColor(Palette.primary); }
  private cardFace(): string { return this.theme.isDark ? '#26324A' : '#FFFDF8'; }
  private cardEdge(): string { return this.theme.isDark ? '#4B5A78' : '#C9BFA8'; }
  private cardSelBg(): string { return this.theme.isDark ? '#33405F' : '#EFEAFF'; }
  private cardInkRed(): string { return this.theme.isDark ? '#FF8080' : '#C93A3A'; }

  private canDoubt(): boolean {
    return !this.over && this.turn === 0 && this.pileN > 0 && this.lastBy >= 0 && this.lastBy !== 0;
  }

  private canPlay(): boolean {
    return !this.over && this.turn === 0 && this.sel >= 0 && this.hands[0].indexOf(this.sel) >= 0;
  }

  private onCardTap(c: number): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hands[0].indexOf(c) < 0) { return; }
    this.sel = this.sel === c ? -1 : c;
    this.tickN = this.tickN + 1;
    Haptics.tick();
  }

  private onPlay(): void {
    if (!this.canPlay()) { return; }
    this.doPlay(0, this.sel);
  }

  private onDoubt(): void {
    if (!this.canDoubt()) { return; }
    this.resolveDoubt(0);
  }

  private doPlay(seat: number, card: number): void {
    if (this.over) { return; }
    const nh: number[][] = [];
    for (let i = 0; i < CH_PLAYERS; i++) { nh.push(this.hands[i].slice()); }
    const hand: number[] = nh[seat];
    let idx: number = -1;
    for (let i = 0; i < hand.length; i++) {
      if (hand[i] === card) { idx = i; break; }
    }
    if (idx < 0) { return; }
    hand.splice(idx, 1);
    const claimed: number = this.claim;
    this.pile.push(card);
    this.lastCards = [card];
    this.lastBy = seat;
    this.lastN = 1;
    this.lastRank = claimed;
    this.claim = chNextRank(claimed);
    this.playsTotal = this.playsTotal + 1;
    this.playsN = this.playsTotal;
    this.hands = nh;
    this.pileN = this.pile.length;
    this.reveal = [];
    this.revealOpen = false;
    this.sel = -1;
    this.tickN = this.tickN + 1;
    Haptics.tap();
    const truthful: boolean = chRank(card) === claimed;
    console.info('CHEAT_PLAY seat=' + String(seat) + ' rank=' + CH_RANK_CH[claimed] + ' truth=' + (truthful ? '1' : '0') + ' left=' + String(hand.length) + ' plays=' + String(this.playsTotal));
    if (seat === 0) {
      this.msg = TG2('你暗盖 1 张，叫 {0}', CH_RANK_CH[claimed]);
    } else {
      this.msg = TG4('{0}暗盖 1 张，叫 {1}', this.seatName(seat), CH_RANK_CH[claimed]);
    }
    if (hand.length === 0) { this.finish(seat, 'out'); return; }
    if (this.playsTotal >= CH_DRAW) { this.finishByFewest(); return; }
    this.turn = chNextSeat(seat);
    if (this.turn !== 0) { this.scheduleAi(380); }
  }

  private resolveDoubt(challenger: number): void {
    if (this.over || this.pileN <= 0 || this.lastBy < 0) { return; }
    const accused: number = this.lastBy;
    const card: number = this.lastCards[0];
    const lied: boolean = chRank(card) !== this.lastRank;
    if (lied) { this.bluffs[accused] = this.bluffs[accused] + 1; } else { this.truths[accused] = this.truths[accused] + 1; }
    const pileSize: number = this.pile.length;
    const taker: number = lied ? accused : challenger;
    const nh: number[][] = [];
    for (let i = 0; i < CH_PLAYERS; i++) { nh.push(this.hands[i].slice()); }
    for (let i = 0; i < this.pile.length; i++) { nh[taker].push(this.pile[i]); }
    nh[taker].sort((a: number, b: number): number => a - b);
    this.hands = nh;
    this.pile = [];
    this.pileN = 0;
    this.lastBy = -1;
    this.lastN = 0;
    this.reveal = [card];
    this.revealLie = lied;
    this.revealOpen = true;
    const oldRank: number = this.lastRank;
    this.claim = chNextRank(oldRank);
    this.playsTotal = this.playsTotal + 1;
    this.playsN = this.playsTotal;
    this.sel = -1;
    this.tickN = this.tickN + 1;
    Haptics.tick();
    console.info('CHEAT_DOUBT by=' + String(challenger) + ' on=' + String(accused) + ' called=' + CH_RANK_CH[oldRank] + ' actual=' + CH_RANK_CH[chRank(card)] + ' lie=' + (lied ? '1' : '0') + ' pile=' + String(pileSize) + ' taker=' + String(taker) + ' plays=' + String(this.playsTotal));
    if (lied) {
      if (accused === 0) {
        this.msg = TG2('质疑成立！你出了假牌，收走 {0} 张。', String(pileSize));
      } else {
        this.msg = TG4('质疑成立！{0}出了假牌，收走 {1} 张。', this.seatName(accused), String(pileSize));
      }
    } else {
      if (challenger === 0) {
        this.msg = TG4('质疑失败！{0}没说谎，你收走 {1} 张。', this.seatName(accused), String(pileSize));
      } else {
        this.msg = TG4('质疑失败！{0}没说谎，{1}收走 {2} 张。', this.seatName(accused), this.seatName(challenger), String(pileSize));
      }
    }
    if (this.playsTotal >= CH_DRAW) { this.finishByFewest(); return; }
    this.turn = chNextSeat(accused);
    if (this.turn !== 0) { this.scheduleAi(420); }
  }

  private scheduleAi(delay: number): void {
    this.clearTimer();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  private aiStep(): void {
    if (this.over) { return; }
    const seat: number = this.turn;
    if (seat === 0) { return; }
    this.aiSalt = this.aiSalt + 1;
    const diff: number = this.diff;
    const my: number[] = this.hands[seat].slice();
    if (this.pileN > 0 && this.lastBy >= 0 && this.lastBy !== seat) {
      const p: number = chDoubtProb(my, this.lastRank, this.lastN, this.hands[this.lastBy].length, this.bluffs[this.lastBy], this.truths[this.lastBy]);
      const d: boolean = chAiDoubtLvl(my, this.lastRank, this.lastN, this.hands[this.lastBy].length, this.bluffs[this.lastBy], this.truths[this.lastBy], this.level);
      console.info('CHEAT_AI_DOUBT seat=' + String(seat) + ' diff=' + String(diff) + ' lvl=' + String(this.level) + ' p=' + String(Math.round(p * 100)) + ' go=' + (d ? '1' : '0'));
      if (d) { this.resolveDoubt(seat); return; }
    }
    const idx: number = chAiChooseLvl(my, this.claim, this.level, this.aiSalt);
    if (idx < 0) { return; }
    console.info('CHEAT_AI_CHOOSE seat=' + String(seat) + ' claim=' + CH_RANK_CH[this.claim] + ' idx=' + String(idx));
    this.doPlay(seat, my[idx]);
  }

  private finish(seat: number, reason: string): void {
    this.clearTimer();
    this.over = true;
    this.turn = 0;
    this.sel = -1;
    this.tickN = this.tickN + 1;
    if (seat < 0) {
      this.msg = TG('手牌最少并列，判和。');
    } else if (reason === 'fewest') {
      this.msg = seat === 0 ? TG('你手牌最少，获胜！') : TG2('{0}手牌最少，获胜！', this.seatName(seat));
    } else {
      this.msg = seat === 0 ? TG('你出完了手牌，获胜！') : TG2('{0}出完了手牌，获胜！', this.seatName(seat));
    }
    console.info('CHEAT_END winner=' + (seat < 0 ? 'draw' : String(seat)) + ' reason=' + reason + ' plays=' + String(this.playsTotal) + ' hints=' + String(this.hintsUsed) + ' left=' + String(this.hands[0].length) + ',' + String(this.hands[1].length) + ',' + String(this.hands[2].length) + ',' + String(this.hands[3].length));
    LanRace.noteDone();
    if (!this.testing) {
      const solved: boolean = seat === 0;
      const score: number = solved ? Math.max(20, 100 - 5 * this.hintsUsed) : 20;
      this.onFinish({ gameId: 'cheat', solved: solved, score: score, durationMs: Date.now() - this.startedAt });
    }
  }

  private finishByFewest(): void {
    const cts: number[] = [this.hands[0].length, this.hands[1].length, this.hands[2].length, this.hands[3].length];
    const w: number = chFewest(cts);
    if (w >= 0) { this.finish(w, 'fewest'); } else { this.finish(-1, 'draw'); }
  }

  private hintNow(): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN = this.tickN + 1;
      Haptics.tick();
      return;
    }
    this.hintsLeft = this.hintsLeft - 1;
    this.hintsUsed = this.hintsUsed + 1;
    if (this.canDoubt()) {
      const p: number = chDoubtProb(this.hands[0].slice(), this.lastRank, this.lastN, this.hands[this.lastBy].length, this.bluffs[this.lastBy], this.truths[this.lastBy]);
      if (p < 0.30) {
        this.sel = -1;
        this.msg = TG('提示：上一手很可疑，点「质疑」翻牌！');
        console.info('CHEAT_HINT kind=doubt p=' + String(Math.round(p * 100)) + ' hintsLeft=' + String(this.hintsLeft));
        this.tickN = this.tickN + 1;
        Haptics.tick();
        return;
      }
    }
    const my: number[] = this.hands[0];
    let match: number = -1;
    for (let i = 0; i < my.length; i++) {
      if (chRank(my[i]) === this.claim) { match = my[i]; break; }
    }
    if (match >= 0) {
      this.sel = match;
      this.msg = TG2('提示：手里有 {0}，照实出牌就行。', CH_RANK_CH[this.claim]);
      console.info('CHEAT_HINT kind=truth rank=' + CH_RANK_CH[this.claim] + ' hintsLeft=' + String(this.hintsLeft));
    } else {
      const idx: number = chAiChooseLvl(my.slice(), this.claim, this.level, this.hintsUsed);
      this.sel = idx >= 0 ? my[idx] : -1;
      this.msg = TG2('提示：手里没有 {0}，只能混一张出去。', CH_RANK_CH[this.claim]);
      console.info('CHEAT_HINT kind=bluff rank=' + CH_RANK_CH[this.claim] + ' hintsLeft=' + String(this.hintsLeft));
    }
    this.tickN = this.tickN + 1;
    Haptics.tick();
  }

  private helpLines(): string[] {
    const h: HowTo | null = howToOf('cheat');
    if (h === null) { return []; }
    const lg: string = this.langCode;
    if (lg === 'zh') { return h.zh; }
    if (lg === 'zh-Hant') {
      const out: string[] = [];
      for (let i = 0; i < h.zh.length; i++) { out.push(toTrad(h.zh[i])); }
      return out;
    }
    if (lg === 'en') { return h.en; }
    if (lg === 'ja' && h.ja !== undefined) { return h.ja; }
    if (lg === 'ko' && h.ko !== undefined) { return h.ko; }
    if (lg === 'es' && h.es !== undefined) { return h.es; }
    if (lg === 'fr' && h.fr !== undefined) { return h.fr; }
    if (lg === 'de' && h.de !== undefined) { return h.de; }
    if (lg === 'pt' && h.pt !== undefined) { return h.pt; }
    if (lg === 'ru' && h.ru !== undefined) { return h.ru; }
    if (lg === 'it' && h.it !== undefined) { return h.it; }
    if (lg === 'ar' && h.ar !== undefined) { return h.ar; }
    if (lg === 'tr' && h.tr !== undefined) { return h.tr; }
    if (lg === 'vi' && h.vi !== undefined) { return h.vi; }
    if (lg === 'id' && h.id !== undefined) { return h.id; }
    if (lg === 'hi' && h.hi !== undefined) { return h.hi; }
    if (lg === 'nl' && h.nl !== undefined) { return h.nl; }
    if (lg === 'pl' && h.pl !== undefined) { return h.pl; }
    if (lg === 'uk' && h.uk !== undefined) { return h.uk; }
    if (lg === 'sv' && h.sv !== undefined) { return h.sv; }
    if (lg === 'da' && h.da !== undefined) { return h.da; }
    if (lg === 'nb' && h.nb !== undefined) { return h.nb; }
    if (lg === 'ms' && h.ms !== undefined) { return h.ms; }
    if (lg === 'el' && h.el !== undefined) { return h.el; }
    if (lg === 'fi' && h.fi !== undefined) { return h.fi; }
    if (lg === 'cs' && h.cs !== undefined) { return h.cs; }
    if (lg === 'ro' && h.ro !== undefined) { return h.ro; }
    if (lg === 'fil' && h.fil !== undefined) { return h.fil; }
    if (lg === 'fa' && h.fa !== undefined) { return h.fa; }
    if (lg === 'ur' && h.ur !== undefined) { return h.ur; }
    if (lg === 'he' && h.he !== undefined) { return h.he; }
    if (lg === 'mr' && h.mr !== undefined) { return h.mr; }
    return h.en;
  }

  private runSelfTest(): void {
    this.testing = true;
    let pass: number = 0;
    let total: number = 0;
    const chk = (ok: boolean, tag: string): void => {
      total = total + 1;
      if (ok) { pass = pass + 1; } else { console.info('CHEATTEST FAIL ' + tag); }
    };
    // 1 牌面映射与循环
    chk(chRank(0) === 0 && chRank(51) === 12 && chSuit(0) === 0 && chSuit(51) === 3 && chRank(26) === 6 && chNextRank(12) === 0 && chNextRank(0) === 1 && chNextSeat(3) === 0 && chNextSeat(0) === 1, 'maps');
    // 2 整副牌 52 张唯一、每点数 4 张
    let ok2: boolean = true;
    for (let r = 0; r < 13; r++) {
      for (let s = 0; s < 4; s++) { if (chRank(r * 4 + s) !== r || chSuit(r * 4 + s) !== s) { ok2 = false; } }
    }
    chk(ok2 && CH_RANK_CH.length === 13 && CH_SUIT_CH.length === 4 && CH_PLAYERS === 4 && CH_DRAW === 100, 'deck');
    // 3 概率：自己拿走 4 张 → p=0；单调递减；3 张约 0.28
    const h0: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 28];
    const pM: number[] = [];
    for (let m = 0; m <= 4; m++) {
      const hm: number[] = h0.slice(0, 13 - m);
      for (let k = 0; k < m; k++) { hm.push(24 + k); }
      pM.push(chDoubtProb(hm, 6, 1, 5, 0, 0));
    }
    chk(pM[0] > pM[1] && pM[1] > pM[2] && pM[2] > pM[3] && pM[3] > pM[4] && pM[4] < 0.0001 && pM[0] > 0.1 && pM[0] < 0.9, 'probmono');
    // 4 拿走 4 张时三档都必质疑
    const hm4: number[] = h0.slice(0, 9);
    for (let k = 0; k < 4; k++) { hm4.push(24 + k); }
    chk(chAiDoubt(hm4, 6, 1, 5, 0, 0, 0) && chAiDoubt(hm4, 6, 1, 5, 0, 0, 1) && chAiDoubt(hm4, 6, 1, 5, 0, 0, 2), 'certain');
    // 5 阈值分档（RC828 阈值 0.10/0.16/0.20）：自己拿 3 张、对方出牌前 4 张 → p=4/39≈0.1026（简单不质疑，普通/困难质疑）
    const h3: number[] = [24, 25, 26, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9];
    const p1: number = chDoubtProb(h3, 6, 1, 3, 0, 0);
    chk(p1 > 0.10 && p1 < 0.16 && !chAiDoubt(h3, 6, 1, 3, 0, 0, 0) && chAiDoubt(h3, 6, 1, 3, 0, 0, 1) && chAiDoubt(h3, 6, 1, 3, 0, 0, 2), 'tier1');
    // 6 阈值分档：自己拿 2 张、对方出牌前 4 张 → p≈0.197（只有困难质疑）
    const h2: number[] = [24, 25, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
    const pA: number = chDoubtProb(h2, 6, 1, 3, 0, 0);
    chk(pA > 0.16 && pA < 0.20 && !chAiDoubt(h2, 6, 1, 3, 0, 0, 0) && !chAiDoubt(h2, 6, 1, 3, 0, 0, 1) && chAiDoubt(h2, 6, 1, 3, 0, 0, 2), 'tier2');
    // 7 阈值分档：对方出牌前 5 张 → p≈0.243（高于困难阈值，三档都不质疑）
    const pB: number = chDoubtProb(h2, 6, 1, 4, 0, 0);
    chk(pB > 0.20 && !chAiDoubt(h2, 6, 1, 4, 0, 0, 0) && !chAiDoubt(h2, 6, 1, 4, 0, 0, 1) && !chAiDoubt(h2, 6, 1, 4, 0, 0, 2), 'tier3');
    // 8 对方手牌越多越可能真有 → p 更大
    chk(chDoubtProb(h2, 6, 1, 10, 0, 0) > pB && pB > pA && pA > p1, 'handsize');
    // 8 历史修正：被抓过假牌 → 更可疑（p 降）；从没被抓且被证实 2 次 → 更可信（p 升）
    const pClean: number = chDoubtProb(h2, 6, 1, 4, 0, 0);
    const pBluffer: number = chDoubtProb(h2, 6, 1, 4, 2, 0);
    const pTrust: number = chDoubtProb(h2, 6, 1, 4, 0, 2);
    chk(pBluffer < pClean && pClean < pTrust && pTrust <= 1, 'history');
    // 9 选牌：手里有叫的点数 → 照实出
    const hc: number[] = [0, 4, 8, 16, 20, 28, 32, 36, 40, 44, 48, 5, 24];
    const i9: number = chAiChoose(hc, 1, 1, 3);
    chk(i9 >= 0 && i9 < hc.length && chRank(hc[i9]) === 1, 'choosetruth');
    // 10 选牌：手里没有叫的点数 → 吹牛；普通/困难优先打掉重复点数，简单按盐选
    const hb: number[] = [24, 25, 0, 4, 8, 12, 16, 20, 28, 32, 36, 40, 48];
    const i10: number = chAiChoose(hb, 11, 1, 4);
    const i10h: number = chAiChoose(hb, 11, 2, 4);
    const i10e: number = chAiChoose(hb, 11, 0, 4);
    chk(i10 >= 0 && i10 < 2 && i10h >= 0 && i10h < 2 && chRank(hb[i10]) === 6 && chRank(hb[i10h]) === 6 && i10e >= 0 && i10e < hb.length && chRank(hb[i10e]) !== 11, 'choosebluff');
    // 11 选牌确定性：同参数两次结果一致
    chk(chAiChoose(hb, 11, 1, 4) === i10 && chAiChoose(hb, 11, 0, 4) === i10e && chAiChoose(hc, 1, 1, 3) === i9, 'choosedet');
    // 11b 困难档未来轮次感知选牌：无重复点数时选距离自己下次如实叫牌最远的点数（手牌点数 0..4，叫 7 → k = 8,5,2,12,9 → 选点数 3 的 12）
    const hf: number[] = [0, 4, 8, 12, 16];
    const iF: number = chAiChoose(hf, 7, 2, 0);
    chk(iF === 3 && chAiChoose(hf, 7, 2, 0) === iF && chAiChoose(hf, 7, 1, 0) === 0 && chAiChoose(hf, 7, 0, 0) === 0, 'choosefuture');
    // 12 手牌最少判定
    chk(chFewest([5, 3, 5, 7]) === 1 && chFewest([3, 3, 5, 5]) === -1 && chFewest([9, 9, 8, 10]) === 2 && chFewest([0, 1, 2, 3]) === 0, 'fewest');
    // 13 简单档整局模拟：跑到终局、确定性、手牌总数守恒（52）
    const s13: ChSimResult = chSimGame([0, 0, 0, 0], 12345);
    const s13b: ChSimResult = chSimGame([0, 0, 0, 0], 12345);
    chk(s13.winner >= 0 && s13.winner < 4 && s13.reason === 'out' && s13.plays > 13 && s13.plays <= CH_DRAW && s13.winner === s13b.winner && s13.plays === s13b.plays, 'simeasy');
    // 14 普通档整局模拟
    const s14: ChSimResult = chSimGame([1, 1, 1, 1], 777);
    chk(s14.winner >= 0 && s14.winner < 4 && s14.plays > 13 && s14.plays <= CH_DRAW && (s14.reason === 'out' || s14.reason === 'fewest'), 'simnormal');
    // 15 困难档整局模拟
    const s15: ChSimResult = chSimGame([2, 2, 2, 2], 4242);
    chk(s15.winner >= 0 && s15.winner < 4 && s15.plays > 13 && s15.plays <= CH_DRAW && (s15.reason === 'out' || s15.reason === 'fewest'), 'simhard');
    // 16 不同种子各跑 6 局，三档都终止且没人手牌为负
    let ok16: boolean = true;
    for (let d = 0; d < 3; d++) {
      for (let sd = 1; sd <= 6; sd++) {
        const r: ChSimResult = chSimGame([d, d, d, d], sd * 101 + 7);
        if (r.winner < 0 || r.winner > 3 || r.plays < 13 || r.plays > CH_DRAW) { ok16 = false; }
      }
    }
    chk(ok16, 'simsweep');
    // 17 RC829 连续难度条：端点 0→0.08 / 50→0.16 / 100→0.24、单调、夹取
    const lt0: number = chLevelThreshold(0);
    const lt50: number = chLevelThreshold(50);
    const lt100: number = chLevelThreshold(100);
    chk(lt0 === 0.08 && lt50 === 0.16 && lt100 === 0.24 && chLevelThreshold(25) < lt50 && lt50 < chLevelThreshold(75) && chLevelClamp(-20) === 0 && chLevelClamp(150) === 100 && chLevelClamp(35) === 35, 'lvlthr');
    // 18 策略与提示分段边界（34 / 67；默认 50 → 重复优先 + 2 次提示）
    chk(chLevelPolicy(0) === 0 && chLevelPolicy(33) === 0 && chLevelPolicy(34) === 1 && chLevelPolicy(66) === 1 && chLevelPolicy(67) === 2 && chLevelPolicy(100) === 2 && chLevelHints(0) === 3 && chLevelHints(33) === 3 && chLevelHints(34) === 2 && chLevelHints(66) === 2 && chLevelHints(67) === 1 && chLevelHints(100) === 1 && chLevelHints(50) === 2, 'lvlpol');
    // 19 连续选牌：100 未来轮次感知选点数 3（同三档困难）；50 无重复→盐选 0；0 随机→盐 3%5=3；有叫的点数照实出
    chk(chAiChooseLvl(hf, 7, 100, 0) === 3 && chAiChooseLvl(hf, 7, 50, 0) === 0 && chAiChooseLvl(hf, 7, 0, 3) === 3 && chRank(hc[chAiChooseLvl(hc, 1, 10, 3)]) === 1 && chAiChooseLvl(hf, 7, 100, 0) === chAiChoose(hf, 7, 2, 0), 'lvlchoose');
    // 20 连续质疑：h2 p≈0.197（L=60 thr 0.176 不质疑 / L=80 thr 0.208 质疑）；h3 p≈0.1026（L=10 thr 0.096 不质疑 / L=20 thr 0.112 质疑）
    chk(!chAiDoubtLvl(h2, 6, 1, 3, 0, 0, 60) && chAiDoubtLvl(h2, 6, 1, 3, 0, 0, 80) && !chAiDoubtLvl(h3, 6, 1, 3, 0, 0, 10) && chAiDoubtLvl(h3, 6, 1, 3, 0, 0, 20), 'lvldoubt');
    console.info('CHEATTEST ' + (pass === total ? 'PASS ' : 'FAIL ') + String(pass) + '/' + String(total));
    this.testing = false;
  }

  /** RC829：读取持久化难度条（prefs `cheatLevel`，0..100 步长 5，默认 50） */
  private loadLevel(): number {
    const raw: string = AppStorage.get<string>('cheatLevel') ?? '50';
    const n: number = Number(raw);
    if (n >= 0 && n <= 100) { return Math.round(n / 5) * 5; }
    return 50;
  }

  /** RC829：拖动难度条——连续存值 + 同步页头最近档位 + 重算提示余量 + 日志 */
  private onLevelChange(v: number): void {
    const lv: number = Math.round(chLevelClamp(v) / 5) * 5;
    if (lv === this.level) { return; }
    this.level = lv;
    ProgressStore.setCheatLevel(lv);
    ProgressStore.setDiff('cheat', chLevelPolicy(lv));
    const total: number = chLevelHints(lv);
    const left: number = total - this.hintsUsed;
    this.hintsLeft = left > 0 ? left : 0;
    console.info('CHEAT_LEVEL lv=' + String(lv) + ' thr=' + String(chLevelThreshold(lv)) + ' policy=' + String(chLevelPolicy(lv)) + ' hintsTotal=' + String(total) + ' hintsLeft=' + String(this.hintsLeft));
    this.tickN = this.tickN + 1;
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_cheat')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('吹牛牌')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('面朝下出牌、虚张声势，喊「吹牛」当场翻牌！先出完手牌者胜。')).fontSize(FontSize.xs).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(4).id('ch_tag')

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
            Text(this.statusText()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(2).margin({ left: 3, right: 3 })
            Text('· ' + this.claimText() + ' · ' + TG2('牌堆 {0} 张', String(this.pileN)))
              .fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(2).margin({ left: 3, right: 3 })
          }.width('100%').constraintSize({ maxWidth: 420 }).id('ch_status')

          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(5).textAlign(TextAlign.Center).width('100%').constraintSize({ minHeight: 44 }).id('ch_msg')

          Row({ space: 6 }) {
            Button(TG('重开')).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.reset(); })
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(34).layoutWeight(1.25)
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }.width('100%').constraintSize({ maxWidth: 420 })

          Row({ space: 4 }) {
            ForEach([1, 2, 3], (seat: number) => {
              Column({ space: 2 }) {
                Text(this.cpuName(seat)).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold)
                  .fontColor(this.turn === seat && !this.over ? this.accentInk() : this.skSoft()).maxLines(1)
                Text(String(this.hands[seat].length) + ' ' + TG('张')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
                  .fontColor(this.skInk()).maxLines(1)
              }
              .layoutWeight(1)
              .padding({ top: 6, bottom: 6, left: 2, right: 2 })
              .backgroundColor(this.theme.surfaceAlt)
              .borderRadius(Radius.sm)
              .border({ width: this.turn === seat && !this.over ? 2 : 0, color: Palette.violet })
              .id('ch_op_' + String(seat))
            }, (seat: number) => 'op' + String(seat) + '_' + String(this.tickN))
          }.width('100%').constraintSize({ maxWidth: 420 })

          Column({ space: 4 }) {
            if (this.lastBy >= 0) {
              Text(TG4('{0}暗盖 1 张，叫 {1}', this.seatName(this.lastBy), CH_RANK_CH[this.lastRank]))
                .fontSize(FontSize.sm).fontWeight(FontWeight.Medium).fontColor(this.skInk())
                .textAlign(TextAlign.Center).maxLines(3).id('ch_last')
            } else {
              Text(this.claimText()).fontSize(FontSize.sm).fontWeight(FontWeight.Medium).fontColor(this.skSoft()).maxLines(1)
            }
            if (this.revealOpen && this.reveal.length > 0) {
              Text(this.revealLabel()).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
                .fontColor(this.revealLie ? this.cardInkRed() : this.accentInk())
                .textAlign(TextAlign.Center).maxLines(3).id('ch_reveal')
            }
          }
          .width('100%').constraintSize({ maxWidth: 420 })
          .padding({ top: 8, bottom: 8, left: 8, right: 8 })
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.sm)
          .alignItems(HorizontalAlign.Center)

          Row({ space: 6 }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(40).layoutWeight(1)
              .enabled(!this.over && this.turn === 0)
              .onClick(() => { this.hintNow(); }).id('ch_hint')
            Button(TG('质疑')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(40).layoutWeight(1)
              .enabled(this.canDoubt())
              .onClick(() => { this.onDoubt(); }).id('ch_doubt')
            Button(TG('出牌')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(Palette.violet).fontColor('#FFFFFF').height(40).layoutWeight(1.3)
              .enabled(this.canPlay())
              .onClick(() => { this.onPlay(); }).id('ch_play')
          }.width('100%').constraintSize({ maxWidth: 420 })

          Row({ space: 8 }) {
            Text(TG('难度')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1).id('ch_lvl_lab')
            Slider({ value: this.level, min: 0, max: 100, step: 5, style: SliderStyle.OutSet })
              .layoutWeight(1)
              .trackColor(this.theme.surfaceAlt)
              .selectedColor(Palette.violet)
              .blockColor(Palette.violet)
              .trackThickness(6)
              .onChange((v: number, mode: SliderChangeMode) => {
                this.onLevelChange(v);
                if (mode === SliderChangeMode.End) { Haptics.tick(); }
              })
              .id('ch_lvl')
            Text(String(this.level)).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1).width(30).textAlign(TextAlign.End).id('ch_lvl_val')
          }.width('100%').constraintSize({ maxWidth: 420 }).height(36).alignItems(VerticalAlign.Center).id('ch_lvl_row')

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
            ForEach(this.hands[0], (c: number) => {
              Stack() {
                Column({ space: 0 }) {
                  Text(CH_RANK_CH[chRank(c)]).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
                    .fontColor(this.isRed(c) ? this.cardInkRed() : this.skInk()).maxLines(1)
                  Text(CH_SUIT_CH[chSuit(c)]).fontSize(FontSize.sm)
                    .fontColor(this.isRed(c) ? this.cardInkRed() : this.skInk()).maxLines(1)
                }.justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center).width('100%').height('100%')
              }
              .width(46).height(62).borderRadius(6)
              .backgroundColor(this.sel === c ? this.cardSelBg() : this.cardFace())
              .border({ width: this.sel === c ? 2.5 : 1, color: this.sel === c ? Palette.violet : this.cardEdge() })
              .margin({ left: 3, right: 3, top: 6, bottom: 4 })
              .translate({ y: this.sel === c ? -6 : 0 })
              .onClick(() => { this.onCardTap(c); })
              .id('ch_c_' + String(c))
            }, (c: number) => 'c' + String(c) + '_' + String(this.tickN))
          }
          .width('100%').constraintSize({ maxWidth: 420 })

          if (this.over) {
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(40).width('100%').borderRadius(10)
              .onClick(() => { Haptics.tap(); this.reset(); })
          }

          if (this.showHelp) {
            Column({ space: 4 }) {
              ForEach(this.helpLines(), (ln: string, i: number) => {
                Text(ln).fontSize(FontSize.xxs).fontColor(this.skSoft()).width('100%').textAlign(TextAlign.Center)
              }, (ln: string, i: number) => 'h' + String(i) + '_' + this.langCode)
            }.width('100%').constraintSize({ maxWidth: 420 })
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: 460 })
        .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.xl })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%').height('100%').scrollBar(BarState.Off)
    }
    .width('100%').height('100%')
    .backgroundColor(Skin.pageBg(this.theme.bg))
    .alignContent(Alignment.Top)
  }
}
