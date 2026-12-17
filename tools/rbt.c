/* rbt <arg>: sync and reboot with a reboot-mode argument (e.g. recovery, bootloader) */
#include <unistd.h>
#include <sys/syscall.h>
#include <linux/reboot.h>
#include <stdio.h>
int main(int c, char **v)
{
	if (c < 2) { fprintf(stderr, "usage: rbt <mode>\n"); return 1; }
	sync();
	return syscall(SYS_reboot, LINUX_REBOOT_MAGIC1, LINUX_REBOOT_MAGIC2,
		       LINUX_REBOOT_CMD_RESTART2, v[1]);
}
