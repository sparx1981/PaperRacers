package com.paperracers.pad;

import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.hardware.usb.UsbConstants;
import android.hardware.usb.UsbDevice;
import android.hardware.usb.UsbDeviceConnection;
import android.hardware.usb.UsbEndpoint;
import android.hardware.usb.UsbInterface;
import android.hardware.usb.UsbManager;
import android.os.Build;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.SystemClock;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.view.InputDevice;

import java.util.ArrayList;
import java.util.List;

/**
 * Shakes a game controller. The game says how strongly, many times a second; a thread of its own passes that on.
 *
 * Two ways: a controller that has told Android about its motors is asked through Android. A Razer Kishi has not, so the
 * game speaks to it over USB, as Razer's own app does. Only frames of "play this much" are ever sent, never a setting.
 * What the messages look like is known from work others published on the Kishi V3 Pro; the Ultra is of the same family.
 * Everything is caught: whatever goes wrong here, the game carries on without feedback.
 */
public final class PadMotor {
    private static final int RAZER = 0x1532;
    private static final int TICK = 30;       // milliseconds of shaking in one message
    private static final String ASK = "com.paperracers.pad.USB";

    // What state() answers.
    public static final int NOTHING = 0, ANDROID = 1, ASKED = 2, REFUSED = 3, STREAM = 4, REPORT = 5, SILENT = 6;

    private static volatile int state = NOTHING;
    private static volatile int low, high;
    private static volatile long told;        // when the game last said how much
    private static final StringBuilder log = new StringBuilder();

    private static Context context;
    private static Handler hand;
    private static final List<Vibrator> motors = new ArrayList<>();
    private static int shaking = -1;
    private static long until;

    private static UsbDeviceConnection usb;
    private static UsbInterface part;
    private static UsbEndpoint out, in;
    private static int number = 0x1F, unanswered, sentLow = -1, sentHigh = -1;
    private static long askedAt;
    private static String askedFor = "";

    private PadMotor() {}

    /** Look for a controller. `ask` is whether Android may put up its question about using the USB device. */
    public static synchronized void start(Context from, boolean ask) {
        try {
            context = from.getApplicationContext();
            if (hand == null) {
                HandlerThread t = new HandlerThread("PadMotor");
                t.start();
                hand = new Handler(t.getLooper());
            }
            hand.removeCallbacksAndMessages(null);
            hand.post(() -> look(ask));
        } catch (Throwable e) {
            note("start: " + e);
        }
    }

    /** Let go of everything, so that other apps can have the controller. */
    public static synchronized void stop() {
        if (hand == null) return;
        hand.removeCallbacksAndMessages(null);
        hand.post(() -> {
            low = high = 0;
            drop();
            quiet();
            motors.clear();
            state = NOTHING;
        });
    }

    /** How strongly to shake from now on: the slow heavy motor and the quick light one, 0 to 255 each. */
    public static void level(int heavy, int light) {
        low = Math.max(0, Math.min(255, heavy));
        high = Math.max(0, Math.min(255, light));
        told = SystemClock.uptimeMillis();
    }

    public static int state() {
        return state;
    }

    public static String report() {
        synchronized (log) {
            return log.toString();
        }
    }

    private static void note(String s) {
        synchronized (log) {
            if (log.length() < 6000) log.append(s).append('\n');
        }
    }

    // --- finding it -----------------------------------------------------------------------------

