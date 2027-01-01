/**
 * RC810 · HomePlanet —— 首页第 5 布局「星球」：3D 球面图标星图 + 放大展开世界地图
 *
 * 奥森 2027-01-01 下午新想法（backlog B）：
 *   「缩小：中间一个 3D 球体，所有小游戏图标镶嵌在球面上；球可旋转（像地图 app 的地球）。
 *     玩过的地方点亮，没玩过的暗着；放大到一定程度平滑过渡为平面地图，地图上可写游玩历史、成绩、统计等很多信息。
 *     球面图标分布除默认外，支持随机分布、真实世界地图（按真实地理/城市）、自定义分布。」
 *
 * 实现要点：
 *   · 球面投影：每个游戏一个 (lat, lon) 单位球面点；相机 yaw（中心经度）/ pitch（中心纬度）；正交投影 + 边缘透视缩短与淡出；
 *     z 指数越大越亮的点越靠上（zIndex = pz * 900）。球体底衬一个渐变球（浅色海蓝 / 深色夜蓝），与 457 个图标合成「星球」。
 *   · 缩放 z ∈ [0.8, 5.0]：z ≤ 2.05 纯球体；z ∈ [2.05, 3.05] 平滑 morph（smoothstep）把球面坐标线性展开到等距圆柱投影的世界地图；
 *     z ≥ 3.05 纯平面地图（拖动 = 平移地图，+ / − 或双指继续放大缩小）。morph 期间球底衬淡出、Canvas 海陆背景淡入。
 *   · 地图背景：Canvas 绘制（海洋渐变 + 30° 经纬网 + PlanetGeo 61 个真实陆地轮廓环）；红raw 只在地图可见时按相机变化重绘。
 *   · 分布：自然排布（按列表顺序在北→南等面积纬度带排成马赛克）/ 随机散落（按 id 哈希均匀落球面，筛选不变位）/
 *     真实世界（按 id 哈希落到 PlanetGeo 457 个真实城市坐标）/ 我的布局（自定义：平面地图上拖动图标存 lat/lon，持久化）。
 *   · 点亮：ProgressStore.playsOf(id) > 0 → 亮色 + 金色环 + 地图模式显示局数角标；未玩过 → 低不透明度（0.36）显暗。
 *     从游戏返回首页时 refreshPlayed() 会重新读取并点亮。
 *   · 长按 480ms 任意图标 → 信息卡（名称 / 标语 / 游玩局数 / 最高分 / 通关次数 / 已点亮徽章或「玩一局，点亮它」）。
 *   · 交互根层 onTouch：按下命中最近中心图标 → 480ms 长按信息卡，抬起且未移动未长按 → 开局；拖空白或未长按的图标 → 旋转星球（带惯性）；
 *     地图态拖动 → 平移；自定义 + 编辑布局态拖动图标 → 改 lat/lon 并保存。顶部胶囊、缩放按钮、底部编辑条/信息卡用 inUi() 触摸区隔离。
 *   · 渐进挂载：457 个轻量 token 每 35ms 追加 48 个（同 RC808 GravityField 套路），避免单帧建 457 棵子树造成 appfreeze；
 *     每帧只改 @Observed PlanetBody 的 @Track 字段（x/y/w/op/z/badge）→ PlanetToken(@ObjectLink) 只刷变化的 token。
 *   · 生命周期：只在首页 Tab 可见且 App 前台时跑 33ms 循环（curTab / homeVisible / appForeground 三个 StorageProp 观察源）。
 *   · 验收注入（--ps，只影响本次进程显示，不写玩家存档）：
 *       layout=planet（HomeLayout）；planetDist=default|random|world|custom；planetZoom=0.8..5；planetRot="yaw,pitch"（中心经度/纬度）。
 *   · 日志：PLANET_SETUP / PLANET_DIST / PLANET_ZOOM / PLANET_ZOOMBTN / PLANET_ROT / PLANET_RENDER / PLANET_OPEN /
 *     PLANET_INFO / PLANET_EDIT / PLANET_CUSTOM_SAVE / PLANET_CUSTOM_RESET / PLANET_VIS / PLANET_STAT。
 */
import { GameMeta, findGame, displayName, displayTagline } from '../core/GameRegistry';
import { GameIcons } from '../core/GameIcons';
import { Haptics } from '../core/Haptics';
import { L } from '../core/I18n';
import { ProgressStore } from '../core/ProgressStore';
import { PlanetGeo } from '../core/PlanetGeo';

const P_DEG: number = Math.PI / 180;
const P_RAD: number = 180 / Math.PI;
/** 地图每度像素 = R * 角度弧度 * MAP_K（MAP_K=0.9 让展开瞬间与球面中心局部尺度几乎一致，过渡连续） */
const P_MAP_K: number = 0.9;
const P_Z_MIN: number = 0.8;
const P_Z_MAX: number = 5.0;
/** morph 区间：z ≤ 2.05 纯球体；z ≥ 3.05 纯地图 */
const P_M_LO: number = 2.05;
const P_M_HI: number = 3.05;

interface PlanetDistCfg {
  id: string;
  zh: string;
  en: string;
}

const PLANET_DISTS: PlanetDistCfg[] = [
  { id: 'default', zh: '自然排布', en: 'Natural' },
  { id: 'random', zh: '随机散落', en: 'Scattered' },
  { id: 'world', zh: '真实世界', en: 'Real world' },
  { id: 'custom', zh: '我的布局', en: 'My layout' }
];

/** 单个星球图标 token 的可观察状态（@ObjectLink 子组件只订阅自己那一粒） */
@Observed
export class PlanetBody {
  /** ★ 必须 @Track：@Observed 类上被 UI 读取的属性不加 @Track 会报 140110（RC807 真机 jscrash 教训） */
  @Track id: string = '';
  @Track x: number = 0;
  @Track y: number = 0;
  @Track w: number = 16;
  @Track op: number = 0;
  /** 已点亮（玩过至少一局） */
  @Track lit: boolean = false;
  /** 地图模式角标：游玩局数（非地图态或未点亮为空串） */
  @Track badge: string = '';
  /** 叠放层级：球面正面越靠前越大 */
  @Track z: number = 0;
}

/** 根层 onTouch 已处理点击后的屏蔽窗：避免同一次点击又触发 token 的 onClick（读屏 / 键盘的 onClick 仍有效） */
class PlanetTouchGuard {
  static lastTouch: number = 0;
}

@Component
struct PlanetToken {
  @ObjectLink body: PlanetBody;
  onOpen: (id: string) => void = (id: string) => {};

  private art(): Resource {
    const r: Resource | undefined = GameIcons.res(this.body.id);
    if (r !== undefined) {
      return r;
    }
    return $r('app.media.ui_gamepad');
  }

  private name(): string {
    const g: GameMeta | undefined = findGame(this.body.id);
    if (g !== undefined) {
      return displayName(g);
    }
    return this.body.id;
  }

