/**
 * 局域网对局核心 —— 把「一局」的局域网协议接进具体游戏
 *
 * 设计（刻意做到**对游戏本体零侵入**）：
 *   井字棋 / 四子棋 / 黑白棋 / 尼姆 都是**确定性游戏** ——
 *   给定同一串落子序列，两边棋盘必然一致。
 *   ⇒ 不需要同步整个棋盘，**只同步"谁在第几手落在哪"**就够了。
 *
 * 流程：
 *   1. 大厅里连上后，双方约定谁是先手（房主固定先手）
 *   2. 落子时调 `LanMatch.record(...)` —— 记进本局历史并发给对方
 *   3. 收到对方的落子 ⇒ `LanMatch.onRemote` 回调 ⇒ 游戏把它当成"对方点的那一步"应用
 *   4. 轮次由 `LanMatch.myTurn()` 判断；不是自己回合就不接受本地点击
 *
 * 为什么单列一层：
 *   网络层（`Lan.ets`）只管收发字节；**回合制规则**属于游戏，但四款游戏共用同一套，
 *   抽出来避免在 4 个文件里各写一遍。
 *
 * 拾海 2026-10-11
 */

import { Lan, LanMsg } from './Lan';
import { ProgressStore } from './ProgressStore';
import { Haptics } from './Haptics';
import { promptAction } from '@kit.ArkUI';

/** 一方 */
export enum Side {
  NONE = 0,
  HOST = 1,   // 房主（先手）
  GUEST = 2   // 加入方（后手）
}

export class LanMatch {
  /** 是否在联机对局中 */
  private static active: boolean = false;
  /** 我是哪一方 */
  private static me: Side = Side.NONE;
  /** 当前轮到谁 */
  private static turn: Side = Side.HOST;
  /** 观战模式：只收不发，回合判断恒 false */
  private static spectating: boolean = false;

  /** 投票暂停：paused 时 myTurn() 恒 false（以 myTurn 判回合的游戏自然冻结输入） */
  static paused: boolean = false;
  private static onPauseReq: () => void = () => {};
  private static onPauseResult: (ok: boolean) => void = (_ok: boolean) => {};

  /** 注册暂停回调：收到请求 / 收到结果 */
  static setPauseHandlers(onReq: () => void, onRes: (ok: boolean) => void): void {
    LanMatch.onPauseReq = onReq;
    LanMatch.onPauseResult = onRes;
  }

  /** 当前是否处于暂停（供各游戏入口早退用） */
  static isPaused(): boolean {
    return LanMatch.paused;
  }

  /** 请求暂停（对方同意后双方冻结输入） */
  static requestPause(): void {
    if (!LanMatch.active) { return; }
    Lan.send({ t: 'pause_req', d: '' });
  }

  /** 回应暂停请求；同意则本地立刻进入暂停 */
  static answerPause(ok: boolean): void {
    if (!LanMatch.active) { return; }
    Lan.send({ t: ok ? 'pause_ok' : 'pause_no', d: '' });
    if (ok) {
      LanMatch.paused = true;
      LanMatch.onPauseResult(true);
    }
  }

  /** 继续对局（任一方可发起，双方解除冻结） */
  static resume(): void {
    if (!LanMatch.active) { return; }
    LanMatch.paused = false;
    Lan.send({ t: 'resume', d: '' });
    LanMatch.onPauseResult(false);
  }
  /** 本局落子历史（"谁:数据"），用来重开时对齐 */
  private static history: string[] = [];
  /** 快捷喊话历史（自测与调试用，不参与对局） */
  static emoteLog: string[] = [];
  /** 收到对方「悔棋请求」/「请求结果」时的回调 —— 由游戏注册 */
  private static onUndoReq: () => void = () => {};
  private static onGive: () => void = () => {};
  private static onItem: (d: string) => void = (_d: string) => {};
  private static onRestartReq: () => void = () => {};
  private static onRestartNo: () => void = () => {};
  private static onUndoResult: (ok: boolean) => void = (_ok: boolean) => {};
  /** 收到对方「重开」时的回调 —— 由页面注册（把棋盘也重置，而不只是换手） */
  private static onRemoteRestart: () => void = () => {};
  /** 收到对方落子时的回调 —— 由游戏注册 */
  private static onRemote: (d: string) => void = () => {};
  /** 本局玩的是哪一款（同步难度要用） */
  private static gameId: string = '';
  /** 开局种子（隐藏信息棋种：军棋/暗棋等下发给双方，保证同一副牌） */
  private static setupSeed: number = 0;
  /** 收到种子时的回调 */
  private static onSetup: (seed: number) => void = (_s: number) => {};

