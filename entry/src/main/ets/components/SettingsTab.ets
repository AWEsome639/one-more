/**
 * 设置页 —— 外观 / 游戏偏好 / 数据 / 关于
 *
 * 四组设置：
 *   外观   深色模式（ProgressStore.setThemeDark，会落盘）＋ 主题色 6 色块（AppStorage 'accent'）
 *   偏好   音效 / 振动反馈 / 屏幕常亮（AppStorage，只存偏好）
 *   数据   等级 · 通关 · 玩过几款 · 收藏 ＋ 总局数/总时长 ＋ 重置进度（内联二次确认）
 *   关于   vX.Y.Z · 共 N 款 · 离线可玩/无广告/不采集 ＋ 隐私政策跳转
 *
 * 每行设置 = 一张「卡片行」：左 emoji + 标题 + 副标题，右开关 / 箭头。
 * 颜色·字号·间距·圆角·动效时长一律取自 ../core/Design，组件内不写魔法数值。
 *
 * ★ 2026-10-13 两条真机问题（P4/P5）修在这里：
 *   P5 主题色：选择器原来只有 6 色，且只写 AppStorage 'accent' —— 而真正着色的是
 *      `Palette.primary` 静态常量 ⇒ 选完等于没选。现在改走 `Accent.set(id)`：
 *      写 AppStorage ＋ 改写 `Palette.primary/primaryDeep`（全项目跟着走），
 *      色板扩到 12 档（跟随系统 ＋ 靛蓝 ＋ 彩虹 7 档 ＋ 品红/天蓝/石墨），
 *      并且本页所有着色（小节竖条、开关、芯片、预览）一律读 `this.accentColor()`。
 *      ⚠️ `this.accent` 存的是 **id**（可能是 'system'），**不能直接当颜色用**。
 *   P4 多语言：本页原来有 20 多处裸中文（统计格标签、关于卡三行、重置提示…），
 *      在 10 种非中英语言下仍是中文。现在全部走 `this.t(zh, en)`，字典缺项退英文。
 *      ⚠️ `@Builder` 的参数会被 ArkUI 记忆化 ⇒ **只传字面量 (zh, en)，在 Builder 内部算**；
 *      传算好的字符串时，换语言 Builder 不重建（本页踩过）。
 *
 * 拾海 2026-10-10（2026-10-13 修 P4/P5）
 *
 * ⚠️ 重置进度为何不走 ProgressStore.persist(0,0,0)：
 *    ① persist() 在 ProgressStore 里是 private ⇒ 跨文件调用 TS2341，编译不过；
 *    ② 它只写 xp/totalSolved/superStreak/bestStreak，清不掉 favorites/recent/totalPlays/perGame*。
 *    ⇒ 这里改成：先把 AppStorage 的进度键全写回初始值，再用 preferences 公共 API 把
 *      'onemore_progress' 整库 clear（库名与 ProgressStore / StatsCardAbility 一致，本工程已有先例），
 *      最后把「深色模式」这个外观偏好写回 —— 重置的是进度，不该顺手改外观。
 */

import { ShapeStyle } from '../core/ShapeStyle';
import { HomeLayout } from '../core/HomeLayout';
import { IconForm } from '../core/IconForm';
import { RotateBgLayer } from './RotateBgLayer';
import { LengthMetrics } from '@kit.ArkUI';
import { TG } from '../core/GameI18n';
import { Sound } from '../core/Sound';
import { Ambient } from '../core/Ambient';
import { Commentary, CommResult } from '../core/Commentary';
import { Bp } from '../core/Bp';
// ★★★ 2026-11-09：**AI 诊断卡**读 `LocalLLM.stat`（纯静态、零副作用；读它不会触发模型加载）
import { LocalLLM } from '../core/LocalLLM';
import { router } from '@kit.ArkUI';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Accent, AccentOption } from '../core/Design';
import { BUILD_TAG, GAMES } from '../core/GameRegistry';
import { ProgressStore } from '../core/ProgressStore';
import { PeriodicTasks, PeriodicTaskStatus, PeriodicRewardArt, PERIODIC_COLLECTIBLES } from '../core/PeriodicTasks';
import { Skin, SkinDef, SkinArt, SkinThumb } from '../core/Skin';
// ★★★ 2026-10-23 路线 E：游玩记录导出
import { GameLog } from '../core/GameLog';
import { Haptics } from '../core/Haptics';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { GameDiff } from '../core/GameDiff';
import { findGame, displayName } from '../core/GameRegistry';
import { I18n, L, LANGS, LangInfo, TN, Digits } from '../core/I18n';
import { IconSize } from './Common';
import { UiModeMgr } from '../core/UiMode';
import { ViewTune, TuneOption } from '../core/ViewTune';
import { About } from '../core/About';
import { pasteboard } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { Tv } from '../core/Tv';

/** 进度库名 —— 与 ProgressStore 的 STORE_NAME、StatsCardAbility 的 STORE 同一个库 */
const STORE_NAME: string = 'onemore_progress';
/**
 * ★ 2026-11-09（AI 诊断卡）**标签列固定宽**（vp）。
 *   判据 1829：诊断卡的每一行都是「固定宽标签 + 值」——
 *   标签给死宽度并 `.flexShrink(0)`，值用 `layoutWeight(1)` 吃掉剩余，
 *   这样长 `reason`（`chat-failed` / `no-syscap`）只会走省略号，不会把标签挤成两行或把行压扁。
 *   100vp 是按最长的中文标签「规则版已启用」（6 字 × FontSize.xs 13）估的，留了余量。
 */
/** 版本号 —— 与 AppScope/app.json5 的 versionName 保持一致 */
// ★ 2026-10-13：版本号**单一真相源**在 `core/About.ets` 的 `About.VERSION`
//   原来这里又硬编码了一份 ⇒ 改一处忘另一处就会不同步（我今天正好发现两处都是 1.0.0）
const APP_VERSION: string = About.VERSION;
/** 主题色候选：12 档（跟随系统 ＋ 靛蓝 ＋ 彩虹 7 档 ＋ 品红/天蓝/石墨）—— 真相源在 Design.Accent */
const ACCENTS: AccentOption[] = Accent.options;
/** 毫秒 → 分钟 */
const MS_PER_MIN: number = 60000;
/** 选中色块的放大倍率 */
const PICK_SCALE: number = 1.1;
/** 首屏进场延迟 */
const ENTER_DELAY: number = 30;
/**
 * ★ 2026-11-26（i18n 审计）：难度名原来是**模块级** `TG(...)` —— 模块只加载一次，
 *   切语言后这里永远是加载时那种语言。现在只存中文 key，渲染时再取词（下方 `TG(DIFF_KEYS[d])`）。
 */
const DIFF_KEYS: string[] = ['简单', '普通', '困难'];

/**
 * 开关行
 *
 * ★ 只放**字面量** (zh, en)，文案在 Builder 内部才算 ——
 *   `@Builder` 的参数会被 ArkUI 记忆化，传算好的字符串时换语言不重建（本页踩过）。
 */
interface SwitchCfg {
  icon: string;
  zh: string;
  en: string;
  subZh: string;
  subEn: string;
  on: boolean;
  storeKey: string;
}
/** ★ RC765/RC767：背景图主题选项（本地时段 / 四季风物 / 语言文化 / 经典轮换） */
interface BgModeCfg {
  id: string;
  zh: string;
  en: string;
}
const BG_MODES: BgModeCfg[] = [
  { id: 'time', zh: '本地时段', en: 'Local time' },
  { id: 'season', zh: '四季风物', en: 'Four seasons' },
  { id: 'lang', zh: '语言文化', en: 'Language & culture' },
  { id: 'classic', zh: '经典轮换', en: 'Classic rotation' }
];
/** ★ RC766：界面形状选项（四档轮廓，设置页带 22vp 预览方块） */
interface ShapeCfg {
  id: string;
  zh: string;
  en: string;
}
const SHAPE_MODE_OPTS: ShapeCfg[] = [
  { id: 'classic', zh: '经典圆角', en: 'Classic rounded' },
  { id: 'sharp', zh: '硬朗直角', en: 'Sharp square' },
  { id: 'pill', zh: '胶囊圆润', en: 'Pill & round' },
  { id: 'seal', zh: '方印雅致', en: 'Seal square' }
];

/** ★ RC770：首页布局选项（竖列 / 横列 / 蜂窝 / 陀螺仪；设置页带 22vp 排布示意预览） */
interface LayoutCfg {
  id: string;
  zh: string;
  en: string;
}
const LAYOUT_OPTS: LayoutCfg[] = [
  { id: 'list', zh: '竖列', en: 'Vertical' },
  { id: 'lanes', zh: '横列', en: 'Horizontal' },
  { id: 'honeycomb', zh: '蜂窝', en: 'Honeycomb' },
  { id: 'gravity', zh: '陀螺仪', en: 'Gyroscope' },
  { id: 'planet', zh: '星球', en: 'Planet' }
];

/** ★ RC770：图标形态选项（跟随界面形状 + 四档轮廓 + 果冻 Q 弹；在全部首页布局下生效） */
const ICON_FORM_OPTS: ShapeCfg[] = [
  { id: 'follow', zh: '跟随界面形状', en: 'Follow interface' },
  { id: 'classic', zh: '经典圆角', en: 'Classic rounded' },
  { id: 'sharp', zh: '硬朗直角', en: 'Sharp square' },
  { id: 'pill', zh: '胶囊圆润', en: 'Pill & round' },
  { id: 'seal', zh: '方印雅致', en: 'Seal square' },
  { id: 'jelly', zh: '果冻 Q 弹', en: 'Jelly bounce' }
];

/** 统计格（同上：字面量进，内部算；数字也只在 Builder 内部拼） */
interface StatCfg {
  icon: string;
  zh: string;
  en: string;
  /** 数值种类：level / games / kinds —— 文案在 Builder 内部拼，别在调用点算 */
  kind: string;
  num: number;
}

/** 可点行（带 › 箭头）；同上：字面量进，内部算 */
interface NavCfg {
  icon: string;
  zh: string;
  en: string;
  subZh: string;
  subEn: string;
  danger: boolean;
  tap: () => void;
}

/** 三行说明（同上：字面量进，内部算） */
interface InfoCfg {
  icon: string;
  zh: string;
  en: string;
  subZh: string;
  subEn: string;
}

/** 隐私政策页参数 */
interface GuideParams {
  kind: string;
}

@Component
export struct SettingsTab {
  /** 设置页图标（豆包生图）：已知 emoji → 位图，未命中兜底奖牌（界面不再出现 emoji） */
  private setArt(icon: string): Resource {
    if (icon.indexOf('🔊') >= 0) { return $r('app.media.ui_speaker'); }
    if (icon.indexOf('🎵') >= 0) { return $r('app.media.ui_note'); }
    if (icon.indexOf('💡') >= 0) { return $r('app.media.ui_bulb'); }
    if (icon.indexOf('📤') >= 0) { return $r('app.media.ui_upload'); }
    if (icon.indexOf('🧹') >= 0) { return $r('app.media.ui_broom'); }
    if (icon.indexOf('📄') >= 0) { return $r('app.media.ui_mail'); }
    if (icon.indexOf('🤖') >= 0) { return $r('app.media.ui_robot'); }
    if (icon.indexOf('🌏') >= 0 || icon.indexOf('🌐') >= 0) { return $r('app.media.ui_globe'); }
    if (icon.indexOf('🎨') >= 0) { return $r('app.media.ui_palette'); }
    if (icon.indexOf('✉') >= 0) { return $r('app.media.ui_mail'); }
    if (icon.indexOf('🎲') >= 0) { return $r('app.media.ui_dice'); }
    if (icon.indexOf('📶') >= 0) { return $r('app.media.ui_globe'); }
    if (icon.indexOf('🔍') >= 0) { return $r('app.media.ui_search'); }
    if (icon.indexOf('🔒') >= 0) { return $r('app.media.ui_lock'); }
    if (icon.indexOf('🎮') >= 0) { return $r('app.media.ui_gamepad'); }
    if (icon.indexOf('🏆') >= 0 || icon.indexOf('🎖') >= 0) { return $r('app.media.ui_trophy'); }
    if (icon.indexOf('🌙') >= 0) { return $r('app.media.ui_moon'); }
    if (icon.indexOf('☀') >= 0) { return $r('app.media.ui_sun'); }
    if (icon.indexOf('🔄') >= 0) { return $r('app.media.ui_restart'); }
    if (icon.indexOf('🔠') >= 0) { return $r('app.media.ui_display'); }
    if (icon.indexOf('🌡') >= 0) { return $r('app.media.ui_thermo'); }
    if (icon.indexOf('📖') >= 0) { return $r('app.media.ui_book'); }
    if (icon.indexOf('🖼') >= 0) { return $r('app.media.ui_picture'); }
    if (icon.indexOf('🧩') >= 0) { return $r('app.media.ui_layout'); }
    if (icon.indexOf('🍮') >= 0) { return $r('app.media.ui_jelly'); }
    if (icon.indexOf('⬜') >= 0) { return $r('app.media.ui_shape'); }
    return $r('app.media.ui_medal');
  }

  /** 语言旗帜（豆包生图）：code → 位图，避免界面出现区域指示符 emoji */
  private flagArt(code: string): Resource {
    if (code === 'zh-Hant') { return $r('app.media.fl_hk'); }
    if (code === 'zh') { return $r('app.media.fl_cn'); }
    if (code === 'en') { return $r('app.media.fl_gb'); }
    if (code === 'ja') { return $r('app.media.fl_jp'); }
    if (code === 'ko') { return $r('app.media.fl_kr'); }
    if (code === 'es') { return $r('app.media.fl_es'); }
    if (code === 'fr') { return $r('app.media.fl_fr'); }
    if (code === 'de') { return $r('app.media.fl_de'); }
    if (code === 'pt') { return $r('app.media.fl_pt'); }
    if (code === 'ru') { return $r('app.media.fl_ru'); }
    if (code === 'it') { return $r('app.media.fl_it'); }
    if (code === 'ar') { return $r('app.media.fl_sa'); }
    if (code === 'tr') { return $r('app.media.fl_tr'); }
    if (code === 'vi') { return $r('app.media.fl_vn'); }
    if (code === 'id') { return $r('app.media.fl_id'); }
    if (code === 'hi') { return $r('app.media.fl_in'); }
    if (code === 'nl') { return $r('app.media.fl_nl'); }
    if (code === 'pl') { return $r('app.media.fl_pl'); }
    if (code === 'uk') { return $r('app.media.fl_ua'); }
    if (code === 'sv') { return $r('app.media.fl_se'); }
    if (code === 'da') { return $r('app.media.fl_dk'); }
    if (code === 'nb') { return $r('app.media.fl_no'); }
    if (code === 'ms') { return $r('app.media.fl_my'); }
    if (code === 'el') { return $r('app.media.fl_gr'); }
    if (code === 'fi') { return $r('app.media.fl_fi'); }
    if (code === 'cs') { return $r('app.media.fl_cs'); }
    if (code === 'ro') { return $r('app.media.fl_ro'); }
    if (code === 'fil') { return $r('app.media.fl_ph'); }
    if (code === 'fa') { return $r('app.media.fl_ir'); }
    if (code === 'ur') { return $r('app.media.fl_pk'); }
    if (code === 'he') { return $r('app.media.fl_il'); }
    if (code === 'mr') { return $r('app.media.fl_in'); }
    return $r('app.media.fl_gb');
  }

  @StorageProp('skin') private skinRev: string = 'classic';
  @State renderRev: number = 0;
  /** RC686：周首日设置写入账本后刷新选中态；有效值/待生效值都从PeriodicTasks读取。 */
  @State private weekRev: number = 0;
  @StorageProp('xp') private xpValue: number = 0;
  @StorageProp('periodicEquippedTitle') private equippedTitle: string = '';
  /** RC705：新收藏入账时 ProgressStore 递增此版本；与 weekRev 共同作为只读收藏柜的重绘观察源。 */
  @StorageProp('periodicCollectiblesRev') private collectiblesRev: number = 0;
  /** RC691：仅本次界面的周期筛选，默认全部；不落盘、不改任务状态或账本。 */
  @State private taskFilter: string = 'all';
  private taskFilterOpts: string[] = ['all', 'daily', 'weekly', 'monthly', 'yearly'];
  private weekOpts: number[] = [1, 2, 3, 4, 5, 6, 0];
  // ── 外观 / 偏好（AppStorage 响应式）──
  @StorageProp('themeDark') dark: boolean = false;
  /**
   * ★ 当前主题色 —— 存的是 **id**（'system' 或 '#RRGGBB'），不是颜色！
   *   要画颜色一律用 `this.accentColor()`（'system' 会被解析成系统品牌色）。
   *   这个 @StorageProp 也是本页"选色立刻重绘"的观察源。
   */
  @StorageProp('accent') accent: string = Palette.primary;
  // ★★★ 2026-10-19 自查 A1：这里会被【赋值】（点按切换模式时 this.uiMode = m）
  //   @StorageProp 是【单向】（AppStorage → 组件），本地赋值不回写、下次同步还会被覆盖
  //   ⇒ 改成 @StorageLink（双向）—— 这才是"既读又写"的正确装饰器
  @StorageLink('uiMode') uiMode: string = 'normal';   // 界面模式（大字/紧凑），双向
  /** ★ RC763：显示大小 / 屏幕色温（AppStorage 响应式；选项 id 默认 'system'） */
  @StorageProp('displaySize') private displaySize: string = 'system';
  @StorageProp('colorTemp') private colorTemp: string = 'system';
  @StorageProp('paperMode') private paperMode: string = 'default';
  /** ★ RC764：背景图轮换开关（EntryAbility 首帧前恢复，setPref 写盘） */
  @StorageProp('bgRotateOn') private bgRotateOn: boolean = true;
  /** ★ RC765/RC767：背景切换方式（time 本地时段 / season 四季风物 / lang 语言文化 / classic 经典轮换；EntryAbility 首帧前恢复） */
  @StorageProp('bgMode') private bgMode: string = 'time';
  /** ★ RC766：界面形状（EntryAbility 首帧前恢复；pickShape 落盘并递增 shapeRev 触发重绘） */
  @StorageProp('shapeStyle') private shapeStyle: string = 'classic';
  /** ★ RC770：首页布局 / 图标形态（pick* 落盘并递增 layoutRev / iconRev 触发首页重绘） */
  @StorageProp('homeLayout') private homeLayout: string = 'list';
  @StorageProp('iconForm') private iconForm: string = 'follow';
  @StorageProp('shapeRev') private shapeRev: number = 0;
  /** ★ RC763：显示大小滑块拖动中的刻度（-1 = 未拖动，取已保存值）；松手才提交 */
  @State private sizeDragIdx: number = -1;
  private sizeRampW: number = 0;
  /** 滑块手势方向判定：0=未定 1=横向拖动（调大小） 2=纵向滚动（让给页面） */
  private sizeTouchDir: number = 0;
  private sizeTouchX: number = 0;
  private sizeTouchY: number = 0;
  private scroller: Scroller = new Scroller();

