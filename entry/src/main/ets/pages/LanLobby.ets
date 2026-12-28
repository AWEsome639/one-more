/**
 * 局域网对战大厅
 *
 * 流程：进页面 → 自动扫一遍 → 列出手机会（房主）→ 点「加入」；或点「开个房间」当房主。
 * 只列**同一个 Wi-Fi** 下、且**开的是同一款游戏**的房间。
 *
 * 拾海 2026-10-11
 */

import { LengthMetrics } from '@kit.ArkUI';
import { TG } from '../core/GameI18n';
import { Bp } from '../core/Bp';
import { router } from '@kit.ArkUI';
import { FontSize, Space, Radius, Palette, Theme, Shadow, Layout, Accent, Cell } from '../core/Design';
import { Lan, LanRoom, LanMsg } from '../core/Lan';
import { LanRace, RaceScore } from '../core/LanRace';
import { LanMatch } from '../core/LanMatch';
import { GAMES, GameMeta, findGame, displayName } from '../core/GameRegistry';
import { Haptics } from '../core/Haptics';
import { Back } from '../core/Back';
import { I18n, L, Digits } from '../core/I18n';
import { Tv } from '../core/Tv';
import { ViewTune } from '../core/ViewTune';

/** 可联机的游戏（回合制对战型） */
// ★ P12（2026-10-13）：奥森要求「合适的都能加上」。
//   接一款只需 4 个调用（setHandler / isActive+myTurn / record），引擎通用不用改 —— 见《联机扩围-交接配方.md》
const LAN_GAMES: string[] = [
  'rps',                       // 石头剪刀布（2026-12-16：承诺-揭示 c<h>/m<p>/r<p:salt>/k；host 先手承诺 / guest 后手出拳；同时出拳不可偷看）
  'thirty',                     // 抢三十（2026-12-16：逐步回合 m<k>；host 先手 / guest 后手；喊到 30 最后一步也发）
  'shutbox',                   // 关盒（2026-12-16：回合结果 w／b<剩余点数和>；host 先手 / guest 后手；都爆各自结算）
  'farkle',                     // 贪心骰子（2026-12-16：回合结果 b<得分>[!]/x；host 先手 / guest 后手）
  'old_maid',                   // 抽乌龟（2026-12-15：共享种子确定性发牌；整回合打包 t<下标,…>[!]，host 先手）
  'go_fish',                    // 钓鱼（2026-12-15：共享种子确定性发牌；整回合打包 t<a0,a4..>[!]，host 先手）
  'crazy_eights',              // 变色出牌（2026-12-15：共享种子确定性发牌；p<牌>/p<8>-<花色>/d；host 先手 / guest 后手）
  'yahtzee',                 // 快艇骰子（2026-12-15：s<类别>-<五骰>，host 先手 / guest 后手；接收方复算分数）
  'chomp',                   // 毒方块（2026-12-15：c<行>-<列>，host 先手 / guest 后手）
  'domineering',           // 纵衡棋（2026-12-15：p<anchor>，host 执竖 / guest 执横）
  'abalone',               // 阿巴龙（2026-12-15：m<尾子>-<方向>-<组大小>，host 执黑 / guest 执白）
  'kalah',                // 卡拉哈（2026-12-15：m坑号，host 执下方 / guest 执上方）
  'tafl',                 // 维京棋（2026-12-14：m起点-落点，双方各执一方）
  'konane',               // 孔纳内（2026-12-14：b取黑 / w取白 / j跳）
  'breakthrough',         // 突破（2026-12-14：m起点-落点）
  'amazons',              // 亚马逊棋（2026-12-14：m起点-落点-箭位）
  'tic_tac_toe', 'connect_four', 'reversi', 'nim',
  'mancala',      // 播棋（P12 新增：连走用空过包 'P' 补偿）
  'gomoku',       // 五子棋（P12 新增：绝对坐标，直接传下标）
  'checkers',      // 跳棋（P12 新增：180° 旋转映射 + 连吃用 'P' 补偿）
  'go9',          // 9 路围棋（2026-10-13 新增：'P' 是真·停一手，重开翻手单独用 'F'）
  'tidal_four',   // 潮汐四连（2026-12-06：d列 / p行,方向 两种动作）
  'dots_boxes',   // 点格棋（2026-12-07：h行,列 / v行,列）
  'quoridor',     // 步步设墙（2026-12-07：m行,列 / w横竖,行,列）
  'quarto',       // 四性棋（2026-12-07：c选子 / p落子）
  'ultimate_tic_tac_toe',  // 终极井字棋（2026-12-08：m格编号）
  'sim',                  // 涂边（2026-12-09：e 边编号）
  'order_chaos',          // 秩序与混沌（2026-12-09：s 符号 + 格号）
  'nine_holes',           // 九孔棋（2026-12-09：p 摆子 / m 起点,终点）
  'hex',                  // 六角连（2026-12-09：c 格号）
  'yavalath',             // 雅瓦拉特（2026-12-09：y 格号）
  'santorini',            // 圣托里尼（2026-12-09：p 放置 / m 起点,终点,建造）
  'oware',                // 奥瓦雷（2026-12-09：s 坑号）
  'alquerque',            // 阿尔克克（2026-12-09：a 起点,终点）
  'y_game',               // Y 棋（2026-12-09：y 点号）
  'dominoes',             // 多米诺（2026-12-09：d 牌 / x 摸牌 / p 停手）
  'chess',                // 国际象棋（2026-12-09：f,t,promo,flag）
  'xiangqi',              // 中国象棋（2026-12-09：from,to）
  'draughts', 'backgammon',             // 国际跳棋（2026-12-09：from|tos|caps）
  'jungle',               // 斗兽棋（2026-12-09：from,to）
  'nine_morris',          // 九子棋（2026-12-09：p/m/r 动作）
  'pentago',              // 推转五子（2026-12-09：p/r 两步）
  'chinese_checkers',     // 中国跳棋（2026-12-09：from,to）
  'haul',                 // 搬山（2026-12-09：动作串）
  'ludo',                 // 飞行棋（2026-12-09：idx,dice）
  'shogi',                // 将棋（2026-12-09：m/d 动作）
  'junqi',                // 军棋（2026-12-09：种子发牌 + from,to）
  'banqi',                // 暗棋（2026-12-09：种子发牌 + 翻/走/吃）
  'junqi4',               // 四国军棋（2026-12-09：种子发牌 + AI 座位 1/3）
  'gobblet',              // 吞噬井字棋（2026-12-18：m<from>,<size>,<to>；from=-1 手牌；房主=红先手 / 加入方=蓝；GOBBLETLANTEST）
  'yote',                 // 约特棋（2026-12-19：m<kind>,<from>,<to>,<bonus>；kind 0 落子/1 走步/2 跳吃，bonus=-1 无额外移除 target；房主=紫先手/加入方=琥珀后手；YOTELANTEST）
];

