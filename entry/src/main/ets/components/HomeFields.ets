/**
 * RC770 · HomeFields —— 首页的新布局场（蜂窝 / 陀螺仪重力堆叠）
 *
 * 奥森 2026-12-28：「首页那些游戏，现在不是竖列吗？还可以改成横列、蜂窝状（像 Apple Watch 里一样）等等等等！
 *   还可以来一个『陀螺仪』的，就是所有的图标根据手机陀螺仪感应的重力全部推叠到对应的『底部』，
 *   当然也是一个『过程』（用户还可以不停改变陀螺仪的朝向来玩）」
 *
 * 本文件：
 *   HoneycombField（蜂窝）：六角错位（相邻行错开半格，横 88 / 纵 78 vp，≈ 正六边形密排）图标集群；
 *     2D 拖动平移（PanGesture，带边界回弹夹紧）；离视口中心越近越大（Apple Watch 式聚焦放大 0.82–1.10）；
 *     每个格子 = 游戏图标（IconFace，跟随图标形态：圆角/直角/胶囊/方印/果冻）+ 半透明名牌；
 *     点图标开局；只渲染视口内格子（≈ 30–40 个），437 款也不卡。
 *   GravityField（陀螺仪）：全部游戏图标是软体圆粒（TiltPhysics RC807：固定 1/120s 子步 PBD + 休眠），由设备重力方向驱动：
 *     读 @ohos.sensor GRAVITY（**不需要任何权限**；已在 SDK 核对 permission: null）→ 屏幕坐标重力方向
 *     屏幕右 = -data.x，屏幕下 = +data.y（传感器与加速度计同号：平放 z≈9.8，竖持 y≈9.8）；
 *     平面分量 < 1.2 时（平放桌面 / 模拟器）保持上一次方向，初始默认朝下 → 图标落到屏幕底部堆叠。
 *     RC807：切 Tab / 进游戏 / 退后台自动暂停循环与传感器；setup 复用 TiltBody（不再冻结）；
 *     触摸用最近中心命中（≥30vp 半径）+ 按住 0.15× 慢速 + 名称胶囊 + 按下置顶；tokens 可读屏/可点（读屏与 TV）。
 *     验收注入：AppStorage 'forcedTilt'（`--ps tilt 0,1` / `1,0` / `-0.7,0.7` / `auto` 自动绕圈）。
 *     每帧（~33 ms）由 TiltPhysics 推进并把位置/挤压/转角写入 @Observed TiltBody（@Track）→ TiltToken（@ObjectLink）只更新该粒。
 *     果冻图标形态：更软、带切向黏性（贴合在一起）、碰撞挤压形变更大（Q 弹）。
 *     RC808：所有形态都走轻量 token（不再在重力场里创建 457 个完整 IconFace）；长按 480ms 收藏（复用既有 32 语提示）。
 *
 * 颜色：名牌用主题 ink + 半透明底（浅色白底、深色墨底），不依赖 skin 特例也能在浅/深/水彩背景上可读。
 */
import { sensor } from '@kit.SensorServiceKit';
import { curves } from '@kit.ArkUI';
import { GameMeta, findGame, displayName } from '../core/GameRegistry';
import { FontSize, Radius, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { IconForm } from '../core/IconForm';
import { IconTint } from '../core/IconTint';
import { GameIcons } from '../core/GameIcons';
import { TiltPhysics } from '../core/TiltPhysics';
import { IconFace } from './IconFace';
import { Haptics } from '../core/Haptics';
import { L } from '../core/I18n';
import { ProgressStore } from '../core/ProgressStore';

// ═══════════════════════════════════════════════════════════════════════
// 蜂窝 Honeycomb
// ═══════════════════════════════════════════════════════════════════════

export interface HoneyCell {
  idx: number;
  id: string;
  x: number;
  y: number;
  sc: number;
}

@Component
struct HoneyTile {
  /** 不能叫 id：与 CustomComponent.id 内置方法重名 */
  @Prop gid: string = '';
  @Prop idx: number = 0;
  @Prop tx: number = 0;
  @Prop ty: number = 0;
  @Prop sc: number = 1;
  onOpen: (id: string) => void = (id: string) => {};
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('themeDark') dark: boolean = false;
  @StorageProp('skin') skinRev: string = 'classic';
  @StorageProp('shapeRev') shapeRev: number = 0;

  private label(): string {
    const obs: string = this.langCode + this.skinRev;
    if (obs.length < 0) {
      return '';
    }
    const g: GameMeta | undefined = findGame(this.gid);
    return g !== undefined ? displayName(g) : this.gid;
  }

  build() {
    Column({ space: 2 }) {
      IconFace({ gid: this.gid, side: 50, seed: this.idx })
      Text(this.label())
        .fontSize(FontSize.xxs)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.dark ? '#F2F4FA' : '#1A2030')
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .textAlign(TextAlign.Center)
        .constraintSize({ maxWidth: 86 })
        .padding({ left: 5, right: 5, top: 1.5, bottom: 1.5 })
        .backgroundColor(this.dark ? '#CC181D2B' : '#E6FFFFFF')
        .borderRadius(Radius.full)
    }
    .width(86)
    .alignItems(HorizontalAlign.Center)
    .position({ x: this.tx, y: this.ty })
    .scale({ x: this.sc, y: this.sc })
    .accessibilityGroup(true)
    .accessibilityText(this.label())
    .accessibilityLevel('yes')
    .onClick(() => {
      this.onOpen(this.gid);
    })
  }
}

