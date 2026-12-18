---
description: Simpan OpenRouter API key biar mode dual gateway siap dipakai
---

Tugas: simpan OpenRouter API key ke config opencode + bridge.

Key mentah dari user (kalau ada): `$ARGUMENTS`

Kalau `$ARGUMENTS` kosong atau bukan key valid (`sk-or-v1-...`):
- Minta user tempel API key OpenRouter sekarang, tunggu balasannya.
- Jangan lanjut sebelum ada key.

Setelah dapat key, jalanin lewat shell tool (ganti `THE_KEY` dengan key asli, satu baris):

```
$HOME/.local/bin/openrouter-add-key 'THE_KEY'
```

Tampilkan output command itu apa adanya. Kalau sukses, ingetin:
- `opencode -2` buat sekali jalan dual gateway
- `opencode mode 2` buat jadiin default permanen

Kalau gagal, baca error-nya, kasih tau penyebabnya singkat.
