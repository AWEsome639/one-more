/**
 * Commentary —— 赛后 AI 点评（2026-12-06，AI 优先切片）
 *
 * 设计：
 *  · 优先调用系统本地对话模型（LocalLLM，零包体）；不可用/超时/空回答 ⇒ 规则模板兜底；
 *  · 输入只含「本局结果」的数字与游戏 id，不含身份/设备信息；
 *  · 任何路径不抛异常：调用方拿到的永远是一段可显示的文字。
 */
import { LocalLLM } from './LocalLLM';
import { L } from './I18n';

export interface CommResult {
  gameId: string;
  score: number;
  best: number;
  solved: boolean;
  durationMs: number;
  levelReached: number;
}

export class Commentary {
  /** 组装提示词（可复算：同一结果 → 同一提示词） */
  static prompt(r: CommResult): string {
    return '你是小游戏合集 One More 的赛后点评助手。只用一两句话、不超过 40 字，' +
      '口语化、具体、不夸张。本局：' + r.gameId +
      '，得分 ' + String(r.score) + '，历史最佳 ' + String(r.best) +
      '，' + (r.solved ? '通关' : '未通关') +
      '，用时 ' + String(Math.floor(r.durationMs / 1000)) + ' 秒，到达第 ' + String(r.levelReached) + ' 关。' +
      '请给一句鼓励或指出一个可改进点。';
  }

  /** 规则模板兜底（不依赖任何模型） */
  static fallback(r: CommResult): string {
    if (!r.solved) {
      return L('差一点。下一局先稳一手，别急着抢分。', 'So close. Slow down for one move next time.');
    }
    if (r.best > 0 && r.score >= r.best) {
      return L('新高！这一局的手感记住，下一局照着打。', 'New best! Remember this run and repeat it.');
    }
    if (r.levelReached > 0) {
      return L('打到第 ' + String(r.levelReached) + ' 关，稳。再快一点就更好了。',
        'Reached stage ' + String(r.levelReached) + '. Solid — a little faster next time.');
    }
    return L('这局不错，再来一局试试更高的分。', 'Nice run. One more for a higher score.');
  }

  /** 生成点评：模型可用就用模型，否则模板；永不抛异常 */
  static async generate(r: CommResult, onText: (s: string) => void): Promise<string> {
    const fb: string = Commentary.fallback(r);
    try {
      if (!LocalLLM.available()) { return fb; }
      const ready: boolean = await LocalLLM.init();
      if (!ready) { return fb; }
      let text: string = '';
      const ok: boolean = await LocalLLM.chat(Commentary.prompt(r), (piece: string) => {
        text += piece;
        if (text.length > 0) { onText(text); }
      });
      const clean: string = text.trim();
      if (ok && clean.length > 0) {
        onText(clean);
        return clean.length > 80 ? clean.substring(0, 80) : clean;
      }
    } catch (e) {
      // 任何异常都走兜底
    }
    onText(fb);
    return fb;
  }

  /** 自测：提示词含数字、兜底非空、同一结果提示词稳定 */
  static selftest(): void {
    let ok: boolean = true;
    const r: CommResult = { gameId: 'tidal_four', score: 1785, best: 1722, solved: true, durationMs: 48600, levelReached: 10 };
    const p1: string = Commentary.prompt(r);
    const p2: string = Commentary.prompt(r);
    if (p1 !== p2) { ok = false; }
    if (p1.indexOf('1785') < 0 || p1.indexOf('48') < 0) { ok = false; }
    if (Commentary.fallback(r).length === 0) { ok = false; }
    const lose: CommResult = { gameId: 'banqi', score: 0, best: 0, solved: false, durationMs: 5000, levelReached: 0 };
    if (Commentary.fallback(lose).length === 0) { ok = false; }
    console.log('COMMENTARYTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }
}