@Component
export struct HoneycombField {
  @Prop @Watch('onIdsChanged') ids: string[] = [];
  onOpen: (id: string) => void = (id: string) => {};
  @State private panX: number = 0;
  @State private panY: number = 0;
  @State private fw: number = 0;
  @State private fh: number = 0;
  private panStartX: number = 0;
  private panStartY: number = 0;
  private worldW: number = 0;
  private worldH: number = 0;
  private builtKey: string = '';
  private cols: number = 1;
  private rows: number = 0;
  private readonly pitchX: number = 88;
  private readonly pitchY: number = 78;
  private readonly pad: number = 26;

  onIdsChanged(): void {
    if (this.fw > 0 && this.ids.join(',') !== this.builtKey) {
      this.layout();
    }
  }

  private layout(): void {
    const n: number = this.ids.length;
    const cols: number = Math.max(3, Math.round(Math.sqrt(Math.max(1, n) * this.pitchY / this.pitchX)));
    this.cols = cols;
    this.rows = Math.ceil(n / cols);
    this.worldW = this.pad * 2 + cols * this.pitchX + this.pitchX * 0.5;
    this.worldH = this.pad * 2 + Math.max(1, this.rows) * this.pitchY + 14;
    this.builtKey = this.ids.join(',');
    this.centerPan();
  }

  private clampX(v: number): number {
    if (this.worldW <= this.fw) {
      return (this.fw - this.worldW) / 2;
    }
    const lo: number = this.fw - this.worldW;
    if (v < lo) {
      return lo;
    }
    if (v > 0) {
      return 0;
    }
    return v;
  }

  private clampY(v: number): number {
    if (this.worldH <= this.fh) {
      return (this.fh - this.worldH) / 2;
    }
    const lo: number = this.fh - this.worldH;
    if (v < lo) {
      return lo;
    }
    if (v > 0) {
      return 0;
    }
    return v;
  }

  private centerPan(): void {
    this.panX = this.clampX((this.fw - this.worldW) / 2);
    this.panY = this.clampY((this.fh - this.worldH) / 2);
  }

  private visibleCells(): HoneyCell[] {
    const n: number = this.ids.length;
    const out: HoneyCell[] = [];
    if (n <= 0 || this.fw <= 0 || this.fh <= 0) {
      return out;
    }
    if (this.builtKey !== this.ids.join(',')) {
      // 数据已变但 Watch 还没来得及跑（例如与 onAreaChange 同帧）——用当前 pan 兜底
      this.cols = Math.max(1, this.cols);
    }
    const rows: number = Math.max(1, Math.ceil(n / this.cols));
    let r0: number = Math.floor((-this.panY - this.pad - this.pitchY) / this.pitchY);
    let r1: number = Math.floor((this.fh - this.panY - this.pad + this.pitchY * 0.5) / this.pitchY);
    if (r0 < 0) { r0 = 0; }
    if (r1 > rows - 1) { r1 = rows - 1; }
    const cx: number = this.fw * 0.5;
    const cy: number = this.fh * 0.5;
    const far: number = Math.max(this.fw, this.fh) * 3.0;
    for (let r = r0; r <= r1; r++) {
      const off: number = (r & 1) === 1 ? this.pitchX * 0.5 : 0;
      let c0: number = Math.floor((-this.panX - this.pad - off - this.pitchX) / this.pitchX);
      let c1: number = Math.floor((this.fw - this.panX - this.pad - off + this.pitchX * 0.5) / this.pitchX);
      if (c0 < 0) { c0 = 0; }
      if (c1 > this.cols - 1) { c1 = this.cols - 1; }
      for (let c = c0; c <= c1; c++) {
        const i: number = r * this.cols + c;
        if (i >= n) {
          continue;
        }
        const wx: number = this.pad + c * this.pitchX + off + this.pitchX * 0.5;
        const wy: number = this.pad + r * this.pitchY + 34;
        const sx: number = wx + this.panX;
        const sy: number = wy + this.panY;
        const dx: number = sx - cx;
        const dy: number = sy - cy;
        const d: number = Math.sqrt(dx * dx + dy * dy);
        let sc: number = 1.10 - d / far;
        if (sc < 0.84) { sc = 0.84; }
        if (sc > 1.10) { sc = 1.10; }
        out.push({ idx: i, id: this.ids[i], x: sx - 43, y: sy - 34, sc: sc });
      }
    }
    return out;
  }

  build() {
    Stack() {
      ForEach(this.visibleCells(), (c: HoneyCell) => {
        HoneyTile({
          gid: c.id,
          idx: c.idx,
          tx: c.x,
          ty: c.y,
          sc: c.sc,
          onOpen: this.onOpen
        })
      }, (c: HoneyCell) => c.id)
    }
    .width('100%')
    .height('100%')
    .clip(true)
    .onAreaChange((_o: Area, n: Area) => {
      const w: number = n.width as number;
      const h: number = n.height as number;
      if (w > 0 && h > 0 && (Math.abs(w - this.fw) > 1 || Math.abs(h - this.fh) > 1)) {
        this.fw = w;
        this.fh = h;
        if (this.builtKey !== this.ids.join(',')) {
          this.layout();
        } else {
          this.centerPan();
        }
      }
    })
    .gesture(
      PanGesture({ fingers: 1, direction: PanDirection.All, distance: 4 })
        .onActionStart(() => {
          this.panStartX = this.panX;
          this.panStartY = this.panY;
        })
        .onActionUpdate((e: GestureEvent) => {
          this.panX = this.clampX(this.panStartX + e.offsetX);
          this.panY = this.clampY(this.panStartY + e.offsetY);
        })
    )
  }
}

