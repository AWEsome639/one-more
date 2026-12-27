/**
 * RC764 · 背景图轮换层 —— 首页 / 统计 / 设置三页根 Stack 的淡雅背景图（位于页面底色之上、内容之下）
 * 观察 bgRotateOn / themeDark / paperMode / bgSlotIdx / forcedBgSlot，任一变化即时切换或隐藏；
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

  private curSlot(): number {
    if (this.forcedSlot.length > 0) {
      const n: number = Number(this.forcedSlot);
      if (!isNaN(n)) {
        return RotateBg.normalizeSlot(n);
      }
    }
    return RotateBg.normalizeSlot(this.slotIdx);
  }

  build() {
    Stack() {
      if (this.bgOn) {
        Image(this.dark ? RotateBg.darkRes(this.curSlot()) : RotateBg.lightRes(this.curSlot()))
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Cover)
          .opacity(RotateBg.opacityFor(this.dark, this.paperMode))
          .accessibilityLevel('no')
      }
    }
    .width('100%')
    .height('100%')
    .hitTestBehavior(HitTestMode.None)
    .accessibilityLevel('no')
  }
}
