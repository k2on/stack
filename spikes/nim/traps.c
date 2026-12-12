/* Linked into the Wasm build only. On a fatal error Nim's runtime prints and exits; in Wasm both trap instead, so
   the module imports nothing from WASI and any host (wasmi, w2c2, a phone) can run it. */
#include <stddef.h>
#include <stdio.h>
#include <time.h>
int printf(const char* format, ...) { __builtin_trap(); }
int clock_gettime(clockid_t clock, struct timespec* time) { time->tv_sec = 0; time->tv_nsec = 0; return 0; }
size_t __stdio_write(FILE* f, const unsigned char* buffer, size_t len) { __builtin_trap(); }
size_t __stdio_read(FILE* f, unsigned char* buffer, size_t len) { __builtin_trap(); }
long long __stdio_seek(FILE* f, long long offset, int whence) { __builtin_trap(); }
int __stdio_close(FILE* f) { __builtin_trap(); }
size_t __stdout_write(FILE* f, const unsigned char* buffer, size_t len) { __builtin_trap(); }
_Noreturn void _Exit(int code) { __builtin_trap(); }
