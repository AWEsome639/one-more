/**
 * 说明页 —— 一个页面干两件事
 *   ① 玩法说明（对标项目的 game_guide_screen）：进游戏时点「?」看这一款怎么玩
 *   ② 隐私政策：设置页点「隐私政策」进来
 *
 * 路由参数：
 *   { id: 'akari' }            → 该游戏的玩法说明
 *   { kind: 'privacy' }        → 隐私政策
 *
 * 拾海 2026-10-10
 */

import { TG } from '../core/GameI18n';
import { GameIcons } from '../core/GameIcons';
import { toTrad } from '../core/I18n';
import { router } from '@kit.ArkUI';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Accent } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { Back } from '../core/Back';
// ★★★ 2026-10-16 BUG #26 补完：★ 指南页的游戏名/分类/说明原来用【原文】直接渲染
//   ⇒ 阿语下显示【中文】⇒ 改用 GameRegistry 的本地化助手（GameCard 用的就是这套）
import { findGame, GameMeta, GameCategory, displayName, displayTagline, catLabelEn } from '../core/GameRegistry';
import { HOW_TO, HowTo, howToOf } from '../core/GameHowTo';
import { ProgressStore } from '../core/ProgressStore';
import { Tv } from '../core/Tv';
// ★★★ 2026-10-16 BUG #28：档位进度/次数数字要走 Digits ⇒ 必须导入
//   （★ 铁律 #43 第二次咬我：加了 Digits 用法就必须补 Digits 导入）
import { I18n, L, Digits } from '../core/I18n';
import { ViewTune } from '../core/ViewTune';

/** 模块级取词（不依赖 this）—— 给 categoryTips 这类独立函数用
 *  ★★★ 2026-10-16 实拍阿语指南页抓到 BUG #26：
 *   原来 `return useEN ? en : zh` ⇒ ★ 只有中文/英文两个选项
 *   ⇒ 阿语玩家在指南页看到【英文兜底】（违反奥森「不许英文兜底」铁令）
 *   ⇒ 改成走 L()（真字典，12 语言全覆盖；缺项才退英文）
 *  ⚠️ 第三个参数保留只为【不改 18 处调用点】，实际不再使用
 */
function L2(zh: string, en: string, useEN: boolean): string {
  return L(zh, en);
}

/**
 * ★★★ 2026-10-29（项目 D ③ 诚实标注）：**需要颜色视觉的款**。
 *
 * ★ 2026-11-02（第 842-843 轮清账）：全项目**只靠颜色**的共 14 款，分三类：
 *   · 9 款走 `A11y.glyph` 字母双编码（气泡/色彩洪水/颜色匹配/色彩迷宫/
 *     大师猜谜/西蒙说/视觉搜索联合/倒水排序/威斯康星分类）
 *   · 3 款本就是"可读符号"：hue_sort（色相数字 00~337）、
 *     solitaire（花色 ♠♥♦♣）、visual_search（形近 emoji）
 *   · **2 款确认无法替代**（下面这两个）：
 *       · color_word_match_up（色词匹配 / Stroop）：
 *           「词义与墨色是否一致」—— 看不见墨色就无法作答
 *       · double_trouble（双重麻烦）：
 *           同源，也是 Stroop 变体
 * ★ 不给它们塞假解法（那会毁掉测试本身），而是**诚实说明**：
 *   能玩，但需要正常的颜色辨识能力。
 * ⇒ 这条文案会显示在「?」说明页里。
 */
function colorVisionNote(id: string, en: boolean): string {
  if (id === 'color_word_match_up' || id === 'double_trouble') {
    return L2('这一款需要正常的颜色辨识能力（它考的就是颜色）',
              'This one needs normal colour vision — the colour IS the task.', en);
  }
  return '';
}

