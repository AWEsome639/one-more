/**
 * RC763 · 显示与护眼偏好 —— 显示大小（连续滑块）+ 屏幕色温（叠层）+ 阅读模式（纸张底色）
 *
 * 奥森 2026-12-27 新需求：
 *   ① 「可以自己调字号大小、显示大小或者系统默认（手机系统默认）」→ 勾选「跟随系统」为默认；
 *      取消勾选后出现可拖动进度条（左细右粗的粗细渐变条），松手即应用。
 *   ② 「还能调屏幕色温（同时也支持系统默认）」→ 暖/冷半透明叠层（见 tempVeil）。
 *   ③ 「护眼模式、绿色模式、羊皮纸模式（像 WPS 那样）」→ 阅读模式：默认/护眼/绿色/羊皮纸，
 *      由 Skin 的颜色助手统一输出纸张底色、卡片面色与墨色（浅色/深色各一套），与皮肤/主题色正交。
 *
 * 持久化：全部走 preferences 的 onemore_progress 库（EntryAbility 注册 writer，首帧前 loadViewTune 恢复）。
 *   'displaySize' : 'system' 或两位小数字符串 '0.85'..'1.20'（步进 0.05）
 *   'colorTemp'   : system/neutral/warm1/warm2/cool1/cool2
 *   'paperMode'   : default/eye/green/parchment
 * 变更通知：setSize/setPaper 递增 AppStorage 'viewRev' → Index @Watch 重新 apply + 整树重建；
 *   setTemp 由各页 @StorageProp('colorTemp') 直接驱动叠层重绘。
 */

export interface TuneOption {
  id: string;
  /** 中文名（走 I18n 字典，别写死） */
  zh: string;
  /** 英文名（字典缺项时兜底） */
  en: string;
}

/** 阅读模式纸张调色板（浅色/深色各一套，均按 AA 对比度挑选） */
export interface PaperColors {
  bg: string;
  surface: string;
  alt: string;
  ink: string;
  inkSoft: string;
  inkFaint: string;
  line: string;
  lineSoft: string;
}

export class ViewTune {
  static readonly TEXT_SYSTEM: string = 'system';

  /** 显示大小滑块范围与步进（85% .. 120%，步进 5%） */
  static readonly SIZE_MIN: number = 0.85;
  static readonly SIZE_MAX: number = 1.20;
  static readonly SIZE_STEP: number = 0.05;
  /** 取消「跟随系统」时的初始手动值（标准 100%） */
  static readonly DEFAULT_MANUAL_ID: string = '1.00';
  /** 滑块刻度 id（与控件柱数一致；索引 0..SLIDER_IDS.length-1） */
  static readonly SLIDER_IDS: string[] = ['0.85', '0.90', '0.95', '1.00', '1.05', '1.10', '1.15', '1.20'];

  static readonly TEXT_SMALL: string = '0.85';
  static readonly TEXT_STANDARD: string = '1.00';
  static readonly TEXT_LARGE: string = '1.10';
  static readonly TEXT_XLARGE: string = '1.20';

  static readonly TEMP_SYSTEM: string = 'system';
  static readonly TEMP_NEUTRAL: string = 'neutral';
  static readonly TEMP_WARM1: string = 'warm1';
  static readonly TEMP_WARM2: string = 'warm2';
  static readonly TEMP_COOL1: string = 'cool1';
  static readonly TEMP_COOL2: string = 'cool2';

  static readonly PAPER_DEFAULT: string = 'default';
  static readonly PAPER_EYE: string = 'eye';
  static readonly PAPER_GREEN: string = 'green';
  static readonly PAPER_PARCHMENT: string = 'parchment';

  /** 屏幕色温：跟随系统（默认）→ 原色 → 暖色 → 更暖 → 冷色 → 更冷 */
  static readonly TEMPS: TuneOption[] = [
    { id: ViewTune.TEMP_SYSTEM, zh: '跟随系统', en: 'System' },
    { id: ViewTune.TEMP_NEUTRAL, zh: '原色', en: 'Original' },
    { id: ViewTune.TEMP_WARM1, zh: '暖色', en: 'Warm' },
    { id: ViewTune.TEMP_WARM2, zh: '更暖', en: 'Warmer' },
    { id: ViewTune.TEMP_COOL1, zh: '冷色', en: 'Cool' },
    { id: ViewTune.TEMP_COOL2, zh: '更冷', en: 'Cooler' },
  ];

