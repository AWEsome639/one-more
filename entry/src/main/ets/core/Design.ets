import { Bp } from './Bp';
import { curves } from '@kit.ArkUI';
import { resourceManager } from '@kit.LocalizationKit';
/**
 * 设计系统 —— 全app唯一的视觉真相源
 *
 * 对标 sidhant947/Puzzle 的「体验数值」（字号阶梯／间距网格／圆角／色板／缓动时长），
 * 代码与命名 100% 自写，不抄其任何源码。
 *
 * 铁律：
 *  ① 组件里**不许出现魔法数字** —— 字号/间距/圆角一律引用这里
 *  ② 深色走 AMOLED（纯黑省电、对比强）
 *
 * ★ 2026-10-13 主题色（P5 · 奥森真机：「主题色好像也不会变」）：
 *   事故：主题色只写进 AppStorage 'accent'，而全项目真正着色用的是 `Palette.primary`
 *   这个**静态只读常量** ⇒ 选色只让设置页那几个色块变，别的页面一动不动。
 *   现在：`Palette.primary / primaryDeep` 变成**可跟随的变量**，由 `Accent.set()` 统一改写，
 *   全项目 300+ 处 `Palette.primary` 一处不用改就跟着走。
 *   ⚠️ 想让**当前这一帧立刻**变色的组件，自己要有观察源：加一行
 *      `@StorageProp('accent') accent: string = Palette.primary;` 并在 build 里读一次。
 */

/** 字号阶梯 */
export class FontSize {
  static hero: number = 36;
  static xxxl: number = 28;
  static xxl: number = 24;
  static xl: number = 20;
  static lg: number = 18;
  static md: number = 16;   // 正文基准
  static sm: number = 14;
  static xs: number = 13;
  static xxs: number = 12;
  static micro: number = 10;   // 徽标／角标这类极小字
  static badge: number = 8;    // LV 圈里那两行
}

/** 间距网格 —— 严格遵守，这是"优美"的骨架 */
export class Space {
  /**
   * ★★★ 2026-11-08（UI 一致性审计 ② 间距收口）**补了三档，并就地插进数值顺序里**
   *
   *   审计结果：全库 `padding/margin` 里还有 **105 个裸数字字段**，其中 76 个的值
   *   **正好**等于某一档 —— 之所以被迫写死，是因为阶梯里**没有 2 / 8 / 12 这三个高频值**
   *   （2 出现 16 次、8 出现 16 次、12 出现 4 次，全是"差半档"的痛）。
   *
   *   ⚠️ 命名说明：`xs`(6) / `sm`(10) **早就存在，不能覆盖**（会改掉全库 3600+ 处的视觉），
   *      所以新档用语义名，并**按数值插在相邻两级之间**，读阶梯时一眼看出位置：
   *        xxs(2) · xs(6) · tiny(8) · sm(10) · snug(12) · md(16) · …
   *
   *   ⚠️ **`UiMode` 的三张表（normal/elder/simple）本批没动** —— 新档暂时不随模式放大。
   *      等确认收口效果后再决定要不要并进 `Spec`（那会改掉 elder 下的 8/12）。
   */
  /** 2 —— 比 `xs`(6) 更窄：贴边、进度条端点、芯片上下极窄留白 */
  static xxs: number = 2;
  static xs: number = 6;
  /** 8 —— `xs`(6) 与 `sm`(10) 之间；全项目最常用的"半档内边距"（芯片 left/right） */
  static tiny: number = 8;
  static sm: number = 10;
  /** 12 —— `sm`(10) 与 `md`(16) 之间；紧凑卡片内边距 */
  static snug: number = 12;
  static md: number = 16;
  static lg: number = 20;
  static xl: number = 28;
  static xxl: number = 32;
  static xxxl: number = 48;
}

