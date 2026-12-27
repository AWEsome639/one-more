/**
 * RC766 · 界面形状风格（奥森：界面形状风格可切换——圆角 / 直角 / 胶囊 / 方印等）
 *
 * 全项目 407 个文件、3,073 处圆角都走 Design.ets 的 Radius 令牌（xs/sm/md/lg/xl/xxl/full）。
 * 本类不改任何组件：UiModeMgr.apply() 写入基础令牌后调用 applyBase()，按当前形状档位改写 Radius.*；
 * 切换档位时 set() 写 AppStorage('shapeStyle') + 递增 shapeRev，Index/GamesTab/StatsTab/SettingsTab 观察 shapeRev 重绘。
 *   classic 经典圆角：原样（8/12/16/24/32/40/999）
 *   sharp   硬朗直角：全部 0（卡片、按钮、胶囊、输入框一律直角）
 *   pill    胶囊圆润：r×1.8（上限 44），full 仍 999 → 卡片近胶囊、按钮/小控件更圆
 *   seal    方印雅致：小圆角 4–6（full→6）→ 像方印/纸笺般利落，仍带一丝圆润
 * 边界：只作用于 Radius 令牌；各游戏 Canvas 内手绘与个别硬编码 borderRadius 数字不跟随。
 */
import { Radius } from './Design';

export class ShapeStyle {
  static readonly IDS: string[] = ['classic', 'sharp', 'pill', 'seal'];
  /** 基础圆角（由 UiModeMgr.apply 按界面模式写入；默认=标准档） */
  private static baseXs: number = 8;
  private static baseSm: number = 12;
  private static baseMd: number = 16;
  private static baseLg: number = 24;
  private static baseXl: number = 32;
  private static baseXxl: number = 40;

  static normalize(id: string): string {
    if (id === 'classic' || id === 'sharp' || id === 'pill' || id === 'seal') { return id; }
    return 'classic';
  }

  /** 当前生效档位：调试强制 forcedShapeStyle 优先（仅 --ps shape 验收用），否则持久化恢复的 shapeStyle */
  static current(): string {
    try {
      const f: string | undefined = AppStorage.get<string>('forcedShapeStyle');
      if (f === 'classic' || f === 'sharp' || f === 'pill' || f === 'seal') { return f; }
      const v: string | undefined = AppStorage.get<string>('shapeStyle');
      return ShapeStyle.normalize(v !== undefined ? v : 'classic');
    } catch (e) {
      return 'classic';
    }
  }

  static rev(): number {
    try {
      const r: number | undefined = AppStorage.get<number>('shapeRev');
      return r !== undefined ? r : 0;
    } catch (e) {
      return 0;
    }
  }

  /** 指定档位下的圆角值（纯函数，供 applyBase 与设置页预览共用） */
  static radiusOf(id: string, base: number, isFull: boolean = false): number {
    const m: string = ShapeStyle.normalize(id);
    if (m === 'sharp') { return 0; }
    if (m === 'pill') {
      if (isFull || base >= 500) { return 999; }
      if (base <= 4) { return base; }
      return Math.min(Math.round(base * 1.8), 44);
    }
    if (m === 'seal') {
      if (isFull || base >= 500) { return 6; }
      if (base >= 16) { return 6; }
      if (base >= 12) { return 5; }
      return Math.min(base, 4);
    }
    return base;
  }

  /** 设置页预览小方块（22vp）的圆角：用 base=8 映射四档轮廓 */
  static previewRadius(id: string): number {
    return ShapeStyle.radiusOf(id, 8, false);
  }

  /** UiModeMgr.apply() 写完基础 Radius 后调用：记录基础值并按当前档位覆盖 Radius.* */
  static applyBase(xs: number, sm: number, md: number, lg: number, xl: number, xxl: number): void {
    ShapeStyle.baseXs = xs; ShapeStyle.baseSm = sm; ShapeStyle.baseMd = md;
    ShapeStyle.baseLg = lg; ShapeStyle.baseXl = xl; ShapeStyle.baseXxl = xxl;
    ShapeStyle.rewrite();
  }

  /** 用当前档位重写 Radius 令牌（保持 Radius 原字段语义：number） */
  static rewrite(): void {
    const m: string = ShapeStyle.current();
    Radius.xs = ShapeStyle.radiusOf(m, ShapeStyle.baseXs, false);
    Radius.sm = ShapeStyle.radiusOf(m, ShapeStyle.baseSm, false);
    Radius.md = ShapeStyle.radiusOf(m, ShapeStyle.baseMd, false);
    Radius.lg = ShapeStyle.radiusOf(m, ShapeStyle.baseLg, false);
    Radius.xl = ShapeStyle.radiusOf(m, ShapeStyle.baseXl, false);
    Radius.xxl = ShapeStyle.radiusOf(m, ShapeStyle.baseXxl, false);
    Radius.full = ShapeStyle.radiusOf(m, 999, true);
  }

  /** 切换档位：写 AppStorage('shapeStyle') + 递增 shapeRev（持久化由 SettingsTab 调 ProgressStore.saveShape） */
  static set(id: string): void {
    const n: string = ShapeStyle.normalize(id);
    AppStorage.setOrCreate<string>('shapeStyle', n);
    ShapeStyle.rewrite();
    AppStorage.setOrCreate<number>('shapeRev', ShapeStyle.rev() + 1);
  }
}