  /** 阅读模式：默认 / 护眼（暖米纸）/ 绿色（豆沙绿）/ 羊皮纸（复古棕黄） */
  static readonly PAPERS: TuneOption[] = [
    { id: ViewTune.PAPER_DEFAULT, zh: '默认', en: 'Default' },
    { id: ViewTune.PAPER_EYE, zh: '护眼', en: 'Eye care' },
    { id: ViewTune.PAPER_GREEN, zh: '绿色', en: 'Green' },
    { id: ViewTune.PAPER_PARCHMENT, zh: '羊皮纸', en: 'Parchment' },
  ];

  /** 2×2 等宽格子的两行（静态引用，供 ForEach 直接遍历，避免 Builder 传数组下标） */
  static readonly PAPERS_ROW1: TuneOption[] = [ViewTune.PAPERS[0], ViewTune.PAPERS[1]];
  static readonly PAPERS_ROW2: TuneOption[] = [ViewTune.PAPERS[2], ViewTune.PAPERS[3]];

  /** 落盘钩子（EntryAbility 注册；Form 等无 UI 进程里为 null，安全跳过） */
  private static writer: ((key: string, value: string) => void) | null = null;

  /** 重建前记住设置页滚动位置（vp）；-1 = 不恢复。由 SettingsTab 写入/消费。 */
  static keepSettingsY: number = -1;

  static bindWriter(fn: (key: string, value: string) => void): void {
    ViewTune.writer = fn;
  }

  /** 规范化显示大小 id：'system' 或 '0.85'..'1.20'（步进 0.05）；旧档位 id 平滑迁移 */
  static normalizeSize(id: string): string {
    if (id === ViewTune.TEXT_SYSTEM) {
      return ViewTune.TEXT_SYSTEM;
    }
    let legacy: string = id;
    if (id === 'small') { legacy = '0.85'; }
    else if (id === 'standard') { legacy = '1.00'; }
    else if (id === 'large') { legacy = '1.10'; }
    else if (id === 'xlarge') { legacy = '1.20'; }
    const n: number = Number(legacy);
    if (isNaN(n)) {
      return ViewTune.TEXT_SYSTEM;
    }
    let idx: number = Math.round((n - ViewTune.SIZE_MIN) / ViewTune.SIZE_STEP);
    if (idx < 0) { idx = 0; }
    const maxIdx: number = ViewTune.SLIDER_IDS.length - 1;
    if (idx > maxIdx) { idx = maxIdx; }
    return ViewTune.sliderId(idx);
  }

  static normalizeTemp(id: string): string {
    for (let i = 0; i < ViewTune.TEMPS.length; i++) {
      if (ViewTune.TEMPS[i].id === id) {
        return id;
      }
    }
    return ViewTune.TEMP_SYSTEM;
  }

  static normalizePaper(id: string): string {
    for (let i = 0; i < ViewTune.PAPERS.length; i++) {
      if (ViewTune.PAPERS[i].id === id) {
        return id;
      }
    }
    return ViewTune.PAPER_DEFAULT;
  }

  /** 当前显示大小 id（默认 'system'） */
  static currentSize(): string {
    try {
      const v: string | undefined = AppStorage.get<string>('displaySize');
      if (v !== undefined && v.length > 0) {
        return ViewTune.normalizeSize(v);
      }
    } catch (e) {
      // AppStorage 还没起来 —— 用默认值
    }
    return ViewTune.TEXT_SYSTEM;
  }

  /** 当前屏幕色温 id（默认 'system'） */
  static currentTemp(): string {
    try {
      const v: string | undefined = AppStorage.get<string>('colorTemp');
      if (v !== undefined && v.length > 0) {
        return ViewTune.normalizeTemp(v);
      }
    } catch (e) {
      // 同上
    }
    return ViewTune.TEMP_SYSTEM;
  }

