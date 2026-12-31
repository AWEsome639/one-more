# RC799 切片：llama.cpp b13847 交叉编译 OHOS arm64-v8a 成功 —— 推理运行时实测 **8.04 MB**（把 RC798「估 10–25 MB」换成实测），NAPI 集成前置完成

> 2026-12-31 第 86 轮｜**切片状态**：D 盘 9.13 GiB < 10 GB 红线未解，仍**不编译 HAP、不动 App 代码**（最新可安装包 RC796；RC797 金拉米、RC798 AI 接入均待构建）。本轮交付：用 DevEco Studio 自带 OHOS NDK 工具链把 llama.cpp b13847 交叉编译为 **aarch64-linux-ohos** 共享库并用 ELF/动态依赖校验，实测运行时占用 **8,430,752 B（8.04 MB）**；这补上 RC798 交付时唯一靠估算的数字（运行时 10–25 MB）。未构建可执行文件、未写 NAPI、未进 HAP。

## 一、工具链与配置（可复现）

- 工具链：DevEco Studio SDK `default/openharmony/native`：`build-tools/cmake/bin/{cmake.exe,ninja.exe}` + LLVM clang（`--target=aarch64-linux-ohos`）+ `build/cmake/ohos.toolchain.cmake`。
- 源码：`llama.cpp` tag **b13847**（1.2.0-dev，a5c78a0e6）源码 zip 46,675,991 B（GitHub archive）。
- 配置（12 s 成功）：`-G Ninja -S llama.cpp-b13847 -B build-arm64 -DCMAKE_TOOLCHAIN_FILE=<ohos.toolchain.cmake> -DOHOS_ARCH=arm64-v8a -DOHOS_STL=c++_shared -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=ON -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_TOOLS=OFF -DLLAMA_BUILD_SERVER=OFF -DLLAMA_BUILD_COMMON=OFF -DLLAMA_CURL=OFF -DGGML_OPENMP=OFF -DGGML_NATIVE=OFF -DGGML_BACKEND_DL=OFF -DGGML_BUILD_TESTS=OFF -DGGML_BUILD_EXAMPLES=OFF`（Ninja 需显式 `-DCMAKE_MAKE_PROGRAM=<…>/ninja.exe`）。
- 编译（**199 s**，`cmake --build --target llama -j 3`）：CPU-only；configure 探测结果：`HAVE_FMA=Success`，`HAVE_DOTPROD/SVE/MATMUL_INT8/FP16_VECTOR_ARITHMETIC/SME=Failed`（即面向通用 armv8 + FMA 的保守构建，不含 SVE/i8mm 加速；真机兼容性需实测）。
- **两处最小源码补丁**（上游未适配 OHOS musl；补丁后的源文件存 `out/verify/rc799/ggml-cpu.c.patched`）：
  1. `ggml/src/ggml-cpu/ggml-cpu.c` 中 5 处 `#if defined(__gnu_linux__)` → `#if defined(__gnu_linux__) && !defined(__OHOS__)`（OHOS clang 定义了 `__gnu_linux__` 但 musl 无 `cpu_set_t`/`CPU_ZERO`；关闭 NUMA/亲和代码走可移植分支）。
  2. `ggml_thread_apply_affinity()` 在 `#if defined(__OHOS__)` 下直接 `return true`（不设线程亲和；对推理正确性无影响，只少 NUMA 绑定）。

## 二、实测产物（ELF 校验 + 哈希）

| 库 | 字节 | 大小 | SHA-256 |
|---|---:|---:|---|
| `libllama.so` | 6,114,296 | 5.83 MB | `abbfe7e9cc01598b930560e1879b9b1ff22a514798bf3e92cae23f140044014a` |
| `libggml.so` | 203,336 | 0.19 MB | `14526d04a96383aadecec7b08600ba3480ca30da1705f48aaacb32477d930f07` |
| `libggml-base.so` | 975,856 | 0.93 MB | `82c710a5411b2a5f405cabb8098768f571701252556e2b082f612a2e54637d84` |
| `libggml-cpu.so` | 1,137,264 | 1.08 MB | `b5938c0fd50e2a19ec82d2372e0a2111e09b6865667243fb6374e086a77a1321` |