/** 分类通用提示 —— 每款游戏的说明 = 它的 tagline + 所属分类的通用玩法 */
function categoryTips(c: GameCategory, en: boolean): string[] {
  if (c === GameCategory.CLASSIC) {
    return [
      L2('点/滑操作，规则简单，玩起来就懂', 'Tap or swipe. Simple rules, obvious once you start.', en),
      L2('有明确胜负判定；通关才有经验', 'Clear win or lose — you earn XP only when you clear.', en),
      L2('右上角 ↻ 可以随时重开这一局', 'Tap ↻ top-right to restart any time.', en)
    ];
  }
  if (c === GameCategory.LOGIC) {
    return [
      L2('点格子填/涂，满足题目给出的数字条件', 'Tap cells to fill or shade until the number clues are satisfied.', en),
      L2('「违规」计数表示当前有几处违反规则，归零即通关', 'The "conflicts" counter shows how many rules are broken. Get it to zero and you win.', en),
      L2('卡住了可以点「换一题」换一个新局面', 'Stuck? Tap "New puzzle" for a fresh board.', en)
    ];
  }
  if (c === GameCategory.MATH) {
    return [
      L2('算就完了 —— 结果对就得分，错会扣时间', 'Just do the maths. Right answers score, wrong ones cost you time.', en),
      L2('多数款有倒计时或步数限制，快比慢强', 'Most have a countdown or a move limit. Fast beats slow.', en),
      L2('心算不稳的话，先在纸上列一下也行', 'Not confident in your head? Scribble it on paper first.', en)
    ];
  }
  if (c === GameCategory.MEMORY) {
    return [
      L2('先「看」后「答」：记住闪现的内容，再按提示回忆', 'Look first, answer after. Remember what flashed up, then recall it.', en),
      L2('答对连续越多，得分越高', 'The longer your streak, the higher the score.', en),
      L2('错了不要紧，重开一局成本很低', 'Getting it wrong is cheap. Just start again.', en)
    ];
  }
  if (c === GameCategory.WORD) {
    return [
      L2('拼词/找词/猜词，考验词汇量与语感', 'Build, find and guess words. Tests vocabulary and feel for language.', en),
      L2('多数款支持逐字母输入，输错可退格', 'Most accept letter-by-letter input, and you can backspace.', en),
      L2('不会的可以跳过，不影响其他题', 'Skip anything you do not know. It will not affect the rest.', en)
    ];
  }
  return [
    L2('观察图形/空间关系，找出规律或路径', 'Study the shapes and space, then find the pattern or the path.', en),
    L2('方向键或点选操作，走到目标即通关', 'Arrow keys or taps. Reach the goal to win.', en),
    L2('步数越少得分越高', 'Fewer moves, higher score.', en)
  ];
}

@Entry
@Component
struct GuidePage {
  /** 游戏图标位图（没有就退手柄） */
  private gameIconRes(gid: string): Resource {
    const r = GameIcons.res(gid);
    return r !== undefined ? r : $r('app.media.ui_gamepad');
  }

  @StorageProp('lang') langCode: string = 'zh';
  /** ★ 2026-10-13（P5）：主题色观察源（本页的 kv 键、强调色都跟主题色） */
  @StorageProp('accent') accentId: string = Palette.primary;
  /** ★ RC763：屏幕色温观察源（暖/冷叠层；'system'/'neutral' 不叠色） */
  @StorageProp('colorTemp') colorTemp: string = 'system';