/**
 * 无障碍与尺寸下限
 * ★ 2026-11-08：**从文件末尾挪到 `Cell` 之前** —— `Cell.tap()` 要用 `touchMin`，
 *   放后面虽然运行时没问题，但按本文件"自上而下声明"的惯例会读得别扭。
 */
export class Layout {
  /** 可点区域最小边长（vp）—— 小于这个值手指点不准 */
  static readonly touchMin: number = 44;
  /** 进度条这类细线的高度 */
  static readonly hairline: number = 3;
}

/** 圆角 */
/**
 * ★★★ 2026-10-14 新增：可缩放的【格子尺寸】
 *   起因：奥森要我注意"模式（大字/紧凑）后的界面"。
 *   查出：UiMode 的 elder 档把字号放大 30~42%，而游戏里有 633 处【写死的格子高度】
 *        （如 .height(44) 里放 FontSize.lg，elder 下字号变 24 ⇒ 会裁字）。
 *   ⇒ 用法：把字面量包一层 —— `.height(Cell.of(44))`
 *      normal ×1.0 ｜ elder ×1.33 ｜ simple ×0.9
 *   ⚠️ 只对"装文字的格子"用；纯装饰尺寸不要套（否则会无端变大）
 */
export class Cell {
  /** 缩放系数：由 UiMode.apply() 写入 */
  static k: number = 1;

  /** 把一个原始尺寸按当前模式缩放（取整，避免半像素）
   *  ★★★ 2026-10-28（项目 F）：**再乘设备缩放**
   *    · 手机上 Bp.scale() = 1.0 ⇒ 结果与改造前**逐像素一致**（零回归的保证）
   *    · 平板 1.06 / PC 1.12 / 电视 1.45 ⇒ 一处改动，355 款自动跟着放大
   *  ⚠️ 只对"装内容的格子"生效（和原设计一致），纯装饰尺寸不受影响 */
  static of(base: number): number {
    // ★★★ 2026-11-08 **矮屏压缩**（ai-fixer-b 全量扫描 + 真机实测）：
    //   `GameHost` 游戏区的 `.constraintSize({ maxHeight: Bp.height - 190 })` 只能压**容器**，
    //   **不会让容器里固定尺寸的子项缩小**（Column 默认不裁剪）⇒
    //     · `layoutWeight`/`aspectRatio` 驱动的棋盘会跟着缩（2048 / LaserLink ✓）
    //     · `Cell.of(48)` 写的按钮网格照样画到容器外（Sokoban / CountdownMath / 勾股数 ✗）
    //   实测：853×533 时 Sokoban 的固定项 = HUD 60 + 状态 20 + 4 行按钮 192 + 间距 80 ≈ **352vp**
    //        而可用只有 343vp —— **棋盘还没算就已经超了**。
    //   ⇒ 在**这里**统一压：`Bp.height < 600`（横屏平板 / 电视横屏）时 ×0.85。
    //     533 × 0.85 ≈ 453 ⇒ 按压 192→163、间距 80→68，省下 41vp，够放回底部一行。
    //   ⚠️ 手机上 `Bp.height` ≥ 600 ⇒ 系数 1.0，**与改造前逐像素一致**（零回归）。
    let shrink: number = 1;
    // 2026-11-13（队友静态分析）：**电视不缩** —— 电视的 `Bp.scale()` 已是 `1.45`，
    //   再乘 `0.85` 会把「3 米视距要更大」抵消掉一半（`1.45 × 0.85 = 1.23`）。
    if (Bp.height > 0 && Bp.height < 600 && !Bp.isTv()) {
      shrink = 0.85;
    }
    return Math.round(base * Cell.k * Bp.scale() * shrink);
  }

