#!/usr/bin/env python3
"""
High-Craft Symphonic JRPG Final Boss Battle Soundtrack Synthesizer (44.1 kHz Stereo)
Inspired by Octopath Traveler's multi-layered orchestral boss battles:
  - bgm_boss_p1.wav : Phase 1 "Bronze Stag of Aldervale" (152 BPM, D minor -> F minor -> A harmonic minor)
                      4 full sections (A Main Theme, B Baroque Counterpoint Assault,
                      C Cathedral Choir & Brass Bridge, D Soaring Double-Lead Climax)
  - bgm_boss_p2.wav : Phase 2 "Solstice Overload / Awakening" (168 BPM, E minor -> G minor -> B Phrygian)
                      Elevated key, double-time war drums, blistering solo violin & brass duet,
                      soaring Gothic choir climax!
"""
import os
import math
import wave
import numpy as np

OUT_DIR = "/Users/li/Desktop/Game1-/assets/audio"
SR = 44100


def m2hz(m: float) -> float:
    return 440.0 * (2.0 ** ((m - 69.0) / 12.0))


def save_stereo_wav(filename: str, stereo: np.ndarray) -> None:
    # Gentle mastering soft-clipper & loudness normalization
    peak = np.max(np.abs(stereo))
    if peak > 1e-6:
        stereo = stereo / max(peak, 1.0) * 0.92
    stereo = np.tanh(stereo * 1.15) * 0.92
    # Micro-fade loop boundaries for click-free seamless looping
    fade = int(SR * 0.012)
    stereo[:fade] *= np.linspace(0.0, 1.0, fade)[:, None]
    stereo[-fade:] *= np.linspace(1.0, 0.0, fade)[:, None]

    pcm = np.clip(stereo * 32767.0, -32768, 32767).astype(np.int16)
    path = os.path.join(OUT_DIR, filename)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    print(f"Saved stereo {filename} ({len(stereo)/SR:.2f}s @ {SR}Hz)")


def add_stereo(buf: np.ndarray, start_sec: float, mono_sig: np.ndarray, pan: float = 0.0) -> None:
    """Mix mono signal into stereo buffer with equal-power panning (-1=L, 0=C, +1=R)."""
    i0 = int(start_sec * SR)
    if i0 < 0 or i0 >= len(buf):
        return
    n = min(len(mono_sig), len(buf) - i0)
    ang = (pan + 1.0) * 0.25 * math.pi
    gl, gr = math.cos(ang), math.sin(ang)
    buf[i0:i0 + n, 0] += mono_sig[:n] * gl
    buf[i0:i0 + n, 1] += mono_sig[:n] * gr


def add_hall_reverb(stereo: np.ndarray, wet: float = 0.22) -> np.ndarray:
    """Clean multi-tap stereo cathedral concert-hall reverb (fast vectorized)."""
    out = stereo.copy()
    taps_l = [(0.029, 0.32), (0.061, 0.24), (0.107, 0.17), (0.163, 0.12), (0.239, 0.08)]
    taps_r = [(0.037, 0.30), (0.073, 0.23), (0.119, 0.16), (0.179, 0.11), (0.263, 0.07)]
    wet_buf = np.zeros_like(stereo)
    n = len(stereo)
    for d_s, g in taps_l:
        k = int(d_s * SR)
        if k < n:
            wet_buf[k:, 0] += stereo[:n - k, 0] * g + stereo[:n - k, 1] * (g * 0.35)
    for d_s, g in taps_r:
        k = int(d_s * SR)
        if k < n:
            wet_buf[k:, 1] += stereo[:n - k, 1] * g + stereo[:n - k, 0] * (g * 0.35)
    # Soft 1-pole warmth low-pass on reverb tail
    kernel = np.ones(7, dtype=np.float32) / 7.0
    wet_buf[:, 0] = np.convolve(wet_buf[:, 0], kernel, mode="same")
    wet_buf[:, 1] = np.convolve(wet_buf[:, 1], kernel, mode="same")
    return out * (1.0 - wet * 0.35) + wet_buf * wet


