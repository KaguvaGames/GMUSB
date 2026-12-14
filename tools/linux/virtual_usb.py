"""GMUSB's virtual USB device for Linux, to test without hardware.

    sudo modprobe vhci_hcd
    sudo python3 virtual_usb.py --seconds 150          (Ctrl+C / SIGTERM unplugs it)

The kernel's USB/IP host controller (vhci_hcd) gets its USB traffic from this program instead of the network, so the
device goes through the real USB core, usbfs and udev. It is a high-speed device 1209:0001 "Mock loopback":
  interface 0 (vendor): alternate 0 has bulk OUT 0x01 and bulk IN 0x81 (each read returns one write);
                        alternate 1 adds interrupt IN 0x83 (a 32-bit counter in 8 bytes)
  interface 1 (HID, a vendor usage page so nothing reacts to it): the kernel's usbhid takes it
Vendor requests (device): 1 stores (OUT) / returns (IN) bytes, 2 stalls, 3 unplugs it for 1.5 s, 4 halts endpoint 0x81
until CLEAR_FEATURE, 6 makes the next bulk IN fail with an overflow.
"""
import argparse, select, signal, socket, struct, sys, time

VHCI = "/sys/devices/platform/vhci_hcd.0/"
CMD_SUBMIT, CMD_UNLINK, RET_SUBMIT, RET_UNLINK = 1, 2, 3, 4
EPIPE, EOVERFLOW, ECONNRESET = 32, 75, 104
STRINGS = ["", "GMUSB", "Mock loopback", "VIRT0001", "Ñandú 日本 🎮"]
REPORT = bytes([0x06, 0x00, 0xFF, 0x09, 1, 0xA1, 1, 0x09, 1, 0x15, 0, 0x26, 0xFF, 0, 0x75, 8, 0x95, 8, 0x81, 2, 0xC0])


def ep(address, kind, size, interval):
    return struct.pack("<BBBBHB", 7, 5, address, kind, size, interval)