  /**
   * ★★★ 2026-11-08（UI 一致性审计 · ① 触控底线）**可点格子的尺寸**
   *
   *   问题：`Cell.of(44)` 在 853×533（`1.12 × 0.85`）下 = **42vp**，
   *   比 `Layout.touchMin`（44）小 2vp ⇒ 手指按边缘会落空。
   *   全库有 **165 个可点格子**卡在这条线上（都是 `.width/.height(Cell.of(44))`）。
   *
   *   ⇒ 用法：**可点**的格子用 `Cell.tap(44)`，纯装饰仍用 `Cell.of()`。
   *     - `tap()` 在 `of()` **之后**取 max ⇒ 只把"被压到线下"的抬回 44，**不会抵消 0.85 压缩**
   *       （533 下 `tap(46)` = `of(46)` = 44，一点没变；只有 `tap(44)` 从 42 抬到 44，+2vp）。
   *     - 手机上 `of()` 本来就 ≥44 ⇒ `tap()` 与原值**逐像素一致**（零回归）。
   *
   *   ⚠️ **不要给基线本身就 <44 的格子套**（`Cell.of(40)→38`）：
   *      `tap(40)` 会 +6vp，而那些款正是**为了塞进 533 才故意选小基线**的棋盘，
   *      一改就把棋盘顶出屏幕（比差点按更糟）。已知 71 处属于这一类，**2026-11-08 决定接受现状**。
   *      ⚠️ 同一条也适用于 `.responseRegion()` 扩热区：网格相邻格子会重叠 ⇒ 点 A 触发 B，别走这条路。
   */
  static tap(base: number): number {
    const v: number = Cell.of(base);
    return v < Layout.touchMin ? Layout.touchMin : v;
  }
}

export class Radius {
  static xs: number = 8;
  static sm: number = 12;
  static md: number = 16;
  static lg: number = 24;
  static xl: number = 32;
  static xxl: number = 40;
  static full: number = 999;
}

/** 色板 —— 浅色/深色两套 */
export class Palette {
  // 品牌
  /**
   * ★ 当前主题色 —— 由 `Accent.set()` 改写，全项目 300+ 处直接读它
   *   （以前是 `static readonly`，所以选色改不动界面 —— P5 的根因）
   */
  static primary: string = '#6366F1';
  /** 主题色的深色版（按下态、强调边），随 primary 一起派生 */
  static primaryDeep: string = '#4F46E5';

  /** ★ 2026-11-30：主题色实色底上该用的字色（亮色档自动变深墨）。Accent.apply 会同步改写。 */
  static primaryInk: string = '#FFFFFF';

  /**
   * ★★★ 2026-11-08（UI 一致性审计 · ② 颜色收口）**主题色 + 透明度**
   *
   *   项目里有一批 `'#1A6366F1'` / `'#226366F1'` / `'#33F43F5E'` 这样**写死颜色+alpha** 的
   *   选中底色/选中描边。它们绕过了可跟随的 `Palette.primary` ⇒
   *   **用户换主题色之后，这些地方仍然是靛蓝**（与 2026-10-13 的 P5 事故"主题色好像也不会变"同源）。
   *
   *   ⇒ 统一出口：`Palette.tint('1A')` ⇒ `'#1A' + 当前 primary`（8 位 ARGB）
   *      也支持 6 位不带 alpha 的写法：`Palette.alpha(Palette.primary, '33')`
   *
   *   ⚠️ **必须在渲染时调用**，别写进模块级 `const` —— const 在 import 时只求值一次，
   *      那一刻 `Accent.sync()` 可能还没跑完，会把默认靛蓝"冻"在常量里（P5 的另一种复发方式）。
   */
  static tint(alpha: string): string {
    const a: string = alpha.length === 1 ? ('0' + alpha) : alpha;
    return ('#' + a + Palette.primary.substring(1)).toUpperCase();
  }

