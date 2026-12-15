"""Bake bilingual NPC dialogue: python speech.py MODEL_DIR [ru|en].

Use piper_tts, numpy, scipy and soundfile. Each voice needs NAME.onnx and
NAME.onnx.json. Only the resulting Vorbis clips are used in game.
"""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal
from piper_tts import PiperVoice, SynthesisConfig

here = Path(__file__).parent
dest = here.parent / "audio" / "voices"
voices = {"ru": ("denis", "dmitri"), "en": ("lessac", "ryan")}


def master(audio, rate):
    x = signal.sosfilt(signal.butter(2, 75, fs=rate, btype="highpass", output="sos"), audio)
    active = np.flatnonzero(np.abs(x) > .006 * np.max(np.abs(x)))
    x = x[max(0, active[0] - rate // 18):active[-1] + rate // 8]
    rms = np.sqrt(np.mean(x ** 2))
    x = .94 * np.tanh(.18 * x / max(rms, .001))
    fade = np.linspace(0, 1, rate // 125)
    x[:len(fade)] *= fade
    x[-len(fade):] *= fade[::-1]
    return x


def bake(lang):
    lines = (dest / f"{lang}.txt").read_text("utf8").splitlines()
    assert len(lines) == 32
    for k, name in enumerate(voices[lang]):
        voice = PiperVoice.load(str(Path(sys.argv[1]) / (name + ".onnx")))
        for i, text in enumerate(lines):
            calm = 12 <= i <= 18 or i in (26, 27, 28)
            length = 1.6 if i in (0, 1, 20, 21) else 1.02 if calm else .94
            config = SynthesisConfig(length_scale=length, noise_scale=.54, noise_w_scale=.34)
            chunks = list(voice.synthesize(text, config))
            rate = chunks[0].sample_rate
            x = master(np.concatenate([c.audio_float_array for c in chunks]), rate)
            if len(x) < rate * .25:
                x = np.pad(x, (0, rate // 10))
            assert .18 < len(x) / rate < 6, (lang, name, i, len(x) / rate)
            sf.write(dest / f"{lang}_{k}_{i:02}.ogg", x, rate, format="OGG", subtype="VORBIS")
            print(name, i, round(len(x) / rate, 2), flush=True)


for language in sys.argv[2:] or voices:
    bake(language)
