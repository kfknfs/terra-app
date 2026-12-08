#!/usr/bin/env python3
"""Membuat aset suara peringatan TERRA (WASPADA & BAHAYA) dengan stdlib saja.

Semua nada disintesis dari gelombang sinus murni sehingga bebas royalti dan
tanpa sample pihak ketiga. Jalankan dari root repo:

    python tool/gen_audio.py

Menghasilkan:
    assets/audio/alert_waspada.wav  -> 3 bip lembut (880, 880, 1046 Hz)
    assets/audio/alert_bahaya.wav   -> sirene sweep 700-1200 Hz yang mulus
                                       di-loop (siklus penuh, tanpa klik)

Format: mono, 22050 Hz, 16-bit PCM.
"""

import math
import os
import struct
import wave

SAMPLE_RATE = 22050
INT16_MAX = 32767

# Root repo = dua tingkat di atas folder tool/.
_REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUTPUT_DIR = os.path.join(_REPO_ROOT, "assets", "audio")


def _write_wav(path: str, samples: list[int]) -> None:
    """Tulis daftar sample 16-bit mono ke file WAV."""
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)  # 16-bit
        wav.setframerate(SAMPLE_RATE)
        wav.writeframes(struct.pack("<%dh" % len(samples), *samples))


def _to_int16(value: float) -> int:
    """Batasi amplitudo ke rentang 16-bit bertanda."""
    sample = int(round(value * INT16_MAX))
    return max(-INT16_MAX, min(INT16_MAX, sample))


def generate_waspada() -> list[int]:
    """3 bip lembut: 880, 880, 1046 Hz; 0,35 dtk; jeda 0,15 dtk; fade 20 ms."""
    beeps_hz = (880.0, 880.0, 1046.0)
    beep_duration = 0.35
    gap_duration = 0.15
    fade_duration = 0.02
    amplitude = 0.35

    beep_samples = int(round(beep_duration * SAMPLE_RATE))
    gap_samples = int(round(gap_duration * SAMPLE_RATE))
    fade_samples = max(1, int(round(fade_duration * SAMPLE_RATE)))

    samples: list[int] = []
    for index, frequency in enumerate(beeps_hz):
        for i in range(beep_samples):
            t = i / SAMPLE_RATE
            if i < fade_samples:
                gain = i / fade_samples
            elif i >= beep_samples - fade_samples:
                gain = (beep_samples - 1 - i) / fade_samples
            else:
                gain = 1.0
            value = amplitude * gain * math.sin(2.0 * math.pi * frequency * t)
            samples.append(_to_int16(value))

        # Jeda senyap antar bip, bukan setelah bip terakhir.
        if index != len(beeps_hz) - 1:
            samples.extend([0] * gap_samples)

    return samples


def generate_bahaya() -> list[int]:
    """Sirene sweep 700-1200-700 Hz selama 3 dtk agar loop tanpa klik.

    Frekuensi dinaikkan lalu diturunkan secara simetris (segitiga). Karena
    rata-rata frekuensi = (700 + 1200) / 2 = 950 Hz dan durasi 3 dtk, total
    siklus = 950 * 3 = 2850 (bilangan bulat) sehingga fase kembali tepat ke
    awal. Rumus fase dihitung analitik per paruh agar kunjungan awal/akhir
    bernilai sama (0) dan kemiringannya juga sama -> sambungan mulus.
    """
    duration = 3.0
    low_hz = 700.0
    high_hz = 1200.0
    amplitude = 0.6

    total_samples = int(round(duration * SAMPLE_RATE))
    half = duration / 2.0
    slope = (high_hz - low_hz) / half
    # Siklus kumulatif pada akhir paruh pertama: 700*1,5 + 0,5*slope*1,5^2.
    half_cycles = low_hz * half + 0.5 * slope * half * half

    samples: list[int] = []
    for i in range(total_samples):
        t = i / SAMPLE_RATE
        if t <= half:
            cycles = low_hz * t + 0.5 * slope * t * t
        else:
            u = t - half
            cycles = half_cycles + high_hz * u - 0.5 * slope * u * u
        samples.append(_to_int16(amplitude * math.sin(2.0 * math.pi * cycles)))

    return samples


def main() -> None:
    os.makedirs(OUTPUT_DIR, exist_ok=True)

    targets = (
        ("alert_waspada.wav", generate_waspada()),
        ("alert_bahaya.wav", generate_bahaya()),
    )

    for filename, samples in targets:
        path = os.path.join(OUTPUT_DIR, filename)
        _write_wav(path, samples)
        size_kb = os.path.getsize(path) / 1024.0
        duration = len(samples) / SAMPLE_RATE
        print(f"{filename}: {duration:.2f} dtk, {size_kb:.1f} KB -> {path}")


if __name__ == "__main__":
    main()