  /** 给任意 6 位颜色加透明度前缀（`Palette.wall` 这类固定色也用得上） */
  static alpha(hex: string, alpha: string): string {
    const a: string = alpha.length === 1 ? ('0' + alpha) : alpha;
    const body: string = hex.length === 9 ? hex.substring(3) : hex;
    return ('#' + a + body.substring(1)).toUpperCase();
  }
  static readonly berry: string = '#EC4899';
  /**
   * ★ 2026-10-19（对比度审计后整体下调一档）：
   *   原来这六个是 Tailwind **500 档**，白字画在上面对比度只有 1.98–2.80
   *   （WCAG 大字号要 3:1）⇒ 全项目实测有 86 处不合格
   *   改成 **600 档** 后：3.09–4.10，全部过线；观感也更沉稳（离线渲染对比过）
   *   ⚠️ 用户可选的主题色（Accent.options）是**另一个列表**，本次未动
   */
  static readonly emerald: string = '#04875E';
  static readonly amber: string = '#B26205';
  static readonly teal: string = '#0C857A';
  static readonly violet: string = '#8558EC';
  static readonly sky: string = '#027CBB';
  static readonly rose: string = '#D73753';
  static readonly lime: string = '#65A30D';
  static readonly orange: string = '#C94C0A';
  static readonly cyan: string = '#07809D';

  // 语义
  static readonly success: string = '#10B981';
  static readonly danger: string = '#EF4444';
  static readonly warning: string = '#F59E0B';

  // 浅色主题
  static readonly bg: string = '#F8FAFC';
  static readonly surface: string = '#FFFFFF';
  static readonly surfaceAlt: string = '#FCFBF4';
  static readonly ink: string = '#0F172A';
  static readonly inkSoft: string = '#334155';
  static readonly inkFaint: string = '#64748B';
  static readonly line: string = '#E2E8F0';
  static readonly lineSoft: string = '#CBD5E1';
  /**
   * 结构线（迷宫墙壁、棋盘格线）—— **不是**分隔线
   *
   * ★ 2026-10-19（对比度实测后新增）：
   *   原来迷宫墙用 lineSoft(#CBD5E1)，白底上对比度只有 1.48（WCAG 图形元素要 3:1）
   *   ⇒ 阳光下墙几乎看不见，而墙就是迷宫的全部信息
   *   #7C8DA6 实测：浅底 3.38 ✅ ｜ 深底(#141414) 5.45 ✅ ⇒ 一个颜色两边都过线
   *   ⚠️ 分隔线仍用 lineSoft —— 它不需要被"看清"，只需要存在感
   */
  static readonly wall: string = '#7C8DA6';

  // 深色主题（AMOLED）
  static readonly dBg: string = '#000000';
  static readonly dSurface: string = '#141414';
  static readonly dSurfaceAlt: string = '#1E1E1E';
  static readonly dInk: string = '#F8FAFC';
  static readonly dInkSoft: string = '#94A3B8';
  static readonly dInkFaint: string = '#64748B';
  static readonly dLine: string = '#2D2D2D';
  static readonly dLineSoft: string = '#3A3A3A';

  /** 12 色卡片轮转色（游戏卡用，保证网格有节奏感） */
  static readonly wheel: string[] = [
    '#6366F1', '#EC4899', '#10B981', '#F59E0B',
    '#0D9488', '#8B5CF6', '#0EA5E9', '#F43F5E',
    '#84CC16', '#F97316', '#06B6D4', '#A855F7'
  ];
}

/** 主题色候选（给设置页选择器用） */
export interface AccentOption {
  /** 落盘 id：'system' 或 '#RRGGBB' */
  id: string;
  /** 中文名（走 I18n 字典，别写死） */
  zh: string;
  /** 英文名（字典缺项时兜底） */
  en: string;
  /** 色块的展示色；'system' 用系统品牌色的兜底值，真值由 color() 解析 */
  hex: string;
  /** 是不是"跟随系统" */
  isSystem: boolean;
}