  @Builder
  tempVeil() {
    if (ViewTune.tempActive(this.colorTemp)) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(ViewTune.tempVeil(this.colorTemp))
        .hitTestBehavior(HitTestMode.None)
        .accessibilityLevel('no')
    }
  }

  /** 取当前语言的文案（必须读 langCode，ArkUI 才认这条依赖） */
  private t(zh: string, en: string): string {
    const observed: string = this.langCode;
    // ★ 2026-10-13（P4）：这里原来是中英二元式 `observed === 'en' ? en : zh` ——
    //   日/韩/西/法/德/葡/俄/意/阿 十种语言全退中文，繁体也被吞。必须走 L()（12 语言 + 简繁转换）。
    return L(zh, en);
  }
  /** 当前主题色（id 可能是 'system'，走 Accent 解析） */
  private accentColor(): string {
    const observed: string = this.accentId;
    return Accent.color(this.accentId);
  }

  @State private meta: GameMeta | undefined = undefined;
  /** ★★★ 2026-11-07 交互死角：智慧屏/键盘焦点环 */
  @State private tvFocus: string = '';

  /** ★ BUG #26：游戏名（★ 先读 langCode 建立 ArkUI 依赖，否则换语言不重算） */
  private gName(): string {
    const observed: string = this.langCode;   // ← 依赖声明，别删
    return this.meta !== undefined ? displayName(this.meta) : '';
  }

  /** ★ BUG #26：游戏说明 */
  private gTagline(): string {
    const observed: string = this.langCode;   // ← 依赖声明，别删
    return this.meta !== undefined ? displayTagline(this.meta) : '';
  }

  /** ★ BUG #26：分类（给 L() 当键用） */
  private catOf(): GameCategory {
    return this.meta !== undefined ? this.meta.category : GameCategory.CLASSIC;
  }
  @State private isPrivacy: boolean = false;
  @State private dark: boolean = false;
  @State private entered: boolean = false;

  aboutToAppear(): void {
    this.dark = AppStorage.get<boolean>('themeDark') ?? false;
    const p: Record<string, Object> = router.getParams() as Record<string, Object>;
    if (p) {
      if (p.kind !== undefined && (p.kind as string) === 'privacy') {
        this.isPrivacy = true;
      }
      if (p.id !== undefined) {
        this.meta = findGame(p.id as string);
      }
    }
    setTimeout(() => {
      this.entered = true;
    }, 30);
  }

  private theme(): Theme {
    return this.dark ? Theme.dark() : Theme.light();
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
    Column() {
      // 顶栏
      Row({ space: Space.md }) {
        Text(this.rtl() ? '›' : '‹')
          .accessibilityText(this.t('返回', 'Back'))
          .fontSize(30).fontColor(this.theme().ink)
          .width(44).height(44).textAlign(TextAlign.Center)
          .backgroundColor(this.theme().surface).borderRadius(Radius.full)
          .shadow(Shadow.card)
          // ★ 2026-10-19 自查 A6：这个返回键原来点了没反馈、也没触感
          //   （GameHost 顶栏那个有 IconPress 缩放，这里补齐一致的手感）
          .stateStyles({
            pressed: { .scale({ x: 0.9, y: 0.9 }).opacity(0.85) },
            normal: { .scale({ x: 1, y: 1 }).opacity(1) }
          })
          // ★★★ 2026-11-07 交互死角：Text 上的 onClick 默认不可聚焦 ⇒ 电视/键盘选不中返回键
          .accessibilityText(this.t('返回', 'Back'))
          .accessibilityLevel('yes')
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'G185'; })
          .onBlur(() => { if (this.tvFocus === 'G185') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'G185', Radius.full))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); Back.go(); }); })
          .onClick(() => {
            Haptics.tap();
            Back.go();
          })
        Text(this.isPrivacy ? this.t('隐私政策', 'Privacy policy') : TG('怎么玩'))
          .fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
          .fontColor(this.theme().ink)
          .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: Space.lg, right: Space.lg, top: Space.xl, bottom: Space.md })

      Scroll() {
        Column({ space: Space.lg }) {
          // ★ 2026-10-19：两块内容切换原来是"啪"一下换掉
          //   ⇒ 各自包一层带过渡的 Column（淡入 + 轻微上浮），跟全应用进场语言一致
          if (this.isPrivacy) {
            Column({ space: Space.lg }) {
              this.privacyBody()
            }
            .width('100%')
            .transition(TransitionEffect.OPACITY
              .animation({ duration: Motion.base, curve: Motion.spring() })
              .combine(TransitionEffect.translate({ y: 8 })
                .animation({ duration: Motion.base, curve: Motion.spring() })))
          } else {
            Column({ space: Space.lg }) {
              this.guideBody()
            }
            .width('100%')
            .transition(TransitionEffect.OPACITY
              .animation({ duration: Motion.base, curve: Motion.spring() })
              .combine(TransitionEffect.translate({ y: 8 })
                .animation({ duration: Motion.base, curve: Motion.spring() })))
          }
        }
        .width('100%')
        .padding({ left: Space.lg, right: Space.lg, bottom: Space.xxxl })
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.theme().bg)
    .opacity(this.entered ? 1 : 0)
    .translate({ y: this.entered ? 0 : 12 })
    .animation({ duration: Motion.slow, curve: Motion.spring() })
    // ★★★ 2026-11-08 RTL：这是独立路由（不在 Index 子树里），方向要自己声明。
    //   用 this.rtl() 而不是直接 I18n.isRTL()：后者是静态缓存，ArkUI 看不到依赖。
    .direction(this.rtl() ? Direction.Rtl : Direction.Ltr)
      if (ViewTune.tempActive(this.colorTemp)) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(ViewTune.tempVeil(this.colorTemp))
          .hitTestBehavior(HitTestMode.None)
          .accessibilityLevel('no')
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
      }
    }
    .width('100%').height('100%')
  }

  /** ★ 2026-11-08 RTL 判据 —— `const observed` 是渲染依赖声明，别删 */
  private rtl(): boolean {
    const observed: string = this.langCode;   // ← 依赖声明，别删
    return I18n.isRTL();
  }

  // ───────────── 玩法说明 ─────────────

  @Builder
  guideBody() {
    // 游戏头卡
    Row({ space: Space.md }) {
      Image(this.gameIconRes(this.meta !== undefined ? this.meta.id : '')).objectFit(ImageFit.Contain)
        .width(64).height(64)
        .backgroundColor(this.theme().surfaceAlt)
        .borderRadius(Radius.md)
      Column({ space: 4 }) {
        Text(this.meta ? this.gName() : '')
          .fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
          .fontColor(this.theme().ink)
        // ★ BUG #26：分类原来显示【中文原文】⇒ 走 L() + catLabelEn()
        Text(this.meta ? L(this.catOf(), catLabelEn(this.catOf())) : '')
          .fontSize(FontSize.xs).fontColor(Accent.textOn(this.theme().isDark, this.accentColor()))
          .padding({ left: Space.tiny, right: Space.tiny, top: Space.xxs, bottom: Space.xxs })
          .backgroundColor(Palette.tint('1A'))
          .borderRadius(Radius.full)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding(Space.md)
    .backgroundColor(this.theme().surface)
    .borderRadius(Radius.lg)
    .shadow(Shadow.card)

    // 一句话玩法
    Column({ space: Space.sm }) {
      Text(this.t('一句话', 'In one line')).fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
      Text(this.meta ? this.gTagline() : '')
        .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.theme().ink)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(Space.md)
    .backgroundColor(this.theme().surface)
    .borderRadius(Radius.lg)
    .shadow(Shadow.card)

    // ★ 2026-12-09（奥森学习反馈）：首屏先给「第一步」，其余规则放后面
    Column({ space: Space.xs }) {
      Text(this.t('第一步', 'First step')).fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
      Row({ space: Space.sm }) {
        Text('1').fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .fontColor(Accent.inkOn(this.accentColor()))
          .width(22).height(22).textAlign(TextAlign.Center)
          .backgroundColor(this.accentColor()).borderRadius(Radius.full)
        Text(this.firstStep())
          .fontSize(FontSize.md).fontWeight(FontWeight.Medium)
          .fontColor(this.theme().ink).layoutWeight(1)
      }.width('100%').alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(Space.md)
    .backgroundColor(this.theme().surface)
    .borderRadius(Radius.lg)
    .shadow(Shadow.card)
    .borderWidth(2).borderColor(this.accentColor())

    // 玩法要点
    Column({ space: Space.md }) {
      // ★ 2026-11-02：有具体玩法要点时标题叫「玩法要点」，否则诚实叫「通用玩法」
      Text(this.meta !== undefined && howToOf(this.meta.id) !== null
        ? TG('玩法要点')
        : TG('通用玩法')).fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
      ForEach(this.restTips(), (t: string, i: number) => {
        Row({ space: Space.sm }) {
          Text(Digits(String(i + 2), this.langCode))
            .fontSize(FontSize.xs).fontColor(Accent.inkOn(this.accentColor()))
            .width(20).height(20).textAlign(TextAlign.Center)
            .backgroundColor(this.accentColor())
            .borderRadius(Radius.full)
          Text(t)
            .fontSize(FontSize.sm).fontColor(this.theme().inkSoft)
            .layoutWeight(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
      }, (t: string) => t)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(Space.md)
    .backgroundColor(this.theme().surface)
    .borderRadius(Radius.lg)
    .shadow(Shadow.card)

    // 通用操作
    Column({ space: Space.sm }) {
      this.tierRow(this.meta !== undefined ? this.meta.id : "")
      Text(TG('通用操作')).fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
      this.kv(TG('↻ 右上角'), '↻ top right', TG('重开这一局'), 'Restart this round')
      this.kv(TG('‹ 左上角'), '‹ top left', TG('返回游戏列表'), 'Back to the game list')
      this.kv('⭐', '⭐', TG('收藏这一款（在游戏页右上角）'), 'Save this game (top right of a game page)')
      this.kv(TG('结算弹窗'), 'Result sheet', TG('可得经验值，等级会涨'), 'Earns XP and levels you up')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(Space.md)
    .backgroundColor(this.theme().surface)
    .borderRadius(Radius.lg)
    .shadow(Shadow.card)

    Button(this.t('开始玩', 'Start playing'))
      .fontSize(FontSize.md).fontColor(Accent.inkOn(this.accentColor()))
      .backgroundColor(this.accentColor()).borderRadius(Radius.md)
      .width('100%').height(46)
      .accessibilityGroup(true)
      .accessibilityText(this.t('开始玩', 'Start playing'))
      .accessibilityLevel('yes')
      .onClick(() => {
        Haptics.tap();   // ★ 2026-10-19 按压反馈
        Back.go();
      })
  }

  /** 当前语言的多语言要点；没填或条数不一致 ⇒ null（调用方回退 en） */
  /** 第一步：只留「现在该做什么」 */
  private firstStep(): string {
    const ts: string[] = this.tips();
    if (ts.length > 0) { return ts[0]; }
    return this.meta ? this.gTagline() : '';
  }

  /** 除第一步外的其余规则 */
  private restTips(): string[] {
    const ts: string[] = this.tips();
    return ts.length > 1 ? ts.slice(1) : [];
  }

  private tipsForLang(h: HowTo): string[] | null {
    const lang: string = this.langCode;
    let arr: string[] | undefined = undefined;
    if (lang === 'ja') {
      arr = h.ja;
    } else if (lang === 'ko') {
      arr = h.ko;
    } else if (lang === 'es') {
      arr = h.es;
    } else if (lang === 'fr') {
      arr = h.fr;
    } else if (lang === 'de') {
      arr = h.de;
    } else if (lang === 'pt') {
      arr = h.pt;
    } else if (lang === 'ru') {
      arr = h.ru;
    } else if (lang === 'it') {
      arr = h.it;
    } else if (lang === 'ar') {
      arr = h.ar;
    } else if (lang === 'tr') {
      arr = h.tr;
    } else if (lang === 'vi') {
      arr = h.vi;
    } else if (lang === 'id') {
      arr = h.id;
    } else if (lang === 'hi') {
      arr = h.hi;
    } else if (lang === 'nl') {
      arr = h.nl;
    } else if (lang === 'pl') {
      arr = h.pl;
    } else if (lang === 'uk') {
      arr = h.uk;
    } else if (lang === 'sv') {
      arr = h.sv;
    } else if (lang === 'da') {
      arr = h.da;
    } else if (lang === 'nb') {
      arr = h.nb;
    } else if (lang === 'ms') {
      arr = h.ms;
    } else if (lang === 'el') {
      arr = h.el;
    } else if (lang === 'fi') {
      arr = h.fi;
    } else if (lang === 'cs') {
      arr = h.cs;
    } else if (lang === 'ro') {
      arr = h.ro;
    } else if (lang === 'fil') {
      arr = h.fil;
    } else if (lang === 'fa') {
      arr = h.fa;
    } else if (lang === 'ur') {
      arr = h.ur;
    } else if (lang === 'he') {
      arr = h.he;
    } else if (lang === 'mr') {
      arr = h.mr;
    }
    if (arr === undefined || arr.length !== h.zh.length) {
      return null;
    }
    return arr;
  }

  private tips(): string[] {
    const m: GameMeta | undefined = this.meta;
    if (m === undefined) {
      return [TG('选一款游戏开始吧')];
    }
    const out: string[] = [];
    // ★★★ 2026-11-02（第 833 轮）：**有具体玩法要点就用它**，没有再退回通用提示。
    //   数据源 `core/GameHowTo.ets`（每条都读源码确认过，不凭名字猜）。
    //   ⇒ 没条目的游戏自动降级到「通用玩法」，不显示空白。
    const h: HowTo | null = howToOf(m.id);
    if (h !== null) {
      const isZh: boolean = this.langCode === 'zh' || this.langCode === 'zh-Hant';
      // ★ 2026-11-29：玩法要点只有 zh/en 两套；繁中用户原来拿到简体。
      //   复用既有 简→繁 转换器（与界面同一套表），让 355 条要点在繁中下也是繁体。
      const isHant: boolean = this.langCode === 'zh-Hant';
      // ★★★ 2026-12-02：新增 9 语言槽位——当前语言有译文就用它，没有才回退 en。
      //   （翻译可按语言/按游戏增量填，见 docs/翻译-355款-方案.md）
      const localized: string[] | null = this.tipsForLang(h);
      const arr: string[] = isZh ? h.zh : (localized !== null ? localized : h.en);
      for (let i = 0; i < arr.length; i++) {
        out.push(isHant ? toTrad(arr[i]) : arr[i]);
      }
      const note0: string = colorVisionNote(m.id, !(this.langCode === 'zh' || this.langCode === 'zh-Hant'));
      if (note0.length > 0) {
        out.push(note0);
      }
      return out;
    }
    // ★★★ 2026-11-01（第 829 轮）**真机看出来一个内容缺陷**：
    //   这里原来把 tagline 作为「玩法要点」①，而它**上面「一句话」已经原样显示过一次**
    //   ⇒ 4 条要点里第 1 条是纯重复，剩下 3 条是**分类通用提示**
    //     （「点/滑操作」「有明确胜负判定」「右上角 ↻ 重开」）
    //   ⇒ 玩家看完还是不知道"这款游戏具体怎么玩"。
    //   本轮处理：**去掉重复**，并把标题从「玩法要点」改成「通用玩法」——
    //   它本来就不是"这款的要点"，改标题是不让界面说谎（判据 114 的同一原则）。
    //   ⚠️ 真正的"每款详细教学"是**未完成的产品需求**（355 款 × 3~5 条 × 10 语言），
    //      已记入台账待办，不在这里假装做到了。
    // ★ 非中文系一律用英文提示（以前只判 'en'，日语/韩语下会残留中文）
    const zhLike: boolean = this.langCode === 'zh' || this.langCode === 'zh-Hant';
    const t: string[] = categoryTips(m.category, !zhLike);
    for (let i = 0; i < t.length; i++) {
      out.push(t[i]);
    }
    // ★ 2026-10-29（项目 D ③ 诚实标注）：两款 Stroop 类**确认无法做色盲替代**，
    //   在说明页里明说「这一款需要正常的颜色辨识能力」——
    //   不给假解法，也不假装它无障碍。
    const note: string = colorVisionNote(m.id, !zhLike);
    if (note.length > 0) {
      out.push(note);
    }
    return out;
  }

  /** 这款游戏的 4 档成就进度 */
  @Builder
  tierRow(gid: string) {
    Column({ space: 6 }) {
      Row() {
        Text(TG('这款的成就'))
          .fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
        Blank()
        // ★ BUG #25 同源：档位进度数字没走 Digits ⇒ 阿语下是西文
        Text(Digits(String(ProgressStore.tierOf(gid)), this.langCode) + ' / ' +
          Digits('4', this.langCode))
          .fontSize(FontSize.xs).fontColor(Accent.textOn(this.theme().isDark, Palette.amber)).fontWeight(FontWeight.Bold)
      }
      .width('100%')
      Row({ space: Space.sm }) {
        ForEach([0, 1, 2, 3], (i: number) => {
          Column({ space: 2 }) {
            Image(ProgressStore.tierOf(gid) > i ? $r('app.media.ui_medal') : $r('app.media.ui_lock'))
              .width(18).height(18).objectFit(ImageFit.Contain)
            // ★★★ 2026-10-16 BUG #28：原来是
            //   `langCode === 'zh' ? 中文 : (zh-Hant ? toTrad : 英文)` ⇒ ★ 只有三个分支！
            //   ⇒ 日/韩/法/德/西/俄/阿/葡/意 九种语言全看到【英文档位名】
            //   ⇒ 改走 L()（真字典 12 语言）；字典缺项才退英文
            Text(L(ProgressStore.TIER_NAME[i][0], ProgressStore.TIER_NAME[i][1]))
              .fontSize(FontSize.micro)
              .fontColor(ProgressStore.tierOf(gid) > i ? this.theme().ink : this.theme().inkFaint)
            // ★★★ 2026-11-08（P2-2 **倒挂**）：原来分子用的是"这款的总通关次数"，
            //   而 4 格共用同一个数 ⇒ 通了 60 次时会显示 `60/1`、`60/10`、`60/50`、`60/100`，
            //   前三格都是"超额"的倒挂写法，看着像 bug。
            //   ⇒ 分子**封顶在本档门槛**：已达成的档显示 `1/1`、`10/10`、`50/50`（"这档满了"），
            //     未达成的档才是真实的 `x/need`。信息量不变，但读起来不再倒退。
            Text(Digits(String(ProgressStore.tierOf(gid) > i
                ? ProgressStore.TIER_NEED[i]
                : ProgressStore.clearsOf(gid)), this.langCode) + '/' +
              Digits(String(ProgressStore.TIER_NEED[i]), this.langCode))
              .fontSize(FontSize.micro).fontColor(this.theme().inkFaint)
          }
          .layoutWeight(1)
        }, (i: number) => 'tier' + i)
      }
      .width('100%')
    }
    .width('100%')
    .padding(Space.md)
    .backgroundColor(this.theme().surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  @Builder
  /**
   * 键值行
   * ★ 只收**字面量对** (zh, en)，翻译在 Builder 内部做 ——
   *   `@Builder` 的参数会被 ArkUI 记忆化，传算好的字符串时换语言不重建。
   */
  kv(kZh: string, kEn: string, vZh: string, vEn: string) {
    // ★★★ 2026-12-02 法语真机：调用点传入的已经是 TG() 译好的串（GameI18n 10 语言），
    //   这里再 this.t() 一次会因为「法文串不是 I18n 的中文 key」而**退回英文**
    //   ⇒ 直接渲染传入值；语言切换时 build 重跑、TG 值变化，Builder 参数随之变化会重建。
    Row({ space: Space.sm }) {
      Text(kZh).fontSize(FontSize.xs).fontColor(Accent.textOn(this.theme().isDark, this.accentColor())).width(88)
      Text(vZh).fontSize(FontSize.sm).fontColor(this.theme().inkSoft).layoutWeight(1)
    }
    .width('100%')
  }

  // ───────────── 隐私政策 ─────────────

  @Builder
  privacyBody() {
    Column({ space: Space.md }) {
      Text(this.t('一句话', 'In one line'))
        .fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
      Text(this.t('「One More」不采集你的个人信息，也不上传你的游戏记录。所有记录只存在你自己的手机里。需联网的只有两项：局域网对战、华为游戏服务的账号校验。', '"One More" does not collect your personal information and never uploads your game records. Everything stays on your device. Only two features use the network: LAN play and Huawei Game Service account check.'))
        .fontSize(FontSize.md).fontWeight(FontWeight.Bold)
        .fontColor(this.theme().ink)
        .lineHeight(24)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(Space.md)
    .backgroundColor(this.theme().surface)
    .borderRadius(Radius.lg)
    .shadow(Shadow.card)

    this.sec('一、我们不收集哪些信息', '1. What we do not collect', '本应用不收集、不存储、不传输：姓名/手机号/邮箱等身份信息、通讯录、通话记录、短信、位置信息、相册与相机内容、麦克风内容、设备标识符（IMEI/OAID/MAC）、应用安装列表、剪贴板、网络访问记录。\n\n关于网络权限：本应用**只申请了网络权限与 Wi-Fi 信息两项**，用于两件事：① **「局域网对战」** —— 让同一 Wi-Fi 下的两台设备互相找到并直连；② **华为游戏服务的账号校验** —— 应用市场对游戏类目的合规要求（防沉迷），由华为 SDK 完成，本应用不接触校验内容。**除此之外**，本应用未申请位置、相机、麦克风、通讯录、日历、电话、短信、存储读写等任何敏感权限。\n\n局域网对战**不经过任何服务器**：消息只在同一 Wi-Fi 内的两台设备之间直接传输，一局结束即断开。其余 353 款游戏与全部记录、统计**完全离线**，飞行模式下照常可玩。', 'This app does not collect, store or transmit: identity information such as your name, phone number or email; contacts; call logs; text messages; location; photos or camera content; microphone content; device identifiers (IMEI / OAID / MAC); your list of installed apps; the clipboard; or any record of network access.\n\nAbout network access: this app requests only two permissions — network and Wi-Fi information — and uses them solely for LAN play, so two devices on the same Wi-Fi can find each other and connect directly. Beyond that, no location, camera, microphone, contacts, calendar, phone, SMS or storage permissions are requested.\n\nLAN play never connects to the internet and never uploads anything: messages travel directly between the two devices on your Wi-Fi and the connection closes when the round ends. The other 353 games, along with all records and statistics, stay completely offline and work in airplane mode.')

    this.sec('二、应用会在本地保存什么', '2. What is stored on your device', '为了让「等级」「连胜」「今日打卡」正常工作，本应用会在你手机上存下这些：累计经验值、各游戏通关次数与最佳成绩、连胜天数、最近一次游玩日期、深色模式开关、收藏与最近玩过的游戏。\n\n这些数据只存在应用自己的文件夹里，别的应用读不到；不会传到任何服务器；不含任何能认出你是谁的信息；把应用卸载掉，它们就一起没了。', 'To make Level, Streak and the Daily Pick work, the app stores these on your phone: total XP, clears and best scores per game, streak days, the date you last played, the dark-mode switch, your saves and recently played games.\n\nThis data lives only inside the app own folder, so no other app can read it. It is never sent to any server, it contains nothing that could identify you, and uninstalling the app removes it all.')

    this.sec('三、第三方服务', '3. Third-party services', '本应用只接入了一个第三方组件：**华为 Game Service Kit** —— 用于上面提到的账号校验，属应用市场对游戏类目的合规要求。除此之外没有接入任何其他 SDK（SDK 就是别人写好的代码包）—— 没有广告的、没有统计分析的、没有崩溃上报的、没有社交分享的、没有支付的、也没有推送的。\n\n本应用不含任何广告，不含任何内购，不产生任何费用。', 'The app includes no third-party SDKs (an SDK is a pre-written code package) — none for ads, none for analytics, none for crash reporting, none for social sharing, none for payments and none for push notifications.\n\nThe app has no ads, no in-app purchases and costs nothing.')

    this.sec('四、桌面服务卡片', '4. Home screen widget', '本应用提供桌面服务卡片（显示等级、连胜与今日打卡状态）。卡片读取的数据与主应用完全相同，均来自上述本地存储，不涉及任何额外的信息收集或网络传输。', 'The app offers a home-screen widget showing your level, streak and daily check-in. The widget reads exactly the same data as the main app, all of it from the local storage described above, and involves no extra data collection or network transfer.')

    this.sec('五、未成年人保护', '5. Protection of minors', '本应用为全年龄向休闲益智游戏合集，内容为经典益智玩法（数字合并、扫雷、数独等），不含暴力、色情、赌博、恐怖或其他不适宜内容，不含社交功能，不含用户间交流，不含任何付费项目。由于不收集任何个人信息，因此不存在未成年人个人信息被收集的风险。', 'This is an all-ages collection of classic puzzle games (number merging, minesweeper, sudoku and so on). It contains no violence, sexual content, gambling, horror or anything else unsuitable, no social features, no user-to-user messaging and no paid items. Because no personal information is collected at all, there is no risk of personal information from a minor being gathered.')

    this.sec('六、你的权利', '6. Your rights', '你对自己的本地数据拥有完全控制权：\n· 清除数据：系统「设置 → 应用 → One More → 存储 → 清除数据」\n· 彻底删除：卸载应用即可\n· 也可以在应用「设置 → 重置进度」里一键清空', 'You have full control over your local data:\n· Clear data: Settings → Apps → One More → Storage → Clear data\n· Delete completely: uninstall the app\n· Or use Reset progress inside the app to wipe everything in one tap')

    this.sec('七、合规声明', '7. Compliance', '本应用为个人开发者独立开发的休闲益智游戏合集：\n· 全部代码为原创编写（ArkTS / ArkUI 原生开发）\n· 玩法均为公有领域的经典益智玩法\n· 未复制、未改编任何第三方项目的代码、美术资源或名称\n· 未使用任何第三方依赖库\n· 图标与界面视觉均为原创设计', 'This is a casual puzzle collection independently developed by a solo developer:\n· All code is originally written (native ArkTS / ArkUI)\n· All gameplay comes from classic puzzles in the public domain\n· No code, artwork or name from any third-party project has been copied or adapted\n· No third-party dependency libraries are used\n· The icon and all interface visuals are original designs')

    Text(TG('最后更新：2026 年 10 月 13 日'))
      .fontSize(FontSize.xxs).fontColor(this.theme().inkFaint)
      .width('100%').textAlign(TextAlign.Center)
      .margin({ top: Space.md })
  }

  @Builder
  /** 小节卡（同上：字面量对进，内部算） */
  sec(titleZh: string, titleEn: string, bodyZh: string, bodyEn: string) {
    Column({ space: Space.sm }) {
      // ★ 判据 1744：隐私政策要 10 语言（不是中英双语）—— TG 查 DICT，
      //   字典里有整段翻译就直接用；没有时 TG 内部会回退中文（EN 模式下会退英文由 TG 处理）
      Text(TG(titleZh)).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
        .fontColor(this.theme().ink)
      Text(TG(bodyZh)).fontSize(FontSize.sm).fontColor(this.theme().inkSoft)
        .lineHeight(22)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(Space.md)
    .backgroundColor(this.theme().surface)
    .borderRadius(Radius.lg)
    .shadow(Shadow.card)
  }
}
