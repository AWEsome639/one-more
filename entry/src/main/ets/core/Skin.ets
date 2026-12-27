/**
 * 皮肤系统（第一版）
 *
 * 与「深色/浅色模式」「主题色」正交：模式决定明暗，主题色决定按钮/高亮，
 * 皮肤决定**材质感**（背景、棋盘、棋子、线条）。
 *
 * 持久化：ProgressStore.saveSkin → preferences 的 'skin' 键；启动时 restore。
 */

import { ViewTune, PaperColors } from './ViewTune';

export interface SkinDef {
  id: string;
  nameZh: string;
  nameEn: string;
  bg: string;          // 应用背景
  surface: string;     // 卡片/面板
  ink: string;         // 主文字
  inkSoft: string;     // 次文字
  line: string;        // 分隔线/描边
  boardLight: string;  // 棋盘浅格
  boardDark: string;   // 棋盘深格
  boardLine: string;   // 棋盘线
  pieceWhite: string;  // 白方棋子底
  pieceBlack: string;  // 黑方棋子底
}

export class Skin {
  /** ★ RC763：阅读模式（护眼/绿色/羊皮纸）纸张调色板是否生效（默认 null = 不干预皮肤/主题） */
  private static paperThemeDark(): boolean {
    try {
      const d: boolean | undefined = AppStorage.get<boolean>('themeDark');
      return d !== undefined ? d : false;
    } catch (e) {
      return false;
    }
  }

  private static paperNow(): PaperColors | null {
    try {
      return ViewTune.paperColors(ViewTune.currentPaper(), Skin.paperThemeDark());
    } catch (e) {
      return null;
    }
  }

  static readonly CLASSIC: string = 'classic';
  static readonly WOOD: string = 'wood';
  static readonly PAPER: string = 'paper';
  static readonly NEON: string = 'neon';
  static readonly PIXEL: string = 'pixel';
  static readonly EYECARE: string = 'eyecare';

  static readonly DEFS: SkinDef[] = [
    {
      id: 'classic', nameZh: '经典', nameEn: 'Classic',
      bg: '#F5F7FB', surface: '#FFFFFF', ink: '#1C1F26', inkSoft: '#5B6472', line: '#E3E7EE',
      boardLight: '#F0D9B5', boardDark: '#B58863', boardLine: '#8B6B4A',
      pieceWhite: '#FFFDF5', pieceBlack: '#23262D'
    },
    {
      id: 'wood', nameZh: '木质', nameEn: 'Wood',
      bg: '#2B1D12', surface: '#3A281A', ink: '#F3E3C9', inkSoft: '#C9B08C', line: '#5A3A22',
      boardLight: '#E8C99B', boardDark: '#9C6B3F', boardLine: '#5A3A22',
      pieceWhite: '#FBF1DE', pieceBlack: '#31200F'
    },
    {
      id: 'paper', nameZh: '纸张', nameEn: 'Paper',
      bg: '#F4EFE6', surface: '#FFFDF8', ink: '#2F2A24', inkSoft: '#6E6458', line: '#D9CFC0',
      boardLight: '#FBF3E2', boardDark: '#8C775A', boardLine: '#7A6A55',
      pieceWhite: '#FFFFFF', pieceBlack: '#2A241C'
    },
    {
      id: 'neon', nameZh: '霓虹', nameEn: 'Neon',
      bg: '#0B0F1A', surface: '#141B2D', ink: '#E8F1FF', inkSoft: '#9FB2D6', line: '#2A3A5C',
      boardLight: '#1E2A44', boardDark: '#2E3E63', boardLine: '#4C6FFF',
      pieceWhite: '#EAF2FF', pieceBlack: '#7C9BFF'
    },
    {
      id: 'pixel', nameZh: '像素', nameEn: 'Pixel',
      bg: '#1A1C1F', surface: '#262A31', ink: '#E6E8EB', inkSoft: '#A4ACB8', line: '#3A414B',
      boardLight: '#C8D0D8', boardDark: '#7C8794', boardLine: '#3A414B',
      pieceWhite: '#F2F4F6', pieceBlack: '#24272C'
    },
    {
      id: 'eyecare', nameZh: '护眼', nameEn: 'Eye care',
      bg: '#E9F1E4', surface: '#F7FBF3', ink: '#2C3A2A', inkSoft: '#5F6F5A', line: '#CBD8C3',
      boardLight: '#F1E9CF', boardDark: '#6B7B52', boardLine: '#6C7A55',
      pieceWhite: '#FFFDF2', pieceBlack: '#2E3A2A'
    }
  ];