/**
 * 主题色引擎 —— 12 档：跟随系统 ＋ 靛蓝（默认）＋ 彩虹 7 档 ＋ 品红/天蓝/石墨
 *
 * 用法（组件里）：
 *   `Palette.primary`            → 当前主题色（画什么就用它，别写死 #6366F1）
 *   `Accent.set(id)`             → 用户点色块时调它（写 AppStorage + 改写 Palette）
 *   `Accent.options`             → 选择器遍历这个列表
 *   `this.t(o.zh, o.en)`         → 取色名（12 语言）
 */
export class Accent {
  /** "跟随系统"的 id */
  static readonly SYSTEM: string = 'system';
  /** 取不到系统品牌色时的兜底 —— HarmonyOS 默认品牌蓝 */
  static readonly SYSTEM_FALLBACK: string = '#0A59F7';
  /** 默认主题色（靛蓝） */
  static readonly DEFAULT: string = '#6366F1';

  /** 选择器顺序：跟随系统 → 默认靛蓝 → 彩虹 7 档 → 品红/天蓝/石墨 */
  static readonly options: AccentOption[] = [
    { id: Accent.SYSTEM, zh: '跟随系统', en: 'System', hex: Accent.SYSTEM_FALLBACK, isSystem: true },
    { id: '#6366F1', zh: '靛蓝', en: 'Indigo', hex: '#6366F1', isSystem: false },
    { id: '#EF4444', zh: '红', en: 'Red', hex: '#EF4444', isSystem: false },
    { id: '#F97316', zh: '橙', en: 'Orange', hex: '#F97316', isSystem: false },
    { id: '#EAB308', zh: '黄', en: 'Yellow', hex: '#EAB308', isSystem: false },
    { id: '#10B981', zh: '绿', en: 'Green', hex: '#10B981', isSystem: false },
    { id: '#06B6D4', zh: '青', en: 'Cyan', hex: '#06B6D4', isSystem: false },
    { id: '#3B82F6', zh: '蓝', en: 'Blue', hex: '#3B82F6', isSystem: false },
    { id: '#8B5CF6', zh: '紫', en: 'Purple', hex: '#8B5CF6', isSystem: false },
    { id: '#EC4899', zh: '品红', en: 'Magenta', hex: '#EC4899', isSystem: false },
    { id: '#0EA5E9', zh: '天蓝', en: 'Sky', hex: '#0EA5E9', isSystem: false },
    { id: '#64748B', zh: '石墨', en: 'Graphite', hex: '#64748B', isSystem: false },
  ];

  private static sysCache: string = '';
  private static persistTried: boolean = false;

  /** 当前选择（'system' 或 '#RRGGBB'）；读不到就是默认靛蓝 */
  static currentId(): string {
    try {
      const v: string | undefined = AppStorage.get<string>('accent');
      if (v !== undefined && v.length > 0) {
        return v;
      }
    } catch (e) {
      // AppStorage 还没起来 —— 用默认值
    }
    return Accent.DEFAULT;
  }

  /** 某个 id 实际该画的颜色（'system' 会去读系统品牌色） */
  static color(id: string): string {
    if (id === Accent.SYSTEM) {
      return Accent.systemColor();
    }
    return (id.length === 7 && id.charAt(0) === '#') ? id : Accent.DEFAULT;
  }

  /** 某个主题色上该用什么字色：亮色（黄/绿/青/橙）用深墨，暗色用白。
   *  ★ 2026-11-30 真机：黄色主题下「开始」「预设」白字对比度只有 ~1.8:1，几乎读不清。 */
  static inkOn(hex: string): string {
    const h: string = (hex.length === 7 && hex.charAt(0) === '#') ? hex : Accent.DEFAULT;
    const r: number = Accent.lin(parseInt(h.substring(1, 3), 16) / 255);
    const g: number = Accent.lin(parseInt(h.substring(3, 5), 16) / 255);
    const b: number = Accent.lin(parseInt(h.substring(5, 7), 16) / 255);
    const L: number = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    return L > 0.30 ? '#1F2937' : '#FFFFFF';
  }

