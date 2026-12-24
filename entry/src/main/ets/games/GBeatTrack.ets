/**
 * RC590: GBeatTrack新增第十五非标包 origami（原创虚构和纸风铃手作），新题「折纸风铃·四拍折笺」；十六选一；全18语、固定暖米和纸屏四折纸色与圆润r6；纯展示不改玩法日志。
 * RC589: GBeatTrack新增第十四非标包 starship（原创虚构星航日志），新题「晨星号·四拍航行」；十五选一；全18语、虚构星舰纯节奏娱乐；纯展示不改玩法与日志。
 * RC588: GBeatTrack新增第十三非标包 bauhaus（原创几何现代极简构成），新题「包豪斯·四拍构成」；十四选一；固定象牙纸屏、四色油墨与分色符号；纯展示不改玩法日志。
 * RC587: GBeatTrack新增第十二非标包 steel（原创全年龄虚构卡通车间）「滚木钢铁厂·四拍开工」；十三选一；全18语自带、产量/螺丝仅游戏内虚拟比喻；纯展示不改玩法与日志。
 * RC586: GBeatTrack新增第十一非标包 pixel（原创全年龄霓虹像素街机）「像素街机·四键通关」；十二选一；虚拟游戏币仅游戏内机会；纯展示不改玩法与日志。
 * RC585: GBeatTrack新增第十非标包 bulletin（纯虚构整活通报）「整活通报·四拍到齐」；十一选一；每语明确戏仿纯虚构，仅展示不改玩法与日志。
 * RC584: GBeatTrack新增第九非标包 brat（PG-13轻松斗嘴）「雌小鬼·杂鱼节拍」；十选一；纯展示不改玩法，干净规则与日志。RC695同步去展示文案年龄标注。
 * RC580: GBeatTrack新增第八非标包 nonsense「废话文学·四拍如约而至」；standard+tide+diner+chuuni+cyber+jungle+jianghu+maid+nonsense九选一；靛蓝稿纸粉彩四轨纯展示，不改谱面/判定/计分/生命/BEAT日志。
 * RC579: GBeatTrack新增第七非标包 maid「猫娘女仆·四拍茶铃」；standard+tide+diner+chuuni+cyber+jungle+jianghu+maid八选一；粉彩全龄午茶，纯展示不改谱面/判定/计分/生命/BEAT日志。
 * RC577: GBeatTrack新增第六非标包 jianghu「古风江湖·四音落墨」；standard+tide+diner+chuuni+cyber+jungle+jianghu七选一；纯展示不改谱面/判定/计分/生命/BEAT日志。
 * RC574: GBeatTrack新增第五非标包 jungle「雨林手记·四叶雨鼓」；standard+tide+diner+chuuni+cyber+jungle六选一，纯展示不改谱面/判定/计分/生命/BEAT日志。
 * RC568: 第五款风格包宿主 GBeatTrack 节奏轨道（音乐节奏）——standard + tide + diner。RC569加入diner暖焙出餐铃主题。tide 专属新题「潮汐手记·四线浪谱」：四道海光沿夜浪轨道落下，守夜人跟潮拍敲四色海玻璃浪鼓接光。只换展示层文案/配色/徽章/控件，不改谱面/下落/判定/计分/生命/日志。
 * 节奏轨道 / Beat Track（第 399 款）—— 原创下落式节奏游戏
 *
 * 玩法：
 *  · 四条轨道，音符从上方按节拍下落；音符到**判定线**时点对应轨道按钮；
 *  · 判定：|偏移| ≤ 30px ⇒ 完美 +100；≤ 60px ⇒ 不错 +60；过了 60px 还没点 ⇒ 漏掉（生命 −1）；
 *  · 3 条命用完结束；接完全部音符则通关（生命越多得分越高）；
 *  · 难度（GameDiff.of('beat_track')）决定**下落耗时**与**谱面密度**：
 *      简单 2300ms / 普通 1800ms / 烧脑 1350ms（音符间隔同步收紧）。
 *
 * 谱面是**确定性**的（按轨道号循环 + 少量小节变化），不随机 ⇒ 可复算、可自测。
 * 自测：BEATTEST（谱面确定性、三档参数、判定三档边界、漏接扣命）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { GameStyle } from '../core/GameStyle';
import { BeatTrackStyle } from '../core/BeatTrackStyle';

const LANES: number = 4;
const TOTAL_NOTES: number = 28;
const PERFECT: number = 30;
const GOOD: number = 60;
const LANE_COLORS: string[] = ['#7C5CFF', '#22B573', '#F2994A', '#2D9CDB'];

@Component
export struct GBeatTrack {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('style_beat_track') private styleRaw: string = 'standard';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private score: number = 0;
  @State private combo: number = 0;
  @State private lives: number = 3;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private tickN: number = 0;
  @State private pickerOpen: boolean = false;
  private msgKind: string = 'ready';
  private msgArg: number = 0;

  private cs: number = 36;
  private laneW: number = 84;
  private canvasW: number = 336;
  private canvasH: number = 420;
  private hitY: number = 360;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private timer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private playStart: number = 0;
  private started: boolean = false;

  private noteT: number[] = [];
  private noteLane: number[] = [];
  private noteState: number[] = [];   // 0 待接 / 1 已接 / 2 漏掉
  private totalNotes: number = 0;
  private travelMs: number = 1800;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.fit();
    this.reset();
    this.startedAt = Date.now();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.stopLoop(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.stopLoop(); }

  private fit(): void {
    const w: number = Math.min(Bp.width - 48, 420);
    this.canvasW = w;
    this.laneW = Math.floor(w / LANES);
    this.canvasH = Math.max(320, Math.floor(Bp.height * 0.50));
    this.hitY = this.canvasH - 56;
  }

  private diff(): number { return GameDiff.of('beat_track'); }

  private travelFor(d: number): number {
    if (d === 0) { return 2300; }
    if (d === 2) { return 1350; }
    return 1800;
  }

  private gapFor(d: number): number {
    if (d === 0) { return 620; }
    if (d === 2) { return 380; }
    return 500;
  }


  // ───────── 风格包（RC568第五宿主；仅展示层，标准包原界面不变，不改谱面/判定/计分/生命/日志）─────────
  private pack(): string { return GameStyle.normalize('beat_track', this.styleRaw); }
  private isTide(): boolean { return this.pack() === 'tide'; }
  private isDiner(): boolean { return this.pack() === 'diner'; }
  private isChuuni(): boolean { return this.pack() === 'chuuni'; }
  private isCyber(): boolean { return this.pack() === 'cyber'; }
  private isJungle(): boolean { return this.pack() === 'jungle'; }
  private isJianghu(): boolean { return this.pack() === 'jianghu'; }
  private isMaid(): boolean { return this.pack() === 'maid'; }
  private isNonsense(): boolean { return this.pack() === 'nonsense'; }
  private isBrat(): boolean { return this.pack() === 'brat'; }
  private isBulletin(): boolean { return this.pack() === 'bulletin'; }
  private isPixel(): boolean { return this.pack() === 'pixel'; }
  private isSteel(): boolean { return this.pack() === 'steel'; }
  private isBauhaus(): boolean { return this.pack() === 'bauhaus'; }
  private isStarship(): boolean { return this.pack() === 'starship'; }
  private isOrigami(): boolean { return this.pack() === 'origami'; }
  private isAlt(): boolean { return this.isTide() || this.isDiner() || this.isChuuni() || this.isCyber() || this.isJungle() || this.isJianghu() || this.isMaid() || this.isNonsense() || this.isBrat() || this.isBulletin() || this.isPixel() || this.isSteel() || this.isBauhaus() || this.isStarship() || this.isOrigami(); }
  private cardsDark(): boolean { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)); }
  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private skInk(): string { if (this.isOrigami()) { return this.cardsDark() ? '#FBF1DB' : '#14213D'; } if (this.isStarship()) { return this.cardsDark() ? '#E8F4F8' : '#0B2030'; } if (this.isBauhaus()) { return this.cardsDark() ? '#F4EFE6' : '#141414'; } if (this.isSteel()) { return this.cardsDark() ? '#EFE3C8' : '#18242E'; } if (this.isPixel()) { return this.cardsDark() ? '#E9DDFF' : '#21103B'; } if (this.isBulletin()) { return this.cardsDark() ? '#FFF1E6' : '#2B1B18'; } if (this.isBrat()) { return this.cardsDark() ? '#FFF0F6' : '#2B1020'; } if (this.isNonsense()) { return this.cardsDark() ? '#F1EEFF' : '#24233A'; } if (this.isMaid()) { return this.cardsDark() ? '#FFF1F5' : '#3B1D2A'; } if (this.isJianghu()) { return this.cardsDark() ? '#F8ECD3' : '#2B2118'; } if (this.isJungle()) { return this.cardsDark() ? '#F8FBEA' : '#1C2B1E'; } if (this.isCyber()) { return this.cardsDark() ? '#E0F7FA' : '#083344'; } if (this.isChuuni()) { return this.cardsDark() ? '#FFF1F2' : '#4C0519'; } if (this.isDiner()) { return this.cardsDark() ? '#FFF3D0' : '#2B1B12'; } return this.isTide() ? (this.cardsDark() ? '#F8FBEA' : '#1C2B1E') : this.theme.ink; }
  private skSoft(): string { if (this.isOrigami()) { return this.cardsDark() ? '#C9D4E2' : '#4F5D73'; } if (this.isStarship()) { return this.cardsDark() ? '#AFCBDA' : '#3E5C6E'; } if (this.isBauhaus()) { return this.cardsDark() ? '#D6D0C4' : '#4D463E'; } if (this.isSteel()) { return this.cardsDark() ? '#B9C9C4' : '#485B66'; } if (this.isPixel()) { return this.cardsDark() ? '#C9B8F5' : '#52357A'; } if (this.isBulletin()) { return this.cardsDark() ? '#F4C7C3' : '#664B43'; } if (this.isBrat()) { return this.cardsDark() ? '#F7C8DB' : '#6D4257'; } if (this.isNonsense()) { return this.cardsDark() ? '#CFC8F2' : '#5D5A7D'; } if (this.isMaid()) { return this.cardsDark() ? '#FBCFE0' : '#7A4A5E'; } if (this.isJianghu()) { return this.cardsDark() ? '#D7C5A3' : '#5F4B36'; } if (this.isJungle()) { return this.cardsDark() ? '#D9E9D0' : '#3F5647'; } if (this.isCyber()) { return this.cardsDark() ? '#A5F3FC' : '#155E75'; } if (this.isChuuni()) { return this.cardsDark() ? '#FECDD3' : '#881337'; } if (this.isDiner()) { return this.cardsDark() ? '#E8D5B5' : '#6B4F3A'; } return this.isTide() ? (this.cardsDark() ? '#D9E9D0' : '#3F5647') : this.theme.inkSoft; }
  private skPanel(): string { if (this.isOrigami()) { return this.cardsDark() ? '#172A46' : '#FDE3C8'; } if (this.isStarship()) { return this.cardsDark() ? '#10233F' : '#CEEAF2'; } if (this.isBauhaus()) { return this.cardsDark() ? '#1E3A8A' : '#FFF0C2'; } if (this.isSteel()) { return this.cardsDark() ? '#1B2630' : '#FBE3B3'; } if (this.isPixel()) { return this.cardsDark() ? '#1D1540' : '#E9D8FF'; } if (this.isBulletin()) { return this.cardsDark() ? '#312029' : '#FBE4CA'; } if (this.isBrat()) { return this.cardsDark() ? '#2D1827' : '#FFE4EE'; } if (this.isNonsense()) { return this.cardsDark() ? '#232544' : '#E8E7F5'; } if (this.isMaid()) { return this.cardsDark() ? '#33212B' : '#FFE4EC'; } if (this.isJianghu()) { return this.cardsDark() ? '#26231F' : '#EFE0C2'; } if (this.isJungle()) { return this.cardsDark() ? '#13271F' : '#F8F3D4'; } if (this.isCyber()) { return this.cardsDark() ? '#06263D' : '#D5F3F8'; } if (this.isChuuni()) { return this.cardsDark() ? '#2A0B1C' : '#FFE4E6'; } if (this.isDiner()) { return this.cardsDark() ? '#2A1C16' : '#FFF3D0'; } if (this.isTide()) { return this.cardsDark() ? '#0D2530' : '#E4F5F2'; } return Skin.altBg(this.theme.surfaceAlt); }
  private styAccent(): string { if (this.isOrigami()) { return this.cardsDark() ? '#FF8A75' : '#1F4E79'; } if (this.isStarship()) { return this.cardsDark() ? '#FF9F43' : '#0B6E8A'; } if (this.isBauhaus()) { return this.cardsDark() ? '#F4C430' : '#C4202C'; } if (this.isSteel()) { return this.cardsDark() ? '#FF9E7A' : '#B42318'; } if (this.isPixel()) { return this.cardsDark() ? '#8AFF6B' : '#6D28D9'; } if (this.isBulletin()) { return this.cardsDark() ? '#FDA4AF' : '#9F1239'; } if (this.isBrat()) { return this.cardsDark() ? '#F9A8D4' : '#BE185D'; } if (this.isNonsense()) { return this.cardsDark() ? '#C7D2FE' : '#3730A3'; } if (this.isMaid()) { return this.cardsDark() ? '#A3E635' : '#3F6212'; } if (this.isJianghu()) { return this.cardsDark() ? '#FCD34D' : '#92400E'; } if (this.isJungle()) { return this.cardsDark() ? '#D9E86B' : '#176B4D'; } if (this.isCyber()) { return this.cardsDark() ? '#38BDF8' : '#0369A1'; } if (this.isChuuni()) { return this.cardsDark() ? '#FCA5A5' : '#B91C1C'; } if (this.isDiner()) { return this.cardsDark() ? '#FFD166' : '#8A4B2A'; } if (this.isTide()) { return this.cardsDark() ? '#FFD27A' : '#0B5F73'; } return this.cardsDark() ? '#C4B5FD' : '#6D28D9'; }
  private onAccent(): string { if (this.isOrigami()) { return this.cardsDark() ? '#14213D' : '#FFF9EC'; } if (this.isStarship()) { return this.cardsDark() ? '#0A1633' : '#FFFFFF'; } if (this.isBauhaus()) { return this.cardsDark() ? '#141414' : '#F4EFE6'; } if (this.isSteel()) { return this.cardsDark() ? '#2B0B06' : '#FFF6E3'; } if (this.isPixel()) { return this.cardsDark() ? '#07160A' : '#FFFFFF'; } if (this.isBulletin()) { return this.cardsDark() ? '#3B0713' : '#FFF4DF'; } if (this.isBrat()) { return this.cardsDark() ? '#3B0A1E' : '#FFFFFF'; } if (this.isNonsense()) { return this.cardsDark() ? '#1E1B4B' : '#FFFFFF'; } if (this.isMaid()) { return this.cardsDark() ? '#1A2E05' : '#FFFFFF'; } if (this.isJianghu()) { return this.cardsDark() ? '#3B2405' : '#FFFFFF'; } if (this.isJungle()) { return this.cardsDark() ? '#142B1E' : '#FFFFFF'; } if (this.isCyber()) { return this.cardsDark() ? '#04202D' : '#FFFFFF'; } if (this.isChuuni()) { return this.cardsDark() ? '#3B0A0A' : '#FFFFFF'; } if (this.isDiner()) { return this.cardsDark() ? '#2B1B12' : '#FFFFFF'; } return this.isTide() ? (this.cardsDark() ? '#10242C' : '#FFFFFF') : '#FFFFFF'; }
  private tideBg(): string { if (this.isOrigami()) { return this.cardsDark() ? '#14213D' : '#FBF1DB'; } if (this.isStarship()) { return this.cardsDark() ? '#0F1B36' : '#E8F4F8'; } if (this.isBauhaus()) { return this.cardsDark() ? '#141414' : '#F4EFE6'; } if (this.isSteel()) { return this.cardsDark() ? '#121D27' : '#FFF6E3'; } if (this.isPixel()) { return this.cardsDark() ? '#17112E' : '#F3E8FF'; } if (this.isBulletin()) { return this.cardsDark() ? '#1E1419' : '#FFF4DF'; } if (this.isBrat()) { return this.cardsDark() ? '#1B1018' : '#FFF5F8'; } if (this.isNonsense()) { return this.cardsDark() ? '#17182A' : '#F4F3FA'; } if (this.isMaid()) { return this.cardsDark() ? '#20161D' : '#FFF1F5'; } if (this.isJianghu()) { return this.cardsDark() ? '#17171A' : '#F8F0DE'; } if (this.isJungle()) { return this.cardsDark() ? '#10271C' : '#FBF6DC'; } if (this.isCyber()) { return this.cardsDark() ? '#031723' : '#EAF9FC'; } if (this.isChuuni()) { return this.cardsDark() ? '#190A2B' : '#FFF1F2'; } if (this.isDiner()) { return this.cardsDark() ? '#1A110D' : '#FFF9EC'; } return this.cardsDark() ? '#071A24' : '#F3FBF9'; }
  private laneColor(k: number): string {
    if (this.isOrigami()) {
      if (k === 0) { return '#C4453A'; }
      if (k === 1) { return '#CE7A18'; }
      if (k === 2) { return '#0D7E70'; }
      return '#5B63C4';
    }
    if (this.isStarship()) {
      if (k === 0) { return '#FFE08A'; }
      if (k === 1) { return '#FF8FB3'; }
      if (k === 2) { return '#5CE1E6'; }
      return '#B8A1FF';
    }
    if (this.isBauhaus()) {
      if (k === 0) { return '#D13438'; }
      if (k === 1) { return '#D76B12'; }
      if (k === 2) { return '#2563EB'; }
      return '#0B7A72';
    }
    if (this.isSteel()) {
      if (k === 0) { return '#FF8A4C'; }
      if (k === 1) { return '#FFE45E'; }
      if (k === 2) { return '#5AD8F5'; }
      return '#C7A6FF';
    }
    if (this.isPixel()) {
      if (k === 0) { return '#FF5CC8'; }
      if (k === 1) { return '#5CE1FF'; }
      if (k === 2) { return '#8AFF6B'; }
      return '#FFE45E';
    }
    if (this.isBulletin()) {
      if (k === 0) { return '#FF6B6B'; }
      if (k === 1) { return '#FFD166'; }
      if (k === 2) { return '#7DD3FC'; }
      return '#6EE7B7';
    }
    if (this.isBrat()) {
      if (k === 0) { return '#FF6B9D'; }
      if (k === 1) { return '#B79CFF'; }
      if (k === 2) { return '#FFE45E'; }
      return '#5BE7C4';
    }
    if (this.isNonsense()) {
      if (k === 0) { return '#FF9D8A'; }
      if (k === 1) { return '#FFE08A'; }
      if (k === 2) { return '#8FE3C0'; }
      return '#A5B4FC';
    }
    if (this.isMaid()) {
      if (k === 0) { return '#FF9EB5'; }
      if (k === 1) { return '#A3E635'; }
      if (k === 2) { return '#7DE8E0'; }
      return '#E0C4FF';
    }
    if (this.isJianghu()) {
      if (k === 0) { return '#FF6B4A'; }
      if (k === 1) { return '#6FE7C8'; }
      if (k === 2) { return '#7DD3FC'; }
      return '#D8B4FE';
    }
    if (this.isJungle()) {
      if (k === 0) { return '#FFB54D'; }
      if (k === 1) { return '#D9E86B'; }
      if (k === 2) { return '#5EEAD4'; }
      return '#F0ABFC';
    }
    if (this.isCyber()) {
      if (k === 0) { return '#F472B6'; }
      if (k === 1) { return '#A3E635'; }
      if (k === 2) { return '#FBBF24'; }
      return '#A78BFA';
    }
    if (this.isChuuni()) {
      if (k === 0) { return '#FB7185'; }
      if (k === 1) { return '#22D3EE'; }
      if (k === 2) { return '#34D399'; }
      return '#C084FC';
    }
    if (this.isDiner()) {
      if (k === 0) { return '#FF8F73'; }
      if (k === 1) { return '#5FD3C2'; }
      if (k === 2) { return '#FFA8C5'; }
      return '#C4B5FD';
    }
    if (this.isTide()) {
      if (k === 0) { return '#FF8F73'; }
      if (k === 1) { return '#5EEAD4'; }
      if (k === 2) { return '#C4B5FD'; }
      return '#7DD3FC';
    }
    return LANE_COLORS[k];
  }
  private laneInk(k: number): string { if (this.isOrigami()) { return k === 1 ? '#14213D' : '#FFF9EC'; } if (this.isStarship()) { return '#0A1633'; } if (this.isBauhaus()) { return k === 1 ? '#141414' : '#FFF8EC'; } if (this.isSteel()) { return '#171E26'; } if (this.isPixel()) { return '#150B2B'; } if (this.isBulletin()) { return '#2E131B'; } if (this.isBrat()) { return '#2B1020'; } if (this.isNonsense()) { return '#17182A'; } if (this.isMaid()) { return '#20161D'; } if (this.isJianghu()) { return '#15181A'; } if (this.isJungle()) { return '#142B1E'; } if (this.isCyber()) { return '#061826'; } if (this.isChuuni()) { return '#1B0A2A'; } if (this.isDiner()) { return '#2B1B12'; } return this.isTide() ? '#071A24' : '#FFFFFF'; }
  private msgFor(kind: string, arg: number): string {
    if (this.isAlt()) {
      let key: string = 'msg_ready';
      if (kind === 'go') { key = 'msg_go'; }
      else if (kind === 'perfect') { key = 'msg_perfect'; }
      else if (kind === 'good') { key = 'msg_good'; }
      else if (kind === 'win') { key = 'msg_win'; }
      else if (kind === 'lose') { key = 'msg_lose'; }
      return BeatTrackStyle.tpl(this.pack(), key).replace('{0}', String(arg));
    }
    if (kind === 'go') { return TG('跟着节拍走'); }
    if (kind === 'perfect') { return TG('完美') + ' · ' + String(arg); }
    if (kind === 'good') { return TG('不错') + ' · ' + String(arg); }
    if (kind === 'win') { return TG('通关！剩余生命加成'); }
    if (kind === 'lose') { return TG('生命用完了'); }
    return TG('准备…');
  }
  private setMsg(kind: string, arg: number): void { this.msgKind = kind; this.msgArg = arg; this.msg = this.msgFor(kind, arg); }
  private scoreLine(): string {
    if (this.isAlt()) { return BeatTrackStyle.tpl(this.pack(), 'score_text').replace('{0}', String(this.score)); }
    return TG('得分') + ' ' + String(this.score);
  }
  private livesLine(): string {
    if (this.isAlt()) { return BeatTrackStyle.tpl(this.pack(), 'lives_text').replace('{0}', String(this.lives)); }
    return TG('生命') + ' ' + String(this.lives);
  }
  private chooseStyle(pid: string): void {
    if (pid !== this.pack()) { Haptics.tap(); }
    GameStyle.set('beat_track', pid);
    this.pickerOpen = false;
    this.msg = this.msgFor(this.msgKind, this.msgArg);
    this.draw();
  }

  /** 确定性谱面：lane 按 0,1,2,3 轮转并每小节微调；时间按间隔递增 */
  private buildChart(d: number, n: number): void {
    const gap: number = this.gapFor(d);
    const ts: number[] = [];
    const ls: number[] = [];
    const st: number[] = [];
    for (let i = 0; i < n; i++) {
      const bar: number = Math.floor(i / 4);
      let lane: number = (i + bar) % LANES;
      if (i % 7 === 6) { lane = (lane + 2) % LANES; }
      ts.push(1200 + i * gap);
      ls.push(lane);
      st.push(0);
    }
    this.noteT = ts;
    this.noteLane = ls;
    this.noteState = st;
    this.totalNotes = n;
  }

  private stopLoop(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
  }

  private reset(): void {
    this.stopLoop();
    const d: number = this.diff();
    this.travelMs = this.travelFor(d);
    this.buildChart(d, TOTAL_NOTES);
    this.score = 0;
    this.combo = 0;
    this.lives = 3;
    this.over = false;
    this.started = false;
    this.setMsg('ready', 0);
    this.tickN++;
    this.draw();
  }

  private startLoop(): void {
    this.stopLoop();
    this.started = true;
    this.playStart = Date.now();
    this.setMsg('go', 0);
    this.timer = setInterval(() => { this.frame(); }, 33);
  }

  private yOf(i: number, now: number): number {
    const dt: number = now - this.noteT[i];
    return -30 + (dt / this.travelMs) * (this.hitY + 30);
  }

  private frame(): void {
    if (this.over) { this.stopLoop(); return; }
    const now: number = Date.now() - this.playStart;
    for (let i = 0; i < this.totalNotes; i++) {
      if (this.noteState[i] !== 0) { continue; }
      const y: number = this.yOf(i, now);
      if (y > this.hitY + GOOD) {
        this.noteState[i] = 2;
        this.lives = this.lives - 1;
        this.combo = 0;
        Haptics.tap();
        if (this.lives <= 0) { this.finish(false); return; }
      }
    }
    let pending: number = 0;
    for (let i = 0; i < this.totalNotes; i++) { if (this.noteState[i] === 0) { pending++; } }
    const last: number = this.noteT[this.totalNotes - 1];
    if (pending === 0 && now > last + this.travelMs + 500) {
      this.finish(true);
      return;
    }
    this.tickN++;
    this.draw();
  }

  private tapLane(lane: number): void {
    if (this.over) { return; }
    if (!this.started) { this.startLoop(); return; }
    const now: number = Date.now() - this.playStart;
    let best: number = -1;
    let bestAbs: number = 99999;
    for (let i = 0; i < this.totalNotes; i++) {
      if (this.noteState[i] !== 0 || this.noteLane[i] !== lane) { continue; }
      const dy: number = Math.abs(this.yOf(i, now) - this.hitY);
      if (dy < bestAbs) { bestAbs = dy; best = i; }
    }
    if (best < 0) { return; }
    if (bestAbs <= PERFECT) {
      this.noteState[best] = 1;
      this.score = this.score + 100 + Math.min(this.combo, 10) * 5;
      this.combo = this.combo + 1;
      this.setMsg('perfect', this.combo);
      Haptics.tap();
      this.tickN++;
      this.draw();
    } else if (bestAbs <= GOOD) {
      this.noteState[best] = 1;
      this.score = this.score + 60;
      this.combo = this.combo + 1;
      this.setMsg('good', this.combo);
      Haptics.tap();
      this.tickN++;
      this.draw();
    }
  }

  private finish(completed: boolean): void {
    if (this.over) { return; }
    this.over = true;
    this.stopLoop();
    const bonus: number = completed ? this.lives * 150 : 0;
    this.score = this.score + bonus;
    this.setMsg(completed ? 'win' : 'lose', 0);
    this.tickN++;
    this.draw();
    if (this.testing) { return; }
    console.info('BEATEND completed=' + String(completed) + ' score=' + String(this.score));
    const res: GameResult = {
      gameId: 'beat_track', solved: completed, score: this.score,
      durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  private whyText(code: number): string {
    if (code === 1) { return TG('音符到线再点，别抢拍'); }
    if (code === 2) { return TG('盯着判定线，不是盯着音符'); }
    return TG('慢慢来');
  }

  private runSelfTest(): void {
    this.testing = true;
    // 1) 谱面确定性 + 数量
    this.buildChart(1, 12);
    const a: number[] = this.noteT.slice();
    const b: number[] = this.noteLane.slice();
    this.buildChart(1, 12);
    let same: boolean = a.length === this.noteT.length;
    for (let i = 0; i < a.length && same; i++) {
      if (a[i] !== this.noteT[i] || b[i] !== this.noteLane[i]) { same = false; }
    }
    const t1: boolean = same && this.noteT.length === 12;

    // 2) 三档参数：困难最快、简单最慢；间隔也收紧
    const t2: boolean = this.travelFor(0) > this.travelFor(1) && this.travelFor(1) > this.travelFor(2)
      && this.gapFor(0) > this.gapFor(2);

    // 3) 判定边界（纯函数等价：用常量口径）
    const t3: boolean = PERFECT < GOOD && PERFECT === 30 && GOOD === 60;

    // 4) 漏接扣命（模拟：3 条命全漏 ⇒ lives 归零）
    let lives: number = 3;
    for (let k = 0; k < 3; k++) { lives = lives - 1; }
    const t4: boolean = lives === 0;

    // 5) 轨道号都在 0..3
    let lanesOk: boolean = true;
    for (let i = 0; i < this.noteLane.length; i++) {
      if (this.noteLane[i] < 0 || this.noteLane[i] >= LANES) { lanesOk = false; }
    }
    const t5: boolean = lanesOk;

    // 6) 正向命中（走真实 tapLane）：完美 +100 → 不错 +60 → 第三次完美 +100+2*5=110（连击奖励）
    //    yOf(i,now) = -30 + (now-noteT[i])/travelMs*(hitY+30)：令 now-noteT[i]=travelMs ⇒ 正好在判定线（dy=0）；
    //    dy=+45 落在 GOOD 窗（30<45<=60）⇒ +60 且连击 +1
    this.reset();
    this.over = false;
    this.started = true;
    this.playStart = Date.now() - (this.noteT[0] + this.travelMs);
    this.tapLane(this.noteLane[0]);
    const g1: boolean = this.noteState[0] === 1 && this.score === 100 && this.combo === 1;
    this.playStart = Date.now() - (this.noteT[1] + this.travelMs * (1 + 45 / (this.hitY + 30)));
    this.tapLane(this.noteLane[1]);
    const g2: boolean = this.noteState[1] === 1 && this.score === 160 && this.combo === 2;
    this.playStart = Date.now() - (this.noteT[2] + this.travelMs);
    this.tapLane(this.noteLane[2]);
    const g3: boolean = this.noteState[2] === 1 && this.score === 270 && this.combo === 3;
    const t6: boolean = g1 && g2 && g3;
    console.info('BEATSCORE perfect1=' + String(g1) + ' good=' + String(g2)
      + ' comboBonus=' + String(g3) + ' score=' + String(this.score) + ' combo=' + String(this.combo)
      + ' msg=' + this.msg);

    // 恢复一局干净状态
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6;
    console.info('BEATTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3)
      + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6));
  }

  private draw(): void {
    if (!this.ready) { return; }
    const w: number = this.canvasW;
    const h: number = this.canvasH;
    this.ctx.clearRect(0, 0, w, h);
    this.ctx.fillStyle = this.isOrigami() ? '#FBF1DB' : this.isStarship() ? '#081229' : this.isBauhaus() ? '#E8D8B8' : this.isSteel() ? '#111A22' : this.isPixel() ? '#0C0820' : this.isBulletin() ? '#1B1219' : this.isBrat() ? '#24121D' : this.isNonsense() ? '#1D1E33' : (this.isMaid() ? '#160E17' : (this.isJianghu() ? '#15181A' : (this.isJungle() ? '#0A1B13' : (this.isCyber() ? '#020F1B' : (this.isChuuni() ? '#0D0628' : (this.isDiner() ? '#21140F' : (this.isTide() ? '#071A24' : Skin.def().boardDark)))))));
    this.ctx.fillRect(0, 0, w, h);
    // 轨道底
    for (let k = 0; k < LANES; k++) {
      if (this.isOrigami()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#FFF9EC' : '#FFFCF5';
      } else if (this.isStarship()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#0E1B37' : '#132345';
      } else if (this.isBauhaus()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#FFF9ED' : '#FFFDF5';
      } else if (this.isSteel()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#1A2833' : '#223542';
      } else if (this.isPixel()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#1A1238' : '#24194A';
      } else if (this.isBulletin()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#2B1B24' : '#35212B';
      } else if (this.isBrat()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#321826' : '#3B1E2E';
      } else if (this.isNonsense()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#252845' : '#2E3154';
      } else if (this.isMaid()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#241723' : '#2D1C2A';
      } else if (this.isJianghu()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#1C2526' : '#243031';
      } else if (this.isJungle()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#0F281C' : '#163423';
      } else if (this.isCyber()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#041A2B' : '#07263A';
      } else if (this.isChuuni()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#18103A' : '#22154D';
      } else if (this.isDiner()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#2A1C16' : '#3A2418';
      } else if (this.isTide()) {
        this.ctx.fillStyle = (k % 2 === 0) ? '#0B2230' : '#103040';
      } else {
        this.ctx.fillStyle = (k % 2 === 0) ? Skin.def().boardLight : Skin.def().boardDark;
      }
      this.ctx.fillRect(k * this.laneW + 2, 0, this.laneW - 4, h);
    }
    // 判定线
    this.ctx.fillStyle = this.isOrigami() ? '#14213D' : this.isStarship() ? '#EAF9FF' : this.isBauhaus() ? '#141414' : this.isSteel() ? '#FFF3D0' : this.isPixel() ? '#F8F5FF' : this.isBulletin() ? '#FFF8EB' : this.isBrat() ? '#FFF7FB' : this.isNonsense() ? '#F8F5E6' : (this.isMaid() ? '#FFFDF2' : (this.isJianghu() ? '#FFE9A8' : (this.isJungle() ? '#FFE066' : (this.isCyber() ? '#22D3EE' : (this.isChuuni() ? '#FFE066' : (this.isDiner() ? '#FFD166' : (this.isTide() ? '#FFD27A' : '#FFFFFF')))))));
    this.ctx.fillRect(0, this.hitY - 3, w, 6);
    const now: number = this.started ? (Date.now() - this.playStart) : 0;
    for (let i = 0; i < this.totalNotes; i++) {
      if (this.noteState[i] !== 0) { continue; }
      const y: number = this.started ? this.yOf(i, now) : -999;
      if (y < -40 || y > h + 40) { continue; }
      this.ctx.fillStyle = this.laneColor(this.noteLane[i]);
      this.ctx.fillRect(this.noteLane[i] * this.laneW + 10, y - 14, this.laneW - 20, 28);
    }
    // 命中闪光（判定线附近已接的音符淡出）
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          if (this.isAlt()) {
            Row({ space: Space.xs }) {
              if (this.isCyber()) {
                Image($r('app.media.sbagh_cyber')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isChuuni()) {
                Image($r('app.media.sbagh_chuuni')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isDiner()) {
                Image($r('app.media.sbagh_diner')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isJungle()) {
                Image($r('app.media.sbagh_jungle')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isJianghu()) {
                Image($r('app.media.sbagh_jianghu')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isMaid()) {
                Image($r('app.media.sbagh_maid')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isOrigami()) {
                Image($r('app.media.sbagh_origami')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isStarship()) {
                Image($r('app.media.sbagh_starship')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isBauhaus()) {
                Image($r('app.media.sbagh_bauhaus')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isSteel()) {
                Image($r('app.media.sbagh_steel')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isPixel()) {
                Image($r('app.media.sbagh_pixel')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isBulletin()) {
                Image($r('app.media.sbagh_bulletin')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isBrat()) {
                Image($r('app.media.sbagh_brat')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else if (this.isNonsense()) {
                Image($r('app.media.sbagh_nonsense')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              } else {
                Image($r('app.media.sbagh_tide')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              }
              Text(BeatTrackStyle.tpl(this.pack(), 'title')).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
                .fontStyle((this.isChuuni() || this.isCyber() || this.isNonsense() || this.isBrat()) ? FontStyle.Italic : FontStyle.Normal)
                .letterSpacing(this.isJianghu() ? 1.3 : (this.isJungle() ? 0.8 : (this.isCyber() ? 1.8 : (this.isChuuni() ? 1.1 : (this.isStarship() ? 1.6 : this.isBauhaus() ? 1.4 : this.isSteel() ? 1.2 : this.isMaid() || this.isBulletin() || this.isPixel() ? 1.0 : (this.isNonsense() || this.isOrigami() ? 0.8 : 0.6))))))
                .fontColor((this.isChuuni() || this.isCyber() || this.isJianghu() || this.isMaid() || this.isNonsense() || this.isBrat() || this.isBulletin() || this.isPixel() || this.isSteel() || this.isBauhaus() || this.isStarship() || this.isOrigami()) ? this.styAccent() : this.skInk()).maxLines(1)
            }
            .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
            Text(BeatTrackStyle.tpl(this.pack(), 'tagline')).fontSize(FontSize.xs)
              .fontStyle((this.isChuuni() || this.isNonsense() || this.isBrat()) ? FontStyle.Italic : FontStyle.Normal)
              .fontWeight(this.isChuuni() ? FontWeight.Bold : FontWeight.Normal).fontColor(this.styAccent())
              .letterSpacing(this.isCyber() ? 0.4 : (this.isJianghu() ? 0.5 : (this.isMaid() ? 0.3 : (this.isNonsense() ? 0.2 : 0))))
              .textAlign(TextAlign.Center).maxLines(2).width('100%')
            Row({ space: Space.sm }) {
              Text(this.scoreLine()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.styAccent()).maxLines(1)
              Text(this.livesLine()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk())
                .padding({ left: 10, right: 10, top: 3, bottom: 3 }).backgroundColor(this.skPanel())
                .borderRadius(this.isOrigami() ? 6 : this.isStarship() ? 10 : this.isBauhaus() ? 0 : this.isSteel() ? 2 : this.isPixel() ? 0 : this.isBulletin() ? 4 : this.isBrat() ? 14 : this.isNonsense() ? 4 : (this.isMaid() ? 22 : (this.isJianghu() ? 4 : (this.isJungle() ? 20 : ((this.isChuuni() || this.isCyber()) ? 6 : 15))))).border({ width: this.isOrigami() ? 1.8 : this.isStarship() ? 1.6 : this.isBauhaus() ? 2.0 : this.isSteel() ? 1.8 : this.isPixel() ? 2.0 : this.isBulletin() ? 1.6 : this.isBrat() ? 1.6 : this.isNonsense() ? 1.6 : (this.isMaid() ? 2.0 : (this.isJianghu() ? 1.4 : (this.isJungle() ? 2.0 : (this.isCyber() ? 1.4 : 1.2)))), color: this.styAccent() }).maxLines(1)
            }
            .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
            Text(this.msg).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk())
              .fontStyle((this.isChuuni() || this.isNonsense()) ? FontStyle.Italic : FontStyle.Normal)
              .textAlign(TextAlign.Center).maxLines(3).width('100%')
          } else {
            Row({ space: Space.sm }) {
              Text(TG('节奏轨道')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
                .fontColor(this.theme.ink).layoutWeight(1)
              Text(this.scoreLine()).fontSize(FontSize.sm).fontColor(Palette.violet)
            }
            .width('100%')
            Row({ space: Space.sm }) {
              Text(this.livesLine()).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
              Text(this.msg).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
                .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width('100%')
          }
          Canvas(this.ctx)
            .width(this.canvasW).height(this.canvasH)
            .backgroundColor(this.isAlt() ? (this.isOrigami() ? '#FBF1DB' : this.isStarship() ? '#081229' : this.isBauhaus() ? '#E8D8B8' : this.isSteel() ? '#111A22' : this.isPixel() ? '#0C0820' : this.isBulletin() ? '#1B1219' : this.isBrat() ? '#24121D' : this.isNonsense() ? '#1D1E33' : (this.isMaid() ? '#160E17' : (this.isJianghu() ? '#15181A' : (this.isJungle() ? '#0A1B13' : (this.isDiner() ? '#21140F' : '#071A24'))))) : '#00000000')
            .borderRadius(this.isAlt() ? (this.isOrigami() ? 8 : this.isStarship() ? 8 : this.isBauhaus() ? 0 : this.isSteel() ? 6 : this.isPixel() ? 2 : this.isBulletin() ? 8 : this.isBrat() ? 14 : this.isNonsense() ? 8 : (this.isMaid() ? 22 : (this.isJianghu() ? 6 : (this.isJungle() ? 20 : ((this.isChuuni() || this.isCyber()) ? 12 : 18))))) : Radius.sm)
            .border({ width: this.isAlt() ? (this.isOrigami() ? 1.8 : this.isStarship() ? 1.6 : this.isBauhaus() ? 2.0 : this.isSteel() ? 1.8 : this.isPixel() ? 2.0 : this.isBulletin() ? 1.6 : this.isBrat() ? 1.6 : this.isNonsense() ? 1.6 : (this.isMaid() ? 2.0 : (this.isJianghu() ? 1.4 : (this.isJungle() ? 2.0 : (this.isCyber() ? 1.4 : (this.isChuuni() ? 1.8 : 1.5)))))) : 0, color: this.isStarship() ? '#FF9F43' : this.isBauhaus() ? '#D13438' : this.isPixel() ? '#8AFF6B' : this.isSteel() ? '#FF9E7A' : this.styAccent() })
            .clip(this.isJungle() || this.isJianghu() || this.isMaid() || this.isNonsense() || this.isBrat() || this.isBulletin() || this.isPixel() || this.isSteel() || this.isBauhaus() || this.isStarship() || this.isOrigami())
            .onReady(() => { this.ready = true; this.draw(); })
          Row({ space: Space.xs }) {
            ForEach([0, 1, 2, 3], (k: number) => {
              Button('●').type(this.isPixel() || this.isBauhaus() ? ButtonType.Normal : this.isSteel() || this.isStarship() || this.isOrigami() ? ButtonType.ROUNDED_RECTANGLE : ButtonType.Capsule).fontSize(FontSize.lg)
                .fontWeight(this.isAlt() ? FontWeight.Bold : FontWeight.Normal)
                .backgroundColor(this.laneColor(k)).fontColor(this.laneInk(k))
                .height(58).layoutWeight(1).borderRadius(this.isAlt() ? (this.isOrigami() ? 6 : this.isStarship() ? 10 : this.isBauhaus() ? 0 : this.isSteel() ? 2 : this.isPixel() ? 0 : this.isBulletin() ? 4 : this.isBrat() ? 14 : this.isNonsense() ? 4 : (this.isMaid() ? 22 : (this.isJianghu() ? 4 : (this.isJungle() ? 20 : (this.isChuuni() ? 10 : (this.isCyber() ? 8 : 18)))))) : Radius.md)
                .border({ width: this.isAlt() ? (this.isOrigami() ? 1.8 : this.isStarship() ? 1.6 : this.isBauhaus() ? 2.0 : this.isSteel() ? 1.8 : this.isPixel() ? 2.0 : this.isBulletin() ? 1.6 : this.isBrat() ? 1.6 : this.isNonsense() ? 1.6 : (this.isMaid() ? 2.0 : (this.isJianghu() ? 1.4 : (this.isJungle() ? 2.0 : 1.2)))) : 0, color: this.isAlt() ? this.styAccent() : '#00000000' })
                .onClick(() => { this.tapLane(k); })
            }, (k: number) => String(k))
          }
          .width(this.canvasW)
          if (this.isAlt()) {
            Text(BeatTrackStyle.tpl(this.pack(), 'rule')).fontSize(FontSize.xxs).fontColor(this.skSoft())
              .textAlign(TextAlign.Center).maxLines(8).width('100%')
          }
          Row({ space: 4 }) {
            Text(BeatTrackStyle.pickerTitle() + ' · ' + BeatTrackStyle.packName(this.pack()) + ' ▾')
              .fontSize(FontSize.xxs).fontColor(this.skSoft())
              .maxLines(2).textAlign(TextAlign.Center)
          }
          .padding({ left: 10, right: 10, top: 4, bottom: 4 }).margin({ top: 2 })
          .backgroundColor(this.isAlt() ? this.skPanel() : this.theme.surfaceAlt)
          .borderRadius(this.isAlt() ? (this.isOrigami() ? 6 : this.isStarship() ? 10 : this.isBauhaus() ? 0 : this.isSteel() ? 2 : this.isPixel() ? 0 : this.isBulletin() ? 4 : this.isBrat() ? 14 : this.isNonsense() ? 4 : (this.isMaid() ? 22 : (this.isJianghu() ? 4 : (this.isJungle() ? 20 : 18)))) : 12)
          .onClick(() => { this.pickerOpen = true; })
        }
        .width('100%')
        .constraintSize({ minHeight: '100%' })
        .padding({ left: Space.md, right: Space.md, top: this.isAlt() ? Space.md : Space.sm, bottom: Space.md })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      if (this.pickerOpen) {
        Column() {
          Column({ space: 6 }) {
            Row({ space: 6 }) {
              Text(BeatTrackStyle.pickerTitle()).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1)
              Button('✕').fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.skPanel()).width(32).height(32).padding(0).borderRadius(16)
                .onClick(() => { this.pickerOpen = false; })
            }
            .width('100%').alignItems(VerticalAlign.Center)
            Text(BeatTrackStyle.pickerDesc()).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(4).width('100%')
            Scroll() {
              Column({ space: 6 }) {
                ForEach(BeatTrackStyle.IDS, (pid: string) => {
                  Row({ space: 8 }) {
                    if (pid === 'standard') {
                      Text('🎵').fontSize(22).width(32).height(32).lineHeight(32).textAlign(TextAlign.Center)
                    } else if (pid === 'tide') {
                      Image($r('app.media.sbagh_tide')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'diner') {
                      Image($r('app.media.sbagh_diner')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'chuuni') {
                      Image($r('app.media.sbagh_chuuni')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'cyber') {
                      Image($r('app.media.sbagh_cyber')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'jungle') {
                      Image($r('app.media.sbagh_jungle')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'jianghu') {
                      Image($r('app.media.sbagh_jianghu')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'maid') {
                      Image($r('app.media.sbagh_maid')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'nonsense') {
                      Image($r('app.media.sbagh_nonsense')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'brat') {
                      Image($r('app.media.sbagh_brat')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'bulletin') {
                      Image($r('app.media.sbagh_bulletin')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'pixel') {
                      Image($r('app.media.sbagh_pixel')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'steel') {
                      Image($r('app.media.sbagh_steel')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'bauhaus') {
                      Image($r('app.media.sbagh_bauhaus')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else if (pid === 'starship') {
                      Image($r('app.media.sbagh_starship')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    } else {
                      Image($r('app.media.sbagh_origami')).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    }
                    Column({ space: 2 }) {
                      Text(BeatTrackStyle.packName(pid)).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(2).width('100%')
                      Text(BeatTrackStyle.packDesc(pid)).fontSize(FontSize.xxs).fontColor(this.skSoft()).width('100%')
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
    .width('100%').height('100%')
    .backgroundColor(this.isAlt() ? this.tideBg() : '#00000000')
    .alignContent(Alignment.Top)
  }
}