@Entry
@Component
struct LanLobby {
  @StorageProp('themeDark') dark: boolean = false;
  @StorageProp('lang') langCode: string = 'zh';
  /** ★ 2026-10-13（P5）：主题色观察源 —— 设置页改色，本页立刻跟 */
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
  @State private scanning: boolean = true;
  @State private rooms: LanRoom[] = [];
  @State private picked: string = 'tic_tac_toe';
  @State private status: string = '';
  @State private connected: boolean = false;
  @State private chat: string = '';
  @State private manualIp: string = '';
  @State private manualPort: string = '';   // ★ 留空 —— 有默认值时输入会追加在后面，清不掉
  // ★ 竞速模式（奥森 2026-10-13：「所有游戏都可以比速度」）
  @State private raceMode: boolean = false;   // 是否在竞速模式
  @State private raceTick: number = 0;        // 排名变化时 +1 ⇒ 驱动重绘（拱 LanRace 的静态状态）
  /**
   * ★★★ 2026-11-07 交互死角修复：智慧屏/键盘焦点环的「当前焦点是谁」。
   *
   * 为什么本页需要它：本页有两个**玩家必用**的操作挂在 `Text` 上而不是 `Button` 上
   *   —— 顶部「重扫」、手动连房间的「连接」。`Text` + `onClick` 在 ArkUI 里
   *   **默认不可聚焦** ⇒ TV 遥控器/键盘根本选不到 ⇒ 电视上等于开不了房、进不去别人的房间。
   * 照抄 `components/GamesTab.ets:1674-1688`「随机来一局」卡的三件套：
   *   `.focusable(Tv.on())` + `.onFocus/.onBlur` + `.outline(focusOutline)` + `.onKeyEvent(Tv.handleKey)`。
   * 文案里的 L14xx 只是焦点标识串（同一页内唯一即可），不参与业务。
   */
  @State private tvFocus: string = '';