  /** 主题色当「文字色」时的取法：深色背景直接用主题色；浅色背景上亮色档压深，
   *  否则黄字白底只有 1.9:1。 */
  static textOn(isDark: boolean, hex: string): string {
    if (isDark) {
      // 深色背景：石墨/系统蓝直接当文字色只有 3.8–4.4，往白里提一档
      return Accent.inkOn(hex) === '#FFFFFF' && Accent.contrastWith(hex, '#000000') < 4.5
        ? Accent.lighten(hex) : hex;
    }
    // 浅色背景：一律取深一档（暗色档也能从 3.5–4.4 提到 4.5+）
    return Accent.deep(hex);
  }

  /** 与某底色（#RRGGBB）的对比度，供阈值判断用 */
  static contrastWith(hex: string, base: string): number {
    const a: number = Accent.lumOf(hex) + 0.05;
    const b: number = Accent.lumOf(base) + 0.05;
    return a > b ? a / b : b / a;
  }

  /** 往白里提 45%（深色主题下当文字色用） */
  static lighten(hex: string): string {
    if (hex.length !== 7 || hex.charAt(0) !== '#') {
      return hex;
    }
    const mix = (v: number): number => Math.round(v * 0.55 + 255 * 0.45);
    const r: number = mix(Number.parseInt(hex.substring(1, 3), 16));
    const g: number = mix(Number.parseInt(hex.substring(3, 5), 16));
    const b: number = mix(Number.parseInt(hex.substring(5, 7), 16));
    return '#' + Accent.pad2(r) + Accent.pad2(g) + Accent.pad2(b);
  }

  /** 相对亮度（0–1） */
  static lumOf(hex: string): number {
    if (hex.length !== 7 || hex.charAt(0) !== '#') {
      return 0.5;
    }
    const r: number = Accent.lin(Number.parseInt(hex.substring(1, 3), 16) / 255);
    const g: number = Number.parseInt(hex.substring(3, 5), 16) / 255;
    const gl: number = g <= 0.03928 ? g / 12.92 : Math.pow((g + 0.055) / 1.055, 2.4);
    const b: number = Number.parseInt(hex.substring(5, 7), 16) / 255;
    const bl: number = b <= 0.03928 ? b / 12.92 : Math.pow((b + 0.055) / 1.055, 2.4);
    return 0.2126 * r + 0.7152 * gl + 0.0722 * bl;
  }

  private static lin(c: number): number {
    return c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
  }

  /** 把主题色写进 Palette（全项目所有 `Palette.primary` 立刻读到新值） */
  static apply(id: string): void {
    const hex: string = Accent.color(id);
    Palette.primary = hex;
    Palette.primaryDeep = Accent.deep(hex);
    Palette.primaryInk = Accent.inkOn(hex);
  }

  /** 用户点色块：落盘 + 生效（一条路走完，别再各写各的） */
  static set(id: string): void {
    AppStorage.setOrCreate('accent', id);
    Accent.apply(id);
  }

  /**
   * 启动/回到页面时把磁盘上的选择接回来。
   * ⚠️ 只在模块加载时自动调一次；组件里不必重复调（重复调也幂等）。
   */
  static sync(): void {
    // ★ 2026-10-13 模拟器实测：PersistentStorage 在本工程**只写不读**（见 I18n.initPersist 注释），
    //   主题色落盘同样改走 ProgressStore 的 preferences 通道（saveAccent / init 里恢复）。
    if (!Accent.persistTried) {
      Accent.persistTried = true;
    }
    Accent.apply(Accent.currentId());
  }

