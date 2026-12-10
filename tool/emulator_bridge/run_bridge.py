#!/usr/bin/env python3
"""Expose one or more emulated v118 amplifiers on real UDP sockets.

This is a thin adapter around an EXTERNAL, locally installed amplifier
emulator. The emulator, the firmware image it executes and its boot snapshot
are NOT part of this repository and must never be committed. This script only
imports the emulator's Python modules from a directory you point it at.

Each emulated amp gets its own loopback address (127.0.0.2, 127.0.0.3, ...)
and listens on the regular device port 45455, so the controller engine sees
the same topology as on a real network: one IP per device, same port.
On Linux every 127.x.y.z address works out of the box. On macOS, add aliases
first, e.g. `sudo ifconfig lo0 alias 127.0.0.2 up`.

Environment (all optional, command-line flags win):
  OPEN_DSP_EMULATOR_DIR       emulator directory (default /tmp/emu)
  OPEN_DSP_EMULATOR_FIRMWARE  firmware image the emulator should execute;
                              forwarded to the emulator's own CRV_FW variable
  OPEN_DSP_EMULATOR_SNAPSHOT  boot snapshot (default <dir>/boot.snap)

Prints one line "READY <ip>:<port> ..." to stdout once all amps listen.

What this proves and what not: tests against this bridge exercise our engine
against the emulated firmware's protocol handling. The emulator models the
network chip, EEPROM and DSP writes in software; it is not real hardware.
"""
import argparse
import os
import pickle
import random
import select
import socket
import sys
import time

DEVICE_PORT = 45455


def parse_args():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('--emulator-dir', default=os.environ.get('OPEN_DSP_EMULATOR_DIR', '/tmp/emu'))
    p.add_argument('--firmware', default=os.environ.get('OPEN_DSP_EMULATOR_FIRMWARE'))
    p.add_argument('--snapshot', default=os.environ.get('OPEN_DSP_EMULATOR_SNAPSHOT'))
    p.add_argument('--amps', type=int, default=1, help='number of emulated amps')
    p.add_argument('--first-ip', default='127.0.0.2', help='loopback address of the first amp')
    p.add_argument('--port', type=int, default=DEVICE_PORT)
    p.add_argument('--loss', type=float, default=0.0, help='drop probability per datagram and direction')
    p.add_argument('--seed', type=int, default=1)
    p.add_argument('--chunks', type=int, default=1, help='emulator chunks per amp per scheduling round')
    return p.parse_args()


def ip_plus(ip, n):
    a = [int(x) for x in ip.split('.')]
    a[3] += n
    if a[3] > 254:
        raise SystemExit('too many amps for --first-ip')
    return '.'.join(map(str, a))


class EmulatedAmp:
    """One emulated amp + its UDP socket. Lossy in both directions if asked."""

    def __init__(self, harness, snapshot, ip, port, rng, loss):
        self.amp = harness.Amp(snap=snapshot)
        self.ip = ip
        self.rng = rng
        self.loss = loss
        self.peer = None
        self.sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.sock.bind((ip, port))
        self.sock.setblocking(False)
        self.stats = dict(rx=0, tx=0, rx_dropped=0, tx_dropped=0)

    def _drop(self):
        return self.loss > 0 and self.rng.random() < self.loss

    def step(self, chunks):
        # Host -> amp
        while True:
            try:
                data, addr = self.sock.recvfrom(4096)
            except BlockingIOError:
                break
            self.peer = addr
            if self._drop():
                self.stats['rx_dropped'] += 1
                continue
            self.stats['rx'] += 1
            self.amp.b.send(data)
        # Run firmware. The emulator's own bridge answers DHCP and queues
        # every other datagram the amp sends in b.rx.
        self.amp.f.loop(chunks, bridge=self.amp.b)
        out, self.amp.b.rx = self.amp.b.rx, []
        for _dip, _dport, _sport, data in out:
            if self.peer is None:
                continue
            if self._drop():
                self.stats['tx_dropped'] += 1
                continue
            self.stats['tx'] += 1
            self.sock.sendto(data, self.peer)


def main():
    args = parse_args()
    emu_dir = os.path.abspath(args.emulator_dir)
    if not os.path.isfile(os.path.join(emu_dir, 'harness.py')):
        raise SystemExit(f'emulator not found in {emu_dir} (set OPEN_DSP_EMULATOR_DIR)')
    if args.firmware:
        os.environ['CRV_FW'] = os.path.abspath(args.firmware)  # emulator's own variable
    snap_path = args.snapshot or os.path.join(emu_dir, 'boot.snap')
    sys.path.insert(0, emu_dir)
    import harness  # noqa: E402  (external emulator module)

    with open(snap_path, 'rb') as f:
        snapshot = pickle.load(f)  # local emulator file, trusted by the operator
    rng = random.Random(args.seed)
    amps = [
        EmulatedAmp(harness, snapshot, ip_plus(args.first_ip, i), args.port, rng, args.loss)
        for i in range(args.amps)
    ]
    for a in amps:
        a.amp.run(20)  # settle after restore, as the emulator's own smoke test does
        a.amp.b.rx.clear()
        a.amp.inbox.clear()
    print('READY ' + ' '.join(f'{a.ip}:{args.port}' for a in amps), flush=True)

    socks = [a.sock for a in amps]
    last_report = time.monotonic()
    try:
        while True:
            for a in amps:
                a.step(args.chunks)
            # Yield briefly so an idle bridge does not spin a whole core.
            select.select(socks, [], [], 0.0005)
            if time.monotonic() - last_report > 10:
                last_report = time.monotonic()
                print('STATS ' + ' '.join(f'{a.ip}={a.stats}' for a in amps), file=sys.stderr, flush=True)
    except KeyboardInterrupt:
        pass


if __name__ == '__main__':
    main()