// ═══════════════════════════════════════════════════════════════════════
// 陀螺仪 / 重力堆叠 Gravity（RC807 精打磨）
// ═══════════════════════════════════════════════════════════════════════

/** 单个圆粒的可观察状态（@ObjectLink 子组件订阅：改哪粒只刷哪粒） */
@Observed
export class TiltBody {
  /** ★ 必须 @Track：@Observed 类上任意属性被 UI 读取时，若未加 @Track 会报 140110 Illegal usage of not @Track'ed property（真机 jscrash 实测） */
  @Track id: string = '';
  @Track x: number = 0;
  @Track y: number = 0;
  @Track sx: number = 1;
  @Track sy: number = 1;
  @Track ang: number = 0;
  /** 叠放层级（按下置顶） */
  @Track z: number = 0;
  /** 按下态（果冻按压形变） */
  @Track pressed: boolean = false;
  /** RC808：屏幕渲染边长（世界 token × 镜头缩放） */
  @Track w: number = 32;
  /** RC808：解析后的形态 classic | sharp | pill | seal | jelly（由 TiltBody 承载，避免 ForEach 同 key 不刷新） */
  @Track form: string = 'classic';
  /** RC808：是否加反光点/投影（非稠密且视觉尺寸达标） */
  @Track deco: boolean = false;
}

/** 根层 onTouch 已处理点击后的 400ms 屏蔽窗：避免同一次点击又触发 token 的 onClick（读屏/TV 的 onClick 仍有效） */
class TiltTouchGuard {
  static lastTouch: number = 0;
}

@Component
struct TiltToken {
  @ObjectLink body: TiltBody;
  onOpen: (id: string) => void = (id: string) => {};

  private art(): Resource {
    const r: Resource | undefined = GameIcons.res(this.body.id);
    if (r !== undefined) {
      return r;
    }
    return $r('app.media.ui_gamepad');
  }

  private isJelly(): boolean {
    return this.body.form === 'jelly';
  }

  private isClassic(): boolean {
    return this.body.form === 'classic';
  }

  private isSeal(): boolean {
    return this.body.form === 'seal';
  }

  private isPill(): boolean {
    return this.body.form === 'pill';
  }

  private inner(): number {
    return Math.round(this.body.w * 0.88);
  }

  /** RC807：果冻软糖不对称大圆角走 IconForm.jellyRadii（与 IconFace/设置预览一致） */
  private corner(): BorderRadiuses {
    const r: number[] = IconForm.jellyRadii(this.body.w);
    return { topLeft: r[0], topRight: r[1], bottomRight: r[2], bottomLeft: r[3] };
  }

  private plateR(): number {
    return IconForm.radiusForSize(this.body.w, this.body.form);
  }

  private gW(): number {
    return Math.round(this.body.w * 0.40);
  }

  private gH(): number {
    return Math.round(this.body.w * 0.15);
  }

  private dotSize(): number {
    return Math.round(this.body.w * 0.12);
  }

  private edgeW(): number {
    return this.body.w >= 22 ? 1.2 : 0.8;
  }

  private name(): string {
    const g: GameMeta | undefined = findGame(this.body.id);
    if (g !== undefined) {
      return displayName(g);
    }
    return this.body.id;
  }

  private pressX(): number {
    return this.body.sx * (this.body.pressed && this.isJelly() ? 1.12 : 1);
  }

  private pressY(): number {
    return this.body.sy * (this.body.pressed && this.isJelly() ? 0.893 : 1);
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.isJelly()) {
        // ① 果冻本体：不对称软糖圆角 + 半透明厚边（border 不增节点）+ 稀疏时带柔和投影
        Column()
          .width(this.body.w)
          .height(this.body.w)
          .backgroundColor(IconTint.of(this.body.id))
          .borderRadius(this.corner())
          .border({ width: this.edgeW(), color: '#55FFFFFF' })
          .shadow({
            radius: this.body.deco ? 5 : 0,
            color: this.body.deco ? '#2E000000' : '#00000000',
            offsetX: 0,
            offsetY: 1
          })
        // ② 图标（缩到 88%，露出软糖边）
        Image(this.art())
          .width(this.inner())
          .height(this.inner())
          .objectFit(ImageFit.Contain)
          .draggable(false)
          .opacity(0.95)
        // ③ 顶部高光（倾斜亮斑）
        Column()
          .width(this.gW())
          .height(this.gH())
          .borderRadius(this.gH())
          .backgroundColor('#78FFFFFF')
          .position({ x: Math.round(this.body.w * 0.16), y: Math.round(this.body.w * 0.085) })
          .rotate({ angle: -20 })
          .hitTestBehavior(HitTestMode.None)
        // ④ 右下反光小圆点（仅稀疏/达标尺寸时加，稠密时省节点）
        if (this.body.deco) {
          Column()
            .width(this.dotSize())
            .height(this.dotSize())
            .borderRadius(this.dotSize())
            .backgroundColor('#40FFFFFF')
            .position({ x: Math.round(this.body.w * 0.70), y: Math.round(this.body.w * 0.72) })
            .hitTestBehavior(HitTestMode.None)
        }
      } else {
        // RC808：非果冻形态同样轻量（对照 IconFace 非果冻分支：同色底板 + PNG + 方印内框 / 胶囊玻璃边）
        if (!this.isClassic()) {
          Column()
            .width(this.body.w)
            .height(this.body.w)
            .backgroundColor(IconTint.of(this.body.id))
            .borderRadius(this.plateR())
        }
        Image(this.art())
          .width(this.body.w)
          .height(this.body.w)
          .objectFit(ImageFit.Contain)
          .draggable(false)
        if (this.isSeal()) {
          Column()
            .width(this.inner())
            .height(this.inner())
            .backgroundColor('#00000000')
            .border({ width: 1.2, color: '#73FFFFFF' })
            .borderRadius(Math.round(this.body.w * 0.085))
            .hitTestBehavior(HitTestMode.None)
        }
        if (this.isPill()) {
          Column()
            .width(this.body.w)
            .height(this.body.w)
            .backgroundColor('#00000000')
            .border({ width: 1, color: '#40FFFFFF' })
            .borderRadius(this.plateR())
            .hitTestBehavior(HitTestMode.None)
        }
      }
    }
    .width(this.body.w)
    .height(this.body.w)
    .shadow({
      radius: this.body.deco && !this.isJelly() ? 5 : 0,
      color: this.body.deco && !this.isJelly() ? '#2A000000' : '#00000000',
      offsetX: 0,
      offsetY: 1
    })
    .position({ x: this.body.x, y: this.body.y })
    .scale({ x: this.pressX(), y: this.pressY() })
    .rotate({ angle: this.body.ang })
    .zIndex(this.body.z)
    .accessibilityText(this.name())
    .accessibilityLevel('yes')
    .onClick(() => {
      // 根层 onTouch 已处理本次点击 → 不再重复开局；读屏 / TV 回车走这里
      if (Date.now() - TiltTouchGuard.lastTouch < 400) {
        return;
      }
      this.onOpen(this.body.id);
    })
  }
}

