/**
 * 三合牌 / Triad（#436，LOGIC 属性卡牌·模式识别；单人解谜，精确求解器提示）
 *
 * 原创规则（本作口径，页脚/HowTo/报告一致）：
 *   牌堆：81 张互不相同的牌，每张由四项属性各三选一组成——颜色（紫/橙/青）、形状（圆 ●/三角 ▲/方 ■）、数量（1/2/3）、大小（小/中/大）。
 *   三合：任选三张牌，若四项属性分别都满足「三张全同」或「三张全异」，即为一个三合。四项独立判定，可全同与全异混合。
 *   盘面：12 格，开局发 12 张，其余为牌堆。点击 3 张牌判定：
 *     · 三合：+3 分，三张移出盘面并从牌堆补回空位（牌堆不足则留空）。
 *     · 不是三合：−1 分（最低 0），记一次失误，清空选择重来。
 *   无三合：补牌后若盘面 12 张里没有三合，但剩余牌（盘面+牌堆）整体仍存在三合，则自动重排并把有解的 12 张（不足则全部）发上盘面；
 *           若剩余全部牌里已不存在任何三合，则本局结束。盘面会一直给玩家可找的三合。
 *   终局：剩余牌为空（全清）额外 +10；全程零失误额外 +5。本作单人解谜，自然结束即通关（solved=true）；分数 = 三合数×3 + 奖励（错选已扣）。
 *   难度（GameDiff.of('triad')）：简单 牌堆共 36 张 / 提示 3 次；普通 54 张 / 提示 2 次；困难 81 张 / 提示 1 次。
 *   提示：用精确枚举求解器找出盘面上一组三合并高亮 3 张；同时用「为什么」讲解逐项给出四项关系
 *         （`颜色 ≠ · 形状 = · 数量 ≠ · 大小 ≠`，`=` 三张全同 / `≠` 三张全异；顺序固定 颜色/形状/数量/大小），
 *         不代选、不扣分、次数用完提示用尽文案；只读取当前公开盘面。
 *   求解器：三合判定纯函数 triadIsSet；triadFind 枚举全部三张组合返回首组（升序）；全牌堆 81 张共有 1080 组三合（自测 t2 可复算）。
 *   随机：Park–Miller 16807 确定性洗牌；测试种子固定。AI/提示只读取当前公开盘面，不作弊。
 *   日志：TRIAD_START diff hintsMax total seed board=..；TRIAD_FOUND a b c cards found score remaining deck board=..；
 *         TRIAD_WRONG a b c penalty mistakes score；TRIAD_REDEAL remaining board=.. deck=..；TRIAD_HINT a b c cards hintsLeft rel=四项关系；
 *         TRIAD_END solved cleared score found mistakes remaining hintsUsed diff bonus reason；TRIADTEST self=PASS t1..t8 ms=..。
 *   自测：t1 牌堆 81 唯一/分布 27×3/判定夹具/关系夹具；t2 全牌堆 1080 组三合穷举；t3 求解器合法与无解；t4 同种子确定/异种子不同；
 *         t5 三档牌数/提示与初始 54 张；t6 错选扣分下限与清零；t7 提示高亮合法 + 讲解文案逐字符合关系与扣次数/用尽文案；t8 自动求解整局通关、守恒、计分与零失误奖励。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

/** 形状：圆 / 三角 / 方 */
const TR_SHAPE_GLYPHS: string[] = ['●', '▲', '■'];
/** 大小：小 / 中 / 大（字号 vp） */
const TR_FONT_VP: number[] = [13, 18, 24];
const TR_COLOR_DARK: string[] = ['#B49CFF', '#F2B45A', '#4FD1C5'];
const TR_COLOR_LIGHT: string[] = ['#6B46C1', '#9A5B00', '#0B6E63'];
const TR_TOTAL_CARDS: number = 81;
const TR_BOARD_SLOTS: number = 12;

export function trColor(card: number): number { return Math.floor(card / 27); }
export function trShape(card: number): number { return Math.floor((card % 27) / 9); }
export function trCount(card: number): number { return Math.floor((card % 9) / 3) + 1; }
export function trSize(card: number): number { return card % 3; }

