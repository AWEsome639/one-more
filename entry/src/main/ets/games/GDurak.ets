/**
 * #456 杜拉克 Durak（俄罗斯传统攻防牌戏，原创 ArkTS 实现）
 *
 * 规则（本应用明确边界）：
 *   · 36 张牌：点数 6,7,8,9,10,J,Q,K,A（r=0..8），花色 0♠ 1♥ 2♦ 3♣；card = r*4 + s（0..35）；红 = 花色 1/2。label = 点数 + 花色符号（如 6♠、10♥、A♣）。
 *   · 2–5 人同玩：座位 0 = 你（人类），1..n-1 = 电脑；洗牌后每人 6 张；deck[0] 为翻开底牌，其花色为将牌；抽牌从 deck 末尾 pop。
 *     （6 人需 52 张牌变体，本作 36 张牌只开 2–5 人。）
 *   · 首攻者：手中持有最小将牌者；若所有手牌都无将牌则由你先攻（座位 0）。守方 = 首攻者顺时针下一位。
 *   · 出牌/压牌：攻方先出一张任意手牌；守方须用更大的同花色牌压过，或用任意将牌压过（将牌之间比大小）；同点数不可压。守方也可「收牌」。
 *   · 添牌：守方压住后，攻方（及 3 人以上的其他玩家，按顺时针：主攻→其余顺位循环）可添出与桌面任意牌（攻击牌或已压的防御牌）同点数的牌；
 *     单轮攻击牌总数上限 = min(6, 守方开局手牌数)。添牌阶段可选择「够了」不出。
 *   · 收牌：守方在压牌前选「收牌」→ 攻方仍可继续添同点数的牌（taken_add 阶段，达到上限立即结束，否则所有攻方均「够了」时结束），随后守方收走桌面全部牌。
 *     轮转：收牌后由守方左手位（守方顺时针下一位在局玩家）先攻，其左手位成为新守方（两人局即原攻方再攻、原守方再守）。收牌者手牌 >6 时不补。
 *   · 全部压住（beaten）：桌面牌进弃牌堆；守方成为下一位攻方，其顺时针下一位成为新守方（若守方因最后一张牌防住而出局则跳过，取其顺时针下一位在局者）。
 *   · 添牌顺序（App 约定）：每轮由主攻方先添，之后其他攻方按顺时针循环；每次添牌被压住后轮到下一位；连续与攻方人数相同的「够了」结束本轮。
 *   · 补牌：每轮结束按「主攻方 → 其他攻方（顺时针）→ 守方最后」的顺序，给手牌不足 6 张者从牌堆补到 6 张。
 *   · 出局与终局：仅当牌堆耗尽后，打光手牌的人出局；只剩 1 名在局玩家时，其为「傻瓜」并输掉（人类输则电脑胜；电脑为傻瓜则人类胜）；若牌堆耗尽时所有人同时打光手牌则和棋。
 *   · 计分：胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20，和 = 40；提示次数按难度 3/2/1。
 *   · AI 仅用公开信息（自己的手牌、桌面、弃牌堆、将牌、牌堆张数、对手手牌张数）；困难档用未见牌分布推算（记牌），不读取对手手牌内容。
 *   · 日志 DURAK_START / DURAK_TURN / DURAK_HUMAN / DURAK_AI / DURAK_BOUT / DURAK_HINT / DURAK_UNDO / DURAK_END / DURAKTEST。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const DU_NMAX: number = 5;
const DU_RANK_STR: string[] = ['6', '7', '8', '9', '10', 'J', 'Q', 'K', 'A'];
const DU_SUIT_SYM: string[] = ['♠', '♥', '♦', '♣'];
const DU_SUIT_LETTER: string[] = ['S', 'H', 'D', 'C'];
const DU_ACT_ATK: number = 0;
const DU_ACT_DEF: number = 1;
const DU_ACT_ADD: number = 2;
const DU_ACT_TAKE: number = 3;
const DU_ACT_PASS: number = 4;
const DU_PH_ATK0: number = 0;
const DU_PH_DEF: number = 1;
const DU_PH_ADD: number = 2;
const DU_PH_TAKEN: number = 3;
const DU_PH_OVER: number = 4;

interface DurakState { n: number; hands: number[][]; deck: number[]; trump: number; attacker: number; defender: number; ta: number[]; td: number[]; limit: number; phase: number; throwers: number[]; throwIdx: number; passStreak: number; discard: number[]; out: boolean[]; winner: number; loser: number; moves: number; bouts: number; }
interface DurakAct { t: number; card: number; }
interface DurakTest { pass: number; fail: number; line: string; }

function duRank(c: number): number { return Math.floor(c / 4); }
function duSuit(c: number): number { return c % 4; }
function duIsRed(c: number): boolean { const s: number = c % 4; return s === 1 || s === 2; }
function duLabel(c: number): string { return DU_RANK_STR[Math.floor(c / 4)] + DU_SUIT_SYM[c % 4]; }
function duLcg(s: number): number { let x: number = s % 4294967296; if (x < 0) { x = x + 4294967296; } return (x * 1664525 + 1013904223) % 4294967296; }
function duShuffle(seed: number): number[] {
  const a: number[] = [];
  for (let i = 0; i < 36; i++) { a.push(i); }
  let st: number = seed % 4294967296;
  if (st < 0) { st = st + 4294967296; }
  if (st === 0) { st = 1; }
  for (let i = 35; i > 0; i--) {
    st = duLcg(st);
    const j: number = st % (i + 1);
    const tmp: number = a[i]; a[i] = a[j]; a[j] = tmp;
  }
  return a;
}
function duClone(st: DurakState): DurakState {
  const hs: number[][] = [];
  for (let i = 0; i < st.hands.length; i++) { hs.push(st.hands[i].slice()); }
  return { n: st.n, hands: hs, deck: st.deck.slice(), trump: st.trump, attacker: st.attacker, defender: st.defender, ta: st.ta.slice(), td: st.td.slice(), limit: st.limit, phase: st.phase, throwers: st.throwers.slice(), throwIdx: st.throwIdx, passStreak: st.passStreak, discard: st.discard.slice(), out: st.out.slice(), winner: st.winner, loser: st.loser, moves: st.moves, bouts: st.bouts };
}
function duNextActive(st: DurakState, p: number): number {
  let q: number = p;
  for (let k = 0; k < st.n; k++) {
    q = (q + 1) % st.n;
    if (!st.out[q]) { return q; }
  }
  return p;
}
function duBuildThrowers(st: DurakState): void {
  const th: number[] = [];
  for (let i = 0; i < st.n; i++) { const p: number = (st.attacker + i) % st.n; if (p !== st.defender) { th.push(p); } }
  st.throwers = th; st.throwIdx = 0; st.passStreak = 0;
}
function duSetupBout(st: DurakState): void {
  st.ta = []; st.td = [];
  st.limit = Math.min(6, st.hands[st.defender].length);
  duBuildThrowers(st);
  st.phase = DU_PH_ATK0;
}
function duFirstAttacker(hands: number[][], trump: number): number {
  let att: number = -1; let best: number = 99;
  for (let s = 0; s < hands.length; s++) {
    for (let i = 0; i < hands[s].length; i++) {
      const c: number = hands[s][i];
      if (duSuit(c) === trump && duRank(c) < best) { best = duRank(c); att = s; }
    }
  }
  if (att < 0) { att = 0; }
  return att;
}
function duNewGame(n: number, seed: number): DurakState {
  const nn: number = n < 2 ? 2 : (n > DU_NMAX ? DU_NMAX : n);
  const deck: number[] = duShuffle(seed);
  const hands: number[][] = []; const out: boolean[] = [];
  for (let s = 0; s < nn; s++) {
    const h: number[] = [];
    for (let k = 0; k < 6; k++) { h.push(deck.pop() as number); }
    hands.push(h); out.push(false);
  }
  const trump: number = duSuit(deck[0]);
  const att: number = duFirstAttacker(hands, trump);
  const st: DurakState = { n: nn, hands: hands, deck: deck, trump: trump, attacker: att, defender: (att + 1) % nn, ta: [], td: [], limit: 6, phase: 0, throwers: [], throwIdx: 0, passStreak: 0, discard: [], out: out, winner: -1, loser: -1, moves: 0, bouts: 0 };
  duSetupBout(st);
  return st;
}
function duBeats(a: number, b: number, trump: number): boolean {
  const sa: number = duSuit(a); const sb: number = duSuit(b); const ra: number = duRank(a); const rb: number = duRank(b);
  if (sa === trump) { return sb === trump && rb > ra; }
  if (sb === trump) { return true; }
  return sb === sa && rb > ra;
}
function duTableRanks(st: DurakState): number[] {
  const rs: number[] = [];
  for (let i = 0; i < st.ta.length; i++) { const r: number = duRank(st.ta[i]); if (rs.indexOf(r) < 0) { rs.push(r); } }
  for (let i = 0; i < st.td.length; i++) { if (st.td[i] >= 0) { const r: number = duRank(st.td[i]); if (rs.indexOf(r) < 0) { rs.push(r); } } }
  return rs;
}
function duActor(st: DurakState): number {
  if (st.phase === DU_PH_ATK0) { return st.attacker; }
  if (st.phase === DU_PH_DEF) { return st.defender; }
  if (st.phase === DU_PH_ADD || st.phase === DU_PH_TAKEN) { return st.throwers.length > 0 ? st.throwers[st.throwIdx % st.throwers.length] : st.attacker; }
  return -1;
}
function duLegal(st: DurakState): DurakAct[] {
  const out: DurakAct[] = [];
  if (st.phase === DU_PH_OVER) { return out; }
  const actor: number = duActor(st);
  if (actor < 0) { return out; }
  const hand: number[] = st.hands[actor];
  if (st.phase === DU_PH_ATK0) {
    for (let i = 0; i < hand.length; i++) { out.push({ t: DU_ACT_ATK, card: hand[i] }); }
    return out;
  }
  if (st.phase === DU_PH_DEF) {
    const last: number = st.ta.length - 1;
    if (last >= 0) {
      const a: number = st.ta[last];
      for (let i = 0; i < hand.length; i++) { if (duBeats(a, hand[i], st.trump)) { out.push({ t: DU_ACT_DEF, card: hand[i] }); } }
    }
    out.push({ t: DU_ACT_TAKE, card: -1 });
    return out;
  }
  if (st.phase === DU_PH_ADD || st.phase === DU_PH_TAKEN) {
    if (st.ta.length < st.limit) {
      const rs: number[] = duTableRanks(st);
      for (let i = 0; i < hand.length; i++) { if (rs.indexOf(duRank(hand[i])) >= 0) { out.push({ t: DU_ACT_ADD, card: hand[i] }); } }
    }
    out.push({ t: DU_ACT_PASS, card: -1 });
    return out;
  }
  return out;
}
function duHasAdd(st: DurakState): boolean {
  if (st.phase !== DU_PH_ADD && st.phase !== DU_PH_TAKEN) { return false; }
  if (st.ta.length >= st.limit) { return false; }
  const actor: number = duActor(st);
  if (actor < 0) { return false; }
  const rs: number[] = duTableRanks(st);
  const hand: number[] = st.hands[actor];
  for (let i = 0; i < hand.length; i++) { if (rs.indexOf(duRank(hand[i])) >= 0) { return true; } }
  return false;
}
function duRemove(hand: number[], card: number): boolean {
  for (let i = 0; i < hand.length; i++) { if (hand[i] === card) { hand.splice(i, 1); return true; } }
  return false;
}
function duInLegal(legal: DurakAct[], act: DurakAct): boolean {
  for (let i = 0; i < legal.length; i++) { if (legal[i].t === act.t && (act.t === DU_ACT_TAKE || act.t === DU_ACT_PASS || legal[i].card === act.card)) { return true; } }
  return false;
}
function duResolve(st: DurakState, taken: boolean): void {
  const cards: number[] = [];
  for (let i = 0; i < st.ta.length; i++) { cards.push(st.ta[i]); if (i < st.td.length && st.td[i] >= 0) { cards.push(st.td[i]); } }
  if (taken) {
    for (let i = 0; i < cards.length; i++) { st.hands[st.defender].push(cards[i]); }
  } else {
    for (let i = 0; i < cards.length; i++) { st.discard.push(cards[i]); }
  }
  st.ta = []; st.td = [];
  const order: number[] = [];
  for (let i = 0; i < st.throwers.length; i++) { order.push(st.throwers[i]); }
  order.push(st.defender);
  for (let i = 0; i < order.length; i++) {
    const s: number = order[i];
    while (st.hands[s].length < 6 && st.deck.length > 0) { st.hands[s].push(st.deck.pop() as number); }
  }
  if (st.deck.length === 0) {
    for (let s = 0; s < st.n; s++) { if (!st.out[s] && st.hands[s].length === 0) { st.out[s] = true; } }
  }
  const active: number[] = [];
  for (let s = 0; s < st.n; s++) { if (!st.out[s]) { active.push(s); } }
  if (active.length === 0) { st.winner = 2; st.loser = -1; st.phase = DU_PH_OVER; return; }
  if (active.length === 1) { st.loser = active[0]; st.winner = st.loser === 0 ? 1 : 0; st.phase = DU_PH_OVER; return; }
  if (!taken) {
    const na: number = st.out[st.defender] ? duNextActive(st, st.defender) : st.defender;
    st.attacker = na;
    st.defender = duNextActive(st, na);
  } else {
    const nb: number = duNextActive(st, st.defender);
    st.attacker = nb;
    st.defender = duNextActive(st, nb);
  }
  st.bouts += 1;
  duSetupBout(st);
}
function duNormalize(st: DurakState): void {
  let guard: number = 0;
  while ((st.phase === DU_PH_ADD || st.phase === DU_PH_TAKEN) && guard < 64) {
    guard += 1;
    if (duHasAdd(st)) { break; }
    st.passStreak += 1;
    if (st.passStreak >= st.throwers.length) {
      duResolve(st, st.phase === DU_PH_TAKEN);
      break;
    }
    st.throwIdx = (st.throwIdx + 1) % st.throwers.length;
  }
}
function duApply(st: DurakState, act: DurakAct): DurakState {
  const ns: DurakState = duClone(st);
  if (ns.phase === DU_PH_OVER) { return ns; }
  if (!duInLegal(duLegal(st), act)) { return ns; }
  ns.moves += 1;
  const actor: number = duActor(ns);
  if (ns.phase === DU_PH_ATK0 && act.t === DU_ACT_ATK) {
    duRemove(ns.hands[actor], act.card);
    ns.ta = [act.card]; ns.td = [-1];
    ns.phase = DU_PH_DEF;
    return ns;
  }
  if (ns.phase === DU_PH_DEF) {
    if (act.t === DU_ACT_DEF) {
      const last: number = ns.ta.length - 1;
      ns.td[last] = act.card;
      duRemove(ns.hands[actor], act.card);
      if (ns.hands[actor].length === 0) { duResolve(ns, false); return ns; }
      ns.phase = DU_PH_ADD;
      ns.passStreak = 0;
      duNormalize(ns);
      return ns;
    }
    if (act.t === DU_ACT_TAKE) {
      ns.phase = DU_PH_TAKEN;
      ns.throwIdx = 0; ns.passStreak = 0;
      if (ns.ta.length >= ns.limit) { duResolve(ns, true); return ns; }
      duNormalize(ns);
      return ns;
    }
    return ns;
  }
  if ((ns.phase === DU_PH_ADD || ns.phase === DU_PH_TAKEN) && act.t === DU_ACT_ADD) {
    duRemove(ns.hands[actor], act.card);
    ns.ta.push(act.card); ns.td.push(-1);
    if (ns.phase === DU_PH_TAKEN) {
      if (ns.ta.length >= ns.limit) { duResolve(ns, true); return ns; }
      ns.passStreak = 0;
      ns.throwIdx = (ns.throwIdx + 1) % ns.throwers.length;
      duNormalize(ns);
      return ns;
    }
    ns.throwIdx = (ns.throwIdx + 1) % ns.throwers.length;
    ns.phase = DU_PH_DEF;
    return ns;
  }
  if ((ns.phase === DU_PH_ADD || ns.phase === DU_PH_TAKEN) && act.t === DU_ACT_PASS) {
    const takenPhase: boolean = ns.phase === DU_PH_TAKEN;
    ns.passStreak += 1;
    if (ns.passStreak >= ns.throwers.length) { duResolve(ns, takenPhase); return ns; }
    ns.throwIdx = (ns.throwIdx + 1) % ns.throwers.length;
    duNormalize(ns);
    return ns;
  }
  return ns;
}

// ───────── AI：简单 = 合法集中等概率；普通 = 贪心；困难 = 记牌 + 期望代价评估（仅用公开信息） ─────────
function duCountRank(hand: number[], r: number): number {
  let n: number = 0;
  for (let i = 0; i < hand.length; i++) { if (duRank(hand[i]) === r) { n += 1; } }
  return n;
}
function duCardCost(c: number, trump: number): number {
  if (duSuit(c) === trump) { return 60 + duRank(c) * 4; }
  return duRank(c) * 2;
}
function duCardValue(c: number, trump: number): number {
  if (duSuit(c) === trump) { return 70 + duRank(c) * 6; }
  return 8 + duRank(c) * 2;
}
function duUnknown(st: DurakState, seat: number): number[] {
  const seen: boolean[] = [];
  for (let i = 0; i < 36; i++) { seen.push(false); }
  const h: number[] = st.hands[seat];
  for (let i = 0; i < h.length; i++) { seen[h[i]] = true; }
  for (let i = 0; i < st.discard.length; i++) { seen[st.discard[i]] = true; }
  for (let i = 0; i < st.ta.length; i++) {
    seen[st.ta[i]] = true;
    if (i < st.td.length && st.td[i] >= 0) { seen[st.td[i]] = true; }
  }
  const u: number[] = [];
  for (let c = 0; c < 36; c++) { if (!seen[c]) { u.push(c); } }
  return u;
}
function duUnkRank(u: number[], r: number): number {
  let n: number = 0;
  for (let i = 0; i < u.length; i++) { if (duRank(u[i]) === r) { n += 1; } }
  return n;
}
function duAiNormal(st: DurakState): DurakAct {
  const actor: number = duActor(st);
  const hand: number[] = st.hands[actor];
  const legal: DurakAct[] = duLegal(st);
  if (legal.length === 0) { return { t: DU_ACT_PASS, card: -1 }; }
  if (st.phase === DU_PH_ATK0) {
    let bestCard: number = -1; let bestScore: number = 1000000000;
    for (let i = 0; i < legal.length; i++) {
      const c: number = legal[i].card; const r: number = duRank(c);
      let sc: number = r * 2;
      if (duSuit(c) === st.trump) { sc = 200 + r * 3; } else if (duCountRank(hand, r) >= 2) { sc -= 4; }
      if (sc < bestScore) { bestScore = sc; bestCard = c; }
    }
    return { t: DU_ACT_ATK, card: bestCard };
  }
  if (st.phase === DU_PH_DEF) {
    let bestCard: number = -1; let bestCost: number = 1000000000;
    for (let i = 0; i < legal.length; i++) {
      if (legal[i].t === DU_ACT_DEF) {
        const c: number = legal[i].card;
        const cost: number = duCardCost(c, st.trump);
        if (cost < bestCost) { bestCost = cost; bestCard = c; }
      }
    }
    if (bestCard >= 0) { return { t: DU_ACT_DEF, card: bestCard }; }
    return { t: DU_ACT_TAKE, card: -1 };
  }
  let addCard: number = -1; let addScore: number = 1000000000;
  for (let i = 0; i < legal.length; i++) {
    if (legal[i].t === DU_ACT_ADD) {
      const c: number = legal[i].card;
      if (duSuit(c) === st.trump) { continue; }
      let sc: number = duRank(c) * 2;
      if (duCountRank(hand, duRank(c)) >= 2) { sc -= 3; }
      if (sc < addScore) { addScore = sc; addCard = c; }
    }
  }
  if (addCard >= 0) { return { t: DU_ACT_ADD, card: addCard }; }
  return { t: DU_ACT_PASS, card: -1 };
}
function duAiHardAtk(st: DurakState): DurakAct {
  const actor: number = duActor(st);
  const hand: number[] = st.hands[actor];
  const legal: DurakAct[] = duLegal(st);
  const unk: number[] = duUnknown(st, actor);
  const defN: number = st.hands[st.defender].length;
  const unkTotal: number = unk.length > 0 ? unk.length : 1;
  let bestCard: number = -1; let bestScore: number = -1000000000;
  for (let i = 0; i < legal.length; i++) {
    const c: number = legal[i].card; const r: number = duRank(c); const isT: boolean = duSuit(c) === st.trump;
    let beaters: number = 0;
    for (let k = 0; k < unk.length; k++) { if (duBeats(c, unk[k], st.trump)) { beaters += 1; } }
    let pDef: number = beaters * defN / unkTotal;
    if (pDef > 1) { pDef = 1; }
    pDef = pDef * 0.85;
    const kSame: number = duCountRank(hand, r) - 1;
    let sc: number = 0;
    if (isT) {
      sc = defN <= 1 ? 22 - r * 2 : -28 - r * 3;
    } else if (st.deck.length <= 8) {
      sc = r * 3 + 6;
      if (defN <= 2) { sc += 6; }
    } else {
      sc = 12 - r * 1.5;
      if (defN <= 2) { sc += 8 - r; }
    }
    if (!isT) { sc += pDef * kSame * 6 - (1 - pDef) * kSame * 2; } else { sc += pDef * kSame * 2; }
    if (sc > bestScore) { bestScore = sc; bestCard = c; }
  }
  return { t: DU_ACT_ATK, card: bestCard };
}
function duAiHardDef(st: DurakState): DurakAct {
  const actor: number = duActor(st);
  const hand: number[] = st.hands[actor];
  const legal: DurakAct[] = duLegal(st);
  const unk: number[] = duUnknown(st, actor);
  let oppN: number = 0;
  for (let s = 0; s < st.n; s++) { if (s !== actor && !st.out[s]) { oppN += st.hands[s].length; } }
  const unkTotal: number = unk.length > 0 ? unk.length : 1;
  let takeVal: number = 0;
  for (let i = 0; i < st.ta.length; i++) {
    takeVal += duCardValue(st.ta[i], st.trump);
    if (i < st.td.length && st.td[i] >= 0) { takeVal += duCardValue(st.td[i], st.trump); }
  }
  const rs: number[] = duTableRanks(st);
  let expAdd: number = 0;
  for (let i = 0; i < rs.length; i++) { expAdd += duUnkRank(unk, rs[i]) * oppN / unkTotal; }
  let room: number = st.limit - st.ta.length;
  if (room < 0) { room = 0; }
  if (expAdd > room) { expAdd = room; }
  if (expAdd > hand.length + 1) { expAdd = hand.length + 1; }
  let takeCost: number = takeVal + expAdd * 12;
  if (st.deck.length === 0) { takeCost += 25; }
  let bestAct: DurakAct = { t: DU_ACT_TAKE, card: -1 };
  let bestCost: number = takeCost;
  for (let i = 0; i < legal.length; i++) {
    if (legal[i].t !== DU_ACT_DEF) { continue; }
    const c: number = legal[i].card;
    let cost: number = duCardCost(c, st.trump);
    const handAfter: number = hand.length - 1;
    const trAfter: number[] = [];
    for (let k = 0; k < st.ta.length; k++) { const rr: number = duRank(st.ta[k]); if (trAfter.indexOf(rr) < 0) { trAfter.push(rr); } }
    for (let k = 0; k < st.td.length; k++) { if (st.td[k] >= 0) { const rr: number = duRank(st.td[k]); if (trAfter.indexOf(rr) < 0) { trAfter.push(rr); } } }
    if (trAfter.indexOf(duRank(c)) < 0) { trAfter.push(duRank(c)); }
    let expMore: number = 0;
    for (let k = 0; k < trAfter.length; k++) { expMore += duUnkRank(unk, trAfter[k]) * oppN / unkTotal; }
    let room2: number = st.limit - st.ta.length;
    if (room2 < 0) { room2 = 0; }
    if (expMore > room2) { expMore = room2; }
    if (expMore > handAfter) { expMore = handAfter; }
    cost += expMore * 14;
    if (handAfter === 0) { cost -= st.deck.length === 0 ? 100 : 10; }
    if (cost < bestCost) { bestCost = cost; bestAct = { t: DU_ACT_DEF, card: c }; }
  }
  return bestAct;
}
function duAiHardThrow(st: DurakState): DurakAct {
  const legal: DurakAct[] = duLegal(st);
  const taken: boolean = st.phase === DU_PH_TAKEN;
  const defN: number = st.hands[st.defender].length;
  let bestCard: number = -1; let bestScore: number = 0.5;
  for (let i = 0; i < legal.length; i++) {
    if (legal[i].t !== DU_ACT_ADD) { continue; }
    const c: number = legal[i].card; const r: number = duRank(c); const isT: boolean = duSuit(c) === st.trump;
    let sc: number = 0;
    if (isT) {
      sc = taken ? -20 - r * 2 : (defN <= 1 ? 10 - r : -20 - r * 2);
    } else {
      sc = 10 - r * 0.8;
      if (taken) { sc += 6; }
      if (defN <= 1) { sc += 10 - r; }
      if (defN <= 2 && st.deck.length <= 8) { sc += 4; }
    }
    if (sc > bestScore) { bestScore = sc; bestCard = c; }
  }
  if (bestCard >= 0) { return { t: DU_ACT_ADD, card: bestCard }; }
  return { t: DU_ACT_PASS, card: -1 };
}
function duAiHard(st: DurakState): DurakAct {
  if (st.phase === DU_PH_ATK0) { return duAiHardAtk(st); }
  if (st.phase === DU_PH_DEF) { return duAiHardDef(st); }
  return duAiHardThrow(st);
}
function duAiEasy(st: DurakState, salt: number): DurakAct {
  const legal: DurakAct[] = duLegal(st);
  if (legal.length === 0) { return { t: DU_ACT_PASS, card: -1 }; }
  const actor: number = duActor(st);
  let s: number = (salt * 2654435761) % 4294967296;
  s = (s + st.moves * 40503 + actor * 97 + 17) % 4294967296;
  if (s < 0) { s = s + 4294967296; }
  s = duLcg(s);
  return legal[s % legal.length];
}
function duAiAct(st: DurakState, diff: number, salt: number): DurakAct {
  const legal: DurakAct[] = duLegal(st);
  if (legal.length === 0) { return { t: DU_ACT_PASS, card: -1 }; }
  if (diff <= 0) { return duAiEasy(st, salt); }
  if (diff === 1) { return duAiNormal(st); }
  return duAiHard(st);
}
function duHintAct(st: DurakState, diff: number): DurakAct {
  return diff <= 0 ? duAiNormal(st) : duAiHard(st);
}

// ───────── 自测（轻量，全部在确定性小局面上验证） ─────────
function duCustom(n: number, hands: number[][], deck: number[], att: number, def: number): DurakState {
  const out: boolean[] = [];
  for (let i = 0; i < n; i++) { out.push(false); }
  const tp: number = deck.length > 0 ? duSuit(deck[0]) : 0;
  const st: DurakState = { n: n, hands: hands, deck: deck, trump: tp, attacker: att, defender: def, ta: [], td: [], limit: 6, phase: 0, throwers: [], throwIdx: 0, passStreak: 0, discard: [], out: out, winner: -1, loser: -1, moves: 0, bouts: 0 };
  duSetupBout(st);
  return st;
}
function duDeckExcept(used: number[]): number[] {
  const out: number[] = [];
  for (let c = 0; c < 36; c++) { if (used.indexOf(c) < 0) { out.push(c); } }
  return out;
}
function duSelfTest(): DurakTest {
  // t1 新局：36 张不重复、各 6 张、底牌定将、2..5 人
  let t1: boolean = true;
  for (let n = 2; n <= 5; n++) {
    for (let sd = 1; sd <= 20; sd++) {
      const g: DurakState = duNewGame(n, sd * 7919 + n);
      const seen: boolean[] = [];
      for (let k = 0; k < 36; k++) { seen.push(false); }
      let cnt: number = 0; let uniq: boolean = true;
      for (let s = 0; s < n; s++) {
        if (g.hands[s].length !== 6) { t1 = false; }
        for (let i = 0; i < g.hands[s].length; i++) { const c: number = g.hands[s][i]; if (seen[c]) { uniq = false; } seen[c] = true; cnt += 1; }
      }
      for (let i = 0; i < g.deck.length; i++) { const c: number = g.deck[i]; if (seen[c]) { uniq = false; } seen[c] = true; cnt += 1; }
      if (!(uniq && cnt === 36 && g.deck.length === 36 - 6 * n && g.trump === duSuit(g.deck[0]) && g.phase === DU_PH_ATK0 && g.defender === (g.attacker + 1) % n && g.limit === 6 && g.moves === 0 && g.throwers.length === n - 1)) { t1 = false; }
    }
  }
  // t2 首攻者 = 最小将牌持有者；无将牌 -> 座位 0
  let t2: boolean = duFirstAttacker([[1, 2, 3, 5, 6, 7], [4, 9, 10, 11, 13, 14]], 0) === 1;
  t2 = t2 && duFirstAttacker([[4, 1, 2, 3, 5, 6], [8, 9, 10, 11, 13, 14]], 0) === 0;
  t2 = t2 && duFirstAttacker([[1, 2, 3, 5, 6, 7], [9, 10, 11, 13, 14, 15]], 0) === 0;
  t2 = t2 && duFirstAttacker([[16, 1, 2, 3, 5, 6], [20, 9, 10, 11, 13, 14]], 0) === 0;
  t2 = t2 && duFirstAttacker([[20, 1, 2, 3, 5, 6], [16, 9, 10, 11, 13, 14]], 0) === 1;
  // t3 压牌规则矩阵
  let t3: boolean = true;
  for (let a = 0; a < 36; a++) {
    for (let b = 0; b < 36; b++) {
      for (let tr = 0; tr < 4; tr++) {
        let exp: boolean = false;
        const sa: number = duSuit(a); const sb: number = duSuit(b); const ra: number = duRank(a); const rb: number = duRank(b);
        if (a !== b) {
          if (sa === tr) { exp = sb === tr && rb > ra; } else if (sb === tr) { exp = true; } else { exp = sb === sa && rb > ra; }
        }
        if (duBeats(a, b, tr) !== exp) { t3 = false; }
      }
    }
  }
  t3 = t3 && duBeats(1, 5, 0) && !duBeats(5, 1, 0) && duBeats(1, 0, 0) && !duBeats(0, 1, 0) && duBeats(0, 4, 0) && !duBeats(4, 0, 0) && !duBeats(1, 1, 0) && !duBeats(0, 9, 0);
  // t4 2 人一轮：攻->压->不出 -> beaten；弃牌 +2；轮转；补到 6
  const h4a: number[] = [1, 2, 3, 5, 6, 7];
  const h4b: number[] = [9, 10, 11, 13, 14, 15];
  const d4: number[] = [0, 4, 8, 12, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35];
  const st4: DurakState = duCustom(2, [h4a.slice(), h4b.slice()], d4.slice(), 0, 1);
  const s4a: DurakState = duApply(st4, { t: DU_ACT_ATK, card: 1 });
  const s4b: DurakState = duApply(s4a, { t: DU_ACT_DEF, card: 9 });
  const s4c: DurakState = duApply(s4b, { t: DU_ACT_PASS, card: -1 });
  let t4: boolean = st4.phase === DU_PH_ATK0 && duActor(st4) === 0 && s4a.phase === DU_PH_DEF && duActor(s4a) === 1 && s4a.hands[0].length === 5 && s4a.ta.length === 1 && s4a.td[0] === -1
    && s4b.phase === DU_PH_ADD && duActor(s4b) === 0 && s4b.td[0] === 9 && s4b.hands[1].length === 5 && duLegal(s4b).length === 3
    && s4c.phase === DU_PH_ATK0 && s4c.attacker === 1 && s4c.defender === 0 && s4c.discard.length === 2 && s4c.bouts === 1 && s4c.deck.length === 22 && s4c.hands[0].length === 6 && s4c.hands[1].length === 6 && s4c.ta.length === 0;
  // 非法动作不改变状态
  t4 = t4 && duApply(s4b, { t: DU_ACT_ATK, card: 2 }).moves === s4b.moves && duApply(s4b, { t: DU_ACT_DEF, card: 2 }).moves === s4b.moves;
  // t5 收牌：守方收回桌面牌；角色不变；攻方再攻
  const st5: DurakState = duCustom(2, [h4a.slice(), h4b.slice()], d4.slice(), 0, 1);
  const s5a: DurakState = duApply(st5, { t: DU_ACT_ATK, card: 1 });
  const s5b: DurakState = duApply(s5a, { t: DU_ACT_TAKE, card: -1 });
  let t5: boolean = s5b.phase === DU_PH_TAKEN && duActor(s5b) === 0;
  const s5c: DurakState = duApply(s5b, { t: DU_ACT_PASS, card: -1 });
  t5 = t5 && s5c.phase === DU_PH_ATK0 && s5c.attacker === 0 && s5c.defender === 1 && s5c.bouts === 1 && s5c.hands[1].length === 7 && s5c.hands[1].indexOf(1) >= 0 && s5c.discard.length === 0 && s5c.deck.length === 23 && s5c.hands[0].length === 6 && s5c.ta.length === 0;
  // t6 添牌：同点数（含已压的防御牌点数）；非同点数不可添；limit = min(6, 守方开局手牌)
  const l6: DurakAct[] = duLegal(s4b);
  let onlyAdds: boolean = l6.length === 3;
  for (let i = 0; i < l6.length; i++) {
    if (l6[i].t === DU_ACT_ADD) { if (l6[i].card !== 2 && l6[i].card !== 3) { onlyAdds = false; } }
    else if (l6[i].t !== DU_ACT_PASS) { onlyAdds = false; }
  }
  const s6a: DurakState = duApply(s4b, { t: DU_ACT_ADD, card: 2 });
  let t6: boolean = onlyAdds && s6a.phase === DU_PH_DEF && duActor(s6a) === 1 && s6a.ta.length === 2 && s6a.td.length === 2 && s6a.td[1] === -1 && s6a.hands[0].indexOf(2) < 0;
  const h6b: number[] = [9, 10];
  const st6: DurakState = duCustom(2, [h4a.slice(), h6b.slice()], duDeckExcept([1, 2, 3, 5, 6, 7, 9, 10]), 0, 1);
  t6 = t6 && st6.limit === 2;
  const s6b: DurakState = duApply(duApply(st6, { t: DU_ACT_ATK, card: 1 }), { t: DU_ACT_DEF, card: 9 });
  t6 = t6 && s6b.phase === DU_PH_ADD && s6b.limit === 2;
  const s6c: DurakState = duApply(s6b, { t: DU_ACT_ADD, card: 2 });
  t6 = t6 && s6c.phase === DU_PH_DEF && s6c.hands[1].length === 1;
  const s6d: DurakState = duApply(s6c, { t: DU_ACT_DEF, card: 10 });
  t6 = t6 && s6d.phase === DU_PH_ATK0 && s6d.bouts === 1 && s6d.discard.length === 4 && s6d.out[0] === false && s6d.out[1] === false;
  const h6c: number[] = [9, 13];
  const st6b: DurakState = duCustom(2, [h4a.slice(), h6c.slice()], duDeckExcept([1, 2, 3, 5, 6, 7, 9, 13]), 0, 1);
  const s6e: DurakState = duApply(duApply(st6b, { t: DU_ACT_ATK, card: 1 }), { t: DU_ACT_DEF, card: 9 });
  t6 = t6 && s6e.phase === DU_PH_ADD && duActor(s6e) === 0 && s6e.limit === 2;
  const s6e2: DurakState = duApply(s6e, { t: DU_ACT_ADD, card: 2 });
  const l6e: DurakAct[] = duLegal(s6e2);
  t6 = t6 && l6e.length === 1 && l6e[0].t === DU_ACT_TAKE && s6e2.hands[1].length === 1;
  const s6f: DurakState = duApply(s6e2, { t: DU_ACT_TAKE, card: -1 });
  t6 = t6 && s6f.phase === DU_PH_ATK0 && s6f.hands[1].length === 6 && s6f.hands[1].indexOf(1) >= 0 && s6f.hands[1].indexOf(9) >= 0 && s6f.hands[1].indexOf(2) >= 0 && s6f.hands[1].indexOf(13) >= 0 && s6f.attacker === 0 && s6f.defender === 1 && s6f.deck.length === 24 && s6f.bouts === 1;
  // t7 taken_add：收牌后仍可添同点数；上限到达立即收牌
  const st7: DurakState = duCustom(2, [h4a.slice(), h4b.slice()], d4.slice(), 0, 1);
  const s7a: DurakState = duApply(duApply(st7, { t: DU_ACT_ATK, card: 1 }), { t: DU_ACT_TAKE, card: -1 });
  const s7b: DurakState = duApply(s7a, { t: DU_ACT_ADD, card: 2 });
  const s7c: DurakState = duApply(s7b, { t: DU_ACT_ADD, card: 3 });
  let t7: boolean = s7a.phase === DU_PH_TAKEN && duActor(s7a) === 0 && s7b.phase === DU_PH_TAKEN && s7b.ta.length === 2 && s7b.hands[0].length === 4;
  t7 = t7 && s7c.phase === DU_PH_ATK0 && s7c.attacker === 0 && s7c.defender === 1 && s7c.hands[1].length === 9 && s7c.hands[1].indexOf(1) >= 0 && s7c.hands[1].indexOf(2) >= 0 && s7c.hands[1].indexOf(3) >= 0 && s7c.hands[0].length === 6 && s7c.deck.length === 21 && s7c.discard.length === 0;
  const s7p: DurakState = duApply(s7a, { t: DU_ACT_PASS, card: -1 });
  t7 = t7 && s7p.phase === DU_PH_ATK0 && s7p.attacker === 0 && s7p.defender === 1 && s7p.hands[1].length === 7 && s7p.hands[1].indexOf(1) >= 0 && s7p.deck.length === 23 && s7p.discard.length === 0;
  const st7b: DurakState = duCustom(2, [h4a.slice(), [9, 17]], duDeckExcept([1, 2, 3, 5, 6, 7, 9, 17]), 0, 1);
  const s7e: DurakState = duApply(duApply(st7b, { t: DU_ACT_ATK, card: 1 }), { t: DU_ACT_TAKE, card: -1 });
  t7 = t7 && s7e.phase === DU_PH_TAKEN && s7e.limit === 2 && duActor(s7e) === 0;
  const s7f: DurakState = duApply(s7e, { t: DU_ACT_ADD, card: 2 });
  t7 = t7 && s7f.phase === DU_PH_ATK0 && s7f.hands[1].length === 6 && s7f.hands[1].indexOf(1) >= 0 && s7f.hands[1].indexOf(2) >= 0 && s7f.hands[1].indexOf(9) >= 0 && s7f.hands[1].indexOf(17) >= 0 && s7f.attacker === 0 && s7f.defender === 1 && s7f.bouts === 1;
  // t8 3 人轮转与补牌顺序
  const h8a: number[] = [5, 6, 1, 2, 3, 17];
  const h8b: number[] = [9, 10, 11, 13, 14, 15];
  const h8c: number[] = [7, 18, 19, 21, 22, 23];
  const st8: DurakState = duCustom(3, [h8a.slice(), h8b.slice(), h8c.slice()], duDeckExcept([5, 6, 1, 2, 3, 17, 9, 10, 11, 13, 14, 15, 7, 18, 19, 21, 22, 23]), 0, 1);
  let t8: boolean = st8.trump === 0 && st8.attacker === 0 && st8.defender === 1 && st8.throwers.length === 2 && st8.throwers[0] === 0 && st8.throwers[1] === 2 && st8.deck.length === 18;
  let x8: DurakState = st8;
  x8 = duApply(x8, { t: DU_ACT_ATK, card: 5 });
  x8 = duApply(x8, { t: DU_ACT_DEF, card: 9 });
  t8 = t8 && x8.phase === DU_PH_ADD && duActor(x8) === 0 && x8.throwIdx === 0;
  x8 = duApply(x8, { t: DU_ACT_ADD, card: 6 });
  t8 = t8 && x8.phase === DU_PH_DEF && duActor(x8) === 1 && x8.throwIdx === 1;
  x8 = duApply(x8, { t: DU_ACT_DEF, card: 10 });
  t8 = t8 && x8.phase === DU_PH_ADD && duActor(x8) === 2 && x8.passStreak === 0;
  x8 = duApply(x8, { t: DU_ACT_ADD, card: 7 });
  x8 = duApply(x8, { t: DU_ACT_DEF, card: 11 });
  t8 = t8 && x8.phase === DU_PH_ATK0 && x8.attacker === 1 && x8.defender === 2 && x8.bouts === 1 && x8.discard.length === 6 && x8.deck.length === 12 && x8.hands[0].length === 6 && x8.hands[1].length === 6 && x8.hands[2].length === 6;
  // 补牌顺序显式：主攻 -> 其他攻方 -> 守方
  const q8a: number[] = [1, 2, 3, 4, 5, 17];
  const q8b: number[] = [9, 10, 11, 13, 14];
  const q8c: number[] = [6, 7, 8, 12, 15];
  const q8d: number[] = [0, 32, 33];
  const st8q: DurakState = duCustom(3, [q8a.slice(), q8b.slice(), q8c.slice()], q8d.slice(), 0, 1);
  let y8: DurakState = duApply(st8q, { t: DU_ACT_ATK, card: 1 });
  y8 = duApply(y8, { t: DU_ACT_DEF, card: 9 });
  t8 = t8 && y8.phase === DU_PH_ADD && duActor(y8) === 0;
  y8 = duApply(y8, { t: DU_ACT_PASS, card: -1 });
  t8 = t8 && y8.phase === DU_PH_ADD && duActor(y8) === 2;
  y8 = duApply(y8, { t: DU_ACT_PASS, card: -1 });
  t8 = t8 && y8.phase === DU_PH_ATK0 && y8.attacker === 1 && y8.defender === 2 && y8.deck.length === 0 && y8.hands[0].indexOf(33) >= 0 && y8.hands[2].indexOf(32) >= 0 && y8.hands[1].indexOf(0) >= 0;
  // t9 终局：出局时机、最后持牌者输、和棋、收牌后攻击者出局轮转
  const e1: DurakState = duCustom(2, [[5], [9]], [], 0, 1);
  const e1r: DurakState = duApply(duApply(e1, { t: DU_ACT_ATK, card: 5 }), { t: DU_ACT_DEF, card: 9 });
  const e2: DurakState = duCustom(2, [[5, 6], [9]], [], 0, 1);
  const e2r: DurakState = duApply(duApply(e2, { t: DU_ACT_ATK, card: 5 }), { t: DU_ACT_DEF, card: 9 });
  const e3: DurakState = duCustom(2, [[5], [9, 13]], [], 0, 1);
  const e3r: DurakState = duApply(duApply(e3, { t: DU_ACT_ATK, card: 5 }), { t: DU_ACT_DEF, card: 9 });
  const e4: DurakState = duCustom(2, [[5], [9, 13]], [], 0, 1);
  const e4r: DurakState = duApply(duApply(e4, { t: DU_ACT_ATK, card: 5 }), { t: DU_ACT_TAKE, card: -1 });
  const e5: DurakState = duCustom(3, [[5], [9, 13], [17, 18]], [], 0, 1);
  const e5r: DurakState = duApply(duApply(e5, { t: DU_ACT_ATK, card: 5 }), { t: DU_ACT_TAKE, card: -1 });
  const e6: DurakState = duCustom(3, [[5, 1], [9, 13], [17, 18]], [], 0, 1);
  const e6r: DurakState = duApply(duApply(e6, { t: DU_ACT_ATK, card: 5 }), { t: DU_ACT_TAKE, card: -1 });
  const t9: boolean = e1r.phase === DU_PH_OVER && e1r.winner === 2 && e1r.loser === -1 && e1r.out[0] === true && e1r.out[1] === true
    && e2r.phase === DU_PH_OVER && e2r.winner === 1 && e2r.loser === 0 && e2r.out[1] === true && e2r.out[0] === false
    && e3r.phase === DU_PH_OVER && e3r.winner === 0 && e3r.loser === 1 && e3r.out[0] === true && e3r.out[1] === false
    && e4r.phase === DU_PH_OVER && e4r.winner === 0 && e4r.loser === 1 && e4r.hands[1].length === 3 && e4r.out[0] === true
    && e5r.phase === DU_PH_ATK0 && e5r.out[0] === true && e5r.attacker === 2 && e5r.defender === 1 && e5r.hands[1].length === 3 && e5r.loser === -1
    && e6r.phase === DU_PH_ATK0 && e6r.out[0] === false && e6r.attacker === 2 && e6r.defender === 0 && e6r.hands[1].length === 3 && e6r.bouts === 1 && e6r.loser === -1;
  // t10 AI：合法、确定性、终局
  let t10: boolean = true;
  for (let n = 2; n <= 5; n++) {
    for (let gi = 0; gi < 12; gi++) {
      let gs: DurakState = duNewGame(n, 9000 + n * 101 + gi * 37);
      let guard: number = 0; let legalOk: boolean = true;
      while (gs.phase !== DU_PH_OVER && guard < 800) {
        guard += 1;
        const legal: DurakAct[] = duLegal(gs);
        const actor: number = duActor(gs);
        const act: DurakAct = duAiAct(gs, (guard + actor + gi) % 3, 12345 + gi);
        if (!duInLegal(legal, act)) { legalOk = false; break; }
        const pm: number = gs.moves;
        gs = duApply(gs, act);
        if (gs.moves !== pm + 1) { legalOk = false; break; }
      }
      if (!legalOk || gs.phase !== DU_PH_OVER || guard >= 800 || gs.winner < 0 || gs.winner > 2) { t10 = false; }
    }
  }
  // hint 合法且不改状态
  const hh: DurakState = duNewGame(3, 4242);
  const hLegal: DurakAct[] = duLegal(hh);
  const hAct: DurakAct = duHintAct(hh, 2);
  t10 = t10 && duInLegal(hLegal, hAct) && hh.moves === 0 && hh.ta.length === 0;
  const arr: boolean[] = [t1, t2, t3, t4, t5, t6, t7, t8, t9, t10];
  let np: number = 0;
  for (let i = 0; i < arr.length; i++) { if (arr[i]) { np += 1; } }
  const line: string = 't1=' + t1 + ' t2=' + t2 + ' t3=' + t3 + ' t4=' + t4 + ' t5=' + t5 + ' t6=' + t6 + ' t7=' + t7 + ' t8=' + t8 + ' t9=' + t9 + ' t10=' + t10;
  return { pass: np, fail: arr.length - np, line: line };
}

@Component
export struct GDurak {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private hand: number[] = [];
  @State private oppN: number[] = [];
  @State private oppOut: boolean[] = [];
  @State private deckN: number = 36;
  @State private trumpV: number = 0;
  @State private attackerV: number = 0;
  @State private defenderV: number = 0;
  @State private taV: number[] = [];
  @State private tdV: number[] = [];
  @State private limitV: number = 6;
  @State private phaseV: number = 0;
  @State private actorV: number = 0;
  @State private discardN: number = 0;
  @State private movesV: number = 0;
  @State private nPlayers: number = 2;
  @State private over: boolean = false;
  @State private winnerV: number = -1;
  @State private hintsLeft: number = 2;
  @State private hintsUsed: number = 0;
  @State private undos: number = 0;
  @State private undoCount: number = 0;
  @State private msg: string = '';
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;
  @State private hintCard: number = -1;
  @State private hintOther: number = 0;

  private st: DurakState = duNewGame(2, 1);
  private undoStack: DurakState[] = [];
  private diff: number = 1;
  private aiSalt: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;
  private gen: number = 0;

  aboutToAppear(): void { LanRace.noteStart(); this.reset(); setTimeout(() => { this.runSelfTest(); }, 80); }
  onRestart(): void { this.reset(); }

  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private cardsDark(): boolean { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)); }
  private accentInk(): string { return this.cardsDark() ? '#FDBA74' : '#B45309'; }
  private range(n: number): number[] { const out: number[] = []; for (let i = 0; i < n; i++) { out.push(i); } return out; }
  private fill(t: string, a0: string): string { return t.split('{0}').join(a0); }
  private fill2(t: string, a0: string, a1: string): string { return t.split('{0}').join(a0).split('{1}').join(a1); }
  private seatName(seat: number): string { if (seat === 0) { return TG('你'); } return this.fill(TG('电脑 {0}'), String(seat)); }
  private suitColor(c: number): string { if (duIsRed(c)) { return this.cardsDark() ? '#FCA5A5' : '#C81E1E'; } return this.cardsDark() ? '#E5EAF2' : '#111827'; }

  private sync(): void {
    this.hand = this.st.hands[0].slice();
    const oc: number[] = []; const oo: boolean[] = [];
    for (let s = 1; s < this.st.n; s++) { oc.push(this.st.hands[s].length); oo.push(this.st.out[s]); }
    this.oppN = oc; this.oppOut = oo;
    this.deckN = this.st.deck.length; this.trumpV = this.st.trump;
    this.attackerV = this.st.attacker; this.defenderV = this.st.defender;
    this.taV = this.st.ta.slice(); this.tdV = this.st.td.slice(); this.limitV = this.st.limit;
    this.phaseV = this.st.phase; this.actorV = duActor(this.st);
    this.discardN = this.st.discard.length; this.movesV = this.st.moves;
    this.over = this.st.phase === DU_PH_OVER; this.winnerV = this.st.winner;
    this.tickN += 1;
  }
  private applyState(ns: DurakState): void { this.st = ns; this.sync(); }

  private kindStr(ph: number): string { return ph === DU_PH_ATK0 ? 'atk0' : (ph === DU_PH_DEF ? 'def' : (ph === DU_PH_ADD ? 'add' : (ph === DU_PH_TAKEN ? 'taken_add' : 'over'))); }
  private legalLabels(): string[] {
    const lg: DurakAct[] = duLegal(this.st); const out: string[] = [];
    for (let i = 0; i < lg.length; i++) {
      const a: DurakAct = lg[i];
      if (a.t === DU_ACT_TAKE) { out.push('TAKE'); } else if (a.t === DU_ACT_PASS) { out.push('PASS'); } else { out.push(duLabel(a.card)); }
    }
    return out;
  }
  private joinLabels(arr: number[]): string { const s: string[] = []; for (let i = 0; i < arr.length; i++) { s.push(duLabel(arr[i])); } return s.join(','); }
  private tableLabels(): string {
    const s: string[] = [];
    for (let i = 0; i < this.st.ta.length; i++) { s.push(duLabel(this.st.ta[i])); if (this.st.td[i] >= 0) { s.push(duLabel(this.st.td[i])); } }
    return s.join(',');
  }

  private reset(n?: number): void {
    this.gen += 1;
    if (n !== undefined && n !== null && n >= 2 && n <= DU_NMAX) { this.nPlayers = n; }
    this.diff = GameDiff.of('durak');
    this.hintsLeft = this.diff <= 0 ? 3 : (this.diff === 1 ? 2 : 1);
    this.hintsUsed = 0; this.undos = 0; this.undoStack = []; this.undoCount = 0;
    this.showHelp = false; this.hintCard = -1; this.hintOther = 0;
    this.aiSalt = (Date.now() % 100000) + 1;
    this.startedAt = Date.now();
    const seed: number = ((Date.now() % 2147483647) + 1);
    this.st = duNewGame(this.nPlayers, seed);
    this.sync();
    this.msg = '';
    console.info('DURAK_START diff=' + String(this.diff) + ' players=' + String(this.nPlayers) + ' trump=' + DU_SUIT_LETTER[this.st.trump] + ' seed=' + String(seed));
    this.afterState();
  }

  private afterState(): void {
    if (this.st.phase === DU_PH_OVER) { this.finish(); return; }
    const actor: number = duActor(this.st);
    this.actorV = actor;
    if (actor === 0) { this.humanTurn(); return; }
    this.msg = this.fill(TG('等待{0}行动…'), this.seatName(actor));
    this.aiTurn();
  }
  private humanTurn(): void {
    this.hintCard = -1; this.hintOther = 0;
    if (this.st.phase === DU_PH_ATK0) { this.msg = TG('请选择要出的牌。'); }
    else if (this.st.phase === DU_PH_DEF) { this.msg = TG('请用更大的同花色牌或将牌压过。'); }
    else { this.msg = TG('请选择要添的牌，或点「够了」。'); }
    console.info('DURAK_TURN who=you kind=' + this.kindStr(this.st.phase) + ' legal=' + this.legalLabels().join('|') + ' hand=' + this.joinLabels(this.st.hands[0]) + ' table=' + this.tableLabels());
  }
  private aiTurn(): void {
    const g: number = this.gen;
    setTimeout(() => {
      if (g !== this.gen) { return; }
      if (this.st.phase === DU_PH_OVER) { return; }
      if (duActor(this.st) === 0) { this.humanTurn(); return; }
      this.aiStep();
    }, 480);
  }
  private aiStep(): void {
    const actor: number = duActor(this.st);
    const act: DurakAct = duAiAct(this.st, this.diff, this.aiSalt);
    const legalNow: DurakAct[] = duLegal(this.st);
    let hadDef: boolean = false;
    for (let i = 0; i < legalNow.length; i++) { if (legalNow[i].t === DU_ACT_DEF) { hadDef = true; } }
    const boutsBefore: number = this.st.bouts;
    const discBefore: number = this.st.discard.length;
    let tblCnt: number = 0;
    for (let i = 0; i < this.st.ta.length; i++) { tblCnt += 1; if (this.st.td[i] >= 0) { tblCnt += 1; } }
    let handBefore: number = 0;
    for (let s = 0; s < this.st.n; s++) { if (s !== actor) { handBefore += this.st.hands[s].length; } }
    const ns: DurakState = duApply(this.st, act);
    const an: string = act.t === DU_ACT_ATK ? 'atk' : (act.t === DU_ACT_DEF ? 'def' : (act.t === DU_ACT_ADD ? 'add' : (act.t === DU_ACT_TAKE ? 'take' : 'pass')));
    console.info('DURAK_AI seat=' + String(actor) + ' act=' + an + ' card=' + (act.card >= 0 ? duLabel(act.card) : '-'));
    this.applyState(ns);
    if (ns.bouts !== boutsBefore) {
      console.info('DURAK_BOUT result=' + (ns.discard.length > discBefore ? 'beaten' : 'taken') + ' attacker=' + String(ns.attacker) + ' defender=' + String(ns.defender) + ' cards=' + String(tblCnt) + ' deck=' + String(ns.deck.length));
    }
    const nm: string = this.seatName(actor);
    if (act.t === DU_ACT_ATK) { this.msg = this.fill2(TG('{0} 出了 {1}。'), nm, duLabel(act.card)); }
    else if (act.t === DU_ACT_DEF) { this.msg = this.fill2(TG('{0} 出了 {1}。'), nm, duLabel(act.card)); }
    else if (act.t === DU_ACT_ADD) { this.msg = this.fill2(TG('{0} 添了 {1}。'), nm, duLabel(act.card)); }
    else if (act.t === DU_ACT_TAKE) { this.msg = hadDef ? this.fill(TG('{0} 收下了桌面上的牌。'), nm) : this.fill(TG('{0} 没有能压的牌，收下了。'), nm); }
    if (ns.phase === DU_PH_OVER) { this.finish(); return; }
    this.afterState();
  }
  private humanApply(act: DurakAct, hintUse: number): void {
    if (this.over || duActor(this.st) !== 0) { return; }
    const legal: DurakAct[] = duLegal(this.st);
    if (!duInLegal(legal, act)) { return; }
    this.undoStack.push(duClone(this.st));
    this.undoCount = this.undoStack.length;
    const boutsBefore: number = this.st.bouts;
    const discBefore: number = this.st.discard.length;
    let tblCnt: number = 0;
    for (let i = 0; i < this.st.ta.length; i++) { tblCnt += 1; if (this.st.td[i] >= 0) { tblCnt += 1; } }
    const ns: DurakState = duApply(this.st, act);
    const an: string = act.t === DU_ACT_ATK ? 'atk' : (act.t === DU_ACT_DEF ? 'def' : (act.t === DU_ACT_ADD ? 'add' : (act.t === DU_ACT_TAKE ? 'take' : 'pass')));
    console.info('DURAK_HUMAN act=' + an + ' card=' + (act.card >= 0 ? duLabel(act.card) : '-') + ' hintUse=' + String(hintUse) + ' undo=0');
    this.applyState(ns);
    this.hintCard = -1; this.hintOther = 0;
    if (ns.bouts !== boutsBefore) {
      console.info('DURAK_BOUT result=' + (ns.discard.length > discBefore ? 'beaten' : 'taken') + ' attacker=' + String(ns.attacker) + ' defender=' + String(ns.defender) + ' cards=' + String(tblCnt) + ' deck=' + String(ns.deck.length));
    }
    Haptics.tick();
    if (ns.phase === DU_PH_OVER) { this.finish(); return; }
    this.afterState();
  }
  private onCardTap(card: number): void {
    if (this.over || duActor(this.st) !== 0) { return; }
    const ph: number = this.st.phase;
    const legal: DurakAct[] = duLegal(this.st);
    if (ph === DU_PH_ATK0) {
      const act: DurakAct = { t: DU_ACT_ATK, card: card };
      if (duInLegal(legal, act)) { this.humanApply(act, this.hintCard === card ? 1 : 0); }
      return;
    }
    if (ph === DU_PH_DEF) {
      const act2: DurakAct = { t: DU_ACT_DEF, card: card };
      if (duInLegal(legal, act2)) { this.humanApply(act2, this.hintCard === card ? 1 : 0); }
      else { this.msg = TG('这张牌压不过。'); this.tickN += 1; Haptics.tick(); }
      return;
    }
    if (ph === DU_PH_ADD || ph === DU_PH_TAKEN) {
      const act3: DurakAct = { t: DU_ACT_ADD, card: card };
      if (duInLegal(legal, act3)) { this.humanApply(act3, this.hintCard === card ? 1 : 0); return; }
      const rs: number[] = duTableRanks(this.st);
      if (this.st.ta.length >= this.st.limit) { this.msg = TG('本轮添牌已达上限。'); }
      else if (rs.indexOf(duRank(card)) < 0) { this.msg = TG('这张牌和桌面上的牌点数不同，不能添。'); }
      else { this.msg = TG('这张牌现在不能出。'); }
      this.tickN += 1; Haptics.tick();
    }
  }
  private onTake(): void {
    if (this.over || duActor(this.st) !== 0 || this.st.phase !== DU_PH_DEF) { return; }
    this.humanApply({ t: DU_ACT_TAKE, card: -1 }, this.hintOther === 1 ? 1 : 0);
  }
  private onPass(): void {
    if (this.over || duActor(this.st) !== 0) { return; }
    if (this.st.phase !== DU_PH_ADD && this.st.phase !== DU_PH_TAKEN) { return; }
    this.humanApply({ t: DU_ACT_PASS, card: -1 }, this.hintOther === 2 ? 1 : 0);
  }
  private undo(): void {
    if (this.over || duActor(this.st) !== 0 || this.undoStack.length === 0) { return; }
    this.gen += 1;
    const prev: DurakState = this.undoStack.pop() as DurakState;
    this.undoCount = this.undoStack.length;
    this.undos += 1;
    this.hintCard = -1; this.hintOther = 0;
    this.applyState(duClone(prev));
    console.info('DURAK_UNDO undos=' + String(this.undos) + ' left=' + String(this.undoStack.length));
    Haptics.tick();
    this.afterState();
  }
  private hintNow(): void {
    if (this.over || duActor(this.st) !== 0) { return; }
    if (this.hintsLeft <= 0) { this.msg = TG('提示次数用完了，靠你自己啦！'); this.tickN += 1; Haptics.tick(); return; }
    const act: DurakAct = duHintAct(this.st, this.diff);
    this.hintsLeft -= 1; this.hintsUsed += 1;
    this.hintCard = -1; this.hintOther = 0;
    const an: string = act.t === DU_ACT_ATK ? 'atk' : (act.t === DU_ACT_DEF ? 'def' : (act.t === DU_ACT_ADD ? 'add' : (act.t === DU_ACT_TAKE ? 'take' : 'pass')));
    console.info('DURAK_HINT act=' + an + ' card=' + (act.card >= 0 ? duLabel(act.card) : '-'));
    if (act.t === DU_ACT_ATK && act.card >= 0) { this.hintCard = act.card; this.msg = this.fill(TG('建议：出牌 {0}'), duLabel(act.card)); }
    else if (act.t === DU_ACT_DEF && act.card >= 0) { this.hintCard = act.card; this.msg = this.fill(TG('建议：压牌 {0}'), duLabel(act.card)); }
    else if (act.t === DU_ACT_ADD && act.card >= 0) { this.hintCard = act.card; this.msg = this.fill(TG('建议：添牌 {0}'), duLabel(act.card)); }
    else if (act.t === DU_ACT_TAKE) { this.hintOther = 1; this.msg = TG('建议：收牌'); }
    else { this.hintOther = 2; this.msg = TG('建议：够了'); }
    this.tickN += 1; Haptics.tick();
  }
  private finish(): void {
    const w: number = this.st.winner; const loser: number = this.st.loser;
    let m: string = '';
    if (w === 2) { m = TG('所有牌都打光了，和棋。'); }
    else if (w === 0) { m = this.fill(TG('你打光了手牌，{0}成了傻瓜！'), this.seatName(loser)); }
    else { m = TG('你成了最后的傻瓜。'); }
    this.msg = m + ' ' + TG('已到终局，点击「重开」再来一局。');
    console.info('DURAK_END winner=' + (w === 0 ? 'you' : (w === 1 ? 'ai' : 'draw')) + ' players=' + String(this.st.n) + ' trump=' + DU_SUIT_LETTER[this.st.trump] + ' moves=' + String(this.st.moves) + ' bouts=' + String(this.st.bouts) + ' hints=' + String(this.hintsUsed) + ' undos=' + String(this.undos));
    LanRace.noteDone();
    if (!this.testing) {
      const score: number = w === 0 ? Math.max(20, 100 - 5 * this.hintsUsed - 10 * this.undos) : (w === 2 ? 40 : 20);
      this.onFinish({ gameId: 'durak', solved: w === 0, score: score, durationMs: Date.now() - this.startedAt });
    }
  }
  private runSelfTest(): void {
    this.testing = true;
    const res: DurakTest = duSelfTest();
    console.info('DURAKTEST self=' + (res.fail === 0 ? 'PASS' : 'FAIL') + ' groups=' + String(res.pass) + '/' + String(res.pass + res.fail) + ' ' + res.line);
    this.testing = false;
  }

  private roleLine(): string {
    const a: number = this.st.attacker; const d: number = this.st.defender;
    if (a === 0 && d > 0) { return this.fill(TG('你攻击 · {0} 防守'), this.seatName(d)); }
    if (a > 0 && d === 0) { return this.fill(TG('{0} 攻击 · 你防守'), this.seatName(a)); }
    return this.fill2(TG('{0} 攻击 · {1} 防守'), this.seatName(a), this.seatName(d));
  }
  private statusText(): string {
    if (this.over) { return this.winnerV === 2 ? TG('和棋') : (this.winnerV === 0 ? TG('你赢了！') : TG('你输了')); }
    const actor: number = this.actorV;
    if (actor === 0) {
      if (this.st.phase === DU_PH_ATK0) { return TG('轮到你出牌'); }
      if (this.st.phase === DU_PH_DEF) { return TG('轮到你压牌'); }
      return TG('轮到你添牌');
    }
    return this.fill(TG('等待{0}行动…'), this.seatName(actor));
  }
  private deckText(): string { return this.deckN > 0 ? this.fill(TG('牌堆 {0} 张'), String(this.deckN)) : TG('牌堆已空。'); }
  private hintBorderW(c: number): number { return this.hintCard === c ? 2.5 : 1; }
  private hintBorderC(c: number): string { return this.hintCard === c ? '#F59E0B' : '#9A8F7D'; }
  private hintBg(c: number): string { return this.hintCard === c ? '#FFF3C4' : '#FFFDF5'; }

  @Builder
  private cardBox(c: number, w: number, h: number) {
    Stack() {
      Text(duLabel(c)).fontSize(w >= 46 ? 15 : 13).fontWeight(FontWeight.Bold).fontColor(duIsRed(c) ? '#C81E1E' : '#111827').maxLines(1)
    }.width(w).height(h).backgroundColor(this.hintBg(c)).borderRadius(8).border({ width: this.hintBorderW(c), color: this.hintBorderC(c) }).alignContent(Alignment.Center)
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_durak')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('杜拉克')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('俄罗斯传统攻防牌戏：出牌、压牌、收牌，最后手里还有牌的人就是傻瓜！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Row({ space: 6 }) {
            Text(this.statusText()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)
            Text('·').fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            Text(this.roleLine()).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center)

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
            Text(TG('将牌') + ' ' + DU_SUIT_SYM[this.trumpV]).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.suitColor(this.trumpV)).margin({ left: 4, right: 4 })
            Text(this.deckText()).fontSize(FontSize.xs).fontColor(this.skSoft()).margin({ left: 4, right: 4 })
            Text(this.fill(TG('弃牌 {0} 张'), String(this.discardN))).fontSize(FontSize.xs).fontColor(this.skSoft()).margin({ left: 4, right: 4 })
            Text(this.fill(TG('上限 {0} 张'), String(this.limitV))).fontSize(FontSize.xs).fontColor(this.skSoft()).margin({ left: 4, right: 4 })
          }.width('100%')

          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%').height(44)

          Row({ space: 4 }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over && this.actorV === 0).onClick(() => { this.hintNow(); })
            Button(TG('撤销')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over && this.actorV === 0 && this.undoCount > 0).onClick(() => { this.undo(); })
            Button(TG('重开')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.reset(); })
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }.width('100%')

          Row({ space: 6 }) {
            ForEach(this.range(4), (k: number) => {
              Text(TG('{n} 人').split('{n}').join(String(k + 2))).fontSize(FontSize.xs)
                .fontWeight(this.nPlayers === k + 2 ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.nPlayers === k + 2 ? '#FFFFFF' : this.skInk())
                .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                .backgroundColor(this.nPlayers === k + 2 ? Palette.violet : this.theme.surfaceAlt).borderRadius(999)
                .opacity((this.over || this.movesV === 0) ? 1 : 0.45)
                .onClick(() => { if (this.over || this.movesV === 0) { Haptics.tap(); this.reset(k + 2); } })
            }, (k: number) => 'p' + String(k) + '_' + String(this.nPlayers) + '_' + String(this.tickN))
          }.width('100%').justifyContent(FlexAlign.Center)

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
            ForEach(this.range(this.nPlayers - 1), (k: number) => {
              Row({ space: 4 }) {
                Stack() {}.width(18).height(26).backgroundColor('#3B4A7A').borderRadius(4).border({ width: 1, color: '#C7D2FE' })
                Column() {
                  Text(this.seatName(k + 1)).fontSize(FontSize.micro).fontColor(this.skSoft()).maxLines(1)
                  Text(this.oppOut.length > k && this.oppOut[k] ? TG('已出局') : (String(this.oppN.length > k ? this.oppN[k] : 0) + ' ' + TG('张'))).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
                }.alignItems(HorizontalAlign.Start)
              }.padding({ left: 6, right: 8, top: 3, bottom: 3 }).backgroundColor(this.theme.surfaceAlt).borderRadius(10).margin(3)
            }, (k: number) => 'o' + String(k) + '_' + String(this.tickN))
          }.width('100%')

          Stack() {
            if (this.taV.length === 0) {
              Text(TG('桌面还没有牌。')).fontSize(FontSize.sm).fontColor(this.skSoft()).maxLines(1)
            } else {
              Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
                ForEach(this.taV, (a: number, idx: number) => {
                  Row({ space: 2 }) {
                    this.cardBox(a, 42, 58)
                    if (this.tdV.length > idx && this.tdV[idx] >= 0) {
                      this.cardBox(this.tdV[idx], 42, 58)
                    } else {
                      Blank().width(42).height(58)
                    }
                  }.margin(3)
                }, (a: number, idx: number) => 'tb' + String(idx) + '_' + String(a) + '_' + String(this.tickN))
              }.width('100%')
            }
          }.width('100%').constraintSize({ minHeight: 76 }).padding({ top: 6, bottom: 6 }).backgroundColor(this.theme.surface).borderRadius(12)

          if (!this.over && this.actorV === 0 && this.phaseV === DU_PH_DEF) {
            Button(TG('收牌')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor(this.hintOther === 1 ? '#D97706' : '#B91C1C').height(38).width('100%').borderRadius(10)
              .onClick(() => { this.onTake(); })
          }
          if (!this.over && this.actorV === 0 && (this.phaseV === DU_PH_ADD || this.phaseV === DU_PH_TAKEN)) {
            Button(TG('够了')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor(this.hintOther === 2 ? '#D97706' : '#2563EB').height(38).width('100%').borderRadius(10)
              .onClick(() => { this.onPass(); })
          }

          Text(TG('你的手牌')).fontSize(FontSize.xs).fontColor(this.skSoft()).width('100%').textAlign(TextAlign.Center)
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
            ForEach(this.hand, (c: number) => {
              Stack() { this.cardBox(c, 46, 64) }.margin(3).onClick(() => { this.onCardTap(c); })
            }, (c: number) => 'h' + String(c) + '_' + String(this.tickN))
          }.width('100%')

          if (this.over) {
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(40).width('100%').borderRadius(12)
              .onClick(() => { Haptics.tap(); this.reset(); })
          }

          if (this.showHelp) {
            Text(TG('牌组与目标：36 张牌（四种花色的 6 到 A），2 到 5 人同玩，每人先发 6 张；牌堆最底一张翻开，它的花色就是将牌。谁先出完手牌谁就安全离场，最后手里还有牌的人就是「傻瓜」并输掉。') + '\n\n' + TG('攻防：手中持有最小将牌的人先攻，其下一位为守方；若无人持将牌则由你先攻。攻方出一张牌，守方须用更大的同花色牌或任意将牌压过；压不住或不愿压就点「收牌」，把桌面上的牌全部收进手里。守方压住后，攻方可以继续添出与桌面牌点数相同的牌（攻击牌或已压的防御牌都算）；3 人及以上时，其他玩家按顺时针依次也可以添牌。') + '\n\n' + TG('上限、补牌与轮转：单轮最多 6 张攻击牌；守方开局手牌不足 6 张时，上限等于其手牌数。守方宣布收牌后，攻方仍可再添同点数的牌，随后守方收走桌面全部牌；若守方压住全部来牌，桌面牌进弃牌堆。无论收牌还是压住，下一轮都由守方左手位（顺时针下一位在局玩家）先攻，其左手位成为新守方（两人局即原攻方再攻、原守方再守）。每轮结束按「攻方先、其他攻方居中、守方最后」的顺序，给手牌不足 6 张的人从牌堆补到 6 张；牌堆抽完后，打光手牌的人出局，不再补牌。') + '\n\n' + TG('边界与计分：若牌堆耗尽时所有人的手牌同时打光，判和棋。每用一次提示 −5 分，每撤销一步 −10 分；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20，和 = 40。'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(40)
          }
        }
        .width('100%').constraintSize({ maxWidth: 430 })
        .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.sm })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%').height('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring).align(Alignment.Top)
    }
    .width('100%').height('100%')
  }
}
