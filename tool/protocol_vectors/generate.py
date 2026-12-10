"""Generates test/vectors/protocol_v118.json from the project's Python
reference framing script.

The reference script lives in the project documentation, not in this
repository. Pass the directory that contains it:

    python3 -I tool/protocol_vectors/generate.py --reference <dir> \
        --out test/vectors/protocol_v118.json

The vectors prove that the Dart encoder/decoder matches the reference script
byte for byte. They say nothing about how real hardware behaves.
"""
import argparse
import importlib.util
import json
import random
import struct
import sys

SEED = 118


def load_reference(directory):
    spec = importlib.util.spec_from_file_location('reference_proto', f'{directory}/proto.py')
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def hx(b):
    return bytes(b).hex()


def decode(ref, datagrams):
    """Feeds datagrams to the reference reassembler; returns its verdict."""
    r = ref.Reasm()
    last = None
    for d in datagrams:
        last = r.feed(d)
    if not isinstance(last, dict):
        return {'complete': False}
    return {
        'complete': True,
        'ok': last['ok'],
        'function': last['func'],
        'status': last['status'],
        'channel': last['chx'],
        'segment': last['seg'],
        'body': hx(last['body']),
    }


def frame_cases(ref, rng):
    cases = []
    headers = [
        dict(func=27, status=2),
        dict(func=27, status=1),
        dict(func=9, status=1, chx=3, seg=0, link=0, io=1),
        dict(func=10, status=1, chx=0, seg=0, link=0b1111, io=1),
        dict(func=33, status=1, chx=2, seg=8, link=-1, io=0),
        dict(func=52, status=1, chx=1, seg=0, link=0x7FFFFFFF, io=1),
        dict(func=59, status=2, chx=0, seg=5, link=-2147483648, io=0),
        dict(func=255, status=255, chx=255, seg=255, link=0, io=255),
    ]
    # Frame length = body + 13. These sizes hit every split boundary:
    # 437 -> 450 (one datagram announced as two), 887 -> 900 (empty third
    # datagram), 2232 -> full sync image.
    sizes = [0, 1, 4, 8, 13, 100, 436, 437, 438, 886, 887, 888, 1337, 2232]
    i = 0
    for size in sizes:
        for h in headers[: 3 if size > 100 else len(headers)]:
            body = bytes(rng.randrange(256) for _ in range(size))
            kw = {k: v for k, v in h.items() if k not in ('func', 'status')}
            dgs = ref.frames(h['func'], h['status'], body, **kw)
            cases.append({
                'name': f'f{i:03d}_fn{h["func"]}_st{h["status"]}_body{size}',
                'function': h['func'],
                'status': h['status'],
                'channel': h.get('chx', 0),
                'segment': h.get('seg', 0),
                'link': h.get('link', 0),
                'io': h.get('io', 0),
                'body': hx(body),
                'datagrams': [hx(d) for d in dgs],
                'acks': [hx(ref.ack(d[:10])) for d in dgs],
                'decoded': decode(ref, dgs),
            })
            i += 1
    return cases


def corruption_cases(ref, rng):
    """Single-datagram frames with one byte changed; reference verdict kept."""
    out = []
    body = bytes(rng.randrange(256) for _ in range(24))
    good = ref.frames(31, 1, body, chx=1, seg=3, io=1)[0]
    variants = {
        'intact': good,
        'sum_byte_flipped': good[:-1] + bytes([good[-1] ^ 0x01]),
        'low_len_byte_flipped': good[:-2] + bytes([good[-2] ^ 0x01]) + good[-1:],
        # The reference does not check the high length byte.
        'high_len_byte_flipped': good[:-3] + bytes([good[-3] ^ 0x80]) + good[-2:],
        'start_byte_wrong': good[:10] + bytes([0x54]) + good[11:],
        'body_byte_flipped': good[:20] + bytes([good[20] ^ 0xFF]) + good[21:],
        'wrong_magic': bytes([0x04]) + good[1:],
    }
    for name, d in variants.items():
        out.append({'name': name, 'datagrams': [hx(d)], 'decoded': decode(ref, [d])})
    return out


def f32(v):
    return struct.pack('<f', v)


def filter_cases(ref):
    """Single-band filter writes, built from the documented layouts."""
    out = []

    def add(name, fn, ch, io, slot, body, values):
        (d,) = ref.frames(fn, 1, body, chx=ch, seg=slot, io=io)
        out.append({'name': name, 'function': fn, 'channel': ch, 'io': io, 'slot': slot,
                    'values': values, 'datagram': hx(d)})

    for raw in [0, 4, 6, 10, -1, -5, -11]:
        add(f'type_raw{raw}', 30, 0, 0, 0 if raw in (4, -5) else 3, struct.pack('<b', raw), {'rawType': raw})
    for g in [0.0, -3.0, 6.5, -29.9, 15.0, 1.1]:
        add(f'boost_{g}', 31, 1, 1, 2, f32(g), {'gainDb': g})
    for f in [10.0, 63.0, 1000.0, 1234.567, 23999.0]:
        add(f'freq_{f}', 32, 2, 0, 5, f32(f), {'freqHz': f})
    for f, g in [(63.0, -3.0), (125.5, 2.25), (8000.0, -12.0)]:
        add(f'freq_boost_{f}_{g}', 33, 3, 1, 8, f32(f) + f32(g), {'freqHz': f, 'gainDb': g})
    for q in [0.1, 0.707, 1.41, 4.3, 20.0]:
        add(f'q_{q}', 34, 0, 1, 1, f32(q), {'q': q})
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--reference', required=True)
    ap.add_argument('--out', required=True)
    a = ap.parse_args()
    ref = load_reference(a.reference)
    rng = random.Random(SEED)
    doc = {
        'about': 'Generated by tool/protocol_vectors/generate.py from the project '
                 'reference framing script. Do not edit by hand.',
        'seed': SEED,
        'frames': frame_cases(ref, rng),
        'corruption': corruption_cases(ref, rng),
        'filterCommands': filter_cases(ref),
    }
    with open(a.out, 'w') as fh:
        json.dump(doc, fh, indent=1, sort_keys=False)
        fh.write('\n')
    print(f"{len(doc['frames'])} frame, {len(doc['corruption'])} corruption, "
          f"{len(doc['filterCommands'])} filter vectors", file=sys.stderr)


if __name__ == '__main__':
    main()
