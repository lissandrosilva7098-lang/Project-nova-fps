"""Render the original NOVA Argyre and Limiar ambient scores. Needs NumPy and ffmpeg."""
from pathlib import Path
import subprocess
import sys
import wave
from tempfile import TemporaryDirectory

import numpy as np


def compose(limiar: bool) -> np.ndarray:
    sr = 44100
    bar = 8 if limiar else 6
    seconds = 8 * bar
    length = sr * seconds
    out = np.zeros((length, 2), dtype=np.float32)
    # D suspended/add9, B-flat maj7, G minor add9 and A suspended. Slow
    # overlap, rounded attacks, stereo detuning and sparse bell harmonics.
    progression = [(38, 50, 57, 64, 69), (34, 50, 57, 60, 65),
                   (43, 50, 58, 62, 69), (33, 48, 55, 62, 67)]
    melody = [None, 69, 72, 76, 70, None, 74, 69, None, 65, 67, 72, 69, 62, None, 64]

    if limiar:
        # Open Fmaj9 and its mellow E-minor color over a warmer arpeggio.
        progression = [(41, 53, 60, 64, 69), (40, 55, 59, 62, 67),
                       (38, 53, 57, 60, 64), (36, 55, 62, 65, 69)]
        melody = [72, 76, 81, 79, 74, 71, 67, 71, 72, 76, 77, 81, 79, 74, 72, 65]

    def note(midi: int, onset: float, duration: float, gain: float, pan: float, bell: bool, phase: float) -> None:
        t = np.arange(int(sr * duration)) / sr
        hz = 440 * 2 ** ((midi - 69) / 12)
        if bell:
            env = (1 - np.exp(-t * 18)) * np.exp(-t * 0.91) * np.clip((duration - t) / 0.65, 0, 1)
        else:
            env = np.sin(np.pi * t / duration) ** 1.7
            env *= 0.81 + 0.19 * np.sin(t * (0.63 + 0.003 * midi) + phase)
        ix = (int(onset * sr) + np.arange(t.size)) % length
        for ch, detune in enumerate((-0.0017, 0.0014)):
            theta = 2 * np.pi * hz * (1 + detune) * t + phase
            sound = np.sin(theta)
            if bell:
                sound += 0.22 * np.sin(2.002 * theta) * np.exp(-1.27 * t)
                sound += 0.10 * np.sin(3.015 * theta) * np.exp(-2.2 * t)
            else:
                sound += (0.12 if limiar else 0.21) * np.sin(theta * 2 + 0.94 * np.sin(t * 0.43 + phase))
                sound += 0.07 * np.sin(theta * 3)
            stereo_gain = np.sqrt((1 + (2 * ch - 1) * pan) * 0.5)
            out[ix, ch] += (sound * env * gain * stereo_gain).astype(np.float32)

    for index in range(8):
        for i, midi in enumerate(progression[index // 2]):
            note(midi, index * bar - 2.0 + 0.15 * i, bar + 4.0,
                 (0.21, 0.15, 0.095, 0.075, 0.055)[i], (i - 2) * 0.22, False, 0.9 * i)
    for i, midi in enumerate(melody):
        if midi is not None:
            note(midi, 0.5 * bar * i + 0.18, 4, 0.15 if limiar else 0.10, 0.42 * (-1) ** i, True, 0.2)
            if limiar:
                note(midi - 12, 0.5 * bar * i + 1.53, 3.15, 0.045, 0.30 * (-1) ** (i + 1), True, 0.2)

    source = out.copy()
    for delay, gain in [(0.22, 0.10), (0.43, 0.08), (0.79, 0.06), (1.27, 0.045)]:
        out += gain * np.roll(source[:, ::-1], int(delay * sr), axis=0)
    return np.rint(out * (32767 * 0.61 / np.max(np.abs(out)))).astype("<i2")


if __name__ == "__main__":
    output = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/audio/music/argyre/red_horizon.ogg")
    output.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory() as directory:
        pcm = Path(directory) / "red_horizon.wav"
        with wave.open(str(pcm), "wb") as wav:
            wav.setparams((2, 2, 44100, 0, "NONE", "not compressed"))
            wav.writeframes(compose(output.stem == "limiar_lights").tobytes())
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(pcm),
                        "-c:a", "libvorbis", "-q:a", "4", str(output)], check=True)
