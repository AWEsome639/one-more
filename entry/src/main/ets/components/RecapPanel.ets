/**
 * RC811 · RecapPanel —— 周期复盘面板（周 / 月 / 年回顾）
 *
 * 奥森 2027-01-01 backlog A：周复盘、月复盘、年复盘。
 * 由 StatsTab 顶部入口卡打开（全屏覆盖层，zIndex 40）；数据全部来自 RecapStats.build(kind, start, now, weekStart, GameLog.recent(800))。
 *
 * 结构：
 *   顶栏（× 关闭 + 标题「周期复盘」）
 *   周 / 月 / 年 分段胶囊（切换即回到当前期）
 *   上一期 / 期标题 + 「进行中」 / 下一期（跨年周副行显示年份）
 *   概览卡：游玩局数 · 游玩时长 · 通关局数 · 活跃天数 + 与上期对比 + 新尝试 + 本期最高分
 *   节奏卡：蜡烛走势图（周 7 日 / 月 当月天数 / 年 12 个月：open=前一格局数，close=本格局数，带上下影线）+ 最活跃的一天/月份说明
 *   最常玩的游戏（最多 6 款，点击可直接开局）
 *   空态（这一期还没有开局）+ 本地记录脚注
 * 宽屏（≥600vp，如折叠托盘）左右双列各自滚动；窄屏单列滚动。RTL 整页镜像（‹ › 按方向翻转）。
 * 日志：RECAP_OPEN / RECAP_TAB / RECAP_NAV / RECAP_OPEN_GAME / RECAP_CLOSE（含 kind/key/plays/solved/ms/days/games/prev）。
 */
import { RotateBgLayer } from './RotateBgLayer';
import { CandleChart } from './CandleChart';
import { FontSize, Space, Radius, Theme, Shadow, Palette } from '../core/Design';
import { Skin } from '../core/Skin';
import { I18n, L, TN, Digits } from '../core/I18n';
import { GameMeta, findGame, displayName } from '../core/GameRegistry';
import { GameIcons } from '../core/GameIcons';
import { GameLog, PlayRecord } from '../core/GameLog';
import { PeriodicTasks } from '../core/PeriodicTasks';
import { RecapData, RecapGameItem, RecapStats } from '../core/RecapStats';
import { Haptics } from '../core/Haptics';

const RP_MONTH_EN: string[] = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const RP_MS_MIN: number = 60000;
const RP_MIN_H: number = 60;
const RP_BAR_MAX: number = 46;
const RP_WIDE_W: number = 600;

/** RC820：复盘蜡烛每格的点选详情（局数 / 通关 / 毫秒 / 最常玩 gameId） */
interface RbStat { plays: number; solved: number; ms: number; topId: string; }

@Component
export struct RecapPanel {
  onClose: () => void = () => {};
  onOpenGame: (id: string) => void = (id: string) => {};
  @StorageProp('lang') private langCode: string = 'zh';
  @StorageProp('themeDark') private dark: boolean = false;
  @StorageProp('skin') private skinRev: string = 'classic';
  @StorageProp('shapeRev') private shapeRev: number = 0;
  @StorageProp('totalPlays') private totalPlays: number = 0;
  @State private kind: string = 'weekly';
  /** 正在查看的周期起始 serial；-1 = 当前期 */
  @State private startSerial: number = -1;
  @State private rev: number = 0;
  @State private wide: boolean = false;
  private themeCache: Theme | null = null;
  private themeCacheDark: boolean = false;
  private dataCache: RecapData | null = null;
  private dataCacheKey: string = '';
  /** RC820：复盘节奏蜡烛可点选（-1 = 未选）；每格详情按 周期/日志数/rev 记忆化 */
  @State private selBucket: number = -1;
  private bucketCacheKey: string = '';
  private bucketCache: RbStat[] = [];

  aboutToAppear(): void {
    this.kind = 'weekly';
    this.startSerial = -1;
    this.selBucket = -1;
    this.rev++;
    this.dataCacheKey = '';
    this.logRecap('OPEN');
  }