class Device:
    def __init__(self):
        self.sock, self.port, self.replug = None, None, 0
        self.reset()

    def reset(self):
        self.wait = {1: [], 3: [], 4: []}      # IN endpoint -> [(seqnum, length)] the host is waiting for
        self.loop, self.store = [], b""
        self.halted, self.overflow, self.counter, self.unplug_at = False, False, 0, 0

    def plug(self):
        self.reset()
        for row in open(VHCI + "status").read().splitlines()[1:]:
            f = row.split()
            if f[0] == "hs" and int(f[2]) == 4:     # VDEV_ST_NULL: a free port
                self.port = int(f[1])
                break
        else:
            sys.exit("no free vhci port")
        self.sock, kernel = socket.socketpair(socket.AF_UNIX, socket.SOCK_STREAM)
        with open(VHCI + "attach", "w") as f:
            f.write("%d %d %d 3" % (self.port, kernel.fileno(), 0x10000 + self.port + 1))   # 3 = high speed
        kernel.close()
        print("plugged in", flush=True)

    def unplug(self):
        if self.sock is None:
            return
        try:
            with open(VHCI + "detach", "w") as f:
                f.write("%d" % self.port)
        except OSError:
            pass
        self.sock.close()
        self.sock = None
        print("unplugged", flush=True)

    def recv(self, n):
        b = b""
        while len(b) < n:
            c = self.sock.recv(n - len(b))
            if not c:
                raise ConnectionError
            b += c
        return b

    def reply(self, seq, status, data=b"", length=None):
        self.sock.sendall(struct.pack(">5I", RET_SUBMIT, seq, 0, 0, 0)
                          + struct.pack(">i4I8x", status, len(data) if length is None else length, 0, 0, 0) + data)

    def on_packet(self):
        cmd, seq, _, direction, number = struct.unpack(">5I", self.recv(20))
        rest = self.recv(28)
        if cmd == CMD_UNLINK:
            target, found = struct.unpack(">I", rest[:4])[0], False
            for q in self.wait.values():
                for item in [i for i in q if i[0] == target]:
                    q.remove(item)
                    found = True
            self.sock.sendall(struct.pack(">5Ii24x", RET_UNLINK, seq, 0, 0, 0, -ECONNRESET if found else 0))
            return
        length = struct.unpack(">5I", rest[:20])[1]
        out = self.recv(length) if direction == 0 and length else b""
        if number == 0:
            self.control(seq, rest[20:], out)
        elif direction == 0:
            self.loop.append(out)
            self.reply(seq, 0, length=len(out))
        elif number in self.wait:
            self.wait[number].append((seq, length))
        else:
            self.reply(seq, -EPIPE)
        self.pump()

    def pump(self):
        q = self.wait[1]
        while q and (self.halted or self.overflow or self.loop):
            seq, n = q.pop(0)
            if self.halted:
                self.reply(seq, -EPIPE)
            elif self.overflow:
                self.overflow = False
                self.reply(seq, -EOVERFLOW)
            else:
                data = self.loop[0][:n]
                self.loop[0] = self.loop[0][n:]
                if not self.loop[0]:
                    self.loop.pop(0)
                self.reply(seq, 0, data)
        while self.wait[3]:
            seq, n = self.wait[3].pop(0)
            self.counter += 1
            self.reply(seq, 0, struct.pack("<II", self.counter, 0)[:n])

    def control(self, seq, setup, out):
        kind, req, value, index, length = struct.unpack("<BBHHH", setup)
        answer = None
        if (kind, req) == (0x80, 6):
            answer = self.descriptor(value >> 8, value & 255)
        elif (kind, req) == (0x81, 6) and value >> 8 == 0x22:
            answer = REPORT
        elif req == 0 and kind in (0x80, 0x81, 0x82):
            answer = b"\0\0"
        elif (kind, req) == (0x80, 8):
            answer = b"\1"
        elif (kind, req) in ((0x00, 9), (0x01, 11), (0x21, 10)):     # SET_CONFIGURATION, SET_INTERFACE, SET_IDLE
            answer = b""
        elif (kind, req) == (0x02, 1):                              # CLEAR_FEATURE(ENDPOINT_HALT)
            answer, self.halted = b"", self.halted and index != 0x81
        elif (kind, req) == (0x40, 1):
            answer, self.store = b"", out
        elif (kind, req) == (0xC0, 1):
            answer = self.store
        elif (kind, req) == (0x40, 3):
            answer, self.unplug_at = b"", time.time() + 0.2
        elif (kind, req) == (0x40, 4):
            answer, self.halted = b"", True
        elif (kind, req) == (0x40, 6):
            answer, self.overflow = b"", True
        if answer is None:
            self.reply(seq, -EPIPE)
        elif kind & 0x80:
            self.reply(seq, 0, answer[:length])
        else:
            self.reply(seq, 0, length=len(out))

    def descriptor(self, kind, index):
        if kind == 1:
            return struct.pack("<BBHBBBBHHHBBBB", 18, 1, 0x200, 0, 0, 0, 64, 0x1209, 1, 0x123, 1, 2, 3, 1)
        if kind == 2 and index == 0:
            bulk = ep(0x81, 2, 512, 0) + ep(0x01, 2, 512, 0)
            body = (bytes([9, 4, 0, 0, 2, 0xFF, 0, 0, 4]) + bulk
                    + bytes([9, 4, 0, 1, 3, 0xFF, 0, 0, 0]) + bulk + ep(0x83, 3, 8, 4)
                    + bytes([9, 4, 1, 0, 1, 3, 0, 0, 0]) + struct.pack("<BBHBBBH", 9, 0x21, 0x111, 0, 1, 0x22, len(REPORT))
                    + ep(0x84, 3, 8, 8))
            return struct.pack("<BBHBBBBB", 9, 2, 9 + len(body), 2, 1, 0, 0x80, 50) + body
        if kind == 3 and index == 0:
            return bytes([4, 3, 9, 4])
        if kind == 3 and index < len(STRINGS):
            b = STRINGS[index].encode("utf-16-le")
            return bytes([len(b) + 2, 3]) + b
        return None


def main():
    args = argparse.ArgumentParser()
    args.add_argument("--seconds", type=float, default=150)
    end = time.time() + args.parse_args().seconds
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    d = Device()
    try:
        d.plug()
        while time.time() < end:
            if d.sock and select.select([d.sock], [], [], 0.05)[0]:
                try:
                    d.on_packet()
                except (ConnectionError, OSError) as e:
                    print("connection lost", e, flush=True)
                    d.sock = None
            elif not d.sock:
                time.sleep(0.05)
            if d.unplug_at and time.time() > d.unplug_at:
                d.unplug()
                d.unplug_at, d.replug = 0, time.time() + 1.5
            if d.replug and time.time() > d.replug:
                d.replug = 0
                d.plug()
    finally:
        d.unplug()


main()
