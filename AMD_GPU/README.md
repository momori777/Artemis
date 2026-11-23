# AMD GPU 适配包

> **2026-11 重构**：不再需要覆盖项目脚本。主线已内置 `llama_backend` 开关，AMD / Intel 用户只要换成 Vulkan 版 llama.cpp 并改一行配置。

---

## 用法

### 1. 下载 Vulkan 版 llama.cpp

🔗 https://github.com/ggml-org/llama.cpp/releases

找 `llama-bXXXX-bin-win-vulkan-x64.zip`（**不要 CUDA 版**）。当前主模型 Inkling-2-Mini-26B 是 `inkling2_loop` 架构，**build 必须 ≥ b12521**，Vulkan 版同样要求。

### 2. 改 config.yaml

```yaml
llama_backend: vulkan          # 默认 cuda；AMD / Intel 改成 vulkan
llama_exe: "D:\\你的路径\\llama-bXXXX-bin-win-vulkan-x64\\llama-server.exe"
llama_port: 9931               # 8080 被 Strata 引擎占用，llama.cpp 固定 9931
```

### 3. 正常启动

`start.ps1`、`shiki_daemon.py`、`restart_llama_degraded.ps1` 都会自动读取 `llama_backend`，无需替换任何文件。

---

## 原理

`skills/shared/llama_config.py` 读取 `llama_backend` 后生成不同的参数：

| 后端 | 生成的 llama.cpp 参数 |
|------|----------------------|
| `cuda`（默认） | `--flash-attn on -ctk <ctk> -ctv <ctv>` |
| `vulkan` | 去掉 CUDA 专属的 `--flash-attn` / `-ctk` / `-ctv`，改用 `-ngl 99` 全量 offload（Vulkan 统一内存） |

`start.ps1` 与 `restart_llama_degraded.ps1` 的兜底分支（找不到 `llama_config.py` 时）也读取同一个键。

---

## 可选：setup-llama.ps1

AMD 硬件检测 + 生成一份独立的 Vulkan 启动脚本（`llama-config/launch-llama.ps1`），不改 `config.yaml`，适合先验证 Vulkan 后端能不能跑。

---

## 注意

- Vulkan 后端不支持 `-ctk` / `-ctv`（KV cache 是 f16），大 context 很吃内存：16 GB 内存建议 `-c` 控制在 32K–64K。
- `--cpu-moe` 由模型 profile 决定；Inkling-2 这类 MoE 仍建议开启（专家放内存）。
- 纯 Vulkan（没有 ROCm 版 torch）时，`llama_lifecycle.py` 的 VRAM 等待会跳过（检测不到 CUDA/HIP），GPU 交接按固定等待处理。
- ComfyUI / GPT-SoVITS 需要各自的 AMD 方案（DirectML / ZLUDA / CPU），与本包无关。
- 旧的覆盖副本 `start.ps1`、`llama_lifecycle.py`、`restart_llama_degraded.ps1`、`asr_call.py`、`comfyui_call.py` 已删除——它们是 2026-06/08 的版本，直接覆盖会回退主线功能。