@Component
export struct GravityField {
  @Prop ids: string[] = [];
  onOpen: (id: string) => void = (id: string) => {};
  /** 活动态观察源：只在首页 Tab 可见且 App 在前台时运行物理/传感器（RC807 生命周期修复） */
  @StorageProp('curTab') @Watch('onActiveChange') private curTabNo: number = 0;
  @StorageProp('homeVisible') @Watch('onActiveChange') private homeVisible: boolean = true;
  @StorageProp('appForeground') @Watch('onActiveChange') private appForeground: boolean = true;
  @StorageProp('lang') private langObs: string = 'zh';
  @State private bodies: TiltBody[] = [];
  /** RC808：渐进挂载列表（首屏分批渲染，避免单帧建 457 棵子树触发 appfreeze） */
  @State private shown: TiltBody[] = [];
  /** 按住图标时顶部显示的名称胶囊 */
  @State private pressedName: string = '';
  /** 长按收藏后的短暂提示（复用既有 32 语「⭐ 已收藏 / 已取消收藏」） */
  @State private favMsg: string = '';
  private phys: TiltPhysics = new TiltPhysics();
  private timer: number = -1;
  private lastT: number = 0;
  private trayW: number = 0;
  private trayH: number = 0;
  private builtKey: string = '';
  private sizeKey: string = '';
  private sensorOn: boolean = false;
  private sensorGx: number = 0;
  private sensorGy: number = 1;
  private jellyFlag: boolean = false;
  private formFlag: string = 'classic';
  private formNow: string = 'classic';
  private alive: boolean = false;
  private active: boolean = false;
  private slow: number = 1;
  private pressedId: string = '';
  private pressedBody: TiltBody | null = null;
  private pressX: number = 0;
  private pressY: number = 0;
  private zTop: number = 0;
  private pumpCount: number = 0;
  private wrote: number = 0;
  private renderEpoch: number = 0;
  private pressTimer: number = -1;
  private favTimer: number = -1;
  private longFired: boolean = false;
  // ── RC808：世界 + 镜头（默认更大图标；世界比屏幕宽，可拖动上方空白平移；底部=手机底边地板）──
  private zoom: number = 1;
  private zoomInit: boolean = false;
  private camX: number = 0;
  private camY: number = 0;
  private tokenWorld: number = 28;
  private worldW: number = 360;
  private worldH: number = 520;
  private dense: boolean = true;
  private panning: boolean = false;
  private panStartX: number = 0;
  private panStartY: number = 0;
  private panStartCam: number = 0;
  private panStartCamY: number = 0;
  private pinchBaseZoom: number = 1;
  private pinchCenterWorld: number = 0;
  private pinchCenterWorldY: number = 0;

  aboutToAppear(): void {
    this.alive = true;
    const form0: string = IconForm.resolved();
    this.formFlag = form0;
    this.formNow = form0;
    this.jellyFlag = form0 === 'jelly';
    this.active = this.canRun();
    if (this.active) {
      this.bindSensor();
      this.startLoop();
    }
    console.info('TILT_VIS active=' + (this.active ? '1' : '0') + ' reason=appear tab=' + this.curTabNo + ' visible=' + String(this.homeVisible) + ' fg=' + String(this.appForeground));
  }

  aboutToDisappear(): void {
    this.alive = false;
    this.active = false;
    this.stopLoop();
    this.unbindSensor();
    this.cancelPress();
    if (this.favTimer >= 0) {
      clearTimeout(this.favTimer);
      this.favTimer = -1;
    }
    console.info('TILT_VIS active=0 reason=disappear');
  }

  private canRun(): boolean {
    return this.alive && this.curTabNo === 0 && this.homeVisible && this.appForeground;
  }

  /** @Watch：切 Tab / 路由覆盖首页 / 前后台切换时启停循环与传感器 */
  onActiveChange(): void {
    this.syncActive('watch');
  }

  private syncActive(reason: string): void {
    if (!this.alive) {
      return;
    }
    const run: boolean = this.canRun();
    if (run === this.active) {
      return;
    }
    this.active = run;
    if (run) {
      this.lastT = Date.now();
      this.bindSensor();
      this.startLoop();
      console.info('TILT_VIS active=1 reason=' + reason + ' tab=' + this.curTabNo);
    } else {
      this.stopLoop();
      this.unbindSensor();
      this.cancelPress();
      console.info('TILT_VIS active=0 reason=' + reason + ' tab=' + this.curTabNo);
    }
  }

