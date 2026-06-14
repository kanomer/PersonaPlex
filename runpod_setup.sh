#!/usr/bin/env bash
# =============================================================================
# PersonaPlex - RunPod GPU Pod kurulum & başlatma scripti
# -----------------------------------------------------------------------------
# Kullanım (RunPod pod terminalinde):
#   export HF_TOKEN=hf_xxx        # HuggingFace token'ınız (model lisansını kabul edin)
#   bash runpod_setup.sh
#
# Sunucu HTTP olarak 8998 portunda açılır. RunPod'un HTTP proxy'si HTTPS sağlar,
# böylece tarayıcıdan mikrofon erişimi (secure context) sorunsuz çalışır.
# Erişim: https://<POD_ID>-8998.proxy.runpod.net
# =============================================================================
set -euo pipefail

REPO_DIR="${REPO_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
PORT="${PORT:-8998}"

echo "==> [1/4] Sistem bağımlılıkları (Opus codec) kuruluyor..."
apt-get update -y
apt-get install -y --no-install-recommends build-essential pkg-config libopus-dev
rm -rf /var/lib/apt/lists/*

echo "==> [2/4] PersonaPlex (moshi paketi) kuruluyor..."
cd "$REPO_DIR"
pip install --no-cache-dir ./moshi
# GPU'da bellek yetmezse aşağıdaki paketi açıp aşağıda --cpu-offload ekleyin:
# pip install --no-cache-dir accelerate

echo "==> [3/4] HuggingFace token kontrolü..."
if [ -z "${HF_TOKEN:-}" ]; then
  echo "HATA: HF_TOKEN tanımlı değil."
  echo "  1) https://huggingface.co/nvidia/personaplex-7b-v1 adresinden model lisansını kabul edin"
  echo "  2) export HF_TOKEN=hf_xxxxx ile token'ı tanımlayın"
  exit 1
fi
export HF_TOKEN

echo "==> [4/4] Sunucu başlatılıyor (http://0.0.0.0:${PORT})..."
echo "    RunPod proxy üzerinden erişim: https://<POD_ID>-${PORT}.proxy.runpod.net"
# torch.compile bazı ortamlarda sorun çıkarabilir; kapatıyoruz:
export NO_TORCH_COMPILE=1
exec python -m moshi.server --host 0.0.0.0 --port "${PORT}"
# Düşük VRAM için: exec python -m moshi.server --host 0.0.0.0 --port "${PORT}" --cpu-offload
