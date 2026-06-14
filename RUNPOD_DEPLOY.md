# PersonaPlex — RunPod Deployment Rehberi

Bu rehber, PersonaPlex'i RunPod üzerinde bir GPU pod'unda çalıştırmak içindir.

## Ön Koşullar

1. **RunPod hesabı** ve bakiye/ödeme yöntemi: https://runpod.io
2. **HuggingFace token**: https://huggingface.co/settings/tokens (read yetkili)
3. **Model lisansını kabul edin**: https://huggingface.co/nvidia/personaplex-7b-v1 sayfasında "Agree and access repository" butonuna basın. Aksi halde model indirilemez (gated model).

## 1. Pod Oluşturma

1. RunPod → **Pods** → **Deploy** / **+ GPU Pod**
2. **GPU seçimi** (7B model):
   - Önerilen: **RTX 4090 (24GB)**, **RTX A5000 (24GB)** veya **L40S (48GB)**
   - Düşük bütçe: 16GB GPU + scriptte `--cpu-offload` (yavaş)
3. **Template**: PyTorch tabanlı bir resmi şablon seçin, örn:
   - `runpod/pytorch:2.4.0-py3.11-cuda12.4.1-devel-ubuntu22.04` (veya benzeri güncel PyTorch+CUDA 12.x)
4. **Container Disk / Volume**: Model ağırlıkları ~16GB indirilecek. **En az 40GB disk** ayırın (kalıcı volume önerilir ki yeniden başlatınca tekrar inmesin).
5. **Expose HTTP Ports**: `8998` ekleyin (TCP değil, HTTP).
6. **Environment Variables** bölümüne ekleyin:
   - `HF_TOKEN` = `hf_xxxxxxxx` (kendi token'ınız)
   - `NO_TORCH_COMPILE` = `1`
7. **Deploy** edin ve pod'un "Running" olmasını bekleyin.

## 2. Kurulum & Başlatma

Pod hazır olunca **Connect → Start Web Terminal** (veya SSH) ile terminale girin ve:

```bash
cd /workspace
git clone https://github.com/kanomer/PersonaPlex.git
cd PersonaPlex
bash runpod_setup.sh
```

> `HF_TOKEN`'ı pod ortam değişkeni olarak girdiyseniz script otomatik kullanır.
> Girmediyseniz: `export HF_TOKEN=hf_xxxx` komutunu scriptten önce çalıştırın.

Script şunları yapar: Opus codec kurar → `moshi` paketini kurar → modeli indirip sunucuyu `0.0.0.0:8998` üzerinde başlatır.

İlk çalıştırmada model indirileceği için birkaç dakika sürebilir. Şu satırı görünce hazırdır:
```
Access the Web UI directly at http://...:8998
```

## 3. Web UI'a Erişim

RunPod, expose ettiğiniz HTTP portunu otomatik HTTPS proxy ile yayınlar:

```
https://<POD_ID>-8998.proxy.runpod.net
```

`<POD_ID>` pod'un **Connect** menüsünde görünür (veya pod ID'sidir). Bu URL HTTPS olduğu için tarayıcı **mikrofon erişimine** izin verir (secure context şart).

> Not: Sunucuyu `--ssl` olmadan çalıştırıyoruz çünkü HTTPS'i RunPod proxy sağlıyor. Kendi sertifikanızla TCP port map üzerinden de açabilirsiniz ama bu yol en pratiğidir.

## 4. Sık Karşılaşılan Sorunlar

| Sorun | Çözüm |
|------|-------|
| `401/gated repo` hatası | Model lisansını kabul ettiniz mi? `HF_TOKEN` doğru ve read yetkili mi? |
| `CUDA out of memory` | Daha büyük GPU seçin veya scriptte `--cpu-offload` satırını aktif edin (`accelerate` paketi gerekir). |
| Mikrofon çalışmıyor | URL `https://...proxy.runpod.net` mi? `http://IP:8998` üzerinden mikrofon engellenir. |
| Port'a erişilemiyor | Pod'da 8998 **HTTP** port olarak expose edildi mi? Sunucu `--host 0.0.0.0` ile mi açıldı (script bunu yapıyor)? |
| Yeniden başlatınca model tekrar iniyor | Kalıcı volume kullanın ve `~/.cache/huggingface` dizinini volume'a yönlendirin. |

## 5. Maliyeti Azaltma

- İşiniz bitince pod'u **Stop** edin (volume kalır, GPU ücreti durur).
- Tekrar başlatınca model zaten inmişse hızlı açılır.
- Tamamen bitirdiyseniz pod'u **Terminate** edin.