  /** 系统品牌色（sys.color.brand）→ '#RRGGBB'；读不到退 HarmonyOS 品牌蓝 */
  static systemColor(): string {
    if (Accent.sysCache.length > 0) {
      return Accent.sysCache;
    }
    let c: string = Accent.SYSTEM_FALLBACK;
    try {
      const rm: resourceManager.ResourceManager = resourceManager.getSystemResourceManager();
      const v: number = rm.getColorByNameSync('brand');
      if (v !== 0) {
        c = Accent.argb(v);
      }
    } catch (e) {
      c = Accent.SYSTEM_FALLBACK;   // 系统色拿不到就用品牌蓝，绝不空着
    }
    Accent.sysCache = c;
    return c;
  }

  /** 派生深色（按下态用）：RGB 各乘 0.84 */
  static deep(hex: string): string {
    if (hex.length !== 7 || hex.charAt(0) !== '#') {
      return Palette.primaryDeep;
    }
    // ★ 2026-11-30：亮色档（黄/绿/青/橙/天蓝）只乘 0.84 仍是浅底，白字对比不足；
    //   对这类色压到 0.50，使 primaryDeep 实色底上的白字达到可读区间。
    const k: number = Accent.inkOn(hex) === '#FFFFFF' ? 0.84 : 0.50;
    const r: number = Math.round(Number.parseInt(hex.substring(1, 3), 16) * k);
    const g: number = Math.round(Number.parseInt(hex.substring(3, 5), 16) * k);
    const b: number = Math.round(Number.parseInt(hex.substring(5, 7), 16) * k);
    return '#' + Accent.pad2(r) + Accent.pad2(g) + Accent.pad2(b);
  }

  private static pad2(n: number): string {
    const s: string = n.toString(16).toUpperCase();
    return s.length >= 2 ? s : '0' + s;
  }

  /** 0xAARRGGBB → '#RRGGBB' */
  private static argb(v: number): string {
    const r: number = (v >> 16) & 0xFF;
    const g: number = (v >> 8) & 0xFF;
    const b: number = v & 0xFF;
    return '#' + Accent.pad2(r) + Accent.pad2(g) + Accent.pad2(b);
  }
}

/** 动效 —— "流畅"从这来：一律 160~260ms，超过 300 就"拖" */
export class Motion {
  // ── 时长 ──
  static readonly fast: number = 180;
  static readonly base: number = 260;
  static readonly slow: number = 320;
  static readonly sheet: number = 380;

  // ── 曲线 ──
  /**
   * ★ 弹簧曲线（物理动效）—— 比 Curve.EaseOut 自然得多：
   *   ① springMotion：通用弹性，收尾有轻微回弹，「活」但不飘
   *   ② responsiveSpringMotion：跟手响应，用于拖拽/按压
   *   ③ interactiveSpringMotion：交互式，用于面板展开收起
   *
   * 用法：.animation({ duration: Motion.base, curve: Motion.spring() })
   * ⚠️ 弹簧曲线对 duration 的敏感度低于缓动曲线 —— 改时长主要是改"感觉上的快慢"
   */
  static spring(response: number = 0.35, damping: number = 0.82): ICurve {
    return curves.springMotion(response, damping);
  }

  /**
   * 小元件专用：**干脆的弹簧**（格子、芯片、小图标的高亮/选中）
   *
   * ★ 为什么不能直接用 spring()：那个 response=0.35 偏"软"，
   *   小元件上会显得**晃**；这里 0.22 + 阻尼 0.9 ⇒ 快、稳、收尾有极小回弹
   *   —— 就是俗称的"Q弹"：**弹一下立刻停住**。
   */
  static snap(): ICurve {
    return curves.springMotion(0.22, 0.9);
  }

  /** 跟手响应（按压、拖拽）—— 系统推荐保留默认值 */
  static responsive(): ICurve {
    return curves.responsiveSpringMotion();
  }

  /** 面板展开/收起、弹窗 —— 响应快一点、回弹少一点，避免"晃" */
  static sheetCurve(): ICurve {
    return curves.springMotion(0.28, 0.9);
  }

  /** 进入：略慢、略有回弹，显得"活" */
  static enter(): ICurve {
    return curves.springMotion(0.42, 0.78);
  }

