#!/usr/bin/env python3
"""Expose one or more emulated platform-106 (v119) amplifiers on UDP sockets.

Like run_bridge.py (v118), this is a thin adapter around an EXTERNAL, locally
installed emulator. The emulator, the firmware image it executes and anything
it writes are NOT part of this repository and must never be committed. This
script only imports the emulator's Python modules from the directory you
point it at (its `roundtrip/` folder with `net.py`).

Differences to the v118 bridge, because the v119 emulator works differently:

* The v119 emulator runs the firmware's network handler once per received
  datagram (no free-running main loop). The bridge therefore hands each data
  datagram to the firmware as it arrives. While the firmware polls for the
  next datagram of a multi-datagram message, the bridge first sends out what
  the firmware produced so far (its ACK) and then waits on the socket for the
  next datagram, so the controller sees per-datagram ACKs as from a device.
* The firmware answers to the sender's IP on port 45454 and keeps a client
  registry (for change notices). Each controller socket is given its own
  fake client IP inside the emulator, so notices to "other clients" reach
  the other controller sockets.
* ACK datagrams from the controller are not passed to the emulator (the
  firmware does not wait for or retry on them).
* No loss injection: the firmware blocks for the rest of a multi-datagram
  message, and a lost datagram would stall the emulation, not model a real
  network.

Each amp gets its own loopback address (127.0.0.2, ...) on port 45455.
Prints one line "READY <ip>:<port> ..." once all amps listen.

What this proves and what not: tests against this bridge exercise our engine
against the emulated firmware's protocol handling. The emulator models the
network chip, EEPROM and DSP writes in software; its EEPROM starts erased
(0xFF). It is not real hardware.
"""
import argparse
import os
import select
import socket
import struct
import sys
import time

DEVICE_PORT = 45455
MAGIC = 55555
NET_FN = 0x802d2dc      # emulator's own entry points (from its net.py)
DISPLAY_FN = 0x8032940
# Default name: the emulator's gain class 39, our own suffix (no vendor text).
DEFAULT_NAME = '39404B06-106119-SIM'


def parse_args():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('--emulator-dir', default=os.environ.get('OPEN_DSP_V119_EMULATOR_DIR', '/tmp/emu119'))
    p.add_argument('--amps', type=int, default=1)
    p.add_argument('--first-ip', default='127.0.0.30')
    p.add_argument('--port', type=int, default=DEVICE_PORT)
    p.add_argument('--name', default=DEFAULT_NAME, help='device name injected at boot')
    p.add_argument('--wait', type=float, default=2.0,
                   help='seconds to wait for the next datagram of a multi-datagram message')
    p.add_argument('--budget', type=int, default=400_000_000, help='instructions per network handler call')
    p.add_argument('--display-budget', type=int, default=3_000_000,
                   help='instructions per display-loop call (after an import the emulated display '
                        'loop runs for minutes; the state is already applied after a few million)')
    return p.parse_args()


def ip_plus(ip, n):
    a = [int(x) for x in ip.split('.')]
    a[3] += n
    if a[3] > 254:
        raise SystemExit('too many amps for --first-ip')
    return '.'.join(map(str, a))


def nd(datagram):
    if len(datagram) < 10:
        return None
    magic, _mode, count, _last, step, state, _pad = struct.unpack('<HhBhBBB', datagram[:10])
    if magic != MAGIC:
        return None
    return count, step, state


