#!/usr/bin/env python3
"""Synthesize fantasy HD-2D BGM loops and crisp tactical SFX + 4 surface footsteps."""

import math
import os
import wave
import numpy as np

OUT_DIR = "/Users/li/Desktop/Game1-/assets/audio"
os.makedirs(OUT_DIR, exist_ok=True)
SR = 22050


def save_wav(path, samples):
    samples = np.clip(samples, -0.98, 0.98)
    pcm = (samples * 32767.0).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"Saved {path} ({len(samples)/SR:.2f}s)")


def midi_to_hz(m):
    return 440.0 * (2.0 ** ((m - 69) / 12.0))


def plucked_harp(freq, dur, amp=0.25):
    n = int(SR * dur)
    t = np.linspace(0, dur, n, endpoint=False)
    env = np.exp(-t * 3.8) * np.minimum(1.0, t / 0.008)
    sig = (
        0.65 * np.sin(2 * np.pi * freq * t)
        + 0.25 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t * 6.0)
        + 0.10 * np.sin(2 * np.pi * freq * 3.0 * t) * np.exp(-t * 9.0)
    )
    return sig * env * amp


def soft_flute(freq, dur, amp=0.16):
    n = int(SR * dur)
    t = np.linspace(0, dur, n, endpoint=False)
    att = np.minimum(1.0, t / 0.09)
    rel = np.minimum(1.0, (dur - t) / 0.12)
    vib = 1.0 + 0.004 * np.sin(2 * np.pi * 5.2 * t)
    phase = 2 * np.pi * np.cumsum(freq * vib) / SR
    sig = 0.8 * np.sin(phase) + 0.15 * np.sin(2 * phase) + 0.03 * np.random.RandomState(int(freq)).randn(n) * 0.15
    return sig * att * rel * amp


def warm_pad(freqs, dur, amp=0.11):
    n = int(SR * dur)
    t = np.linspace(0, dur, n, endpoint=False)
    att = np.minimum(1.0, t / 0.45)
    rel = np.minimum(1.0, (dur - t) / 0.55)
    sig = np.zeros(n)
    for f in freqs:
        sig += 0.5 * np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 1.003 * t)
    return (sig / max(1, len(freqs))) * att * rel * amp


def gen_bgm_village():
    """Serene twilight fantasy village loop (D Dorian harp arpeggios + wistful flute)."""
    bpm = 96.0
    beat = 60.0 / bpm
    total_beats = 32
    dur = total_beats * beat
    buf = np.zeros(int(SR * dur))

    # Chord progression: Dm9 -> Bbmaj7 -> C6 -> Am7 (2x)
    chords = [
        [50, 57, 60, 64, 69],
        [46, 53, 57, 62, 65],
        [48, 55, 60, 64, 67],
        [45, 52, 57, 60, 64],
    ] * 2

    for c_idx, ch in enumerate(chords):
        start_b = c_idx * 4
        # Pad
        p_sig = warm_pad([midi_to_hz(m) for m in ch[:3]], 4.0 * beat, amp=0.14)
        s0 = int(start_b * beat * SR)
        buf[s0:s0 + len(p_sig)] += p_sig[:len(buf) - s0]
        # Harp 8th-note arpeggio
        pattern = [0, 1, 2, 4, 3, 2, 1, 3]
        for step, p_i in enumerate(pattern):
            t_start = (start_b + step * 0.5) * beat
            idx = int(t_start * SR)
            note = plucked_harp(midi_to_hz(ch[p_i]), 1.3 * beat, amp=0.22)
            end = min(len(buf), idx + len(note))
            buf[idx:end] += note[:end - idx]

    # Wistful flute melody over the progression
    melody = [
        (0.0, 74, 1.5), (1.5, 76, 0.5), (2.0, 77, 1.5), (3.5, 76, 0.5),
        (4.0, 74, 2.0), (6.0, 72, 1.5), (7.5, 69, 0.5),
        (8.0, 72, 2.0), (10.0, 74, 1.0), (11.0, 76, 1.0),
        (12.0, 72, 3.0),
        (16.0, 77, 1.5), (17.5, 79, 0.5), (18.0, 81, 1.5), (19.5, 79, 0.5),
        (20.0, 77, 2.0), (22.0, 76, 1.0), (23.0, 74, 1.0),
        (24.0, 76, 2.0), (26.0, 74, 1.0), (27.0, 72, 1.0),
        (28.0, 74, 3.5),
    ]
    for b_pos, m, b_len in melody:
        idx = int(b_pos * beat * SR)
        fl = soft_flute(midi_to_hz(m), b_len * beat, amp=0.17)
        end = min(len(buf), idx + len(fl))
        buf[idx:end] += fl[:end - idx]

    # Smooth loop crossfade edges
    fade = int(SR * 0.05)
    buf[:fade] *= np.linspace(0, 1, fade)
    buf[-fade:] *= np.linspace(1, 0, fade)
    save_wav(os.path.join(OUT_DIR, "bgm_village.wav"), buf * 0.85)


