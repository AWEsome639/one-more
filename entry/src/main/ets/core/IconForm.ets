/**
 * RC770 · 图标呈现形式 / 图标形态（奥森 2026-12-28）
 *
 * 奥森澄清（重要）：「果冻贴合不是一种模式！是一种图标呈现形式！」「之前不是说可以不只是圆角矩形吗！
 *   就是和这些归为一类的」——所以图标形态与「界面形状」同属形状语言一类，是图标自己的形态样式，
 *   在**所有**首页布局（竖列 / 横列 / 蜂窝 / 陀螺仪）下都适用，与布局正交。
 *
 * 六档（每个游戏图标都按此呈现；默认 follow = 跟随界面形状，零回归到『图形规范由界面形状统一』）：
 *   follow  跟随界面形状：用 ShapeStyle.current() 的轮廓（经典圆角 / 硬朗直角 / 胶囊圆润 / 方印雅致）
 *   classic 经典圆角：原始 PNG 外观（圆角方形，24% 圆角）
 *   sharp   硬朗直角：方角方形（0 圆角）
 *   pill    胶囊圆润：正圆（50% 圆角）
 *   seal    方印雅致：小圆角方形（14%）+ 内描边印框
 *   jelly   果冻 Q 弹：软糖般的果冻形态 —— 发光高光 + 内透渐变 + 不对称大圆角软糖轮廓，
 *           持续 Q 弹缩放（duang duang）、按下挤压回弹；陀螺仪里碰撞带黏性/高摩擦并允许贴边堆叠
 *           （其余布局维持既有网格间距；RC807 统一 jellyRadii 到 IconFace / 陀螺仪轻量果冻 / 设置预览）
 *
 * 实现：图标是 56vp PNG 位图（gico_<id>.png，多数自带圆角底色、少数不透明满幅）。
 *   非 classic 形态 → 先画一层「同色底板」（颜色由 IconTint 从该 PNG 环状采样得到，避免露出接缝），
 *   底板带该形态的圆角/轮廓，再把 PNG 叠上去（果冻会缩到 90% 露出软糖边 + 高光层）。
 *
 * 持久化：key = 'iconForm'（'follow'|'classic'|'sharp'|'pill'|'seal'|'jelly'），EntryAbility 首帧前恢复。
 * 调试：`--ps iconForm follow|classic|sharp|pill|seal|jelly` → forcedIconForm（不改玩家存档）。
 */
import { ShapeStyle } from './ShapeStyle';

export class IconForm {
  static readonly FOLLOW: string = 'follow';
  static readonly CLASSIC: string = 'classic';
  static readonly SHARP: string = 'sharp';
  static readonly PILL: string = 'pill';
  static readonly SEAL: string = 'seal';
  static readonly JELLY: string = 'jelly';
  static readonly IDS: string[] = ['follow', 'classic', 'sharp', 'pill', 'seal', 'jelly'];

  static normalize(id: string): string {
    if (id === 'classic' || id === 'sharp' || id === 'pill' || id === 'seal' || id === 'jelly') {
      return id;
    }
    return 'follow';
  }

  /** 当前生效的图标形态档位（forcedIconForm 优先，否则持久化 iconForm，缺省 follow） */
  static current(): string {
    try {
      const f: string | undefined = AppStorage.get<string>('forcedIconForm');
      if (f !== undefined && f.length > 0) {
        return IconForm.normalize(f);
      }
      const v: string | undefined = AppStorage.get<string>('iconForm');
      return IconForm.normalize(v !== undefined ? v : 'follow');
    } catch (e) {
      return 'follow';
    }
  }

  /** 解析后的实际形状：'classic' | 'sharp' | 'pill' | 'seal' | 'jelly' */
  static resolved(): string {
    const c: string = IconForm.current();
    if (c === 'follow') {
      const s: string = ShapeStyle.current();
      if (s === 'sharp' || s === 'pill' || s === 'seal') {
        return s;
      }
      return 'classic';
    }
    return c;
  }

  static isJelly(): boolean {
    return IconForm.resolved() === 'jelly';
  }

  static rev(): number {
    try {
      const r: number | undefined = AppStorage.get<number>('iconRev');
      return r !== undefined ? r : 0;
    } catch (e) {
      return 0;
    }
  }

  static set(id: string): void {
    const m: string = IconForm.normalize(id);
    AppStorage.setOrCreate<string>('iconForm', m);
    AppStorage.setOrCreate<number>('iconRev', IconForm.rev() + 1);
  }

  /** 图标底板圆角（给定边长，按当前解析出的形态）—— 设置页预览小方块也用这个 */
  static radiusForSize(size: number, resolved: string = ''): number {
    const m: string = resolved.length > 0 ? resolved : IconForm.resolved();
    if (m === 'sharp') {
      return 0;
    }
    if (m === 'pill') {
      return Math.round(size * 0.5);
    }
    if (m === 'seal') {
      return Math.max(3, Math.round(size * 0.14));
    }
    if (m === 'jelly') {
      // 果冻实际用不对称四角（见 jellyRadii）；这里给单一半径兜底值，与左上角一致
      return Math.round(size * 0.46);
    }
    return Math.round(size * 0.24);
  }

  /** 果冻形态的不对称大圆角（软糖轮廓）：[左上, 右上, 右下, 左下] */
  static jellyRadii(size: number): number[] {
    return [
      Math.round(size * 0.46),
      Math.round(size * 0.52),
      Math.round(size * 0.47),
      Math.round(size * 0.51)
    ];
  }

  /** 预览用：某一档（含 follow）解析后的实际形状（不读 AppStorage，供设置页小预览） */
  static resolveOf(id: string): string {
    const m: string = IconForm.normalize(id);
    if (m === 'follow') {
      const s: string = ShapeStyle.current();
      if (s === 'sharp' || s === 'pill' || s === 'seal') {
        return s;
      }
      return 'classic';
    }
    return m;
  }
}