  /**
   * 单独注册"收到对方落子"的回调
   * ★ 为什么需要：`begin()` 是在**大厅**调的，而回调属于**游戏组件** ——
   *   游戏在 `aboutToAppear` 里用这个方法把自己接上。
   */
  static setHandler(onRemote: (d: string) => void): void {
    LanMatch.onRemote = onRemote;
  }

  /** 注册悔棋相关回调：对方请求 / 对方答复 */
  static setGiveHandler(cb: () => void): void {
    LanMatch.onGive = cb;
  }

  static setUndoHandlers(onReq: () => void, onResult: (ok: boolean) => void): void {
    LanMatch.onUndoReq = onReq;
    LanMatch.onUndoResult = onResult;
  }

  /** 我请求悔棋（撤回我刚落的一手；需对方同意） */
  static requestUndo(): void {
    if (!LanMatch.active) { return; }
    Lan.send({ t: 'undo_req', d: '' });
  }

  /** 答复对方的悔棋请求 */
  static answerUndo(ok: boolean): void {
    if (!LanMatch.active) { return; }
    Lan.send({ t: ok ? 'undo_ok' : 'undo_no', d: '' });
  }

  /** 注册「对方请求重开」的回调（页面上把棋盘一起重置） */
  static setRestartHandler(cb: () => void): void {
    LanMatch.onRemoteRestart = cb;
  }

  /** 开局：房主调 host=true */
  static begin(isHost: boolean, onRemote: (d: string) => void, gameId: string = ''): void {
    console.info('LANMATCH begin host=' + String(isHost) + ' game=' + gameId);
    LanMatch.active = true;
    LanMatch.gameId = gameId;
    LanMatch.me = isHost ? Side.HOST : Side.GUEST;
    LanMatch.turn = Side.HOST;          // 房主先手
    LanMatch.history = [];
    LanMatch.onRemote = onRemote;
  }

  /**
   * 观战补历史：把房主发来的 history 逐条交给游戏应用（只画棋盘，不做回合翻转）。
   * 条目形如 'm:4' / 'r:0'（落子）、'B:i' / 'R:i'（炸弹）。
   */
  static applySync(d: string): void {
    try {
      const arr: string[] = JSON.parse(d) as string[];
      if (!arr || arr.length === 0) { return; }
      for (let i = 0; i < arr.length; i++) {
        const e: string = arr[i];
        if (e.length < 3) { continue; }
        const kind: string = e.substring(0, 2);
        if (kind === 'm:' || kind === 'r:') {
          LanMatch.onRemote(e.substring(2));
        }
      }
      LanMatch.turn = Side.HOST;
      console.info('LANMATCH sync applied n=' + String(arr.length));
    } catch (e) {
      // 历史不是合法 JSON 就忽略
    }
  }

  /** 观战开始：active=true 但只收不发（receive 仍会把对方走子交给游戏应用） */
  static beginSpectator(onRemote: (d: string) => void, gameId: string = ''): void {
    LanMatch.active = true;
    LanMatch.spectating = true;
    LanMatch.me = Side.GUEST;
    LanMatch.turn = Side.HOST;
    LanMatch.history = [];
    LanMatch.onRemote = onRemote;
    LanMatch.gameId = gameId;
  }

  /** 结束联机对局 */
  static end(): void {
    LanMatch.paused = false;
    console.info('LANMATCH end');
    LanMatch.active = false;
    LanMatch.spectating = false;
    LanMatch.me = Side.NONE;
    LanMatch.turn = Side.HOST;
    LanMatch.history = [];
    LanMatch.onRemote = () => {};
    LanMatch.setupSeed = 0;
    LanMatch.onSetup = (_s: number) => {};
  }

  /** 注册「收到开局种子」的回调 */
  static setSetupHandler(cb: (seed: number) => void): void {
    LanMatch.onSetup = cb;
  }

  static seedValue(): number { return LanMatch.setupSeed; }

