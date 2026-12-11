/**
 * LanRoom —— 局域网联机的「协议 + 房间状态机」纯逻辑层（2026-12-06）
 *
 * 设计目标（奥森：局域网联机 + 玩家互动，且不新增敏感权限、不收集上传）：
 *  · 传输层无关：只需要一个能收发字符串的信道（Wi-Fi 热点 / 局域网 Socket / 将来的 Nearby），
 *    本文件不碰任何系统 API，因此可在模拟器/单测里双端跑；
 *  · 主机权威：只有 host 接受动作并递增 seq；客户端只发意图、收广播；
 *  · 可复算：每条消息带 v/room/seq/from/type/data，seq 必须严格 +1，重放/跳号直接拒；
 *  · 状态一致性：每次动作后广播 stateHash（FNV-1a of 棋盘），两端 hash 不等即判 desync；
 *  · 互动：准备、表情/快捷喊话、观战、投票（暂停/重赛）、悔棋申请、让子。
 *
 * 本文件只做协议与房间状态机；UI/真实 Socket 由后续页面接入。
 */

export const LAN_PROTOCOL_VERSION: number = 1;

export interface LanMsg {
  v: number;
  room: string;
  seq: number;
  from: string;
  type: string;        // join / ready / move / emote / vote / takeback / takeback_ok / give / rematch / leave
  data: string;        // 简单 JSON 或 "a,b" 形式，避免依赖解析器
}

export interface LanPlayer {
  id: string;
  name: string;
  seat: number;        // -1 = 观战
  ready: boolean;
  give: boolean;       // 让子标记（本局下一手跳过）
  interfere: boolean;  // 本局是否已用过一次干扰道具
}

export class LanRoom {
  roomId: string = '';
  hostId: string = '';
  gameId: string = '';
  version: number = LAN_PROTOCOL_VERSION;
  seq: number = 0;
  phase: string = 'lobby';     // lobby / play / pause / over
  turnSeat: number = 0;
  players: LanPlayer[] = [];
  chat: string[] = [];
  votes: string[] = [];
  lastHash: string = '';
  history: string[] = [];      // 已接受动作的 hash 序列（悔棋用）
  log: string[] = [];
  pendingUndo: number = -1;

  constructor(roomId: string, hostId: string, gameId: string) {
    this.roomId = roomId;
    this.hostId = hostId;
    this.gameId = gameId;
    this.players.push({ id: hostId, name: 'Host', seat: 0, ready: false, give: false, interfere: false });
  }

  playerById(id: string): LanPlayer | undefined {
    for (let i = 0; i < this.players.length; i++) {
      if (this.players[i].id === id) { return this.players[i]; }
    }
    return undefined;
  }

  seatOf(id: string): number {
    const p: LanPlayer | undefined = this.playerById(id);
    return p === undefined ? -1 : p.seat;
  }

  /** 主机接受一条消息；返回 true = 已接受并广播（调用方负责把广播发给所有人） */
  apply(msg: LanMsg): boolean {
    if (msg.v !== LAN_PROTOCOL_VERSION) { return this.reject('version'); }
    if (msg.room !== this.roomId) { return this.reject('room'); }
    if (msg.seq !== this.seq + 1) { return this.reject('seq'); }
    if (msg.from.length === 0) { return this.reject('from'); }
    if (msg.type === 'join') { return this.onJoin(msg); }
    if (this.phase === 'over' && msg.type !== 'rematch' && msg.type !== 'emote') { return this.reject('over'); }

    if (msg.type === 'ready') { return this.onReady(msg); }
    if (msg.type === 'move') { return this.onMove(msg); }
    if (msg.type === 'emote' || msg.type === 'chat') { return this.onEmote(msg); }
    if (msg.type === 'vote') { return this.onVote(msg); }
    if (msg.type === 'takeback') { return this.onTakeback(msg); }
    if (msg.type === 'takeback_ok') { return this.onTakebackOk(msg); }
    if (msg.type === 'give') { return this.onGive(msg); }
    if (msg.type === 'item') { return this.onItem(msg); }
    if (msg.type === 'rematch') { return this.onRematch(msg); }
    if (msg.type === 'leave') { return this.onLeave(msg); }
    return this.reject('type');
  }