  /**
   * ★★★ 2026-11-09（AI 诊断卡）**诊断快照**。
   *
   *   `LocalLLM.stat` 是**普通静态对象**（不是 `@State` / AppStorage）⇒ 它变了界面**不会自己重建**
   *   （判据 1824：看实现 —— `LocalLLM.ets:46` 就是个 static 字段，全项目没有任何观察源）。
   *   ⇒ 这里存一份 `@State` 快照：**页面打开时**（`aboutToAppear`）刷一次、**点卡片**再刷一次。
   *   ⚠️ 真正的实时刷新要把 stat 写进 AppStorage 再 `@StorageProp` 订阅 ——
   *      那要动 `core/LocalLLM.ets` 的 4 个写入点，本轮**没做**（记在报告「后续」里）。
   */
  /** 模型是否 ready（失败态要显示「装好系统模型后，点这里重试」那行） */
  /** ★★★ 2026-11-07 交互死角：智慧屏/键盘焦点环（判据：可点组件必须有 focusable） */
  @State private tvFocus: string = '';
  @State private copyHint: string = '';   // 「已复制 ✓」提示
  /** 标星卡片的提示（打开 GitHub 失败时显示可复制的地址） */
  @State private starHint: string = '';
  @StorageProp('themeMode') mode: string = 'system';
  @StorageProp('lang') lang: string = 'zh';

  /**
   * ★ 2026-11-08 RTL 判据 —— `const observed` 是**渲染依赖声明，别删**。
   *   为什么不用裸 `I18n.isRTL()`：`I18n.current()` 返回 `I18n.cached` 静态字段，
   *   ArkUI 看不到依赖 ⇒ 切语言后箭头/方向不会重算。摸一下 @StorageProp 才有依赖。
   *   （同类坑见 Common.ets 的 taglineText()/gameTitle()）
   */
  private rtl(): boolean {
    const observed: string = this.lang;   // ← 依赖声明，别删
    return I18n.isRTL();
  }
  @StorageProp('soundOn') soundOn: boolean = true;
  @StorageProp('bgmOn') bgmOn: boolean = false;
  @State aiNote: string = '';
  @StorageProp('hapticsOn') hapticsOn: boolean = true;
  @StorageProp('keepAwake') keepAwake: boolean = true;

  // ── 进度摘要（用 @StorageProp 才跟着数据变）──
  @StorageProp('level') level: number = 1;
  @StorageProp('totalSolved') totalSolved: number = 0;
  @StorageProp('favorites') favRaw: string = '';
  @StorageProp('perGamePlays') perGamePlaysRaw: string = '{}';
  @StorageProp('totalPlays') totalPlays: number = 0;
  @StorageProp('totalMs') totalMs: number = 0;

  // ── 本地 UI 状态 ──
  @State private confirming: boolean = false;
  @State private note: string = '';
  @State private noteOk: boolean = true;
  @State private entered: boolean = false;

  aboutToAppear(): void {
    // ★ RC763：显示大小 / 阅读模式变更会触发整树重建；恢复重建前的滚动位置，避免松手后被弹回页顶
    if (ViewTune.keepSettingsY >= 0) {
      const restoreY: number = ViewTune.keepSettingsY;
      ViewTune.keepSettingsY = -1;
      setTimeout(() => {
        try {
          this.scroller.scrollTo({ xOffset: 0, yOffset: restoreY });
        } catch (e) {
          // 忽略：恢复失败最多回到顶部
        }
      }, 160);
    }
    // ★ 2026-11-09（AppStorage 终解）：不再"打开设置页抄快照" —— `@StorageProp` 自动响应
    setTimeout(() => {
      animateTo({ duration: Motion.base, curve: Motion.spring() }, () => {
        this.entered = true;
      });
    }, ENTER_DELAY);
  }

  // ★ 性能：theme() 一次渲染被调 35+ 次 ⇒ 按 dark 记忆化
  private themeCache: Theme | null = null;
  private themeCacheDark: boolean = false;

  private t(zh: string, en: string): string {
    const observed: string = this.lang;
    return L(zh, en);   // ★ 走字典，支持 12 语言（含繁体转换）
  }

  /** RC686：复用已有全18语星期键。 */
  private weekKey(day: number): string {
    if (day === 1) { return '周一'; }
    if (day === 2) { return '周二'; }
    if (day === 3) { return '周三'; }
    if (day === 4) { return '周四'; }
    if (day === 5) { return '周五'; }
    if (day === 6) { return '周六'; }
    return '周日';
  }

  /** 胶囊高亮：有待生效选择时高亮它，否则高亮当前有效值；@State weekRev触发重绘。 */
  private periodicPickedDay(): number {
    const observed: number = this.weekRev;
    const pending: number = PeriodicTasks.pendingWeekStart();
    return observed >= 0 && pending >= 0 ? pending : PeriodicTasks.weekStart();
  }

  private periodicDayStatus(): string {
    const observed: number = this.weekRev;
    const effective: number = PeriodicTasks.weekStart();
    const pending: number = PeriodicTasks.pendingWeekStart();
    const nowText: string = TG(this.weekKey(effective));
    if (observed >= 0 && pending >= 0) {
      return nowText + ' → ' + TG(this.weekKey(pending));
    }
    return nowText;
  }

  private pickWeekStart(day: number): void {
    Haptics.tap();
    PeriodicTasks.requestWeekStart(day, Date.now());
    this.weekRev = this.weekRev + 1;
  }

  private periodicFilterLabel(kind: string): string {
    if (kind === 'all') { return TG('全部'); }
    if (kind === 'daily') { return TG('每日'); }
    if (kind === 'weekly') { return TG('每周'); }
    if (kind === 'monthly') { return TG('每月'); }
    if (kind === 'yearly') { return TG('每年'); }
    return kind;
  }

  /** RC691：全部12条真实周期任务按每日/每周/每月/每年筛选显示；钱包、receipt与领取逻辑不随筛选改变。 */
  private periodicVisibleList(): PeriodicTaskStatus[] {
    const observed: number = this.weekRev;
    const selected: string = this.taskFilter;
    const all: PeriodicTaskStatus[] = PeriodicTasks.status(Date.now());
    if (observed >= 0) {
      if (selected === 'all') {
        return all;
      }
      const out: PeriodicTaskStatus[] = [];
      for (let i = 0; i < all.length; i++) {
        if (all[i].kind === selected) {
          out.push(all[i]);
        }
      }
      return out;
    }
    return [];
  }

  private periodicTaskTitle(id: string): string {
    if (id === 'daily_play_1') { return '今天玩一局'; }
    if (id === 'daily_solved_1') { return '今天通关一局'; }
    if (id === 'weekly_active_5') { return '本周活跃5天'; }
    if (id === 'weekly_distinct_4') { return '本周体验4款游戏'; }
    if (id === 'weekly_solved_10') { return '本周通关10局'; }
    if (id === 'monthly_minutes_120') { return '本月游玩120分钟'; }
    if (id === 'monthly_distinct_6') { return '本月体验6款游戏'; }
    if (id === 'monthly_solved_20') { return '本月通关20局'; }
    if (id === 'yearly_active_60') { return '今年活跃60天'; }
    if (id === 'yearly_minutes_1200') { return '今年游玩1200分钟'; }
    if (id === 'yearly_solved_120') { return '今年通关120局'; }
    if (id === 'yearly_active_30') { return '今年活跃30天'; }
    return id;
  }

  private periodicRewardName(reward: string): string {
    if (reward === 'badge:steady_week') { return TG('坚持徽章'); }
    if (reward === 'badge:monthly_focus') { return TG('专注徽章'); }
    if (reward === 'badge:year_star') { return TG('年度之星'); }
    if (reward === 'decor:sprout_pot') { return TG('嫩芽盆栽'); }
    if (reward === 'decor:year_lantern') { return TG('岁末灯笼'); }
    if (reward === 'title:curious') { return TG('好奇探索者'); }
    if (reward === 'title:persistent') { return TG('持之以恒'); }
    return reward;
  }

  private periodicRewardLabel(task: PeriodicTaskStatus): string {
    if (task.reward.startsWith('xp:')) {
      return '+' + task.reward.substring(3) + ' XP';
    }
    return this.periodicRewardName(task.reward);
  }

  /** RC705：收藏柜只读取永久回执投影（固定目录顺序、去重）；weekRev/collectiblesRev 仅用于触发重绘。 */
  private periodicOwnedList(): string[] {
    const observedWeek: number = this.weekRev;
    const observedCollectibles: number = this.collectiblesRev;
    if (observedWeek >= 0 && observedCollectibles >= 0) {
      return PeriodicTasks.ownedCollectibles();
    }
    return [];
  }

  /**
   * RC706：进度“已拥有 / 总数”在阿拉伯语RTL段落里曾被双向算法重排成 7 / 1。
   * 用Unicode LRI…PDI方向隔离固定这段纯数字进度按LTR显示；读屏文本仍使用上面的普通数字语义。
   */
  private periodicOwnedCountText(): string {
    return '\u2066' + String(this.periodicOwnedList().length) + ' / ' + String(PERIODIC_COLLECTIBLES.length) + '\u2069';
  }

  /** 已拥有称号若正在佩戴显示“佩戴中”；其它已领取收藏与未佩戴称号显示“已领取”，复用既有18语词条。 */
  private periodicCollectionCaption(reward: string): string {
    if (this.isPeriodicTitle(reward) && this.equippedTitle === reward) {
      return TG('佩戴中');
    }
    return TG('已领取');
  }

  private isPeriodicTitle(reward: string): boolean {
    return reward === 'title:curious' || reward === 'title:persistent';
  }

  private periodicActionLabel(task: PeriodicTaskStatus): string {
    if (!task.claimed) {
      return task.completed ? TG('领取') : TG('进行中');
    }
    if (this.isPeriodicTitle(task.reward)) {
      return this.equippedTitle === task.reward ? TG('佩戴中') : TG('佩戴');
    }
    return TG('已领取');
  }

  private periodicActionEnabled(task: PeriodicTaskStatus): boolean {
    if (!task.completed) {
      return false;
    }
    if (!task.claimed) {
      return task.claimable;
    }
    return this.isPeriodicTitle(task.reward) && this.equippedTitle !== task.reward;
  }

  private claimPeriodicTask(task: PeriodicTaskStatus): void {
    if (!this.periodicActionEnabled(task)) {
      return;
    }
    Haptics.tap();
    if (task.claimed) {
      ProgressStore.equipPeriodicTitle(task.reward);
    } else if (task.reward.startsWith('xp:')) {
      ProgressStore.claimPeriodicXp(task.taskId, Date.now());
    } else {
      ProgressStore.claimPeriodicCollectible(task.taskId, Date.now());
    }
    this.weekRev = this.weekRev + 1;
  }

  /**
   * 当前主题色（可直接当颜色用）
   *
   * ★ 读一次 `this.accent` 就是"依赖声明" —— 选了新色本页立刻重绘；
   *   而 `Accent.color()` 负责把 'system' 解析成系统品牌色。
   */
  private accentColor(): string {
    const observed: string = this.accent;
    return Accent.color(this.accent);
  }

  /** 这个 id 是不是当前选中的主题色 */
  private isAccent(id: string): boolean {
    return this.accent === id;
  }

  private theme(): Theme {
    // RC699真机抓到：只让新材质Builder读skinRev时，大图/选中环会变而全页background/ink仍是旧皮肤。
    // theme()贯穿本页112+处颜色/底色绑定；这里读同一@StorageProp('skin')，换肤即整页重绘，无需切页或重启。
    const observedSkin: string = this.skinRev;   // ← 响应式依赖声明，勿删
    // ★ RC766：界面形状依赖声明 —— theme() 贯穿 build，读取 shapeRev 后切形状即时重绘（Radius.* 已由 ShapeStyle 改写）
    const observedShape: number = this.shapeRev;
    if (this.themeCache === null || this.themeCacheDark !== this.dark) {
      this.themeCache = this.dark ? Theme.dark() : Theme.light();
      this.themeCacheDark = this.dark;
    }
    return this.themeCache;
  }

  /** 玩过的款数：从 perGamePlays 的 JSON 里数键（读 @StorageProp 才能响应变化） */
  private playedKinds(): number {
    try {
      const m: Record<string, number> = JSON.parse(this.perGamePlaysRaw) as Record<string, number>;
      return Object.keys(m).length;
    } catch (e) {
      return 0;
    }
  }

  /** 收藏数 */
  private favCount(): number {
    return this.favRaw.length === 0 ? 0 : this.favRaw.split(',').length;
  }

  /** 累计游玩分钟 */
  private playedMinutes(): number {
    return Math.round(this.totalMs / MS_PER_MIN);
  }

  /** 存一项开关偏好：深色模式走 ProgressStore（落盘），其余四项只存 AppStorage */
  private previewAi(): void {
    this.aiNote = L('生成中…', 'Generating…');
    const r: CommResult = {
      gameId: 'tidal_four', score: 1785, best: 1722, solved: true,
      durationMs: 48600, levelReached: 10
    };
    Commentary.generate(r, (s: string) => { this.aiNote = s; }).then((s: string) => {
      if (s.length > 0) { this.aiNote = s; }
    }).catch(() => {
      this.aiNote = Commentary.fallback(r);
    });
  }

  private setPref(storeKey: string, v: boolean): void {
    if (storeKey === 'themeDark') {
      ProgressStore.setThemeDark(v);
    } else if (storeKey === 'bgmOn') {
      ProgressStore.setBgm(v);
    } else if (storeKey === 'bgRotateOn') {
      AppStorage.setOrCreate('bgRotateOn', v);
      ProgressStore.saveBgRotate(v);
    } else {
      AppStorage.setOrCreate(storeKey, v);
    }
  }

  /**
   * 导出游玩记录（路线 E）
   * 写给谁：路线 B/C 的训练脚本读这个 JSON；他自己也能看
   * 失败怎么办：note 里说清楚，不弹窗、不打断
   */
  private doExport(): void {
    hilog.info(0x0000, 'GameLog', 'doExport ENTER, count=%{public}d', GameLog.count());
    Haptics.tap();
    const n: number = GameLog.count();
    hilog.info(0x0000, 'GameLog', 'doExport count=%{public}d ready-check', n);
    if (n === 0) {
      this.noteOk = false;
      this.note = TG('还没有游玩记录 —— 先玩几局再来导出');
      return;
    }
    hilog.info(0x0000, 'GameLog', 'doExport: calling writeExport');
    const path: string = GameLog.writeExport();
    hilog.info(0x0000, 'GameLog', 'doExport: writeExport returned len=%{public}d', path.length);
    if (path.length === 0) {
      this.noteOk = false;
      this.note = this.t('导出失败 —— 请再试一次', 'Export failed — please try again');
      return;
    }
    this.noteOk = true;
    // ★ 不带数字：i18n 是拿【中文原文当 key】查 EXTRA 的，
    //   一拼接就查不到 ⇒ 10 种语言全退成英文（这是 App 里踩过很多次的坑）
    //   局数放日志里：
    this.note = this.t('游玩记录已导出，文件在手机上',
      'Play log exported and saved on this device');
    hilog.info(0x0000, 'GameLog', 'doExport: note set len=%{public}d text=%{public}s', this.note.length, this.note);
  }

  private askReset(): void {
    this.confirming = true;
    this.note = '';
  }

