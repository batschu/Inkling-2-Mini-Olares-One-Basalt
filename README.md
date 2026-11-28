# Inkling 2 Mini (Concise) on Olares One (Basalt + NVFP4-MX8 + DFlash2 + 1M Context)

Run **Inkling 2 Mini (Concise)** (`NVFP4 + MX8 + DFlash2`) locally on a single **Olares One** (Intel Core Ultra 9 275HX, RTX 5090 Laptop GPU 24 GB VRAM, 96 GB DDR5) with **[Basalt](https://github.com/jesdga95/basalt) `0.6.0`**, **100% GPU-resident weights (17.2 GiB, zero spill)**, **1M token context with FP8 KV cache**, **Dynamic Vision**, and **223.7 tok/s** mean decode speed.

> **Lab note:** Every number below was measured on real hardware on November 28, 2026 — including WikiText-2 KLD verification, tool-calling audits, vision verification, and live 523K Needle-in-a-Haystack runs.

---

## Hardware & Environment

| Component | Spec |
|---|---|
| Machine | **Olares One** (single node) |
| CPU | Intel Core Ultra 9 275HX (24 cores) |
| GPU | NVIDIA GeForce RTX 5090 Laptop GPU (24 GB GDDR7, Blackwell `sm_120`, 175 W EC Perf Mode) |
| System RAM | 96 GB DDR5 (~91 GiB usable) |
| OS / CUDA | Ubuntu 26.04.1 LTS · NVIDIA Driver `595.99.02` · CUDA `13.1` |
| Engine | **Basalt `0.6.0`** (`--kv fp8 --vision dynamic --max-context 1048576`) |
| Model File | `Inkling-2-Mini-Concise-NVFP4-MX8-DFlash2.basalt` (`17.2 GiB` loaded in 5 s, `0` spill bytes) |

---

## Measured Benchmarks (Single Olares One)

### Decode Speed (HTTP OpenAI API, 1M Context Enabled)

| Mode | Avg Decode (Wall) | Avg Decode (Server) | Python Code | Structured JSON | German Prose | Draft Acceptance |
|---|---:|---:|---:|---:|---:|---:|
| **Greedy (`t = 0.0`)** | **223.7 tok/s** | **217.4 tok/s** | **274.9 tok/s** | **245.7 tok/s** | 150.4 tok/s | 73.7% |
| **Sampling (`t = 1.0`)** | **211.0 tok/s** | **205.7 tok/s** | 245.4 tok/s | 244.6 tok/s | 142.9 tok/s | 67.5% |
| **High-Thinking Coding** | **240.4 tok/s** | 239.7 tok/s | 1,024 tokens verified | — | — | — |

### Long-Context Needle-in-a-Haystack & Memory Reclaim

| Context Length | TTFT | Prefill Speed | Decode Speed | VRAM Used | Power | Needle Found |
|---:|---:|---:|---:|---:|---:|:---:|
| **130,252 tokens** (128K) | 23.9 s | **5,442.1 tok/s** | **126.9 tok/s** | 22.2 GiB | 162 W | **PASS** |
| **523,357 tokens** (512K) | 223.8 s | **2,338.1 tok/s** | **90.5 tok/s** | 23.7 GiB | 174 W | **PASS** |
| **Post-512K Reclaim** | 3.7 s | — | **150.9 tok/s** | 20.3 GiB | 167 W | **PASS** |

### Quality & Functional Audits

- **WikiText-2 KLD Gate (20 chunks, FP8 KV):** `ppl 7.65` vs `base 7.69`, **mean KLD `0.0128`**, **median KLD `0.0066`**, **94.5% top-1 agreement**.
- **Tool Calling (`reasoning_effort=high`):** 0 spurious tool calls on German/English greetings; valid structured tool dispatch verified.
- **Dynamic Vision (`--vision dynamic`):** Multimodal text + image input verified over `/v1/chat/completions`.

---

## Files Included

- [`configs/olares-perfmode.service`](configs/olares-perfmode.service) — Unlocks 175 W EC performance mode on Olares One
- [`configs/basalt-inkling.service`](configs/basalt-inkling.service) — Production Basalt systemd unit (`1M context`, `FP8 KV`, `Dynamic Vision`, `16 GiB` conversation cache)
- [`configs/llama-inkling.service`](configs/llama-inkling.service) — Alternative `llama.cpp` + `DSpark` (`--spec-type draft-dspark`) systemd unit if you prefer mainline GGUF

---

## Copy-Paste AI-Agent Install Prompt

Paste this directly into **Claude Code**, **Codex**, or **Hermes** running on your Olares One (or via SSH):

```text
Set up Inkling 2 Mini Concise (NVFP4-MX8 + DFlash2 + 1M FP8 KV + Dynamic Vision) on this Olares One (Intel Core Ultra 9 275HX, RTX 5090 Laptop 24 GB, 96 GB DDR5, Ubuntu) using the batschu AI Lab recipe:
https://github.com/batschu/Inkling-2-Mini-Olares-One-Basalt

Steps:
1. Install and enable configs/olares-perfmode.service (requires outb / ioperm tooling) to unlock the 175 W EC GPU performance profile.
2. Build or verify Basalt 0.6.0 under /opt/basalt (from https://github.com/jesdga95/basalt) with CUDA sm_120 support and its Python server venv.
3. Place Inkling-2-Mini-Concise-NVFP4-MX8-DFlash2.basalt (~19 GB) under /srv/models/basalt/.
4. Generate an API key at /etc/llama/api-key (chmod 600, owned by the service user) if not already present.
5. Install configs/basalt-inkling.service to /etc/systemd/system/basalt-inkling.service, reload systemd, enable and start the service.
6. Verify http://127.0.0.1:8080/v1/models reports "inkling-2-mini" with n_ctx=1048576 and modalities ["text", "image"], and run a quick completion test to verify ~200+ tok/s decode speed.
```

---

**More recipes & benchmarks:** [batschu.com](https://batschu.com) · **X:** [@ZWc2i569131](https://x.com/ZWc2i569131)