def gen_bgm_sanctum():
    """Atmospheric & tense astral boss-sanctum fantasy loop (E minor driving pulse + crystal bells)."""
    bpm = 124.0
    beat = 60.0 / bpm
    total_beats = 32
    dur = total_beats * beat
    buf = np.zeros(int(SR * dur))
    rng = np.random.RandomState(42)

    chords = [
        [40, 47, 52, 55, 59],  # Em
        [36, 43, 48, 52, 55],  # C
        [38, 45, 50, 54, 57],  # D
        [35, 42, 47, 51, 54],  # B
    ] * 2

    for c_idx, ch in enumerate(chords):
        sb = c_idx * 4
        # Low dramatic cello/string drone
        p_sig = warm_pad([midi_to_hz(m) for m in ch[:3]], 4.0 * beat, amp=0.19)
        s0 = int(sb * beat * SR)
        buf[s0:s0 + len(p_sig)] += p_sig[:len(buf) - s0]

        # Driving 16th/8th ostinato
        for step in range(8):
            idx = int((sb + step * 0.5) * beat * SR)
            m = ch[step % 4 + 1] + 12
            note = plucked_harp(midi_to_hz(m), 0.45 * beat, amp=0.16 if step % 2 == 0 else 0.10)
            end = min(len(buf), idx + len(note))
            buf[idx:end] += note[:end - idx]

            # Subtle timpani thump on beats 0 and 2.5
            if step in (0, 5):
                tdur = 0.22
                tn = int(SR * tdur)
                tt = np.linspace(0, tdur, tn, endpoint=False)
                f_drop = 92 * np.exp(-tt * 9.0) + 46
                thump = np.sin(2 * np.pi * np.cumsum(f_drop) / SR) * np.exp(-tt * 14.0) * 0.28
                thump += rng.randn(tn) * np.exp(-tt * 35.0) * 0.05
                end2 = min(len(buf), idx + tn)
                buf[idx:end2] += thump[:end2 - idx]

    # Heroic crystal-brass lead motif
    motif = [
        (0.0, 76, 1.0), (1.0, 79, 0.5), (1.5, 83, 1.5), (3.0, 81, 1.0),
        (4.0, 79, 1.5), (5.5, 76, 0.5), (6.0, 79, 2.0),
        (8.0, 78, 1.5), (9.5, 81, 0.5), (10.0, 86, 1.5), (11.5, 83, 0.5),
        (12.0, 83, 3.0),
        (16.0, 88, 1.5), (17.5, 86, 0.5), (18.0, 83, 1.5), (19.5, 79, 0.5),
        (20.0, 81, 2.0), (22.0, 79, 1.0), (23.0, 76, 1.0),
        (24.0, 78, 1.5), (25.5, 79, 0.5), (26.0, 81, 1.5), (27.5, 78, 0.5),
        (28.0, 76, 3.5),
    ]
    for b_pos, m, b_len in motif:
        idx = int(b_pos * beat * SR)
        fl = soft_flute(midi_to_hz(m), b_len * beat, amp=0.18)
        end = min(len(buf), idx + len(fl))
        buf[idx:end] += fl[:end - idx]

    fade = int(SR * 0.04)
    buf[:fade] *= np.linspace(0, 1, fade)
    buf[-fade:] *= np.linspace(1, 0, fade)
    save_wav(os.path.join(OUT_DIR, "bgm_sanctum.wav"), buf * 0.85)


