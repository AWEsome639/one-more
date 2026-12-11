#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""局域网对测客户端（PC 端，跑在宿主上）。

用途：真机开房后，用 `hdc fport tcp:41235 tcp:41235` 把设备端口映到宿主，
本脚本以「加入方」身份连上去，完成 hello/ack/diff 握手，打印收到的每条消息；
默认对每个 `move` 回一个「下标 +1」的落子（只适合井字棋/五子棋这类数字格号游戏）。

⚠️ 这只是**第二端协议客户端**，不是第二台设备。真双机联机仍未做。

用法：
  python tools/lan_peer.py                 # 只记录 + 自动回子
  python tools/lan_peer.py --passive       # 只记录，不回子
  python tools/lan_peer.py --seconds 120   # 存活时长

日志同时写到 `%TEMP%\\lan_peer.log`（控制台也打时间戳）。
"""
import argparse
import json
import os
import socket
import sys
import tempfile
import time


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument('--host', default='127.0.0.1')
    ap.add_argument('--port', type=int, default=41235)
    ap.add_argument('--seconds', type=int, default=90)
    ap.add_argument('--passive', action='store_true', help='只记录，不回子')
    ap.add_argument('--name', default='PyPeer')
    args = ap.parse_args()

    log_path = os.path.join(tempfile.gettempdir(), 'lan_peer.log')
    try:
        s = socket.create_connection((args.host, args.port), timeout=10)
    except Exception as e:
        print('CONNECT FAILED: %r' % (e,))
        print('提示：先在真机开房，并执行 hdc -t <dev> fport tcp:%d tcp:%d' % (args.port, args.port))
        return 2
    s.settimeout(0.4)
    log = open(log_path, 'w', encoding='utf-8')
    t0 = time.time()

    def emit(text):
        line = '%.2f %s' % (time.time() - t0, text)
        log.write(line + '\n')
        log.flush()
        print(line, flush=True)

    emit('CONNECTED %s:%d' % (args.host, args.port))
    s.sendall((json.dumps({'t': 'hello', 'd': args.name}) + '\n').encode())
    used = set()
    received = 0
    deadline = time.time() + args.seconds
    buf = b''
    while time.time() < deadline:
        try:
            chunk = s.recv(4096)
            if not chunk:
                emit('CLOSED_BY_HOST')
                break
            buf += chunk
            while b'\n' in buf:
                raw, buf = buf.split(b'\n', 1)
                text = raw.decode('utf-8', 'ignore').strip()
                if not text:
                    continue
                emit('RECV ' + text)
                received += 1
                if args.passive:
                    continue
                try:
                    m = json.loads(text)
                except Exception:
                    continue
                if m.get('t') != 'move':
                    continue
                d = str(m.get('d'))
                if not d.isdigit():
                    continue
                cell = int(d)
                used.add(cell)
                nxt = cell + 1
                while nxt in used:
                    nxt += 1
                used.add(nxt)
                time.sleep(0.5)
                s.sendall((json.dumps({'t': 'move', 'd': str(nxt)}) + '\n').encode())
                emit('SENT move %d' % nxt)
        except socket.timeout:
            continue
        except Exception as e:
            emit('ERR %r' % (e,))
            break
    emit('DONE received=%d' % received)
    try:
        s.close()
    except Exception:
        pass
    print('log: ' + log_path)
    return 0


if __name__ == '__main__':
    sys.exit(main())