  private corner(): number {
    return Math.round(this.body.w * 0.24);
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Image(this.art())
        .width(this.body.w)
        .height(this.body.w)
        .objectFit(ImageFit.Contain)
        .draggable(false)
      if (this.body.lit) {
        Column()
          .width(this.body.w)
          .height(this.body.w)
          .borderRadius(this.corner())
          .border({ width: this.body.w >= 22 ? 1.6 : 1, color: '#FFFFD166' })
          .hitTestBehavior(HitTestMode.None)
      }
      if (this.body.badge.length > 0) {
        Text(this.body.badge)
          .fontSize(9)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FF3B1F00')
          .backgroundColor('#FFFFE08A')
          .padding({ left: 3, right: 3, top: 0, bottom: 1 })
          .borderRadius(6)
          .maxLines(1)
          .position({ x: this.body.w - 7, y: -3 })
          .hitTestBehavior(HitTestMode.None)
      }
    }
    .width(this.body.w)
    .height(this.body.w)
    .opacity(this.body.op)
    .position({ x: this.body.x, y: this.body.y })
    .zIndex(this.body.z)
    .accessibilityText(this.name())
    .accessibilityLevel('yes')
    .onClick(() => {
      if (Date.now() - PlanetTouchGuard.lastTouch < 450) {
        return;
      }
      this.onOpen(this.body.id);
    })
  }
}

@Component
export struct PlanetField {
  @Prop ids: string[] = [];
  onOpen: (id: string) => void = (id: string) => {};
  /** 活动态观察源：只在首页 Tab 可见且 App 在前台时跑循环（同 GravityField RC807 生命周期修复） */
  @StorageProp('curTab') @Watch('onActiveChange') private curTabNo: number = 0;
  @StorageProp('homeVisible') @Watch('onActiveChange') private homeVisible: boolean = true;
  @StorageProp('appForeground') @Watch('onActiveChange') private appForeground: boolean = true;
  @StorageProp('lang') private langObs: string = 'zh';
  @StorageProp('themeDark') private dark: boolean = false;
  @StorageProp('skin') private skinObs: string = 'classic';
  @State private bodies: PlanetBody[] = [];
  /** 渐进挂载列表（首屏分批渲染，避免单帧建 457 棵子树触发 appfreeze） */
  @State private shown: PlanetBody[] = [];
  @State private distId: string = 'default';
  @State private editMode: boolean = false;
  @State private litCount: number = 0;
  @State private pressedName: string = '';
  /** 球体底衬（浅/深色渐变球） */
  @State private sphX: number = 0;
  @State private sphY: number = 0;
  @State private sphD: number = 160;
  @State private sphOp: number = 1;
  /** 地图 Canvas 底图不透明度（= morph） */
  @State private mapOp: number = 0;
  /** 信息卡状态 */
  @State private infoId: string = '';
  @State private infoName: string = '';
  @State private infoTag: string = '';
  @State private infoPlays: number = 0;
  @State private infoBest: number = 0;
  @State private infoClears: number = 0;
  @State private infoLit: boolean = false;
  private latArr: number[] = [];
  private lonArr: number[] = [];
  private playsArr: number[] = [];
  private litArr: boolean[] = [];
  private customMap: Record<string, number[]> = {};
  private mapCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private mapReady: boolean = false;
  private mapDirty: boolean = true;
  private mapSig: string = '';
  private themeKey: string = '';
  private timer: number = -1;
  private alive: boolean = false;
  private active: boolean = false;
  private lastT: number = 0;
  /** ★ 必须 @State：build 里 +/− 按钮、胶囊宽度、信息卡位置都读它，非响应式会停在 trayW=0 的初始位置（首拍实机按钮跑到左侧压住胶囊） */
  @State private trayW: number = 0;
  @State private trayH: number = 0;
  private cx: number = 0;
  private cy: number = 0;
  private r0: number = 120;
  private zoom: number = 1;
  private zoomTarget: number = 1;
  /** 相机：中心经度（度）/ 中心纬度（度），-180..180 / -78..78 */
  private yawDeg: number = 15;
  private pitchDeg: number = 16;
  private velYaw: number = 0;
  private velPitch: number = 0;
  private builtKey: string = '';
  private sizeKey: string = '';
  private layoutDirty: boolean = true;
  private mountEpoch: number = 0;
  private frames: number = 0;
  private rotates: number = 0;
  private lastLogZoom: number = -1;
  // 触摸状态
  private dragging: boolean = false;
  private ignoreTouch: boolean = false;
  private moved: boolean = false;
  private longFired: boolean = false;
  private downX: number = 0;
  private downY: number = 0;
  private lastX: number = 0;
  private lastY: number = 0;
  private lastMoveT: number = 0;
  private pressX: number = 0;
  private pressY: number = 0;
  private pressedIdx: number = -1;
  private pressTimer: number = -1;
  private customDrag: number = -1;
  private zoomInit: boolean = false;

  aboutToAppear(): void {
    this.alive = true;
    this.readForced();
    this.active = this.canRun();
    if (this.active) {
      this.startLoop();
    }
    console.info('PLANET_VIS active=' + (this.active ? '1' : '0') + ' tab=' + this.curTabNo + ' visible=' + String(this.homeVisible) + ' fg=' + String(this.appForeground));
  }

  aboutToDisappear(): void {
    this.alive = false;
    this.active = false;
    this.stopLoop();
    this.cancelPress();
    console.info('PLANET_VIS active=0 reason=disappear');
  }

  /** 验收注入：planetZoom / planetRot（只在首次进入时读取，不写玩家存档） */
  private readForced(): void {
    if (this.zoomInit) {
      return;
    }
    this.zoomInit = true;
    try {
      const fz: string | undefined = AppStorage.get<string>('forcedPlanetZoom');
      if (fz !== undefined && fz.length > 0) {
        const z: number = Number(fz);
        if (!isNaN(z)) {
          let zz: number = z;
          if (zz < P_Z_MIN) { zz = P_Z_MIN; }
          if (zz > P_Z_MAX) { zz = P_Z_MAX; }
          this.zoom = zz;
          this.zoomTarget = zz;
        }
      }
      const fr: string | undefined = AppStorage.get<string>('forcedPlanetRot');
      if (fr !== undefined && fr.length > 0) {
        const parts: string[] = fr.split(',');
        if (parts.length === 2) {
          const yy: number = Number(parts[0]);
          const pp: number = Number(parts[1]);
          if (!isNaN(yy) && !isNaN(pp)) {
            this.yawDeg = this.wrapLon(yy);
            this.pitchDeg = this.clamp(pp, -78, 78);
          }
        }
      }
    } catch (e) {
    }
  }