# =============================================================================
# EXPRESSIVE ORCHESTRAL SYNTHESIS INSTRUMENTS
# =============================================================================
def solo_violin(midi: float, dur: float, amp: float = 0.24, vibrato_hz: float = 5.8) -> np.ndarray:
    n = max(1, int(SR * dur))
    t = np.linspace(0.0, dur, n, endpoint=False)
    f0 = m2hz(midi)
    # Delayed expressive vibrato + slight bow attack scoop
    vib_env = np.clip((t - 0.06) / 0.14, 0.0, 1.0)
    vib = 1.0 + 0.0085 * vib_env * np.sin(2.0 * math.pi * vibrato_hz * t)
    ph = 2.0 * math.pi * np.cumsum(f0 * vib) / SR
    # Rich bowed-string harmonic series (violin brilliance)
    sig = (
        0.48 * np.sin(ph)
        + 0.30 * np.sin(2.0 * ph)
        + 0.22 * np.sin(3.0 * ph)
        + 0.14 * np.sin(4.0 * ph)
        + 0.08 * np.sin(5.0 * ph)
        + 0.05 * np.sin(6.0 * ph)
        + 0.03 * np.sin(7.0 * ph)
    )
    att = np.minimum(1.0, t / 0.022)
    rel = np.minimum(1.0, (dur - t) / min(0.06, dur * 0.35))
    return sig * att * rel * amp


def cello_spiccato(midi: float, dur: float, amp: float = 0.26) -> np.ndarray:
    n = max(1, int(SR * dur))
    t = np.linspace(0.0, dur, n, endpoint=False)
    f0 = m2hz(midi)
    ph = 2.0 * math.pi * f0 * t
    # Punchy detuned low string bite
    sig = (
        0.55 * np.sin(ph)
        + 0.32 * np.sin(2.0 * ph + 0.2)
        + 0.20 * np.sin(3.0 * ph)
        + 0.12 * np.sin(4.0 * ph)
        + 0.18 * np.sin(ph * 1.004)
    )
    env = np.minimum(1.0, t / 0.009) * np.exp(-t * (6.2 / max(0.18, dur)))
    return sig * env * amp


def epic_brass(midi: float, dur: float, amp: float = 0.22) -> np.ndarray:
    n = max(1, int(SR * dur))
    t = np.linspace(0.0, dur, n, endpoint=False)
    f0 = m2hz(midi)
    ph = 2.0 * math.pi * f0 * t
    # Brass swell brightness envelope
    br = np.minimum(1.0, t / 0.075)
    sig = (
        0.52 * np.sin(ph)
        + 0.38 * br * np.sin(2.0 * ph)
        + 0.28 * br * np.sin(3.0 * ph)
        + 0.18 * br * np.sin(4.0 * ph)
        + 0.10 * br * np.sin(5.0 * ph)
        + 0.14 * np.sin(ph * 0.997)
    )
    sig = np.tanh(sig * 1.35) * 0.85
    att = np.minimum(1.0, t / 0.038)
    rel = np.minimum(1.0, (dur - t) / min(0.09, dur * 0.3))
    return sig * att * rel * amp


def gothic_choir(midis: list, dur: float, amp: float = 0.17) -> np.ndarray:
    """Rich multi-voice vowel-like cathedral choir pad (Ah/Oh formant emphasis)."""
    n = max(1, int(SR * dur))
    t = np.linspace(0.0, dur, n, endpoint=False)
    sig = np.zeros(n)
    for idx, m in enumerate(midis):
        f0 = m2hz(m)
        vib = 1.0 + 0.0045 * np.sin(2.0 * math.pi * (4.6 + idx * 0.4) * t)
        ph = 2.0 * math.pi * np.cumsum(f0 * vib) / SR
        # Emphasize harmonics near 650Hz & 1150Hz for resonant 'Ah' choir vocal color
        v = np.zeros(n)
        for h in range(1, 9):
            fh = f0 * h
            w1 = math.exp(-((fh - 680.0) / 260.0) ** 2)
            w2 = math.exp(-((fh - 1220.0) / 340.0) ** 2)
            wt = (0.45 if h == 1 else 0.0) + 0.55 * w1 + 0.38 * w2
            v += wt * np.sin(h * ph)
        sig += v / max(1, len(midis))
    att = np.minimum(1.0, t / min(0.24, dur * 0.3))
    rel = np.minimum(1.0, (dur - t) / min(0.28, dur * 0.35))
    return sig * att * rel * amp


