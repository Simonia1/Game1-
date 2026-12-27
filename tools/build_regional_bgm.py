#!/usr/bin/env python3
"""
Synthesizes 5 distinct regional HD-2D BGM loops so every zone + opening CG has
its own unique musical theme:
  - bgm_port.wav     : Greywater Port (3/4 sea-harbor lute/accordion waltz + gentle waves + harbor bell)
  - bgm_quarry.wav   : White Stone Quarry (austere C-minor highland cello + distant pickaxe rhythm + wind flute)
  - bgm_city.wav     : St. Thomas Cathedral City (solemn baroque pipe-organ + harpsichord + cathedral chime)
  - bgm_sewer.wav    : Underground Sewer (dark suspenseful pizzicato bass + echoing water drops + low drone)
  - bgm_prologue.wav : Opening CG Overture (rainstorm texture + somber harp & swelling mystery strings)
"""
import os
import math
import wave
import numpy as np

OUT_DIR = "/Users/li/Desktop/Game1-/assets/audio"
SR = 22050


def save_wav(name, samples):
    samples = np.clip(samples, -0.96, 0.96)
    fade = int(SR * 0.06)
    samples[:fade] *= np.linspace(0.0, 1.0, fade)
    samples[-fade:] *= np.linspace(1.0, 0.0, fade)
    pcm = (samples * 32767.0).astype(np.int16)
    path = os.path.join(OUT_DIR, name)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"Saved {name} ({len(samples)/SR:.2f}s)")


def m2hz(m):
    return 440.0 * (2.0 ** ((m - 69) / 12.0))


def add_sig(buf, start_sec, sig):
    i0 = int(start_sec * SR)
    if i0 >= len(buf) or i0 < 0:
        return
    end = min(len(buf), i0 + len(sig))
    buf[i0:end] += sig[:end - i0]


def pluck(freq, dur, amp=0.20, bright=1.0):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    env = np.exp(-t * 4.2) * np.minimum(1.0, t / 0.006)
    sig = (
        0.60 * np.sin(2 * np.pi * freq * t)
        + 0.25 * bright * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t * 5.5)
        + 0.15 * bright * np.sin(2 * np.pi * freq * 3.0 * t) * np.exp(-t * 8.0)
    )
    return sig * env * amp


def reed_note(freq, dur, amp=0.14):
    # Warm maritime accordion / concertina timbre
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    att = np.minimum(1.0, t / 0.04)
    rel = np.minimum(1.0, (dur - t) / 0.08)
    vib = 1.0 + 0.003 * np.sin(2 * np.pi * 4.8 * t)
    ph = 2 * np.pi * np.cumsum(freq * vib) / SR
    sig = 0.55 * np.sin(ph) + 0.26 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph) + 0.06 * np.sin(4 * ph)
    return sig * att * rel * amp


def organ_chord(midis, dur, amp=0.13):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    att = np.minimum(1.0, t / 0.18)
    rel = np.minimum(1.0, (dur - t) / 0.25)
    sig = np.zeros_like(t)
    for m in midis:
        f = m2hz(m)
        sig += 0.50 * np.sin(2 * np.pi * f * t) + 0.28 * np.sin(4 * np.pi * f * t) + 0.14 * np.sin(6 * np.pi * f * t)
    return (sig / max(1, len(midis))) * att * rel * amp


def bell_chime(freq, dur, amp=0.14):
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    sig = (
        0.65 * np.sin(2 * np.pi * freq * t) * np.exp(-t * 1.4)
        + 0.25 * np.sin(2 * np.pi * freq * 2.756 * t) * np.exp(-t * 2.8)
        + 0.10 * np.sin(2 * np.pi * freq * 5.404 * t) * np.exp(-t * 4.5)
    )
    return sig * np.minimum(1.0, t / 0.005) * amp


def low_pass_noise(n, seed, cutoff_passes=8):
    rng = np.random.RandomState(seed)
    x = rng.randn(n)
    k = np.ones(cutoff_passes) / cutoff_passes
    return np.convolve(x, k, mode="same")