  private reject(why: string): boolean {
    this.log.push('reject:' + why);
    return false;
  }

  private accept(msg: LanMsg): boolean {
    this.seq = msg.seq;
    this.log.push('ok:' + msg.type + ':' + msg.from);
    return true;
  }

  private onJoin(msg: LanMsg): boolean {
    if (this.playerById(msg.from) !== undefined) { return this.reject('dup'); }
    const parts: string[] = msg.data.split('|');
    const name: string = parts.length > 0 && parts[0].length > 0 ? parts[0] : 'P' + (this.players.length + 1);
    const wantSpectate: boolean = parts.length > 1 && parts[1] === 's';
    const canSit: boolean = !wantSpectate && this.players.length < 2 && this.phase === 'lobby';
    this.players.push({
      id: msg.from, name: name, seat: canSit ? this.players.length : -1,
      ready: false, give: false, interfere: false
    });
    return this.accept(msg);
  }

  private onReady(msg: LanMsg): boolean {
    const p: LanPlayer | undefined = this.playerById(msg.from);
    if (p === undefined || p.seat < 0) { return this.reject('seat'); }
    p.ready = true;
    let seated: number = 0;
    let ready: number = 0;
    for (let i = 0; i < this.players.length; i++) {
      if (this.players[i].seat >= 0) {
        seated++;
        if (this.players[i].ready) { ready++; }
      }
    }
    if (this.phase === 'lobby' && seated === 2 && ready === 2) {
      this.phase = 'play';
      this.turnSeat = 0;
      this.log.push('start');
    }
    return this.accept(msg);
  }

  private onMove(msg: LanMsg): boolean {
    if (this.phase !== 'play') { return this.reject('phase'); }
    const seat: number = this.seatOf(msg.from);
    if (seat < 0 || seat !== this.turnSeat) { return this.reject('turn'); }
    const parts: string[] = msg.data.split('|');
    if (parts.length < 2) { return this.reject('move-format'); }
    this.history.push(parts[1]);
    this.lastHash = parts[1];
    const p: LanPlayer | undefined = this.playerById(msg.from);
    if (p !== undefined && p.give) {
      p.give = false;
    p.interfere = false;
      this.log.push('give-skip:' + msg.from);
    }
    this.turnSeat = this.turnSeat === 0 ? 1 : 0;
    return this.accept(msg);
  }

  private onEmote(msg: LanMsg): boolean {
    const data: string = msg.data.length > 40 ? msg.data.substring(0, 40) : msg.data;
    this.chat.push(msg.from + ':' + data);
    while (this.chat.length > 20) { this.chat.shift(); }
    return this.accept(msg);
  }

  private onVote(msg: LanMsg): boolean {
    if (this.seatOf(msg.from) < 0) { return this.reject('spectator'); }
    const key: string = msg.data;
    if (this.votes.indexOf(key) < 0) { this.votes.push(key); }
    let seated: number = 0;
    for (let i = 0; i < this.players.length; i++) { if (this.players[i].seat >= 0) { seated++; } }
    if (this.votes.length * 2 >= seated && this.votes.length > 0) {
      if (key === 'pause') { this.phase = 'pause'; }
      if (key === 'resume') { this.phase = 'play'; }
      if (key === 'rematch') { this.phase = 'play'; this.turnSeat = 0; this.history = []; }
      this.votes = [];
      this.log.push('vote-pass:' + key);
    }
    return this.accept(msg);
  }

