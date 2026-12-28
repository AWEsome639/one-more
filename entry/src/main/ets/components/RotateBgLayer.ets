/**
 * RC764 · 背景图轮换层 —— 首页 / 统计 / 设置三页根 Stack 的淡雅背景图（位于页面底色之上、内容之下）
 * RC765 · 背景切换方式（奥森 2026-12-28：根据手机时间调整背景图；根据语言不同切换）：
 *   · time（默认）：本地小时 → 6 时段（清晨/上午/午后/黄昏/夜晚/深夜），同段内 4 主题按启动轮换序号切换；
 *   · lang：当前界面语言 → 32 语文化背景（浅/深各一）；
 *   · classic：RC764 的 4 主题（冷启动序号 + 6h 时段）轮换。
 * RC767 · season（四季风物）：本地月份 → 春 3–5 / 夏 6–8 / 秋 9–11 / 冬 12–2，同季 4 场景按启动轮换序号（slotIdx / bgSlot）切换；
 *   `--ps bgMonth 1..12` 可强制月份验收（forcedBgMonth）。
 * 观察 bgRotateOn / bgMode / lang / themeDark / paperMode / bgSlotIdx / forcedBgSlot / forcedBgMode / forcedBgHour / forcedBgMonth，任一变化即时切换或隐藏。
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

  /** RC767：生效月份（1..12）—— forcedBgMonth 仅验收用；否则取手机本地当前月份 */
  private effMonth(): number {
    if (this.forcedMonth.length > 0) {
      const n: number = Number(this.forcedMonth);
      if (!isNaN(n) && n >= 1 && n <= 12) {
        return Math.floor(n);
      }
    }
    return new Date().getMonth() + 1;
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
      return RotateBg.seasonRes(RotateBg.seasonForMonth(this.effMonth()), tone, this.curSlot());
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
          .opacity(RotateBg.layerOpacity(this.dark, this.paperMode, this.effMode(), this.effHour(), RotateBg.seasonForMonth(this.effMonth()), this.curSlot()))
          .accessibilityLevel('no')
      }
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
    .accessibilityLevel('no')
  }
}