  /** 房主发起一局：记下种子并广播给加入方 */
  static beginSetup(seed: number): void {
    LanMatch.setupSeed = seed;
    if (LanMatch.active && LanMatch.me === Side.HOST) {
      Lan.send({ t: 'seed', d: String(seed) });
    }
  }

  /** 加入方请求一次种子（防止错过广播） */
  static requestSetup(): void {
    if (LanMatch.active && LanMatch.me === Side.GUEST) {
      Lan.send({ t: 'seedReq', d: '' });
    }
  }

  static isActive(): boolean {
    return LanMatch.active;
  }

  static mySide(): Side {
    return LanMatch.me;
  }

  /** 现在是不是我的回合？ */
  static myTurn(): boolean {
    if (LanMatch.paused) { return false; }
    if (LanMatch.spectating) { return false; }
    return LanMatch.active && LanMatch.turn === LanMatch.me;
  }

  /**
   * 我落了一子 —— 记下来并发给对方，然后换手
   * @param d 这一步的载荷（各游戏自定义，如 "4" 表示第 4 格）
   */
  static record(d: string): void {
    if (!LanMatch.active || LanMatch.spectating) {
      return;
    }
    LanMatch.history.push('m:' + d);
    LanMatch.turn = LanMatch.turn === Side.HOST ? Side.GUEST : Side.HOST;
    Lan.send({ t: 'move', d: d });
    Haptics.tap();
  }

  /**
   * 复盘：把本局落子历史压成一行（最多 60 手）。
   * ★ 两端都记录 m/r ⇒ 任一方点「复盘」看到的顺序一致，这就是「复盘共享」的最小实现。
   */
  static replayText(): string {
    const h: string[] = LanMatch.history;
    if (h.length === 0) { return ''; }
    const from: number = h.length > 60 ? h.length - 60 : 0;
    let out: string = '';
    for (let i = from; i < h.length; i++) {
      const e: string = h[i];
      if (e.startsWith('B:') || e.startsWith('R:')) {
        out = out + '💣' + e.substring(2) + ' ';
        continue;
      }
      const mine: boolean = e.startsWith('m:');
      out = out + String(i + 1) + (mine ? '●' : '○') + e.substring(2) + ' ';
    }
    return out.trim();
  }

  /** 快捷喊话：发一句预设短语（不进历史，不换手） */
  static sendEmote(text: string): void {
    if (!LanMatch.active || text.length === 0) { return; }
    LanMatch.emoteLog.push('s:' + text);
    Lan.send({ t: 'emote', d: text });
    promptAction.showToast({ message: text, duration: 1600 });
    Haptics.tap();
  }

  /** 道具：发送一次干扰（记入历史，不自动换手；换手由游戏决定） */
  static sendItem(d: string): void {
    if (!LanMatch.active) { return; }
    LanMatch.history.push('B:' + d);
    Lan.send({ t: 'item', d: d });
    Haptics.tap();
  }

  /** 注册「收到道具」回调 */
  static setItemHandler(cb: (d: string) => void): void {
    LanMatch.onItem = cb;
  }

