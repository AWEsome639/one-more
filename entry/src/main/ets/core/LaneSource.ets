/**
 * RC770 · LaneSource —— 首页「横列」布局的 LazyForEach 数据源（按行分组）
 *
 * 横列 = 同样的彩色卡片排成横向滑动的多行：把 list() 每 `rows` 张切一组（一组 = 一列，列内从上到下），
 * 每组作为一个 ListItem 放进横向 List（List({ listDirection: Axis.Horizontal })）：
 *   · 一组 = 一个 ListItem（LazyForEach 虚拟化：只建视口附近的列）→ 437 款也只建几列卡片
 *   · 列内用 ForEach(grp.items) 直接放 GameCard（每列最多 rows = 1..4 张）
 *   · 整表变化（切分类 / 搜索 / 收藏 tick / 行数变化）由 reset(list, rows) 统一处理：
 *     先比 key（首项 id + 行数）再通知 onDataReloaded（同 key 列不重建）
 *   · 首帧挂载后由列表 onAppear 调 reload()（与 GameSource 同款 LazyForEach 首帧兜底）
 */
import { GameMeta } from './GameRegistry';

export class LaneGroup {
  key: string = '';
  items: GameMeta[] = [];
}

export class LaneSource implements IDataSource {
  private items: LaneGroup[] = [];
  private listeners: DataChangeListener[] = [];

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): LaneGroup {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const i: number = this.listeners.indexOf(listener);
    if (i >= 0) {
      this.listeners.splice(i, 1);
    }
  }

  /** 整表替换（按 rows 分成列），key 没变就不通知 */
  reset(list: GameMeta[], rows: number): void {
    const r: number = Math.max(1, Math.floor(rows));
    const next: LaneGroup[] = [];
    for (let i = 0; i < list.length; i += r) {
      const grp: LaneGroup = new LaneGroup();
      const end: number = Math.min(list.length, i + r);
      for (let k = i; k < end; k++) {
        grp.items.push(list[k]);
      }
      grp.key = grp.items[0].id + '|' + r;
      next.push(grp);
    }
    if (next.length === this.items.length) {
      let same: boolean = true;
      for (let i = 0; i < next.length; i++) {
        if (next[i].key !== this.items[i].key) {
          same = false;
          break;
        }
      }
      if (same) {
        return;
      }
    }
    this.items = next;
    this.notifyAll();
  }

  /** 无条件通知（首帧挂载后兜底） */
  reload(): void {
    this.notifyAll();
  }

  private notifyAll(): void {
    for (let i = 0; i < this.listeners.length; i++) {
      this.listeners[i].onDataReloaded();
    }
  }
}