def gen_bgm_port():
    """Greywater Port: Buoyant 3/4 maritime waltz (G Dorian) + gentle coastal waves & harbor bell."""
    bpm = 108.0
    beat = 60.0 / bpm
    total_beats = 24  # 8 bars of 3/4
    dur = total_beats * beat
    buf = np.zeros(int(SR * dur))

    # Gentle rolling sea swell underlay
    t = np.linspace(0, dur, len(buf), endpoint=False)
    waves = low_pass_noise(len(buf), 11, 18) * (0.045 + 0.03 * np.sin(2 * np.pi * t / (dur / 2.0)))
    buf += waves

    # 8 bars of 3/4 waltz chords: Gm - F - Eb - D7 - Gm - C - F - D
    bars = [
        [43, 55, 58, 62], [41, 53, 57, 60], [39, 51, 55, 58], [38, 50, 54, 57],
        [43, 55, 58, 62], [48, 55, 60, 64], [41, 53, 57, 60], [38, 50, 54, 57],
    ]
    for b_i, ch in enumerate(bars):
        t0 = b_i * 3 * beat
        # Bass on beat 1, lute chord strum on beats 2 & 3
        add_sig(buf, t0, pluck(m2hz(ch[0]), 1.4 * beat, amp=0.24, bright=0.6))
        for sub in (1, 2):
            for note in ch[1:]:
                add_sig(buf, t0 + sub * beat, pluck(m2hz(note), 0.75 * beat, amp=0.09, bright=1.1))
        if b_i in (0, 4):
            add_sig(buf, t0, bell_chime(m2hz(79), 2.5, amp=0.08))

    # Expressive harbor concertina/accordion melody
    mel = [
        (0.0, 67, 1.5), (1.5, 69, 0.5), (2.0, 70, 1.0),
        (3.0, 69, 1.5), (4.5, 67, 0.5), (5.0, 65, 1.0),
        (6.0, 67, 2.0), (8.0, 62, 1.0),
        (9.0, 66, 2.5),
        (12.0, 70, 1.5), (13.5, 72, 0.5), (14.0, 74, 1.0),
        (15.0, 72, 1.5), (16.5, 70, 0.5), (17.0, 69, 1.0),
        (18.0, 67, 2.0), (20.0, 65, 1.0),
        (21.0, 67, 2.8),
    ]
    for pos, m, blen in mel:
        add_sig(buf, pos * beat, reed_note(m2hz(m), blen * beat, amp=0.14))
    save_wav("bgm_port.wav", buf * 0.90)


def gen_bgm_quarry():
    """White Stone Quarry: Austere C-minor highland cello drone + rhythmic pickaxe pulse + wind."""
    bpm = 84.0
    beat = 60.0 / bpm
    total_beats = 24
    dur = total_beats * beat
    buf = np.zeros(int(SR * dur))
    t = np.linspace(0, dur, len(buf), endpoint=False)

    # Cold alpine wind texture
    buf += low_pass_noise(len(buf), 22, 14) * (0.04 + 0.025 * np.sin(2 * np.pi * t / (dur / 3.0)))

    chords = [
        [36, 43, 48, 51], [32, 39, 44, 48], [34, 41, 46, 50], [31, 38, 43, 47],
        [36, 43, 48, 51], [34, 41, 46, 50],
    ]
    for ci, ch in enumerate(chords):
        t0 = ci * 4 * beat
        add_sig(buf, t0, organ_chord(ch[:3], 4.0 * beat, amp=0.15))
        # Distant rhythmic iron pickaxe / hammer pulse on beats 0 & 2.5
        for sub in (0.0, 2.5):
            add_sig(buf, t0 + sub * beat, bell_chime(m2hz(72 if sub == 0 else 67), 0.45, amp=0.07))
            # Low quarry thump
            tt = np.linspace(0, 0.18, int(SR * 0.18), endpoint=False)
            th = np.sin(2 * np.pi * (75 * np.exp(-tt * 8) + 40) * tt) * np.exp(-tt * 14) * 0.18
            add_sig(buf, t0 + sub * beat, th)

    # Lonely highland motif
    mel = [
        (1.0, 60, 2.0), (3.0, 63, 1.0), (4.0, 62, 2.5), (7.0, 58, 1.0),
        (8.0, 60, 3.0), (12.0, 67, 2.0), (14.0, 65, 1.0), (15.0, 63, 1.0),
        (16.0, 62, 2.5), (19.0, 60, 1.0), (20.0, 58, 3.5),
    ]
    for pos, m, blen in mel:
        add_sig(buf, pos * beat, reed_note(m2hz(m), blen * beat, amp=0.11))
    save_wav("bgm_quarry.wav", buf * 0.90)