  private theme(): Theme {
    const observedSkin: string = this.skinRev;
    const observedShape: number = this.shapeRev;
    if (this.themeCache === null || this.themeCacheDark !== this.dark) {
      this.themeCache = this.dark ? Theme.dark() : Theme.light();
      this.themeCacheDark = this.dark;
    }
    const keep: number = observedSkin.length + observedShape;
    if (keep < 0) {
      return Theme.light();
    }
    return this.themeCache;
  }

  private rtl(): boolean {
    const observed: string = this.langCode;
    if (observed.length < 0) {
      return false;
    }
    return I18n.isRTL();
  }

  private t(zh: string, en: string): string {
    const observed: string = this.langCode;
    if (observed.length < 0) {
      return en;
    }
    return L(zh, en);
  }

  private tn(zh: string, en: string, n: number, f1?: string, f2?: string, f5?: string): string {
    const observed: string = this.langCode;
    if (observed.length < 0) {
      return en;
    }
    return TN(zh, en, n, f1, f2, f5);
  }

  private num(n: number): string {
    return Digits(String(n), I18n.current());
  }

  private monthName(m: number): string {
    const observed: string = this.langCode;
    if (observed.length < 0) {
      return RP_MONTH_EN[0];
    }
    let idx: number = m - 1;
    if (idx < 0) {
      idx = 0;
    }
    if (idx > 11) {
      idx = 11;
    }
    return L(m + '月', RP_MONTH_EN[idx]);
  }

  private dateText(m: number, d: number): string {
    let s: string = this.t('{m}{d}日', '{m} {d}');
    s = s.replace('{m}', this.monthName(m));
    s = s.replace('{d}', this.num(d));
    return s;
  }

  private yearText(y: number): string {
    const s: string = this.t('{y}年', '{y}');
    return s.replace('{y}', this.num(y));
  }

  private monthYearText(y: number, m: number): string {
    let s: string = this.t('{y}年{m}', '{m} {y}');
    s = s.replace('{y}', this.num(y));
    s = s.replace('{m}', this.monthName(m));
    return s;
  }

  private kindLabel(kind: string): string {
    if (kind === RecapStats.WEEKLY) {
      return this.t('周', 'Week');
    }
    if (kind === RecapStats.MONTHLY) {
      return this.t('月', 'Month');
    }
    return this.t('年', 'Year');
  }

  /** 当前查看周期的聚合数据（按 kind/start/rev/totalPlays/日志条数/今日/周首日 记忆化） */
  private data(): RecapData {
    const observed: number = this.rev + this.totalPlays;
    const nowMs: number = Date.now();
    const ws: number = PeriodicTasks.weekStart();
    const todaySerial: number = RecapStats.daySerialFromMs(nowMs);
    const curStart: number = RecapStats.startOfPeriod(this.kind, todaySerial, ws);
    const st: number = this.startSerial < 0 ? curStart : this.startSerial;
    const key: string = this.kind + '|' + String(st) + '|' + String(this.rev) + '|' + String(this.totalPlays) + '|' + String(GameLog.count()) + '|' + String(todaySerial) + '|' + String(ws) + '|' + String(observed);
    if (this.dataCache !== null && key === this.dataCacheKey) {
      return this.dataCache;
    }
    const recs: PlayRecord[] = GameLog.recent(800);
    const d: RecapData = RecapStats.build(this.kind, st, nowMs, ws, recs);
    this.dataCache = d;
    this.dataCacheKey = key;
    return d;
  }

  private logRecap(tag: string): void {
    const d: RecapData = this.data();
    console.info('RECAP_' + tag + ' kind=' + d.kind + ' key=' + d.key + ' plays=' + d.plays + ' solved=' + d.solved + ' ms=' + d.ms + ' days=' + d.activeDays + ' games=' + d.distinctGames + ' new=' + d.newGames + ' prev=' + d.prevPlays + ' cur=' + String(d.isCurrent) + ' hasPrev=' + String(d.hasPrev) + ' hasNext=' + String(d.hasNext));
  }