- **合计 8,430,752 B（8.04 MB）**；均为 ELF64、little-endian、`e_machine=0xB7 (AArch64)`、shared object（`SHT_DYNSYM` 存在）。
- `libllama.so` 的 `DT_NEEDED`：`libggml.so.1`、`libggml-cpu.so.1`、`libggml-base.so.1`、`libc++_shared.so`、`libc.so`（另有自身 SONAME `libllama.so.1`）。进 HAP 时按 SONAME 提供同名文件/软链，并确认 App 是否已随包 `libc++_shared.so`（DevEco 原生模板通常自带；本轮未核 HAP 内是否已有）。
- 证据（`out/verify/rc799/`）：`arm64_libs/{libllama.so,libggml.so,libggml-base.so,libggml-cpu.so}`、`arm64_libs.json`、`cmake_configure.log`、`cmake_build.log`、`ggml-cpu.c.patched`。
- 构建后已删除源码与构建目录（释放 300 MB，`cleanup-20261231v.json`）→ C 12.27 GiB / D 9.13 GiB。

## 三、更新后的包体增量（实测替换估算）

| 配置 | 模型文件 | + arm64 运行时（4 个 .so） | + NAPI 封装（估 0.1–0.3 MB） | 合计增量（HAP） | 占 4 GB 预算 |
|---|---:|---:|---:|---:|---:|
| Qwen2.5-0.5B-Instruct q4_0 | 428,730,208 B | 8,430,752 B | ~0.1–0.3 MB | ≈ **437.2–437.4 MB（+0.437–0.440 GB）** | ≈ **10.9–11.0%** |
| Qwen2.5-1.5B-Instruct q4_0 | 1,066,227,232 B | 8,430,752 B | ~0.1–0.3 MB | ≈ **1,074.7–1,074.9 MB（+1.075–1.080 GB）** | ≈ **26.9–27.0%** |

（RC798 的「运行时估 10–25 MB」已作废，以本轮实测 8.04 MB 为准；GGUF 在 HAP 里按 rawfile 存储，压缩率低，增量以模型原大小为主。）

## 四、结论与下一步

1. 路线 B 的**原生推理运行时已能编译**：仅 2 处与 musl 兼容相关的小补丁，arm64 运行时 8.04 MB，对 4 GB 预算几乎可忽略——**包体成本主要在 0.5B（429 MB）/1.5B（1,066 MB）模型文件本身**，与 RC798 结论一致。
2. 下一步（需真机/构建）：写 NAPI `PackagedLLM`（`init()/chat(q,onAnswer)/LlmStat`，与 `LocalLLM` 同接口；rawfile 首次拷 `filesDir`）；链接 `libllama.so` 等 4 个库；真机复测五要素（HAP 前后字节、首 token 中位、PSS 峰值、飞行模式问答、权限 diff=无）与输出黑白名单/回退护栏。
3. 因 D 盘红线，上述 App 集成与 RC797 构建均无法在本轮执行；本切片只证明「能编出来、多大、依赖什么」。

## 五、未做与边界（如实）

- 未写 NAPI/ArkTS 侧 `PackagedLLM`，未链接进 HAP，未在 arm64 设备/模拟器上实际加载运行（x86 主机、构建被磁盘红线禁止）——运行时加载依赖（libc++_shared.so 版本/位置、SONAME 软链）与真机性能/内存均未测。
- FMA 成功而 DOTPROD/SVE/i8mm 未启用：此构建可能比上游正式 Android arm64 构建慢；未测吞吐（预期低于主机 0.5B 50 t/s、1.5B 18 t/s 的报告，真机为准）。
- 未编译 llama-cli/工具（不需要）；未测 q4_k_m/q8_0；未改 App 任何文件；GATES 51/51（仅文档/索引改动）。

## 六、遗留

- **D 盘 9.13 GiB < 10 GB 红线已连续 3 轮（RC797 延期、RC798、RC799）阻塞构建与真机**；`release/` 65 个旧 HAP 共 37.4 GB 待奥森定夺；需释放 ≥3 GB（如归档/删除部分旧包）才能继续 RC797 构建 + 真机 32 语矩阵与 AI 集成。
- arm64 库已备好（`out/verify/rc799/arm64_libs/` 8.04 MB），一旦磁盘解锁可直接写 NAPI 链接；NAPI 封装、真机加载与五要素复测待做。
- 既有遗留不变：RC797 金拉米待构建真机（UI 未实拍）；RC798 AI 结论需真机复验；GAME_NAME 孤儿行 life/sieve、ur 深色首启底部按钮、Onitama 真机项；onemore_fold userdata 现为 RC796 迷你验证包。
