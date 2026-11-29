#!/usr/bin/env python3
"""Проверка звуков игры: длина, пик, громкость момента (LUFS по BS.1770, как --lufs у earshot),
щелчки на концах (первые/последние сэмплы и скачок за 1 мс), тишина в хвосте.

    tools/earshot/.venv/bin/python sfx/recipes/check_sfx.py sfx/claw.wav sfx/hurt.wav ...
    tools/earshot/.venv/bin/python sfx/recipes/check_sfx.py --fix sfx/*.wav   обрезать тишину и сгладить концы

--fix: срезает хвост тише -60 дБ от пика (оставляет 20 мс), делает fade-in 2 мс и fade-out 10 мс, пишет 24 бит.
"""
import sys
import numpy as np
import soundfile as sf


def db(v):
    return 20 * np.log10(max(float(v), 1e-9))


def _biquads(sr):
    """K-фильтр BS.1770 (полка +4 дБ над ~1,7 кГц и срез ниже ~38 Гц) для частоты sr."""
    G, Q, fc = 3.99984385397, 0.7071752369554193, 1681.9744509555319
    A, w0 = 10 ** (G / 40), 2 * np.pi * fc / sr
    al, c = np.sin(w0) / (2 * Q), np.cos(w0)
    shelf = ([A * ((A + 1) + (A - 1) * c + 2 * np.sqrt(A) * al), -2 * A * ((A - 1) + (A + 1) * c),
              A * ((A + 1) + (A - 1) * c - 2 * np.sqrt(A) * al)],
             [(A + 1) - (A - 1) * c + 2 * np.sqrt(A) * al, 2 * ((A - 1) - (A + 1) * c),
              (A + 1) - (A - 1) * c - 2 * np.sqrt(A) * al])
    Q, fc = 0.5003270373253953, 38.13547087613982
    w0 = 2 * np.pi * fc / sr
    al, c = np.sin(w0) / (2 * Q), np.cos(w0)
    hp = ([(1 + c) / 2, -(1 + c), (1 + c) / 2], [1 + al, -2 * c, 1 - al])
    return [shelf, hp]


def momentary_max(x, sr, win=0.4):
    """Громкость момента по BS.1770 (K-фильтр, окно 400 мс, шаг 10 мс), максимум за звук, LUFS.
    Короткий звук дополняется тишиной до окна."""
    from scipy.signal import lfilter
    y = x.copy()
    for b, a in _biquads(sr):
        y = lfilter(b, a, y, axis=0)
    w = int(sr * win)
    if len(y) < w:
        y = np.vstack([y, np.zeros((w - len(y), y.shape[1]))])
    p = (y ** 2).sum(1)
    c = np.cumsum(np.concatenate([[0], p]))
    ms = (c[w:] - c[:-w]) / w
    return -0.691 + 10 * np.log10(max(ms.max(), 1e-12))


def fix(path):
    x, sr = sf.read(path, always_2d=True)
    a = np.abs(x).max(1)
    thr = a.max() * 10 ** (-60 / 20)
    idx = np.nonzero(a > thr)[0]
    end = min(len(x), idx[-1] + int(sr * 0.02)) if len(idx) else len(x)
    start = max(0, idx[0] - int(sr * 0.002)) if len(idx) else 0
    x = x[start:end].copy()
    fi, fo = int(sr * 0.002), int(sr * 0.01)
    x[:fi] *= np.linspace(0, 1, fi)[:, None]
    x[-fo:] *= np.linspace(1, 0, fo)[:, None] ** 2
    sf.write(path, x, sr, subtype="PCM_24")


def check(path):
    x, sr = sf.read(path, always_2d=True)
    m = x.mean(1)
    dur = len(x) / sr
    peak = db(np.abs(x).max())
    mom = momentary_max(x, sr)
    k = int(sr * 0.001)
    head = db(np.abs(x[:k]).max())
    tail = db(np.abs(x[-k:]).max())
    first, last = db(np.abs(x[0]).max()), db(np.abs(x[-1]).max())
    flags = []
    if not 0.2 <= dur <= 1.5:
        flags.append("длина")
    if peak > -0.5:
        flags.append("пик")
    if first > -50 or last > -50:
        flags.append("щелчок на конце")
    name = path.split("/")[-1]
    print(f"{name:14s} {dur:5.2f} с  пик {peak:6.1f} дБFS  громк. {mom:6.1f} LUFS  начало {head:6.1f}  конец {tail:6.1f}  "
          f"{x.shape[1]}к {sr} Гц  {'; '.join(flags) or 'ок'}")
    return mom


if __name__ == "__main__":
    args = sys.argv[1:]
    do_fix = "--fix" in args
    files = [a for a in args if a != "--fix"]
    if do_fix:
        for f in files:
            fix(f)
    moms = [check(f) for f in files]
    if moms:
        print(f"разброс громкости: {max(moms) - min(moms):.1f} дБ")
