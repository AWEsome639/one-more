/**
 * 皮肤系统（第一版）
 *
 * 与「深色/浅色模式」「主题色」正交：模式决定明暗，主题色决定按钮/高亮，
 * 皮肤决定**材质感**（背景、棋盘、棋子、线条）。
 *
 * 持久化：ProgressStore.saveSkin → preferences 的 'skin' 键；启动时 restore。
 */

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
    const v: string = AppStorage.get<string>('skin') ?? '';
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

  static pageBg(themeBg: string): string {
    if (Skin.isDarkBg(themeBg)) { return themeBg; }
    return Skin.def().bg;
  }

  static barBg(themeBg: string): string {
    if (Skin.isDarkBg(themeBg)) { return themeBg; }
    return Skin.def().surface;
  }

  static surfaceBg(themeSurface: string): string {
    if (Skin.isDarkBg(themeSurface)) { return themeSurface; }
    return Skin.def().surface;
  }

  static altBg(themeAlt: string): string {
    if (Skin.isDarkBg(themeAlt)) { return themeAlt; }
    return Skin.def().bg;
  }

  static inkColor(themeInk: string): string {
    if (Skin.isDarkBg(themeInk)) { return Skin.def().ink; }
    return themeInk;
  }

  static inkSoftColor(themeInk: string): string {
    if (Skin.isDarkBg(themeInk)) { return Skin.def().inkSoft; }
    return themeInk;
  }

  static lineColor(themeLine: string): string {
    if (Skin.isDarkBg(themeLine)) { return Skin.def().line; }
    return themeLine;
  }
}
