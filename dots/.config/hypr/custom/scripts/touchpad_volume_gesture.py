#!/usr/bin/env python3
"""Continuous 3-finger vertical touchpad swipe to adjust PipeWire volume smoothly."""

import ctypes
import errno
import fcntl
import os
import select
import signal
import subprocess
import sys
import time

# Sensitivity: libinput unaccelerated units per 1% volume step.
# Lower = faster/more sensitive, higher = slower/finer control.
UNITS_PER_PERCENT = 3.5
DIRECTION_LOCK_THRESHOLD = 6.0
MIN_UPDATE_INTERVAL_SEC = 0.025
MAX_STEP_PER_TICK = 5  # Stay safely below Quickshell audio protection (10%)
MAX_VOLUME_LIMIT = "1.0"
LOCK_FILE = "/tmp/touchpad_volume_gesture.lock"

LIBINPUT_EVENT_GESTURE_SWIPE_BEGIN = 800
LIBINPUT_EVENT_GESTURE_SWIPE_UPDATE = 801
LIBINPUT_EVENT_GESTURE_SWIPE_END = 802

OPEN_RESTRICTED_CB = ctypes.CFUNCTYPE(ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_void_p)
CLOSE_RESTRICTED_CB = ctypes.CFUNCTYPE(None, ctypes.c_int, ctypes.c_void_p)


class LibinputInterface(ctypes.Structure):
    _fields_ = [
        ("open_restricted", OPEN_RESTRICTED_CB),
        ("close_restricted", CLOSE_RESTRICTED_CB),
    ]


def setup_bindings():
    libudev = ctypes.CDLL("libudev.so.1")
    libinput = ctypes.CDLL("libinput.so.10")

    libudev.udev_new.argtypes = []
    libudev.udev_new.restype = ctypes.c_void_p
    libudev.udev_unref.argtypes = [ctypes.c_void_p]
    libudev.udev_unref.restype = ctypes.c_void_p

    libinput.libinput_udev_create_context.argtypes = [
        ctypes.POINTER(LibinputInterface),
        ctypes.c_void_p,
        ctypes.c_void_p,
    ]
    libinput.libinput_udev_create_context.restype = ctypes.c_void_p

    libinput.libinput_udev_assign_seat.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
    libinput.libinput_udev_assign_seat.restype = ctypes.c_int

    libinput.libinput_unref.argtypes = [ctypes.c_void_p]
    libinput.libinput_unref.restype = ctypes.c_void_p

    libinput.libinput_get_fd.argtypes = [ctypes.c_void_p]
    libinput.libinput_get_fd.restype = ctypes.c_int

    libinput.libinput_dispatch.argtypes = [ctypes.c_void_p]
    libinput.libinput_dispatch.restype = ctypes.c_int

    libinput.libinput_get_event.argtypes = [ctypes.c_void_p]
    libinput.libinput_get_event.restype = ctypes.c_void_p

    libinput.libinput_event_destroy.argtypes = [ctypes.c_void_p]
    libinput.libinput_event_destroy.restype = None

    libinput.libinput_event_get_type.argtypes = [ctypes.c_void_p]
    libinput.libinput_event_get_type.restype = ctypes.c_int

    libinput.libinput_event_get_gesture_event.argtypes = [ctypes.c_void_p]
    libinput.libinput_event_get_gesture_event.restype = ctypes.c_void_p

    libinput.libinput_event_gesture_get_finger_count.argtypes = [ctypes.c_void_p]
    libinput.libinput_event_gesture_get_finger_count.restype = ctypes.c_int

    libinput.libinput_event_gesture_get_dx_unaccelerated.argtypes = [ctypes.c_void_p]
    libinput.libinput_event_gesture_get_dx_unaccelerated.restype = ctypes.c_double

    libinput.libinput_event_gesture_get_dy_unaccelerated.argtypes = [ctypes.c_void_p]
    libinput.libinput_event_gesture_get_dy_unaccelerated.restype = ctypes.c_double

    return libudev, libinput


