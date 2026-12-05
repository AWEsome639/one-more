/**
 * Ambient —— 背景音乐（2026-12-06，4GB 资产第一步）
 *
 * 目标：把「包体预算花在高质量音频」这件事先跑通一条最小链路：
 *   · rawfile 里放 44.1kHz/16bit 立体声循环（ambient_calm.wav，~17MB）
 *   · AVPlayer 循环播放，不依赖 SoundPool（它只适合短音效）
 *   · 默认关闭，用户主动在设置里打开；任何异常都只记日志、不崩、不弹窗
 *
 * 隐私：纯本地文件，不联网、不采集。
 */
import { media } from '@kit.MediaKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'AMBIENT';
const RAW: string = 'ambient_calm.wav';

export class Ambient {
  private static player: media.AVPlayer | null = null;
  private static on: boolean = false;
  private static busy: boolean = false;

  static isOn(): boolean { return Ambient.on; }

  static async set(ctx: common.UIAbilityContext, on: boolean): Promise<void> {
    Ambient.on = on;
    if (!on) {
      Ambient.stop();
      hilog.info(0x0000, TAG, 'AMBIENT off');
      return;
    }
    if (Ambient.player !== null) { return; }
    if (Ambient.busy) { return; }
    Ambient.busy = true;
    try {
      const fd = await ctx.resourceManager.getRawFd(RAW);
      const p: media.AVPlayer = await media.createAVPlayer();
      Ambient.player = p;
      p.on('stateChange', (state: string) => {
        hilog.info(0x0000, TAG, 'AMBIENT state=%{public}s', state);
        if (state === 'initialized') {
          p.prepare();
        } else if (state === 'prepared') {
          p.loop = true;
          p.play();
        } else if (state === 'playing') {
          hilog.info(0x0000, TAG, 'AMBIENT playing bytes=%{public}d', fd.length);
        }
      });
      p.on('error', (err: Error) => {
        hilog.error(0x0000, TAG, 'AMBIENT error %{public}s', err.message);
        Ambient.stop();
      });
      p.fdSrc = { fd: fd.fd, offset: fd.offset, length: fd.length };
    } catch (e) {
      hilog.error(0x0000, TAG, 'AMBIENT start failed %{public}s', (e as Error).message);
      Ambient.stop();
    } finally {
      Ambient.busy = false;
    }
  }

  static stop(): void {
    Ambient.on = false;
    const p: media.AVPlayer | null = Ambient.player;
    Ambient.player = null;
    if (p !== null) {
      try { p.pause(); } catch (e) { }
      try { p.release(); } catch (e) { }
    }
  }
}
