/**
 * 轻量动画工具 —— 给 Canvas 游戏补「细腻但不花哨」的小动效
 *
 * 设计口径（奥森 2026-12-09：「细腻动画多一些也挺好的」）：
 *   · 时长 120–200ms，只做「回弹 / 淡入 / 端点轻弹」这类有信息含义的动作；
 *   · 不做背景粒子、不做无意义循环动画；
 *   · 游戏侧只用两个字段：起始时刻 + 进度，绘制时按 ease 取值。
 */
export class Anim {
  /** 标准缓出：先快后慢，适合落子/弹入 */
  static easeOutCubic(t: number): number {
    const x: number = Anim.clamp01(t);
    const inv: number = 1 - x;
    return 1 - inv * inv * inv;
  }

  /** 轻微回弹：0 → 略过 1 → 1，适合棋子落位 */
  static easeOutBack(t: number, overshoot: number = 1.2): number {
    const x: number = Anim.clamp01(t);
    const c: number = overshoot;
    const inv: number = x - 1;
    return 1 + (c + 1) * inv * inv * inv + c * inv * inv;
  }

  /** 进度：从 start 起，过 ms 毫秒返回 1 */
  static progress(start: number, ms: number): number {
    if (start <= 0 || ms <= 0) { return 1; }
    const p: number = (Date.now() - start) / ms;
    return Anim.clamp01(p);
  }

  static lerp(a: number, b: number, t: number): number {
    return a + (b - a) * Anim.clamp01(t);
  }

  static clamp01(t: number): number {
    if (t < 0) { return 0; }
    if (t > 1) { return 1; }
    return t;
  }
}