  /** 退出：快、几乎不回弹 —— 退场拖泥带水最难看 */
  static exit(): ICurve {
    return curves.springMotion(0.24, 0.98);
  }

  /** 列表交错进场：第 n 项延迟 n×40ms，封顶 400 */
  static stagger(index: number): number {
    const d: number = index * 40;
    return d > 400 ? 400 : d;
  }

  /** 按下反馈缩放 */
  static readonly pressScale: number = 0.96;

  // ★★★ 2026-11-02（第 855 轮）**删除了两个死常量**：
  //   `breakpointMobile = 600` / `breakpointTablet = 1024`（全项目 0 处引用）。
  //   为什么必须删而不是留着：
  //     · 它们与 `Bp.MD = 840`（HarmonyOS 官方断点）**值完全不同**
  //     · 320/600/840 是三套体系：600 是通用 Web、840 是鸿蒙官方
  //     · 留着它们 ⇒ 后来人 grep "breakpoint" 会先看到 600，
  //       拿去用就和 `Bp.isLg()` 打架，而且**这种错不会报错**
  //   ⇒ 断点**只有一个来源**：`core/Bp.ets`（SM/MD/LG，判据见那里的注释）。
}

/** 主题包：把"当前该用哪套颜色"收成一个对象，组件只认它 */
/** 彩色底上的白色叠加层 —— 别在组件里硬写 '#CCFFFFFF' 这类值 */
export class Overlay {
  /** 主文字（彩色卡上的白字） */
  static readonly onColor: string = '#FFFFFF';
  /** 次级文字 */
  static readonly onColorSoft: string = '#CCFFFFFF';
  /** 极淡（标签、说明） */
  static readonly onColorFaint: string = '#B3FFFFFF';
  /** 底色块（按钮、圆章） */
  static readonly chip: string = '#33FFFFFF';
  /** 更淡的底 */
  static readonly chipSoft: string = '#1AFFFFFF';
  /** 浮层遮罩（底部提示条） */
  static readonly scrim: string = '#E6000000';
}

export class Theme {
  readonly isDark: boolean;
  readonly bg: string;
  readonly surface: string;
  readonly surfaceAlt: string;
  readonly ink: string;
  readonly inkSoft: string;
  readonly inkFaint: string;
  readonly line: string;
  readonly lineSoft: string;

  constructor(isDark: boolean) {
    this.isDark = isDark;
    this.bg = isDark ? Palette.dBg : Palette.bg;
    this.surface = isDark ? Palette.dSurface : Palette.surface;
    this.surfaceAlt = isDark ? Palette.dSurfaceAlt : Palette.surfaceAlt;
    this.ink = isDark ? Palette.dInk : Palette.ink;
    this.inkSoft = isDark ? Palette.dInkSoft : Palette.inkSoft;
    this.inkFaint = isDark ? Palette.dInkFaint : Palette.inkFaint;
    this.line = isDark ? Palette.dLine : Palette.line;
    this.lineSoft = isDark ? Palette.dLineSoft : Palette.lineSoft;
  }

  static light(): Theme {
    return new Theme(false);
  }

  static dark(): Theme {
    return new Theme(true);
  }
}

/** 常用组合样式（省得每个组件重复写） */
export class Shadow {
  static readonly card: ShadowOptions = {
    radius: 16,
    color: '#14000000',
    offsetX: 0,
    offsetY: 4
  };
  static readonly lifted: ShadowOptions = {
    radius: 24,
    color: '#1F000000',
    offsetX: 0,
    offsetY: 8
  };
}

/**
 * 模块加载即把磁盘上的主题色接回来 —— 必须在任何组件读 `Palette.primary` 之前跑完。
 * 拿不到持久化能力时自动退回默认靛蓝（`Accent.sync()` 内部已经兜住）。
 */
function initAccent(): void {
  Accent.sync();
}

initAccent();
