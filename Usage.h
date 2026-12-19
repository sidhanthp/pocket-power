#include <libproc.h>
#include <mach/mach_time.h>
static inline int readUsage(int pid, struct rusage_info_v6 *info) {
    return proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t *)info);
}