class EmulatedAmp:
    def __init__(self, net, ip, port, name, wait, budget, display_budget):
        self.amp = net.Amp(name=name.encode())
        self.amp.mu.adau.clock = lambda: self.amp.vt[0]
        self.ip = ip
        self.wait = wait
        self.budget = budget
        self.display_budget = display_budget
        self.sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        self.sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.sock.bind((ip, port))
        self.sock.setblocking(False)
        self.clients = {}       # real (ip, port) -> fake client ip inside the emulator
        self.reverse = {}
        self.held = []          # datagrams received while the firmware was busy
        self.msg_open = False   # a multi-datagram message is incomplete
        self.stats = dict(rx=0, tx=0, acks_in=0, calls=0)
        self.amp.pending = _Feeder(self)

    def fake_ip(self, addr):
        if addr not in self.clients:
            fake = '192.168.1.%d' % (10 + len(self.clients))
            self.clients[addr] = fake
            self.reverse[fake] = addr
        return self.clients[addr]

    def flush(self):
        out, self.amp.sent[:] = list(self.amp.sent), []
        for _n, dip, _dport, _sport, data in out:
            if dip in ('255.255.255.255',) or dip not in self.reverse:
                targets = list(self.clients)  # broadcast (discovery) or unknown: every client
            else:
                targets = [self.reverse[dip]]
            for t in targets:
                self.stats['tx'] += 1
                self.sock.sendto(data, t)

    def recv(self, timeout):
        if self.held:
            return self.held.pop(0)
        r, _, _ = select.select([self.sock], [], [], timeout)
        if not r:
            return None
        try:
            return self.sock.recvfrom(4096)
        except BlockingIOError:
            return None

    def next_data(self, timeout):
        """Next data datagram (controller ACKs are dropped), or None."""
        end = time.monotonic() + timeout
        while True:
            left = end - time.monotonic()
            got = self.recv(max(0.0, left))
            if got is None:
                return None
            data, addr = got
            h = nd(data)
            if h is None:
                continue
            if h[2] == 1 and len(data) == 10:
                self.stats['acks_in'] += 1
                continue
            return data, addr

    def handle(self, data, addr):
        self.stats['rx'] += 1
        count, step, _ = nd(data)
        self.msg_open = step < count
        self.amp.chip.inject_udp(self.fake_ip(addr), 45454, 45455, data)
        self.stats['calls'] += 1
        self.amp.lastnet = self.amp.call(NET_FN, count=self.budget)
        self.amp.lastdisp = self.amp.call(DISPLAY_FN, count=self.display_budget)
        self.msg_open = False
        self.flush()


class _Feeder:
    """Stands in for the emulator's pending-datagram list. The emulator's
    receive hook asks it for the next datagram whenever the firmware polls
    an empty receive buffer."""

    def __init__(self, owner):
        self.o = owner
        self.next = None

    def __bool__(self):
        if self.next is not None:
            return True
        if self.o.amp.sent:
            self.o.flush()  # ACKs go out as soon as the firmware sends them
        if not self.o.msg_open:
            return False
        if self.o.amp.chip._g16(2, 0x26) != 0:
            return False  # the firmware has not taken the current datagram yet
        got = self.o.next_data(self.o.wait)
        if got is None:
            self.o.msg_open = False
            return False
        data, addr = got
        h = nd(data)
        self.o.stats['rx'] += 1
        self.o.msg_open = h[1] < h[0]
        self.next = (self.o.fake_ip(addr), data)
        return True

    def pop(self, _i=0):
        n, self.next = self.next, None
        return ((n[0], 45454), n[1])


def main():
    args = parse_args()
    emu_dir = os.path.abspath(args.emulator_dir)
    rt = os.path.join(emu_dir, 'roundtrip')
    if not os.path.isfile(os.path.join(rt, 'net.py')):
        raise SystemExit(f'v119 emulator not found in {emu_dir} (set OPEN_DSP_V119_EMULATOR_DIR)')
    sys.path.insert(0, rt)
    import net  # noqa: E402  (external emulator module)

    amps = [EmulatedAmp(net, ip_plus(args.first_ip, i), args.port, args.name, args.wait, args.budget,
                         args.display_budget)
            for i in range(args.amps)]
    print('READY ' + ' '.join(f'{a.ip}:{args.port}' for a in amps), flush=True)
    last_report = time.monotonic()
    by_sock = {a.sock: a for a in amps}
    try:
        while True:
            r, _, _ = select.select(list(by_sock), [], [], 1.0)
            for s in r:
                a = by_sock[s]
                got = a.next_data(0)
                if got is not None:
                    a.handle(*got)
            if time.monotonic() - last_report > 10:
                last_report = time.monotonic()
                print('STATS ' + ' '.join(f'{a.ip}={a.stats}' for a in amps), file=sys.stderr, flush=True)
    except KeyboardInterrupt:
        pass


if __name__ == '__main__':
    main()
