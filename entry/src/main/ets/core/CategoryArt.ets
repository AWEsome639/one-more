import { GameCategory } from './GameRegistry';

/**
 * RC702：首页真实分类筛选条的原创插画徽图。
 * 七张分别对应既有GameCategory（经典/棋类/逻辑/数字/记忆/文字/空间）；
 * ALL探索入口用「原创星月牌组」作封面，不改变分类枚举、计数或筛选逻辑。
 * 源图 assets/doubao-art-expansion/category_*.png；由 tools/gen_category_art_thumbs.py
 * 确定性派生128×128 RGBA轻量徽图（8张合计337,722B），仅展示层。
 */
export class CategoryArt {
  static of(category: GameCategory): Resource {
    if (category === GameCategory.CLASSIC) { return $r('app.media.category_art_classic'); }
    if (category === GameCategory.BOARD) { return $r('app.media.category_art_board'); }
    if (category === GameCategory.LOGIC) { return $r('app.media.category_art_logic'); }
    if (category === GameCategory.MATH) { return $r('app.media.category_art_math'); }
    if (category === GameCategory.MEMORY) { return $r('app.media.category_art_memory'); }
    if (category === GameCategory.WORD) { return $r('app.media.category_art_word'); }
    if (category === GameCategory.SPATIAL) { return $r('app.media.category_art_spatial'); }
    if (category === GameCategory.ALL) { return $r('app.media.category_art_card'); }
    return $r('app.media.category_art_classic');
  }
}