def gen_sfx():
    rng = np.random.RandomState(77)

    # 4 surface footsteps (matching tutorial's Stone / Wood / Grass / Water detail!)
    # 1. Stone tap
    n = int(SR * 0.11)
    t = np.linspace(0, 0.11, n)
    stone = (np.sin(2 * np.pi * 620 * t) * 0.35 + rng.randn(n) * 0.55) * np.exp(-t * 58)
    save_wav(os.path.join(OUT_DIR, "step_stone.wav"), stone * 0.5)

    # 2. Wood hollow thud
    n = int(SR * 0.13)
    t = np.linspace(0, 0.13, n)
    wood = (np.sin(2 * np.pi * 240 * t) * 0.55 + np.sin(2 * np.pi * 410 * t) * 0.25 + rng.randn(n) * 0.25) * np.exp(-t * 42)
    save_wav(os.path.join(OUT_DIR, "step_wood.wav"), wood * 0.55)

    # 3. Grass soft rustle
    n = int(SR * 0.14)
    t = np.linspace(0, 0.14, n)
    grass = rng.randn(n) * np.sin(np.pi * t / 0.14) * np.exp(-t * 22) * 0.32
    save_wav(os.path.join(OUT_DIR, "step_grass.wav"), grass)

    # 4. Shallow water splash
    n = int(SR * 0.20)
    t = np.linspace(0, 0.20, n)
    water = (rng.randn(n) * 0.45 + 0.25 * np.sin(2 * np.pi * (800 + 600 * t) * t)) * np.exp(-t * 18) * np.minimum(1.0, t / 0.015)
    save_wav(os.path.join(OUT_DIR, "step_water.wav"), water * 0.5)

    # 3-hit Arcane Blade Slashes (rising pitch)
    for i, base_f in enumerate([440, 560, 720], 1):
        dur = 0.19 if i < 3 else 0.26
        n = int(SR * dur)
        t = np.linspace(0, dur, n)
        sweep = base_f * np.exp(-t * 6.0) + 160
        whoosh = rng.randn(n) * np.exp(-t * 20.0) * 0.45
        ring = np.sin(2 * np.pi * np.cumsum(sweep) / SR) * np.exp(-t * 14.0) * 0.42
        chime = np.sin(2 * np.pi * (base_f * 2.5) * t) * np.exp(-t * 22.0) * 0.22
        save_wav(os.path.join(OUT_DIR, f"sfx_slash{i}.wav"), (whoosh + ring + chime) * 0.75)

    # Impact hit
    n = int(SR * 0.16)
    t = np.linspace(0, 0.16, n)
    hit = (np.sin(2 * np.pi * (170 * np.exp(-t * 14) + 55) * t) * 0.75 + rng.randn(n) * 0.5) * np.exp(-t * 28)
    save_wav(os.path.join(OUT_DIR, "sfx_hit.wav"), hit * 0.8)

    # Astral Blink Dash
    n = int(SR * 0.24)
    t = np.linspace(0, 0.24, n)
    f = 320 + 1100 * t
    dash = (np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.35 + rng.randn(n) * 0.3) * np.exp(-t * 14)
    save_wav(os.path.join(OUT_DIR, "sfx_dash.wav"), dash * 0.7)

    # Lantern Flare / Starlight Nova
    n = int(SR * 0.65)
    t = np.linspace(0, 0.65, n)
    chord = sum(np.sin(2 * np.pi * f * t) for f in [523.25, 659.25, 783.99, 1046.5, 1318.5]) / 5.0
    burst = (chord * 0.7 + rng.randn(n) * 0.25 * np.exp(-t * 10)) * np.exp(-t * 4.2) * np.minimum(1.0, t / 0.02)
    save_wav(os.path.join(OUT_DIR, "sfx_flare.wav"), burst * 0.85)

    # Brazier rekindle warm crystalline swell
    n = int(SR * 0.75)
    t = np.linspace(0, 0.75, n)
    braz = (
        plucked_harp(587.33, 0.75, 0.35)
        + np.roll(plucked_harp(880.0, 0.75, 0.30), int(0.08 * SR))
        + np.roll(plucked_harp(1174.66, 0.75, 0.28), int(0.16 * SR))
    )
    save_wav(os.path.join(OUT_DIR, "sfx_brazier.wav"), braz * 0.9)

    # UI crisp chime
    save_wav(os.path.join(OUT_DIR, "sfx_ui_blip.wav"), plucked_harp(987.77, 0.14, 0.35))

    # Boss phase roar / astral chime shockwave
    n = int(SR * 0.9)
    t = np.linspace(0, 0.9, n)
    roar = (
        np.sin(2 * np.pi * (110 * np.exp(-t * 1.6) + 52) * t) * 0.6
        + np.sin(2 * np.pi * 164.8 * t) * 0.25
        + rng.randn(n) * 0.25
    ) * np.exp(-t * 2.5) * np.minimum(1.0, t / 0.05)
    save_wav(os.path.join(OUT_DIR, "sfx_boss_roar.wav"), roar * 0.85)

    # Victory fanfare
    dur = 1.6
    buf = np.zeros(int(SR * dur))
    for off, m in [(0.0, 62), (0.14, 66), (0.28, 69), (0.42, 74), (0.62, 73), (0.76, 74), (0.92, 81)]:
        idx = int(off * SR)
        nt = plucked_harp(midi_to_hz(m), 0.7, 0.38)
        end = min(len(buf), idx + len(nt))
        buf[idx:end] += nt[:end - idx]
    save_wav(os.path.join(OUT_DIR, "sfx_victory.wav"), buf * 0.85)


if __name__ == "__main__":
    gen_bgm_village()
    gen_bgm_sanctum()
    gen_sfx()
    print("All audio generated successfully.")