/** 四项属性分别三值全同或全异 */
export function triadIsSet(a: number, b: number, c: number): boolean {
  const ca: number = trColor(a); const cb: number = trColor(b); const cc: number = trColor(c);
  if (!((ca === cb && cb === cc) || (ca !== cb && ca !== cc && cb !== cc))) { return false; }
  const sa: number = trShape(a); const sb: number = trShape(b); const sc: number = trShape(c);
  if (!((sa === sb && sb === sc) || (sa !== sb && sa !== sc && sb !== sc))) { return false; }
  const na: number = trCount(a); const nb: number = trCount(b); const nc: number = trCount(c);
  if (!((na === nb && nb === nc) || (na !== nb && na !== nc && nb !== nc))) { return false; }
  const za: number = trSize(a); const zb: number = trSize(b); const zc: number = trSize(c);
  if (!((za === zb && zb === zc) || (za !== zb && za !== zc && zb !== zc))) { return false; }
  return true;
}

/** 四项关系串（仅用于合法三合的四项同/异讲解）：依次 颜色/形状/数量/大小；三张全同 → '='，否则 → '≠'（合法三合时即全异）。 */
export function triadRelation(a: number, b: number, c: number): string {
  const rels: string[] = [];
  const ca: number = trColor(a); const cb: number = trColor(b); const cc: number = trColor(c);
  rels.push((ca === cb && cb === cc) ? '=' : '≠');
  const sa: number = trShape(a); const sb: number = trShape(b); const sc: number = trShape(c);
  rels.push((sa === sb && sb === sc) ? '=' : '≠');
  const na: number = trCount(a); const nb: number = trCount(b); const nc: number = trCount(c);
  rels.push((na === nb && nb === nc) ? '=' : '≠');
  const za: number = trSize(a); const zb: number = trSize(b); const zc: number = trSize(c);
  rels.push((za === zb && zb === zc) ? '=' : '≠');
  return rels.join(',');
}

/** 在一列牌码中枚举三张组合，返回按 (i,j,k) 字典序找到的第一组三合；无则 []。空位 -1 自动忽略。 */
export function triadFind(cards: number[]): number[] {
  const n: number = cards.length;
  for (let i = 0; i < n - 2; i++) {
    if (cards[i] < 0) { continue; }
    for (let j = i + 1; j < n - 1; j++) {
      if (cards[j] < 0) { continue; }
      for (let k = j + 1; k < n; k++) {
        if (cards[k] < 0) { continue; }
        if (triadIsSet(cards[i], cards[j], cards[k])) { return [i, j, k]; }
      }
    }
  }
  return [];
}

/** 统计一列牌码中所有三合组合数（穷举；全 81 张牌应为 1080） */
export function triadCountAll(cards: number[]): number {
  const n: number = cards.length; let total: number = 0;
  for (let i = 0; i < n - 2; i++) {
    if (cards[i] < 0) { continue; }
    for (let j = i + 1; j < n - 1; j++) {
      if (cards[j] < 0) { continue; }
      for (let k = j + 1; k < n; k++) {
        if (cards[k] < 0) { continue; }
        if (triadIsSet(cards[i], cards[j], cards[k])) { total += 1; }
      }
    }
  }
  return total;
}

/** 日志用牌码属性串，如 0-0-1-0 */
export function triadCodeText(card: number): string {
  if (card < 0) { return '--'; }
  return String(trColor(card)) + '-' + String(trShape(card)) + '-' + String(trCount(card)) + '-' + String(trSize(card));
}