def gen_bgm_city():
    """St. Thomas Cathedral City: Solemn D-minor baroque pipe-organ + harpsichord intrigue + chime."""
    bpm = 92.0
    beat = 60.0 / bpm
    total_beats = 32
    dur = total_beats * beat
    buf = np.zeros(int(SR * dur))

    chords = [
        [38, 45, 50, 53, 57],  # Dm
        [34, 41, 46, 50, 53],  # Bb
        [36, 43, 48, 52, 55],  # C
        [33, 40, 45, 49, 52],  # A
    ] * 2
    for ci, ch in enumerate(chords):
        t0 = ci * 4 * beat
        add_sig(buf, t0, organ_chord(ch[:4], 4.0 * beat, amp=0.16))
        # Crisp baroque harpsichord arpeggios
        pat = [1, 2, 3, 4, 3, 2, 4, 3]
        for s_i, p_idx in enumerate(pat):
            add_sig(buf, t0 + s_i * 0.5 * beat, pluck(m2hz(ch[p_idx] + 12), 0.8 * beat, amp=0.11, bright=1.6))
        if ci in (0, 4):
            add_sig(buf, t0, bell_chime(m2hz(62), 3.6, amp=0.15))
    save_wav("bgm_city.wav", buf * 0.88)


def gen_bgm_sewer():
    """Underground Sewer: Tense sparse pizzicato bass + echoing water drips + dark vault drone."""
    bpm = 78.0
    beat = 60.0 / bpm
    total_beats = 24
    dur = total_beats * beat
    buf = np.zeros(int(SR * dur))

    # Deep eerie F# minor / diminished vault drone
    add_sig(buf, 0.0, organ_chord([30, 37, 42], dur * 0.5, amp=0.12))
    add_sig(buf, dur * 0.5, organ_chord([30, 36, 42], dur * 0.5, amp=0.12))

    # Sparse mystery bass notes
    bass_notes = [
        (0.0, 42), (1.5, 45), (3.0, 44), (5.0, 42), (7.5, 39),
        (9.0, 42), (12.0, 42), (13.5, 48), (15.0, 45), (17.5, 44), (20.0, 42),
    ]
    for pos, m in bass_notes:
        add_sig(buf, pos * beat, pluck(m2hz(m), 1.2 * beat, amp=0.22, bright=0.45))

    # Echoing cavern water drips
    for pos, f in [(2.2, 1380), (6.4, 1520), (10.8, 1260), (14.5, 1440), (19.2, 1320), (22.0, 1560)]:
        td = np.linspace(0, 0.14, int(SR * 0.14), endpoint=False)
        drip = np.sin(2 * np.pi * (f + td * 900.0) * td) * np.exp(-td * 28.0) * 0.13
        add_sig(buf, pos * beat, drip)
        add_sig(buf, pos * beat + 0.28, drip * 0.45)
    save_wav("bgm_sewer.wav", buf * 0.90)


def gen_bgm_prologue():
    """Opening CG Overture: Steady rainstorm + solemn minor harp & swelling cello mystery theme."""
    bpm = 76.0
    beat = 60.0 / bpm
    total_beats = 24
    dur = total_beats * beat
    buf = np.zeros(int(SR * dur))

    # Gentle steady autumn rainstorm texture
    buf += low_pass_noise(len(buf), 99, 5) * 0.055

    chords = [
        [38, 45, 50, 53], [34, 41, 46, 50], [31, 38, 43, 46], [33, 40, 45, 49],
        [38, 45, 50, 53], [36, 43, 48, 52],
    ]
    for ci, ch in enumerate(chords):
        t0 = ci * 4 * beat
        add_sig(buf, t0, organ_chord(ch[:3], 4.0 * beat, amp=0.14))
        for step in range(4):
            add_sig(buf, t0 + step * beat, pluck(m2hz(ch[step] + 12), 1.8 * beat, amp=0.15, bright=0.9))
    add_sig(buf, 0.0, bell_chime(m2hz(62), 4.0, amp=0.16))
    add_sig(buf, 12.0 * beat, bell_chime(m2hz(57), 4.0, amp=0.14))
    save_wav("bgm_prologue.wav", buf * 0.90)


def main():
    gen_bgm_port()
    gen_bgm_quarry()
    gen_bgm_city()
    gen_bgm_sewer()
    gen_bgm_prologue()
    print("ALL 5 NEW REGIONAL & PROLOGUE BGM TRACKS SYNTHESIZED!")


if __name__ == "__main__":
    main()