  private switchKind(k: string): void {
    if (k === this.kind) {
      return;
    }
    this.kind = k;
    this.startSerial = -1;
    this.selBucket = -1;
    this.dataCacheKey = '';
    this.rev++;
    try {
      Haptics.tap();
    } catch (e) {
    }
    this.logRecap('TAB');
  }

  private nav(dir: number): void {
    const d: RecapData = this.data();
    if (dir < 0 && !d.hasPrev) {
      return;
    }
    if (dir > 0 && !d.hasNext) {
      return;
    }
    const curStart: number = RecapStats.currentStart(this.kind, Date.now(), PeriodicTasks.weekStart());
    let next: number = RecapStats.shiftPeriod(this.kind, d.startSerial, dir);
    if (next >= curStart) {
      next = curStart;
    }
    this.startSerial = next === curStart ? -1 : next;
    this.selBucket = -1;
    this.dataCacheKey = '';
    this.rev++;
    try {
      Haptics.tick();
    } catch (e) {
    }
    this.logRecap('NAV');
  }

  private titleText(d: RecapData): string {
    if (d.kind === RecapStats.WEEKLY) {
      return this.dateText(d.startM, d.startD) + ' – ' + this.dateText(d.endM, d.endD);
    }
    if (d.kind === RecapStats.MONTHLY) {
      return this.monthYearText(d.startY, d.startM);
    }
    return this.yearText(d.startY);
  }

  private subTitleText(d: RecapData): string {
    if (d.kind !== RecapStats.WEEKLY) {
      return '';
    }
    if (d.startY === d.endY) {
      return this.yearText(d.startY);
    }
    return this.yearText(d.startY) + ' – ' + this.yearText(d.endY);
  }

  private durationText(ms: number): string {
    if (ms < RP_MS_MIN) {
      return this.t('不到 1 分钟', 'Under 1 min');
    }
    let mins: number = Math.round(ms / RP_MS_MIN);
    if (mins < 1) {
      mins = 1;
    }
    if (mins < RP_MIN_H) {
      return this.tn('{n} 分钟', '{n} min', mins);
    }
    const h: number = Math.floor(mins / RP_MIN_H);
    const m2: number = mins % RP_MIN_H;
    if (m2 === 0) {
      const s: string = this.t('{h} 小时', '{h} h');
      return s.replace('{h}', this.num(h));
    }
    let s2: string = this.t('{h} 小时 {m} 分钟', '{h} h {m} min');
    s2 = s2.replace('{h}', this.num(h));
    s2 = s2.replace('{m}', this.num(m2));
    return s2;
  }

  private deltaText(d: RecapData): string {
    if (d.plays === 0 && d.prevPlays === 0) {
      return '';
    }
    if (d.prevPlays === 0) {
      return this.t('上期还没有开局', 'No rounds last period');
    }
    const diff: number = d.plays - d.prevPlays;
    if (diff > 0) {
      const s: string = this.t('比上期多玩 {n} 局', 'Played {n} more than last period');
      return s.replace('{n}', this.num(diff));
    }
    if (diff < 0) {
      const s: string = this.t('比上期少玩 {n} 局', 'Played {n} fewer than last period');
      return s.replace('{n}', this.num(-diff));
    }
    return this.t('和上期一样多', 'Same as last period');
  }

  private busiestText(d: RecapData): string {
    if (d.bestBucket < 0) {
      return '';
    }
    const cnt: number = d.buckets[d.bestBucket];
    if (d.kind === RecapStats.YEARLY) {
      let s: string = this.t('最活跃的月份：{m}，{n} 局', 'Busiest month: {m}, {n} rounds');
      s = s.replace('{m}', this.monthName(d.bestBucket + 1));
      s = s.replace('{n}', this.num(cnt));
      return s;
    }
    const c: number[] = RecapStats.civilOfSerial(d.startSerial + d.bestBucket);
    let s2: string = this.t('最活跃的一天：{d}，{n} 局', 'Busiest day: {d}, {n} rounds');
    s2 = s2.replace('{d}', this.dateText(c[1], c[2]));
    s2 = s2.replace('{n}', this.num(cnt));
    return s2;
  }