  static current(): string {
    // 启动参数 --ps skin <id> 的强制值优先（只用于真机截图，默认没有该键）
    const forced: string = AppStorage.get<string>('forcedSkin') ?? '';
    const v: string = forced.length > 0 ? forced : (AppStorage.get<string>('skin') ?? '');
    return v.length > 0 ? v : Skin.CLASSIC;
  }

  static def(): SkinDef {
    const id: string = Skin.current();
    for (let i = 0; i < Skin.DEFS.length; i++) {
      if (Skin.DEFS[i].id === id) { return Skin.DEFS[i]; }
    }
    return Skin.DEFS[0];
  }

  private static revNum: number = 0;

  /** 每次切皮肤 +1；首页三个 Tab 用它翻转 key，强制用新皮肤重建 */
  static rev(): number { return Skin.revNum; }

  static set(id: string): void {
    console.log('SKINSET ' + id);
    Skin.revNum++;
    AppStorage.setOrCreate('skin', id);
  }

  /** 深色主题（亮度 < 0.42）：皮肤不覆盖页面底，避免与深色模式打架 */
  static isDarkBg(hex: string): boolean {
    if (hex.length < 7) { return false; }
    const r: number = parseInt(hex.substring(1, 3), 16);
    const g: number = parseInt(hex.substring(3, 5), 16);
    const b: number = parseInt(hex.substring(5, 7), 16);
    return (r * 0.299 + g * 0.587 + b * 0.114) / 255 < 0.42;
  }

  /** 深色模式下把皮肤颜色混进主题底色，但把亮度封顶，保证文字对比度不被拉垮 */
  private static ch(hex: string, i: number): number {
    return parseInt(hex.substring(1 + i * 2, 3 + i * 2), 16);
  }

  private static mixHex(a: string, b: string, t: number): string {
    const r: number = Math.round(Skin.ch(a, 0) * (1 - t) + Skin.ch(b, 0) * t);
    const g: number = Math.round(Skin.ch(a, 1) * (1 - t) + Skin.ch(b, 1) * t);
    const bl: number = Math.round(Skin.ch(a, 2) * (1 - t) + Skin.ch(b, 2) * t);
    return '#' + r.toString(16).padStart(2, '0') + g.toString(16).padStart(2, '0')
      + bl.toString(16).padStart(2, '0');
  }

  private static lumOf(hex: string): number {
    const f = (c: number): number => {
      const s: number = c / 255;
      return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
    };
    return 0.2126 * f(Skin.ch(hex, 0)) + 0.7152 * f(Skin.ch(hex, 1)) + 0.0722 * f(Skin.ch(hex, 2));
  }

  /** 混色后按比例压暗，直到亮度 <= maxLum（默认 0.03，够底色又不影响 4.5:1） */
  /** HSL → RGB 分量（ArkTS 不允许把箭头函数存 const，拆成静态方法） */
  private static hueToRgb(p: number, q: number, tt: number): number {
    let x: number = tt;
    if (x < 0) { x = x + 1; }
    if (x > 1) { x = x - 1; }
    if (x < 1 / 6) { return p + (q - p) * 6 * x; }
    if (x < 1 / 2) { return q; }
    if (x < 2 / 3) { return p + (q - p) * (2 / 3 - x) * 6; }
    return p;
  }

  /** 深色皮肤底色：保留皮肤色相/饱和度，亮度固定到暗色档（避免浅色系皮肤在深色下糊成一片） */
  private static tintDark(base: string, skin: string, t: number, maxLum: number): string {
    const r: number = Skin.ch(skin, 0) / 255;
    const g: number = Skin.ch(skin, 1) / 255;
    const b: number = Skin.ch(skin, 2) / 255;
    const mx: number = Math.max(r, Math.max(g, b));
    const mn: number = Math.min(r, Math.min(g, b));
    const l0: number = (mx + mn) / 2;
    let h: number = 0;
    let s: number = 0;
    if (mx > mn) {
      const d: number = mx - mn;
      s = l0 > 0.5 ? d / (2 - mx - mn) : d / (mx + mn);
      if (mx === r) { h = (g - b) / d + (g < b ? 6 : 0); }
      else if (mx === g) { h = (b - r) / d + 2; }
      else { h = (r - g) / d + 4; }
      h = h / 6;
    }
    const targetL: number = 0.09 + Math.min(0.03, maxLum);
    const ss: number = Math.min(1, s * 1.05 + 0.03);
    const q: number = targetL < 0.5 ? targetL * (1 + ss) : targetL + ss - targetL * ss;
    const pp: number = 2 * targetL - q;
    const rr: number = Math.round(Skin.hueToRgb(pp, q, h + 1 / 3) * 255);
    const gg: number = Math.round(Skin.hueToRgb(pp, q, h) * 255);
    const bb: number = Math.round(Skin.hueToRgb(pp, q, h - 1 / 3) * 255);
    return '#' + rr.toString(16).padStart(2, '0') + gg.toString(16).padStart(2, '0')
      + bb.toString(16).padStart(2, '0');
  }

