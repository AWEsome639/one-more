/**
 * RC764 · 背景图轮换层 —— 首页 / 统计 / 设置三页根 Stack 的淡雅背景图（位于页面底色之上、内容之下）
 * RC765 · 背景切换方式（奥森 2026-12-28：根据手机时间调整背景图；根据语言不同切换）：
 *   · time（默认）：本地小时 → 6 时段（清晨/上午/午后/黄昏/夜晚/深夜），同段内 4 主题按启动轮换序号切换；
 *   · lang：当前界面语言 → 32 语文化背景（浅/深各一）；
 *   · classic：RC764 的 4 主题（冷启动序号 + 6h 时段）轮换。
 * RC767 · season（四季风物）：本地月份 → 春 3–5 / 夏 6–8 / 秋 9–11 / 冬 12–2，同季 4 场景按启动轮换序号（slotIdx / bgSlot）切换；
 *   `--ps bgMonth 1..12` 可强制月份验收（forcedBgMonth）。
 * RC768 · 节令彩蛋：四季风物档在节庆/节气当日（2024–2040 日期表，除夕/春节/元宵/立春/清明/端午/七夕/中秋/重阳/腊八/冬至）优先展示对应豆包节庆图，平日回退当季四季图；
 *   `--ps bgDate YYYY-MM-DD` 可强制日期验收（forcedBgDate）。
 * 观察 bgRotateOn / bgMode / lang / themeDark / paperMode / bgSlotIdx / forcedBgSlot / forcedBgMode / forcedBgHour / forcedBgMonth / forcedBgDate，任一变化即时切换或隐藏。
 * HitTestMode.None 不拦截任何触摸；accessibilityLevel('no') 不进读屏。
 */
import { RotateBg } from '../core/RotateBg';

@Component
export struct RotateBgLayer {
  @StorageProp('themeDark') dark: boolean = false;
  @StorageProp('paperMode') paperMode: string = 'default';
  @StorageProp('bgRotateOn') bgOn: boolean = true;
  @StorageProp('bgSlotIdx') slotIdx: number = 0;
  @StorageProp('forcedBgSlot') forcedSlot: string = '';
  @StorageProp('bgMode') bgMode: string = 'time';
  @StorageProp('forcedBgMode') forcedMode: string = '';
  @StorageProp('forcedBgHour') forcedHour: string = '';
  @StorageProp('forcedBgMonth') forcedMonth: string = '';
  @StorageProp('forcedBgDate') forcedDate: string = '';
  @StorageProp('lang') langCode: string = 'zh';

  private curSlot(): number {
    if (this.forcedSlot.length > 0) {
      const n: number = Number(this.forcedSlot);
      if (!isNaN(n)) {
        return RotateBg.normalizeSlot(n);
      }
    }
    return RotateBg.normalizeSlot(this.slotIdx);
  }

  private effMode(): string {
    if (this.forcedMode === 'time' || this.forcedMode === 'lang' || this.forcedMode === 'season' || this.forcedMode === 'classic') {
      return this.forcedMode;
    }
    return RotateBg.normalizeMode(this.bgMode);
  }

  private effHour(): number {
    if (this.forcedHour.length > 0) {
      const n: number = Number(this.forcedHour);
      if (!isNaN(n)) {
        return n;
      }
    }
    return new Date().getHours();
  }

  /** RC767/RC768：生效年月日 [year, month(1..12), day] —— forcedBgDate（--ps bgDate YYYY-MM-DD）优先；
   *  否则取本地日期（forcedBgMonth 仅验收用：只改月份并把日视为 1） */
  private effYmd(): number[] {
    if (this.forcedDate.length > 0) {
      const parts: string[] = this.forcedDate.split('-');
      if (parts.length === 3) {
        const y: number = Number(parts[0]);
        const mo: number = Number(parts[1]);
        const d: number = Number(parts[2]);
        if (!isNaN(y) && !isNaN(mo) && !isNaN(d) && mo >= 1 && mo <= 12 && d >= 1 && d <= 31) {
          return [y, mo, d];
        }
      }
    }
    const now: Date = new Date();
    if (this.forcedMonth.length > 0) {
      const n: number = Number(this.forcedMonth);
      if (!isNaN(n) && n >= 1 && n <= 12) {
        return [now.getFullYear(), Math.floor(n), 1];
      }
    }
    return [now.getFullYear(), now.getMonth() + 1, now.getDate()];
  }

  /** RC767：生效月份（1..12） */
  private effMonth(): number {
    return this.effYmd()[1];
  }

  /** RC768：生效日期对应的节令 gid（非节令日 / 超出 2024–2040 为空串） */
  private effFestival(): string {
    const ymd: number[] = this.effYmd();
    return RotateBg.festivalFor(ymd[0], ymd[1], ymd[2]);
  }

  /** RC773：生效日期对应的有原画节气 gid（无图节气/非节气日为空串；用于 layerOpacity 跳过四季暮色折减） */
  private effTermArt(): string {
    const ymd: number[] = this.effYmd();
    return RotateBg.termArtFor(ymd[0], ymd[1], ymd[2]);
  }

  private curRes(): Resource {
    const tone: string = this.dark ? 'dark' : 'light';
    const m: string = this.effMode();
    if (m === 'lang') {
      return RotateBg.langRes(this.langCode, tone);
    }
    if (m === 'time') {
      return RotateBg.timeRes(RotateBg.periodForHour(this.effHour()), tone, this.curSlot());
    }
    if (m === 'season') {
      const ymd: number[] = this.effYmd();
      return RotateBg.seasonModeRes(RotateBg.seasonForMonth(ymd[1]), tone, this.curSlot(), ymd[0], ymd[1], ymd[2]);
    }
    return tone === 'dark' ? RotateBg.darkRes(this.curSlot()) : RotateBg.lightRes(this.curSlot());
  }

  build() {
    Stack() {
      if (this.bgOn) {
        Image(this.curRes())
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .opacity(RotateBg.layerOpacity(this.dark, this.paperMode, this.effMode(), this.effHour(), RotateBg.seasonForMonth(this.effMonth()), this.curSlot(), this.effFestival(), this.effTermArt()))
          .accessibilityLevel('no')
      }
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
    .accessibilityLevel('no')
  }
}
