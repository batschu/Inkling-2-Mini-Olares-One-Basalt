# Inkling 2 Mini (Concise) on Olares One (Basalt + NVFP4-MX8 + DFlash2 + 1M Context)

Run **Inkling 2 Mini (Concise)** (`NVFP4 + MX8 + DFlash2`) locally on a single **Olares One** (Intel Core Ultra 9 275HX, RTX 5090 Laptop GPU 24 GB VRAM, 96 GB DDR5) with **[Basalt](https://github.com/jesdga95/basalt) `0.6.0`**, **100% GPU-resident weights (17.2 GiB, zero spill)**, **1M token context with FP8 KV cache**, **Dynamic Vision**, and **223.7 tok/s** mean decode speed.

> **Lab note:** Every number below was measured on real hardware on November 28, 2026 — including WikiText-2 KLD verification, tool-calling audits, vision verification, and live 523K Needle-in-a-Haystack runs. Full write-up at **[batschu.com/recipes/inkling-2-mini-olares-one/](https://batschu.com/recipes/inkling-2-mini-olares-one/)**.

---

## Hardware & Environment

| Component | Spec |
|---|---|
| Machine | **Olares One** (single node) |
| CPU | Intel Core Ultra 9 275HX (24 cores) |
| GPU | NVIDIA GeForce RTX 5090 Laptop GPU (24 GB GDDR7, Blackwell `sm_120`, 175 W EC Perf Mode) |
| System RAM | 96 GB DDR5 (~91 GiB usable) |
| OS / CUDA | Ubuntu 26.04.1 LTS · NVIDIA Driver `595.99.02` · CUDA `13.1` |
| Engine | **[Basalt](https://github.com/jesdga95/basalt) `0.6.0`** (`--kv fp8 --vision dynamic --max-context 1048576`) |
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

## Step-by-Step Setup (Fresh Olares One)

### 1. Unlock 175 W GPU TGP on Olares One
Install `ioport` (provides `/usr/bin/outb`) plus build dependencies and enable EC performance mode:

```bash
sudo apt-get update && sudo apt-get install -y ioport cmake build-essential git python3-venv curl jq
sudo cp configs/olares-perfmode.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now olares-perfmode.service
```

### 2. Build Basalt 0.6.0 (Blackwell `sm_120`)
Download a prebuilt archive from [Basalt Releases](https://github.com/jesdga95/basalt/releases) or build from source (requires CUDA 13):

```bash
sudo mkdir -p /opt/basalt && sudo chown "$USER:$USER" /opt/basalt
git clone https://github.com/jesdga95/basalt /opt/basalt
cd /opt/basalt

# Build Inkling 2 Mini only (fastest) or use -DBASALT_MODELS=all
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DBASALT_MODELS=inkling2
cmake --build build -j

# Python server environment
python3 -m venv /opt/basalt/.venv
/opt/basalt/.venv/bin/pip install --upgrade pip
/opt/basalt/.venv/bin/pip install -r /opt/basalt/requirements.txt huggingface_hub safetensors hf_transfer
```

### 3. Prepare Model Pack & API Key
Place (or pack per Basalt's [`docs/model-file/inkling2.md`](https://github.com/jesdga95/basalt/blob/main/docs/model-file/inkling2.md)) `Inkling-2-Mini-Concise-NVFP4-MX8-DFlash2.basalt` (~19 GB) into `/srv/models/basalt/`.

```bash
sudo mkdir -p /srv/models/basalt /etc/llama
sudo chown -R "$USER:$USER" /srv/models/basalt

if [ ! -f /etc/llama/api-key ]; then
  openssl rand -hex 24 | sudo tee /etc/llama/api-key > /dev/null
  sudo chown "$USER:$USER" /etc/llama/api-key
  sudo chmod 600 /etc/llama/api-key
fi
```

### 4. Install & Start the systemd Service

```bash
sudo cp configs/basalt-inkling.service /etc/systemd/system/basalt-inkling.service
sudo systemctl daemon-reload
sudo systemctl enable --now basalt-inkling.service
bash scripts/smoke-test.sh
```

*(If your Linux username is not `olares`, update `User=` and `Group=` in `/etc/systemd/system/basalt-inkling.service`. Prefer mainline `llama.cpp` + `DSpark` instead? Use [`configs/llama-inkling.service`](configs/llama-inkling.service).)*

---

## Copy-Paste AI-Agent Install Prompt

Paste this directly into **Claude Code**, **Codex**, or **Hermes** running on your Olares One (or via SSH):

```text
Set up Inkling 2 Mini Concise (NVFP4-MX8 + DFlash2 + 1M FP8 KV + Dynamic Vision) on this Olares One (Intel Core Ultra 9 275HX, RTX 5090 Laptop 24 GB, 96 GB DDR5, Ubuntu) using the batschu AI Lab recipe:
https://github.com/batschu/Inkling-2-Mini-Olares-One-Basalt

Steps:
1. Install ioport (apt-get install -y ioport) and enable configs/olares-perfmode.service to unlock the 175 W EC GPU performance profile.
2. Build or verify Basalt 0.6.0 under /opt/basalt (https://github.com/jesdga95/basalt) with CUDA sm_120 support and its Python .venv.
3. Place Inkling-2-Mini-Concise-NVFP4-MX8-DFlash2.basalt (~19 GB) under /srv/models/basalt/.
4. Generate an API key at /etc/llama/api-key (chmod 600) if not already present.
5. Install configs/basalt-inkling.service to /etc/systemd/system/basalt-inkling.service, reload systemd, enable and start it.
6. Run scripts/smoke-test.sh to confirm n_ctx=1048576, modalities ["text", "image"], and ~200+ tok/s decode speed.
```

---

**More recipes & benchmarks:** [batschu.com](https://batschu.com) · **X:** [@ZWc2i569131](https://x.com/ZWc2i569131)
