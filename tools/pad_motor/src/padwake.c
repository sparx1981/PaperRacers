// Starts one USB device afresh, as pulling it out and putting it back would. `file` is the open file Android has given the
// game for a controller the player has let it use, so nothing else can be reached with it. No C library is needed.
//   USBDEVFS_RESET is _IO('U', 20); ioctl is call 29 on 64-bit ARM.
int Java_com_paperracers_pad_PadMotor_reset(void *env, void *cls, int file) {
	register long x8 __asm__("x8") = 29;
	register long x0 __asm__("x0") = file;
	register long x1 __asm__("x1") = ('U' << 8) | 20;
	register long x2 __asm__("x2") = 0;
	__asm__ volatile("svc #0" : "+r"(x0) : "r"(x8), "r"(x1), "r"(x2) : "memory", "cc");
	return (int)x0;
}
