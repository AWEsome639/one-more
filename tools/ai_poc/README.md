# tools/ai_poc — RC798 端侧 AI 打包模型 PoC 复现

- `cases.json`：9 条 One More AI 用例（sys/prompt 原文）。
- `measure.ps1`：用 PowerShell 启动进程并轮询 `PeakWorkingSet64`，输出 elapsedMs / peakWSBytes / exit 的 JSON。
- 运行时：llama.cpp b13847 `llama-b13847-bin-win-cpu-x64.zip`（https://github.com/ggml-org/llama.cpp/releases/download/b13847/llama-b13847-bin-win-cpu-x64.zip ，27,840,577 B）。
- 模型：Qwen2.5-0.5B-Instruct q4_0（`https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/qwen2.5-0.5b-instruct-q4_0.gguf`，428,730,208 B，sha256 `7671c0c304e6ce5a7fc577bcb12aba01e2c155cc2efd29b2213c95b18edaf6ed`）；Qwen2.5-1.5B-Instruct q4_0（`.../Qwen2.5-1.5B-Instruct-GGUF/resolve/main/qwen2.5-1.5b-instruct-q4_0.gguf`，1,066,227,232 B，sha256 `dcd819ff094852c38faba6873d8ff0c9d51eadb2844539e52042ae5d647bbfdb`）。均 Apache-2.0。
- 示例命令（在 llama.cpp 解压目录）：`llama-cli.exe -m qwen2.5-1.5b-instruct-q4_0.gguf --jinja -st -sysf <case>_sys.txt -f <case>_prompt.txt -n 110 -t 4 -c 2048 --no-warmup --seed 42 --no-display-prompt`；bench：`llama-bench.exe -m <model> -p 128 -n 32 -t 4 -r 1`。
- 实测结果与结论见 `docs/RC798-...md` 与 `out/verify/rc798/`。
