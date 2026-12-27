/**
 * RC764 · 背景图轮换（奥森 2026-12-27 晚：多用豆包 CLI 生图——很多地方都可以有背景图，还可以来很多背景图轮换）
 *
 * 8 张豆包 CLI 原创水彩/水墨背景（4 主题 × 浅色淡彩 / 深色墨韵）：晨雾星林、潮汐纸月、暖纸花园、极光书页。
 *   · 轮换规则：冷启动一次换一张（启动序号 bgLaunchSeq 递增）+ 每 6 小时时段（slotForLaunch）；
 *     同一时段内多次打开也会按启动序号前进 4 套循环，不会长时间停在同一张。
 *   · 浅色主题用 *_light 淡彩图，深色主题用 *_dark 墨韵图；阅读模式（护眼/绿色/羊皮纸）下降低透明度让纸张色仍主导。
 *   · 设置页「背景图轮换」开关（默认开，bgRotateOn 持久化）；关闭后不显示任何背景图，纯底色。
 *   · 调试参数 `--ps bgSlot 0..3` 可强制指定某一张（只用于真机截图验收）。
 *   · 图层 HitTestMode.None、不拦截触摸；置于首页/统计/设置三页根 Stack 的底色之上、内容之下（卡片与文字全部在图像之上）。
 */
export class RotateBg {
  static readonly IDS: string[] = ['dawn', 'tide', 'garden', 'aurora'];
  /** 淡彩图叠加强度（浅色主题） */
  static readonly OPACITY_LIGHT: number = 0.62;
  /** 墨韵图叠加强度（深色主题） */
  static readonly OPACITY_DARK: number = 0.86;
  /** 阅读模式（护眼/绿色/羊皮纸）下的透明度折减：让纸张色仍主导 */
  static readonly OPACITY_PAPER_FACTOR: number = 0.62;
  /** 时段轮换周期：6 小时 */
  static readonly PERIOD_MS: number = 6 * 3600 * 1000;

  static count(): number {
    return RotateBg.IDS.length;
  }

  static normalizeSlot(v: number): number {
    const n: number = RotateBg.IDS.length;
    let i: number = Math.floor(v) % n;
    if (i < 0) {
      i = i + n;
    }
    return i;
  }

  /** 冷启动序号 + 6 小时时段共同决定当前背景槽位 */
  static slotForLaunch(seq: number): number {
    const bucket: number = Math.floor(Date.now() / RotateBg.PERIOD_MS);
    return RotateBg.normalizeSlot(bucket + seq);
  }

  static idAt(slot: number): string {
    return RotateBg.IDS[RotateBg.normalizeSlot(slot)];
  }

  static lightRes(slot: number): Resource {
    const s: number = RotateBg.normalizeSlot(slot);
    if (s === 1) { return $r('app.media.bg_rot_tide_light'); }
    if (s === 2) { return $r('app.media.bg_rot_garden_light'); }
    if (s === 3) { return $r('app.media.bg_rot_aurora_light'); }
    return $r('app.media.bg_rot_dawn_light');
  }

  static darkRes(slot: number): Resource {
    const s: number = RotateBg.normalizeSlot(slot);
    if (s === 1) { return $r('app.media.bg_rot_tide_dark'); }
    if (s === 2) { return $r('app.media.bg_rot_garden_dark'); }
    if (s === 3) { return $r('app.media.bg_rot_aurora_dark'); }
    return $r('app.media.bg_rot_dawn_dark');
  }

  static opacityFor(dark: boolean, paperMode: string): number {
    let op: number = dark ? RotateBg.OPACITY_DARK : RotateBg.OPACITY_LIGHT;
    if (paperMode !== 'default') {
      op = op * RotateBg.OPACITY_PAPER_FACTOR;
    }
    return op;
  }

  /** 开关是否开启（默认开；AppStorage 'bgRotateOn' 由 EntryAbility 首帧前恢复、SettingsTab 切换时落盘） */
  static enabled(): boolean {
    try {
      const v: boolean | undefined = AppStorage.get<boolean>('bgRotateOn');
      return v !== undefined ? v : true;
    } catch (e) {
      return true;
    }
  }
}