def harpsichord(midi: float, dur: float, amp: float = 0.14) -> np.ndarray:
    n = max(1, int(SR * dur))
    t = np.linspace(0.0, dur, n, endpoint=False)
    f0 = m2hz(midi)
    ph = 2.0 * math.pi * f0 * t
    sig = (
        0.40 * np.sin(ph)
        + 0.34 * np.sin(2.0 * ph) * np.exp(-t * 2.5)
        + 0.24 * np.sin(3.0 * ph) * np.exp(-t * 4.0)
        + 0.16 * np.sin(4.0 * ph) * np.exp(-t * 5.8)
        + 0.10 * np.sin(5.0 * ph) * np.exp(-t * 7.5)
    )
    env = np.minimum(1.0, t / 0.004) * np.exp(-t * 4.5)
    return sig * env * amp


def cathedral_bell(midi: float, dur: float = 2.8, amp: float = 0.18) -> np.ndarray:
    n = max(1, int(SR * dur))
    t = np.linspace(0.0, dur, n, endpoint=False)
    f0 = m2hz(midi)
    sig = (
        0.55 * np.sin(2.0 * math.pi * f0 * t) * np.exp(-t * 1.1)
        + 0.30 * np.sin(2.0 * math.pi * f0 * 2.0 * t) * np.exp(-t * 1.8)
        + 0.18 * np.sin(2.0 * math.pi * f0 * 2.756 * t) * np.exp(-t * 2.6)
        + 0.10 * np.sin(2.0 * math.pi * f0 * 5.404 * t) * np.exp(-t * 4.2)
    )
    return sig * np.minimum(1.0, t / 0.004) * amp


# =============================================================================
# ORCHESTRAL WAR PERCUSSION
# =============================================================================
def timpani_hit(midi: float, amp: float = 0.40) -> np.ndarray:
    dur = 0.42
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, endpoint=False)
    f_base = m2hz(midi)
    f_env = f_base * (1.0 + 0.55 * np.exp(-t * 28.0))
    ph = 2.0 * math.pi * np.cumsum(f_env) / SR
    sig = (0.78 * np.sin(ph) + 0.22 * np.sin(1.5 * ph) * np.exp(-t * 12.0)) * np.exp(-t * 6.8)
    rng = np.random.RandomState(int(midi) + 3)
    sig += rng.randn(n) * np.exp(-t * 45.0) * 0.14
    return sig * amp


def snare_hit(amp: float = 0.22, seed: int = 1) -> np.ndarray:
    dur = 0.16
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, endpoint=False)
    rng = np.random.RandomState(seed)
    body = np.sin(2.0 * math.pi * (195.0 * np.exp(-t * 14.0) + 125.0) * t) * np.exp(-t * 24.0)
    wire = rng.randn(n) * np.exp(-t * 18.0) * 0.65
    return (body * 0.55 + wire) * amp


def cymbal_crash(amp: float = 0.20, dur: float = 1.6) -> np.ndarray:
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, endpoint=False)
    rng = np.random.RandomState(77)
    noise = rng.randn(n)
    # High-pass metallic shimmer via first-difference + metallic inharmonics
    hp = np.diff(noise, prepend=0.0)
    metal = (
        np.sin(2.0 * math.pi * 3140.0 * t)
        + np.sin(2.0 * math.pi * 4720.0 * t)
        + np.sin(2.0 * math.pi * 6890.0 * t)
    ) * 0.12
    env = np.minimum(1.0, t / 0.008) * np.exp(-t * 2.4)
    return (hp * 0.45 + metal) * env * amp