  /** 当前主题色（id 可能是 'system'，一律走 Accent 解析） */
  private accentColor(): string {
    const observed: string = this.accentId;
    return Accent.color(this.accentId);
  }

  private t(zh: string, en: string): string {
    const observed: string = this.langCode;
    // ★ 2026-10-13（P4）：这里原来是中英二元式 `observed === 'en' ? en : zh` ——
    //   日/韩/西/法/德/葡/俄/意/阿 十种语言全退中文，繁体也被吞。必须走 L()（12 语言 + 简繁转换）。
    return L(zh, en);
  }

  private theme(): Theme {
    return this.dark ? Theme.dark() : Theme.light();
  }

  aboutToAppear(): void {
    // ★ 2026-11-26（P1）：对手掉线要有提示，不能永远「等对手落子…」
    Lan.onPeerGone = () => {
      this.status = TG('对手已离开');
      LanMatch.end();
      try {
        const st = router.getState();
        if (st !== undefined && st.name === 'GameHost') {
          router.back();
        }
      } catch (e) {
      }
    };
    this.doScan();
  }

  aboutToDisappear(): void {
    Lan.onPeerGone = () => {};   // ★ 不让旧页面继续收通知
    LanMatch.end();
    Lan.closeAll();
  }

  private async doScan(): Promise<void> {
    this.scanning = true;
    this.status = TG('正在找同一 Wi-Fi 下的房间…');
    const found: LanRoom[] = await Lan.scan();
    this.rooms = found;
    this.scanning = false;
    this.status = found.length === 0
      ? TG('没找到房间 —— 让对手点「开个房间」')
      : '';
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
    // ★★ 2026-10-14 修复（奥森：「让每个长列表都变得可以滑动」）：
    //    本页原本没有 Scroll ⇒ 内容超一屏就滚不动（玩家列表 + 实时排名会溢出）
    Scroll() {
    Column({ space: Space.md }) {
      // 顶栏
      Row() {
        Text(this.rtl() ? '›' : '‹').fontSize(FontSize.xl).fontColor(this.theme().ink)
          .accessibilityText(this.t('返回', 'Back'))
          .width(Layout.touchMin).height(Layout.touchMin).textAlign(TextAlign.Center)
          // ★ 2026-10-19 奥森：「整个游戏必要的地方都要有细腻的按压反馈（合适的振动）」
          .stateStyles({
            pressed: { .scale({ x: 0.9, y: 0.9 }).opacity(0.85) },
            normal: { .scale({ x: 1, y: 1 }).opacity(1) }
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'LL114'; })
          .onBlur(() => { if (this.tvFocus === 'LL114') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'LL114'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
                        Haptics.tap();
            Back.go();
          
          }); })
          .onClick(() => {
            Haptics.tap();
            Back.go();
          })
        Text(this.t('局域网对战', 'LAN Play')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme().ink).layoutWeight(1)
        Text(TG('重扫')).fontSize(FontSize.xs).fontColor(Accent.textOn(this.theme().isDark, this.accentColor()))
          .padding(Space.sm)
          // ★★★ 2026-11-07 交互死角：Text + onClick 默认不可聚焦 ⇒ TV/键盘选不中。
          //   补焦点三件套（同 GamesTab:1674-1688）+ 读屏文案。
          .accessibilityText(TG('重新扫描局域网内的房间'))
          .accessibilityLevel('yes')
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L110'; })
          .onBlur(() => { if (this.tvFocus === 'L110') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L110'))
          .onKeyEvent((e: KeyEvent) => {
            Tv.handleKey(e, () => { this.doScan(); });
          })
          .onClick(() => this.doScan())
      }
      .width('100%').padding({ left: Space.sm, right: Space.md, top: Space.xl })

      Text(TG('同一 Wi-Fi 下的两台设备直接对局 —— 没有服务器，不上传任何数据'))
        .fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
        .padding({ left: Space.lg, right: Space.lg })

      if (this.connected) {
        Row({ space: Space.sm }) {
          ForEach(['😀', '😂', '👍', '😮'], (e: string) => {
            Text(e).fontSize(FontSize.lg)
              .padding({ left: 10, right: 10, top: 4, bottom: 4 })
              .backgroundColor(this.theme().surfaceAlt).borderRadius(Radius.full)
              .onClick(() => { Haptics.tap(); Lan.send({ t: 'emote', d: e }); })
          }, (e: string) => e)
        }
        .padding({ left: Space.lg, right: Space.lg })
        Text(this.chat.length > 0 ? this.chat : TG('点表情发给对手'))
          .fontSize(FontSize.xs).fontColor(this.theme().inkSoft)
          .width('100%').padding({ left: Space.lg, right: Space.lg })
      }

      // 选游戏
      // ★ 竞速模式开关（2026-10-13 · 奥森：「所有游戏都可以比速度」）
      Row({ space: Space.sm }) {
        Text(this.raceMode ? '🏁' : '♟️').fontSize(FontSize.lg)
        Column({ space: 1 }) {
          Text(this.raceMode ? TG('竞速模式') : TG('回合制对战'))
            .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme().ink)
          Text(this.raceMode
            ? TG('同一款游戏一起开，谁先完成谁赢；392 款全都能比')
            : TG('棋类与策略，同一 Wi-Fi 轮流下'))
            .fontSize(FontSize.micro).fontColor(this.theme().inkFaint)
        }
        .alignItems(HorizontalAlign.Start).layoutWeight(1)
        Toggle({ type: ToggleType.Switch, isOn: this.raceMode })
          .onChange((on: boolean) => {
            this.raceMode = on;
            LanRace.setOnChange(() => { this.raceTick = this.raceTick + 1; });
          })
      }
      .width('100%').padding(Space.md)
      .backgroundColor(this.theme().surface).borderRadius(Radius.lg)

      // ★ 排名榜（竞速模式才有）
      if (this.raceMode) {
        Column({ space: 6 }) {
          Text(TG('实时排名')).fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
          if (LanRace.scoresOf().length === 0) {
            Text(TG('还没有人完成 —— 开一局吧'))
              .fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
          }
          ForEach(LanRace.ranked(), (sc: RaceScore, i: number) => {
            Row({ space: Space.sm }) {
              Text(i === 0 ? '🥇' : (i === 1 ? '🥈' : (i === 2 ? '🥉' : Digits(String(i + 1), this.langCode))))
                .fontSize(FontSize.sm).width(28).textAlign(TextAlign.Center)
              Text(sc.nick + (sc.me ? TG('（我）') : ''))
                .fontSize(FontSize.sm).fontColor(this.theme().ink).layoutWeight(1)
              Text(Digits((sc.ms / 1000).toFixed(1), this.langCode) + ' ' + this.t('秒', 's'))
                .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme().isDark, this.accentColor()))
            }
            .width('100%')
          }, (sc: RaceScore, i: number) => sc.nick + '-' + String(this.raceTick))
        }
        .width('100%').padding(Space.md)
        .backgroundColor(this.theme().surfaceAlt).borderRadius(Radius.lg)
      }