  static pageBg(themeBg: string): string {
    const pp: PaperColors | null = Skin.paperNow();
    if (pp !== null) { return pp.bg; }
    if (Skin.isDarkBg(themeBg)) { return Skin.tintDark(themeBg, Skin.def().bg, 0.40, 0.03); }
    return Skin.def().bg;
  }

  static barBg(themeBg: string): string {
    const pp: PaperColors | null = Skin.paperNow();
    if (pp !== null) { return pp.surface; }
    if (Skin.isDarkBg(themeBg)) { return Skin.tintDark(themeBg, Skin.def().surface, 0.35, 0.03); }
    return Skin.def().surface;
  }

  static surfaceBg(themeSurface: string): string {
    const pp: PaperColors | null = Skin.paperNow();
    if (pp !== null) { return pp.surface; }
    if (Skin.isDarkBg(themeSurface)) { return Skin.tintDark(themeSurface, Skin.def().surface, 0.35, 0.03); }
    return Skin.def().surface;
  }

  static altBg(themeAlt: string): string {
    const pp: PaperColors | null = Skin.paperNow();
    if (pp !== null) { return pp.alt; }
    if (Skin.isDarkBg(themeAlt)) { return Skin.tintDark(themeAlt, Skin.def().bg, 0.30, 0.04); }
    return Skin.def().bg;
  }

  static inkColor(themeInk: string): string {
    const pp: PaperColors | null = Skin.paperNow();
    if (pp !== null) { return pp.ink; }
    if (Skin.isDarkBg(themeInk)) { return Skin.def().ink; }
    return themeInk;
  }

  static inkSoftColor(themeInk: string): string {
    const pp: PaperColors | null = Skin.paperNow();
    if (pp !== null) { return pp.inkSoft; }
    if (Skin.isDarkBg(themeInk)) { return Skin.def().inkSoft; }
    return themeInk;
  }

  static lineColor(themeLine: string): string {
    const pp: PaperColors | null = Skin.paperNow();
    if (pp !== null) { return pp.line; }
    if (Skin.isDarkBg(themeLine)) { return Skin.def().line; }
    return themeLine;
  }
}

/**
 * RC696：六套皮肤材质原创美术（assets/doubao-art-expansion/skin_*.png，1024×1024 原图）。
 * 仅用于设置页的材质预览/选择卡，帮助理解每套皮肤的气质；实际应用底色、棋盘、棋子、
 * 文字对比度与持久化仍完全由 Skin.DEFS 和既有逻辑决定。未知ID回落经典材质图。
 */
export class SkinArt {
  static of(id: string): Resource {
    if (id === 'wood') { return $r('app.media.skin_art_wood'); }
    if (id === 'paper') { return $r('app.media.skin_art_paper'); }
    if (id === 'neon') { return $r('app.media.skin_art_neon'); }
    if (id === 'pixel') { return $r('app.media.skin_art_pixel'); }
    if (id === 'eyecare') { return $r('app.media.skin_art_eye_care'); }
    return $r('app.media.skin_art_classic');
  }
}

/**
 * RC698：六张84vp选择卡专用的256×256 RGBA缩略图（由已审核1024原图Lanczos派生）。
 * 选中材质大图仍走 SkinArt 的1024原图；小卡绝不再解码六张全尺寸图，避免设置页重排卡顿。
 * 资源生成可复算：tools/gen_skin_material_thumbs.py。未知ID回落classic缩略图。
 */
export class SkinThumb {
  static of(id: string): Resource {
    if (id === 'wood') { return $r('app.media.skin_thumb_wood'); }
    if (id === 'paper') { return $r('app.media.skin_thumb_paper'); }
    if (id === 'neon') { return $r('app.media.skin_thumb_neon'); }
    if (id === 'pixel') { return $r('app.media.skin_thumb_pixel'); }
    if (id === 'eyecare') { return $r('app.media.skin_thumb_eye_care'); }
    return $r('app.media.skin_thumb_classic');
  }
}