  /**
   * ★★★ 2026-10-29（项目 F 顺手）：**GitHub 标星方块**
   *
   * 奥森：「在应用里加一个『在 GitHub 上标星』的方块，点击后跳到对应的标星页面」
   *
   * 设计考虑：
   *   · 放在设置页「关于」区的最下面 —— 愿意往下翻到这儿的人，才是真的喜欢
   *   · **不显示 star 数**：那要联网拉 API，与「离线可玩 / 不采集」冲突
   *   · 不用 WebView，走系统浏览器（和隐私政策一致的做法）
   *   · 打开失败时给一句可复制的地址，不让用户卡住
   */
  @Builder
  starCard() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Image($r('app.media.ui_star')).width(IconSize.of(FontSize.lg)).height(IconSize.of(FontSize.lg)).objectFit(ImageFit.Contain)
          .accessibilityLevel('no')
        Column({ space: 2 }) {
          Text(this.t('在 GitHub 上标星', 'Star it on GitHub'))
            .fontSize(FontSize.sm).fontColor(Skin.inkColor(this.theme().ink)).fontWeight(FontWeight.Medium)
          Text(this.t('喜欢的话给它一颗星 · 开源、无广告、不采集',
                      'Enjoying it? Give it a star · open source, no ads, no tracking'))
            .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('↗').fontSize(FontSize.sm).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
          .accessibilityLevel('no')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.starHint.length > 0) {
        Text(this.starHint)
          .fontSize(FontSize.xxs).fontColor(Palette.rose)
          .width('100%')
          .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }
    .width('100%')
    .padding(Space.md)
    .backgroundColor(Skin.altBg(this.theme().surfaceAlt))
    .borderRadius(Radius.lg)
    .margin({ top: Space.sm })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'S314'; })
    .onBlur(() => { if (this.tvFocus === 'S314') { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'S314'))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      Haptics.tap();
      this.openStar();
     }); })
    .accessibilityGroup(true)
    .accessibilityText(this.t('在 GitHub 上标星', 'Star it on GitHub'))
    .accessibilityLevel('yes')
    .onClick(() => {
      Haptics.tap();
      this.openStar();
    })
    .accessibilityText(this.t('在 GitHub 上标星', 'Star it on GitHub'))
  }

  /** 打开 GitHub 标星页（失败时给一句可复制的地址） */
  private openStar(): void {
    const url: string = About.GITHUB_STAR_URL;
    try {
      const ctx = getContext(this) as common.UIAbilityContext;
      ctx.startAbility({
        action: 'ohos.want.action.viewData',
        uri: url
      }).catch(() => {
        this.starHint = this.t('打不开链接，请手动访问：', 'Cannot open link. Please visit: ') + url;
        setTimeout(() => { this.starHint = ''; }, 6000);
      });
    } catch (e) {
      this.starHint = this.t('打不开链接，请手动访问：', 'Cannot open link. Please visit: ') + url;
      setTimeout(() => { this.starHint = ''; }, 6000);
    }
  }


  private openPrivacy(): void {
    const params: GuideParams = { kind: 'privacy' };
    router.pushUrl({ url: 'pages/GuidePage', params: params });
  }

  /**
   * 重置进度（二次确认后才会调到）。
   * ① 内存：进度键全部回初始值；② 磁盘：'onemore_progress' 整库清空；③ 外观偏好写回。
   */
  private doReset(): void {
    try {
      // ★ 统一走 ProgressStore.resetAll()：清 AppStorage + preferences 库 + 内存里的连胜 Map
      //   （逐键清会漏掉 streaks，重置后一玩旧连胜又被写回磁盘 —— feat-settings 抓到的坑）
      ProgressStore.resetAll();
      // ★ 2026-11-26（P1）：统计页的「近 7 天 / 今日得分 / 通关率」来自 GameLog，
      //   resetAll 只清 preferences ⇒ 必须同时清日志，否则重置后统计还是旧数字。
      try { GameLog.clear(); } catch (e) { }
      // ★ 2026-11-26（P2）：resetAll 已保留 themeMode（含「跟随系统」），这里再 setThemeDark
      //   会把 system 覆盖成固定 light/dark ⇒ 删掉。
      this.noteOk = true;
      this.note = this.t('已经清干净了：等级回到 1，通关和收藏都归零 ✅',
                         'All clear: level back to 1, clears and saves at zero ✅');
    } catch (e) {
      this.noteOk = false;
      this.note = this.t('重置没成功 —— 请再试一次，或到系统设置里清除应用数据 ↺',
                         'Reset failed — try again, or clear the app data in system settings ↺');
    }
    this.confirming = false;
  }

    /** 整句模板（读语言字段建立 ArkUI 依赖）—— 例：tn('{n} 局', '{n} games', 3) */
  private tn(zh: string, en: string, n: number, f1?: string, f2?: string, f5?: string): string {
    const observed: string = this.lang;
    return TN(zh, en, n, f1, f2, f5);   // ★ 复数透传（不传则退回旧行为）
  }