  /** 当前阅读模式 id（默认 'default'） */
  static currentPaper(): string {
    try {
      const v: string | undefined = AppStorage.get<string>('paperMode');
      if (v !== undefined && v.length > 0) {
        return ViewTune.normalizePaper(v);
      }
    } catch (e) {
      // 同上
    }
    return ViewTune.PAPER_DEFAULT;
  }

  static scaleOfIdx(idx: number): number {
    let i: number = idx;
    const maxIdx: number = ViewTune.SLIDER_IDS.length - 1;
    if (i < 0) { i = 0; }
    if (i > maxIdx) { i = maxIdx; }
    return ViewTune.SIZE_MIN + i * ViewTune.SIZE_STEP;
  }

  static sliderId(idx: number): string {
    const v: number = Math.round(ViewTune.scaleOfIdx(idx) * 100) / 100;
    return v.toFixed(2);
  }

  /** 某个显示大小 id 对应的滑块刻度索引（system 返回标准 100% 的索引，供未勾选时初始位置用） */
  static sliderIndex(id: string): number {
    const norm: string = ViewTune.normalizeSize(id);
    const scale: number = norm === ViewTune.TEXT_SYSTEM ? 1.0 : Number(norm);
    let idx: number = Math.round((scale - ViewTune.SIZE_MIN) / ViewTune.SIZE_STEP);
    const maxIdx: number = ViewTune.SLIDER_IDS.length - 1;
    if (idx < 0) { idx = 0; }
    if (idx > maxIdx) { idx = maxIdx; }
    return idx;
  }

  /** 显示大小倍率：跟随系统 = 1.0（不叠二次放大）；手动 0.85..1.20 连续步进 */
  static textScale(): number {
    const id: string = ViewTune.currentSize();
    if (id === ViewTune.TEXT_SYSTEM) {
      return 1.0;
    }
    const n: number = Number(id);
    if (isNaN(n)) {
      return 1.0;
    }
    return n;
  }

  /**
   * 色温叠层颜色（#AARRGGBB）。
   * 'system' / 'neutral' 返回空串 ⇒ 不叠任何颜色（原样呈现系统 / 应用原色）。
   * 暖色用琥珀橙 #FFB46B，冷色用天空蓝 #7FB3FF；两档低温分别约 8% / 15% 与 7% / 13% 不透明度。
   */
  static tempVeil(id: string): string {
    const n: string = ViewTune.normalizeTemp(id);
    if (n === ViewTune.TEMP_WARM1) {
      return '#14FFB46B';
    }
    if (n === ViewTune.TEMP_WARM2) {
      return '#26FFB46B';
    }
    if (n === ViewTune.TEMP_COOL1) {
      return '#127FB3FF';
    }
    if (n === ViewTune.TEMP_COOL2) {
      return '#227FB3FF';
    }
    return '';
  }

  /** 该色温档是否会实际叠色（决定是否挂叠层） */
  static tempActive(id: string): boolean {
    return ViewTune.tempVeil(id).length > 0;
  }

  /** 选择器小圆点颜色（纯装饰） */
  static tempDot(id: string): string {
    const n: string = ViewTune.normalizeTemp(id);
    if (n === ViewTune.TEMP_WARM1) {
      return '#F59E0B';
    }
    if (n === ViewTune.TEMP_WARM2) {
      return '#EA580C';
    }
    if (n === ViewTune.TEMP_COOL1) {
      return '#60A5FA';
    }
    if (n === ViewTune.TEMP_COOL2) {
      return '#2563EB';
    }
    if (n === ViewTune.TEMP_NEUTRAL) {
      return '#CBD5E1';
    }
    return '#94A3B8';
  }

  /** 阅读模式选项的色样（浅色纸面色，纯装饰） */
  static paperSwatch(id: string): string {
    const n: string = ViewTune.normalizePaper(id);
    if (n === ViewTune.PAPER_EYE) {
      return '#F3EAD6';
    }
    if (n === ViewTune.PAPER_GREEN) {
      return '#C9E7CE';
    }
    if (n === ViewTune.PAPER_PARCHMENT) {
      return '#EDDFBC';
    }
    return '#F8FAFC';
  }

