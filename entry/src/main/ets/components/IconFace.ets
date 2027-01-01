/**
 * RC770 · IconFace —— 游戏图标的「图标形态」统一渲染件（奥森 2026-12-28）
 *
 * 所有首页布局（竖列 / 横列 / 蜂窝 / 陀螺仪）的游戏图标都走这里，保证「图标形态」在每种布局都适用：
 *   classic  经典圆角：原始 PNG（现状零回归：尺寸、投影、观感与 RC769 完全一致）
 *   sharp    硬朗直角：同色底板 0 圆角（方角方形）
 *   pill     胶囊圆润：同色底板 50% 圆角（正圆）
 *   seal     方印雅致：同色底板 14% 小圆角 + 内描边印框
 *   jelly    果冻 Q 弹：软糖轮廓（大圆角）+ 同色底板 + 顶部高光 + 右上反光 + 半透明厚边；
 *            持续 Q 弹呼吸（挤压-回弹循环，按 id 错相位 → 一排图标此起彼伏，像一排果冻）；
 *            按下时明显挤压（横向变宽、纵向压扁）松手回弹 —— duang duang。
 *
 * 底色：IconTint.of(id)（从该 PNG 环状采样所得），非 classic 形态的底板因此与图标同色、无接缝。
 * 观察源：@StorageProp('iconForm') / ('iconRev') / ('shapeRev') + ShapeStyle 的存储键，
 *   切换图标形态或界面形状时每张图标即时重绘（不必重建页面）。
 */
import { curves } from '@kit.ArkUI';
import { GameIcons } from '../core/GameIcons';
import { IconForm } from '../core/IconForm';
import { IconTint } from '../core/IconTint';

@Component
export struct IconFace {
  /** ★ 注意：不能叫 id / size —— 会与 ArkUI CustomComponent 的内置属性方法 id() / size() 重名（编译报 not assignable to base type） */
  @Prop gid: string = '';
  @Prop side: number = 56;
  /** 错相位（呼吸/抖动起点），同屏图标错开更像一排活果冻 */
  @Prop seed: number = 0;
  /** 果冻呼吸：陀螺仪里挤压由物理驱动（breathe=false 时不自行缩放） */
  @Prop breathe: boolean = true;
  // ── 观察源（读一遍即建立依赖；改这些值会让图标重绘） ──
  @StorageProp('iconForm') private iconForm: string = 'follow';
  @StorageProp('iconRev') private iconRev: number = 0;
  @StorageProp('shapeRev') private shapeRev: number = 0;
  @StorageProp('shapeStyle') private shapeStyle: string = 'classic';
  @StorageProp('forcedIconForm') private forcedIconForm: string = '';
  @StorageProp('forcedShapeStyle') private forcedShapeStyle: string = '';
  @State private wob: boolean = false;
  @State private pressed: boolean = false;
  private timer: number = -1;
  private alive: boolean = false;

  aboutToAppear(): void {
    this.alive = true;
    if (!this.breathe) {
      return; // ★ 陀螺仪里由物理驱动挤压：不启定时器（437 个 IconFace 各带 interval 会拖垮首屏 → appfreeze 实测）
    }
    const period: number = 1180 + (this.phase() % 5) * 120;
    this.timer = setInterval(() => {
      if (!this.alive) {
        return;
      }
      if (!this.breathe) {
        return;
      }
      if (IconForm.resolved() !== 'jelly') {
        return;
      }
      this.wob = !this.wob;
    }, period);
  }