# =============================================================================
# PHASE 1: "BRONZE STAG OF ALDERVALE" (152 BPM, 4-SECTION SYMPHONIC BOSS SUITE)
# =============================================================================
def build_boss_phase1():
    bpm = 152.0
    beat = 60.0 / bpm
    # 32 bars (128 beats -> ~50.5 seconds of non-stop intricate progression!)
    total_beats = 128
    dur = total_beats * beat
    buf = np.zeros((int(SR * dur), 2), dtype=np.float32)

    # 32-bar harmonic journey:
    # Bars 0-7  (Section A - Heroic Tragic Main Theme in D minor): Dm -> Bb -> C -> Am -> Bb -> Gm -> A7 -> Dm
    # Bars 8-15 (Section B - Baroque Counterpoint & Spiccato Assault): Dm -> F -> Gm -> A7 -> Bb -> C -> Dm -> A7
    # Bars 16-23 (Section C - Modulated Cathedral Choir Bridge in F minor!): Fm -> Db -> Eb -> C7 -> Db -> Bbm -> C7 -> A7 (pivot!)
    # Bars 24-31 (Section D - Soaring Climax Double-Lead in D minor): Dm -> Bb -> Gm -> A7 -> Bb -> C -> Dm -> A7
    prog = [
        # Section A
        (38, [50, 57, 62, 65]), (34, [46, 53, 58, 62]), (36, [48, 55, 60, 64]), (33, [45, 52, 57, 60]),
        (34, [46, 53, 58, 62]), (31, [43, 50, 55, 58]), (33, [45, 52, 57, 61]), (38, [50, 57, 62, 65]),
        # Section B
        (38, [50, 57, 62, 65]), (41, [53, 60, 65, 69]), (43, [55, 62, 67, 70]), (33, [45, 52, 57, 61]),
        (34, [46, 53, 58, 62]), (36, [48, 55, 60, 64]), (38, [50, 57, 62, 65]), (33, [45, 52, 57, 61]),
        # Section C (Dramatic Key Modulation to F minor -> Pivot back via A7!)
        (41, [53, 60, 65, 68]), (37, [49, 56, 61, 65]), (39, [51, 58, 63, 67]), (36, [48, 55, 60, 64]),
        (37, [49, 56, 61, 65]), (34, [46, 53, 58, 61]), (36, [48, 55, 60, 64]), (33, [45, 52, 57, 61]),
        # Section D (Climax Reprise!)
        (38, [50, 57, 62, 65]), (34, [46, 53, 58, 62]), (31, [43, 50, 55, 58]), (33, [45, 52, 57, 61]),
        (34, [46, 53, 58, 62]), (36, [48, 55, 60, 64]), (38, [50, 57, 62, 65]), (33, [45, 52, 57, 61]),
    ]

    for bar_i, (root, ch) in enumerate(prog):
        b0 = bar_i * 4.0
        sec = bar_i // 8  # 0=A, 1=B, 2=C, 3=D

        # 1. Driving 16th-note galloping cello/bass spiccato ostinato!
        gallop = [0.0, 0.5, 0.75, 1.0, 1.5, 1.75, 2.0, 2.5, 2.75, 3.0, 3.25, 3.5, 3.75]
        for g_idx, g_off in enumerate(gallop):
            note = root if g_idx % 3 != 2 else root + 7
            if sec == 1 and g_idx in (4, 10):
                note = ch[1]
            add_stereo(buf, (b0 + g_off) * beat, cello_spiccato(note, 0.24 * beat, amp=0.28 if g_idx % 3 == 0 else 0.19), pan=-0.12)

        # 2. Rapid Baroque Harpsichord 16th-note counterpoint arpeggio (Sections A, B, D)
        if sec != 2:
            arp = [0, 1, 2, 3, 2, 1, 3, 2, 0, 2, 3, 1, 2, 3, 2, 1]
            for s_i, idx in enumerate(arp):
                add_stereo(buf, (b0 + s_i * 0.25) * beat, harpsichord(ch[idx] + 12, 0.35 * beat, amp=0.11 if sec == 0 else 0.14), pan=0.38)

        # 3. Gothic Choir & Low Brass Sustain (Heavy in Section C & D!)
        if sec in (2, 3):
            add_stereo(buf, b0 * beat, gothic_choir([n + 12 for n in ch], 3.9 * beat, amp=0.22 if sec == 2 else 0.26), pan=0.0)
        elif bar_i % 2 == 0:
            add_stereo(buf, b0 * beat, gothic_choir(ch[:3], 3.8 * beat, amp=0.11), pan=0.0)

        # 4. Heroic Brass Power Chords & Syncopated Stabs
        if sec in (0, 2, 3):
            for st_off, st_dur in [(0.0, 1.4), (1.5, 0.9), (2.5, 1.3)]:
                add_stereo(buf, (b0 + st_off) * beat, epic_brass(root + 12, st_dur * beat, amp=0.16), pan=0.24)
                add_stereo(buf, (b0 + st_off) * beat, epic_brass(ch[2], st_dur * beat, amp=0.13), pan=-0.24)

        # 5. Orchestral War Percussion (Timpani + Military Snare + Section Cymbal Crashes + Bells!)
        add_stereo(buf, b0 * beat, timpani_hit(root, amp=0.42), pan=-0.15)
        add_stereo(buf, (b0 + 1.5) * beat, timpani_hit(root + 7, amp=0.30), pan=0.15)
        add_stereo(buf, (b0 + 2.5) * beat, timpani_hit(root, amp=0.35), pan=-0.10)
        if bar_i % 4 == 3:
            # Thrilling 16th-note timpani + snare turnaround fill into next phrase!
            for f_i in range(4):
                add_stereo(buf, (b0 + 3.0 + f_i * 0.25) * beat, timpani_hit(root + (0 if f_i < 2 else 7), amp=0.24 + f_i * 0.04), pan=0.0)
                add_stereo(buf, (b0 + 3.0 + f_i * 0.25) * beat, snare_hit(amp=0.18 + f_i * 0.03, seed=bar_i * 10 + f_i), pan=0.18)
        else:
            for sn_off in [1.0, 2.0, 3.0, 3.5]:
                add_stereo(buf, (b0 + sn_off) * beat, snare_hit(amp=0.20 if sn_off in (1.0, 3.0) else 0.13, seed=int(b0 + sn_off * 7)), pan=0.18)

        if bar_i in (0, 8, 16, 24):
            add_stereo(buf, b0 * beat, cymbal_crash(amp=0.24), pan=0.28)
            add_stereo(buf, b0 * beat, cathedral_bell(root + 24, dur=3.2, amp=0.20), pan=-0.30)

    # 6. INTRICATE VIRTUOSIC SOLO VIOLIN & BRASS LEAD MELODIES ACROSS ALL 4 SECTIONS!
    lead_notes = [
        # Section A (Beats 0..32): Passionate Octopath-style D minor heroic-tragic theme
        (0.0, 74, 1.5), (1.5, 76, 0.5), (2.0, 77, 1.0), (3.0, 81, 1.0),
        (4.0, 79, 1.5), (5.5, 77, 0.5), (6.0, 74, 2.0),
        (8.0, 76, 1.0), (9.0, 79, 1.0), (10.0, 81, 1.5), (11.5, 79, 0.5),
        (12.0, 76, 2.5), (14.5, 74, 0.5), (15.0, 76, 1.0),
        (16.0, 77, 1.5), (17.5, 79, 0.5), (18.0, 82, 1.5), (19.5, 81, 0.5),
        (20.0, 79, 1.0), (21.0, 77, 1.0), (22.0, 76, 1.0), (23.0, 74, 1.0),
        (24.0, 73, 1.5), (25.5, 76, 0.5), (26.0, 79, 1.0), (27.0, 81, 1.0),
        (28.0, 74, 3.5),

        # Section B (Beats 32..64): Fiery 8th/16th Baroque Violin Assault!
        (32.0, 86, 0.5), (32.5, 84, 0.5), (33.0, 82, 0.5), (33.5, 81, 0.5), (34.0, 79, 0.5), (34.5, 81, 0.5), (35.0, 82, 1.0),
        (36.0, 81, 0.5), (36.5, 79, 0.5), (37.0, 77, 0.5), (37.5, 76, 0.5), (38.0, 77, 1.0), (39.0, 81, 1.0),
        (40.0, 82, 0.5), (40.5, 81, 0.5), (41.0, 79, 0.5), (41.5, 77, 0.5), (42.0, 79, 0.5), (42.5, 82, 0.5), (43.0, 86, 1.0),
        (44.0, 85, 1.5), (45.5, 81, 0.5), (46.0, 79, 1.0), (47.0, 76, 1.0),
        (48.0, 77, 0.5), (48.5, 79, 0.5), (49.0, 81, 0.5), (49.5, 82, 0.5), (50.0, 86, 1.5), (51.5, 84, 0.5),
        (52.0, 84, 1.0), (53.0, 82, 0.5), (53.5, 81, 0.5), (54.0, 79, 1.5), (55.5, 76, 0.5),
        (56.0, 74, 1.0), (57.0, 77, 0.5), (57.5, 81, 0.5), (58.0, 86, 1.5), (59.5, 85, 0.5),
        (60.0, 85, 2.0), (62.0, 81, 1.0), (63.0, 79, 1.0),

        # Section C (Beats 64..96): Dramatic Key Shift to F minor — Soaring Brass + Violin Answer!
        (64.0, 77, 2.0), (66.0, 80, 1.0), (67.0, 84, 1.0),
        (68.0, 82, 1.5), (69.5, 80, 0.5), (70.0, 77, 2.0),
        (72.0, 79, 1.5), (73.5, 80, 0.5), (74.0, 82, 1.0), (75.0, 84, 1.0),
        (76.0, 79, 3.0), (79.0, 76, 1.0),
        (80.0, 85, 1.5), (81.5, 84, 0.5), (82.0, 82, 1.0), (83.0, 80, 1.0),
        (84.0, 82, 2.0), (86.0, 77, 2.0),
        (88.0, 79, 1.5), (89.5, 82, 0.5), (90.0, 84, 1.5), (91.5, 85, 0.5),
        (92.0, 85, 2.0), (94.0, 81, 2.0),

        # Section D (Beats 96..128): Climax Octave-Doubled Violin + Heroic Horn Reprise!
        (96.0, 86, 1.5), (97.5, 88, 0.5), (98.0, 89, 1.5), (99.5, 88, 0.5),
        (100.0, 86, 1.5), (101.5, 82, 0.5), (102.0, 81, 2.0),
        (104.0, 82, 1.0), (105.0, 86, 1.0), (106.0, 89, 1.5), (107.5, 88, 0.5),
        (108.0, 85, 2.5), (110.5, 81, 0.5), (111.0, 85, 1.0),
        (112.0, 86, 1.5), (113.5, 89, 0.5), (114.0, 91, 1.5), (115.5, 89, 0.5),
        (116.0, 88, 1.0), (117.0, 86, 1.0), (118.0, 84, 1.0), (119.0, 82, 1.0),
        (120.0, 81, 1.5), (121.5, 86, 0.5), (122.0, 89, 1.0), (123.0, 88, 1.0),
        (124.0, 85, 2.0), (126.0, 81, 1.0), (127.0, 79, 1.0),
    ]
    for pos, m, blen in lead_notes:
        add_stereo(buf, pos * beat, solo_violin(m, blen * beat, amp=0.24), pan=-0.26)
        if pos >= 64.0:
            # Double melody an octave lower with Heroic Brass in Sections C & D!
            add_stereo(buf, pos * beat, epic_brass(m - 12, blen * beat, amp=0.17), pan=0.22)

    buf = add_hall_reverb(buf, wet=0.22)
    save_stereo_wav("bgm_boss_p1.wav", buf)