  private newGamesText(d: RecapData): string {
    const s: string = this.t('新尝试 {n} 款', 'New games tried: {n}');
    return s.replace('{n}', this.num(d.newGames));
  }

  private maxBucket(d: RecapData): number {
    let mx: number = 0;
    for (let i = 0; i < d.buckets.length; i++) {
      if (d.buckets[i] > mx) {
        mx = d.buckets[i];
      }
    }
    return mx;
  }

  private bucketIdx(n: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < n; i++) {
      out.push(i);
    }
    return out;
  }

  /** 蜡烛图刻度：周=日期号（7 个）、年=月份号（12 个）；月视图不画逐柱刻度（改用下方首尾日号 1…N） */
  private chartLabels(d: RecapData): string[] {
    const out: string[] = [];
    if (d.kind === RecapStats.WEEKLY) {
      for (let i = 0; i < d.buckets.length; i++) {
        const c: number[] = RecapStats.civilOfSerial(d.startSerial + i);
        out.push(this.num(c[2]));
      }
    } else if (d.kind === RecapStats.YEARLY) {
      for (let i = 0; i < d.buckets.length; i++) {
        out.push(this.num(i + 1));
      }
    }
    return out;
  }

  private iconOf(id: string): Resource {
    const r: Resource | undefined = GameIcons.res(id);
    if (r !== undefined) {
      return r;
    }
    return $r('app.media.ui_gamepad');
  }

  private nameOf(id: string): string {
    const g: GameMeta | undefined = findGame(id);
    if (g !== undefined) {
      return displayName(g);
    }
    return id;
  }

  private ink(): string {
    return Skin.inkColor(this.theme().ink);
  }

  private soft(): string {
    return Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft));
  }

  private faint(): string {
    return Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint));
  }

  private cardBg(): string {
    return Skin.surfaceBg(this.theme().surface);
  }

  private cardLine(): string {
    return Skin.lineColor(this.theme().line);
  }

  private chipSelBg(): string {
    return '#FFFFD166';
  }

  private chipSelInk(): string {
    return '#FF101828';
  }

  private chipBg(): string {
    return this.dark ? '#33FFFFFF' : '#14000000';
  }

  private chipInk(): string {
    return this.dark ? '#FFE8EEF8' : '#FF334155';
  }

  /** 概览格取值（★ 绝不把数值当 @Builder 参数按值传入：ArkUI 按值参数不随 @State 刷新，实机切月/上期时四格停留在旧值；改为传固定角色串、内部读 this.data()） */
  private statValue(role: string): string {
    const d: RecapData = this.data();
    if (role === 'plays') {
      return this.num(d.plays);
    }
    if (role === 'time') {
      return this.durationText(d.ms);
    }
    if (role === 'solved') {
      return this.num(d.solved);
    }
    return this.num(d.activeDays);
  }

  private statLabel(role: string): string {
    if (role === 'plays') {
      return this.t('游玩局数', 'Rounds played');
    }
    if (role === 'time') {
      return this.t('游玩时长', 'Time played');
    }
    if (role === 'solved') {
      return this.t('通关局数', 'Rounds cleared');
    }
    return this.t('活跃天数', 'Active days');
  }

  @Builder
  statCell(role: string) {
    Column({ space: 2 }) {
      Text(this.statValue(role))
        .fontSize(21)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.ink())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(this.statLabel(role))
        .fontSize(10.5)
        .fontColor(this.soft())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }

  @Builder
  headerRow() {
    Row() {
      Text('×')
        .width(32)
        .height(32)
        .borderRadius(16)
        .textAlign(TextAlign.Center)
        .fontSize(20)
        .fontColor(this.ink())
        .backgroundColor(this.chipBg())
        .accessibilityText(this.t('关闭', 'Close'))
        .onClick(() => {
          try {
            Haptics.tap();
          } catch (e) {
          }
          console.info('RECAP_CLOSE');
          this.onClose();
        })
      Blank()
      Text(this.t('周期复盘', 'Recap'))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.ink())
        .maxLines(1)
      Blank()
      Column().width(32).height(32)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  kindTabs() {
    Row({ space: 6 }) {
      ForEach(RecapStats.KINDS, (k: string) => {
        Text(this.kindLabel(k))
          .fontSize(12)
          .fontWeight(this.kind === k ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.kind === k ? this.chipSelInk() : this.chipInk())
          .backgroundColor(this.kind === k ? this.chipSelBg() : this.chipBg())
          .padding({ left: 14, right: 14, top: 5, bottom: 5 })
          .borderRadius(14)
          .maxLines(1)
          .onClick(() => {
            this.switchKind(k);
          })
      }, (k: string) => k)
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  navRow() {
    Row({ space: 6 }) {
      Text(this.rtl() ? '›' : '‹')
        .width(32)
        .height(32)
        .borderRadius(16)
        .textAlign(TextAlign.Center)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.chipInk())
        .backgroundColor(this.chipBg())
        .opacity(this.data().hasPrev ? 1 : 0.3)
        .accessibilityText(this.t('上一期', 'Previous period'))
        .onClick(() => {
          this.nav(-1);
        })
      Column({ space: 1 }) {
        Row({ space: 6 }) {
          Text(this.titleText(this.data()))
            .fontSize(15.5)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.ink())
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          if (this.data().isCurrent) {
            Text(this.t('进行中', 'In progress'))
              .fontSize(9)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FF3B1F00')
              .backgroundColor('#FFFFD166')
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .borderRadius(8)
              .maxLines(1)
          }
        }
        .alignItems(VerticalAlign.Center)
        .justifyContent(FlexAlign.Center)
        if (this.subTitleText(this.data()).length > 0) {
          Text(this.subTitleText(this.data()))
            .fontSize(9.5)
            .fontColor(this.faint())
            .maxLines(1)
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Center)
      Text(this.rtl() ? '‹' : '›')
        .width(32)
        .height(32)
        .borderRadius(16)
        .textAlign(TextAlign.Center)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.chipInk())
        .backgroundColor(this.chipBg())
        .opacity(this.data().hasNext ? 1 : 0.3)
        .accessibilityText(this.t('下一期', 'Next period'))
        .onClick(() => {
          this.nav(1);
        })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  heroCard() {
    Column({ space: 8 }) {
      Row() {
        this.statCell('plays')
        this.statCell('time')
      }
      .width('100%')
      Row() {
        this.statCell('solved')
        this.statCell('days')
      }
      .width('100%')
      if (this.deltaText(this.data()).length > 0) {
        Text(this.deltaText(this.data()))
          .fontSize(11)
          .fontColor(this.soft())
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      if (this.data().newGames > 0) {
        Text(this.newGamesText(this.data()))
          .fontSize(10.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.chipInk())
          .backgroundColor(this.chipBg())
          .padding({ left: 9, right: 9, top: 4, bottom: 4 })
          .borderRadius(11)
          .maxLines(1)
          .alignSelf(ItemAlign.Start)
      }
      if (this.data().bestScore > 0) {
        Row({ space: 8 }) {
          Image(this.iconOf(this.data().bestScoreGame))
            .width(30)
            .height(30)
            .objectFit(ImageFit.Contain)
            .borderRadius(8)
            .draggable(false)
          Column({ space: 1 }) {
            Text(this.t('本期最高分', 'Top score this period'))
              .fontSize(10)
              .fontColor(this.soft())
              .maxLines(1)
            Text(this.nameOf(this.data().bestScoreGame))
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.ink())
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          Text(this.num(this.data().bestScore))
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.ink())
            .maxLines(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        .padding({ top: 6 })
        .border({ width: { top: 1 }, color: this.cardLine() })
      }
    }
    .width('100%')
    .padding(Space.md)
    .backgroundColor(this.cardBg())
    .borderRadius(Radius.md)
    .border({ width: 1, color: this.cardLine() })
    .shadow(Shadow.card)
  }

  /** RC820：当前周期每格的局数 / 通关 / 毫秒 / 最常玩（按 GameLog 与 RecapData 的格划分统计；年 = 同年 1..12 月） */
  private bucketStats(d: RecapData): RbStat[] {
    const nb: number = d.kind === RecapStats.YEARLY ? 12 : d.buckets.length;
    const key: string = d.kind + '|' + String(d.startSerial) + '|' + String(d.startY) + '|' + String(nb) + '|' + String(GameLog.count()) + '|' + String(this.totalPlays) + '|' + String(this.rev);
    if (this.bucketCache.length === nb && key === this.bucketCacheKey) {
      return this.bucketCache;
    }
    const out: RbStat[] = [];
    const maps: Map<string, number>[] = [];
    for (let i = 0; i < nb; i++) {
      out.push({ plays: 0, solved: 0, ms: 0, topId: '' });
      maps.push(new Map<string, number>());
    }
    const recs: PlayRecord[] = GameLog.recent(800);
    for (let i = 0; i < recs.length; i++) {
      const r: PlayRecord = recs[i];
      const serial: number = RecapStats.daySerialFromMs(r.t);
      let idx: number = -1;
      if (d.kind === RecapStats.YEARLY) {
        const c: number[] = RecapStats.civilOfSerial(serial);
        if (c[0] !== d.startY) { continue; }
        idx = c[1] - 1;
      } else {
        idx = serial - d.startSerial;
      }
      if (idx < 0 || idx >= nb) { continue; }
      out[idx].plays = out[idx].plays + 1;
      if (r.ok) { out[idx].solved = out[idx].solved + 1; }
      out[idx].ms = out[idx].ms + (r.ms > 0 ? r.ms : 0);
      maps[idx].set(r.g, (maps[idx].get(r.g) ?? 0) + 1);
    }
    for (let i = 0; i < nb; i++) {
      let bid: string = '';
      let bn: number = 0;
      maps[i].forEach((v: number, gid: string) => {
        if (v > bn) { bn = v; bid = gid; }
      });
      out[i].topId = bid;
    }
    this.bucketCacheKey = key;
    this.bucketCache = out;
    return out;
  }

  /** RC820：详情行时长 —— 「8 分 57 秒」/「4 分」/「0 秒」 */
  private detailDur(ms: number): string {
    const sec: number = Math.floor(ms / 1000);
    const m: number = Math.floor(sec / 60);
    const s: number = sec % 60;
    const minU: string = this.t('分', 'min');
    const secU: string = this.t('秒', 'sec');
    if (m <= 0) { return this.num(s) + ' ' + secU; }
    if (s <= 0) { return this.num(m) + ' ' + minU; }
    return this.num(m) + ' ' + minU + ' ' + this.num(s) + ' ' + secU;
  }

  private onPickBucket(i: number): void {
    const d: RecapData = this.data();
    const nb: number = d.kind === RecapStats.YEARLY ? 12 : d.buckets.length;
    if (i < 0 || i >= nb) { return; }
    this.selBucket = i;
    try {
      Haptics.tick();
    } catch (e) {
    }
  }

  /** RC822：当前高亮 / 详情的格 —— 手动点选优先；否则默认：进行中周期 = 今天（年 = 本月）；往期 = 最后一个有记录的格；整期无记录 = -1（不显示） */
  private pickedIndex(): number {
    const d: RecapData = this.data();
    if (d.plays <= 0) { return -1; }
    const nb: number = d.kind === RecapStats.YEARLY ? 12 : d.buckets.length;
    if (this.selBucket >= 0 && this.selBucket < nb) { return this.selBucket; }
    if (d.isCurrent) {
      const todaySerial: number = RecapStats.daySerialFromMs(Date.now());
      if (d.kind === RecapStats.YEARLY) {
        const c: number[] = RecapStats.civilOfSerial(todaySerial);
        const m: number = c[1] - 1;
        return m < 0 ? 0 : (m > 11 ? 11 : m);
      }
      const idx: number = todaySerial - d.startSerial;
      if (idx >= 0 && idx < nb) { return idx; }
    }
    for (let i = nb - 1; i >= 0; i--) {
      if (d.buckets[i] > 0) { return i; }
    }
    return nb - 1;
  }

  /** RC820：选中那格（周/月 = 某天；年 = 某月）的详情行 —— 全部复用既有键（零新增 i18n） */
  private bucketDetailText(): string {
    const d: RecapData = this.data();
    const nb: number = d.kind === RecapStats.YEARLY ? 12 : d.buckets.length;
    const idx: number = this.pickedIndex();
    if (idx < 0 || idx >= nb) { return ''; }
    const st: RbStat[] = this.bucketStats(d);
    let label: string = '';
    if (d.kind === RecapStats.YEARLY) {
      label = this.monthName(idx + 1);
    } else {
      const c: number[] = RecapStats.civilOfSerial(d.startSerial + idx);
      label = this.dateText(c[1], c[2]);
    }
    let out: string = label + ' · ' + this.t('游玩局数', 'Rounds played') + ' ' + this.num(st[idx].plays) + ' · ' +
      this.t('通关局数', 'Rounds cleared') + ' ' + this.num(st[idx].solved) + ' · ' +
      this.t('游玩时长', 'Time played') + ' ' + this.detailDur(st[idx].ms);
    if (st[idx].topId.length > 0) {
      out = out + ' · ' + this.t('最常玩', 'Most played') + ' ' + this.nameOf(st[idx].topId);
    }
    return out;
  }

  @Builder
  rhythmCard() {
    Column({ space: 8 }) {
      Text(this.t('这一期的节奏', 'Rhythm of this period'))
        .fontSize(12)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.ink())
        .maxLines(1)
      // 蜡烛走势图：open = 前一格局数、close = 本格局数；带上下影线；平盘横线/短十字（共享组件）
      CandleChart({
        values: this.data().buckets,
        labels: this.chartLabels(this.data()),
        chartH: 50,
        spacing: 2,
        showLabels: this.data().kind !== RecapStats.MONTHLY,
        pickable: true,
        selIdx: this.pickedIndex(),
        onPick: (i: number) => { this.onPickBucket(i); }
      })
      if (this.data().kind === RecapStats.MONTHLY) {
        Row() {
          Text(this.num(1))
            .fontSize(8.5)
            .fontColor(this.faint())
            .maxLines(1)
          Blank()
          Text(this.num(this.data().totalDays))
            .fontSize(8.5)
            .fontColor(this.faint())
            .maxLines(1)
        }
        .width('100%')
      }
      if (this.bucketDetailText().length > 0) {
        Text(this.bucketDetailText())
          .fontSize(10.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.soft())
          .width('100%')
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      if (this.busiestText(this.data()).length > 0) {
        Text(this.busiestText(this.data()))
          .fontSize(10.5)
          .fontColor(this.soft())
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
    }
    .width('100%')
    .padding(Space.md)
    .backgroundColor(this.cardBg())
    .borderRadius(Radius.md)
    .border({ width: 1, color: this.cardLine() })
    .shadow(Shadow.card)
  }

  @Builder
  topRow(g: RecapGameItem) {
    Row({ space: 8 }) {
      Image(this.iconOf(g.id))
        .width(34)
        .height(34)
        .objectFit(ImageFit.Contain)
        .borderRadius(9)
        .draggable(false)
      Column({ space: 1 }) {
        Text(this.nameOf(g.id))
          .fontSize(12.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.ink())
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.durationText(g.ms))
          .fontSize(9.5)
          .fontColor(this.faint())
          .maxLines(1)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Column({ space: 1 }) {
        Text(this.tn('{n} 局', '{n} rounds', g.plays))
          .fontSize(11.5)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.ink())
          .maxLines(1)
        if (g.best > 0) {
          Text(this.tn('最高 {n}', 'Best {n}', g.best))
            .fontSize(9.5)
            .fontColor(this.faint())
            .maxLines(1)
        }
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .padding({ top: 4, bottom: 4 })
    .onClick(() => {
      try {
        Haptics.tap();
      } catch (e) {
      }
      console.info('RECAP_OPEN_GAME id=' + g.id + ' plays=' + g.plays + ' best=' + g.best);
      this.onOpenGame(g.id);
    })
  }

  @Builder
  topCard() {
    Column({ space: 2 }) {
      Text(this.t('最常玩的游戏', 'Most played games'))
        .fontSize(12)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.ink())
        .maxLines(1)
        .margin({ bottom: 2 })
      ForEach(this.data().games, (g: RecapGameItem) => {
        this.topRow(g)
      }, (g: RecapGameItem) => g.id + '|' + String(g.plays) + '|' + String(g.solved) + '|' + String(g.ms) + '|' + String(g.best))
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(Space.md)
    .backgroundColor(this.cardBg())
    .borderRadius(Radius.md)
    .border({ width: 1, color: this.cardLine() })
    .shadow(Shadow.card)
  }

  @Builder
  emptyCard() {
    Column({ space: 6 }) {
      Text(this.t('这一期还没有开局', 'No rounds in this period yet'))
        .fontSize(13)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.ink())
        .maxLines(1)
      Text(this.t('挑一款喜欢的，开一局吧', 'Pick a favourite and play a round'))
        .fontSize(11)
        .fontColor(this.soft())
        .maxLines(1)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .padding({ top: Space.lg, bottom: Space.lg, left: Space.md, right: Space.md })
    .backgroundColor(this.cardBg())
    .borderRadius(Radius.md)
    .border({ width: 1, color: this.cardLine() })
    .shadow(Shadow.card)
  }

  @Builder
  footerNote() {
    Text(this.t('统计来自本机最近 800 局记录，只存在这台手机上', 'Based on the last 800 rounds recorded on this device'))
      .fontSize(9.5)
      .fontColor(this.faint())
      .width('100%')
      .textAlign(TextAlign.Center)
      .maxLines(2)
      .padding({ top: 4, bottom: 8 })
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(Skin.pageBg(this.theme().bg))
      RotateBgLayer()
      Column({ space: Space.sm }) {
        this.headerRow()
        if (this.wide) {
          Row({ space: Space.md }) {
            Scroll() {
              Column({ space: Space.sm }) {
                this.kindTabs()
                this.navRow()
                this.heroCard()
              }
              .width('100%')
              .padding({ bottom: Space.md })
            }
            .layoutWeight(1)
            .height('100%')
            .scrollBar(BarState.Off)
            .align(Alignment.Top)
            Scroll() {
              Column({ space: Space.sm }) {
                if (this.data().plays > 0) {
                  this.rhythmCard()
                  this.topCard()
                } else {
                  this.emptyCard()
                }
                this.footerNote()
              }
              .width('100%')
              .padding({ bottom: Space.md })
            }
            .layoutWeight(1)
            .height('100%')
            .scrollBar(BarState.Off)
            .align(Alignment.Top)
          }
          .width('100%')
          .layoutWeight(1)
          .alignItems(VerticalAlign.Top)
        } else {
          Scroll() {
            Column({ space: Space.sm }) {
              this.kindTabs()
              this.navRow()
              this.heroCard()
              if (this.data().plays > 0) {
                this.rhythmCard()
                this.topCard()
              } else {
                this.emptyCard()
              }
              this.footerNote()
            }
            .width('100%')
            .padding({ bottom: Space.xxl })
          }
          .width('100%')
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .edgeEffect(EdgeEffect.Spring)
        }
      }
      .width('100%')
      .height('100%')
      .padding({ left: Space.lg, right: Space.lg, top: Space.md })
    }
    .width('100%')
    .height('100%')
    .zIndex(40)
    .backgroundColor(Skin.pageBg(this.theme().bg))
    .direction(this.rtl() ? Direction.Rtl : Direction.Ltr)
    .onAreaChange((_o: Area, n: Area) => {
      const w: number = n.width as number;
      const wd: boolean = w >= RP_WIDE_W;
      if (wd !== this.wide) {
        this.wide = wd;
      }
    })
  }
}