    private static void look(boolean ask) {
        try {
            drop();
            motors.clear();
            synchronized (log) {
                log.setLength(0);
            }
            note("Android " + Build.VERSION.RELEASE + ", " + Build.MODEL);
            for (int id : InputDevice.getDeviceIds()) {
                InputDevice d = InputDevice.getDevice(id);
                if (d == null || (d.getSources() & InputDevice.SOURCE_GAMEPAD) != InputDevice.SOURCE_GAMEPAD) continue;
                Vibrator v = d.getVibrator();
                boolean can = v != null && v.hasVibrator();
                note(String.format("pad %s %04x:%04x motor %s", d.getName(), d.getVendorId(), d.getProductId(), can));
                if (can && !d.isVirtual()) motors.add(v);
            }
            if (!motors.isEmpty()) {
                state = ANDROID;
                tick();
                return;
            }
            state = NOTHING;
            UsbManager m = (UsbManager) context.getSystemService(Context.USB_SERVICE);
            if (m == null) return;
            for (UsbDevice d : m.getDeviceList().values()) {
                note(String.format("usb %04x:%04x %s", d.getVendorId(), d.getProductId(), d.getProductName()));
                if (d.getVendorId() != RAZER) continue;
                if (m.hasPermission(d)) {
                    open(m, d);
                } else if (ask) {
                    state = ASKED;
                    askedAt = SystemClock.uptimeMillis();
                    askedFor = d.getDeviceName();
                    int flags = Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0;
                    m.requestPermission(d, PendingIntent.getBroadcast(context, 0, new Intent(ASK).setPackage(context.getPackageName()), flags));
                    hand.postDelayed(PadMotor::answered, 500);
                } else {
                    state = REFUSED;
                    note("not allowed to use it yet");
                }
                return;
            }
        } catch (Throwable e) {
            note("look: " + e);
        }
    }

    private static void answered() {
        try {
            UsbManager m = (UsbManager) context.getSystemService(Context.USB_SERVICE);
            UsbDevice d = m.getDeviceList().get(askedFor);
            if (d != null && m.hasPermission(d)) {
                open(m, d);
            } else if (d != null && SystemClock.uptimeMillis() - askedAt < 45000) {
                hand.postDelayed(PadMotor::answered, 500);
            } else {
                state = REFUSED;
                note("not allowed to use it");
            }
        } catch (Throwable e) {
            note("answered: " + e);
        }
    }

    /** The part of the controller that takes feedback. The parts that send its buttons are left alone. */
    private static void open(UsbManager m, UsbDevice d) {
        UsbInterface stream = null, named = null, third = null;
        for (int k = 0; k < d.getInterfaceCount(); k++) {
            UsbInterface f = d.getInterface(k);
            int ins = 0, outs = 0;
            for (int e = 0; e < f.getEndpointCount(); e++) {
                if (f.getEndpoint(e).getDirection() == UsbConstants.USB_DIR_IN) ins++;
                else outs++;
            }
            String name = f.getName() == null ? "" : f.getName();
            note(String.format("part %d class %d/%d/%d in %d out %d '%s'", f.getId(), f.getInterfaceClass(), f.getInterfaceSubclass(), f.getInterfaceProtocol(), ins, outs, name));
            if (name.contains("HD Haptics") && ins > 0 && outs > 0) stream = f;
            if (f.getInterfaceClass() == UsbConstants.USB_CLASS_HID && f.getId() != 0 && ins == 0 && outs > 0) {
                if (name.startsWith("Razer Protocol2.5")) named = f;
                else if (third == null || f.getId() == 3) third = f;
            }
        }
        usb = m.openDevice(d);
        if (usb == null) {
            note("it would not open");
            state = SILENT;
            return;
        }
        if (stream != null && claim(stream)) {
            for (int e = 0; e < stream.getEndpointCount(); e++) {
                UsbEndpoint p = stream.getEndpoint(e);
                if (p.getDirection() == UsbConstants.USB_DIR_IN) in = p;
                else out = p;
            }
            boolean ok = frame(0, 0);
            note("stream answers " + ok);
            if (ok) {
                state = STREAM;
                tick();
                return;
            }
            usb.releaseInterface(stream);
        }
        UsbInterface plain = named != null ? named : third;
        if (plain != null && claim(plain)) {
            part = plain;
            for (int t : new int[] {0x1F, 0x3F, 0xFF, 0x9F, 0x00}) {
                number = t;
                int sent = feature(0, 0);
                byte[] reply = new byte[90];
                SystemClock.sleep(6);
                int got = usb.controlTransfer(0xA1, 0x01, 0x0300, plain.getId(), reply, reply.length, 100);
                note(String.format("report as %02x: sent %d, back %d, says %02x", t, sent, got, reply[0]));
                if (sent == 90 && got > 0 && reply[0] == 2) {
                    state = REPORT;
                    tick();
                    return;
                }
            }
            usb.releaseInterface(plain);
        }
        note("nothing in it took a message");
        drop();
        state = SILENT;
    }

    private static boolean claim(UsbInterface f) {
        boolean ok = usb.claimInterface(f, false) || usb.claimInterface(f, true);
        note("took part " + f.getId() + " " + ok);
        if (ok) part = f;
        return ok;
    }