# =============================================================================
# PHASE 2: "SOLSTICE OVERLOAD / AWAKENING" (168 BPM, E MINOR -> G MINOR INFERNO)
# =============================================================================
def build_boss_phase2():
    bpm = 168.0
    beat = 60.0 / bpm
    total_beats = 128  # 32 blistering bars (~45.7s seamless loop!)
    dur = total_beats * beat
    buf = np.zeros((int(SR * dur), 2), dtype=np.float32)

    # Shifted UP a whole tone to E minor -> G minor -> B Phrygian Dominant inferno!
    prog = [
        # Section A (E minor relentless assault)
        (40, [52, 59, 64, 67]), (36, [48, 55, 60, 64]), (38, [50, 57, 62, 66]), (35, [47, 54, 59, 63]),
        (36, [48, 55, 60, 64]), (33, [45, 52, 57, 60]), (35, [47, 54, 59, 63]), (40, [52, 59, 64, 67]),
        # Section B (Syncopated Gothic Organ + Violin Shred)
        (40, [52, 59, 64, 67]), (43, [55, 62, 67, 71]), (33, [45, 52, 57, 60]), (35, [47, 54, 59, 63]),
        (36, [48, 55, 60, 64]), (38, [50, 57, 62, 66]), (40, [52, 59, 64, 67]), (35, [47, 54, 59, 63]),
        # Section C (Dramatic G minor Cathedral Choir Peak!)
        (43, [55, 62, 67, 70]), (39, [51, 58, 63, 67]), (41, [53, 60, 65, 69]), (38, [50, 57, 62, 66]),
        (39, [51, 58, 63, 67]), (36, [48, 55, 60, 63]), (38, [50, 57, 62, 66]), (35, [47, 54, 59, 63]),
        # Section D (Final E minor Ascension!)
        (40, [52, 59, 64, 67]), (36, [48, 55, 60, 64]), (33, [45, 52, 57, 60]), (35, [47, 54, 59, 63]),
        (36, [48, 55, 60, 64]), (38, [50, 57, 62, 66]), (40, [52, 59, 64, 67]), (35, [47, 54, 59, 63]),
    ]

    for bar_i, (root, ch) in enumerate(prog):
        b0 = bar_i * 4.0
        # Non-stop 16th-note double-time cello/bass storm!
        for step in range(16):
            note = root if step % 4 != 3 else (root + 12 if step % 8 == 7 else root + 7)
            add_stereo(buf, (b0 + step * 0.25) * beat, cello_spiccato(note, 0.20 * beat, amp=0.28 if step % 4 == 0 else 0.20), pan=-0.15)
            # Rapid harpsichord storm in upper register
            add_stereo(buf, (b0 + step * 0.25) * beat, harpsichord(ch[step % 4] + 12, 0.28 * beat, amp=0.13), pan=0.40)

        # Full Gothic Choir chanting on EVERY bar!
        add_stereo(buf, b0 * beat, gothic_choir([n + 12 for n in ch], 3.85 * beat, amp=0.25), pan=0.0)

        # Fierce Brass fanfare accents
        for st_off, st_dur in [(0.0, 0.9), (1.0, 0.45), (1.5, 0.9), (2.5, 1.3)]:
            add_stereo(buf, (b0 + st_off) * beat, epic_brass(root + 12, st_dur * beat, amp=0.17), pan=0.28)
            add_stereo(buf, (b0 + st_off) * beat, epic_brass(ch[3], st_dur * beat, amp=0.14), pan=-0.28)

        # Blistering double-time war percussion
        for k in [0.0, 0.5, 1.5, 2.0, 2.5, 3.5]:
            add_stereo(buf, (b0 + k) * beat, timpani_hit(root if k in (0.0, 2.0) else root + 7, amp=0.38 if k in (0.0, 2.0) else 0.26), pan=-0.12 if k < 2.0 else 0.12)
        for s_off in [1.0, 2.0, 3.0, 3.25, 3.5, 3.75]:
            if bar_i % 2 == 1 or s_off in (1.0, 3.0, 3.5):
                add_stereo(buf, (b0 + s_off) * beat, snare_hit(amp=0.22 if s_off in (1.0, 3.0) else 0.15, seed=bar_i * 17 + int(s_off * 4)), pan=0.20)
        if bar_i % 4 == 0:
            add_stereo(buf, b0 * beat, cymbal_crash(amp=0.25), pan=-0.30)
            add_stereo(buf, b0 * beat, cathedral_bell(root + 24, dur=3.0, amp=0.22), pan=0.30)

    # Transposed +2 semitones AND intensified with rapid virtuosic ornaments & brass counter-theme!
    lead_p2 = [
        # Section A
        (0.0, 76, 1.0), (1.0, 79, 0.5), (1.5, 81, 0.5), (2.0, 83, 1.0), (3.0, 88, 1.0),
        (4.0, 86, 1.0), (5.0, 84, 0.5), (5.5, 83, 0.5), (6.0, 79, 2.0),
        (8.0, 81, 1.0), (9.0, 83, 0.5), (9.5, 84, 0.5), (10.0, 86, 1.5), (11.5, 83, 0.5),
        (12.0, 87, 2.0), (14.0, 83, 1.0), (15.0, 86, 1.0),
        (16.0, 88, 1.5), (17.5, 86, 0.5), (18.0, 84, 1.0), (19.0, 83, 1.0),
        (20.0, 81, 1.5), (21.5, 79, 0.5), (22.0, 81, 1.0), (23.0, 83, 1.0),
        (24.0, 87, 1.5), (25.5, 88, 0.5), (26.0, 90, 1.0), (27.0, 87, 1.0),
        (28.0, 88, 3.5),

        # Section B (Blistering 16th-note Violin Duel!)
        (32.0, 88, 0.5), (32.5, 86, 0.5), (33.0, 84, 0.5), (33.5, 83, 0.5), (34.0, 81, 0.5), (34.5, 83, 0.5), (35.0, 84, 0.5), (35.5, 86, 0.5),
        (36.0, 88, 1.0), (37.0, 91, 1.0), (38.0, 90, 1.0), (39.0, 86, 1.0),
        (40.0, 84, 0.5), (40.5, 83, 0.5), (41.0, 81, 0.5), (41.5, 79, 0.5), (42.0, 81, 0.5), (42.5, 84, 0.5), (43.0, 88, 1.0),
        (44.0, 87, 1.5), (45.5, 83, 0.5), (46.0, 81, 1.0), (47.0, 78, 1.0),
        (48.0, 79, 0.5), (48.5, 81, 0.5), (49.0, 83, 0.5), (49.5, 84, 0.5), (50.0, 88, 1.5), (51.5, 86, 0.5),
        (52.0, 86, 1.0), (53.0, 84, 0.5), (53.5, 83, 0.5), (54.0, 81, 1.5), (55.5, 79, 0.5),
        (56.0, 76, 1.0), (57.0, 79, 0.5), (57.5, 83, 0.5), (58.0, 88, 1.5), (59.5, 87, 0.5),
        (60.0, 87, 2.0), (62.0, 83, 1.0), (63.0, 81, 1.0),

        # Section C (G minor Tragic-Heroic Choir Climax!)
        (64.0, 79, 1.5), (65.5, 81, 0.5), (66.0, 82, 1.0), (67.0, 86, 1.0),
        (68.0, 84, 1.5), (69.5, 82, 0.5), (70.0, 79, 2.0),
        (72.0, 81, 1.5), (73.5, 82, 0.5), (74.0, 84, 1.0), (75.0, 86, 1.0),
        (76.0, 81, 2.5), (78.5, 78, 0.5), (79.0, 81, 1.0),
        (80.0, 87, 1.5), (81.5, 86, 0.5), (82.0, 84, 1.0), (83.0, 82, 1.0),
        (84.0, 84, 2.0), (86.0, 79, 2.0),
        (88.0, 81, 1.5), (89.5, 84, 0.5), (90.0, 86, 1.5), (91.5, 87, 0.5),
        (92.0, 87, 2.0), (94.0, 83, 2.0),

        # Section D (Final Ascension!)
        (96.0, 88, 1.5), (97.5, 90, 0.5), (98.0, 91, 1.5), (99.5, 90, 0.5),
        (100.0, 88, 1.5), (101.5, 84, 0.5), (102.0, 83, 2.0),
        (104.0, 84, 1.0), (105.0, 88, 1.0), (106.0, 91, 1.5), (107.5, 90, 0.5),
        (108.0, 87, 2.5), (110.5, 83, 0.5), (111.0, 87, 1.0),
        (112.0, 88, 1.5), (113.5, 91, 0.5), (114.0, 93, 1.5), (115.5, 91, 0.5),
        (116.0, 90, 1.0), (117.0, 88, 1.0), (118.0, 86, 1.0), (119.0, 84, 1.0),
        (120.0, 83, 1.5), (121.5, 88, 0.5), (122.0, 91, 1.0), (123.0, 90, 1.0),
        (124.0, 87, 2.0), (126.0, 83, 1.0), (127.0, 81, 1.0),
    ]
    for pos, m, blen in lead_p2:
        add_stereo(buf, pos * beat, solo_violin(m, blen * beat, amp=0.25, vibrato_hz=6.4), pan=-0.28)
        add_stereo(buf, pos * beat, epic_brass(m - 12, blen * beat, amp=0.18), pan=0.25)

    buf = add_hall_reverb(buf, wet=0.24)
    save_stereo_wav("bgm_boss_p2.wav", buf)


def main():
    build_boss_phase1()
    build_boss_phase2()
    print("COMPOSED BOTH SYMPHONIC STEREO FINAL BOSS TRACKS (P1 + P2 AWAKENING)!")


if __name__ == "__main__":
    main()