  private bindSensor(): void {
    if (this.sensorOn) {
      return;
    }
    try {
      // 重力传感器（GRAVITY）：SDK 标注 permission: null —— 不需要任何权限，不触碰隐私口径
      sensor.on(sensor.SensorId.GRAVITY, (data: sensor.GravityResponse) => {
        const gx: number = -data.x;
        const gy: number = data.y;
        const m: number = Math.sqrt(gx * gx + gy * gy);
        if (m > 1.2) {
          this.sensorGx = gx / m;
          this.sensorGy = gy / m;
        }
      }, { interval: 50000000 });
      this.sensorOn = true;
    } catch (e) {
      this.sensorOn = false;
    }
  }

  private unbindSensor(): void {
    if (!this.sensorOn) {
      return;
    }
    try {
      sensor.off(sensor.SensorId.GRAVITY);
    } catch (e) {
    }
    this.sensorOn = false;
  }

  private startLoop(): void {
    if (this.timer >= 0) {
      return;
    }
    this.lastT = Date.now();
    this.timer = setInterval(() => {
      if (!this.alive || !this.active) {
        return;
      }
      this.pump();
    }, 33);
  }

  private stopLoop(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  /** 当前重力方向（屏幕坐标）：调试注入 forcedTilt 优先 → 传感器 → 缺省朝下 */
  private gravity(): number[] {
    let fx: number = 0;
    let fy: number = 1;
    let has: boolean = false;
    try {
      const t: string | undefined = AppStorage.get<string>('forcedTilt');
      if (t !== undefined && t.length > 0) {
        if (t === 'auto') {
          const ph: number = (Date.now() % 9000) / 9000 * Math.PI * 2;
          return [Math.sin(ph), Math.cos(ph)];
        }
        const parts: string[] = t.split(',');
        if (parts.length === 2) {
          const ax: number = Number(parts[0]);
          const ay: number = Number(parts[1]);
          if (!isNaN(ax) && !isNaN(ay)) {
            fx = ax;
            fy = ay;
            has = true;
          }
        }
      }
    } catch (e) {
    }
    if (has) {
      const m: number = Math.sqrt(fx * fx + fy * fy);
      if (m > 0.001) {
        return [fx / m, fy / m];
      }
    }
    return [this.sensorGx, this.sensorGy];
  }

  private nameOf(id: string): string {
    const g: GameMeta | undefined = findGame(id);
    if (g !== undefined) {
      return displayName(g);
    }
    return id;
  }

  /** RC808：默认图标边长（世界单位）≥28vp，大而好点；数量少时最多 56vp */
  private defaultToken(c: number, w: number, h: number): number {
    if (c <= 0) {
      return 56;
    }
    const base: number = Math.sqrt(w * h * 1.5 / (c * 0.866));
    let t: number = Math.round(base);
    if (t < 28) { t = 28; }
    if (t > 56) { t = 56; }
    return t;
  }

  /** RC808：给定世界高 h 与世界 token，六方密排容纳 c 粒所需的最小世界宽（≥视口宽） */
  private worldWidthFor(c: number, h: number, token: number, minW: number): number {
    const m: number = token * 0.47 * 1.34;
    const dx: number = token * 1.07;
    const dy: number = dx * 0.866;
    const usableH: number = h - 2 * m;
    let rows: number = Math.floor((usableH - token) / dy) + 1;
    if (rows < 1) { rows = 1; }
    const cols: number = Math.max(1, Math.ceil(c / rows));
    const need: number = 2 * m + cols * dx + (cols > 1 ? dx * 0.5 : 0) + 0.6;
    return Math.max(minW, need);
  }

  private clampCam(): void {
    const vw: number = this.trayW / this.zoom;
    if (this.worldW <= vw) {
      this.camX = (this.worldW - vw) * 0.5;
    } else {
      const maxC: number = this.worldW - vw;
      if (this.camX < 0) { this.camX = 0; }
      if (this.camX > maxC) { this.camX = maxC; }
    }
    const vh: number = this.trayH / this.zoom;
    if (this.worldH <= vh) {
      this.camY = (this.worldH - vh) * 0.5;
    } else {
      const maxCY: number = this.worldH - vh;
      if (this.camY < 0) { this.camY = 0; }
      if (this.camY > maxCY) { this.camY = maxCY; }
    }
  }

  /** 世界坐标 → 屏幕坐标（二维镜头缩放 + 平移；哪边是「地板」由重力方向自然决定） */
  private placeBody(i: number, b: TiltBody): void {
    const w: number = Math.round(this.tokenWorld * this.zoom);
    const cx: number = (this.phys.x[i] - this.camX) * this.zoom;
    const cy: number = (this.phys.y[i] - this.camY) * this.zoom;
    b.w = w;
    b.x = cx - w * 0.5;
    b.y = cy - w * 0.5;
    b.form = this.formNow;
    b.deco = !this.dense && w >= 28;
    b.sx = 1 + this.phys.sqx[i];
    b.sy = 1 + this.phys.sqy[i];
    b.ang = this.phys.ang[i];
  }

  private applyCamera(): void {
    const n: number = this.bodies.length;
    for (let i = 0; i < n && i < this.phys.n; i++) {
      this.placeBody(i, this.bodies[i]);
    }
  }

  private setZoom(z: number, anchorWorld: number, anchorWorldY: number): void {
    this.zoom = z;
    this.camX = anchorWorld - (this.trayW * 0.5) / z;
    this.camY = anchorWorldY - (this.trayH * 0.5) / z;
    this.clampCam();
    this.applyCamera();
  }

  private zoomBy(dir: number): void {
    if (this.trayW <= 0 || this.worldH <= 0) {
      return;
    }
    const gr: number[] = this.gravity();
    let axScr: number = this.trayW * 0.5;
    if (gr[0] > 0.35) { axScr = this.trayW; } else if (gr[0] < -0.35) { axScr = 0; }
    let ayScr: number = this.trayH * 0.5;
    if (gr[1] > 0.35) { ayScr = this.trayH; } else if (gr[1] < -0.35) { ayScr = 0; }
    const anchor: number = this.camX + axScr / this.zoom;
    const anchorY: number = this.camY + ayScr / this.zoom;
    let z: number = this.zoom * (dir > 0 ? 1.25 : 0.8);
    if (z < 0.7) { z = 0.7; }
    if (z > 1.9) { z = 1.9; }
    this.setZoom(z, anchor, anchorY);
    console.info('TILT_ZOOM mode=btn dir=' + String(dir) + ' zoom=' + z.toFixed(2) + ' token=' + this.tokenWorld + ' w=' + Math.round(this.tokenWorld * z) + ' world=' + Math.round(this.worldW) + 'x' + Math.round(this.worldH) + ' view=' + Math.round(this.trayW) + 'x' + Math.round(this.trayH) + ' cam=' + Math.round(this.camX) + ',' + Math.round(this.camY));
    try {
      Haptics.tick();
    } catch (e) {
    }
  }

  /** 按 id 复用旧 TiltBody（ForEach 同 key 不重跑 itemGenerator：必须更新旧对象，否则 @ObjectLink 失联冻结） */
  private setup(w: number, h: number): void {
    const c: number = this.ids.length;
    this.worldH = h;
    const token: number = this.defaultToken(c, w, h);
    this.tokenWorld = token;
    this.worldW = this.worldWidthFor(c, h, token, w);
    this.dense = c > 120;
    const form: string = IconForm.resolved();
    const jelly: boolean = form === 'jelly';
    this.formFlag = form;
    this.formNow = form;
    this.jellyFlag = jelly;
    this.phys.setup(c, this.worldW, h, token, jelly);
    if (!this.zoomInit) {
      this.zoom = 1;
      this.zoomInit = true;
    }
    // 初始镜头：世界居中（世界比屏幕宽 → 看到中段堆叠；拖上方空白平移看其他处）
    this.camX = (this.worldW - w / this.zoom) * 0.5;
    this.camY = (h - h / this.zoom) * 0.5;
    this.clampCam();
    const old: TiltBody[] = this.bodies;
    const arr: TiltBody[] = [];
    let reused: number = 0;
    let created: number = 0;
    for (let i = 0; i < c; i++) {
      const id: string = this.ids[i];
      let b: TiltBody | null = null;
      for (let k = 0; k < old.length; k++) {
        if (old[k].id === id) {
          b = old[k];
          break;
        }
      }
      if (b === null) {
        b = new TiltBody();
        b.id = id;
        b.z = 0;
        b.w = Math.round(token * this.zoom);
        created++;
      } else {
        reused++;
      }
      b.pressed = false;
      b.sx = 1;
      b.sy = 1;
      b.ang = 0;
      this.placeBody(i, b);
      arr.push(b);
    }
    this.bodies = arr;
    this.renderEpoch++;
    if (c <= 120) {
      this.shown = arr;
    } else {
      this.shown = [];
      this.showChunk(this.renderEpoch, 0, 48);
    }
    this.pressedId = '';
    this.pressedBody = null;
    this.pressedName = '';
    this.favMsg = '';
    this.longFired = false;
    this.panning = false;
    this.clearPressTimer();
    this.slow = 1;
    this.builtKey = this.ids.join(',');
    this.sizeKey = Math.round(w) + 'x' + Math.round(h);
    this.phys.wake();
    this.wrote = 0;
    console.info('TILT_SETUP n=' + c + ' tokenWorld=' + token + ' world=' + Math.round(this.worldW) + 'x' + Math.round(h) + ' view=' + Math.round(w) + 'x' + Math.round(h) + ' zoom=' + this.zoom.toFixed(2) + ' mask=' + String(this.dense) + ' form=' + form + ' jelly=' + String(jelly) + ' reused=' + reused + ' created=' + created);
  }

  /** 分批挂载：每 35ms 追加 chunk 个 token（ForEach 按 id 增量创建，旧批不重建） */
  private showChunk(epoch: number, start: number, chunk: number): void {
    if (epoch !== this.renderEpoch) {
      return;
    }
    const total: number = this.bodies.length;
    const end: number = Math.min(total, start + chunk);
    const next: TiltBody[] = [];
    for (let i = 0; i < end; i++) {
      next.push(this.bodies[i]);
    }
    this.shown = next;
    if (end < total) {
      setTimeout(() => {
        this.showChunk(epoch, end, chunk);
      }, 35);
    } else {
      console.info('TILT_RENDER n=' + total + ' chunks=' + Math.ceil(total / chunk));
    }
  }

  private pump(): void {
    const now: number = Date.now();
    let dt: number = (now - this.lastT) / 1000;
    this.lastT = now;
    if (!(dt > 0.001)) {
      dt = 0.016;
    }
    if (dt > 0.12) {
      dt = 0.12;
    }
    if (this.trayW <= 0 || this.trayH <= 0) {
      return;
    }
    const curKey: string = this.ids.join(',');
    const curSize: string = Math.round(this.trayW) + 'x' + Math.round(this.trayH);
    if (curKey !== this.builtKey || curSize !== this.sizeKey) {
      this.setup(this.trayW, this.trayH);
      return;
    }
    const form: string = IconForm.resolved();
    if (form !== this.formFlag) {
      this.formFlag = form;
      this.formNow = form;
      const jelly: boolean = form === 'jelly';
      if (jelly !== this.jellyFlag) {
        this.jellyFlag = jelly;
        this.phys.setMode(jelly);
      }
      const nf: number = this.bodies.length;
      for (let i = 0; i < nf; i++) {
        const bf: TiltBody = this.bodies[i];
        bf.form = form;
        bf.deco = !this.dense && bf.w >= 28;
      }
      console.info('TILT_MODE form=' + form);
    }
    const gr: number[] = this.gravity();
    const wasSleep: boolean = this.phys.sleeping;
    this.phys.step(dt * this.slow, gr[0], gr[1]);
    this.pumpCount++;
    if (wasSleep && !this.phys.sleeping) {
      console.info('TILT_WAKE reason=gravity n=' + this.phys.n);
    }
    if (this.phys.moved) {
      const n: number = this.bodies.length;
      for (let i = 0; i < n; i++) {
        this.placeBody(i, this.bodies[i]);
      }
      this.wrote++;
      if (!wasSleep && this.phys.sleeping) {
        console.info('TILT_SLEEP n=' + this.phys.n + ' pumps=' + this.pumpCount + ' writes=' + this.wrote + ' steps=' + this.phys.stepsTotal);
      }
    }
    if (this.pumpCount % 90 === 0) {
      console.info('TILT_STAT tab=' + this.curTabNo + ' active=' + (this.active ? '1' : '0') + ' pumps=' + this.pumpCount + ' writes=' + this.wrote + ' steps=' + this.phys.stepsTotal + ' sleeping=' + String(this.phys.sleeping) + ' n=' + this.phys.n + ' slow=' + String(this.slow) + ' zoom=' + this.zoom.toFixed(2) + ' cam=' + Math.round(this.camX) + ',' + Math.round(this.camY) + ' world=' + Math.round(this.worldW) + 'x' + Math.round(this.worldH));
    }
  }

  private clearPressTimer(): void {
    if (this.pressTimer >= 0) {
      clearTimeout(this.pressTimer);
      this.pressTimer = -1;
    }
  }

  private favText(zh: string, en: string): string {
    const observed: string = this.langObs;
    if (observed.length < 0) {
      return en;
    }
    return L(zh, en);
  }

  private cancelPress(): void {
    this.clearPressTimer();
    this.longFired = false;
    this.panning = false;
    if (this.pressedBody !== null) {
      this.pressedBody.pressed = false;
    }
    this.pressedId = '';
    this.pressedBody = null;
    this.pressedName = '';
    this.slow = 1;
  }

  /** 长按 480ms：收藏/取消收藏（复用 ProgressStore 与既有 32 语收藏文案），不打开游戏 */
  private onLongPress(): void {
    this.pressTimer = -1;
    if (this.pressedId.length === 0 || this.pressedBody === null) {
      return;
    }
    const id: string = this.pressedId;
    this.longFired = true;
    let fav: boolean = false;
    try {
      ProgressStore.toggleFavorite(id);
      fav = ProgressStore.isFavorite(id);
      this.favMsg = fav ? this.favText('⭐ 已收藏', '⭐ Saved') : this.favText('已取消收藏', 'Removed');
      this.pressedName = (fav ? '⭐ ' : '') + this.nameOf(id);
    } catch (e) {
      this.favMsg = '';
    }
    console.info('TILT_FAV id=' + id + ' fav=' + String(fav) + ' msg=' + this.favMsg + ' pn=' + this.pressedName);
    try {
      Haptics.tap();
    } catch (e) {
    }
    if (this.favTimer >= 0) {
      clearTimeout(this.favTimer);
    }
    this.favTimer = setTimeout(() => {
      this.favMsg = '';
      this.favTimer = -1;
    }, 2200);
  }

  private beginOrPan(tx: number, ty: number): void {
    if (this.bodies.length === 0) {
      return;
    }
    let best: TiltBody | null = null;
    let bestD: number = 1e18;
    for (let i = 0; i < this.bodies.length; i++) {
      const b: TiltBody = this.bodies[i];
      const dx: number = tx - (b.x + b.w * 0.5);
      const dy: number = ty - (b.y + b.w * 0.5);
      const d2: number = dx * dx + dy * dy;
      if (d2 < bestD) {
        bestD = d2;
        best = b;
      }
    }
    if (best !== null) {
      const hitR: number = Math.max(44, best.w * 0.5 + 12);
      if (bestD <= hitR * hitR) {
        this.beginPressAt(best, Math.round(Math.sqrt(bestD)), tx, ty);
        return;
      }
    }
    // 上方空白（或任意未命中图标处）按下 = 拖动画布平移镜头
    this.cancelPress();
    this.panning = true;
    this.panStartX = tx;
    this.panStartY = ty;
    this.panStartCam = this.camX;
    this.panStartCamY = this.camY;
  }

  private beginPressAt(best: TiltBody, d: number, tx: number, ty: number): void {
    if (this.pressedId.length > 0) {
      return;
    }
    this.pressedId = best.id;
    this.pressedBody = best;
    this.pressX = tx;
    this.pressY = ty;
    this.slow = 0.15;
    this.zTop++;
    best.z = this.zTop;
    best.pressed = true;
    this.pressedName = this.nameOf(best.id);
    this.longFired = false;
    this.clearPressTimer();
    this.pressTimer = setTimeout(() => {
      this.onLongPress();
    }, 480);
    this.phys.wake();
    console.info('TILT_PRESS id=' + best.id + ' d=' + String(d) + ' n=' + this.bodies.length);
    try {
      Haptics.tick();
    } catch (e) {
    }
  }

  private endPress(up: boolean): void {
    if (this.pressedId.length === 0) {
      return;
    }
    const id: string = this.pressedId;
    const wasLong: boolean = this.longFired;
    this.clearPressTimer();
    this.longFired = false;
    if (this.pressedBody !== null) {
      this.pressedBody.pressed = false;
    }
    this.pressedId = '';
    this.pressedBody = null;
    this.pressedName = '';
    this.slow = 1;
    if (up) {
      // 任何抬起都占用本次触摸屏蔽窗：长按抬起时 TiltToken.onClick 也不得再开局
      TiltTouchGuard.lastTouch = Date.now();
    }
    if (up && !wasLong) {
      this.onOpen(id);
    }
  }

  private onFieldTouch(e: TouchEvent): void {
    if (!this.alive || !this.active) {
      return;
    }
    if (e.touches.length > 1) {
      // 双指缩放由 PinchGesture 处理：取消单指按压/平移，避免冲突
      this.cancelPress();
      return;
    }
    if (e.type === TouchType.Down) {
      if (e.touches.length > 0) {
        this.beginOrPan(e.touches[0].x, e.touches[0].y);
      }
    } else if (e.type === TouchType.Move) {
      if (e.touches.length > 0) {
        const tx: number = e.touches[0].x;
        const ty: number = e.touches[0].y;
        if (this.panning) {
          this.camX = this.panStartCam - (tx - this.panStartX) / this.zoom;
          this.camY = this.panStartCamY - (ty - this.panStartY) / this.zoom;
          this.clampCam();
          this.applyCamera();
        } else if (this.pressedId.length > 0) {
          const dx: number = tx - this.pressX;
          const dy: number = ty - this.pressY;
          if (dx * dx + dy * dy > 144) {
            this.cancelPress();
          }
        }
      }
    } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
      if (this.panning) {
        this.panning = false;
        console.info('TILT_PAN cam=' + Math.round(this.camX) + ',' + Math.round(this.camY) + ' zoom=' + this.zoom.toFixed(2));
        return;
      }
      this.endPress(e.type === TouchType.Up);
    }
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      ForEach(this.shown, (b: TiltBody) => {
        TiltToken({ body: b, onOpen: this.onOpen })
      }, (b: TiltBody) => b.id)
      if (this.pressedName.length > 0) {
        Row() {
          Text(this.pressedName)
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .backgroundColor('#D9111827')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(16)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .constraintSize({ maxWidth: '64%' })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .position({ x: 0, y: 6 })
        .zIndex(100000)
        .hitTestBehavior(HitTestMode.None)
      }
      if (this.favMsg.length > 0) {
        Row() {
          Text(this.favMsg)
            .fontSize(12)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .backgroundColor('#E61E293B')
            .padding({ left: 12, right: 12, top: 5, bottom: 5 })
            .borderRadius(14)
            .maxLines(1)
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .position({ x: 0, y: this.pressedName.length > 0 ? 46 : 8 })
        .zIndex(100001)
        .hitTestBehavior(HitTestMode.None)
      }
      Row({ space: 8 }) {
        Text('-')
          .width(34)
          .height(34)
          .borderRadius(17)
          .textAlign(TextAlign.Center)
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .backgroundColor('#CC0F172A')
          .padding({ top: 2 })
          .zIndex(100002)
          .onClick(() => {
            this.zoomBy(-1);
          })
        Text('+')
          .width(34)
          .height(34)
          .borderRadius(17)
          .textAlign(TextAlign.Center)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .backgroundColor('#CC0F172A')
          .padding({ top: 4 })
          .zIndex(100002)
          .onClick(() => {
            this.zoomBy(1);
          })
      }
      .position({ x: Math.max(8, this.trayW - 86), y: 6 })
      .zIndex(100002)
    }
    .width('100%')
    .height('100%')
    .clip(true)
    .onAreaChange((_o: Area, n: Area) => {
      const w: number = n.width as number;
      const h: number = n.height as number;
      if (w > 0 && h > 0 && (Math.abs(w - this.trayW) > 2 || Math.abs(h - this.trayH) > 2)) {
        this.trayW = w;
        this.trayH = h;
        this.setup(w, h);
      }
    })
    .onTouch((e: TouchEvent) => {
      this.onFieldTouch(e);
    })
    .gesture(PinchGesture({ fingers: 2, distance: 5 })
      .onActionStart((ev: GestureEvent) => {
        this.pinchBaseZoom = this.zoom;
        this.pinchCenterWorld = this.camX + (this.trayW * 0.5) / this.zoom;
        this.pinchCenterWorldY = this.camY + (this.trayH * 0.5) / this.zoom;
        this.cancelPress();
      })
      .onActionUpdate((ev: GestureEvent) => {
        let z: number = this.pinchBaseZoom * ev.scale;
        if (z < 0.7) { z = 0.7; }
        if (z > 1.9) { z = 1.9; }
        this.setZoom(z, this.pinchCenterWorld, this.pinchCenterWorldY);
      })
      .onActionEnd((ev: GestureEvent) => {
        console.info('TILT_ZOOM mode=pinch zoom=' + this.zoom.toFixed(2) + ' cam=' + Math.round(this.camX) + ',' + Math.round(this.camY));
      }))
  }
}