  private onTakeback(msg: LanMsg): boolean {
    if (this.seatOf(msg.from) < 0 || this.history.length === 0) { return this.reject('takeback'); }
    this.pendingUndo = this.seatOf(msg.from);
    this.log.push('takeback-req:' + msg.from);
    return this.accept(msg);
  }

  private onTakebackOk(msg: LanMsg): boolean {
    if (this.pendingUndo < 0 || this.seatOf(msg.from) < 0 || this.seatOf(msg.from) === this.pendingUndo) {
      return this.reject('takeback-ok');
    }
    this.history.pop();
    this.turnSeat = this.pendingUndo;
    this.pendingUndo = -1;
    this.log.push('takeback-done');
    return this.accept(msg);
  }

  private onItem(msg: LanMsg): boolean {
    if (this.phase !== 'play') { return this.reject('phase'); }
    const seat: number = this.seatOf(msg.from);
    if (seat < 0) { return this.reject('spectator'); }
    const p: LanPlayer | undefined = this.playerById(msg.from);
    if (p === undefined) { return this.reject('player'); }
    if (p.interfere) { return this.reject('item-used'); }
    if (msg.data.length === 0) { return this.reject('item-empty'); }
    p.interfere = true;
    this.log.push('item:' + msg.from + ':' + msg.data);
    return this.accept(msg);
  }

  private onGive(msg: LanMsg): boolean {
    const p: LanPlayer | undefined = this.playerById(msg.from);
    if (p === undefined || p.seat < 0 || p.seat !== this.turnSeat) { return this.reject('give'); }
    p.give = true;
    this.log.push('give:' + msg.from);
    return this.accept(msg);
  }

  private onRematch(msg: LanMsg): boolean {
    if (this.seatOf(msg.from) < 0) { return this.reject('spectator'); }
    this.votes.push('rematch');
    let seated: number = 0;
    for (let i = 0; i < this.players.length; i++) { if (this.players[i].seat >= 0) { seated++; } }
    if (this.votes.length >= seated) {
      this.phase = 'lobby';
      this.history = [];
      for (let k = 0; k < this.players.length; k++) { this.players[k].interfere = false; }
      for (let i = 0; i < this.players.length; i++) { if (this.players[i].seat >= 0) { this.players[i].ready = false; } }
      this.votes = [];
      this.log.push('rematch');
    }
    return this.accept(msg);
  }

  private onLeave(msg: LanMsg): boolean {
    for (let i = 0; i < this.players.length; i++) {
      if (this.players[i].id === msg.from) {
        this.players.splice(i, 1);
        this.log.push('leave:' + msg.from);
        return this.accept(msg);
      }
    }
    return this.reject('leave');
  }

  /** 观战人数 */
  spectators(): number {
    let n: number = 0;
    for (let i = 0; i < this.players.length; i++) { if (this.players[i].seat < 0) { n++; } }
    return n;
  }

  /** 双端一致性：FNV-1a 32-bit */
  static hash(text: string): string {
    let h: number = 0x811c9dc5;
    for (let i = 0; i < text.length; i++) {
      h = h ^ text.charCodeAt(i);
      h = (h * 0x01000193) >>> 0;
    }
    return h.toString(16);
  }
}