  private canRun(): boolean {
    return this.alive && this.curTabNo === 0 && this.homeVisible && this.appForeground;
  }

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
      this.refreshPlayed();
      this.layoutDirty = true;
      this.startLoop();
      console.info('PLANET_VIS active=1 reason=' + reason + ' tab=' + this.curTabNo);
    } else {
      this.stopLoop();
      this.cancelPress();
      this.dragging = false;
      this.customDrag = -1;
      this.velYaw = 0;
      this.velPitch = 0;
      console.info('PLANET_VIS active=0 reason=' + reason + ' tab=' + this.curTabNo);
    }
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

  private clamp(v: number, lo: number, hi: number): number {
    if (v < lo) { return lo; }
    if (v > hi) { return hi; }
    return v;
  }

  private wrapLon(v: number): number {
    let x: number = v;
    while (x > 180) { x -= 360; }
    while (x < -180) { x += 360; }
    return x;
  }

  private t(zh: string, en: string): string {
    const observed: string = this.langObs;
    if (observed.length < 0) {
      return en;
    }
    return L(zh, en);
  }

  private nameOf(id: string): string {
    const g: GameMeta | undefined = findGame(id);
    if (g !== undefined) {
      return displayName(g);
    }
    return id;
  }

  private iconOf(id: string): Resource {
    const r: Resource | undefined = GameIcons.res(id);
    if (r !== undefined) {
      return r;
    }
    return $r('app.media.ui_gamepad');
  }

  /** FNV-1a 32-bit + murmur3 finalizer。
   *  ★ 2027-01-01 实机教训：旧版线性取模（hashInt*9301 % 233280）让同一 id 的 u/v 高度相关 → 随机散落退化成一条 S 曲线，
   *    457 个图标挤在球面一条弧上；改成按 salt 加种子的 FNV-1a + 雪崩混合后 u/v 独立均匀。 */
  private hash01(s: string, salt: number): number {
    let h: number = (2166136261 ^ (salt * 2654435761)) >>> 0;
    for (let i = 0; i < s.length; i++) {
      h = h ^ s.charCodeAt(i);
      h = Math.imul(h, 16777619) >>> 0;
    }
    h = (h ^ (h >>> 16)) >>> 0;
    h = Math.imul(h, 2246822507) >>> 0;
    h = (h ^ (h >>> 13)) >>> 0;
    h = Math.imul(h, 3266489909) >>> 0;
    h = (h ^ (h >>> 16)) >>> 0;
    return h / 4294967296;
  }

  private hashU32(s: string): number {
    let h: number = 2166136261;
    for (let i = 0; i < s.length; i++) {
      h = h ^ s.charCodeAt(i);
      h = Math.imul(h, 16777619) >>> 0;
    }
    h = (h ^ (h >>> 16)) >>> 0;
    h = Math.imul(h, 2246822507) >>> 0;
    h = (h ^ (h >>> 13)) >>> 0;
    return h >>> 0;
  }

  /** 惯性速度限幅：uitest drag / 合并触摸事件会让 dt 极小 → 速度尖峰（实机曾一拖甩 187°） */
  private clampVel(): void {
    if (this.velYaw > 320) { this.velYaw = 320; }
    if (this.velYaw < -320) { this.velYaw = -320; }
    if (this.velPitch > 220) { this.velPitch = 220; }
    if (this.velPitch < -220) { this.velPitch = -220; }
  }

  /** 自然排布：北→南等面积纬度带，每带按 cos(lat) 配数量（格子近似正方），带间经度错半格 */
  private mosaic(n: number): number[][] {
    const out: number[][] = [];
    if (n <= 0) {
      return out;
    }
    let k: number = Math.round(Math.sqrt(Math.PI * n / 4));
    if (k < 2) { k = 2; }
    if (k > 28) { k = 28; }
    const w: number[] = [];
    const latK: number[] = [];
    let sumC: number = 0;
    for (let r = 0; r < k; r++) {
      const lat: number = 90 - (r + 0.5) * 180 / k;
      latK.push(lat);
      const cw: number = Math.max(0.06, Math.cos(lat * P_DEG));
      w.push(cw);
      sumC += cw;
    }
    const cnt: number[] = [];
    let total: number = 0;
    for (let r = 0; r < k; r++) {
      let c: number = Math.round(n * w[r] / sumC);
      if (c < 1) { c = 1; }
      cnt.push(c);
      total += c;
    }
    let mid: number = Math.floor(k / 2);
    let guard: number = 0;
    while (total !== n && guard < 400) {
      guard++;
      if (total < n) {
        cnt[mid]++;
        total++;
      } else if (cnt[mid] > 1) {
        cnt[mid]--;
        total--;
      } else {
        mid = (mid + 1) % k;
      }
    }
    let idx: number = 0;
    for (let r = 0; r < k && idx < n; r++) {
      const c: number = cnt[r];
      const step: number = 360 / c;
      const off: number = (r % 2 === 0) ? 0 : step * 0.5;
      for (let j = 0; j < c && idx < n; j++) {
        const lon: number = this.wrapLon(-180 + step * (j + 0.5) + off);
        out.push([latK[r], lon]);
        idx++;
      }
    }
    while (out.length < n) {
      out.push([0, 0]);
    }
    return out;
  }

  private parseCustom(): void {
    this.customMap = {};
    try {
      const raw: string = ProgressStore.planetCustom();
      if (raw.length > 2) {
        const obj: Record<string, number[]> = JSON.parse(raw) as Record<string, number[]>;
        const ks: string[] = Object.keys(obj);
        for (let i = 0; i < ks.length; i++) {
          const v: number[] = obj[ks[i]];
          if (v !== undefined && v.length === 2) {
            const lo: number = Number(v[0]);
            const la: number = Number(v[1]);
            if (!isNaN(lo) && !isNaN(la)) {
              this.customMap[ks[i]] = [lo, la];
            }
          }
        }
      }
    } catch (e) {
      this.customMap = {};
    }
  }

  /** 按当前分布计算每个 id 的 lat / lon（latArr / lonArr 与 bodies 等长） */
  private loadPositions(): void {
    const n: number = this.bodies.length;
    const lat: number[] = [];
    const lon: number[] = [];
    const dist: string = this.distId;
    if (dist === 'world') {
      const cities: number[][] = PlanetGeo.cities();
      for (let i = 0; i < n; i++) {
        const id: string = this.bodies[i].id;
        const ci: number = this.hashU32(id) % cities.length;
        lon.push(cities[ci][0]);
        lat.push(cities[ci][1]);
      }
    } else if (dist === 'random') {
      for (let i = 0; i < n; i++) {
        const id: string = this.bodies[i].id;
        const u: number = this.hash01(id, 11);
        const v: number = this.hash01(id, 37);
        lat.push(Math.asin(2 * u - 1) * P_RAD);
        lon.push(v * 360 - 180);
      }
    } else if (dist === 'custom') {
      this.parseCustom();
      const base: number[][] = this.mosaic(n);
      for (let i = 0; i < n; i++) {
        const id: string = this.bodies[i].id;
        const sv: number[] | undefined = this.customMap[id];
        if (sv !== undefined) {
          lon.push(sv[0]);
          lat.push(sv[1]);
        } else {
          lat.push(base[i][0]);
          lon.push(base[i][1]);
        }
      }
    } else {
      const base: number[][] = this.mosaic(n);
      for (let i = 0; i < n; i++) {
        lat.push(base[i][0]);
        lon.push(base[i][1]);
      }
    }
    this.latArr = lat;
    this.lonArr = lon;
  }

  private effDist(): string {
    try {
      const f: string | undefined = AppStorage.get<string>('forcedPlanetDist');
      if (f !== undefined && (f === 'default' || f === 'random' || f === 'world' || f === 'custom')) {
        return f;
      }
    } catch (e) {
    }
    return ProgressStore.planetDist();
  }

  /** 从 ProgressStore 刷新已点亮状态与局数（进入/返回首页时调用；最多 457 次轻读） */
  private refreshPlayed(): void {
    const n: number = this.bodies.length;
    let count: number = 0;
    for (let i = 0; i < n; i++) {
      const id: string = this.bodies[i].id;
      let p: number = 0;
      try {
        p = ProgressStore.playsOf(id);
      } catch (e) {
        p = 0;
      }
      if (i < this.playsArr.length) {
        this.playsArr[i] = p;
      } else {
        this.playsArr.push(p);
      }
      const lit: boolean = p > 0;
      if (i < this.litArr.length) {
        this.litArr[i] = lit;
      } else {
        this.litArr.push(lit);
      }
      if (lit) {
        count++;
      }
      if (lit !== this.bodies[i].lit) {
        this.bodies[i].lit = lit;
      }
    }
    if (this.litCount !== count) {
      this.litCount = count;
    }
  }

  private morph(): number {
    const z: number = this.zoom;
    if (z <= P_M_LO) {
      return 0;
    }
    if (z >= P_M_HI) {
      return 1;
    }
    const t: number = (z - P_M_LO) / (P_M_HI - P_M_LO);
    return t * t * (3 - 2 * t);
  }

  private mapScale(): number {
    return this.r0 * this.zoom * P_DEG * P_MAP_K;
  }

  private tileBase(n: number): number {
    let k: number = Math.sqrt(457 / Math.max(1, n));
    if (k < 1) { k = 1; }
    if (k > 2.8) { k = 2.8; }
    let t: number = this.r0 * 0.155 * k;
    const cap: number = this.r0 * 0.42;
    if (t > cap) { t = cap; }
    return t;
  }

  /** 几何/列表/尺寸变化时重建 bodies 并渐进挂载 */
  private setup(w: number, h: number): void {
    const curKey: string = this.ids.join(',');
    const curSize: string = Math.round(w) + 'x' + Math.round(h);
    this.trayW = w;
    this.trayH = h;
    this.cx = w * 0.5;
    this.cy = h * 0.5;
    this.r0 = Math.min(w, h) * 0.42;
    const old: PlanetBody[] = this.bodies;
    const arr: PlanetBody[] = [];
    const n: number = this.ids.length;
    for (let i = 0; i < n; i++) {
      const id: string = this.ids[i];
      let b: PlanetBody | null = null;
      for (let k = 0; k < old.length; k++) {
        if (old[k].id === id) {
          b = old[k];
          break;
        }
      }
      if (b === null) {
        b = new PlanetBody();
        b.id = id;
        b.lit = false;
        b.badge = '';
      }
      arr.push(b);
    }
    this.bodies = arr;
    this.litArr = [];
    this.playsArr = [];
    for (let i = 0; i < n; i++) {
      this.litArr.push(false);
      this.playsArr.push(0);
    }
    this.distId = this.effDist();
    this.editMode = false;
    this.customDrag = -1;
    this.loadPositions();
    this.refreshPlayed();
    console.info('PLANET_DIST dist=' + this.distId + ' n=' + n + ' source=setup');
    this.builtKey = curKey;
    this.sizeKey = curSize;
    this.pressedIdx = -1;
    this.pressedName = '';
    this.cancelPress();
    this.layoutDirty = true;
    this.applyLayout();
    this.mountEpoch++;
    if (n <= 120) {
      this.shown = arr;
      console.info('PLANET_RENDER n=' + n + ' chunks=1');
    } else {
      this.shown = [];
      this.showChunk(this.mountEpoch, 0, 40);
    }
    console.info('PLANET_SETUP n=' + n + ' tray=' + Math.round(w) + 'x' + Math.round(h) + ' r0=' + this.r0.toFixed(1) + ' dist=' + this.distId + ' zoom=' + this.zoom.toFixed(2) + ' rot=' + this.yawDeg.toFixed(0) + ',' + this.pitchDeg.toFixed(0));
  }

  /** 分批挂载：每 35ms 追加 chunk 个 token（ForEach 按 id 增量创建，旧批不重建） */
  private showChunk(epoch: number, start: number, chunk: number): void {
    if (epoch !== this.mountEpoch) {
      return;
    }
    const total: number = this.bodies.length;
    const end: number = Math.min(total, start + chunk);
    const next: PlanetBody[] = [];
    for (let i = 0; i < end; i++) {
      next.push(this.bodies[i]);
    }
    this.shown = next;
    if (end < total) {
      setTimeout(() => {
        this.showChunk(epoch, end, chunk);
      }, 45);
    } else {
      console.info('PLANET_RENDER n=' + total + ' chunks=' + Math.ceil(total / chunk));
    }
  }

  /** 计算单个 token 的屏幕位置 / 尺寸 / 不透明度并写入 @Track 字段（值不变不写） */
  private placeToken(i: number, m: number, z: number, R: number, pxPerDeg: number, tile: number): void {
    const lat: number = this.latArr[i];
    const lon: number = this.lonArr[i];
    const phi: number = lat * P_DEG;
    const lam: number = this.wrapLon(lon - this.yawDeg) * P_DEG;
    const cf: number = Math.cos(phi);
    const sf: number = Math.sin(phi);
    const lx: number = cf * Math.sin(lam);
    const lz: number = cf * Math.cos(lam);
    const ly: number = sf;
    const pr: number = this.pitchDeg * P_DEG;
    const cp: number = Math.cos(pr);
    const sp: number = Math.sin(pr);
    const px: number = lx;
    const py: number = ly * cp - lz * sp;
    const pz: number = ly * sp + lz * cp;
    let sx: number = this.cx;
    let sy: number = this.cy;
    let wS: number = tile * z * 0.32;
    let vis: number = 0;
    if (pz > 0.0001) {
      sx = this.cx + R * px;
      sy = this.cy - R * py;
      wS = tile * z * (0.32 + 0.68 * Math.sqrt(pz));
      vis = pz >= 0.16 ? 1 : pz / 0.16;
    } else {
      const ml: number = Math.sqrt(px * px + py * py);
      if (ml > 0.0001) {
        sx = this.cx + R * px / ml;
        sy = this.cy - R * py / ml;
      }
      vis = 0;
    }
    let X: number = sx;
    let Y: number = sy;
    let W: number = wS;
    let OP: number = vis;
    if (m > 0) {
      const dx: number = this.wrapLon(lon - this.yawDeg) * pxPerDeg;
      const dy: number = -(lat - this.pitchDeg) * pxPerDeg;
      const mx: number = this.cx + dx;
      const my: number = this.cy + dy;
      let wM: number = pxPerDeg * 3.5;
      if (wM < 15) { wM = 15; }
      if (wM > 44) { wM = 44; }
      X = sx + (mx - sx) * m;
      Y = sy + (my - sy) * m;
      W = wS * (1 - m) + wM * m;
      if (pz > 0.0001) {
        OP = vis * (1 - m) + m;
      } else {
        OP = Math.min(1, m / 0.45);
      }
    }
    const dim: number = this.litArr[i] ? 1 : 0.36;
    let w: number = Math.round(Math.max(8, W) * 10) / 10;
    const op: number = Math.round(this.clamp(OP * dim, 0, 1) * 100) / 100;
    const x: number = Math.round((X - w * 0.5) * 10) / 10;
    const y: number = Math.round((Y - w * 0.5) * 10) / 10;
    const zz: number = Math.round(this.clamp(pz, 0, 1) * 900);
    let badge: string = '';
    if (m >= 0.85 && this.litArr[i] && this.playsArr[i] > 0) {
      badge = String(this.playsArr[i]);
    }
    const b: PlanetBody = this.bodies[i];
    if (b.x !== x) { b.x = x; }
    if (b.y !== y) { b.y = y; }
    if (b.w !== w) { b.w = w; }
    if (b.op !== op) { b.op = op; }
    if (b.z !== zz) { b.z = zz; }
    if (b.badge !== badge) { b.badge = badge; }
  }

  private applyLayout(): void {
    if (this.trayW <= 0 || this.trayH <= 0 || this.bodies.length === 0) {
      return;
    }
    if (this.latArr.length !== this.bodies.length) {
      this.loadPositions();
    }
    const m: number = this.morph();
    const z: number = this.zoom;
    const R: number = this.r0 * z;
    const pxPerDeg: number = R * P_DEG * P_MAP_K;
    const tile: number = this.tileBase(this.bodies.length);
    const nx: number = Math.round(this.cx - R);
    const ny: number = Math.round(this.cy - R);
    const nd: number = Math.round(2 * R);
    if (this.sphX !== nx) { this.sphX = nx; }
    if (this.sphY !== ny) { this.sphY = ny; }
    if (this.sphD !== nd) { this.sphD = nd; }
    const so: number = Math.round(this.clamp(1 - m, 0, 1) * 100) / 100;
    if (this.sphOp !== so) { this.sphOp = so; }
    const mo: number = Math.round(m * 100) / 100;
    if (this.mapOp !== mo) { this.mapOp = mo; }
    const n: number = this.bodies.length;
    for (let i = 0; i < n; i++) {
      this.placeToken(i, m, z, R, pxPerDeg, tile);
    }
  }

  private pump(): void {
    if (this.trayW <= 0 || this.trayH <= 0) {
      return;
    }
    const now: number = Date.now();
    let dt: number = (now - this.lastT) / 1000;
    this.lastT = now;
    if (!(dt > 0.001)) {
      dt = 0.016;
    }
    if (dt > 0.1) {
      dt = 0.1;
    }
    const curKey: string = this.ids.join(',');
    const curSize: string = Math.round(this.trayW) + 'x' + Math.round(this.trayH);
    if (curKey !== this.builtKey || curSize !== this.sizeKey) {
      this.setup(this.trayW, this.trayH);
      return;
    }
    const tk: string = (this.dark ? 'D' : 'L') + curSize;
    if (tk !== this.themeKey) {
      this.themeKey = tk;
      this.mapDirty = true;
    }
    if (Math.abs(this.zoomTarget - this.zoom) > 0.0005) {
      const k: number = Math.min(1, dt * 9);
      this.zoom += (this.zoomTarget - this.zoom) * k;
      if (Math.abs(this.zoomTarget - this.zoom) < 0.002) {
        this.zoom = this.zoomTarget;
      }
      this.layoutDirty = true;
    }
    if (!this.dragging && !this.editMode && (Math.abs(this.velYaw) > 0.08 || Math.abs(this.velPitch) > 0.08)) {
      this.yawDeg += this.velYaw * dt;
      this.pitchDeg = this.clamp(this.pitchDeg + this.velPitch * dt, -78, 78);
      const decay: number = Math.exp(-3.4 * dt);
      this.velYaw *= decay;
      this.velPitch *= decay;
      this.yawDeg = this.wrapLon(this.yawDeg);
      this.layoutDirty = true;
    }
    if (Math.abs(this.zoomTarget - this.zoom) < 0.0005 && this.lastLogZoom !== this.zoom && this.zoom === this.zoomTarget) {
      this.lastLogZoom = this.zoom;
      console.info('PLANET_ZOOM z=' + this.zoom.toFixed(2) + ' morph=' + this.morph().toFixed(2) + ' rot=' + this.yawDeg.toFixed(0) + ',' + this.pitchDeg.toFixed(0));
    }
    if (this.layoutDirty) {
      this.layoutDirty = false;
      this.applyLayout();
    }
    const m: number = this.morph();
    if (m > 0.01) {
      const sig: string = this.yawDeg.toFixed(2) + ',' + this.pitchDeg.toFixed(2) + ',' + this.zoom.toFixed(3) + (this.dark ? 'D' : 'L') + this.sizeKey;
      if (sig !== this.mapSig) {
        this.mapSig = sig;
        this.mapDirty = true;
      }
      if (this.mapDirty) {
        this.mapDirty = false;
        this.drawMapNow();
      }
    }
    this.frames++;
    if (this.frames % 150 === 0) {
      console.info('PLANET_STAT frames=' + this.frames + ' active=' + (this.active ? '1' : '0') + ' n=' + this.bodies.length + ' zoom=' + this.zoom.toFixed(2) + ' morph=' + m.toFixed(2) + ' rot=' + this.yawDeg.toFixed(0) + ',' + this.pitchDeg.toFixed(0) + ' lit=' + this.litCount + ' dist=' + this.distId + ' edit=' + String(this.editMode));
    }
  }

  /** Canvas 画地图底图：海洋渐变 + 30° 经纬网 + PlanetGeo 陆地轮廓 */
  private drawMapNow(): void {
    if (!this.mapReady || this.trayW <= 0 || this.trayH <= 0) {
      return;
    }
    try {
      const ctx: CanvasRenderingContext2D = this.mapCtx;
      const w: number = this.trayW;
      const h: number = this.trayH;
      const pxPerDeg: number = this.mapScale();
      const cx: number = this.cx;
      const cy: number = this.cy;
      const yaw: number = this.yawDeg;
      const pitch: number = this.pitchDeg;
      ctx.clearRect(0, 0, w, h);
      const og: CanvasGradient = ctx.createLinearGradient(0, 0, 0, h);
      if (this.dark) {
        og.addColorStop(0, '#0F2238');
        og.addColorStop(1, '#0A1626');
      } else {
        og.addColorStop(0, '#E8F3FF');
        og.addColorStop(1, '#D2E7FB');
      }
      ctx.fillStyle = og;
      ctx.fillRect(0, 0, w, h);
      const halfLon: number = w * 0.5 / pxPerDeg;
      const halfLat: number = h * 0.5 / pxPerDeg;
      const lonMin: number = yaw - halfLon;
      const lonMax: number = yaw + halfLon;
      const latMax: number = Math.min(90, pitch + halfLat);
      const latMin: number = Math.max(-90, pitch - halfLat);
      ctx.lineWidth = 0.6;
      ctx.strokeStyle = this.dark ? 'rgba(120,160,220,0.18)' : 'rgba(70,120,180,0.16)';
      for (let lon = -180; lon <= 180; lon += 30) {
        for (let oi = -1; oi <= 1; oi++) {
          const L: number = lon + oi * 360;
          if (L < lonMin - 1 || L > lonMax + 1) {
            continue;
          }
          const x: number = cx + (L - yaw) * pxPerDeg;
          ctx.beginPath();
          ctx.moveTo(x, 0);
          ctx.lineTo(x, h);
          ctx.stroke();
        }
      }
      for (let lat = -60; lat <= 60; lat += 30) {
        if (lat < latMin - 1 || lat > latMax + 1) {
          continue;
        }
        const y: number = cy - (lat - pitch) * pxPerDeg;
        ctx.beginPath();
        ctx.moveTo(0, y);
        ctx.lineTo(w, y);
        ctx.stroke();
      }
      const rings: number[][] = PlanetGeo.land();
      ctx.fillStyle = this.dark ? '#213B58' : '#F4ECD9';
      ctx.strokeStyle = this.dark ? '#3A5C86' : '#D6C4A0';
      ctx.lineWidth = 0.8;
      for (let r = 0; r < rings.length; r++) {
        const ring: number[] = rings[r];
        let rmin: number = 999;
        let rmax: number = -999;
        for (let k = 0; k < ring.length; k += 2) {
          const lo: number = ring[k];
          if (lo < rmin) { rmin = lo; }
          if (lo > rmax) { rmax = lo; }
        }
        for (let oi = -1; oi <= 1; oi++) {
          const off: number = oi * 360;
          if (rmax + off < lonMin - 4 || rmin + off > lonMax + 4) {
            continue;
          }
          ctx.beginPath();
          for (let k = 0; k < ring.length; k += 2) {
            const x: number = cx + (ring[k] + off - yaw) * pxPerDeg;
            const y: number = cy - (ring[k + 1] - pitch) * pxPerDeg;
            if (k === 0) {
              ctx.moveTo(x, y);
            } else {
              ctx.lineTo(x, y);
            }
          }
          ctx.closePath();
          ctx.fill();
          ctx.stroke();
        }
      }
    } catch (e) {
    }
  }

  private clearPressTimer(): void {
    if (this.pressTimer >= 0) {
      clearTimeout(this.pressTimer);
      this.pressTimer = -1;
    }
  }

  private cancelPress(): void {
    this.clearPressTimer();
    this.longFired = false;
    this.pressedIdx = -1;
    this.pressedName = '';
  }

  /** 触摸是否落在顶部胶囊 / 右上缩放按钮 / 底部自定义编辑条等 UI 区（这些交给子组件 onClick） */
  private inUi(tx: number, ty: number): boolean {
    if (tx <= this.trayW - 54 && ty <= 84) {
      return true;
    }
    if (tx >= this.trayW - 54 && ty <= 112) {
      return true;
    }
    if (this.distId === 'custom' && this.infoId.length === 0 && ty >= this.trayH - 48) {
      return true;
    }
    return false;
  }

  private hitToken(tx: number, ty: number): number {
    let best: number = -1;
    let bestD: number = 1e18;
    const n: number = this.bodies.length;
    for (let i = 0; i < n; i++) {
      const b: PlanetBody = this.bodies[i];
      if (b.op < 0.16) {
        continue;
      }
      const dx: number = tx - (b.x + b.w * 0.5);
      const dy: number = ty - (b.y + b.w * 0.5);
      const d2: number = dx * dx + dy * dy;
      const rr: number = Math.max(17, b.w * 0.55 + 7);
      if (d2 <= rr * rr && d2 < bestD) {
        bestD = d2;
        best = i;
      }
    }
    return best;
  }

  private onLongPress(): void {
    this.pressTimer = -1;
    if (this.pressedIdx < 0 || this.pressedIdx >= this.bodies.length) {
      return;
    }
    const id: string = this.bodies[this.pressedIdx].id;
    this.longFired = true;
    this.pressedName = '';
    this.showInfo(id);
    try {
      Haptics.tap();
    } catch (e) {
    }
  }

  private showInfo(id: string): void {
    const meta: GameMeta | undefined = findGame(id);
    this.infoId = id;
    this.infoName = meta !== undefined ? displayName(meta) : id;
    this.infoTag = meta !== undefined ? displayTagline(meta) : '';
    let p: number = 0;
    let bst: number = 0;
    let cl: number = 0;
    try {
      p = ProgressStore.playsOf(id);
      bst = ProgressStore.bestOf(id);
      cl = ProgressStore.clearsOf(id);
    } catch (e) {
    }
    this.infoPlays = p;
    this.infoBest = bst;
    this.infoClears = cl;
    this.infoLit = p > 0;
    console.info('PLANET_INFO id=' + id + ' plays=' + p + ' best=' + bst + ' clears=' + cl + ' lit=' + String(p > 0));
  }

  private closeInfo(): void {
    if (this.infoId.length === 0) {
      return;
    }
    this.infoId = '';
    console.info('PLANET_INFO_CLOSE');
  }

  private pickDist(id: string): void {
    if (id === this.distId) {
      return;
    }
    if (this.infoId.length > 0) {
      this.closeInfo();
    }
    this.distId = id;
    this.editMode = false;
    this.customDrag = -1;
    this.velYaw = 0;
    this.velPitch = 0;
    try {
      ProgressStore.savePlanetDist(id);
    } catch (e) {
    }
    this.loadPositions();
    this.layoutDirty = true;
    this.mapDirty = true;
    this.applyLayout();
    try {
      Haptics.tap();
    } catch (e) {
    }
    console.info('PLANET_DIST dist=' + id + ' n=' + this.bodies.length + ' zoom=' + this.zoom.toFixed(2));
  }

  private zoomBy(dir: number): void {
    if (dir > 0) {
      this.zoomTarget = Math.min(P_Z_MAX, this.zoomTarget * 1.3);
    } else {
      this.zoomTarget = Math.max(P_Z_MIN, this.zoomTarget / 1.3);
    }
    this.lastLogZoom = -1;
    try {
      Haptics.tick();
    } catch (e) {
    }
    console.info('PLANET_ZOOMBTN dir=' + dir + ' target=' + this.zoomTarget.toFixed(2));
  }

  private toggleEdit(): void {
    this.editMode = !this.editMode;
    this.customDrag = -1;
    this.velYaw = 0;
    this.velPitch = 0;
    this.cancelPress();
    if (this.editMode) {
      this.zoomTarget = 3.75;
      this.lastLogZoom = -1;
    }
    try {
      Haptics.tap();
    } catch (e) {
    }
    console.info('PLANET_EDIT on=' + String(this.editMode) + ' dist=' + this.distId);
  }

  private resetCustom(): void {
    try {
      ProgressStore.savePlanetCustom('');
    } catch (e) {
    }
    this.customMap = {};
    this.editMode = false;
    this.customDrag = -1;
    this.loadPositions();
    this.layoutDirty = true;
    this.applyLayout();
    console.info('PLANET_CUSTOM_RESET n=' + this.bodies.length);
  }

  private saveCustom(): void {
    const map: Record<string, number[]> = {};
    const n: number = this.bodies.length;
    for (let i = 0; i < n; i++) {
      map[this.bodies[i].id] = [Math.round(this.lonArr[i] * 100) / 100, Math.round(this.latArr[i] * 100) / 100];
    }
    try {
      ProgressStore.savePlanetCustom(JSON.stringify(map));
    } catch (e) {
    }
    console.info('PLANET_CUSTOM_SAVE n=' + n + ' bytes=' + JSON.stringify(map).length);
  }

  /** 自定义编辑：把触摸点换算成经纬度写入该 token 并立即摆放 */
  private moveCustomTo(idx: number, tx: number, ty: number): void {
    if (idx < 0 || idx >= this.bodies.length) {
      return;
    }
    const pxPerDeg: number = this.mapScale();
    if (pxPerDeg <= 0.001) {
      return;
    }
    const lon: number = this.wrapLon(this.yawDeg + (tx - this.cx) / pxPerDeg);
    const lat: number = this.clamp(this.pitchDeg - (ty - this.cy) / pxPerDeg, -85, 85);
    this.lonArr[idx] = lon;
    this.latArr[idx] = lat;
    const m: number = this.morph();
    const z: number = this.zoom;
    const R: number = this.r0 * z;
    this.placeToken(idx, m, z, R, pxPerDeg, this.tileBase(this.bodies.length));
  }

  private onFieldTouch(e: TouchEvent): void {
    if (!this.alive || !this.active) {
      return;
    }
    if (e.touches.length > 1) {
      this.cancelPress();
      this.dragging = false;
      this.customDrag = -1;
      this.ignoreTouch = true;
      return;
    }
    if (e.type === TouchType.Down) {
      PlanetTouchGuard.lastTouch = Date.now();
      if (e.touches.length === 0) {
        return;
      }
      const tx: number = e.touches[0].x;
      const ty: number = e.touches[0].y;
      if (this.infoId.length > 0) {
        this.closeInfo();
        this.ignoreTouch = true;
        return;
      }
      if (this.inUi(tx, ty)) {
        this.ignoreTouch = true;
        return;
      }
      this.ignoreTouch = false;
      this.cancelPress();
      this.downX = tx;
      this.downY = ty;
      this.lastX = tx;
      this.lastY = ty;
      this.lastMoveT = Date.now();
      this.moved = false;
      this.longFired = false;
      this.velYaw = 0;
      this.velPitch = 0;
      const hit: number = this.hitToken(tx, ty);
      if (hit >= 0 && !this.editMode) {
        this.pressedIdx = hit;
        this.pressX = tx;
        this.pressY = ty;
        this.pressedName = this.nameOf(this.bodies[hit].id);
        this.clearPressTimer();
        this.pressTimer = setTimeout(() => {
          this.onLongPress();
        }, 480);
        try {
          Haptics.tick();
        } catch (err) {
        }
      } else if (hit >= 0 && this.editMode) {
        this.pressedIdx = hit;
        this.pressX = tx;
        this.pressY = ty;
      } else {
        this.dragging = true;
      }
    } else if (e.type === TouchType.Move) {
      if (this.ignoreTouch || e.touches.length === 0) {
        return;
      }
      const tx: number = e.touches[0].x;
      const ty: number = e.touches[0].y;
      const dx: number = tx - this.lastX;
      const dy: number = ty - this.lastY;
      const now: number = Date.now();
      const dtm: number = Math.max(16, now - this.lastMoveT) / 1000;
      this.lastMoveT = now;
      if (!this.moved && Math.abs(tx - this.downX) + Math.abs(ty - this.downY) > 10) {
        this.moved = true;
      }
      if (this.editMode && this.morph() >= 0.8) {
        if (this.customDrag < 0 && this.moved && this.pressedIdx >= 0) {
          this.customDrag = this.pressedIdx;
          this.pressedName = '';
        }
        if (this.customDrag >= 0) {
          this.moveCustomTo(this.customDrag, tx, ty);
        }
      } else if (this.moved) {
        this.clearPressTimer();
        this.pressedName = '';
        if (this.longFired) {
          // 长按信息卡后手指继续拖动：取消本次长按并收起卡片，转为旋转/平移（实机 09:09 慢拖抓到卡片滞留）
          this.longFired = false;
          if (this.infoId.length > 0) {
            this.closeInfo();
          }
        }
        if (this.morph() >= 0.98) {
          const ppx: number = this.mapScale();
          this.yawDeg = this.wrapLon(this.yawDeg - dx / ppx);
          this.pitchDeg = this.clamp(this.pitchDeg + dy / ppx, -80, 80);
          this.velYaw = -dx / ppx / Math.max(0.008, dtm);
          this.velPitch = dy / ppx / Math.max(0.008, dtm);
        } else {
          const k: number = 57.29578 / Math.max(40, this.r0 * this.zoom) * 1.15;
          this.yawDeg = this.wrapLon(this.yawDeg - dx * k);
          this.pitchDeg = this.clamp(this.pitchDeg + dy * k, -78, 78);
          this.velYaw = -dx * k / Math.max(0.008, dtm);
          this.velPitch = dy * k / Math.max(0.008, dtm);
        }
        this.clampVel();
        this.rotates++;
        this.layoutDirty = true;
        if (this.rotates % 8 === 0) {
          this.mapDirty = true;
        }
      }
      this.lastX = tx;
      this.lastY = ty;
    } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
      this.clearPressTimer();
      PlanetTouchGuard.lastTouch = Date.now();
      if (this.ignoreTouch) {
        this.ignoreTouch = false;
        return;
      }
      const up: boolean = e.type === TouchType.Up;
      if (this.customDrag >= 0) {
        this.customDrag = -1;
        this.pressedIdx = -1;
        this.pressedName = '';
        this.moved = false;
        if (up) {
          this.saveCustom();
        }
        return;
      }
      if (this.dragging) {
        this.dragging = false;
        if (this.moved) {
          console.info('PLANET_ROT yaw=' + this.yawDeg.toFixed(1) + ' pitch=' + this.pitchDeg.toFixed(1) + ' zoom=' + this.zoom.toFixed(2) + ' morph=' + this.morph().toFixed(2) + (this.morph() >= 0.98 ? ' mode=pan' : ' mode=spin'));
        }
        return;
      }
      const idx: number = this.pressedIdx;
      const wasLong: boolean = this.longFired;
      const didMove: boolean = this.moved;
      this.pressedIdx = -1;
      this.pressedName = '';
      this.longFired = false;
      this.moved = false;
      if (up && idx >= 0 && !wasLong && !didMove && !this.editMode) {
        const id: string = this.bodies[idx].id;
        console.info('PLANET_OPEN id=' + id + ' n=' + this.bodies.length);
        this.onOpen(id);
      } else if (up && idx >= 0 && didMove) {
        console.info('PLANET_ROT yaw=' + this.yawDeg.toFixed(1) + ' pitch=' + this.pitchDeg.toFixed(1) + ' zoom=' + this.zoom.toFixed(2) + ' morph=' + this.morph().toFixed(2) + (this.morph() >= 0.98 ? ' mode=pan' : ' mode=spin'));
      }
    }
  }

  private litText(): string {
    const s: string = this.t('已点亮 {n} / {t}', 'Lit {n} / {t}');
    return s.replace('{n}', String(this.litCount)).replace('{t}', String(this.ids.length));
  }

  private infoInk(): string {
    return this.dark ? '#FFF5F8FC' : '#FF101828';
  }

  private infoSoft(): string {
    return this.dark ? '#FFB7C6DB' : '#FF5B6B80';
  }

  @Builder
  statCell(value: string, label: string) {
    Column({ space: 2 }) {
      Text(value)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.infoInk())
        .maxLines(1)
      Text(label)
        .fontSize(10.5)
        .fontColor(this.infoSoft())
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .alignItems(HorizontalAlign.Center)
    .layoutWeight(1)
  }

  @Builder
  infoCard() {
    Column({ space: 10 }) {
      Row({ space: 10 }) {
        Image(this.iconOf(this.infoId))
          .width(46)
          .height(46)
          .borderRadius(12)
          .clip(true)
          .objectFit(ImageFit.Contain)
          .draggable(false)
        Column({ space: 2 }) {
          Row({ space: 6 }) {
            Text(this.infoName)
              .fontSize(15.5)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.infoInk())
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .constraintSize({ maxWidth: '72%' })
            if (this.infoLit) {
              Text(this.t('已点亮', 'Lit'))
                .fontSize(9.5)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FF3B1F00')
                .backgroundColor('#FFFFD166')
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .borderRadius(8)
                .maxLines(1)
            }
          }
          .alignItems(VerticalAlign.Center)
          Text(this.infoTag)
            .fontSize(11.5)
            .fontColor(this.infoSoft())
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text('×')
          .width(26)
          .height(26)
          .textAlign(TextAlign.Center)
          .fontSize(18)
          .fontColor(this.infoSoft())
          .backgroundColor(this.dark ? '#33FFFFFF' : '#14000000')
          .borderRadius(13)
          .accessibilityText(this.t('关闭', 'Close'))
          .onClick(() => {
            this.closeInfo();
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
      Row() {
        this.statCell(String(this.infoPlays), this.t('游玩局数', 'Rounds played'))
        this.statCell(this.infoBest > 0 ? String(this.infoBest) : '—', this.t('最高分', 'Best score'))
        this.statCell(String(this.infoClears), this.t('通关次数', 'Clears'))
      }
      .width('100%')
      if (!this.infoLit) {
        Text(this.t('玩一局，点亮它', 'Play a round to light it up'))
          .fontSize(11.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.dark ? '#FFE8C879' : '#FF9A6B00')
          .width('100%')
          .textAlign(TextAlign.Center)
          .maxLines(1)
      }
    }
    .width('100%')
    .constraintSize({ maxWidth: 420 })
    .padding({ left: 14, right: 14, top: 12, bottom: 12 })
    .backgroundColor(this.dark ? '#F5182436' : '#F7FFFFFF')
    .borderRadius(18)
    .border({ width: 1, color: this.dark ? '#26FFFFFF' : '#14000000' })
    .shadow({ radius: 18, color: '#33000000', offsetX: 0, offsetY: 6 })
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // ① 地图底图（Canvas：海洋 + 经纬网 + 陆地；仅地图可见时绘制）
      Canvas(this.mapCtx)
        .width('100%')
        .height('100%')
        .opacity(this.mapOp)
        .hitTestBehavior(HitTestMode.None)
        .onReady(() => {
          this.mapReady = true;
          this.mapDirty = true;
        })
      // ② 星球底衬（渐变球体，morph 时淡出）
      Column()
        .width(this.sphD)
        .height(this.sphD)
        .borderRadius(this.sphD * 0.5)
        .position({ x: this.sphX, y: this.sphY })
        .opacity(this.sphOp)
        .linearGradient({
          angle: 135,
          colors: this.dark
            ? [['#FF2C4C73', 0.0], ['#FF1B3350', 0.55], ['#FF0C1A2C', 1.0]]
            : [['#FFEAF4FF', 0.0], ['#FFB9DAF7', 0.5], ['#FF7FB4E8', 1.0]]
        })
        .hitTestBehavior(HitTestMode.None)
      // ③ 图标 tokens（@ObjectLink 只刷变化的粒）
      ForEach(this.shown, (b: PlanetBody) => {
        PlanetToken({ body: b, onOpen: this.onOpen })
      }, (b: PlanetBody) => b.id)
      // ④ 顶部分布胶囊 + 点亮计数
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(PLANET_DISTS, (d: PlanetDistCfg) => {
          Text(this.t(d.zh, d.en))
            .fontSize(11)
            .fontWeight(this.distId === d.id ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.distId === d.id ? '#FF101828' : '#FFF2F6FC')
            .backgroundColor(this.distId === d.id ? '#FFFFD166' : '#CC0F172A')
            .padding({ left: 9, right: 9, top: 5, bottom: 5 })
            .borderRadius(13)
            .maxLines(1)
            .margin({ right: 4, bottom: 4 })
            .onClick(() => {
              this.pickDist(d.id);
            })
        }, (d: PlanetDistCfg) => d.id)
        Text(this.litText())
          .fontSize(10.5)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFE8EEF8')
          .backgroundColor('#7A0F172A')
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .borderRadius(13)
          .maxLines(1)
          .margin({ right: 4, bottom: 4 })
      }
      .width(this.trayW > 0 ? this.trayW - 62 : 280)
      .position({ x: 8, y: 6 })
      .zIndex(100002)
      // ⑤ 右下 + / − 缩放（纵向）
      Column({ space: 8 }) {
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
          .accessibilityText('+')
          .onClick(() => {
            this.zoomBy(1);
          })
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
          .accessibilityText(this.t('退回星球视角', 'Back to globe view'))
          .onClick(() => {
            this.zoomBy(-1);
          })
      }
      .position({ x: Math.max(8, this.trayW - 42), y: 6 })
      .zIndex(100003)
      // ⑥ 底部：自定义分布时的编辑 / 重置按钮（信息卡打开时让位）
      if (this.distId === 'custom' && this.infoId.length === 0) {
        Row({ space: 8 }) {
          Text(this.editMode ? this.t('完成', 'Done') : this.t('编辑布局', 'Edit layout'))
            .fontSize(11.5)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.editMode ? '#FF101828' : '#FFF2F6FC')
            .backgroundColor(this.editMode ? '#FFFFD166' : '#D90F172A')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(15)
            .maxLines(1)
            .onClick(() => {
              this.toggleEdit();
            })
          Text(this.t('重置布局', 'Reset layout'))
            .fontSize(11.5)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFF2F6FC')
            .backgroundColor('#D90F172A')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(15)
            .maxLines(1)
            .onClick(() => {
              this.resetCustom();
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .position({ x: 0, y: Math.max(8, this.trayH - 38) })
        .zIndex(100004)
      }
      // ⑦ 自定义编辑提示
      if (this.editMode && this.infoId.length === 0) {
        Row() {
          Text(this.t('拖动图标，摆到喜欢的位置', 'Drag icons to the spots you like'))
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .backgroundColor('#D9111827')
            .padding({ left: 12, right: 12, top: 5, bottom: 5 })
            .borderRadius(14)
            .maxLines(1)
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .position({ x: 0, y: Math.max(8, this.trayH - 72) })
        .zIndex(100004)
        .hitTestBehavior(HitTestMode.None)
      }
      // ⑧ 按住图标时底部名称胶囊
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
            .constraintSize({ maxWidth: '70%' })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .position({ x: 0, y: Math.max(8, this.trayH - 40) })
        .zIndex(100020)
        .hitTestBehavior(HitTestMode.None)
      }
      // ⑨ 信息卡（长按图标）
      if (this.infoId.length > 0) {
        Row() {
          this.infoCard()
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ left: 14, right: 14 })
        .position({ x: 0, y: Math.max(24, this.trayH - 176) })
        .zIndex(100010)
      }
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
  }
}
