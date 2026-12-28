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
 *   GravityField（陀螺仪）：全部游戏图标是软体圆粒（TiltPhysics），由设备重力方向驱动：
 *     读 @ohos.sensor GRAVITY（**不需要任何权限**；已在 SDK 核对 permission: null）→ 屏幕坐标重力方向
 *     屏幕右 = -data.x，屏幕下 = +data.y（传感器与加速度计同号：平放 z≈9.8，竖持 y≈9.8）；
 *     平面分量 < 1.2 时（平放桌面 / 模拟器）保持上一次方向，初始默认朝下 → 图标落到屏幕底部堆叠。
 *     验收注入：AppStorage 'forcedTilt'（`--ps tilt 0,1` / `1,0` / `-0.7,0.7` / `auto` 自动绕圈）。
 *     每帧（~33 ms）由 TiltPhysics 推进并把位置/挤压/转角写入 @Observed TiltBody（@Track）→ TiltToken（@ObjectLink）只更新该粒。
 *     果冻图标形态：更软、带切向黏性（贴合在一起）、碰撞挤压形变更大（Q 弹）。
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
// 陀螺仪 / 重力堆叠 Gravity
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
}

@Component
struct TiltToken {
  @ObjectLink body: TiltBody;
  /** 不能叫 size：与 CustomComponent.size 内置方法重名 */
  @Prop side: number = 32;
  /** 果冻形态：用轻量果冻绘制（底板+图标+高光 3 节点），避免 437 个完整 IconFace（含 @State/订阅）在慢机上 appfreeze */
  @Prop jelly: boolean = false;
  onOpen: (id: string) => void = (id: string) => {};

  private art(): Resource {
    const r: Resource | undefined = GameIcons.res(this.body.id);
    if (r !== undefined) {
      return r;
    }
    return $r('app.media.ui_gamepad');
  }

  private inner(): number {
    return Math.round(this.side * 0.88);
  }

  private blobR(): number {
    return Math.round(this.side * 0.46);
  }

  private gW(): number {
    return Math.round(this.side * 0.40);
  }

  private gH(): number {
    return Math.round(this.side * 0.15);
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.jelly) {
        Column()
          .width(this.side)
          .height(this.side)
          .backgroundColor(IconTint.of(this.body.id))
          .borderRadius(this.blobR())
        Image(this.art())
          .width(this.inner())
          .height(this.inner())
          .objectFit(ImageFit.Contain)
          .draggable(false)
          .opacity(0.95)
        Column()
          .width(this.gW())
          .height(this.gH())
          .borderRadius(this.gH())
          .backgroundColor('#78FFFFFF')
          .position({ x: Math.round(this.side * 0.16), y: Math.round(this.side * 0.085) })
          .rotate({ angle: -20 })
          .hitTestBehavior(HitTestMode.None)
      } else {
        IconFace({ gid: this.body.id, side: this.side, breathe: false })
      }
    }
    .width(this.side)
    .height(this.side)
    .position({ x: this.body.x, y: this.body.y })
    .scale({ x: this.body.sx, y: this.body.sy })
    .rotate({ angle: this.body.ang })
    .accessibilityLevel('no')
    .onClick(() => {
      this.onOpen(this.body.id);
    })
  }
}

@Component
export struct GravityField {
  @Prop ids: string[] = [];
  onOpen: (id: string) => void = (id: string) => {};
  @State private bodies: TiltBody[] = [];
  @State private tokenSize: number = 32;
  /** 果冻形态开关（传给每个 token：轻量果冻还是完整 IconFace） */
  @State private jellyOn: boolean = false;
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
  private alive: boolean = false;

  aboutToAppear(): void {
    this.alive = true;
    this.jellyOn = IconForm.isJelly();
    this.jellyFlag = this.jellyOn;
    this.bindSensor();
    this.startLoop();
  }

  aboutToDisappear(): void {
    this.alive = false;
    this.stopLoop();
    this.unbindSensor();
  }

  private bindSensor(): void {
    if (this.sensorOn) {
      return;
    }
    try {
      // 重力传感器（GRAVITY）：SDK 标注 permission: null —— 不需要任何权限，不触碰隐私口径
      sensor.on(sensor.SensorId.GRAVITY, (data: sensor.GravityResponse) => {
        // 设备坐标：x 右、y 上（屏幕方向）；z 垂直屏幕。
        // 传感器输出「向上」方向向量（同加速度计：平放 z≈+9.8，竖持 y≈+9.8）⇒ 屏幕重力方向：右 = -x，下 = +y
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
      if (!this.alive) {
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

  private tokenFor(c: number, w: number, h: number): number {
    // 按密度选图标尺寸：少数（分类筛选后）→ 大图标；全部 437 → 小圆粒密堆
    const base: number = Math.sqrt(w * h * 0.92 / Math.max(1, c));
    let s: number = Math.round(base);
    if (s < 24) { s = 24; }
    if (s > 46) { s = 46; }
    return s;
  }

  private setup(w: number, h: number): void {
    const c: number = this.ids.length;
    const size: number = this.tokenFor(c, w, h);
    this.tokenSize = size;
    const jelly: boolean = IconForm.isJelly();
    this.jellyFlag = jelly;
    this.phys.setup(c, w, h, size, jelly);
    const arr: TiltBody[] = [];
    for (let i = 0; i < c; i++) {
      const b: TiltBody = new TiltBody();
      b.id = this.ids[i];
      b.x = this.phys.x[i] - size * 0.5;
      b.y = this.phys.y[i] - size * 0.5;
      b.sx = 1;
      b.sy = 1;
      b.ang = 0;
      arr.push(b);
    }
    this.bodies = arr;
    this.builtKey = this.ids.join(',');
    this.sizeKey = Math.round(w) + 'x' + Math.round(h);
  }

  private pump(): void {
    const now: number = Date.now();
    let dt: number = (now - this.lastT) / 1000;
    this.lastT = now;
    if (dt <= 0.001) {
      dt = 0.016;
    }
    if (dt > 0.05) {
      dt = 0.05;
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
    const jelly: boolean = IconForm.isJelly();
    if (jelly !== this.jellyFlag) {
      this.jellyFlag = jelly;
      this.jellyOn = jelly;
      this.phys.rest = jelly ? 0.04 : 0.16;
      this.phys.stick = jelly ? 0.55 : 0.0;
      this.phys.soft = jelly ? 0.32 : 0.55;
      this.phys.damp = jelly ? 2.3 : 1.7;
    }
    const gr: number[] = this.gravity();
    this.phys.step(dt, gr[0], gr[1]);
    const n: number = this.bodies.length;
    const half: number = this.tokenSize * 0.5;
    for (let i = 0; i < n; i++) {
      const b: TiltBody = this.bodies[i];
      b.x = this.phys.x[i] - half;
      b.y = this.phys.y[i] - half;
      const sq: number = this.phys.sq[i];
      if (jelly) {
        b.sx = 1 + 0.26 * sq;
        b.sy = 1 - 0.20 * sq;
        b.ang = this.phys.ang[i] + sq * ((i & 1) === 0 ? 6 : -6);
      } else {
        b.sx = 1 + 0.10 * sq;
        b.sy = 1 - 0.08 * sq;
        b.ang = this.phys.ang[i];
      }
    }
  }

  build() {
    Stack() {
      ForEach(this.bodies, (b: TiltBody) => {
        TiltToken({ body: b, side: this.tokenSize, jelly: this.jellyOn, onOpen: this.onOpen })
      }, (b: TiltBody) => b.id)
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
  }
}