      Column({ space: Space.sm }) {
        Text(TG('玩哪一款')).fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
          .width('100%')
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.pickList(), (gid: string) => {
            Text(this.gameName(gid))
              .fontSize(FontSize.xs)
              .fontWeight(this.picked === gid ? FontWeight.Bold : FontWeight.Normal)
              .fontColor(this.picked === gid ? Accent.inkOn(this.accentColor()) : this.theme().inkSoft)
              .padding({ left: Space.md, right: Space.md, top: 7, bottom: 7 })
              .margin({ start: LengthMetrics.vp(0), end: LengthMetrics.vp(6), bottom: Space.xs })
              .backgroundColor(this.picked === gid ? this.accentColor() : this.theme().surfaceAlt)
              .borderRadius(Radius.full)
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'LL201-' + gid; })
              .onBlur(() => { if (this.tvFocus === 'LL201-' + gid) { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'LL201-' + gid, Radius.full))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
                                Haptics.tap();
                this.picked = gid;
              
              }); })
              .accessibilityGroup(true)
              .accessibilityText(this.gameName(gid))
              .accessibilityLevel('yes')
              .onClick(() => {
                Haptics.tap();
                this.picked = gid;
              })
          }, (gid: string) => gid)
        }
        .width('100%')
      }
      .width('100%').padding(Space.md)
      .margin({ left: Space.lg, right: Space.lg })
      .backgroundColor(this.theme().surface).borderRadius(Radius.md).shadow(Shadow.card)

      // 手动连接（扫不到房间时用；同一 Wi-Fi 但广播被路由器拦掉的情况很常见）
      Column({ space: 6 }) {
        Text(TG('扫不到？直接输房主 IP'))
          .fontSize(FontSize.xs).fontColor(this.theme().inkFaint).width('100%')
        Row({ space: Space.sm }) {
          TextInput({ text: this.manualIp, placeholder: '192.168.1.5' })
            .fontSize(FontSize.sm).layoutWeight(2).height(40)
            .backgroundColor(this.theme().surfaceAlt).borderRadius(Radius.sm)
            .onChange((v: string) => { this.manualIp = v; })
          TextInput({ text: this.manualPort, placeholder: '41235' })
            .fontSize(FontSize.sm).layoutWeight(1).constraintSize({ minWidth: 84 }).height(40)
            .backgroundColor(this.theme().surfaceAlt).borderRadius(Radius.sm)
            .onChange((v: string) => { this.manualPort = v; })
          Text(TG('连接'))
            .fontSize(FontSize.xs).fontColor(Accent.inkOn(Palette.emerald))
            .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
            .backgroundColor(Palette.emerald).borderRadius(Radius.full)
            // ★★★ 2026-11-07 交互死角：同上 —— TV 上「连不上房间」有一半原因是根本选不中这个按钮。
            .accessibilityText(TG('连接这个房间'))
            .accessibilityLevel('yes')
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L207'; })
            .onBlur(() => { if (this.tvFocus === 'L207') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L207', Radius.full))
            .onKeyEvent((e: KeyEvent) => {
              Tv.handleKey(e, () => { this.manualJoin(); });
            })
            .onClick(() => this.manualJoin())
        }
        .width('100%')
      }
      .width('100%').padding(Space.md)
      .margin({ left: Space.lg, right: Space.lg })
      .backgroundColor(this.theme().surface).borderRadius(Radius.md).shadow(Shadow.card)

      // ★ 观战（2026-12-13）：用上面填的房主 IP，以只读身份看这局
      Button(TG('观战（输房主 IP）'))
        .width('100%').constraintSize({ minHeight: Cell.of(44) })
        .fontSize(FontSize.sm)
        .backgroundColor(this.theme().surfaceAlt)
        .fontColor(this.theme().ink)
        .borderRadius(Radius.md)
        .margin({ left: Space.lg, right: Space.lg })
        .onClick(() => { this.manualWatch(); })

      // 开房
      Button(Bp.tinyScreen() || Bp.isWatch()
          ? TG('开个房间')
          : TG('开个房间（我来当房主）'))
        // ★ 2026-10-19 自查 A3：开房按钮写死 48vp，大字模式会裁
        .width('100%').constraintSize({ minHeight: Cell.of(48) })
        .backgroundColor(this.accentColor())
            .fontColor(Accent.inkOn(this.accentColor()))
        .accessibilityGroup(true)
        .accessibilityText(Bp.tinyScreen() || Bp.isWatch()
          ? TG('开个房间')
          : TG('开个房间（我来当房主）'))
        .accessibilityLevel('yes')
        .onClick(() => {
          Haptics.tap();   // ★ 2026-10-19 按压反馈
          // ★ 2026-11-26（P1）：竞速模式必须走 raceHost（原来恒走回合制 ⇒ 竞速排行榜永远是空的）
          if (this.raceMode) { this.raceHost(); } else { this.hostRoom(); }
        })

      // 房间列表
      Text(this.status).fontSize(FontSize.xs).fontColor(this.theme().inkFaint)
      ForEach(this.rooms, (r: LanRoom) => {
        Row({ space: Space.md }) {
          Image($r('app.media.ui_globe')).width(26).height(26).objectFit(ImageFit.Contain)
            .accessibilityLevel('no')
          Column({ space: 2 }) {
            Text(TG('{s} 的房间').replace('{s}', r.host)).fontSize(FontSize.sm)
              .fontWeight(FontWeight.Bold).fontColor(this.theme().ink)
            Text(this.gameName(r.gameId) + ' · ' + r.ip).fontSize(FontSize.micro)
              .fontColor(this.theme().inkFaint)
          }
          .alignItems(HorizontalAlign.Start).layoutWeight(1)
          Text(TG('加入')).fontSize(FontSize.xs).fontColor(Accent.inkOn(Palette.emerald))
            .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
            .backgroundColor(Palette.emerald).borderRadius(Radius.full)
        }
        .width('100%').padding(Space.md)
        .margin({ left: Space.lg, right: Space.lg })
        .backgroundColor(this.theme().surface).borderRadius(Radius.md).shadow(Shadow.card)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'LL280-' + r.ip + ':' + r.port; })
        .onBlur(() => { if (this.tvFocus === 'LL280-' + r.ip + ':' + r.port) { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'LL280-' + r.ip + ':' + r.port))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => {
                    Haptics.tap();   // ★ 2026-11-03（第 899 轮）补：加入房间是重要动作
          if (this.raceMode) { this.raceJoin(r); } else { this.joinRoom(r); }
        
        }); })
        .accessibilityGroup(true)
        .accessibilityText(TG('{s} 的房间').replace('{s}', r.host))
        .accessibilityLevel('yes')
        .onClick(() => {
          Haptics.tap();   // ★ 2026-11-03（第 899 轮）补：加入房间是重要动作
          if (this.raceMode) { this.raceJoin(r); } else { this.joinRoom(r); }
        })
      }, (r: LanRoom) => r.ip + ':' + r.port)

      Blank()
    }
    .width('100%')
    }
    .width('100%').height('100%')
    .edgeEffect(EdgeEffect.Spring)
    .backgroundColor(this.theme().bg)
    // ★★★ 2026-11-08 RTL：独立路由（不在 Index 子树里），方向要自己声明。
    //   用 this.rtl()，不能用裸 I18n.isRTL()（静态缓存 → 无渲染依赖）。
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

  /**
   * 可选的游戏列表
   * ★ 竞速模式（奥森 2026-10-13：「所有游戏都可以比速度」）⇒ **355 款全可选**
   *   回合制 ⇒ 仍然只列那 8 款（多人的回合制需要引擎支持轮转，见 goal 阶段二 B）
   */
  private pickList(): string[] {
    if (!this.raceMode) {
      return LAN_GAMES;
    }
    const out: string[] = [];
    for (let i = 0; i < GAMES.length; i++) {
      out.push(GAMES[i].id);
    }
    return out;
  }

  private gameName(gid: string): string {
    const m: GameMeta | undefined = findGame(gid);
    if (m === undefined) {
      return gid;
    }
    const observed: string = this.langCode;   // ← 依赖声明
    return displayName(m);   // ★ 繁體走 toTrad
  }

  /** ★ 竞速模式：房主开一局（广播 race_go，各端同时开始） */
  private async raceHost(): Promise<void> {
    Haptics.press();
    this.status = TG('正在开房…');
    const port: number = await Lan.host(this.picked, (m: LanMsg) => {
      LanRace.receive(m);
      this.onPeer(m);
      if (m.t === 'hello') {
        this.status = TG('有人来了！');
      }
    });
    if (port <= 0) {
      this.status = TG('开房失败');
      return;
    }
    this.connected = true;
    await LanRace.hostStart(this.picked);
    this.status = TG('竞速开始！谁先完成谁赢');
    Haptics.success();
    router.pushUrl({ url: 'pages/GameHost', params: { id: this.picked } });
  }

  /** ★ 竞速模式：加入（先问一次当前局） */
  private async raceJoin(room: LanRoom): Promise<void> {
    Haptics.press();
    const ok: boolean = await Lan.join(room, (m: LanMsg) => {
      LanRace.receive(m);
    });
    if (!ok) {
      this.status = TG('连不上，检查同一 Wi-Fi');
      return;
    }
    this.connected = true;
    await LanRace.ask();
    this.status = TG('已加入，等房主开始');
    Haptics.success();
    router.pushUrl({ url: 'pages/GameHost', params: { id: room.gameId } });
  }

  private async hostRoom(): Promise<void> {
    Haptics.tap();
    // ★ 开房 = 我是房主（先手）；所有消息同时喂给对局层
    // ★ P12：第三个参数 gameId 必须传 —— 否则 LanMatch.gameId 是空串，
    //   引擎里收 'diff' 的分支恒假 ⇒ 房主的难度**压根广播不出去**（两边棋盘会不一样）
    LanMatch.begin(true, (d: string) => {
      this.status = this.t('对手落子：', 'Opponent moved: ') + d;
    }, this.picked);
    const port: number = await Lan.host(this.picked, (m: LanMsg) => {
      LanMatch.receive(m);
      LanRace.receive(m);      // ★ 竞速模式（P-race）：和回合制并列，互不干扰
      this.onPeer(m);
      if (m.t === 'hello') {
        // ★ 对手掉了又连回来时，上一局已被 onPeerGone 结束 ⇒ 必须重新 begin，
        //   否则新进的对局页没有联机态（让先/悔棋都不出现）
        if (!LanMatch.isActive()) {
          LanMatch.begin(true, (d: string) => {
            this.status = this.t('对手落子：', 'Opponent moved: ') + d;
          }, this.picked);
        }
        // ★ 对手来了 ⇒ 先把我的难度告诉他，保证两边棋盘一致
        LanMatch.broadcastDiff(this.picked);
        this.status = TG('对手已连上！开局…');
        // ★ 对手来了 ⇒ 直接进游戏（房主先手）
        router.pushUrl({ url: 'pages/GameHost', params: { id: this.picked } });
      }
    });
    this.connected = port > 0;
    this.status = port > 0
      ? TG('房间已开（端口 {n}）—— 等对手加入').replace('{n}', String(port))
      : TG('开房失败，检查 Wi-Fi');
  }

  /** 联机互动：收到表情/喊话就显示在最上方一行 */
  private onPeer(m: LanMsg): void {
    if (m.t === 'emote' && m.d.length > 0) { this.chat = m.d; }
  }

  /** 手动输 IP 直连（绕开 UDP 发现） */
  private async manualJoin(): Promise<void> {
    Haptics.tap();
    const ip: string = this.manualIp.trim();
    if (ip.length === 0) {
      this.status = TG('先填房主 IP');
      return;
    }
    const pt: number = Number.parseInt(this.manualPort.trim(), 10);
    const room: LanRoom = { ip: ip, port: isNaN(pt) ? 41235 : pt, host: 'Host', gameId: this.picked };
    this.status = TG('正在连接 {s}…').replace('{s}', ip);
    if (this.raceMode) { this.raceJoin(room); return; }   // ★ 2026-11-26（P1）竞速走 raceJoin
    LanMatch.begin(false, (d: string) => {
      this.status = this.t('对手落子：', 'Opponent moved: ') + d;
    }, this.picked);
    const ok: boolean = await Lan.join(room, (m: LanMsg) => {
      LanMatch.receive(m);
      LanRace.receive(m);      // ★ 竞速模式（P-race）：和回合制并列，互不干扰
      this.onPeer(m);
      if (m.t === 'ack') {
        this.status = this.t('已连上房主，开局…', 'Connected! Starting…');
        // ★ 握手完成 ⇒ 直接进游戏（加入方后手）
        router.pushUrl({ url: 'pages/GameHost', params: { id: this.picked } });
      }
    });
    this.connected = ok;
    this.status = ok
      ? TG('连上了！等对手开局')
      : TG('连不上 —— 检查 IP 和 Wi-Fi');
  }

  /** 观战加入（2026-12-13）：只读进入对局，不发送任何走子 */
  private async manualWatch(): Promise<void> {
    Haptics.tap();
    const ip: string = this.manualIp.trim();
    if (ip.length === 0) {
      this.status = TG('先填房主 IP');
      return;
    }
    const pt: number = Number.parseInt(this.manualPort.trim(), 10);
    const room: LanRoom = { ip: ip, port: isNaN(pt) ? 41235 : pt, host: 'Host', gameId: this.picked };
    this.status = TG('正在观战连接 {s}…').replace('{s}', ip);
    LanMatch.beginSpectator((d: string) => {
      this.status = this.t('对手落子：', 'Opponent moved: ') + d;
    }, this.picked);
    const ok: boolean = await Lan.watch(room, (m: LanMsg) => {
      LanMatch.receive(m);
      this.onPeer(m);
      if (m.t === 'ack') {
        this.status = TG('已连上，观战中…');
        router.pushUrl({ url: 'pages/GameHost', params: { id: this.picked, watch: true } });
      }
    });
    this.connected = ok;
    if (!ok) {
      this.status = TG('连不上 —— 检查 IP 和 Wi-Fi');
    }
  }

  private async joinRoom(r: LanRoom): Promise<void> {
    Haptics.tap();
    LanMatch.begin(false, (d: string) => {
      this.status = this.t('对手落子：', 'Opponent moved: ') + d;
    }, r.gameId);   // ★ 2026-11-26（P1）：用房间那款，而不是本地选中那款
    const ok: boolean = await Lan.join(r, (m: LanMsg) => {
      LanMatch.receive(m);
      LanRace.receive(m);      // ★ 竞速模式（P-race）：和回合制并列，互不干扰
      this.onPeer(m);
      if (m.t === 'ack') {
        this.status = this.t('已连上房主，开局…', 'Connected! Starting…');
        // ★ 握手完成 ⇒ 直接进游戏（加入方后手）
        router.pushUrl({ url: 'pages/GameHost', params: { id: r.gameId } });
      }
    });
    this.connected = ok;
    this.status = ok ? TG('连上了！') : TG('连不上，可能房主退出了');
  }
}
