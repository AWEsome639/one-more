/**
 * RC770 · 首页布局模式（奥森 2026-12-28）
 *
 * 奥森：「首页那些游戏，现在不是竖列吗？还可以改成横列、蜂窝状（像 Apple Watch 里一样）等等等等！
 *        还可以来一个『陀螺仪』的，就是所有的图标根据手机陀螺仪感应的重力全部推叠到对应的『底部』，
 *        当然也是一个『过程』（用户还可以不停改变陀螺仪的朝向来玩）」
 *
 * 四档（全部本地持久化，默认 = 竖列 = 现状，零回归）：
 *   list      竖列：现有 2 列（平板 3 / 大屏 4 / 大字与手表 1 列）卡片网格
 *   lanes     横列：同样的彩色卡片排成横向滑动的多行（行 = lanes，左右滑）
 *   honeycomb 蜂窝：Apple Watch 式六角错位集群，可 2D 拖动浏览、居中放大，点图标开局
 *   gravity   陀螺仪：所有游戏图标是软体圆粒，按设备重力方向（GRAVITY 传感器，免权限）
 *             滚落并推叠到对应的「底部」——持续物理过程，可晃动手机玩
 *   planet    星球（RC810）：457 个图标镶嵌在 3D 球面上，可拖动旋转；放大平滑展开为世界地图；
 *             玩过点亮、未玩变暗；分布 自然排布/随机散落/真实世界/我的布局（HomePlanet.ets）
 *
 * 持久化：preferences 的 onemore_progress 库 key = 'homeLayout'（EntryAbility 首帧前恢复）。
 * 变更通知：set() 写 AppStorage('homeLayout') + 递增 AppStorage('layoutRev') → GamesTab 重绘。
 * 调试验收：`--ps layout list|lanes|honeycomb|gravity|planet` → AppStorage('forcedHomeLayout')，
 *           只影响本次进程显示，不改写玩家存档（与 forcedBgDate / forcedShapeStyle 同构）。
 */
export class HomeLayout {
  static readonly LIST: string = 'list';
  static readonly LANES: string = 'lanes';
  static readonly HONEYCOMB: string = 'honeycomb';
  static readonly GRAVITY: string = 'gravity';
  /** RC810：星球（3D 球面图标星图 → 放大展开世界地图） */
  static readonly PLANET: string = 'planet';
  static readonly IDS: string[] = ['list', 'lanes', 'honeycomb', 'gravity', 'planet'];

  static normalize(id: string): string {
    if (id === 'lanes' || id === 'honeycomb' || id === 'gravity' || id === 'planet') {
      return id;
    }
    return 'list';
  }

  /** 当前生效布局：调试强制 forcedHomeLayout 优先，否则持久化恢复的 homeLayout，缺省 list */
  static current(): string {
    try {
      const f: string | undefined = AppStorage.get<string>('forcedHomeLayout');
      if (f !== undefined && f.length > 0) {
        return HomeLayout.normalize(f);
      }
      const v: string | undefined = AppStorage.get<string>('homeLayout');
      return HomeLayout.normalize(v !== undefined ? v : 'list');
    } catch (e) {
      return 'list';
    }
  }

  static rev(): number {
    try {
      const r: number | undefined = AppStorage.get<number>('layoutRev');
      return r !== undefined ? r : 0;
    } catch (e) {
      return 0;
    }
  }

  /** 切换布局：写 AppStorage('homeLayout') + 递增 layoutRev（持久化由 SettingsTab 调 ProgressStore.saveHomeLayout） */
  static set(id: string): void {
    const m: string = HomeLayout.normalize(id);
    AppStorage.setOrCreate<string>('homeLayout', m);
    AppStorage.setOrCreate<number>('layoutRev', HomeLayout.rev() + 1);
  }

  static isField(id: string): boolean {
    return id === 'lanes' || id === 'honeycomb' || id === 'gravity' || id === 'planet';
  }
}