  aboutToDisappear(): void {
    this.alive = false;
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  /** 稳定相位：同一个 id 永远同一个相位 */
  private phase(): number {
    let h: number = 0;
    for (let i = 0; i < this.gid.length; i++) {
      h = (h * 31 + this.gid.charCodeAt(i)) % 9973;
    }
    return h + this.seed;
  }

  /** 当前解析后的形态（同时声明对存储键的依赖） */
  private form(): string {
    const dep: number = this.iconForm.length + this.iconRev + this.shapeRev + this.shapeStyle.length
      + this.forcedIconForm.length + this.forcedShapeStyle.length;
    if (dep < 0) {
      return 'classic';
    }
    return IconForm.resolved();
  }

  private art(): Resource {
    const r: Resource | undefined = GameIcons.res(this.gid);
    if (r !== undefined) {
      return r;
    }
    return $r('app.media.ui_gamepad');
  }

  private tint(): string {
    return IconTint.of(this.gid);
  }

  /** 非果冻形态的底板圆角 */
  private plateR(): number {
    return IconForm.radiusForSize(this.side, this.form());
  }

  /** 果冻形态的软糖圆角（RC807：不对称四角，走 IconForm.jellyRadii 统一规格） */
  private corner(): BorderRadiuses {
    const r: number[] = IconForm.jellyRadii(this.side);
    return { topLeft: r[0], topRight: r[1], bottomRight: r[2], bottomLeft: r[3] };
  }

  private innerSize(): number {
    return Math.round(this.side * 0.88);
  }

  private glossW(): number {
    return Math.round(this.side * 0.40);
  }

  private glossH(): number {
    return Math.round(this.side * 0.15);
  }

  private glossX(): number {
    return Math.round(this.side * 0.16);
  }

  private glossY(): number {
    return Math.round(this.side * 0.085);
  }

  private dotSize(): number {
    return Math.round(this.side * 0.13);
  }

  private isJelly(): boolean {
    return this.form() === 'jelly';
  }

  private isClassic(): boolean {
    return this.form() === 'classic';
  }

  private isSeal(): boolean {
    return this.form() === 'seal';
  }

  private isPill(): boolean {
    return this.form() === 'pill';
  }

  private sx(): number {
    if (this.pressed) {
      return this.isJelly() ? 1.18 : 0.92;
    }
    if (this.isJelly() && this.breathe) {
      return this.wob ? 1.04 : 0.968;
    }
    return 1;
  }

  private sy(): number {
    if (this.pressed) {
      return this.isJelly() ? 0.83 : 0.92;
    }
    if (this.isJelly() && this.breathe) {
      return this.wob ? 0.962 : 1.034;
    }
    return 1;
  }

  private rot(): number {
    if (this.isJelly() && this.breathe) {
      return this.wob ? 2.4 : -2.4;
    }
    return 0;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.isJelly()) {
        // ① 果冻本体（软糖底色，大圆角 blob）
        Column()
          .width(this.side)
          .height(this.side)
          .backgroundColor(this.tint())
          .borderRadius(this.corner())
        // ② 图标（缩到 88%，露出软糖边）
        Image(this.art())
          .width(this.innerSize())
          .height(this.innerSize())
          .objectFit(ImageFit.Contain)
          .draggable(false)
          .opacity(0.95)
        // ③ 顶部高光（倾斜的亮斑）
        Column()
          .width(this.glossW())
          .height(this.glossH())
          .borderRadius(this.glossH())
          .backgroundColor('#78FFFFFF')
          .position({ x: this.glossX(), y: this.glossY() })
          .rotate({ angle: -20 })
          .hitTestBehavior(HitTestMode.None)
        // ④ 右下反光小圆点（果冻内透感）
        Column()
          .width(this.dotSize())
          .height(this.dotSize())
          .borderRadius(this.dotSize())
          .backgroundColor('#40FFFFFF')
          .position({ x: Math.round(this.side * 0.70), y: Math.round(this.side * 0.72) })
          .hitTestBehavior(HitTestMode.None)
        // ⑤ 半透明厚边（果冻光泽）
        Column()
          .width(this.side)
          .height(this.side)
          .backgroundColor('#00000000')
          .border({ width: 1.5, color: '#66FFFFFF' })
          .borderRadius(this.corner())
          .hitTestBehavior(HitTestMode.None)
      } else {
        if (!this.isClassic()) {
          // 同色底板：承接该形态的轮廓（直角 / 正圆 / 方印小圆角）
          Column()
            .width(this.side)
            .height(this.side)
            .backgroundColor(this.tint())
            .borderRadius(this.plateR())
        }
        Image(this.art())
          .width(this.side)
          .height(this.side)
          .objectFit(ImageFit.Contain)
          .draggable(false)
        if (this.isSeal()) {
          // 方印：内描边印框
          Column()
            .width(this.innerSize())
            .height(this.innerSize())
            .backgroundColor('#00000000')
            .border({ width: 1.2, color: '#73FFFFFF' })
            .borderRadius(Math.round(this.side * 0.085))
            .hitTestBehavior(HitTestMode.None)
        }
        if (this.isPill()) {
          // 胶囊/正圆：一圈极淡的玻璃边
          Column()
            .width(this.side)
            .height(this.side)
            .backgroundColor('#00000000')
            .border({ width: 1, color: '#40FFFFFF' })
            .borderRadius(this.plateR())
            .hitTestBehavior(HitTestMode.None)
        }
      }
    }
    .width(this.side)
    .height(this.side)
    .shadow({ radius: 5, color: '#2A000000', offsetX: 0, offsetY: 1 })
    .scale({ x: this.sx(), y: this.sy() })
    .rotate({ angle: this.rot() })
    .animation({ duration: 360, curve: curves.springMotion(0.26, 0.58) })
    .onTouch((e: TouchEvent) => {
      if (e.type === TouchType.Down) {
        this.pressed = true;
      } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
        this.pressed = false;
      }
    })
  }
}