    private static void drop() {
        try {
            if (usb != null) {
                if (part != null) usb.releaseInterface(part);
                usb.close();
            }
        } catch (Throwable e) {
            note("drop: " + e);
        }
        usb = null;
        part = null;
        in = out = null;
        unanswered = 0;
        sentLow = sentHigh = -1;
    }

    // --- shaking --------------------------------------------------------------------------------

    private static void tick() {
        try {
            long now = SystemClock.uptimeMillis();
            boolean fresh = now - told < 200;      // the game has stopped, or is busy: so does the shaking
            int l = fresh ? low : 0, h = fresh ? high : 0;
            if (state == ANDROID) {
                buzz(l, h, now);
            } else if (state == STREAM) {
                if (l + h > 0 || sentLow + sentHigh > 0) {
                    unanswered = frame(l, h) ? 0 : unanswered + 1;
                    sentLow = l;
                    sentHigh = h;
                }
            } else if (state == REPORT) {
                if (l != sentLow || h != sentHigh) {
                    unanswered = feature(l, h) == 90 ? 0 : unanswered + 1;
                    sentLow = l;
                    sentHigh = h;
                }
            } else {
                return;
            }
            if (unanswered > 10) {
                note("it stopped answering");
                drop();
                state = SILENT;
                return;
            }
            hand.postDelayed(PadMotor::tick, Math.max(1, TICK - (SystemClock.uptimeMillis() - now)));
        } catch (Throwable e) {
            note("tick: " + e);
            drop();
            state = SILENT;
        }
    }

    private static void buzz(int l, int h, long now) {
        int want = Math.min(255, Math.max(l, h * 3 / 4));
        if (want < 4) {
            if (shaking > 0) quiet();
            return;
        }
        if (Math.abs(want - shaking) < 14 && now < until - 45) return;
        for (Vibrator v : motors) v.vibrate(VibrationEffect.createOneShot(160, want));
        shaking = want;
        until = now + 160;
    }

    private static void quiet() {
        for (Vibrator v : motors) v.cancel();
        shaking = 0;
    }

    /** One 30 ms frame for a controller with the streaming part: per motor how strong and how fast, packed bit by bit. */
    private static boolean frame(int l, int h) {
        byte[] b = new byte[20];
        b[0] = 2;
        b[1] = 19;
        b[3] = 1;
        b[4] = 0x0E;
        int at = 5 * 8;
        at = bits(b, at, TICK, 7);
        int[] strong = {l * 63 / 255, h * 63 / 255}, fast = {10, 35};
        if (l == 0 || h == 0) {      // one motor alone is felt better on both sides
            int k = l == 0 ? 1 : 0;
            strong[1 - k] = strong[k];
            fast[1 - k] = fast[k];
        }
        for (int c = 0; c < 2; c++) {
            at = bits(b, at, 1, 1);
            for (int q = 0; q < 4; q++) {
                at = bits(b, at, strong[c], 6);
                at = bits(b, at, fast[c], 7);
            }
            at = bits(b, at, 0, 2);
        }
        if (usb.bulkTransfer(out, b, b.length, 100) != b.length) return false;
        byte[] reply = new byte[64];
        return usb.bulkTransfer(in, reply, reply.length, 30) > 0;
    }

    private static int bits(byte[] b, int at, int value, int n) {
        for (int k = n - 1; k >= 0; k--, at++) {
            if ((value >> k & 1) != 0) b[at >> 3] |= (byte) (0x80 >> (at & 7));
        }
        return at;
    }

    /** The same for a controller that takes it as a 90 byte report: it goes on until told otherwise. */
    private static int feature(int l, int h) {
        byte[] b = new byte[90];
        b[1] = (byte) number;
        b[5] = 65;
        b[6] = 0x16;
        b[7] = 0x0E;
        b[8] = 1;
        bits(b, 10 * 8 + 7, l, 8);
        bits(b, 11 * 8 + 7, h, 8);
        byte sum = 0;
        for (int k = 2; k < 88; k++) sum ^= b[k];
        b[88] = sum;
        return usb.controlTransfer(0x21, 0x09, 0x0300, part.getId(), b, b.length, 100);
    }
}