/** 自测：主机 + 客户端双端跑同一串消息，验证座位/回合/seq/观战/悔棋/投票/一致性 */
export class LanSelfTest {
  static run(): void {
    let ok: boolean = true;
    const room: LanRoom = new LanRoom('r1', 'host', 'tidal_four');
    // 只把「被接受」的消息计入 seq；被拒的消息不推进
    const send = (from: string, type: string, data: string): boolean => {
      return room.apply({ v: 1, room: 'r1', seq: room.seq + 1, from: from, type: type, data: data });
    };
    // 0) lobby 阶段不允许使用干扰道具
    if (send('host', 'item', 'freeze')) { ok = false; }

    // 1) 双人入座 + 准备 → play
    if (!send('guest', 'join', 'Ana|p')) { ok = false; }
    if (!send('guest', 'ready', '')) { ok = false; }
    if (!send('host', 'ready', '')) { ok = false; }
    if (room.phase !== 'play' || room.players.length !== 2) { ok = false; }
    // 2) 非当前回合走子被拒（seq 不前进）
    const sBefore: number = room.seq;
    if (send('guest', 'move', 'x|h1')) { ok = false; }
    if (room.seq !== sBefore) { ok = false; }
    // 3) host 走子 → 轮转
    if (!send('host', 'move', 'x|h2') || room.turnSeat !== 1 || room.lastHash !== 'h2') { ok = false; }
    // 4) 观战入座失败 → seat -1
    if (!send('spec', 'join', 'Bob|s') || room.seatOf('spec') !== -1) { ok = false; }
    // 5) 观战不能投票
    if (send('spec', 'vote', 'pause')) { ok = false; }
    // 5.5) 快捷喊话（chat 走同一广播队列；必须在灌满 20 条之前测）
    const chatBefore: number = room.chat.length;
    if (!send('host', 'chat', 'gg')) { ok = false; }
    if (room.chat.length !== chatBefore + 1) { ok = false; }

    // 6) 表情广播 + 20 条上限
    for (let i = 0; i < 25; i++) { send('guest', 'emote', 'e' + i); }
    if (room.chat.length !== 20) { ok = false; }
    // 7) 悔棋：申请 → 对方同意 → 回合回到申请者
    if (!send('guest', 'takeback', '')) { ok = false; }
    if (!send('host', 'takeback_ok', '') || room.turnSeat !== 1) { ok = false; }
    // 8) 让子：当前方标记
    if (!send('guest', 'give', '')) { ok = false; }
    const gp: LanPlayer | undefined = room.playerById('guest');
    if (gp === undefined || gp.give !== true) { ok = false; }
    // 8.6) 暂停/恢复投票：2 人房一人票即通过
    if (!send('host', 'vote', 'pause') || room.phase !== 'pause') { ok = false; }
    if (!send('guest', 'vote', 'resume') || room.phase !== 'play') { ok = false; }
    // 8.7) 干扰道具：每人一次；观战者禁用；重复使用被拒
    if (!send('host', 'item', 'freeze')) { ok = false; }
    const hp: LanPlayer | undefined = room.playerById('host');
    if (hp === undefined || hp.interfere !== true) { ok = false; }
    const seqBeforeItem: number = room.seq;
    if (send('host', 'item', 'freeze')) { ok = false; }
    if (room.seq !== seqBeforeItem) { ok = false; }
    if (send('spec', 'item', 'freeze')) { ok = false; }

    // 9) 重放/跳号/版本不匹配被拒
    if (room.apply({ v: 1, room: 'r1', seq: 2, from: 'host', type: 'emote', data: 'x' })) { ok = false; }
    if (room.apply({ v: 99, room: 'r1', seq: room.seq + 1, from: 'host', type: 'emote', data: 'x' })) { ok = false; }
    // 10) 双端一致性：同一串动作 hash 相同
    const a: LanRoom = new LanRoom('r2', 'h', 'g');
    const b: LanRoom = new LanRoom('r2', 'h', 'g');
    for (let i = 0; i < 3; i++) {
      const m: LanMsg = { v: 1, room: 'r2', seq: i + 1, from: 'h', type: 'emote', data: 'a' + i };
      a.apply(m); b.apply(m);
    }
    if (LanRoom.hash(a.chat.join(',')) !== LanRoom.hash(b.chat.join(','))) { ok = false; }
    console.log('LANTEST self=' + (ok ? 'PASS' : 'FAIL') + ' seq=' + room.seq + ' seated=' + room.players.length + ' chat=' + room.chat.length + ' item=' + (hp !== undefined && hp.interfere ? '1' : '0'));
  }
}