build() {
    Stack({ alignContent: Alignment.Top }) {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor(Skin.pageBg(this.theme().bg))
    RotateBgLayer()
    Scroll(this.scroller) {
      Column({ space: Space.sm }) {
        this.pageHeader()

        // ───────── 外观 ─────────
        this.sectionTitle('外观', 'Appearance')
        this.themeModePicker()
        this.langPicker()

        // 局域网对战入口
        Row({ space: Space.md }) {
          Image(this.setArt('📶')).width(26).height(26).objectFit(ImageFit.Contain)
            .accessibilityLevel('no')
          Column({ space: 2 }) {
            Text(this.t('局域网对战', 'LAN Play')).fontSize(FontSize.sm)
              .fontWeight(FontWeight.Bold).fontColor(Skin.inkColor(this.theme().ink))
            Text(this.t('同一 Wi-Fi 下两台设备直接对局，没有服务器',
                        'Two devices on the same Wi-Fi. No server.'))
              .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
          }
          .alignItems(HorizontalAlign.Start).layoutWeight(1)
          Text(this.rtl() ? '‹' : '›').fontSize(FontSize.lg).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .accessibilityLevel('no')
        }
        .width('100%').height(64).padding(Space.md)   // ★ 判据 1757 试修：显式高度，防嵌套 Column 塌陷
        .backgroundColor(Skin.surfaceBg(this.theme().surface)).borderRadius(Radius.md).shadow(Shadow.card)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'S400'; })
        .onBlur(() => { if (this.tvFocus === 'S400') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'S400'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
          Haptics.tap();
          router.pushUrl({ url: 'pages/LanLobby' });
         }); })
        .accessibilityGroup(true)
        .accessibilityText(this.t('局域网对战', 'LAN Play'))
        .accessibilityLevel('yes')
        .onClick(() => {
          Haptics.tap();
          router.pushUrl({ url: 'pages/LanLobby' });
        })
        this.accentPicker()
        this.skinPicker()
        this.uiModePicker()
        this.displaySizePicker()
        this.colorTempPicker()
        this.paperPicker()
        this.switchRow({
          icon: '🎨', zh: '背景图轮换', en: 'Background rotation',
          subZh: '每次打开换一张原创水彩背景', subEn: 'A new original watercolor background each launch',
          on: this.bgRotateOn, storeKey: 'bgRotateOn'
        })
        this.bgModePicker()
        this.shapePicker()
        this.homeLayoutPicker()
        this.iconFormPicker()
        this.periodicWeekPicker()
        this.periodicXpTasks()
        this.diffSelfCheck()

        // ───────── 游戏偏好 ─────────
        this.sectionTitle('游戏偏好', 'Gameplay')
        this.switchRow({
          icon: '🔊', zh: '音效', en: 'Sound',
          subZh: '通关、失败、点按都有声音', subEn: 'Sounds on wins, losses and taps',
          on: this.soundOn, storeKey: 'soundOn'
        })
        this.switchRow({
          icon: '🎵', zh: '背景音乐', en: 'Background music',
          subZh: '沉浸的循环环境音乐（会占包体）', subEn: 'Looping ambient music (uses package space)',
          on: this.bgmOn, storeKey: 'bgmOn'
        })
        this.switchRow({
          icon: '📳', zh: '振动反馈', en: 'Haptics',
          subZh: '答对时轻轻震一下', subEn: 'A tiny buzz when you get it right',
          on: this.hapticsOn, storeKey: 'hapticsOn'
        })
        this.switchRow({
          icon: '💡', zh: '游戏时屏幕常亮', en: 'Keep screen awake',
          subZh: '玩的时候屏幕不会自己黑掉', subEn: 'Screen will not dim while you play',
          on: this.keepAwake, storeKey: 'keepAwake'
        })
        this.aiPreviewRow()

        // ───────── 数据 ─────────
        // ★★★ 2026-10-23 真机抓到的显示问题：
        //   提示语原来放在两个 navRow 之后 ⇒ 「重置进度」本身就贴着屏幕底边，
        //   提示语被顶到屏幕外 ⇒ 导出成功了但用户什么都看不到（截图确认过）
        //   ⇒ 移到 statCard 之前：分组顶部，永远在首屏
        if (this.note.length > 0) {
          Text(this.note)
            .fontSize(FontSize.xxs)
            .fontColor(this.noteOk ? Palette.emerald : Palette.warning)
            .width('100%')
            .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
            .margin({ left: Space.lg, right: Space.lg })
            .backgroundColor(Skin.altBg(this.theme().surfaceAlt))
            .borderRadius(Radius.sm)
        }
        this.sectionTitle(TG('数据'), 'Your data')
        this.statCard()

        if (this.confirming) {
          this.confirmPanel()
        } else {
          // ★★★ 2026-10-23 路线 E：导出游玩记录
          //   为什么放这里：它在「数据」分组，和重置进度是一对（一个拿走、一个清零）
          //   为什么导 JSON：路线 B/C 的训练脚本要读它；他自己也能看
          this.navRow({
            icon: '📤', zh: '导出游玩记录', en: 'Export play log',
            subZh: '把每局的用时与结果导出成 JSON，只存在本机',
            subEn: 'Export each game time and result as JSON, stored on this device only',
            danger: false, tap: () => {
              this.doExport();
            }
          })
          this.navRow({
            icon: '🧹', zh: '重置进度', en: 'Reset progress',
            subZh: '等级、通关记录、收藏和统计全部归零', subEn: 'Level, clears, saves and stats all go to zero',
            danger: true, tap: () => {
              this.askReset();
            }
          })
        }


        // ───────── 关于 ─────────
        this.sectionTitle('关于', 'About')
        this.aboutCard()
        this.navRow({
          icon: '📄', zh: TG('隐私政策'), en: 'Privacy policy',
          subZh: '这个应用不做什么，都写在这儿', subEn: 'What this app does not do, all written here',
          danger: false, tap: () => {
            this.openPrivacy();
          }
        })
        this.starCard()
        // ★ 2026-11-08：反馈卡（原来被误插在 `themeModePicker()` 里，见 feedbackCard 的注释）
        this.feedbackCard()
        // ★★★ 2026-11-09（code-hunter 建议 #2）**AI 诊断卡**（放在「关于」区最后一张）
        this.sectionTitle('AI 诊断', 'AI diagnostics')
        AiDiagCard()

        Text('One More · ' + this.tn('{n} 款小游戏，不用联网也能玩', '{n} mini games, playable offline', GAMES.length,
          '{n} мини-игра без интернета', '{n} мини-игры без интернета', '{n} мини-игр без интернета'))
          .fontSize(FontSize.xxs)
          .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
          .width('100%')
          .textAlign(TextAlign.Center)
          .margin({ top: Space.lg, bottom: Space.xxxl })
      }
      .width('100%')
      // ★★★ 2026-10-30：**写死 84 在矮屏上不够**（实测 960×540 下
      //   「界面模式」三个按钮仍被导航栏遮住下半部分 —— 差约 20vp）。
      //   ⇒ 改成按 **导航栏实际高度** 现算。
      //
      // ★★★ 2026-11-05（第 1324 轮）：**试过改成 `Space.xxl`(32)，已回滚**
      //   实验：108 → 32 vp，195 真机复测：**纯白 85% → 89%（反而升了）**
      //   ⇒ 白色的真因是「内容在最后一段就结束」，**不是 padding 太大**
      //   ⇒ 判据 847；原值保留（判据 792：它承担「不被页签栏贴住」的职责）
      .padding({ bottom: (Bp.isWatch() || Bp.tinyScreen() ? 36 : 60) + 48 })
      .opacity(this.entered ? 1 : 0)
      .translate({ y: this.entered ? 0 : 10 })
      .animation({ duration: Motion.slow, curve: Motion.spring() })
      // ★ 2026-11-08 实验 A（方案①）：把 direction 从 Scroll 挪到**里面的 Column**。
      //   ⚠️ SDK `common.d.ts:20248` 原文：The setting does not take effect in the **Column**
      //   component ⇒ 文档预期这条**无效**，保留它只为验证文档是否说谎。
      .direction(this.rtl() ? Direction.Rtl : Direction.Ltr)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
  }

  /** 页头 */
  @Builder
  pageHeader() {
    Column({ space: Space.xs }) {
      Text(this.t('设置', 'Settings'))
        .fontSize(FontSize.xxl)
        .fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkColor(this.theme().ink))
      Text(this.t('调成你顺手的样子，随时都能改', 'Make it yours — change anytime'))
        .fontSize(FontSize.xxs)
        .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding({ left: Space.lg, right: Space.lg, top: Space.xl, bottom: Space.xs })
  }

  /** 分组小标题（竖条用当前主题色） */
  @Builder
  /**
   * 小节标题
   *
   * ★ 必须收 (zh, en) 在内部算，**不能收算好的字符串** ——
   *   `@Builder` 的**参数会被 ArkUI 记忆化** ⇒ 传算好的串时，语言变了 Builder 也不重建
   *   （实测：切到日语后「外観/テーマ」变了，但「外观/数据/关于」这些走 Builder 的没变）
   */
  sectionTitle(zh: string, en: string) {
    Row({ space: Space.xs }) {
      Row()
        .width(Space.xs)
        .height(FontSize.md)
        .backgroundColor(this.accentColor())
        .borderRadius(Radius.full)
      Text(this.t(zh, en))
        .fontSize(FontSize.sm)
        .fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))
    }
    .width('100%')
    .padding({ left: Space.lg, right: Space.lg, top: Space.md })
  }


  /** 卡片行：emoji + 标题 + 副标题 + 开关 */
  /** AI 点评预览：优先系统本地模型，失败走规则模板 */
  @Builder
  aiPreviewRow() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Image(this.setArt('🤖')).width(26).height(26).objectFit(ImageFit.Contain)
          .accessibilityLevel('no')
        Column({ space: 2 }) {
          Text(L('AI 点评预览', 'AI commentary preview')).fontSize(FontSize.md).fontWeight(FontWeight.Medium)
            .fontColor(Skin.inkColor(this.theme().ink))
          Text(this.aiNote.length > 0 ? this.aiNote
            : L('点一下，用最近一次成绩试生成一句点评', 'Tap to generate a line from a sample result'))
            .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme().inkSoft))
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
        Text(L('试一句', 'Try')).fontSize(FontSize.xs).fontColor(this.accentColor())
          .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
          .borderRadius(Radius.full)
          .backgroundColor(this.theme().surfaceAlt)
          .onClick(() => { this.previewAi(); })
      }
      .width('100%')
    }
    .width('100%').padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  @Builder
  switchRow(cfg: SwitchCfg) {
    Row({ space: Space.md }) {
      Image(this.setArt(cfg.icon))
        .accessibilityLevel('no')
        .width(Space.xxl)
        .height(Space.xxl)
        .objectFit(ImageFit.Contain)

      Column({ space: Space.xs }) {
        Text(this.t(cfg.zh, cfg.en))
          .fontSize(FontSize.md)
          .fontWeight(FontWeight.Medium)
          .fontColor(Skin.inkColor(this.theme().ink))
        Text(this.t(cfg.subZh, cfg.subEn))
          .fontSize(FontSize.xxs)
          .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: cfg.on })
        // ★★★ 2026-11-03（第 1120 轮）**开关必须说清"是哪个设置、现在什么状态"**
        //   原来 Toggle 只有系统默认的「开关」两个字：
        //   读屏念「开关」，用户不知道是"声音"还是"震动"。
        //   ⇒ 标题 + 当前状态一次说完。
        //   ⚠️ 不用 accessibilityChecked：那是**手动覆盖**用的；
        //      这里的状态由 Toggle 自己驱动，写成常量会与真实状态不同步。
        .accessibilityText(this.t(cfg.zh, cfg.en) + this.t('：', ': ') +
          (cfg.on ? this.t('已开启', 'on') : this.t('已关闭', 'off')))
        .accessibilityLevel('yes')
        .selectedColor(this.accentColor())
        .onChange((v: boolean) => {
          // ★ 手感：开关拨动要有"咔哒"的确认感
          Haptics.tap();
          this.setPref(cfg.storeKey, v);
          // ★★★ 2026-10-29（项目 D ④）：**打开音效开关时立刻响一声**
          //   这是最直接的"试听"：用户拧开就能听见，不用等一局游戏
          //   · 只在「打开」时响（关掉还响就矛盾了）
          //   · 只对 soundOn 这一个开关生效（别的开关不乱响）
          if (cfg.storeKey === 'soundOn' && v) {
            Sound.tap();
          }
          if (cfg.storeKey === 'bgmOn') {
            Ambient.set(getContext(this) as common.UIAbilityContext, v);
          }
        })
    }
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  /** 主题色：6 个色块，选中的放大并打勾 */
  /** 外观三态：浅色 / 深色 / 跟随系统 */
  /** 语言：中文 / English */
  @Builder
  langPicker() {
    Column({ space: Space.sm }) {
      Row() {
        Image(this.setArt('🌏')).width(26).height(26).objectFit(ImageFit.Contain)
          .accessibilityLevel('no')
        Column({ space: 2 }) {
          Text(this.t('语言', 'Language')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
            .fontColor(Skin.inkColor(this.theme().ink))
          Text(this.t('切换后界面立刻变，游戏名也会跟着换', 'Switches instantly, game names too'))
            .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')

      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(LANGS, (l: LangInfo) => {
          this.langChip(l.code, l.native)
        }, (l: LangInfo) => l.code)
      }
      .width('100%')
    }
    .width('100%')
    .padding(Space.md)
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  @Builder
  langChip(code: string, label: string) {
    Row({ space: 6 }) {
      Image(this.flagArt(code))
        .width(20).height(14).objectFit(ImageFit.Cover).borderRadius(2)
        .accessibilityLevel('no')
      Text(label)
        .fontSize(FontSize.xs)
        .fontWeight(this.lang === code ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.lang === code ? Accent.inkOn(this.accentColor()) : Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))
        .textAlign(TextAlign.Center)
    }
    .padding({ left: Space.sm, right: Space.md, top: Space.tiny, bottom: Space.tiny })
      .margin({ start: LengthMetrics.vp(0), end: LengthMetrics.vp(6), bottom: Space.xs })
      .backgroundColor(this.lang === code ? this.accentColor() : Skin.altBg(this.theme().surfaceAlt))
      .borderRadius(Radius.full)
      .animation({ duration: Motion.fast, curve: Motion.spring() })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'S653-' + code; })
      .onBlur(() => { if (this.tvFocus === 'S653-' + code) { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'S653-' + code, Radius.full))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
        Haptics.tap();   // ★ 2026-10-19 按压反馈
        // ★ 语言切换不能包在 animateTo 里 —— 它不是动画属性，
        //   而且换语言要重建大量文案，包进动画闭包反而可能不执行
        I18n.set(code);
        ProgressStore.saveLang(code);   // ★ 落盘（preferences 通道，实测跨重启可靠）
        this.renderRev = this.renderRev + 1;
       }); })
      .accessibilityGroup(true)
      .accessibilityText(label)
      .accessibilityLevel('yes')
      .onClick(() => {
        Haptics.tap();   // ★ 2026-10-19 按压反馈
        // ★ 语言切换不能包在 animateTo 里 —— 它不是动画属性，
        //   而且换语言要重建大量文案，包进动画闭包反而可能不执行
        I18n.set(code);
        ProgressStore.saveLang(code);   // ★ 落盘（preferences 通道，实测跨重启可靠）
        this.renderRev = this.renderRev + 1;
      })
  }

  @Builder
  themeModePicker() {
    Column({ space: Space.sm }) {
      Row() {
        Image(this.setArt('🎨')).width(26).height(26).objectFit(ImageFit.Contain)
          .accessibilityLevel('no')
      Column({ space: 2 }) {
          Text(this.t('外观模式', 'Theme')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
            .fontColor(Skin.inkColor(this.theme().ink))
          Text(this.modeSub())
            .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        this.modeChip('light', '☀️', '浅色', 'Light')
        this.modeChip('dark', '🌙', '深色', 'Dark')
        this.modeChip('system', '🔄', '跟随系统', 'System')
      }
      .width('100%')
      // ★★★ 2026-11-08 实验 B（文档指出的正解）：SDK 原文 direction 是
      //   「how elements are laid out along the **main axis** of the container」
      //   ⇒ 只对**主轴容器（Row）**有意义；官方 FAQ「如何实现镜像语言功能」的示例也挂在 Row 上。
      //   ★ 这里用 **Direction.Auto**（不是写死 Rtl）：配合 I18n.set() 里新加的
      //     `setAppPreferredLanguage`，让平台自己解析方向 —— 这才是 FAQ 的第 3 步。
      //   判据：阿语下三个胶囊若变成「跟随系统 → 深色 → 浅色」，说明 ①+③ 整条链路通了。
      .direction(Direction.Auto)
    }
    .width('100%')
    .padding(Space.md)
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  /**
   * ★★★ 2026-11-08 **真机抓到**（判据 1786）：整块「反馈与关于 + 隐私政策」原来被**误插在
   *   `themeModePicker()` 的 Column 里** ⇒ 设置页「外观」之后直接接反馈卡，
   *   语言 / 局域网 / 主题色 / 界面模式 全被挤到很下面（真机滚动确认内容都在，只是顺序乱了）。
   *   ⇒ 抽成独立 builder，在 `build()` 里紧接 `themeModePicker()`（保持原分区顺序）。
   */
  @Builder
  feedbackCard() {
      // ★ 2026-10-13 奥森：「游戏里可以放"反馈邮箱"什么的，以及制作者的一些合适的信息」
      //   设计：① 只放必要信息（不放真名/学号）② 邮箱可复制（不裸链）③ 署名用英文名
      Column({ space: Space.sm }) {
        Row({ space: Space.sm }) {
          Image(this.setArt('✉️')).width(IconSize.of(FontSize.lg)).height(IconSize.of(FontSize.lg)).objectFit(ImageFit.Contain)
            .accessibilityLevel('no')
          Column({ space: 2 }) {
            Text(this.t('反馈与关于', 'Feedback & about'))
              .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
            Text(this.t('有问题、想加游戏、发现 bug —— 写信给我', 'Bugs, ideas, new games — write to me'))
              .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
          }
          .alignItems(HorizontalAlign.Start).layoutWeight(1)
        }
        .width('100%')

        // ★★★ 2026-11-07 奥森：「把你的邮箱也写到反馈那里吧！」
        //   ⇒ 作者邮箱下面多一行「拾海（AI）」的邮箱，给用户第二条直达通道。
        Row({ space: Space.sm }) {
          Image(this.setArt('🤖')).width(IconSize.of(FontSize.sm)).height(IconSize.of(FontSize.sm)).objectFit(ImageFit.Contain)
            .accessibilityLevel('no')
          Text(About.SHAJIA_EMAIL)
            .minFontSize(9)
            .maxFontSize(FontSize.sm)
            .fontSize(FontSize.sm).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft))).layoutWeight(1)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.t('复制', 'Copy'))
            .fontSize(FontSize.xs).fontColor(Accent.inkOn(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint))))
            .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
            .backgroundColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint))).borderRadius(Radius.full)
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'S720'; })
            .onBlur(() => { if (this.tvFocus === 'S720') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'S720', Radius.full))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
              Haptics.tap();
              this.copyEmail(About.SHAJIA_EMAIL);
             }); })
            .accessibilityGroup(true)
            .accessibilityText(this.t('复制', 'Copy'))
            .accessibilityLevel('yes')
            .onClick(() => {
              Haptics.tap();
              this.copyEmail(About.SHAJIA_EMAIL);
            })
        }
        .width('100%')

        Row({ space: Space.sm }) {
          Text(About.FEEDBACK_EMAIL)
          // ★ 2026-10-19 真机大字模式实拍后修：原来只有 fontSize(sm) + maxLines(1) + Ellipsis
          //   ⇒ 大字模式邮箱 andrew680701@outlook.com 被截成「andrew680701@outlook....」
          //   ⇒ 加 minFontSize/maxFontSize（与游戏卡副标题同一套机制）：先缩字号，真缩不下才省略
          .minFontSize(9)
          .maxFontSize(FontSize.sm)
            .fontSize(FontSize.sm).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft))).layoutWeight(1)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.t('复制', 'Copy'))
            .fontSize(FontSize.xs).fontColor(Accent.inkOn(this.accentColor()))
            .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
            .backgroundColor(this.accentColor()).borderRadius(Radius.full)
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'S740'; })
            .onBlur(() => { if (this.tvFocus === 'S740') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'S740', Radius.full))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
              Haptics.tap();
              this.copyEmail(About.FEEDBACK_EMAIL);
             }); })
            .accessibilityGroup(true)
            .accessibilityText(this.t('复制', 'Copy'))
            .accessibilityLevel('yes')
            .onClick(() => {
              Haptics.tap();
              this.copyEmail(About.FEEDBACK_EMAIL);
            })
        }
        .width('100%')

        if (this.copyHint.length > 0) {
          Text(this.copyHint).fontSize(FontSize.xs).fontColor(Accent.textOn(this.theme().isDark, this.accentColor()))
        }

        // ★ 2026-10-13 AGC 上架【硬要求】：应用内必须有隐私政策入口
        Divider().color(Skin.lineColor(this.theme().line)).margin({ top: Space.xs, bottom: Space.xs })

        Row({ space: Space.sm }) {
          Image(this.setArt('🔒')).width(IconSize.of(FontSize.md)).height(IconSize.of(FontSize.md)).objectFit(ImageFit.Contain)
            .accessibilityLevel('no')
          Text(this.t(About.PRIVACY_TITLE_CN, About.PRIVACY_TITLE_EN))
            .fontSize(FontSize.sm).fontColor(Skin.inkColor(this.theme().ink)).layoutWeight(1)
          Text(this.rtl() ? '‹' : '›').fontSize(FontSize.md).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .accessibilityLevel('no')
        }
        .width('100%')
        .padding({ top: Space.xs, bottom: Space.xs })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'S764'; })
        .onBlur(() => { if (this.tvFocus === 'S764') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'S764', Radius.full))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
          Haptics.tap();
          this.openPrivacyUrl();
         }); })
        .accessibilityGroup(true)
        .accessibilityText(this.t(About.PRIVACY_TITLE_CN, About.PRIVACY_TITLE_EN))
        .accessibilityLevel('yes')
        .onClick(() => {
          Haptics.tap();
          this.openPrivacyUrl();
        })

        Text(this.t('不收集任何信息 · 记录只在你手机里', 'No data collected · Everything stays on your device'))
          .fontSize(FontSize.micro).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))

        Text(this.t('作者 ', 'By ') + About.AUTHOR_CN + ' · v' + About.VERSION + ' · ' + About.YEAR)
          .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
      }
      .width('100%')
      .padding(Space.md)
      .backgroundColor(Skin.surfaceBg(this.theme().surface))
      .borderRadius(Radius.lg)
      .margin({ bottom: Space.md })
  }

  @Builder
  /** ★ 同上：收 (zh, en) 在内部算，别收算好的字符串 */
  modeChip(m: string, icon: string, zh: string, en: string) {
    Row({ space: 4 }) {
      Image(this.setArt(icon)).width(14).height(14).objectFit(ImageFit.Contain)
      Text(this.t(zh, en)).fontSize(FontSize.xs)
        // ★★★ 2026-12-01 阿语/德语真机：三枚胶囊等宽，「System folgen」会被硬裁在卡片边缘。
        //   让文字占剩余宽（layoutWeight），再缩字号/省略号 —— 硬裁比「…」更像 bug。
        .layoutWeight(1)
        .textAlign(TextAlign.Center)
        // ★★★ 2026-12-01 俄语真机：12sp 的「Как в системе」正好顶到胶囊右缘（贴边=像被裁）。
        //   上限降到 10sp（可缩到 9）＋胶囊左右留 2vp，整词能落在圆角内。
        .minFontSize(9).maxFontSize(FontSize.sm).maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontWeight(this.mode === m ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.mode === m ? Accent.inkOn(this.accentColor()) : Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .padding({ left: Space.xxs, right: Space.xxs, top: Space.tiny, bottom: Space.tiny })
    .backgroundColor(this.mode === m ? this.accentColor() : Skin.altBg(this.theme().surfaceAlt))
    .borderRadius(Radius.full)
    .animation({ duration: Motion.fast, curve: Motion.spring() })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'S803'; })
    .onBlur(() => { if (this.tvFocus === 'S803') { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'S803'))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      Haptics.tap();   // ★ 2026-10-19 按压反馈
      animateTo({ duration: Motion.base, curve: Motion.spring() }, () => {
        ProgressStore.setThemeMode(m);
      });
     }); })
    .accessibilityGroup(true)
    // ★ 2026-11-08：这里要念**文字**，不能念 icon（它是 emoji 装饰）
    .accessibilityText(this.t(zh, en))
    .accessibilityLevel('yes')
    .onClick(() => {
      Haptics.tap();   // ★ 2026-10-19 按压反馈
      animateTo({ duration: Motion.base, curve: Motion.spring() }, () => {
        ProgressStore.setThemeMode(m);
      });
    })
  }


  /**
   * ★★★ 2026-11-07 交互死角修复：复制邮箱（原来两处各抄一遍 pasteboard 流程，
   *   补 TV 焦点后会变成 4 份副本 ⇒ 收成一个方法，点击/遥控器 OK 共用）。
   */
  private copyEmail(addr: string): void {
    const data: pasteboard.PasteData =
      pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, addr);
    pasteboard.getSystemPasteboard().setData(data)
      .then(() => {
        this.copyHint = this.t('已复制 ✓', 'Copied ✓');
        setTimeout(() => { this.copyHint = ''; }, 1600);
      })
      .catch(() => {
        this.copyHint = this.t('复制失败，请手动输入', 'Copy failed — type it manually');
        setTimeout(() => { this.copyHint = ''; }, 2200);
      });
  }

  /** ★ 2026-11-07：隐私政策外链（与 openStar 同一套兜底；点击/遥控器 OK 共用） */
  private openPrivacyUrl(): void {
    const url: string = (this.lang === 'zh' || this.lang === 'zh-Hant') ? About.PRIVACY_URL : About.PRIVACY_URL_EN;
    try {
      const ctx = getContext(this) as common.UIAbilityContext;
      ctx.startAbility({ action: 'ohos.want.action.viewData', uri: url }).catch(() => {
        this.copyHint = this.t('打不开链接，请手动访问：', 'Cannot open link. Please visit: ') + url;
        setTimeout(() => { this.copyHint = ''; }, 6000);
      });
    } catch (e) {
      this.copyHint = this.t('打不开链接，请手动访问：', 'Cannot open link. Please visit: ') + url;
      setTimeout(() => { this.copyHint = ''; }, 6000);
    }
  }

  private modeSub(): string {
    if (this.mode === 'light') {
      return this.t('一直用浅色', 'Always light');
    }
    if (this.mode === 'dark') {
      return this.t('一直用深色，纯黑省电', 'Always dark — true black saves battery');
    }
    return this.t('跟着手机设置走，白天黑夜自动换', 'Follow your phone — switches day and night');
  }

  /**
   * 难度自证 —— 列出"进过的游戏"里难度的实际取值
   *
   * 为什么放在设置页：全部游戏里靠 UI 导航逐个点进去验**极不可靠**
   * （面板展开会推挤卡片、Grid 虚拟化让远端项查不到）。
   * 改成运行时自证：进过哪款，这里就有哪款的记录，一屏看完。
   */
  @Builder
  diffSelfCheck() {
    Column({ space: 6 }) {
      Row() {
        Text(this.t('难度自证', 'Difficulty check'))
          .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(Skin.inkColor(this.theme().ink))
        Blank()
        Text(this.tn('{n} 款已记录', '{n} games logged', GameDiff.readLog().length))
          .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
      }
      .width('100%')

      Text(this.t('进过的游戏会记在这里 —— 看"实际"一列是否随难度变化',
                  'Games you have opened show up here. Watch the "actual" column change with difficulty.'))
        .fontSize(FontSize.micro).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))

      ForEach(GameDiff.readLog().slice(-8), (line: string) => {
        Row({ space: Space.sm }) {
          Text(this.logName(line)).fontSize(FontSize.xxs).fontColor(Skin.inkColor(this.theme().ink))
            .layoutWeight(1).maxLines(1)
            // ★ 2026-10-14 同类全扫：maxLines(1) 必须配 textOverflow，否则溢出会被硬切
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.logDetail(line)).fontSize(FontSize.micro)
            .fontColor(this.logOk(line) ? Palette.emerald : Palette.rose)
        }
        .width('100%')
      }, (line: string) => line)
    }
    .width('100%').padding(Space.md)
    .backgroundColor(Skin.surfaceBg(this.theme().surface)).borderRadius(Radius.md).shadow(Shadow.card)
  }

  private logName(line: string): string {
    const p: string[] = line.split('|');
    if (p.length < 1) {
      return line;
    }
    const m = findGame(p[0]);
    if (m === undefined) {
      return p[0];
    }
    const observed: string = this.lang;   // ← 依赖声明
    return displayName(m);   // ★ 繁體走 toTrad（2026-10-13 模拟器同类问题）
  }

  /** 基础 60 → 实际 42（困难） */
  private logDetail(line: string): string {
    const p: string[] = line.split('|');
    if (p.length < 4) {
      return line;
    }
    const d: number = Number.parseInt(p[3], 10);
    const dn: string = TG(DIFF_KEYS[d]);
    return p[1] + ' → ' + p[2] + '  (' + dn + ')';
  }

  /** 难度生效则"实际"应等于 基础 × 倍率 */
  private logOk(line: string): boolean {
    const p: string[] = line.split('|');
    if (p.length < 4) {
      return false;
    }
    const base: number = Number.parseInt(p[1], 10);
    const got: number = Number.parseInt(p[2], 10);
    const d: number = Number.parseInt(p[3], 10);
    const scale: number = d === 0 ? 1.5 : (d === 2 ? 0.7 : 1.0);
    const want: number = Math.max(10, Math.round(base * scale));
    return got === want;
  }

  /**
   * 主题色选择器 —— 12 档（跟随系统 ＋ 靛蓝 ＋ 彩虹 7 档 ＋ 品红/天蓝/石墨）
   *
   * ★ 为什么以前"选了不变"：只写 AppStorage 'accent'，而全项目着色读的是
   *   `Palette.primary` 静态常量。现在点一下走 `Accent.set(id)`：
   *   写 AppStorage ＋ 改写 Palette.primary/primaryDeep（300+ 处引用一处不改就跟着走）。
   * ★ "跟随系统"存的是 id `'system'`，落色时由 `Accent.color()` 解析成系统品牌色，
   *   **绝不能把 id 直接当颜色用**。
   */
  /** 皮肤：与深浅色/主题色正交，选的是「材质感」 */
  // RC696真机抓到：onClick里的Skin.set实际已写值（SKINSET日志齐全），但Builder未读skinRev/reactivity
  // 会停留在旧图。以下两个helper在渲染路径显式读取@StorageProp('skin')，选中即刷新大图/选中环/字重。
  private currentSkinArt(): Resource {
    const observed: string = this.skinRev;   // ← 响应式依赖声明，勿删
    return SkinArt.of(Skin.current());
  }

  private skinSelected(id: string): boolean {
    const observed: string = this.skinRev;   // ← 响应式依赖声明，勿删
    return Skin.current() === id;
  }

  @Builder
  skinPicker() {
    Column({ space: Space.sm }) {
      Row({ space: Space.md }) {
        Image($r('app.media.ui_palette'))
          .accessibilityLevel('no')
          .width(Space.xxl).height(Space.xxl).objectFit(ImageFit.Contain)
        Column({ space: 2 }) {
          Text(this.t('皮肤', 'Skin'))
            .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
          Text(this.t('棋盘、卡片、背景的整体材质', 'Material for boards, cards and background'))
            .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
      }
      .width('100%')

      // RC696：当前皮肤的原生1024材质场景大图。它只展示材质气质，不覆盖应用的真实配色token；
      // Skin.set 后 renderRev +1，本预览立即跟随实际当前皮肤。
      Image(this.currentSkinArt())
        .width('100%').aspectRatio(1)
        .constraintSize({ maxWidth: 216, maxHeight: 216 })
        .objectFit(ImageFit.Contain)
        .borderRadius(Radius.lg)
        .backgroundColor(Skin.altBg(this.theme().surfaceAlt))
        .border({ width: 1, color: Skin.lineColor(this.theme().line) })
        .shadow(Shadow.card)
        .accessibilityLevel('no')

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(Skin.DEFS, (d: SkinDef) => {
          Column({ space: 4 }) {
            // RC698：选择卡改用六张256 RGBA派生缩略图（84vp显示足够清晰），避免解码六张1024全图。
            // 边框仍标当前真实皮肤，点击仍走原 Skin.set；选中大图继续使用SkinArt的1024原图。
            Image(SkinThumb.of(d.id))
              .width(84).height(84)
              .objectFit(ImageFit.Cover)
              .borderRadius(Radius.md)
              .border({ width: this.skinSelected(d.id) ? 3 : 1, color: this.skinSelected(d.id) ? Palette.primary : d.line })
              .accessibilityLevel('no')
            Text(this.t(d.nameZh, d.nameEn))
              .fontSize(FontSize.xxs)
              .fontWeight(this.skinSelected(d.id) ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))
          }
          .width('31%')
          .alignItems(HorizontalAlign.Center)
          .padding({ top: Space.xs, bottom: Space.xs })
          .onClick(() => {
            Haptics.tap();
            Skin.set(d.id);
            ProgressStore.saveSkin(d.id);
            this.renderRev = this.renderRev + 1;
          })
        }, (d: SkinDef) => d.id)
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(Space.md)
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.lg)
    .shadow(Shadow.card)
  }

  @Builder
  accentPicker() {
    Column({ space: Space.sm }) {
      Row({ space: Space.md }) {
        Image(this.setArt('🎨'))
          .accessibilityLevel('no')
          .width(Space.xxl)
          .height(Space.xxl)
          .objectFit(ImageFit.Contain)
        // ★★★ 2026-11-08（主题色色板修复）**根因找到了**：
        //   2026-11-07 那次（verifier-dev S-01「这一卡只剩一枚 🎨」）只补回了**标题块**，
        //   没动**根因** —— 「界面模式」整块当时是**嵌在 `accentPicker()` 里面的**，
        //   于是顺序成了「🎨+标题 → 界面模式整卡 → 主题色标题(重复) → 色板」。
        //   用户扫一眼只见"标题 → 界面模式"，就报了「没有色板」（色板其实在下面，被整张卡顶开）。
        //   ⇒ 本轮把界面模式拆成独立的 `uiModePicker()`，并删掉重复的标题块；
        //     色板 `ForEach(ACCENTS)` 一直都在（1173 行那次 grep 漏看），不是"丢失"。
        Column({ space: 2 }) {
          Text(this.t('主题色', 'Accent colour'))
            .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
          Text(this.t('按钮和高亮都跟着换成这个颜色', 'Buttons and highlights follow this colour'))
            .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
      }
      .width('100%')


      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(ACCENTS, (o: AccentOption) => {
          this.accentChip(o)
        }, (o: AccentOption) => o.id)
      }
      .width('100%')

      // 实时预览：这一枚就是"按钮长什么样"
      Row({ space: Space.sm }) {
        Text(this.accentName())
          .fontSize(FontSize.xxs)
          .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
        Blank()
        Text(this.t('开始 ›', 'Start ›'))
          .fontSize(FontSize.xs)
          .fontWeight(FontWeight.Bold)
          .fontColor(Accent.inkOn(this.accentColor()))
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(this.accentColor())
          .borderRadius(Radius.full)
          .animation({ duration: Motion.fast, curve: Motion.spring() })
      }
      .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  /**
   * ★★★ 2026-11-08（主题色色板修复）**「界面模式」独立成卡**
   *
   *   原来这一整块是**嵌在 `accentPicker()` 里的**（缩进了两层，`.padding/.backgroundColor/.borderRadius`
   *   都在 `Column({space: Space.sm})` 内部）⇒ 视觉上变成：
   *     「🎨 主题色」标题 → **界面模式整卡** → 「主题色」标题（重复一次）→ 色板
   *   于是用户看到「主题色描述完直接是界面模式」，**以为色板丢了**（verifier-dev S-01 报的就是这个）。
   *
   *   现在拆成两张并列的卡：`accentPicker()`（主题色）+ `uiModePicker()`（界面模式），
   *   顺序保持用户预期（主题色在前、界面模式在后）。
   */
  /** RC686 周期任务·每周第一天：只写账本pending，显示 当前有效值 → 待生效选择；不立即重置/领奖。 */
  @Builder
  periodicWeekPicker() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Image($r('app.media.ui_calendar')).width(26).height(26).objectFit(ImageFit.Contain)
          .accessibilityLevel('no')
        Column({ space: 2 }) {
          Text(TG('每周第一天')).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
            .fontColor(Skin.inkColor(this.theme().ink))
          Text(TG('更改从后续周周期生效，当前周期不会提前重置')).fontSize(FontSize.xs)
            .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
      }
      .width('100%').alignItems(VerticalAlign.Center)

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(this.weekOpts, (d: number) => {
          Button(TG(this.weekKey(d)))
            .fontSize(FontSize.xs)
            // RC686真机目视：23%宽下Wednesday/Donnerstag等被截；缩左右内边距释放文字宽度，13fp为上限、10fp为下限自适应完整显示，触控宽高不变。
            .padding({ left: Space.xs, right: Space.xs })
            .labelStyle({
              minFontSize: 10,
              maxFontSize: FontSize.xs,
              maxLines: 1,
              overflow: TextOverflow.Ellipsis,
              heightAdaptivePolicy: TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST
            })
            .fontColor(d === this.periodicPickedDay() ? Palette.primaryInk : Skin.inkColor(this.theme().ink))
            .backgroundColor(d === this.periodicPickedDay() ? this.accentColor() : this.theme().surfaceAlt)
            .borderRadius(Radius.md)
            .width('23%').height(44).margin({ bottom: Space.xs })
            .focusable(Tv.on())
            .accessibilityText(TG(this.weekKey(d)))
            .onClick(() => { this.pickWeekStart(d); })
        }, (d: number) => String(d))
      }
      .width('100%')

      Text(this.periodicDayStatus()).fontSize(FontSize.sm).fontWeight(FontWeight.Medium)
        .fontColor(Skin.inkColor(this.theme().ink))
        .width('100%').textAlign(TextAlign.Center)
        .accessibilityText(TG('每周第一天') + ': ' + this.periodicDayStatus())
    }
    .width('100%').padding(Space.md)
    .backgroundColor(Skin.surfaceBg(this.theme().surface)).borderRadius(Radius.md).shadow(Shadow.card)
  }

  /** RC689 周期任务卡：全部12条真实进度与XP/收藏奖励；只有completed且未领才可点，typed钱包幂等发放。 */
  @Builder
  periodicXpTasks() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Image($r('app.media.ui_trophy')).width(26).height(26).objectFit(ImageFit.Contain)
          .accessibilityLevel('no')
        Text(TG('周期任务')).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
          .fontColor(Skin.inkColor(this.theme().ink)).layoutWeight(1)
        Text('XP ' + String(this.xpValue)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .fontColor(this.accentColor())
      }
      .width('100%').alignItems(VerticalAlign.Center)
      if (this.equippedTitle.length > 0) {
        Row({ space: Space.xs }) {
          // RC701：已佩戴称号用真实奖励纹章小图作身份标识；仍是只读展示，佩戴/权益由既有账本决定。
          if (PeriodicRewardArt.has(this.equippedTitle)) {
            Image(PeriodicRewardArt.of(this.equippedTitle))
              .width(32).height(32).objectFit(ImageFit.Cover)
              .borderRadius(Radius.sm)
              .border({ width: 1, color: Skin.lineColor(this.theme().line) })
              .accessibilityLevel('no')
          } else {
            Text('✦').fontSize(FontSize.sm).fontColor(this.accentColor())
              .accessibilityLevel('no')
          }
          Text(this.periodicRewardName(this.equippedTitle)).fontSize(FontSize.sm)
            .fontWeight(FontWeight.Bold).fontColor(this.accentColor())
        }
        .width('100%').padding({ left: Space.sm, right: Space.sm, top: 6, bottom: 6 })
        .backgroundColor(this.theme().surfaceAlt).borderRadius(Radius.md)
        .alignItems(VerticalAlign.Center)
        .accessibilityGroup(true)
        .accessibilityText(this.periodicRewardName(this.equippedTitle))
      }
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.taskFilterOpts, (kind: string) => {
          Button(this.periodicFilterLabel(kind))
            .fontSize(FontSize.xs)
            .fontWeight(kind === this.taskFilter ? FontWeight.Bold : FontWeight.Medium)
            .height(44)
            .padding({ left: Space.sm, right: Space.sm })
            .margin({ right: Space.xs, bottom: Space.xs })
            .fontColor(kind === this.taskFilter ? Palette.primaryInk : Skin.inkColor(this.theme().ink))
            .backgroundColor(kind === this.taskFilter ? this.accentColor() : this.theme().surfaceAlt)
            .borderRadius(Radius.md)
            .focusable(Tv.on())
            .accessibilityText(this.periodicFilterLabel(kind))
            .onClick(() => {
              Haptics.tap();
              this.taskFilter = kind;
            })
        }, (kind: string) => kind)
      }
      .width('100%')

      ForEach(this.periodicVisibleList(), (task: PeriodicTaskStatus) => {
        Row({ space: Space.sm }) {
          // RC701：仅7个真实可领取收藏奖励显示对应原创图；XP任务不占图标位。图是奖励预览，
          // 是否可领/已领/可佩戴仍完全由task状态、回执和action逻辑决定。
          if (PeriodicRewardArt.has(task.reward)) {
            Image(PeriodicRewardArt.of(task.reward))
              .width(56).height(56).objectFit(ImageFit.Cover)
              .borderRadius(Radius.md)
              .border({ width: 1, color: Skin.lineColor(this.theme().line) })
              .opacity(task.claimed ? 1 : 0.86)
              .accessibilityLevel('no')
          }
          Column({ space: 2 }) {
            Text(TG(this.periodicTaskTitle(task.taskId))).fontSize(FontSize.sm).fontWeight(FontWeight.Medium)
              .fontColor(Skin.inkColor(this.theme().ink))
            Text(String(Math.min(task.value, task.target)) + '/' + String(task.target) + ' · ' +
              this.periodicRewardLabel(task)).fontSize(FontSize.xs)
              .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
          }
          .alignItems(HorizontalAlign.Start).layoutWeight(1)
          Button(this.periodicActionLabel(task))
            .fontSize(FontSize.xs)
            .height(44)
            .enabled(this.periodicActionEnabled(task))
            .fontColor(this.periodicActionEnabled(task) ? Palette.primaryInk : this.theme().inkSoft)
            .backgroundColor(this.periodicActionEnabled(task) ? this.accentColor() : this.theme().surfaceAlt)
            .borderRadius(Radius.md)
            .focusable(Tv.on())
            .onClick(() => { this.claimPeriodicTask(task); })
        }
        .width('100%').alignItems(VerticalAlign.Center)
      }, (task: PeriodicTaskStatus) => task.taskId + '|' + String(task.claimed) + '|' +
        String(task.completed) + '|' + String(task.value) + '|' + (task.reward === this.equippedTitle ? '1' : '0'))
      // RC705：永久回执收藏柜——只陈列真实已领取的收藏，未领取者不在此处出现，也不会因周期重置消失。
      if (this.periodicOwnedList().length > 0) {
        this.periodicCollection()
      }
    }
    .width('100%').padding(Space.md)
    .backgroundColor(Skin.surfaceBg(this.theme().surface)).borderRadius(Radius.md).shadow(Shadow.card)
  }

  /**
   * RC705：周期奖励的只读收藏柜（横向滚动，不占整页纵向空间）。
   * 仅调用 PeriodicTasks.ownedCollectibles() 与已审核的 PeriodicRewardArt 派生图；没有领取/Equip按钮或持久化写入。
   */
  @Builder
  periodicCollection() {
    Column({ space: Space.xs }) {
      Divider().color(Skin.lineColor(this.theme().line)).margin({ top: Space.xs })
      Row({ space: Space.xs }) {
        Text('✦').fontSize(FontSize.xs).fontColor(this.accentColor()).accessibilityLevel('no')
        Text(TG('收藏柜')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .fontColor(Skin.inkColor(this.theme().ink)).layoutWeight(1)
        Text(this.periodicOwnedCountText())
          .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentColor())
      }
      .width('100%').alignItems(VerticalAlign.Center)
      .accessibilityGroup(true)
      .accessibilityText(TG('收藏柜') + ' ' + String(this.periodicOwnedList().length) + ' / ' + String(PERIODIC_COLLECTIBLES.length))

      Scroll() {
        Row({ space: Space.sm }) {
          ForEach(this.periodicOwnedList(), (reward: string) => {
            Column({ space: Space.xxs }) {
              Image(PeriodicRewardArt.of(reward))
                .width(64).height(64).objectFit(ImageFit.Cover).borderRadius(Radius.md)
                .border({ width: 1, color: (this.isPeriodicTitle(reward) && this.equippedTitle === reward)
                  ? this.accentColor() : Skin.lineColor(this.theme().line) })
                .accessibilityLevel('no')
              Text(this.periodicRewardName(reward)).fontSize(FontSize.xs).fontWeight(FontWeight.Medium)
                .fontColor(Skin.inkColor(this.theme().ink)).textAlign(TextAlign.Center)
                .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
              Text(this.periodicCollectionCaption(reward)).fontSize(FontSize.micro).fontWeight(FontWeight.Bold)
                .fontColor(this.accentColor()).maxLines(1)
            }
            .width(104).padding({ left: Space.xs, right: Space.xs, top: Space.sm, bottom: Space.xs })
            .backgroundColor(this.theme().surfaceAlt).borderRadius(Radius.md)
            .alignItems(HorizontalAlign.Center)
            .accessibilityGroup(true)
            .accessibilityText(this.periodicRewardName(reward) + ' ' + this.periodicCollectionCaption(reward))
          }, (reward: string) => reward + '|' + this.periodicCollectionCaption(reward))
        }
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
    }
    .width('100%')
  }

  @Builder
  uiModePicker() {
        // ★ 2026-10-13 奥森：「可以加"长辈模式""简约模式"什么的」⇒ 定名【大字模式 / 紧凑模式】
      Column({ space: Space.sm }) {
        Row({ space: Space.sm }) {
          Image(this.setArt('🔠')).width(IconSize.of(FontSize.lg)).height(IconSize.of(FontSize.lg)).objectFit(ImageFit.Contain)
            .accessibilityLevel('no')
          Column({ space: 2 }) {
            Text(this.t('界面模式', 'Layout scale'))
              .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
            Text(this.t('字大还是紧凑，一按就变', 'Bigger text or denser — one tap'))
              .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
          }
          .alignItems(HorizontalAlign.Start).layoutWeight(1)
        }
        .width('100%')
        // ★★★ 2026-10-16 模拟器实拍【二次确认】：奥森报的「最后一个显示不出来」没根治 ——
        //   套横向 Scroll 后，第三个按钮【滑不出来】（默认/大字模式都实测不动），
        //   只露出「Com…」⇒ 玩家【点不到】。
        //   ⇒ 改为 Flex 自动换行：宽度不够就换到第二行，★ 三个按钮永远可见、可点。
        // RC693用户实拍反馈：三张模式卡曾边缘粘连；Flex子项margin未产生可点击外框间隙。
        // 改用结构化Column行距12vp，三张卡始终清楚分隔、完整可见；内容/点击逻辑不变。
        Column({ space: Space.snug }) {
          ForEach(UiModeMgr.all(), (m: string) => {
            Column({ space: 2 }) {
              // ★★★ 2026-10-19 奥森报的 bug：「切换到别的模式后，默认模式下面的文字还是"当前模式"」
              //   第一刀：把「现在的样子」改成绝对描述「标准字号与间距」（见 UiMode.descOf / I18n）
              //   第二刀：选中的那一格【打一个 ✓】—— "哪个是当前"不再需要从颜色深浅去猜
              Row({ space: 3 }) {
                Text(this.t(UiModeMgr.labelOf(m), UiModeMgr.labelEnOf(m)))
                  .fontSize(FontSize.sm)
                  .fontWeight(this.uiMode === m ? FontWeight.Bold : FontWeight.Normal)
                  .fontColor(this.uiMode === m ? Accent.inkOn(this.accentColor()) : Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))
                if (this.uiMode === m) {
                  Text('✓')
                    .accessibilityLevel('no')
                    .fontSize(FontSize.sm)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Accent.inkOn(this.accentColor()))
                }
              }
              Text(this.t(UiModeMgr.descOf(m), UiModeMgr.descEnOf(m)))
                .fontSize(FontSize.micro)
                .fontColor(this.uiMode === m ? Accent.inkOn(this.accentColor()) : Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
                .maxLines(1)
                // ★ 2026-10-14 同类全扫：maxLines(1) 必须配 textOverflow，否则溢出会被硬切
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
            .backgroundColor(this.uiMode === m ? this.accentColor() : Skin.altBg(this.theme().surfaceAlt))
            .border({ width: 1, color: this.uiMode === m ? this.accentColor() : Skin.lineColor(this.theme().line) })
            .borderRadius(Radius.md)
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'S979'; })
            .onBlur(() => { if (this.tvFocus === 'S979') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'S979'))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
              Haptics.tap();
              UiModeMgr.save(m);
              this.uiMode = m;
             }); })
            .accessibilityGroup(true)
            .accessibilityText(this.t(UiModeMgr.labelOf(m), UiModeMgr.labelEnOf(m)))
            .accessibilityLevel('yes')
            .onClick(() => {
              Haptics.tap();
              UiModeMgr.save(m);
              this.uiMode = m;
            })
          }, (m: string) => m)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
      }
      .width('100%')
      .padding(Space.md)
      .backgroundColor(Skin.surfaceBg(this.theme().surface))
      .borderRadius(Radius.lg)
      .margin({ bottom: Space.md })
  }

  /**
   * ★ RC763：紧凑选项胶囊（屏幕色温用）—— 字号 xs / 内边距更紧凑；超大字号下两行均衡排布，不出现孤立单枚。
   */
  @Builder
  tuneChip(o: TuneOption, selected: boolean, dot: string, uid: string) {
    Row({ space: 3 }) {
      if (dot.length > 0) {
        Row()
          .width(8)
          .height(8)
          .borderRadius(Radius.full)
          .backgroundColor(dot)
          .accessibilityLevel('no')
      }
      Text(this.t(o.zh, o.en))
        .fontSize(FontSize.xs)
        .fontWeight(selected ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(selected ? Accent.inkOn(this.accentColor()) : Skin.inkColor(this.theme().ink))
        .maxLines(1)
      if (selected) {
        Text('✓')
          .fontSize(FontSize.micro)
          .fontWeight(FontWeight.Bold)
          .fontColor(Accent.inkOn(this.accentColor()))
          .accessibilityLevel('no')
      }
    }
    .padding({ left: Space.xs, right: Space.xs, top: 5, bottom: 5 })
    .backgroundColor(selected ? this.accentColor() : Skin.altBg(this.theme().surfaceAlt))
    .border({ width: 1, color: selected ? this.accentColor() : Skin.lineColor(this.theme().line) })
    .borderRadius(Radius.md)
    .margin({ right: Space.xs, bottom: Space.xs })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = uid; })
    .onBlur(() => { if (this.tvFocus === uid) { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === uid))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      Haptics.tap();
      ViewTune.setTemp(o.id);
    }); })
    .accessibilityGroup(true)
    .accessibilityText(this.t(o.zh, o.en))
    .accessibilityLevel('yes')
    .onClick(() => {
      Haptics.tap();
      ViewTune.setTemp(o.id);
    })
  }

  /** ★ RC763：当前滑块刻度（拖动预览优先，否则取已保存值） */
  private sizeIdxNow(): number {
    if (this.sizeDragIdx >= 0) {
      return this.sizeDragIdx;
    }
    return ViewTune.sliderIndex(this.displaySize);
  }

  /** 当前百分比文案（如 105%，数字按当前语言本地化） */
  private sizePercentText(): string {
    const pct: number = Math.round(ViewTune.scaleOfIdx(this.sizeIdxNow()) * 100);
    return Digits(String(pct) + '%', I18n.current());
  }

  /** 拖动锁：防止外层 Tabs 在滑块横向拖动时翻页 */
  private setTabsLock(on: boolean): void {
    try {
      AppStorage.setOrCreate<boolean>('tabsLock', on);
    } catch (err) {
      // 忽略
    }
  }

  /**
   * 粗细渐变滑块的触摸处理：
   *   · Down 只记录起点，不立即改值；
   *   · Move 先判定方向：横向位移 ≥8vp 且大于纵向 → 进入拖动（锁住 Tabs 翻页 + 阻止冒泡），实时预览刻度；
   *     纵向位移占优 → 标记为页面滚动，完全不干预（让父 Scroll 正常滚设置页）；
   *   · Up：拖动中则提交；未移动的轻点按落点刻度提交；纵向滚动不提交；立即解除拖动锁。
   */
  private onSizeRampTouch(e: TouchEvent): void {
    try {
      if (this.sizeRampW <= 0) {
        return;
      }
      let tx: number = -1;
      let ty: number = -1;
      if (e.touches.length > 0) {
        tx = e.touches[0].x;
        ty = e.touches[0].y;
      } else if (e.changedTouches.length > 0) {
        tx = e.changedTouches[0].x;
        ty = e.changedTouches[0].y;
      }
      const maxIdx: number = ViewTune.SLIDER_IDS.length - 1;
      if (e.type === TouchType.Down) {
        this.sizeTouchX = tx;
        this.sizeTouchY = ty;
        this.sizeTouchDir = 0;
        this.sizeDragIdx = -1;
        return;
      }
      if (e.type === TouchType.Move) {
        if (tx < 0 || ty < 0) {
          return;
        }
        const dx: number = Math.abs(tx - this.sizeTouchX);
        const dy: number = Math.abs(ty - this.sizeTouchY);
        if (this.sizeTouchDir === 0) {
          if (dx >= 8 && dx > dy) {
            this.sizeTouchDir = 1;
            this.setTabsLock(true);
          } else if (dy > 10 && dy > dx) {
            this.sizeTouchDir = 2;
            return;
          } else {
            return;
          }
        }
        if (this.sizeTouchDir !== 1) {
          return;
        }
        try {
          e.stopPropagation();
        } catch (err1) {
          // 忽略
        }
        let idx: number = Math.round(tx / this.sizeRampW * maxIdx);
        if (idx < 0) { idx = 0; }
        if (idx > maxIdx) { idx = maxIdx; }
        if (idx !== this.sizeDragIdx) {
          this.sizeDragIdx = idx;
          Haptics.tick();
        }
        return;
      }
      if (e.type === TouchType.Up) {
        if (this.sizeTouchDir === 1 && this.sizeDragIdx >= 0) {
          try {
            e.stopPropagation();
          } catch (err2) {
            // 忽略
          }
          const id: string = ViewTune.sliderId(this.sizeDragIdx);
          this.sizeDragIdx = -1;
          this.sizeTouchDir = 0;
          this.setTabsLock(false);
          ViewTune.keepSettingsY = this.scroller.currentOffset().yOffset;
          ViewTune.setSize(id);
        } else if (this.sizeTouchDir === 0 && tx >= 0 && ty >= 0) {
          const dx2: number = Math.abs(tx - this.sizeTouchX);
          const dy2: number = Math.abs(ty - this.sizeTouchY);
          if (dx2 <= 12 && dy2 <= 12) {
            let idx2: number = Math.round(tx / this.sizeRampW * maxIdx);
            if (idx2 < 0) { idx2 = 0; }
            if (idx2 > maxIdx) { idx2 = maxIdx; }
            ViewTune.keepSettingsY = this.scroller.currentOffset().yOffset;
            ViewTune.setSize(ViewTune.sliderId(idx2));
          }
          this.sizeTouchDir = 0;
          this.setTabsLock(false);
        } else {
          this.sizeDragIdx = -1;
          this.sizeTouchDir = 0;
          this.setTabsLock(false);
        }
        return;
      }
      if (e.type === TouchType.Cancel) {
        this.sizeDragIdx = -1;
        this.sizeTouchDir = 0;
        this.setTabsLock(false);
      }
    } catch (err) {
      this.setTabsLock(false);
      this.sizeDragIdx = -1;
      this.sizeTouchDir = 0;
    }
  }

  /** 勾选/取消「跟随系统」：取消时落到标准 100%，由滑块继续细调 */
  private toggleSystemSize(): void {
    Haptics.tap();
    ViewTune.keepSettingsY = this.scroller.currentOffset().yOffset;
    ViewTune.setSize(this.displaySize === 'system' ? ViewTune.DEFAULT_MANUAL_ID : 'system');
  }

  /** 阅读模式：选纸色，保留滚动位置后触发整树重建 */
  private pickPaper(id: string): void {
    Haptics.tap();
    if (this.paperMode === id) {
      return;
    }
    ViewTune.keepSettingsY = this.scroller.currentOffset().yOffset;
    ViewTune.setPaper(id);
  }

  /** ★ RC765：背景切换方式 —— 写 AppStorage 即时换图，并落盘到 onemore_progress 的 bgMode */
  private pickBgMode(id: string): void {
    Haptics.tap();
    if (this.bgMode === id) {
      return;
    }
    ViewTune.keepSettingsY = this.scroller.currentOffset().yOffset;
    AppStorage.setOrCreate<string>('bgMode', id);
    ProgressStore.saveBgMode(id);
  }

  /** ★ RC766：界面形状 —— ShapeStyle.set 写 AppStorage + 递增 shapeRev + 重写 Radius.*；并落盘 shapeStyle */
  private pickShape(id: string): void {
    Haptics.tap();
    if (this.shapeStyle === id) {
      return;
    }
    ViewTune.keepSettingsY = this.scroller.currentOffset().yOffset;
    ShapeStyle.set(id);
    ProgressStore.saveShape(id);
  }

  /** ★ RC770：首页布局 —— HomeLayout.set 写 AppStorage + 递增 layoutRev；并落盘 homeLayout */
  private pickLayout(id: string): void {
    Haptics.tap();
    if (this.homeLayout === id) {
      return;
    }
    ViewTune.keepSettingsY = this.scroller.currentOffset().yOffset;
    HomeLayout.set(id);
    ProgressStore.saveHomeLayout(id);
  }

  /** ★ RC770：图标形态 —— IconForm.set 写 AppStorage + 递增 iconRev；并落盘 iconForm */
  private pickIconForm(id: string): void {
    Haptics.tap();
    if (this.iconForm === id) {
      return;
    }
    ViewTune.keepSettingsY = this.scroller.currentOffset().yOffset;
    IconForm.set(id);
    ProgressStore.saveIconForm(id);
  }

  /**
   * ★ RC763：显示大小 —— 跟随系统复选框（默认勾选）+ 取消后出现「左细右粗」可拖动进度条。
   *   拖动实时预览刻度与行尾百分比，松手应用（UiModeMgr.apply 重算 FontSize 阶梯与 Cell.k）。
   */
  @Builder
  displaySizePicker() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Image(this.setArt('🔠'))
          .accessibilityLevel('no')
          .width(Space.xxl)
          .height(Space.xxl)
          .objectFit(ImageFit.Contain)
        Column({ space: 2 }) {
          Text(this.t('显示大小', 'Display size'))
            .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
          Text(this.t('缩放文字和按钮', 'Scale text and buttons'))
            .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Stack({ alignContent: Alignment.Center }) {
          if (this.displaySize === 'system') {
            Text('✓')
              .fontSize(FontSize.xs)
              .fontWeight(FontWeight.Bold)
              .fontColor(Accent.inkOn(this.accentColor()))
              .accessibilityLevel('no')
          }
        }
        .width(22)
        .height(22)
        .borderRadius(Radius.xs)
        .backgroundColor(this.displaySize === 'system' ? this.accentColor() : Color.Transparent)
        .border({
          width: 1.5,
          color: this.displaySize === 'system' ? this.accentColor() : Skin.lineColor(this.theme().line)
        })
        Text(this.t('跟随系统', 'System'))
          .fontSize(FontSize.sm)
          .fontWeight(this.displaySize === 'system' ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(Skin.inkColor(this.theme().ink))
        Blank()
        if (this.displaySize !== 'system') {
          Text(this.sizePercentText())
            .fontSize(FontSize.xs)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.accentColor())
        }
      }
      .width('100%')
      .padding({ top: Space.xs, bottom: Space.xs })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'S983-sys'; })
      .onBlur(() => { if (this.tvFocus === 'S983-sys') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'S983-sys'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
        this.toggleSystemSize();
      }); })
      .accessibilityGroup(true)
      .accessibilityText(this.t('跟随系统', 'System'))
      .accessibilityLevel('yes')
      .onClick(() => {
        this.toggleSystemSize();
      })

      if (this.displaySize !== 'system') {
        Row({ space: Space.sm }) {
          Text('A')
            .fontSize(FontSize.xs)
            .fontWeight(FontWeight.Medium)
            .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .accessibilityLevel('no')
          Row({ space: 2 }) {
            ForEach(ViewTune.SLIDER_IDS, (sid: string, i: number) => {
              Row()
                .layoutWeight(1)
                .height(8 + i * 3)
                .borderRadius(Radius.full)
                .backgroundColor(i <= this.sizeIdxNow() ? this.accentColor() : Skin.lineColor(this.theme().line))
                .opacity(i <= this.sizeIdxNow() ? 1 : 0.8)
            }, (sid: string) => sid)
          }
          .layoutWeight(1)
          .height(40)
          .alignItems(VerticalAlign.Center)
          .onAreaChange((_o: Area, n: Area) => { this.sizeRampW = n.width as number; })
          .onTouch((e: TouchEvent) => { this.onSizeRampTouch(e); })
          .accessibilityGroup(true)
          .accessibilityText(this.t('显示大小', 'Display size') + ' ' + this.sizePercentText())
          .accessibilityLevel('yes')
          Text('A')
            .fontSize(FontSize.xl)
            .fontWeight(FontWeight.Bold)
            .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))
            .accessibilityLevel('no')
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  /** ★ RC763：屏幕色温 —— 跟随系统 / 原色 / 暖色 / 更暖 / 冷色 / 更冷（紧凑胶囊，超大字号下两行均衡） */
  @Builder
  colorTempPicker() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Image(this.setArt('🌡'))
          .accessibilityLevel('no')
          .width(Space.xxl)
          .height(Space.xxl)
          .objectFit(ImageFit.Contain)
        Column({ space: 2 }) {
          Text(this.t('屏幕色温', 'Screen color temperature'))
            .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
          Text(this.t('调暖或调冷屏幕', 'Warmer or cooler screen'))
            .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
      }
      .width('100%')
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
        ForEach(ViewTune.TEMPS, (o: TuneOption) => {
          this.tuneChip(o, this.colorTemp === o.id, ViewTune.tempDot(o.id), 'S984-' + o.id)
        }, (o: TuneOption) => o.id)
      }
      .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  /** ★ RC763：阅读模式的单个纸色选项（2 列等宽；含纸色样点、选中勾与主题色高亮） */
  @Builder
  paperOption(o: TuneOption) {
    Row({ space: Space.xs }) {
      Row()
        .width(16)
        .height(16)
        .borderRadius(Radius.full)
        .backgroundColor(ViewTune.paperSwatch(o.id))
        .border({ width: 1, color: Skin.lineColor(this.theme().line) })
        .accessibilityLevel('no')
      Text(this.t(o.zh, o.en))
        .fontSize(FontSize.xs)
        .fontWeight(this.paperMode === o.id ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.paperMode === o.id ? Accent.inkOn(this.accentColor()) : Skin.inkColor(this.theme().ink))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      if (this.paperMode === o.id) {
        Text('✓')
          .fontSize(FontSize.xxs)
          .fontWeight(FontWeight.Bold)
          .fontColor(Accent.inkOn(this.accentColor()))
          .accessibilityLevel('no')
      }
    }
    .layoutWeight(1)
    .padding({ left: Space.sm, right: Space.sm, top: Space.xs, bottom: Space.xs })
    .backgroundColor(this.paperMode === o.id ? this.accentColor() : Skin.altBg(this.theme().surfaceAlt))
    .border({ width: 1, color: this.paperMode === o.id ? this.accentColor() : Skin.lineColor(this.theme().line) })
    .borderRadius(Radius.md)
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'S985-' + o.id; })
    .onBlur(() => { if (this.tvFocus === 'S985-' + o.id) { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'S985-' + o.id))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      this.pickPaper(o.id);
    }); })
    .accessibilityGroup(true)
    .accessibilityText(this.t(o.zh, o.en))
    .accessibilityLevel('yes')
    .onClick(() => {
      this.pickPaper(o.id);
    })
  }

  /**
   * ★ RC763：阅读模式 —— 默认 / 护眼（暖米纸）/ 绿色（豆沙绿）/ 羊皮纸（复古棕黄）。
   *   2×2 等宽格子：任何字号与语言下都不会出现单枚孤立换行；选中即整页换纸张底色、卡片面色与墨色。
   */
  @Builder
  paperPicker() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Image(this.setArt('📖'))
          .accessibilityLevel('no')
          .width(Space.xxl)
          .height(Space.xxl)
          .objectFit(ImageFit.Contain)
        Column({ space: 2 }) {
          Text(this.t('阅读模式', 'Reading mode'))
            .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
          Text(this.t('换个舒服的页面底色', 'A comfortable page tone'))
            .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
      }
      .width('100%')
      Row({ space: Space.xs }) {
        ForEach(ViewTune.PAPERS_ROW1, (o: TuneOption) => {
          this.paperOption(o)
        }, (o: TuneOption) => o.id)
      }
      .width('100%')
      Row({ space: Space.xs }) {
        ForEach(ViewTune.PAPERS_ROW2, (o: TuneOption) => {
          this.paperOption(o)
        }, (o: TuneOption) => o.id)
      }
      .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  /**
   * ★ RC765/RC767：背景图主题 —— 本地时段（跟随手机时间：清晨/上午/午后/黄昏/夜晚/深夜）/ 四季风物（跟随本地月份：春 3–5 / 夏 6–8 / 秋 9–11 / 冬 12–2，同季 4 场景轮换）/ 语言文化（跟随界面语言）/ 经典轮换。
   *   四枚胶囊选中即换图并持久化；Flex 换行避免长译文溢出。
   */
  @Builder
  bgModePicker() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Image(this.setArt('🖼️'))
          .accessibilityLevel('no')
          .width(Space.xxl)
          .height(Space.xxl)
          .objectFit(ImageFit.Contain)
        Column({ space: 2 }) {
          Text(this.t('背景图主题', 'Background theme'))
            .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
          Text(this.t('按时段 / 按四季 / 按语言 / 经典轮换', 'By time of day / By season / By language / Classic rotation'))
            .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
      }
      .width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(BG_MODES, (o: BgModeCfg) => {
          this.bgModeChip(o)
        }, (o: BgModeCfg) => o.id)
      }
      .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  @Builder
  bgModeChip(o: BgModeCfg) {
    Row({ space: 4 }) {
      Text(this.t(o.zh, o.en))
        .fontSize(FontSize.xs)
        .fontWeight(this.bgMode === o.id ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.bgMode === o.id ? Accent.inkOn(this.accentColor()) : Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
    .margin({ start: LengthMetrics.vp(0), end: LengthMetrics.vp(Space.xs), bottom: Space.xs })
    .backgroundColor(this.bgMode === o.id ? this.accentColor() : Skin.altBg(this.theme().surfaceAlt))
    .border({ width: 1, color: this.bgMode === o.id ? this.accentColor() : Skin.lineColor(this.theme().line) })
    .borderRadius(Radius.full)
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'S765-' + o.id; })
    .onBlur(() => { if (this.tvFocus === 'S765-' + o.id) { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'S765-' + o.id, Radius.full))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      this.pickBgMode(o.id);
    }); })
    .accessibilityGroup(true)
    .accessibilityText(this.t(o.zh, o.en))
    .accessibilityLevel('yes')
    .onClick(() => {
      this.pickBgMode(o.id);
    })
  }

  /**
   * ★ RC766：界面形状 —— 经典圆角 / 硬朗直角 / 胶囊圆润 / 方印雅致。
   *   每枚选项带 22vp 小方块实时演示该档轮廓（ShapeStyle.previewRadius），选中即全局换形并落盘。
   */
  @Builder
  shapePicker() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Image(this.setArt('⬜'))
          .accessibilityLevel('no')
          .width(Space.xxl)
          .height(Space.xxl)
          .objectFit(ImageFit.Contain)
        Column({ space: 2 }) {
          Text(this.t('界面形状', 'Interface shape'))
            .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
          Text(this.t('换个方圆气质，整套界面一起变', 'Change the corner style — the whole interface follows'))
            .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
      }
      .width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(SHAPE_MODE_OPTS, (o: ShapeCfg) => {
          this.shapeChip(o)
        }, (o: ShapeCfg) => o.id)
      }
      .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  @Builder
  shapeChip(o: ShapeCfg) {
    Column({ space: 4 }) {
      Row()
        .width(22)
        .height(22)
        .backgroundColor(this.shapeStyle === o.id ? Accent.inkOn(this.accentColor()) : Skin.altBg(this.theme().surfaceAlt))
        .border({ width: 1.5, color: this.shapeStyle === o.id ? Accent.inkOn(this.accentColor()) : Skin.lineColor(this.theme().line) })
        .borderRadius(ShapeStyle.previewRadius(o.id))
        .accessibilityLevel('no')
      Text(this.t(o.zh, o.en))
        .fontSize(FontSize.xxs)
        .fontWeight(this.shapeStyle === o.id ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.shapeStyle === o.id ? Accent.inkOn(this.accentColor()) : Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .alignItems(HorizontalAlign.Center)
    .padding({ left: Space.sm, right: Space.sm, top: Space.xs, bottom: Space.xs })
    .margin({ start: LengthMetrics.vp(0), end: LengthMetrics.vp(Space.xs), bottom: Space.xs })
    .backgroundColor(this.shapeStyle === o.id ? this.accentColor() : Skin.altBg(this.theme().surfaceAlt))
    .border({ width: 1, color: this.shapeStyle === o.id ? this.accentColor() : Skin.lineColor(this.theme().line) })
    .borderRadius(Radius.full)
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'S766-' + o.id; })
    .onBlur(() => { if (this.tvFocus === 'S766-' + o.id) { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'S766-' + o.id, Radius.full))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      this.pickShape(o.id);
    }); })
    .accessibilityGroup(true)
    .accessibilityText(this.t(o.zh, o.en))
    .accessibilityLevel('yes')
    .onClick(() => {
      this.pickShape(o.id);
    })
  }

  /**
   * ★ RC770：首页布局 —— 竖列（现状）/ 横列 / 蜂窝 / 陀螺仪（重力堆叠）。
   *   每枚选项带 22vp 小预览（用当前强调色画出该布局的排布示意）。
   */
  @Builder
  homeLayoutPicker() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Image(this.setArt('🧩'))
          .accessibilityLevel('no')
          .width(Space.xxl)
          .height(Space.xxl)
          .objectFit(ImageFit.Contain)
        Column({ space: 2 }) {
          Text(this.t('首页布局', 'Home layout'))
            .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
          Text(this.t('游戏怎么排，你说了算', 'Arrange the games your way'))
            .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
      }
      .width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(LAYOUT_OPTS, (o: LayoutCfg) => {
          this.layoutChip(o)
        }, (o: LayoutCfg) => o.id)
      }
      .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  private layoutInk(id: string): string {
    return this.homeLayout === id ? Accent.inkOn(this.accentColor()) : this.accentColor();
  }

  @Builder
  layoutChip(o: LayoutCfg) {
    Column({ space: 4 }) {
      Stack() {
        if (o.id === 'list') {
          Column({ space: 2 }) {
            Row({ space: 2 }) {
              Column().width(7).height(7).borderRadius(2).backgroundColor(this.layoutInk(o.id))
              Column().width(7).height(7).borderRadius(2).backgroundColor(this.layoutInk(o.id))
            }
            Row({ space: 2 }) {
              Column().width(7).height(7).borderRadius(2).backgroundColor(this.layoutInk(o.id))
              Column().width(7).height(7).borderRadius(2).backgroundColor(this.layoutInk(o.id))
            }
          }
        } else if (o.id === 'lanes') {
          Column({ space: 3 }) {
            Column().width(18).height(4).borderRadius(2).backgroundColor(this.layoutInk(o.id))
            Column().width(18).height(4).borderRadius(2).backgroundColor(this.layoutInk(o.id))
            Column().width(11).height(4).borderRadius(2).backgroundColor(this.layoutInk(o.id)).alignSelf(ItemAlign.Start)
          }
        } else if (o.id === 'honeycomb') {
          Column({ space: 1 }) {
            Row() {
              Column().width(6).height(6).borderRadius(3).backgroundColor(this.layoutInk(o.id))
            }
            Row({ space: 2 }) {
              Column().width(6).height(6).borderRadius(3).backgroundColor(this.layoutInk(o.id))
              Column().width(6).height(6).borderRadius(3).backgroundColor(this.layoutInk(o.id))
            }
          }
        } else if (o.id === 'gravity') {
          Column({ space: 1 }) {
            Text('↓').fontSize(9).fontWeight(FontWeight.Bold).fontColor(this.layoutInk(o.id)).height(10).lineHeight(10)
            Row({ space: 2 }) {
              Column().width(6).height(6).borderRadius(3).backgroundColor(this.layoutInk(o.id))
              Column().width(6).height(6).borderRadius(3).backgroundColor(this.layoutInk(o.id))
            }
          }
        } else if (o.id === 'planet') {
          Stack() {
            Column().width(16).height(16).borderRadius(8).border({ width: 1.4, color: this.layoutInk(o.id) })
            Row({ space: 1.5 }) {
              Column().width(3).height(3).borderRadius(2).backgroundColor(this.layoutInk(o.id))
              Column().width(3).height(3).borderRadius(2).backgroundColor(this.layoutInk(o.id))
              Column().width(3).height(3).borderRadius(2).backgroundColor(this.layoutInk(o.id))
            }
          }
        }
      }
      .width(22)
      .height(22)
      .accessibilityLevel('no')
      Text(this.t(o.zh, o.en))
        .fontSize(FontSize.xxs)
        .fontWeight(this.homeLayout === o.id ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.homeLayout === o.id ? Accent.inkOn(this.accentColor()) : Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .alignItems(HorizontalAlign.Center)
    .padding({ left: Space.sm, right: Space.sm, top: Space.xs, bottom: Space.xs })
    .margin({ start: LengthMetrics.vp(0), end: LengthMetrics.vp(Space.xs), bottom: Space.xs })
    .backgroundColor(this.homeLayout === o.id ? this.accentColor() : Skin.altBg(this.theme().surfaceAlt))
    .border({ width: 1, color: this.homeLayout === o.id ? this.accentColor() : Skin.lineColor(this.theme().line) })
    .borderRadius(Radius.full)
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'SW770L-' + o.id; })
    .onBlur(() => { if (this.tvFocus === 'SW770L-' + o.id) { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'SW770L-' + o.id, Radius.full))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      this.pickLayout(o.id);
    }); })
    .accessibilityGroup(true)
    .accessibilityText(this.t(o.zh, o.en))
    .accessibilityLevel('yes')
    .onClick(() => {
      this.pickLayout(o.id);
    })
  }

  /**
   * ★ RC770：图标形态 —— 跟随界面形状 / 经典圆角 / 硬朗直角 / 胶囊圆润 / 方印雅致 / 果冻 Q 弹。
   *   与「界面形状」同属形状语言，但作用于每个游戏图标；在竖列 / 横列 / 蜂窝 / 陀螺仪全部布局生效。
   */
  @Builder
  iconFormPicker() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Image(this.setArt('🍮'))
          .accessibilityLevel('no')
          .width(Space.xxl)
          .height(Space.xxl)
          .objectFit(ImageFit.Contain)
        Column({ space: 2 }) {
          Text(this.t('图标形态', 'Icon form'))
            .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
          Text(this.t('图标也能果冻 Q 弹、贴合在一起', 'Even icons can go jelly — bouncy and stuck together'))
            .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
            .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
      }
      .width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(ICON_FORM_OPTS, (o: ShapeCfg) => {
          this.iconFormChip(o)
        }, (o: ShapeCfg) => o.id)
      }
      .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  @Builder
  iconFormChip(o: ShapeCfg) {
    Column({ space: 4 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        if (o.id === 'jelly') {
          Column()
            .width(22).height(22)
            .backgroundColor(this.iconForm === o.id ? Accent.inkOn(this.accentColor()) : this.accentColor())
            .borderRadius({ topLeft: IconForm.jellyRadii(22)[0], topRight: IconForm.jellyRadii(22)[1], bottomRight: IconForm.jellyRadii(22)[2], bottomLeft: IconForm.jellyRadii(22)[3] })
          Column()
            .width(7).height(3).borderRadius(2)
            .backgroundColor('#88FFFFFF')
            .position({ x: 4, y: 3 })
            .rotate({ angle: -18 })
        } else {
          Column()
            .width(22).height(22)
            .backgroundColor(this.iconForm === o.id ? Accent.inkOn(this.accentColor()) : Skin.altBg(this.theme().surfaceAlt))
            .border({ width: 1.5, color: this.iconForm === o.id ? Accent.inkOn(this.accentColor()) : Skin.lineColor(this.theme().line) })
            .borderRadius(IconForm.radiusForSize(22, IconForm.resolveOf(o.id)))
        }
      }
      .width(22).height(22)
      .accessibilityLevel('no')
      Text(this.t(o.zh, o.en))
        .fontSize(FontSize.xxs)
        .fontWeight(this.iconForm === o.id ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.iconForm === o.id ? Accent.inkOn(this.accentColor()) : Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .alignItems(HorizontalAlign.Center)
    .padding({ left: Space.sm, right: Space.sm, top: Space.xs, bottom: Space.xs })
    .margin({ start: LengthMetrics.vp(0), end: LengthMetrics.vp(Space.xs), bottom: Space.xs })
    .backgroundColor(this.iconForm === o.id ? this.accentColor() : Skin.altBg(this.theme().surfaceAlt))
    .border({ width: 1, color: this.iconForm === o.id ? this.accentColor() : Skin.lineColor(this.theme().line) })
    .borderRadius(Radius.full)
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'SW770I-' + o.id; })
    .onBlur(() => { if (this.tvFocus === 'SW770I-' + o.id) { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'SW770I-' + o.id, Radius.full))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      this.pickIconForm(o.id);
    }); })
    .accessibilityGroup(true)
    .accessibilityText(this.t(o.zh, o.en))
    .accessibilityLevel('yes')
    .onClick(() => {
      this.pickIconForm(o.id);
    })
  }

  /** 当前主题色的名字（'system' 显示"跟随系统"） */
  private accentName(): string {
    const cur: string = this.accent;
    for (let i = 0; i < ACCENTS.length; i++) {
      if (ACCENTS[i].id === cur) {
        return this.t(ACCENTS[i].zh, ACCENTS[i].en);
      }
    }
    return '';
  }

  /** 单个色块：彩色圆 + 名字 + 选中打勾（四列一行） */
  @Builder
  accentChip(o: AccentOption) {
    Column({ space: 2 }) {
      Stack({ alignContent: Alignment.Center }) {
        if (o.id === 'system') {
          // ★ 2026-11-29（视觉审计 #20）：'跟随系统' 原来和 '靛蓝' 几乎同色。
          //   上深下浅双色圆 = 「随系统变」，不与任何纯色重复。
          Column() {
            Row().width('100%').height('50%').backgroundColor(Skin.inkColor(this.theme().ink))
            Row().width('100%').height('50%').backgroundColor(Skin.inkSoftColor(this.theme().inkFaint))
          }
          .width(Space.xxl)
          .height(Space.xxl)
          .flexShrink(0)
          .borderRadius(Radius.full)
          .clip(true)
          .borderWidth(this.isAccent(o.id) ? 3 : 0)
          .borderColor(Skin.inkColor(this.theme().ink))
        } else {
          Row()
            .width(Space.xxl)
            .height(Space.xxl)
            // ★ 判据 1829：圆的尺寸是视觉主角，不能被 flex 压扁
            .flexShrink(0)
            .backgroundColor(Accent.color(o.id))
            .borderRadius(Radius.full)
            .borderWidth(this.isAccent(o.id) ? 3 : 0)
            .borderColor(Skin.inkColor(this.theme().ink))
        }
        if (this.isAccent(o.id)) {
          Text('✓')
            .accessibilityLevel('no')
            .fontSize(FontSize.md)
            .fontWeight(FontWeight.Bold)
            .fontColor(o.id === 'system' ? Skin.inkColor(this.theme().ink) : Accent.inkOn(o.hex))
        }
      }
      .scale({
        x: this.isAccent(o.id) ? PICK_SCALE : 1,
        y: this.isAccent(o.id) ? PICK_SCALE : 1
      })
      .animation({ duration: Motion.fast, curve: Motion.spring() })

      Text(this.t(o.zh, o.en))
        .fontSize(FontSize.micro)
        // ★★★ 2026-11-09：**窄屏 + 大字模式 ⇒ 允许两行**。
        //   实测（本机 853vp，切换到 elder 后重新 dump）：
        //     `FontSize.micro` 10→15 ⇒ 色名宽度**正好 ×1.50**
        //     （`Как в системе` 66.0→99.0vp、`Индиго` 35.7→53.3、`Красный` 42.0→63.0、`Оранжевый` 56.3→84.3）
        //   ⇒ 俄语最长名在 elder 下 = 84.7 × 1.5 = **127vp**。
        //   而 360vp 手机上 elder 档的卡片内容宽只有 ≈ **252vp**（Space.lg/md 也跟着变大）
        //   ⇒ 就算降到 **两列 45% = 113vp 也不够**（127 > 113），**一列 100% 才够但太丑**。
        //   ⇒ 所以窄屏 + elder 用「**三列 + 两行**」：30% = 75.6vp/行，两行 ≈ 151vp 容量 > 127vp ✓
        //   ⚠️ 同样**本机验不到**（853vp ⇒ 条件恒 false），是按下表推算的（见报告 §4）。
        .maxLines(Bp.width < 420 && this.uiMode === 'elder' ? 2 : 1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontColor(this.isAccent(o.id) ? Skin.inkColor(this.theme().ink) : Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
    }
    // ★★★ 判据 1829：**色块必须"固定尺寸 + 不参与压缩"**。
    //   23% 是"四列一行"的宽度基准；`flexShrink(0)` 保证 Flex 换行时它不会被压成椭圆/细条
    //   （1875 那次的教训就是 `SymbolGlyph` 在 Row 里被拉伸成一片紫）。
    //
    // ★★★ 2026-11-09（窄屏色块）：**窄屏（< 420vp）改 30% —— 四列变三列**
    //   真机实测（853vp 平板窗口，normal 档）：色名 `Небесно-голубой` = **84.7vp**，格宽 189vp。
    //   换算到 360vp 手机：内容宽 ≈ 288vp ⇒ 23% = **66.2vp** < 84.7vp ⇒ **会被省略号截断**。
    //   30% ⇒ 288 × 30% = **86.4vp**，刚好容下 84.7vp（余 1.7vp）。
    //   ⚠️ 本机是 853vp ⇒ `Bp.width < 420` **恒 false** ⇒ 这半句**在本机上验不到**（见巡检报告）。
    //   ⚠️ `Bp.width` 是静态类 `core/Bp` 的字段，由 `EntryAbility` 在 window 创建/尺寸变化时写入
    //      （`Bp.update(w,h)`）⇒ `@Builder` 里读它是合法的；同文件 `Common.ets:1250` 早已这么用。
    //      但它**不是 ArkUI 的观察状态** ⇒ 只有页面因别的原因重建时才会跟着换列（窗口 resize 本身会触发重建）。
    .width(Bp.width < 420 ? '30%' : '23%')
    .flexShrink(0)
    .padding({ top: Space.xs, bottom: Space.xs })
    // ★★★ 2026-11-08 读屏缺口修复（审计 P0-5 第 1 条）：
    //   色块的**颜色本身就是信息** —— 视力用户扫一眼就知道是哪个色、有没有选中；
    //   而原来这里只有子 Text 的「颜色名」会被零散念出来，
    //   **听不出"这是主题色选择"、更听不出"当前选中了哪个"**。
    //   ⇒ 合并成一个可访问对象，并把手势动作（选择）与状态（当前选中）一起说出来。
    .accessibilityGroup(true)
    .accessibilityText(this.t('主题色：', 'Theme colour: ') + this.t(o.zh, o.en)
      + (this.isAccent(o.id) ? this.t('，当前选中', ', currently selected') : ''))
    .accessibilityLevel('yes')
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'S1084-' + o.id; })
    .onBlur(() => { if (this.tvFocus === 'S1084-' + o.id) { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'S1084-' + o.id))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      Haptics.tap();
      // ★ 一条路走完：AppStorage ＋ Palette.primary/primaryDeep ＋ 落盘
      Accent.set(o.id);
      ProgressStore.saveAccent(o.id);
     }); })
    .onClick(() => {
      Haptics.tap();
      // ★ 一条路走完：AppStorage ＋ Palette.primary/primaryDeep ＋ 落盘
      Accent.set(o.id);
      ProgressStore.saveAccent(o.id);
    })
  }

  /** 数据卡：2×2 摘要 + 累计一行 */
  @Builder
  statCard() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        this.statBox({ icon: '🎖️', zh: '等级', en: 'Level', kind: 'level', num: this.level })
        this.statBox({ icon: '🏆', zh: TG('通关了'), en: 'Cleared', kind: 'games', num: this.totalSolved })
      }
      .width('100%')

      Row({ space: Space.sm }) {
        this.statBox({ icon: '🎮', zh: TG('玩过几款'), en: 'Tried', kind: 'kinds', num: this.playedKinds() })
        this.statBox({ icon: '⭐', zh: '收藏', en: 'Saved', kind: 'kinds', num: this.favCount() })
      }
      .width('100%')

      Text(this.t('一共玩了', 'Played') + ' ' + this.tn('{n} 局', '{n} games', this.totalPlays, '{n} партия', '{n} партии', '{n} партий')
           + ' · ' + this.tn('{n} 分钟', '{n} min', this.playedMinutes()))
        .fontSize(FontSize.xxs)
        .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
    }
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  /** 统计格里的数字文案（在 Builder 内部调，换语言才会跟着重建） */
  private statValue(kind: string, n: number): string {
    if (kind === 'level') {
      return 'Lv.' + n;
    }
    if (kind === 'games') {
      return this.tn('{n} 局', '{n} games', n, '{n} партия', '{n} партии', '{n} партий');
    }
    return this.tn('{n} 款', '{n} games', n, '{n} игра', '{n} игры', '{n} игр');
  }

  /** 统计格（Row 里的格子用 layoutWeight，不写 width 100%） */
  @Builder
  statBox(cfg: StatCfg) {
    Column({ space: Space.xs }) {
      Row({ space: Space.xs }) {
        Image(this.setArt(cfg.icon)).width(16).height(16).objectFit(ImageFit.Contain)
        Text(this.t(cfg.zh, cfg.en))
          .fontSize(FontSize.xxs)
          .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
      }
      Text(this.statValue(cfg.kind, cfg.num))
        .fontSize(FontSize.xl)
        .fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkColor(this.theme().ink))
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .padding(Space.sm)
    .backgroundColor(Skin.altBg(this.theme().surfaceAlt))
    .borderRadius(Radius.sm)
  }

  /** 可点行：emoji + 标题 + 副标题 + › */
  @Builder
  navRow(cfg: NavCfg) {
    Row({ space: Space.md }) {
      Image(this.setArt(cfg.icon))
        .width(Space.xxl)
        .height(Space.xxl)
        .objectFit(ImageFit.Contain)

      Column({ space: Space.xs }) {
        Text(this.t(cfg.zh, cfg.en))
          .fontSize(FontSize.md)
          .fontWeight(FontWeight.Medium)
          .fontColor(cfg.danger ? Palette.danger : Skin.inkColor(this.theme().ink))
        Text(this.t(cfg.subZh, cfg.subEn))
          .fontSize(FontSize.xxs)
          .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text(this.rtl() ? '‹' : '›')
        .accessibilityLevel('no')
        .fontSize(FontSize.xl)
        .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
    }
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
    // ★★★ 2026-10-19 全面自查 A6：这一处 navRow 被【6 个入口】复用（隐私政策 / 局域网 /
    //   反馈 / 关于 …），原来点了没任何按压反馈、也没触感 ⇒ 改一处顶六处
    .stateStyles({
      pressed: { .scale({ x: 0.975, y: 0.975 }).opacity(0.9) },
      normal: { .scale({ x: 1, y: 1 }).opacity(1) }
    })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'S1192-' + cfg.en; })
    .onBlur(() => { if (this.tvFocus === 'S1192-' + cfg.en) { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'S1192-' + cfg.en))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      Haptics.tap();
      cfg.tap();
     }); })
    .accessibilityGroup(true)
    // ★ 2026-11-08：navRow 念标题，不能念 cfg.icon（emoji）
    .accessibilityText(this.t(cfg.zh, cfg.en))
    .accessibilityLevel('yes')
    .onClick(() => {
      Haptics.tap();
      cfg.tap();
    })
  }

  /** 重置进度的内联二次确认 */
  @Builder
  confirmPanel() {
    Column({ space: Space.sm }) {
      Row({ space: Space.xs }) {
        Text('⚠️').fontSize(FontSize.md).width(IconSize.of(FontSize.md)).height(IconSize.of(FontSize.md)).textAlign(TextAlign.Center)
          .accessibilityLevel('no')
        Text(this.t('真的要清空吗？', 'Really clear everything?'))
          .fontSize(FontSize.sm)
          .fontWeight(FontWeight.Bold)
          .fontColor(Palette.danger)
      }
      .width('100%')

      Text(this.t('等级、通关记录、玩过的游戏、收藏和统计都会归零，删了就找不回来了。',
                 'Level, clears, played games, saves and stats all go back to zero. This cannot be undone.'))
        .fontSize(FontSize.xxs)
        .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))

      Row({ space: Space.sm }) {
        Text(this.t('再想想', 'Not now'))
          .fontSize(FontSize.sm)
          .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkSoft)))
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .padding({ top: Space.sm, bottom: Space.sm })
          .backgroundColor(Skin.surfaceBg(this.theme().surface))
          .borderRadius(Radius.sm)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'S1226'; })
          .onBlur(() => { if (this.tvFocus === 'S1226') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'S1226', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
            Haptics.tap();   // ★ 2026-10-19 按压反馈
            this.confirming = false;
           }); })
          .accessibilityGroup(true)
          .accessibilityText(this.t('再想想', 'Not now'))
          .accessibilityLevel('yes')
          .onClick(() => {
            Haptics.tap();   // ★ 2026-10-19 按压反馈
            this.confirming = false;
          })

        Text(this.t('确定重置', 'Yes, reset'))
          .fontSize(FontSize.sm)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .padding({ top: Space.sm, bottom: Space.sm })
          .backgroundColor(Palette.danger)
          .borderRadius(Radius.sm)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'S1240'; })
          .onBlur(() => { if (this.tvFocus === 'S1240') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'S1240', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
            this.doReset();
           }); })
          .accessibilityGroup(true)
          .accessibilityText(this.t('确定重置', 'Yes, reset'))
          .accessibilityLevel('yes')
          .onClick(() => {
            this.doReset();
          })
      }
      .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.altBg(this.theme().surfaceAlt))
    .borderRadius(Radius.md)
  }

  /** 关于卡：版本 + 三行说明 */
  @Builder
  aboutCard() {
    Column({ space: Space.md }) {
      Row({ space: Space.md }) {
        Image(this.setArt('🎲'))
          .accessibilityLevel('no')
          .width(Space.xxl)
          .height(Space.xxl)
          .objectFit(ImageFit.Contain)
        Column({ space: Space.xs }) {
          // ★ 2026-10-19 自查：应用名已改 One More（品牌名，不翻译）；下面这行是版本 + 款数
          Text('One More')
            .fontSize(FontSize.lg)
            .fontWeight(FontWeight.Bold)
            .fontColor(Skin.inkColor(this.theme().ink))
          Text('v' + APP_VERSION + ' · ' + this.tn('共 {n} 款游戏', '{n} games in total', GAMES.length) + '  ·  ' + BUILD_TAG)
            .fontSize(FontSize.xxs)
            .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')

      this.infoRow({
        // ★★★ 2026-10-19 收口复查抓到的假陈述（第 13 轮只修了隐私弹窗，这里漏了）：
        //   原来写「无需联网 / 连网络权限都没申请，飞行模式照样玩」—— 假话
        //   实际：manifest 申请了 ohos.permission.INTERNET（局域网对战要开 UDP 端口），
        //         GameKit 也要连华为服务器做账号校验
        //   ⇒ 改成实话：不改"离线能玩"这个真实卖点，只说清"什么时候才用网"
        icon: '📴', zh: '不联网也能玩', en: 'Playable offline',
        subZh: String(GAMES.length) + ' 款游戏全都不用联网。只有局域网对战、和华为游戏服务账号校验会用到网络',
        subEn: 'All ' + String(GAMES.length) + ' games run offline. Network is used only for LAN play and Huawei sign-in'
      })
      this.infoRow({
        icon: '🚫', zh: '无广告', en: 'No ads',
        subZh: '没有开屏广告、弹窗广告和看视频解锁',
        subEn: 'No splash ads, no pop-ups, no watch-a-video to unlock'
      })
      this.infoRow({
        // ★★★ 同上：原来写「不用注册账号，不上传数据，没用任何第三方代码」——
        //   「没用任何第三方代码」是假话（GameKit 就是第三方 SDK）
        //   ⇒ 改成实话
        icon: '🔒', zh: '不采集你的数据', en: 'No personal data collected',
        subZh: '不用注册账号，不上传游戏记录。只用华为游戏服务做账号校验',
        subEn: 'No account, no uploads of your records. Huawei Game Service is used only for sign-in'
      })
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  /** 说明行（无箭头） */
  @Builder
  infoRow(cfg: InfoCfg) {
    Row({ space: Space.md }) {
      Image(this.setArt(cfg.icon))
        .width(Space.xxl)
        .height(Space.xxl)
        .objectFit(ImageFit.Contain)
      Column({ space: Space.xs }) {
        Text(this.t(cfg.zh, cfg.en))
          .fontSize(FontSize.sm)
          .fontWeight(FontWeight.Medium)
          .fontColor(Skin.inkColor(this.theme().ink))
        Text(this.t(cfg.subZh, cfg.subEn))
          .fontSize(FontSize.xxs)
          .fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
  }
}

/**
 * ★★★ 2026-11-09 perf-hunter：**AI 诊断卡 · 独立 `@Component`**（从 `SettingsTab` 的 `@Builder` 拆出来）
 *
 * 为什么拆：同一张卡，`@State` 和 `@StorageProp` 两条路都试过 —— **都能"读到真值"、但运行时改值不重绘**
 *   （实测：点击后 `+0.19/0.33/0.46s` 三张截图像素差全 0；而"退出再进设置页"能显示新值）。
 *   ⇒ 判断病根不在状态装饰器，而在"这个 `@Builder` 子树在页面构建完成后不再响应"。
 *   ⇒ 拆成独立组件 = 给它**自己的重建边界**，绕开父级的"不重建"。
 *
 * 数据源：`LocalLLM.sync()` 写 AppStorage（`llmReason/llmInitMs/llmFirstMs/llmCalls/llmReady`），
 *   本组件用 `@StorageProp` 读 —— 组件级订阅，不再依赖父级刷新。
 * 交互：点卡片 = `LocalLLM.retry()`（清缓存+冷却）+ 主动 `init()`（结果由 `sync()` 自动写回）。
 */
@Component
export struct AiDiagCard {
  /** 数据源（与 `core/LocalLLM.ets` 的 `sync()` 键名一一对应） */
  @StorageProp('llmReason') reasonV: string = 'idle';
  @StorageProp('llmInitMs') initMsV: number = 0;
  @StorageProp('llmFirstMs') firstMsV: number = 0;
  @StorageProp('llmCalls') callsV: number = 0;
  @StorageProp('llmReady') readyV: boolean = false;
  /** 主题 / 语言（组件自己的订阅） */
  @StorageProp('themeDark') dark: boolean = false;
  @StorageProp('lang') lang: string = 'zh';
  /** 组件自己的焦点环状态（原来借用 SettingsTab 的 tvFocus） */
  @State private focused: boolean = false;

  /** 标签列固定宽（判据 1829：固定宽标签 + 值，谁都别被压） */
  private static readonly LABEL_W: number = 100;

  private theme(): Theme {
    return this.dark ? Theme.dark() : Theme.light();
  }

  private t(zh: string, en: string): string {
    const observed: string = this.lang;   // ← 渲染依赖声明，别删
    return L(zh, en);
  }

  /** 毫秒显示：0 ⇒ 「—」（0 = 还没发生过，与"很快"要分开看） */
  private diagMs(ms: number): string {
    if (ms <= 0) {
      return '—';
    }
    return Digits(String(ms), this.lang) + ' ms';
  }

  private a11yText(): string {
    return this.t('AI 诊断', 'AI diagnostics') + '。'
      + this.t('模型状态', 'Model status') + ' ' + this.reasonV + '，'
      + this.t('初始化', 'Init') + ' ' + this.diagMs(this.initMsV) + '，'
      + this.t('首字延迟', 'First token') + ' ' + this.diagMs(this.firstMsV) + '，'
      + this.t('问答次数', 'Calls') + ' ' + Digits(String(this.callsV), this.lang) + '，'
      + this.t('规则版已启用', 'Rule-based fallback on') + '。'
      + this.t('点一下刷新', 'Tap to refresh');
  }

  /** 点一下 = 清缓存+冷却，再主动 init 一次（值的变化由 LocalLLM.sync() 写回 AppStorage） */
  private retry(): void {
    LocalLLM.retry();
    LocalLLM.init().then(() => {
      // init 内部（fail()/成功路径）已 sync ⇒ 这里不需要再抄值
    });
  }

  @Builder
  row(zh: string, en: string, value: string) {
    Row({ space: Space.sm }) {
      Text(this.t(zh, en))
        .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
        .width(AiDiagCard.LABEL_W)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .flexShrink(0)
      Text(value)
        .fontSize(FontSize.xs).fontColor(Skin.inkColor(this.theme().ink))
        .fontWeight(FontWeight.Medium)
        .layoutWeight(1)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .flexShrink(0)
  }

  build() {
    Column({ space: Space.xs }) {
      // 标题行：图标 + 标题 + 「点一下刷新」
      Row({ space: Space.md }) {
        Image($r('app.media.ui_robot'))
          .accessibilityLevel('no')
          .width(Space.xxl)
          .height(Space.xxl)
          .objectFit(ImageFit.Contain)
          .flexShrink(0)
        Column({ space: 2 }) {
          Text(this.t('AI 诊断', 'AI diagnostics'))
            .fontSize(FontSize.md).fontWeight(FontWeight.Medium).fontColor(Skin.inkColor(this.theme().ink))
          Text(this.t('点一下刷新', 'Tap to refresh'))
            .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
      }
      .width('100%')
      .flexShrink(0)

      this.row('模型状态', 'Model status', this.reasonV)
      this.row('初始化', 'Init', this.diagMs(this.initMsV))
      this.row('首字延迟', 'First token', this.diagMs(this.firstMsV))
      this.row('问答次数', 'Calls', Digits(String(this.callsV), this.lang))
      // 失败态才显示的自愈提示
      if (!this.readyV) {
        Text(this.t('装好系统模型后，点这里重试', 'After installing the system model, tap here to retry'))
          .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(Skin.inkSoftColor(this.theme().inkFaint)))
          .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      Row({ space: Space.sm }) {
        Text(this.t('规则版已启用', 'Rule-based fallback on'))
          .fontSize(FontSize.xs).fontColor(Palette.success)
          .layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text('✓')
          .accessibilityLevel('no')
          .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(Palette.success)
          .flexShrink(0)
      }
      .width('100%')
      .flexShrink(0)
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(Space.md)
    .margin({ left: Space.lg, right: Space.lg })
    .backgroundColor(Skin.surfaceBg(this.theme().surface))
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
    .accessibilityGroup(true)
    .accessibilityText(this.a11yText())
    .focusable(Tv.on())
    .onFocus(() => { this.focused = true; })
    .onBlur(() => { this.focused = false; })
    .outline(Tv.focusOutline(this.focused))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
      Haptics.tap();
      this.retry();
     }); })
    .onClick(() => {
      Haptics.tap();
      this.retry();
    })
  }
}
