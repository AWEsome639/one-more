/**
 * RC591: OneLine新增第十一非标包 origami「折纸风铃·一笔折笺」；既有原创纸艺手作风跨到一笔画；固定暖米和纸舞台、烟靛灰未折细线/茜红加粗已折线、若竹绿起点/琥珀当前/浅桃待命纸角、深靛烟蓝描边；r6纸笺钮/r8纸屏；全18语，纯展示不改Euler/走线/撤销/通关/计分/ONELINE日志。
 * RC583: OneLine新增第十项 chibi「Q版软萌·一笔小团子」；胖乎乎r24厚边全龄软糖治愈，仅展示不改玩法。
 * RC582: OneLine新增第九项 jungle「雨林手记·萤光藤径」；圆润厚边全龄治愈夜雨萤火，仅展示不改玩法。
 * RC581: OneLine新增第八项 nonsense「废话文学·一笔就是一笔」；靛蓝斜体稿纸+低饱和粉彩状态色，仅展示不改玩法。
 * RC578: OneLine新增第七项 buzz「互联网黑话·闭环一笔」；全龄虚构玩梗，仅展示层不改玩法；buzz共享通关紧凑三按钮间距。
 * RC576: OneLine新增第五非标包 jianghu「古风江湖·一笔游丝」；六选一，仅展示层不改玩法；与maid共用通关紧凑三按钮间距。
 * RC575: OneLine新增第四非标包 maid「猫娘女仆·绒线一笔」；五选一，仅展示层不改玩法；通关三按钮时maid收紧Row间距与按钮左右padding至Space.sm，保证长标签完整不裁切。
 * RC573: OneLine新增第三非标包 tide「潮汐手记·一线拾光」；standard+diner+cyber+tide，仅展示层不改玩法。
 * RC572: OneLine新增第二非标包 cyber「霓虹线迹·一笔通路」；standard+diner+cyber，仅展示层不改玩法。
 * RC567: 第四款风格包宿主 OneLine 一笔画——standard + diner。diner 专属新题「茶餐厅·一笔拉花」：亮起奶泡起点，一勺奶泡沿焦糖线一笔拉完，撤回一笔/换杯重来/再来一杯。只换展示层文案/配色/徽章/控件，不改 Euler 图、走边判定、撤销栈、通关、计分、日志。
 * 一笔画 / One Line —— 欧拉路径小游戏（2026-12-05，大胆做游戏）
 *
 * 规则：
 *  · 棋盘是一张网格图，边随机生成但保证存在一条「一笔走完」的路径；
 *  · 从高亮起点出发，只能走相邻且没走过的边；
 *  · 走完全部边即通关；走错可撤销，也可换一题。
 *  · 图由一次随机游走生成，游走序列本身就是一组解（可自测复算）。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { GameStyle } from '../core/GameStyle';
import { OneLineStyle } from '../core/OneLineStyle';

@Component
export struct GOneLine {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('style_one_line') private styleRaw: string = 'standard';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private level: number = 1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private usedCount: number = 0;
  @State private totalEdges: number = 0;
  @State private uiTick: number = 0;
  @State private pickerOpen: boolean = false;
  private msgKind: string = 'start';

  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private boardSize: number = 320;
  private n: number = 4;
  private edges: number[] = [];
  private used: number[] = [];
  private sol: number[] = [];
  private start: number = 0;
  private cur: number = 0;
  private undoStack: number[] = [];
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.boardSize = Math.min(Bp.width - 48, 420);
    this.startedAt = Date.now();
    this.reset();
    this.runSelfTest();
  }

  onRestart(): void {
    this.level = 1;
    this.over = false;
    this.startedAt = Date.now();
    this.reset();
  }

  private nodeCount(): number { return this.n * this.n; }

  private eIdx(a: number, b: number): number { return a * this.n * this.n + b; }

  private neighbors(i: number): number[] {
    const x: number = i % this.n;
    const y: number = Math.floor(i / this.n);
    const out: number[] = [];
    if (x > 0) { out.push(i - 1); }
    if (x < this.n - 1) { out.push(i + 1); }
    if (y > 0) { out.push(i - this.n); }
    if (y < this.n - 1) { out.push(i + this.n); }
    return out;
  }

  // ───────── 风格包（RC567第四宿主；仅展示层，标准包保持原版界面）─────────
  private pack(): string { return GameStyle.normalize('one_line', this.styleRaw); }
  private isDiner(): boolean { return this.pack() === 'diner'; }
  private isCyber(): boolean { return this.pack() === 'cyber'; }
  private isTide(): boolean { return this.pack() === 'tide'; }
  private isMaid(): boolean { return this.pack() === 'maid'; }
  private isJianghu(): boolean { return this.pack() === 'jianghu'; }
  private isBuzz(): boolean { return this.pack() === 'buzz'; }
  private isNonsense(): boolean { return this.pack() === 'nonsense'; }
  private isJungle(): boolean { return this.pack() === 'jungle'; }
  private isChibi(): boolean { return this.pack() === 'chibi'; }
  private isOrigami(): boolean { return this.pack() === 'origami'; }
  private isAlt(): boolean { return this.isDiner() || this.isCyber() || this.isTide() || this.isMaid() || this.isJianghu() || this.isBuzz() || this.isNonsense() || this.isJungle() || this.isChibi() || this.isOrigami(); }
  private cardsDark(): boolean { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)); }
  private skSurface(): string { if (this.isOrigami()) { return this.cardsDark() ? '#14213D' : '#FBF1DB'; } return Skin.surfaceBg(this.theme.surface); }
  private skInk(): string { if (this.isOrigami()) { return this.cardsDark() ? '#FBF1DB' : '#14213D'; } if (this.isChibi()) { return this.cardsDark() ? '#FFF4FB' : '#25324D'; } if (this.isJungle()) { return this.cardsDark() ? '#F8FBEA' : '#1C2B1E'; } if (this.isNonsense()) { return this.cardsDark() ? '#F1EEFF' : '#24233A'; } if (this.isBuzz()) { return this.cardsDark() ? '#FAF0FF' : '#2B1636'; } if (this.isJianghu()) { return this.cardsDark() ? '#F8ECD3' : '#2B2118'; } if (this.isMaid()) { return this.cardsDark() ? '#FFF1F5' : '#3B1D2A'; } if (this.isTide()) { return this.cardsDark() ? '#F8FBEA' : '#1C2B1E'; } if (this.isCyber()) { return this.cardsDark() ? '#E0F7FA' : '#083344'; } return this.isDiner() ? (this.cardsDark() ? '#FFF3D0' : '#2B1B12') : Skin.inkColor(this.theme.ink); }
  private skSoft(): string { if (this.isOrigami()) { return this.cardsDark() ? '#C9D4E2' : '#4F5D73'; } if (this.isChibi()) { return this.cardsDark() ? '#D9CBF0' : '#4D5E79'; } if (this.isJungle()) { return this.cardsDark() ? '#D9E9D0' : '#3F5647'; } if (this.isNonsense()) { return this.cardsDark() ? '#CFC8F2' : '#5D5A7D'; } if (this.isBuzz()) { return this.cardsDark() ? '#E4C9F5' : '#684D78'; } if (this.isJianghu()) { return this.cardsDark() ? '#D7C5A3' : '#5F4B36'; } if (this.isMaid()) { return this.cardsDark() ? '#FBCFE0' : '#7A4A5E'; } if (this.isTide()) { return this.cardsDark() ? '#D9E9D0' : '#3F5647'; } if (this.isCyber()) { return this.cardsDark() ? '#A5F3FC' : '#155E75'; } return this.isDiner() ? (this.cardsDark() ? '#E8D5B5' : '#6B4F3A') : Skin.inkSoftColor(this.theme.inkSoft); }
  private skPanel(): string { if (this.isOrigami()) { return this.cardsDark() ? '#172A46' : '#FDE3C8'; } if (this.isChibi()) { return this.cardsDark() ? '#30254F' : '#E6FAF5'; } if (this.isJungle()) { return this.cardsDark() ? '#13271F' : '#F8F3D4'; } if (this.isNonsense()) { return this.cardsDark() ? '#232544' : '#E8E7F5'; } if (this.isBuzz()) { return this.cardsDark() ? '#2B183C' : '#F2E8FF'; } if (this.isJianghu()) { return this.cardsDark() ? '#26231F' : '#EFE0C2'; } if (this.isMaid()) { return this.cardsDark() ? '#33212B' : '#FFE4EC'; } if (this.isTide()) { return this.cardsDark() ? '#0D2530' : '#E4F5F2'; } if (this.isCyber()) { return this.cardsDark() ? '#06263D' : '#D5F3F8'; } if (this.isDiner()) { return this.cardsDark() ? '#2A1C16' : '#FFF3D0'; } return Skin.altBg(this.theme.surfaceAlt); }
  private styAccent(): string { if (this.isOrigami()) { return this.cardsDark() ? '#FF8A75' : '#1F4E79'; } if (this.isChibi()) { return this.cardsDark() ? '#5EEAD4' : '#0F766E'; } if (this.isJungle()) { return this.cardsDark() ? '#D9E86B' : '#176B4D'; } if (this.isNonsense()) { return this.cardsDark() ? '#C7D2FE' : '#3730A3'; } if (this.isBuzz()) { return this.cardsDark() ? '#F0ABFC' : '#A21CAF'; } if (this.isJianghu()) { return this.cardsDark() ? '#FCD34D' : '#92400E'; } if (this.isMaid()) { return this.cardsDark() ? '#A3E635' : '#3F6212'; } if (this.isTide()) { return this.cardsDark() ? '#FFD27A' : '#0B5F73'; } if (this.isCyber()) { return this.cardsDark() ? '#38BDF8' : '#0369A1'; } if (this.isDiner()) { return this.cardsDark() ? '#FFD166' : '#8A4B2A'; } return this.cardsDark() ? '#C4B5FD' : '#6D28D9'; }
  private onAccent(): string { if (this.isOrigami()) { return this.cardsDark() ? '#14213D' : '#FFF9EC'; } if (this.isChibi()) { return this.cardsDark() ? '#053B37' : '#FFFFFF'; } if (this.isJungle()) { return this.cardsDark() ? '#142B1E' : '#FFFFFF'; } if (this.isNonsense()) { return this.cardsDark() ? '#1E1B4B' : '#FFFFFF'; } if (this.isBuzz()) { return this.cardsDark() ? '#3B0A3B' : '#FFFFFF'; } if (this.isJianghu()) { return this.cardsDark() ? '#3B2405' : '#FFFFFF'; } if (this.isMaid()) { return this.cardsDark() ? '#1A2E05' : '#FFFFFF'; } if (this.isTide()) { return this.cardsDark() ? '#10242C' : '#FFFFFF'; } if (this.isCyber()) { return this.cardsDark() ? '#04202D' : '#FFFFFF'; } return this.isDiner() ? (this.cardsDark() ? '#2B1B12' : '#FFFFFF') : '#FFFFFF'; }
  private dinerBg(): string { if (this.isOrigami()) { return this.cardsDark() ? '#14213D' : '#FBF1DB'; } if (this.isChibi()) { return this.cardsDark() ? '#221A3D' : '#FFF4FA'; } if (this.isJungle()) { return this.cardsDark() ? '#10271C' : '#FBF6DC'; } if (this.isNonsense()) { return this.cardsDark() ? '#17182A' : '#F4F3FA'; } if (this.isBuzz()) { return this.cardsDark() ? '#1C1028' : '#FBF5FF'; } if (this.isJianghu()) { return this.cardsDark() ? '#17171A' : '#F8F0DE'; } if (this.isMaid()) { return this.cardsDark() ? '#20161D' : '#FFF1F5'; } if (this.isTide()) { return this.cardsDark() ? '#071A24' : '#F3FBF9'; } if (this.isCyber()) { return this.cardsDark() ? '#031723' : '#EAF9FC'; } return this.cardsDark() ? '#160F0C' : '#FFF9EC'; }
  private usedLineColor(): string { if (this.isOrigami()) { return this.cardsDark() ? '#C4453A' : '#C4453A'; } if (this.isChibi()) { return '#FFE9A8'; } if (this.isJungle()) { return '#FFDB7A'; } if (this.isNonsense()) { return '#C7D2FE'; } if (this.isBuzz()) { return '#5CE1E6'; } if (this.isJianghu()) { return '#FFD166'; } if (this.isMaid()) { return '#FFC2D4'; } if (this.isTide()) { return '#5EEAD4'; } if (this.isCyber()) { return '#67E8F9'; } return this.isDiner() ? (this.cardsDark() ? '#FFD166' : '#B84A19') : Palette.primary; }
  private unusedLineColor(): string { if (this.isOrigami()) { return this.cardsDark() ? '#70829B' : '#70829B'; } if (this.isChibi()) { return '#7C75BD'; } if (this.isJungle()) { return '#347A6B'; } if (this.isNonsense()) { return '#6067A8'; } if (this.isBuzz()) { return '#6B6290'; } if (this.isJianghu()) { return '#5F7878'; } if (this.isMaid()) { return '#8E5A72'; } if (this.isTide()) { return '#317388'; } if (this.isCyber()) { return '#2F7591'; } return this.isDiner() ? (this.cardsDark() ? '#E8D5B5' : '#6B4F3A') : Skin.def().boardLine; }
  private startDotColor(): string { if (this.isOrigami()) { return this.cardsDark() ? '#0D7E70' : '#0D7E70'; } if (this.isChibi()) { return '#5EEAD4'; } if (this.isJungle()) { return '#D9E86B'; } if (this.isNonsense()) { return '#FFE08A'; } if (this.isBuzz()) { return '#C6FF4A'; } if (this.isJianghu()) { return '#FF6B4A'; } if (this.isMaid()) { return '#A3E635'; } if (this.isTide()) { return '#FF8F73'; } if (this.isCyber()) { return '#F472B6'; } return this.isDiner() ? (this.cardsDark() ? '#FF8A75' : '#B23B30') : Palette.primary; }
  private curDotColor(): string { if (this.isOrigami()) { return this.cardsDark() ? '#CE7A18' : '#CE7A18'; } if (this.isChibi()) { return '#FF9FC9'; } if (this.isJungle()) { return '#FFB38A'; } if (this.isNonsense()) { return '#FFB4A2'; } if (this.isBuzz()) { return '#FFE066'; } if (this.isJianghu()) { return '#FFE9A8'; } if (this.isMaid()) { return '#FFE4A3'; } if (this.isTide()) { return '#FFD27A'; } if (this.isCyber()) { return '#FBBF24'; } return this.isDiner() ? (this.cardsDark() ? '#FFF3D0' : '#2B1B12') : Palette.primaryDeep; }
  private idleDotFill(): string { if (this.isOrigami()) { return this.cardsDark() ? '#FDE3C8' : '#FDE3C8'; } if (this.isChibi()) { return '#2D2657'; } if (this.isJungle()) { return '#123A2E'; } if (this.isNonsense()) { return '#2A2C4A'; } if (this.isBuzz()) { return '#2A1B3D'; } if (this.isJianghu()) { return '#222829'; } if (this.isMaid()) { return '#3D2433'; } if (this.isTide()) { return '#0D2A38'; } if (this.isCyber()) { return '#06263D'; } return this.isDiner() ? (this.cardsDark() ? '#3A2418' : '#FFFDF5') : Skin.def().surface; }
  private dotStroke(): string { if (this.isOrigami()) { return this.cardsDark() ? '#4F5D73' : '#4F5D73'; } if (this.isChibi()) { return '#BDA8FF'; } if (this.isJungle()) { return '#8FE3C8'; } if (this.isNonsense()) { return '#8FE3C0'; } if (this.isBuzz()) { return '#F0ABFC'; } if (this.isJianghu()) { return '#8FC7B0'; } if (this.isMaid()) { return '#F9A8D4'; } if (this.isTide()) { return '#7DD3FC'; } if (this.isCyber()) { return '#38BDF8'; } return this.isDiner() ? (this.cardsDark() ? '#FFF3D0' : '#6B4F3A') : Skin.def().line; }

  /** 只映射展示文案：kind 是既有消息事件；判定/计分/日志完全不读这里。 */
  private msgForKind(kind: string): string {
    if (this.isAlt()) {
      let key: string = 'msg_start';
      if (kind === 'good') { key = 'msg_good'; }
      else if (kind === 'bad_adj') { key = 'msg_bad_adj'; }
      else if (kind === 'bad_used') { key = 'msg_bad_used'; }
      else if (kind === 'undo') { key = 'msg_undo'; }
      else if (kind === 'win') { key = 'msg_win'; }
      return OneLineStyle.tpl(this.pack(), key);
    }
    if (kind === 'good') { return TG('好，继续'); }
    if (kind === 'bad_adj') { return TG('只能走相邻的线'); }
    if (kind === 'bad_used') { return TG('这条线已经走过'); }
    if (kind === 'undo') { return TG('撤回一步'); }
    if (kind === 'win') { return TG('一笔完成'); }
    return TG('从起点出发，一笔走完所有线');
  }
  private setMsg(kind: string): void { this.msgKind = kind; this.msg = this.msgForKind(kind); }
  private counterText(): string {
    if (this.isAlt()) {
      return OneLineStyle.tpl(this.pack(), 'counter').replace('{0}', String(this.usedCount)).replace('{1}', String(this.totalEdges));
    }
    return TG('已走') + ' ' + String(this.usedCount) + ' / ' + String(this.totalEdges);
  }
  private chooseStyle(pid: string): void {
    if (pid !== this.pack()) { Haptics.tap(); }
    GameStyle.set('one_line', pid);
    this.pickerOpen = false;
    this.msg = this.msgForKind(this.msgKind);
    this.uiTick = this.uiTick + 1;
    this.draw();
  }

  private reset(): void {
    this.startedAt = Date.now();   // ★ 换一题也重置，否则时长从进游戏开始累计
    this.n = this.level <= 2 ? 4 : 5;
    this.boardSize = Math.min(Bp.width - 48, 420);
    const nn: number = this.n * this.n;
    this.edges = [];
    this.used = [];
    for (let i = 0; i < nn * nn; i++) {
      this.edges.push(0);
      this.used.push(0);
    }
    this.sol = [];
    this.undoStack = [];
    this.usedCount = 0;
    this.over = false;
    this.setMsg('start');
    this.buildGraph();
    this.cur = this.start;
    this.totalEdges = this.countEdges();
    console.log('ONELINE sol=' + this.sol.join(','));
    this.uiTick = this.uiTick + 1;
    this.scheduleDraw();
  }

  /** 随机游走建图：边只加一次，游走序列即一组解 */
  private buildGraph(): void {
    const nn: number = this.n * this.n;
    let cur: number = Math.floor(Math.random() * nn);
    this.start = cur;
    const path: number[] = [cur];
    const target: number = Math.min(18, (this.n === 4 ? 7 : 10) + this.level * 2);
    let count: number = 0;
    let guard: number = 0;
    while (count < target && guard < 240) {
      guard++;
      const nb: number[] = this.neighbors(cur);
      const cand: number[] = [];
      for (let k = 0; k < nb.length; k++) {
        if (this.edges[this.eIdx(cur, nb[k])] === 0) { cand.push(nb[k]); }
      }
      if (cand.length === 0) { break; }
      const nx: number = cand[Math.floor(Math.random() * cand.length)];
      this.edges[this.eIdx(cur, nx)] = 1;
      this.edges[this.eIdx(nx, cur)] = 1;
      cur = nx;
      path.push(nx);
      count++;
    }
    this.sol = path;
  }

  private countEdges(): number {
    let c: number = 0;
    const nn: number = this.n * this.n;
    for (let a = 0; a < nn; a++) {
      const nb: number[] = this.neighbors(a);
      for (let k = 0; k < nb.length; k++) {
        if (this.edges[this.eIdx(a, nb[k])] === 1) { c++; }
      }
    }
    return Math.floor(c / 2);
  }

  private nodeXY(i: number): number[] {
    const margin: number = 34;
    const step: number = (this.boardSize - margin * 2) / (this.n - 1);
    const x: number = margin + (i % this.n) * step;
    const y: number = margin + Math.floor(i / this.n) * step;
    return [x, y];
  }

  private tap(x: number, y: number): void {
    if (this.over) { return; }
    let best: number = -1;
    let bestD: number = 1e9;
    const nn: number = this.n * this.n;
    for (let i = 0; i < nn; i++) {
      const p: number[] = this.nodeXY(i);
      const d: number = (p[0] - x) * (p[0] - x) + (p[1] - y) * (p[1] - y);
      if (d < bestD) { bestD = d; best = i; }
    }
    const step: number = (this.boardSize - 68) / (this.n - 1);
    if (bestD > (step * 0.45) * (step * 0.45)) { return; }
    if (best === this.cur) { return; }
    if (this.edges[this.eIdx(this.cur, best)] === 0) {
      this.setMsg('bad_adj');
      this.uiTick = this.uiTick + 1;
      return;
    }
    if (this.used[this.eIdx(this.cur, best)] === 1) {
      this.setMsg('bad_used');
      this.uiTick = this.uiTick + 1;
      return;
    }
    Haptics.tap();
    this.used[this.eIdx(this.cur, best)] = 1;
    this.used[this.eIdx(best, this.cur)] = 1;
    this.undoStack.push(this.cur);
    this.undoStack.push(best);
    this.cur = best;
    this.usedCount = this.usedCount + 1;
    this.setMsg('good');
    this.uiTick = this.uiTick + 1;
    this.draw();
    if (this.usedCount >= this.totalEdges) { this.win(); }
  }

  private undo(): void {
    if (this.over || this.undoStack.length < 2) { return; }
    const b: number = this.undoStack.pop() as number;
    const a: number = this.undoStack.pop() as number;
    this.used[this.eIdx(a, b)] = 0;
    this.used[this.eIdx(b, a)] = 0;
    this.cur = a;
    this.usedCount = Math.max(0, this.usedCount - 1);
    this.setMsg('undo');
    this.uiTick = this.uiTick + 1;
    this.draw();
  }

  private win(): void {
    this.over = true;
    this.setMsg('win');
    this.uiTick = this.uiTick + 1;
    this.draw();
    const r: GameResult = {
      gameId: 'one_line', solved: true,
      score: this.totalEdges * 20 + this.level * 10,
      durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  private nextLevel(): void {
    if (this.over) {
      this.level = this.level + 1;
      this.startedAt = Date.now();
      this.reset();
    }
  }

  // ── 自测 ──
  private runSelfTest(): void {
    let ok: boolean = true;
    const oldLevel: number = this.level;
    for (let lv = 1; lv <= 3; lv++) {
      this.level = lv;
      this.reset();
      const total: number = this.totalEdges;
      if (total < 4 || this.sol.length !== total + 1) { ok = false; }
      // 解序列必须每步相邻、边未重复，并覆盖全部边
      let valid: boolean = true;
      for (let i = 1; i < this.sol.length; i++) {
        const a: number = this.sol[i - 1];
        const b: number = this.sol[i];
        const ei: number = this.eIdx(a, b);
        if (this.edges[ei] !== 1) { valid = false; break; }
      }
      if (!valid) { ok = false; }
      // ★ 真覆盖率：边不重复、且数量等于总边数
      const seen: number[] = [];
      for (let i = 1; i < this.sol.length; i++) {
        const key: number = this.eIdx(this.sol[i - 1], this.sol[i]);
        if (seen.indexOf(key) >= 0) { valid = false; break; }
        seen.push(key);
      }
      if (seen.length !== total) { ok = false; }
      if (this.sol[0] !== this.start) { ok = false; }
    }
    this.level = oldLevel;
    this.reset();
    console.log('ONLINETEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  private scheduleDraw(): void { if (this.ready) { this.draw(); } }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const s: number = this.boardSize;
    ctx.clearRect(0, 0, s, s);
    const step: number = (s - 68) / (this.n - 1);
    const nn: number = this.n * this.n;
    // 边
    for (let a = 0; a < nn; a++) {
      const nb: number[] = this.neighbors(a);
      for (let k = 0; k < nb.length; k++) {
        const b: number = nb[k];
        if (b < a) { continue; }
        if (this.edges[this.eIdx(a, b)] === 0) { continue; }
        const pa: number[] = this.nodeXY(a);
        const pb: number[] = this.nodeXY(b);
        const use: boolean = this.used[this.eIdx(a, b)] === 1;
        ctx.beginPath();
        ctx.moveTo(pa[0], pa[1]);
        ctx.lineTo(pb[0], pb[1]);
        ctx.lineWidth = use ? step * 0.16 : step * 0.07;
        ctx.strokeStyle = use ? this.usedLineColor() : this.unusedLineColor();
        ctx.stroke();
      }
    }
    // 节点
    for (let i = 0; i < nn; i++) {
      const p: number[] = this.nodeXY(i);
      const r: number = step * 0.18;
      ctx.beginPath();
      ctx.arc(p[0], p[1], r, 0, Math.PI * 2);
      ctx.fillStyle = i === this.start ? this.startDotColor() : (i === this.cur ? this.curDotColor() : this.idleDotFill());
      ctx.fill();
      ctx.lineWidth = this.isAlt() ? (this.isOrigami() ? 2.6 : (this.isCyber() ? 2.8 : 2.4)) : 2;
      ctx.strokeStyle = this.isOrigami() ? ((i === this.start || i === this.cur) ? '#14213D' : this.dotStroke()) : (this.isCyber() ? ((i === this.start || i === this.cur) ? '#041526' : this.dotStroke()) : (this.isTide() ? ((i === this.start || i === this.cur) ? '#071A24' : this.dotStroke()) : (this.isMaid() ? ((i === this.start || i === this.cur) ? '#24141F' : this.dotStroke()) : (this.isJianghu() ? ((i === this.start || i === this.cur) ? '#15181A' : this.dotStroke()) : (this.isBuzz() ? ((i === this.start || i === this.cur) ? '#180F26' : this.dotStroke()) : (this.isNonsense() ? ((i === this.start || i === this.cur) ? '#1D1E33' : this.dotStroke()) : (this.isJungle() ? ((i === this.start || i === this.cur) ? '#0A1B13' : this.dotStroke()) : (this.isChibi() ? ((i === this.start || i === this.cur) ? '#231B40' : this.dotStroke()) : this.dotStroke()))))))));
      ctx.stroke();
    }
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.sm }) {
          Row({ space: Space.xs }) {
            if (this.isOrigami()) {
              Image($r('app.media.sbagh_origami')).width(26).height(26).objectFit(ImageFit.Contain).borderRadius(7)
            } else if (this.isChibi()) {
              Image($r('app.media.sbagh_chibi')).width(26).height(26).objectFit(ImageFit.Contain).borderRadius(7)
            } else if (this.isJungle()) {
              Image($r('app.media.sbagh_jungle')).width(26).height(26).objectFit(ImageFit.Contain).borderRadius(7)
            } else if (this.isNonsense()) {
              Image($r('app.media.sbagh_nonsense')).width(26).height(26).objectFit(ImageFit.Contain).borderRadius(7)
            } else if (this.isBuzz()) {
              Image($r('app.media.sbagh_buzz')).width(26).height(26).objectFit(ImageFit.Contain).borderRadius(7)
            } else if (this.isJianghu()) {
              Image($r('app.media.sbagh_jianghu')).width(26).height(26).objectFit(ImageFit.Contain).borderRadius(7)
            } else if (this.isMaid()) {
              Image($r('app.media.sbagh_maid')).width(26).height(26).objectFit(ImageFit.Contain).borderRadius(7)
            } else if (this.isTide()) {
              Image($r('app.media.sbagh_tide')).width(26).height(26).objectFit(ImageFit.Contain).borderRadius(7)
            } else if (this.isCyber()) {
              Image($r('app.media.sbagh_cyber')).width(26).height(26).objectFit(ImageFit.Contain).borderRadius(7)
            } else if (this.isDiner()) {
              Image($r('app.media.sbagh_diner')).width(26).height(26).objectFit(ImageFit.Contain).borderRadius(7)
            }
            Text(this.isAlt() ? OneLineStyle.tpl(this.pack(), 'title') : TG('一笔画'))
              .fontSize(this.isAlt() ? FontSize.md : FontSize.lg).fontWeight(FontWeight.Bold)
              .fontStyle((this.isCyber() || this.isNonsense()) ? FontStyle.Italic : FontStyle.Normal)
              .letterSpacing(this.isCyber() ? 1.8 : (this.isJianghu() ? 1.3 : (this.isMaid() ? 1.1 : (this.isBuzz() ? 0.6 : (this.isAlt() ? 0.8 : 0)))))
              .fontColor((this.isCyber() || this.isMaid() || this.isJianghu() || this.isBuzz() || this.isNonsense() || this.isJungle() || this.isChibi() || this.isOrigami()) ? this.styAccent() : this.skInk())
          }
          .justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
          if (this.isAlt()) {
            Text(OneLineStyle.tpl(this.pack(), 'tagline'))
              .fontSize(FontSize.xs).fontStyle(this.isNonsense() ? FontStyle.Italic : FontStyle.Normal).fontColor(this.styAccent())
              .letterSpacing(this.isCyber() ? 0.4 : (this.isMaid() ? 0.3 : (this.isJianghu() ? 0.5 : (this.isBuzz() ? 0.2 : (this.isNonsense() ? 0.2 : (this.isJungle() ? 0.15 : (this.isOrigami() ? 0.2 : 0)))))))
              .textAlign(TextAlign.Center).maxLines(3)
          }
          Text(this.msg)
            .fontSize(this.isAlt() ? FontSize.sm : FontSize.xs)
            .fontWeight(this.isAlt() ? FontWeight.Bold : FontWeight.Normal).fontStyle(this.isNonsense() ? FontStyle.Italic : FontStyle.Normal)
            .fontColor(this.isAlt() ? this.skInk() : Skin.inkSoftColor(this.theme.inkSoft))
            .textAlign(TextAlign.Center)
          Text(this.counterText())
            .fontSize(this.isAlt() ? FontSize.xs : FontSize.xxs)
            .fontWeight(this.isAlt() ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.isAlt() ? this.skInk() : Skin.inkSoftColor(this.theme.inkSoft))
            .padding({ left: this.isAlt() ? 12 : 0, right: this.isAlt() ? 12 : 0, top: this.isAlt() ? 5 : 0, bottom: this.isAlt() ? 5 : 0 })
            .backgroundColor(this.isAlt() ? this.skPanel() : '#00000000')
            .borderRadius(this.isOrigami() ? 6 : (this.isChibi() ? 24 : (this.isJungle() ? 20 : (this.isNonsense() ? 4 : (this.isCyber() ? 8 : (this.isBuzz() ? 6 : (this.isJianghu() ? 4 : (this.isMaid() ? 22 : (this.isAlt() ? 18 : 0)))))))))
            .border({ width: this.isAlt() ? (this.isOrigami() ? 1.8 : ((this.isJungle() || this.isChibi()) ? 2.0 : (this.isNonsense() ? 1.6 : (this.isCyber() ? 1.2 : 1.4)))) : 0, color: this.styAccent() })
          Canvas(this.ctx)
            .width(this.boardSize).height(this.boardSize)
            .backgroundColor(this.isAlt() ? (this.isOrigami() ? '#FFF9EC' : (this.isChibi() ? '#231B40' : (this.isJungle() ? '#0A1B13' : (this.isNonsense() ? '#1D1E33' : (this.isCyber() ? '#041526' : (this.isTide() ? '#071A24' : (this.isJianghu() ? '#15181A' : (this.isMaid() ? '#24141F' : (this.isBuzz() ? '#180F26' : this.skPanel()))))))))) : Skin.def().boardLight)
            .borderRadius(this.isAlt() ? (this.isOrigami() ? 8 : (this.isChibi() ? 24 : (this.isJungle() ? 20 : (this.isNonsense() ? 8 : (this.isCyber() ? 10 : (this.isJianghu() ? 6 : (this.isMaid() ? 24 : (this.isBuzz() ? 8 : 18)))))))) : Radius.sm)
            .border({ width: this.isAlt() ? (this.isOrigami() ? 1.8 : (this.isNonsense() ? 1.6 : (this.isCyber() ? 1.5 : 2))) : 1, color: this.isAlt() ? this.styAccent() : this.theme.line })
            .onReady(() => { this.ready = true; this.draw(); })
            .onTouch((e: TouchEvent) => {
              if (e.type === TouchType.Up && e.changedTouches.length > 0) {
                this.tap(e.changedTouches[0].x, e.changedTouches[0].y);
              }
            })
          Row({ space: (this.isChibi() || this.isMaid() || this.isJianghu() || this.isBuzz() || this.isNonsense() || this.isJungle() || this.isOrigami()) ? Space.sm : Space.md }) {
            Text(this.isAlt() ? OneLineStyle.tpl(this.pack(), 'btn_undo') : TG('撤销'))
              .fontSize(FontSize.xs).fontWeight(this.isAlt() ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.isAlt() ? this.skInk() : this.theme.ink)
              .padding({ left: (this.isChibi() || this.isMaid() || this.isJianghu() || this.isBuzz() || this.isNonsense() || this.isJungle() || this.isOrigami()) ? Space.sm : Space.md, right: (this.isChibi() || this.isMaid() || this.isJianghu() || this.isBuzz() || this.isNonsense() || this.isJungle() || this.isOrigami()) ? Space.sm : Space.md, top: Space.xs, bottom: Space.xs })
              .backgroundColor(this.isAlt() ? this.skPanel() : this.theme.surfaceAlt)
              .borderRadius(this.isOrigami() ? 6 : (this.isChibi() ? 24 : (this.isJungle() ? 20 : (this.isNonsense() ? 4 : (this.isCyber() ? 8 : (this.isBuzz() ? 6 : (this.isJianghu() ? 4 : (this.isMaid() ? 22 : (this.isAlt() ? 18 : Radius.full)))))))))
              .border({ width: this.isAlt() ? (this.isOrigami() ? 1.8 : ((this.isJungle() || this.isChibi()) ? 2.0 : (this.isNonsense() ? 1.6 : (this.isCyber() ? 1.2 : 1.4)))) : 0, color: this.styAccent() })
              .onClick(() => { Haptics.tap(); this.undo(); })
            Text(this.isAlt() ? OneLineStyle.tpl(this.pack(), 'btn_new') : TG('换一题'))
              .fontSize(FontSize.xs).fontWeight(this.isAlt() ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.isAlt() ? this.skInk() : this.theme.ink)
              .padding({ left: (this.isChibi() || this.isMaid() || this.isJianghu() || this.isBuzz() || this.isNonsense() || this.isJungle() || this.isOrigami()) ? Space.sm : Space.md, right: (this.isChibi() || this.isMaid() || this.isJianghu() || this.isBuzz() || this.isNonsense() || this.isJungle() || this.isOrigami()) ? Space.sm : Space.md, top: Space.xs, bottom: Space.xs })
              .backgroundColor(this.isAlt() ? this.skPanel() : this.theme.surfaceAlt)
              .borderRadius(this.isOrigami() ? 6 : (this.isChibi() ? 24 : (this.isJungle() ? 20 : (this.isNonsense() ? 4 : (this.isCyber() ? 8 : (this.isBuzz() ? 6 : (this.isJianghu() ? 4 : (this.isMaid() ? 22 : (this.isAlt() ? 18 : Radius.full)))))))))
              .border({ width: this.isAlt() ? (this.isOrigami() ? 1.8 : ((this.isJungle() || this.isChibi()) ? 2.0 : (this.isNonsense() ? 1.6 : (this.isCyber() ? 1.2 : 1.4)))) : 0, color: this.styAccent() })
              .onClick(() => { Haptics.tap(); this.reset(); })
            if (this.over) {
              Text(this.isAlt() ? OneLineStyle.tpl(this.pack(), 'btn_next') : TG('下一题'))
                .fontSize(FontSize.xs).fontWeight(this.isAlt() ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(this.isAlt() ? this.onAccent() : Accent.inkOn(Palette.primary))
                .padding({ left: (this.isChibi() || this.isMaid() || this.isJianghu() || this.isBuzz() || this.isNonsense() || this.isJungle() || this.isOrigami()) ? Space.sm : Space.md, right: (this.isChibi() || this.isMaid() || this.isJianghu() || this.isBuzz() || this.isNonsense() || this.isJungle() || this.isOrigami()) ? Space.sm : Space.md, top: Space.xs, bottom: Space.xs })
                .backgroundColor(this.isAlt() ? this.styAccent() : Palette.primary)
                .borderRadius(this.isOrigami() ? 6 : (this.isChibi() ? 24 : (this.isJungle() ? 20 : (this.isNonsense() ? 4 : (this.isCyber() ? 8 : (this.isBuzz() ? 6 : (this.isJianghu() ? 4 : (this.isMaid() ? 22 : (this.isAlt() ? 18 : Radius.full)))))))))
                .onClick(() => { Haptics.tap(); this.nextLevel(); })
            }
          }
          Text(this.isAlt() ? OneLineStyle.tpl(this.pack(), 'rule') : TG('从起点出发，一笔走完所有线'))
            .fontSize(FontSize.xxs).fontColor(this.isAlt() ? this.skSoft() : Skin.inkSoftColor(this.theme.inkSoft))
            .textAlign(TextAlign.Center).maxLines(this.isAlt() ? 6 : 4)
          Row({ space: 4 }) {
            Text(OneLineStyle.pickerTitle() + ' · ' + OneLineStyle.packName(this.pack()) + ' ▾')
              .fontSize(FontSize.xxs).fontColor(this.isAlt() ? this.skSoft() : Skin.inkSoftColor(this.theme.inkSoft))
              .maxLines(2).textAlign(TextAlign.Center)
          }
          .padding({ left: 10, right: 10, top: 4, bottom: 4 }).margin({ top: 2 })
          .backgroundColor(this.isAlt() ? this.skPanel() : this.theme.surfaceAlt)
          .borderRadius(this.isOrigami() ? 6 : (this.isChibi() ? 24 : (this.isJungle() ? 20 : (this.isNonsense() ? 4 : (this.isCyber() ? 8 : (this.isBuzz() ? 6 : (this.isJianghu() ? 4 : (this.isMaid() ? 22 : (this.isAlt() ? 18 : 12)))))))))
          .onClick(() => { this.pickerOpen = true; })
        }
        .width('100%')
        .constraintSize({ minHeight: '100%' })
        .padding({ left: Space.md, right: Space.md, top: this.isAlt() ? Space.lg : Space.sm, bottom: Space.md })
        .alignItems(HorizontalAlign.Center)
        .justifyContent(FlexAlign.Center)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      if (this.pickerOpen) {
        Column() {
          Column({ space: 6 }) {
            Row({ space: 6 }) {
              Text(OneLineStyle.pickerTitle()).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1)
              Button('✕').fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.skPanel()).width(32).height(32).padding(0).borderRadius(16)
                .onClick(() => { this.pickerOpen = false; })
            }
            .width('100%').alignItems(VerticalAlign.Center)
            Text(OneLineStyle.pickerDesc()).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(4).width('100%')
            Scroll() {
              Column({ space: 6 }) {
                ForEach(OneLineStyle.IDS, (pid: string) => {
                  Row({ space: 8 }) {
                    if (pid === 'standard') {
                      Text('✏️').fontSize(22).width(32).height(32).lineHeight(32).textAlign(TextAlign.Center)
                    } else if (pid === 'diner') {
                      Image($r('app.media.sbagh_diner')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'cyber') {
                      Image($r('app.media.sbagh_cyber')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'tide') {
                      Image($r('app.media.sbagh_tide')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'maid') {
                      Image($r('app.media.sbagh_maid')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'jianghu') {
                      Image($r('app.media.sbagh_jianghu')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'buzz') {
                      Image($r('app.media.sbagh_buzz')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'nonsense') {
                      Image($r('app.media.sbagh_nonsense')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'jungle') {
                      Image($r('app.media.sbagh_jungle')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'chibi') {
                      Image($r('app.media.sbagh_chibi')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else {
                      Image($r('app.media.sbagh_origami')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    }
                    Column({ space: 2 }) {
                      Text(OneLineStyle.packName(pid)).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(2).width('100%')
                      Text(OneLineStyle.packDesc(pid)).fontSize(FontSize.xxs).fontColor(this.skSoft()).width('100%')
                    }
                    .layoutWeight(1).alignItems(HorizontalAlign.Start)
                    Text(this.pack() === pid ? '✓' : '').fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.styAccent()).width(20).textAlign(TextAlign.End)
                  }
                  .width('100%').padding({ left: 9, right: 9, top: 6, bottom: 6 }).borderRadius(11)
                  .backgroundColor(this.pack() === pid ? this.skPanel() : this.skSurface())
                  .border({ width: 1, color: this.pack() === pid ? this.styAccent() : Skin.def().line })
                  .onClick(() => { this.chooseStyle(pid); })
                }, (pid: string) => pid)
              }
              .width('100%')
            }
            .width('100%')
            .constraintSize({ maxHeight: 360 })
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
          }
          .width('90%').constraintSize({ maxWidth: 380 }).padding(12)
          .backgroundColor(this.skSurface()).borderRadius(18).border({ width: 1, color: Skin.def().line })
        }
        .width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        .backgroundColor('#99000000')
        .onClick(() => { this.pickerOpen = false; })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.isAlt() ? this.dinerBg() : this.skSurface())
    .alignContent(Alignment.Top)
  }
}
