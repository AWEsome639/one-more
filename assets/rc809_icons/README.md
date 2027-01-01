# RC809 旧图标全量豆包水彩替换

- 目录：每个 id 一个 PROVENANCE.json（prompt/raw/src/gico/tint/哈希）。
- 仅提交 256×256 RGBA gico_<id>.png（media/）与 PROVENANCE；1024 raw/src 保留在 D:/work/out/icon_refresh/{jobs,src}，避免仓库膨胀。
- 替换范围：437 个旧扁平/emoji 风图标；原有 20 个豆包水彩图标（rc775+）保持不变。
- 生成：豆包 CLI（1024×1024 原创水彩），经 process_icons.py 规范化（白底合成/圆角 224/256 LANCZOS）并按环形采样更新 IconTint。