@Component
export struct GTriad {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1];
  @State private selected: number[] = [];
  @State private hintSlots: number[] = [];
  @State private score: number = 0;
  @State private found: number = 0;
  @State private mistakes: number = 0;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private deckLeft: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';

  private deck: number[] = [];
  private diff: number = 1;
  private rngState: number = 1;
  private seed: number = 1;
  private startedAt: number = 0;
  private lastRedeal: boolean = false;
  private testing: boolean = false;
  private testSeed: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 随机 / 配置 ─────────

  private deckSizeOf(diff: number): number { return diff <= 0 ? 36 : (diff === 1 ? 54 : 81); }

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private nextRandom(): number {
    this.rngState = (this.rngState * 16807) % 2147483647;
    return this.rngState;
  }

  private shuffleInPlace(arr: number[]): void {
    for (let i = arr.length - 1; i > 0; i--) {
      const j: number = this.nextRandom() % (i + 1);
      const tmp: number = arr[i]; arr[i] = arr[j]; arr[j] = tmp;
    }
  }

  private overNow(): boolean { return this.over; }

  private remainingCount(): number {
    let n: number = this.deck.length;
    for (let i = 0; i < this.board.length; i++) { if (this.board[i] >= 0) { n += 1; } }
    return n;
  }

  private boardCode(): string {
    const parts: string[] = [];
    for (let i = 0; i < this.board.length; i++) { parts.push(String(this.board[i])); }
    return parts.join(',');
  }

  private deckCode(): string {
    const parts: string[] = [];
    for (let i = 0; i < this.deck.length; i++) { parts.push(String(this.deck[i])); }
    return parts.join(',');
  }

  // ───────── 发牌 / 重排 / 终局 ─────────

  private assignPool(pool: number[]): void {
    const take: number = Math.min(TR_BOARD_SLOTS, pool.length);
    const nb: number[] = [];
    for (let i = 0; i < TR_BOARD_SLOTS; i++) { nb.push(i < take ? pool[i] : -1); }
    const dk: number[] = [];
    for (let i = take; i < pool.length; i++) { dk.push(pool[i]); }
    this.board = nb; this.deck = dk;
  }

  /** 从全部剩余牌重排：随机洗牌最多 160 次直到盘面出现三合；极端情况直接把一组三合置于盘面前三格，保证有解。 */
  private redealPool(pool: number[]): void {
    const cards: number[] = pool.slice();
    for (let attempt = 0; attempt < 160; attempt++) {
      this.shuffleInPlace(cards);
      const take: number = Math.min(TR_BOARD_SLOTS, cards.length);
      const nb: number[] = [];
      for (let i = 0; i < TR_BOARD_SLOTS; i++) { nb.push(i < take ? cards[i] : -1); }
      if (triadFind(nb).length === 3) {
        this.board = nb;
        const dk: number[] = [];
        for (let i = take; i < cards.length; i++) { dk.push(cards[i]); }
        this.deck = dk;
        return;
      }
    }
    const tri: number[] = triadFind(cards);
    if (tri.length === 3) {
      const ordered: number[] = [];
      const t0: number = tri[0]; const t1: number = tri[1]; const t2: number = tri[2];
      ordered.push(cards[t0]); ordered.push(cards[t1]); ordered.push(cards[t2]);
      for (let i = 0; i < cards.length; i++) {
        if (i !== t0 && i !== t1 && i !== t2) { ordered.push(cards[i]); }
      }
      this.assignPool(ordered);
    }
  }

  /** 补牌并对无三合盘面自动重排/判定终局。每次三合后/发牌后调用。 */
  private settleBoard(): void {
    this.lastRedeal = false;
    const nb: number[] = this.board.slice();
    for (let i = 0; i < TR_BOARD_SLOTS; i++) {
      if (nb[i] < 0 && this.deck.length > 0) {
        const c: number = this.deck[0]; this.deck.splice(0, 1); nb[i] = c;
      }
    }
    this.board = nb;
    this.deckLeft = this.deck.length;
    if (triadFind(this.board).length === 3) { return; }
    const pool: number[] = [];
    for (let i = 0; i < nb.length; i++) { if (nb[i] >= 0) { pool.push(nb[i]); } }
    for (let i = 0; i < this.deck.length; i++) { pool.push(this.deck[i]); }
    if (pool.length === 0) { this.finish('cleared'); return; }
    if (triadFind(pool).length !== 3) { this.finish('stuck'); return; }
    this.redealPool(pool);
    this.deckLeft = this.deck.length;
    this.lastRedeal = true;
  }

  /** 发一副保证含三合的牌，并按规则让盘面有解 */
  private dealFresh(n: number): void {
    let chosen: number[] = [];
    for (let attempt = 0; attempt < 200 && chosen.length === 0; attempt++) {
      const full: number[] = [];
      for (let i = 0; i < TR_TOTAL_CARDS; i++) { full.push(i); }
      this.shuffleInPlace(full);
      const pool: number[] = full.slice(0, n);
      if (triadFind(pool).length === 3) { chosen = pool; }
    }
    if (chosen.length === 0) {
      // 保底：0,1,2 本身是一个三合（同色同形同数量、大小全异）；其余按号补足
      const pool: number[] = [0, 1, 2];
      for (let i = 0; i < TR_TOTAL_CARDS && pool.length < n; i++) {
        if (i !== 0 && i !== 1 && i !== 2) { pool.push(i); }
      }
      chosen = pool;
    }
    this.assignPool(chosen);
    this.settleBoard();
  }

  private reset(): void {
    this.diff = this.testing ? 1 : GameDiff.of('triad');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    const total: number = this.deckSizeOf(this.diff);
    this.seed = (this.testing && this.testSeed > 0) ? this.testSeed : ((Date.now() % 2147483646) + 1);
    this.rngState = this.seed;
    this.selected = []; this.hintSlots = [];
    this.score = 0; this.found = 0; this.mistakes = 0;
    this.over = false; this.lastRedeal = false;
    this.startedAt = Date.now();
    this.msg = TG('点选 3 张牌，凑出三合。');
    this.dealFresh(total);
    this.deckLeft = this.deck.length;
    if (!this.overNow()) { this.msg = TG('点选 3 张牌，凑出三合。'); }
    if (!this.testing) {
      console.info('TRIAD_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' total=' + String(total) + ' seed=' + String(this.seed) + ' board=' + this.boardCode());
    }
  }

  private finish(reason: string): void {
    if (this.overNow()) { return; }
    let bonus: number = 0;
    if (reason === 'cleared') { bonus += 10; }
    if (this.mistakes === 0) { bonus += 5; }
    this.score += bonus;
    this.over = true;
    this.selected = []; this.hintSlots = [];
    const left: number = this.remainingCount();
    const cleared: boolean = reason === 'cleared' && left === 0;
    if (cleared) { this.msg = TG2('全清！三合 {0} 组，得分 {1}！', this.found, this.score); }
    else { this.msg = TG2('牌局结束：剩余的 {0} 张牌里已无三合，得分 {1}。', left, this.score); }
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    if (!this.testing) {
      console.info('TRIAD_END solved=true cleared=' + String(cleared) + ' score=' + String(this.score) + ' found=' + String(this.found) + ' mistakes=' + String(this.mistakes) + ' remaining=' + String(left) + ' hintsUsed=' + String(hintsUsed) + ' diff=' + String(this.diff) + ' bonus=' + String(bonus) + ' reason=' + reason);
    }
    if (this.testing) { return; }
    LanRace.noteDone();
    const r: GameResult = { gameId: 'triad', solved: true, score: this.score, durationMs: Date.now() - this.startedAt };
    this.onFinish(r);
  }

  // ───────── 选牌 / 判定 / 提示 ─────────

  private judge(slots: number[]): void {
    if (slots.length !== 3 || this.overNow()) { return; }
    const a: number = slots[0]; const b: number = slots[1]; const c: number = slots[2];
    if (a < 0 || b < 0 || c < 0 || a >= this.board.length || b >= this.board.length || c >= this.board.length) { return; }
    const ca: number = this.board[a]; const cb: number = this.board[b]; const cc: number = this.board[c];
    if (ca < 0 || cb < 0 || cc < 0) { return; }
    const cardsText: string = String(ca) + ',' + String(cb) + ',' + String(cc);
    if (triadIsSet(ca, cb, cc)) {
      const nb: number[] = this.board.slice(); nb[a] = -1; nb[b] = -1; nb[c] = -1; this.board = nb;
      this.found += 1; this.score += 3;
      this.selected = []; this.hintSlots = [];
      this.msg = TG('三合！+3 分并补牌。');
      if (!this.testing) { Haptics.tap(); }
      this.settleBoard();
      if (!this.testing) {
        if (!this.overNow() && this.lastRedeal) { this.msg = TG('三合！+3 分 · 盘面无三合，已自动重排补牌。'); }
        let remain: number = this.deck.length; for (let i = 0; i < this.board.length; i++) { if (this.board[i] >= 0) { remain += 1; } }
        console.info('TRIAD_FOUND a=' + String(a) + ' b=' + String(b) + ' c=' + String(c) + ' cards=' + cardsText + ' found=' + String(this.found) + ' score=' + String(this.score) + ' remaining=' + String(remain) + ' deck=' + String(this.deck.length) + ' board=' + this.boardCode());
      }
    } else {
      this.mistakes += 1;
      this.score = Math.max(0, this.score - 1);
      this.selected = []; this.hintSlots = [];
      this.msg = TG('不是三合！四项属性都要全同或全异。');
      if (!this.testing) {
        console.info('TRIAD_WRONG a=' + String(a) + ' b=' + String(b) + ' c=' + String(c) + ' cards=' + cardsText + ' penalty=1 mistakes=' + String(this.mistakes) + ' score=' + String(this.score));
      }
    }
  }

  private onTap(idx: number): void {
    if (this.overNow() || this.testing || this.phaseInvalid()) { return; }
    if (idx < 0 || idx >= TR_BOARD_SLOTS || this.board[idx] < 0) { return; }
    const pos: number = this.selected.indexOf(idx);
    if (pos >= 0) {
      const ns: number[] = this.selected.slice(); ns.splice(pos, 1); this.selected = ns;
      return;
    }
    if (this.selected.length >= 3) { return; }
    this.hintSlots = [];
    const ns: number[] = this.selected.slice(); ns.push(idx); this.selected = ns;
    if (!this.testing) { Haptics.tap(); }
    if (ns.length === 3) { this.judge(ns); }
  }

  private phaseInvalid(): boolean { return this.overNow(); }

  /** 把一组牌的三合「为什么」拼成当前语言的讲解：颜色/形状/数量/大小 各自 '='（全同）或 '≠'（全异） */
  private explainTriad(a: number, b: number, c: number): string {
    const rel: string = triadRelation(a, b, c);
    const labels: string[] = [TG('颜色'), TG('形状'), TG('数量'), TG('大小')];
    const parts: string[] = [];
    for (let i = 0; i < 4; i++) {
      const sign: string = rel.charAt(i * 2) === '=' ? '=' : '≠';
      parts.push(labels[i] + ' ' + sign);
    }
    return parts.join(' · ');
  }

  private hint(): void {
    if (this.overNow()) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      return;
    }
    const t: number[] = triadFind(this.board);
    if (t.length !== 3) { this.msg = TG('当前盘面没有三合。'); return; }
    this.hintSlots = t;
    this.hintsLeft -= 1;
    this.selected = [];
    const a: number = t[0]; const b: number = t[1]; const c: number = t[2];
    this.msg = TG('提示') + ': ' + this.explainTriad(this.board[a], this.board[b], this.board[c]);
    if (!this.testing) {
      Haptics.tap();
      console.info('TRIAD_HINT a=' + String(a) + ' b=' + String(b) + ' c=' + String(c) + ' cards=' + String(this.board[a]) + ',' + String(this.board[b]) + ',' + String(this.board[c]) + ' hintsLeft=' + String(this.hintsLeft) + ' rel=' + triadRelation(this.board[a], this.board[b], this.board[c]));
    }
  }

  // ───────── UI 辅助 ─────────

  /** 皮肤取色：页面墨色/次墨色/卡片面；经典浅色保持原样，深底皮肤自动给浅字 */
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  /** 副标题强调：经典皮肤沿用原紫；其他皮肤用与页面底反差足够的次墨色（木/霓虹/像素深底自动为浅字） */
  private skAccent(): string { return Skin.def().id === Skin.CLASSIC ? Palette.violet : this.skSoft(); }

  private shapeColorAt(idx: number): string {
    const c: number = this.board[idx]; if (c < 0) { return this.skInk(); }
    const ci: number = trColor(c);
    // 以实际卡片底色亮度选 glyph 调色板（浅色模式 + 木质/霓虹/像素皮肤时卡片为深底，必须切亮色系）
    if (this.theme.isDark || this.cardsDark()) { return ci === 0 ? TR_COLOR_DARK[0] : (ci === 1 ? TR_COLOR_DARK[1] : TR_COLOR_DARK[2]); }
    return ci === 0 ? TR_COLOR_LIGHT[0] : (ci === 1 ? TR_COLOR_LIGHT[1] : TR_COLOR_LIGHT[2]);
  }

  private shapeGlyphAt(idx: number): string {
    const c: number = this.board[idx]; if (c < 0) { return ''; }
    return TR_SHAPE_GLYPHS[trShape(c)];
  }

  private shapeFontAt(idx: number): number {
    const c: number = this.board[idx]; if (c < 0) { return TR_FONT_VP[0]; }
    return TR_FONT_VP[trSize(c)];
  }

  private countAt(idx: number): number {
    const c: number = this.board[idx]; if (c < 0) { return 0; }
    return trCount(c);
  }

  private isSelected(idx: number): boolean { return this.selected.indexOf(idx) >= 0; }

  private isHint(idx: number): boolean { return this.hintSlots.indexOf(idx) >= 0; }

  private cardBg(idx: number): string {
    if (this.board[idx] < 0) { return Skin.pageBg(this.theme.bg); }
    if (this.isSelected(idx)) { return this.cardsDark() ? '#2A2438' : '#EFE8FF'; }
    if (this.isHint(idx)) { return this.cardsDark() ? '#3A2D18' : '#FFF3D6'; }
    return this.skSurface();
  }

  private cardBorderWidth(idx: number): number {
    if (this.board[idx] < 0) { return 0; }
    return (this.isSelected(idx) || this.isHint(idx)) ? 3 : 1;
  }

  private cardBorderColor(idx: number): string {
    if (this.board[idx] < 0) { return Skin.pageBg(this.theme.bg); }
    if (this.isSelected(idx)) { return this.cardsDark() ? '#B49CFF' : Palette.violet; }
    if (this.isHint(idx)) { return this.cardsDark() ? '#FFC866' : Palette.amber; }
    return Skin.def().line;
  }

  private hintUsable(): boolean {
    return !this.overNow() && this.hintsLeft > 0;
  }

  private restartNow(): void {
    Haptics.tap();
    this.reset();
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    const t0: number = Date.now();
    this.testing = true; this.testSeed = 424242; this.reset();
    // t1 牌堆唯一性 / 属性分布 / 判定夹具
    let uniq: boolean = true; const seen: boolean[] = [];
    for (let i = 0; i < 81; i++) { seen.push(false); }
    let c0: number = 0; let c1: number = 0; let c2: number = 0;
    for (let c = 0; c < 81; c++) {
      if (c < 0 || c >= 81 || seen[c]) { uniq = false; } else { seen[c] = true; }
      if (trColor(c) === 0) { c0 += 1; } else if (trColor(c) === 1) { c1 += 1; } else { c2 += 1; }
    }
    const t1: boolean = uniq && c0 === 27 && c1 === 27 && c2 === 27 && triadIsSet(0, 1, 2) && triadIsSet(0, 40, 80) && !triadIsSet(0, 1, 3) && !triadIsSet(0, 40, 79) && triadRelation(0, 1, 2) === '=,=,=,≠' && triadRelation(0, 13, 26) === '=,≠,≠,≠' && triadRelation(0, 40, 80) === '≠,≠,≠,≠' && triadRelation(0, 1, 2).split(',').length === 4;
    // t2 全牌堆 81 张共 1080 组三合
    const full: number[] = [];
    for (let i = 0; i < 81; i++) { full.push(i); }
    const t2: boolean = triadCountAll(full) === 1080;
    // t3 求解器：无解返回空；有解返回合法三合
    const noSol: boolean = triadFind([0, 1]).length === 0;
    let goodFind: boolean = false;
    const probe: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
    const pf: number[] = triadFind(probe);
    if (pf.length === 3) { goodFind = triadIsSet(probe[pf[0]], probe[pf[1]], probe[pf[2]]); }
    const t3: boolean = noSol && goodFind;
    // t4 同种子确定性 / 不同种子不同盘
    this.testSeed = 424242; this.reset(); const bA: string = this.boardCode(); const dA: string = this.deckCode();
    this.reset(); const bB: string = this.boardCode(); const dB: string = this.deckCode();
    this.testSeed = 424243; this.reset(); const bC: string = this.boardCode(); const dC: string = this.deckCode();
    const t4: boolean = bA === bB && dA === dB && (bA !== bC || dA !== dC);
    // t5 三档配置 / 初始 54 张与提示 2
    this.testSeed = 424242; this.reset();
    const t5: boolean = this.deckSizeOf(0) === 36 && this.deckSizeOf(1) === 54 && this.deckSizeOf(2) === 81 && this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1 && this.remainingCount() === 54 && this.hintsMax === 2 && this.hintsLeft === 2 && triadFind(this.board).length === 3 && this.deckLeft === 42 && this.deckLeft === this.deck.length;
    // t6 错选扣分（下限 0）并清空选择
    this.reset(); this.score = 5;
    let badA: number = -1; let badB: number = -1; let badC: number = -1;
    for (let i = 0; i < 10 && badA < 0; i++) {
      for (let j = i + 1; j < 11 && badA < 0; j++) {
        for (let k = j + 1; k < 12; k++) {
          if (!triadIsSet(this.board[i], this.board[j], this.board[k])) { badA = i; badB = j; badC = k; break; }
        }
      }
    }
    this.selected = [badA, badB, badC];
    this.judge([badA, badB, badC]);
    const wrongOne: boolean = this.mistakes === 1 && this.score === 4 && this.selected.length === 0 && this.found === 0;
    this.score = 0;
    this.judge([badA, badB, badC]);
    const t6: boolean = badA >= 0 && wrongOne && this.mistakes === 2 && this.score === 0;
    // t7 提示合法高亮、扣次数、保留选择清空、用尽文案
    this.reset(); this.selected = [9]; this.hintsLeft = 2;
    this.hint();
    const ht: number[] = this.hintSlots;
    let hintValid: boolean = ht.length === 3 && this.selected.length === 0 && this.hintsLeft === 1;
    let hintWhyOk: boolean = false;
    if (hintValid) {
      hintValid = triadIsSet(this.board[ht[0]], this.board[ht[1]], this.board[ht[2]]);
      const why: string = this.explainTriad(this.board[ht[0]], this.board[ht[1]], this.board[ht[2]]);
      const rel: string = triadRelation(this.board[ht[0]], this.board[ht[1]], this.board[ht[2]]);
      hintWhyOk = this.msg === TG('提示') + ': ' + why && rel.split(',').length === 4 && this.msg.indexOf('≠') >= 0 && why.indexOf(' · ') >= 0;
    }
    this.hint(); const leftAfter2: number = this.hintsLeft;
    this.hint(); const t7: boolean = hintValid && hintWhyOk && leftAfter2 === 0 && this.hintsLeft === 0 && this.msg === TG('提示次数用完了，靠你自己啦！');
    // t8 自动求解整局：通关、守恒、计分与奖励
    this.testSeed = 424242; this.reset();
    let guard: number = 0;
    let deckOk: boolean = this.deckLeft === this.deck.length;
    while (!this.overNow() && guard < 200) {
      const tr: number[] = triadFind(this.board);
      if (tr.length !== 3) { break; }
      this.judge(tr); guard += 1;
      if (this.deckLeft !== this.deck.length) { deckOk = false; }
    }
    const rem: number = this.remainingCount();
    const expectScore: number = this.found * 3 + (rem === 0 ? 10 : 0) + 5;
    const t8: boolean = this.overNow() && guard > 0 && this.found > 0 && this.mistakes === 0 && rem === 54 - this.found * 3 && this.score === expectScore && this.msg.length > 0 && deckOk && this.deckLeft === this.deck.length;
    const pass: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    this.testing = false; this.testSeed = 0; this.reset();
    console.info('TRIADTEST ' + (pass ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - t0));
  }

  // ───────── UI ─────────

  @Builder
  cardView(idx: number) {
    Stack({ alignContent: Alignment.Center }) {
      if (this.board[idx] >= 0) {
        Row({ space: 2 }) {
          Text(this.shapeGlyphAt(idx)).fontSize(this.shapeFontAt(idx)).fontWeight(FontWeight.Bold).fontColor(this.shapeColorAt(idx))
          if (this.countAt(idx) >= 2) {
            Text(this.shapeGlyphAt(idx)).fontSize(this.shapeFontAt(idx)).fontWeight(FontWeight.Bold).fontColor(this.shapeColorAt(idx))
          }
          if (this.countAt(idx) >= 3) {
            Text(this.shapeGlyphAt(idx)).fontSize(this.shapeFontAt(idx)).fontWeight(FontWeight.Bold).fontColor(this.shapeColorAt(idx))
          }
        }
        .justifyContent(FlexAlign.Center)
        .alignItems(VerticalAlign.Center)
      }
    }
    .layoutWeight(1)
    .height(82)
    .backgroundColor(this.cardBg(idx))
    .border({ width: this.cardBorderWidth(idx), color: this.cardBorderColor(idx) })
    .borderRadius(12)
    .onClick(() => { this.onTap(idx); })
  }

  build() {
    Column() {
      Column({ space: 6 }) {
        Row({ space: Space.sm }) {
          Text(TG('三合牌')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          Text(TG('三张牌、四项属性：每项全同或全异！')).fontSize(FontSize.sm).fontColor(this.skAccent()).textAlign(TextAlign.End).layoutWeight(1).maxLines(2)
        }
        .width('100%')

        Row({ space: 6 }) {
          Text(TG2('得分 {0}', this.score)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 6, bottom: 6 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(10)
          Text(TG2('三合 {0}', this.found)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 6, bottom: 6 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(10)
          Text(TG2('牌堆 {0}', this.deckLeft)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 6, bottom: 6 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(10)
        }
        .width('100%')

        Row({ space: Space.xs }) {
          Text(this.overNow() ? TG('本局结束') : TG('选满 3 张自动判定'))
            .fontSize(FontSize.xs).fontColor(this.skSoft()).layoutWeight(1).maxLines(1)
          Text(this.hintsLeft > 0 ? TG2('💡 提示 {0} / {1}', this.hintsLeft, this.hintsMax) : TG('提示已用完'))
            .fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
        }
        .width('100%')

        Column({ space: 6 }) {
          Row({ space: 6 }) {
            this.cardView(0)
            this.cardView(1)
            this.cardView(2)
          }
          .width('100%')
          Row({ space: 6 }) {
            this.cardView(3)
            this.cardView(4)
            this.cardView(5)
          }
          .width('100%')
          Row({ space: 6 }) {
            this.cardView(6)
            this.cardView(7)
            this.cardView(8)
          }
          .width('100%')
          Row({ space: 6 }) {
            this.cardView(9)
            this.cardView(10)
            this.cardView(11)
          }
          .width('100%')
        }
        .width('100%')
        .padding({ top: 2, bottom: 2 })

        Text(this.msg)
          .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(4)
          .width('100%')

        Row({ space: Space.xs }) {
          Button(TG('提示')).fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.skSurface()).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
            .enabled(this.hintUsable()).opacity(this.hintUsable() ? 1 : 0.45).onClick(() => { this.hint(); })
          Button(TG('重开')).fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.skSurface()).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
            .onClick(() => { this.restartNow(); })
        }
        .width('100%')

        Text(TG('规则：每张牌有颜色（紫/橙/青）、形状（圆/三角/方）、数量（1/2/3）、大小（小/中/大）四项属性，各三选一，共 81 张。任选三张，四项分别全同或全异即三合：+3 分并补牌；错选 −1 分（最低 0）。盘面无三合时自动重排补牌，剩余牌里再无任何三合即结束；全清 +10、全程零失误 +5。提示 3/2/1 次，牌堆 36/54/81 张。'))
          .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(9)
      }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
      .padding({ left: Space.md, right: Space.md, top: 4 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}