def apply_volume_delta(delta_percent: int) -> None:
    if delta_percent == 0:
        return
    step = min(abs(delta_percent), MAX_STEP_PER_TICK)
    if delta_percent > 0:
        cmd = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", f"{step}%+", "-l", MAX_VOLUME_LIMIT]
    else:
        cmd = ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", f"{step}%-"]
    subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def acquire_single_instance_lock():
    lock_fd = open(LOCK_FILE, "w")
    try:
        fcntl.flock(lock_fd.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
        lock_fd.write(str(os.getpid()))
        lock_fd.flush()
        return lock_fd
    except BlockingIOError:
        lock_fd.close()
        sys.exit(0)


def main():
    lock_fd = acquire_single_instance_lock()
    libudev, libinput = setup_bindings()

    @OPEN_RESTRICTED_CB
    def open_restricted(path, flags, _user_data):
        try:
            return os.open(path.decode("utf-8"), flags)
        except OSError as exc:
            if exc.errno == errno.EACCES:
                try:
                    return os.open(path.decode("utf-8"), os.O_RDONLY | os.O_NONBLOCK)
                except OSError as exc2:
                    return -exc2.errno
            return -exc.errno

    @CLOSE_RESTRICTED_CB
    def close_restricted(fd, _user_data):
        try:
            os.close(fd)
        except OSError:
            pass

    iface = LibinputInterface(open_restricted, close_restricted)
    udev = libudev.udev_new()
    if not udev:
        sys.stderr.write("[touchpad_volume_gesture] Failed to create udev context\n")
        sys.exit(1)

    li = libinput.libinput_udev_create_context(ctypes.byref(iface), None, udev)
    if not li:
        libudev.udev_unref(udev)
        sys.stderr.write("[touchpad_volume_gesture] Failed to create libinput context\n")
        sys.exit(1)

    if libinput.libinput_udev_assign_seat(li, b"seat0") != 0:
        libinput.libinput_unref(li)
        libudev.udev_unref(udev)
        sys.stderr.write("[touchpad_volume_gesture] Failed to assign seat0\n")
        sys.exit(1)

    running = True

    def handle_signal(_signum, _frame):
        nonlocal running
        running = False

    signal.signal(signal.SIGTERM, handle_signal)
    signal.signal(signal.SIGINT, handle_signal)
    signal.signal(signal.SIGCHLD, signal.SIG_IGN)

    if "--check" in sys.argv:
        libinput.libinput_dispatch(li)
        print("libinput context ready on seat0, fd =", libinput.libinput_get_fd(li))
        libinput.libinput_unref(li)
        libudev.udev_unref(udev)
        lock_fd.close()
        return

    fd = libinput.libinput_get_fd(li)
    poller = select.poll()
    poller.register(fd, select.POLLIN)

    # Gesture state
    in_three_finger_swipe = False
    locked_axis = None  # None | "vertical" | "horizontal"
    lock_dx = 0.0
    lock_dy = 0.0
    vol_accum = 0.0
    pending_steps = 0
    last_apply_time = 0.0

    try:
        while running:
            timeout_ms = 25 if pending_steps != 0 else -1
            events = poller.poll(timeout_ms)

            if events:
                libinput.libinput_dispatch(li)
                while True:
                    ev = libinput.libinput_get_event(li)
                    if not ev:
                        break
                    try:
                        ev_type = libinput.libinput_event_get_type(ev)
                        if ev_type == LIBINPUT_EVENT_GESTURE_SWIPE_BEGIN:
                            gev = libinput.libinput_event_get_gesture_event(ev)
                            fingers = libinput.libinput_event_gesture_get_finger_count(gev)
                            in_three_finger_swipe = fingers == 3
                            locked_axis = None
                            lock_dx = 0.0
                            lock_dy = 0.0
                            vol_accum = 0.0
                        elif ev_type == LIBINPUT_EVENT_GESTURE_SWIPE_UPDATE and in_three_finger_swipe:
                            gev = libinput.libinput_event_get_gesture_event(ev)
                            dx = libinput.libinput_event_gesture_get_dx_unaccelerated(gev)
                            dy = libinput.libinput_event_gesture_get_dy_unaccelerated(gev)

                            if locked_axis is None:
                                lock_dx += dx
                                lock_dy += dy
                                ax = abs(lock_dx)
                                ay = abs(lock_dy)
                                if ay >= DIRECTION_LOCK_THRESHOLD and ay > ax * 1.3:
                                    locked_axis = "vertical"
                                    vol_accum += -lock_dy
                                elif ax >= DIRECTION_LOCK_THRESHOLD and ax > ay * 1.3:
                                    locked_axis = "horizontal"
                            elif locked_axis == "vertical":
                                # Sliding fingers UP gives dy < 0 -> increase volume
                                vol_accum += -dy

                            if locked_axis == "vertical" and abs(vol_accum) >= UNITS_PER_PERCENT:
                                steps = int(vol_accum / UNITS_PER_PERCENT)
                                if steps != 0:
                                    vol_accum -= steps * UNITS_PER_PERCENT
                                    pending_steps += steps
                        elif ev_type == LIBINPUT_EVENT_GESTURE_SWIPE_END:
                            in_three_finger_swipe = False
                            locked_axis = None
                            vol_accum = 0.0
                    finally:
                        libinput.libinput_event_destroy(ev)

            if pending_steps != 0:
                now = time.monotonic()
                if now - last_apply_time >= MIN_UPDATE_INTERVAL_SEC:
                    apply_volume_delta(pending_steps)
                    pending_steps = 0
                    last_apply_time = now
    finally:
        libinput.libinput_unref(li)
        libudev.udev_unref(udev)
        lock_fd.close()


if __name__ == "__main__":
    main()
