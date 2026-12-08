#!/usr/bin/env python3
"""Genera los sonidos de impacto del juego.

Los efectos son procedurales, igual que los shaders de `shaders/`: el repo no
depende de samples de terceros y se pueden retocar cambiando estos parámetros.
Escribe WAV mono de 44,1 kHz y 16 bits en `audio/`, dentro del proyecto:

    python tools/generate_sfx.py

Después hay que abrir el editor de Godot (o ejecutarlo en modo headless) para
que importe los `.wav` nuevos.
"""

from __future__ import annotations

import argparse
import wave
from pathlib import Path

import numpy as np

SR = 44100


def _time(duration: float) -> np.ndarray:
    return np.arange(int(SR * duration), dtype=np.float64) / SR


def _decay(t: np.ndarray, tau: float, attack: float = 0.002) -> np.ndarray:
    """Envolvente exponencial con un ataque corto que evita el chasquido inicial."""
    envelope = np.exp(-t / tau)
    hold = max(1, int(attack * SR))
    if hold < envelope.size:
        envelope[:hold] *= np.linspace(0.0, 1.0, hold)
    return envelope


def _band_noise(t: np.ndarray, low: float, high: float, rng: np.random.Generator) -> np.ndarray:
    """Ruido blanco filtrado con una gaussiana en frecuencia (banda suave)."""
    noise = rng.standard_normal(t.size)
    spectrum = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(t.size, 1.0 / SR)
    center = 0.5 * (low + high)
    width = max(1.0, 0.5 * (high - low))
    spectrum *= np.exp(-(((freqs - center) / width) ** 2))
    return np.fft.irfft(spectrum, t.size)


def _sweep(t: np.ndarray, start: float, end: float) -> np.ndarray:
    """Fase de una senoide que baja de `start` a `end` Hz durante el sonido."""
    freq = start + (end - start) * (t / t[-1])
    return 2.0 * np.pi * np.cumsum(freq) / SR


def _finish(signal: np.ndarray, peak_db: float = -3.0, fade_ms: float = 8.0) -> np.ndarray:
    peak = float(np.max(np.abs(signal)))
    if peak > 0.0:
        signal = signal * (10.0 ** (peak_db / 20.0) / peak)
    hold = min(signal.size, max(1, int(SR * fade_ms / 1000.0)))
    signal[-hold:] *= np.linspace(1.0, 0.0, hold)
    return np.clip(signal, -1.0, 1.0)


def brick_hit(rng: np.random.Generator) -> np.ndarray:
    """Ladrillo normal: 'tok' corto y brillante que cae de tono."""
    t = _time(0.09)
    phase = _sweep(t, 780.0, 520.0)
    body = np.sin(phase) * _decay(t, 0.018)
    body += 0.45 * np.sin(2.02 * phase) * _decay(t, 0.009)
    click = _band_noise(t, 1800.0, 6500.0, rng) * _decay(t, 0.003)
    return _finish(0.9 * body + 0.55 * click)


def hard_brick_hit(rng: np.random.Generator) -> np.ndarray:
    """Ladrillo duro: golpe más grave y con cascabeleo de grieta."""
    t = _time(0.16)
    phase = _sweep(t, 430.0, 300.0)
    body = np.sin(phase) * _decay(t, 0.04)
    body += 0.4 * np.sin(1.5 * phase) * _decay(t, 0.022)
    crack = _band_noise(t, 900.0, 4200.0, rng) * _decay(t, 0.025)
    return _finish(0.75 * body + 0.6 * crack)


def unbreakable_hit(rng: np.random.Generator) -> np.ndarray:
    """Irrompible: parciales inarmónicos que se apagan a distinto ritmo = metal."""
    t = _time(0.45)
    partials = (
        (1174.0, 1.00, 0.30),
        (1780.0, 0.72, 0.24),
        (2390.0, 0.55, 0.18),
        (3160.0, 0.40, 0.14),
        (4010.0, 0.26, 0.11),
        (5290.0, 0.16, 0.08),
    )
    signal = np.zeros_like(t)
    for freq, amplitude, tau in partials:
        signal += amplitude * np.sin(2.0 * np.pi * freq * t + rng.uniform(0.0, 2.0 * np.pi)) * np.exp(-t / tau)
        # Segunda parcial desafinada: crea batidos y alarga el brillo.
        detuned = freq * 1.006
        signal += 0.35 * amplitude * np.sin(2.0 * np.pi * detuned * t + rng.uniform(0.0, 2.0 * np.pi)) * np.exp(-t / (0.8 * tau))
    strike = _band_noise(t, 2500.0, 9000.0, rng) * _decay(t, 0.004)
    signal = (signal + 0.7 * strike) * np.clip(t / 0.0015, 0.0, 1.0)
    return _finish(signal, -2.0, 20.0)


def wall_hit(rng: np.random.Generator) -> np.ndarray:
    """Pared: golpe seco y apagado, sin cola."""
    t = _time(0.08)
    phase = _sweep(t, 170.0, 120.0)
    body = np.sin(phase) * _decay(t, 0.016)
    knock = _band_noise(t, 300.0, 1400.0, rng) * _decay(t, 0.008)
    return _finish(0.9 * body + 0.35 * knock)


def paddle_hit(rng: np.random.Generator) -> np.ndarray:
    """Paleta: 'poc' redondo y algo más largo, como goma contra la bola."""
    t = _time(0.12)
    phase = _sweep(t, 250.0, 190.0)
    body = np.sin(phase) * _decay(t, 0.03)
    body += 0.3 * np.sin(2.0 * phase) * _decay(t, 0.015)
    tap = _band_noise(t, 600.0, 2600.0, rng) * _decay(t, 0.006)
    return _finish(0.9 * body + 0.4 * tap)


SOUNDS = {
    "brick_hit": brick_hit,
    "hard_brick_hit": hard_brick_hit,
    "unbreakable_hit": unbreakable_hit,
    "wall_hit": wall_hit,
    "paddle_hit": paddle_hit,
}


def _write_wav(path: Path, samples: np.ndarray) -> None:
    pcm = (samples * 32767.0).astype("<i2")
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SR)
        handle.writeframes(pcm.tobytes())


def main() -> None:
    project_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description="Genera los sonidos de impacto del juego.")
    parser.add_argument("--output", type=Path, default=project_root / "audio")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)

    for seed, (name, synth) in enumerate(SOUNDS.items()):
        samples = synth(np.random.default_rng(1000 + seed))
        path = args.output / f"{name}.wav"
        _write_wav(path, samples)
        peak = float(np.max(np.abs(samples)))
        rms = float(np.sqrt(np.mean(samples**2)))
        print(f"{path.name:20s} {samples.size / SR:5.2f} s  pico {peak:.2f}  rms {rms:.3f}")


if __name__ == "__main__":
    main()