  /** 收到网络消息时由 Lan 的回调转发进来 */
  static receive(m: LanMsg): void {
    if (!LanMatch.active) {
      return;
    }
    if (m.t === 'move') {
      LanMatch.history.push('r:' + m.d);
      LanMatch.turn = LanMatch.turn === Side.HOST ? Side.GUEST : Side.HOST;
      LanMatch.onRemote(m.d);          // 交给游戏去应用这一步
      Haptics.tap();
    } else if (m.t === 'seed') {
      const s: number = Number.parseInt(m.d, 10);
      if (!isNaN(s) && s > 0) {
        LanMatch.setupSeed = s;
        LanMatch.onSetup(s);
      }
    } else if (m.t === 'seedReq') {
      if (LanMatch.me === Side.HOST && LanMatch.setupSeed > 0) {
        Lan.send({ t: 'seed', d: String(LanMatch.setupSeed) });
      }
    } else if (m.t === 'diff') {
      // ★ 房主把难度广播过来 ⇒ 加入方**强制与房主一致**
      //   为什么必须同步：有些游戏的**棋盘大小随难度变**（如四子棋 6/7/9 列），
      //   两边难度不同 ⇒ 落子列号对不上 ⇒ 对局错位（真会发生的 bug）
      const d: number = Number.parseInt(m.d, 10);
      if (!isNaN(d) && LanMatch.gameId.length > 0) {
        ProgressStore.setDiff(LanMatch.gameId, d);
      }
    } else if (m.t === 'restartReq') {
      LanMatch.onRestartReq();
    } else if (m.t === 'restartNo') {
      LanMatch.onRestartNo();
    } else if (m.t === 'restart') {
      // 对方要重开 —— 双方回到房主先手、清空历史，并真正重置棋盘
      LanMatch.history = [];
      LanMatch.turn = Side.HOST;
      try { LanMatch.onRemoteRestart(); } catch (e) { }
    } else if (m.t === 'emote') {
      LanMatch.emoteLog.push('r:' + m.d);
      promptAction.showToast({ message: '💬 ' + m.d, duration: 1800 });
      Haptics.tap();
    } else if (m.t === 'item') {
      LanMatch.history.push('R:' + m.d);
      LanMatch.onItem(m.d);
    } else if (m.t === 'syncReq') {
      // 观战迟到者请求补历史：房主把已有落子一股脑发过去
      if (LanMatch.me === Side.HOST && LanMatch.active) {
        Lan.send({ t: 'sync', d: JSON.stringify(LanMatch.history) });
      }
    } else if (m.t === 'sync') {
      if (LanMatch.spectating) {
        LanMatch.applySync(m.d);
      }
    } else if (m.t === 'pause_req') {
      LanMatch.onPauseReq();
    } else if (m.t === 'pause_ok') {
      LanMatch.paused = true;
      LanMatch.onPauseResult(true);
    } else if (m.t === 'pause_no') {
      LanMatch.onPauseResult(false);
    } else if (m.t === 'resume') {
      LanMatch.paused = false;
      LanMatch.onPauseResult(false);
    } else if (m.t === 'give') {
      LanMatch.turn = Side.GUEST;
      LanMatch.onGive();
    } else if (m.t === 'undo_req') {
      LanMatch.onUndoReq();
    } else if (m.t === 'undo_ok') {
      LanMatch.onUndoResult(true);
    } else if (m.t === 'undo_no') {
      LanMatch.onUndoResult(false);
    } else if (m.t === 'bye') {
      LanMatch.end();
    }
  }

  /** 房主连上后调一次：把自己的难度广播给加入方 */
  static broadcastDiff(gameId: string): void {
    if (!LanMatch.active || LanMatch.me !== Side.HOST || gameId.length === 0) {
      return;
    }
    Lan.send({ t: 'diff', d: String(ProgressStore.diffOf(gameId)) });
  }

  /** 我请求重开 —— 同时告诉对方 */
  static requestRestart(): void {
    if (!LanMatch.active) {
      return;
    }
    LanMatch.history = [];
    LanMatch.turn = Side.HOST;
    Lan.send({ t: 'restart', d: '' });
  }

  /**
   * 投票重开：先问对方，同意才真正重开。
   * ★ 2026-12-13：联机「投票」第一项——原来点 ↻ 单方面重置双方棋盘，
   *   对手正在思考时会被突然清空；改成请求-同意两步。
   */
  static sendRestartReq(): void {
    if (!LanMatch.active) { return; }
    Lan.send({ t: 'restartReq', d: '' });
  }

  /** 答复对方的「重开请求」 */
  static answerRestart(ok: boolean): void {
    if (!LanMatch.active) { return; }
    if (!ok) {
      Lan.send({ t: 'restartNo', d: '' });
      return;
    }
    LanMatch.history = [];
    LanMatch.turn = Side.HOST;
    Lan.send({ t: 'restart', d: '' });
    try { LanMatch.onRemoteRestart(); } catch (e) { }
  }

  /** 注册「对方请求重开 / 对方拒绝」的回调 */
  static setRestartReqHandlers(onReq: () => void, onNo: () => void): void {
    LanMatch.onRestartReq = onReq;
    LanMatch.onRestartNo = onNo;
  }

  /** 让先：把先手让给对方（仅开局前有意义） */
  static sendGive(): void {
    if (!LanMatch.active) { return; }
    Lan.send({ t: 'give', d: '' });
    LanMatch.turn = Side.GUEST;
  }

  /** 悔棋后把回合交还给「那手棋的主人」 */
  static setTurn(side: Side): void {
    LanMatch.turn = side;
  }

  /** 本局走了多少手（大厅/结算可以显示） */
  static moveCount(): number {
    return LanMatch.history.length;
  }
}