  /** 阅读模式调色板：'default' 返回 null（不干预皮肤/主题）；其余按明暗返回对应纸张调色板 */
  static paperColors(id: string, isDark: boolean): PaperColors | null {
    const n: string = ViewTune.normalizePaper(id);
    if (n === ViewTune.PAPER_EYE) {
      if (isDark) {
        return { bg: '#1B1812', surface: '#26221A', alt: '#2D2820', ink: '#F2EAD8', inkSoft: '#CBBEA4', inkFaint: '#A79A82', line: '#3D3628', lineSoft: '#4A4132' };
      }
      return { bg: '#F3EAD6', surface: '#FBF4E4', alt: '#EDE2C9', ink: '#30291D', inkSoft: '#695B45', inkFaint: '#706149', line: '#D9CBAE', lineSoft: '#CBB997' };
    }
    if (n === ViewTune.PAPER_GREEN) {
      if (isDark) {
        return { bg: '#0F1A13', surface: '#17261C', alt: '#1D2F23', ink: '#E4F2E6', inkSoft: '#A9C6AF', inkFaint: '#86A58E', line: '#2A4432', lineSoft: '#345340' };
      }
      return { bg: '#C9E7CE', surface: '#E4F5E6', alt: '#CFEAD3', ink: '#1D3324', inkSoft: '#42624B', inkFaint: '#52735B', line: '#A6CDAE', lineSoft: '#8FBC99' };
    }
    if (n === ViewTune.PAPER_PARCHMENT) {
      if (isDark) {
        return { bg: '#1F170C', surface: '#2C2112', alt: '#352916', ink: '#F4E6C8', inkSoft: '#CEB68C', inkFaint: '#B39C76', line: '#4A3A20', lineSoft: '#5A4728' };
      }
      return { bg: '#EDDFBC', surface: '#F7ECD2', alt: '#E8D8B1', ink: '#3A2B16', inkSoft: '#6A5635', inkFaint: '#7A6540', line: '#CFBB8E', lineSoft: '#BFAA79' };
    }
    return null;
  }

  private static persist(key: string, value: string): void {
    try {
      const w: ((key: string, value: string) => void) | null = ViewTune.writer;
      if (w !== null) {
        w(key, value);
      }
    } catch (e) {
      // 存储满 / context 失效 ⇒ 静默失败（界面已经切好，不能因为写盘失败报错）
    }
  }

  private static bumpViewRev(): void {
    let rev: number = 0;
    try {
      const cur: number | undefined = AppStorage.get<number>('viewRev');
      if (cur !== undefined) {
        rev = cur;
      }
    } catch (e) {
      rev = 0;
    }
    AppStorage.setOrCreate<number>('viewRev', rev + 1);
  }

  /** 选显示大小：写 AppStorage + 立即落盘 + 递增 viewRev 触发 UiMode 重新 apply 与整树重建 */
  static setSize(id: string): void {
    const n: string = ViewTune.normalizeSize(id);
    AppStorage.setOrCreate<string>('displaySize', n);
    ViewTune.persist('displaySize', n);
    ViewTune.bumpViewRev();
  }

  /** 选屏幕色温：写 AppStorage + 立即落盘（各页 @StorageProp('colorTemp') 自动重绘叠层） */
  static setTemp(id: string): void {
    const n: string = ViewTune.normalizeTemp(id);
    AppStorage.setOrCreate<string>('colorTemp', n);
    ViewTune.persist('colorTemp', n);
  }

  /** 选阅读模式：写 AppStorage + 立即落盘 + 递增 viewRev 让各页用新纸张调色板重建 */
  static setPaper(id: string): void {
    const n: string = ViewTune.normalizePaper(id);
    AppStorage.setOrCreate<string>('paperMode', n);
    ViewTune.persist('paperMode', n);
    ViewTune.bumpViewRev();
  }
}
