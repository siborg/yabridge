/* IsNetworkAlive() should leave GetLastError() == 0 on success.
 * Build: x86_64-w64-mingw32-gcc -o isnetworkalive.exe isnetworkalive.c -lsensapi
 * Exit code: 0 = correct, 1 = bug present */
#include <windows.h>
#include <sensapi.h>
#include <stdio.h>

int main(void)
{
    DWORD flags = 0, err;
    BOOL ret;

    SetLastError(0xdeadbeef);
    ret = IsNetworkAlive(&flags);
    err = GetLastError();
    printf("IsNetworkAlive returned %d, flags %#lx, last error %#lx\n", ret, flags, err);
    printf("%s\n", err ? "FAIL: last error is not 0, so callers must treat the call as failed"
                       : "OK: last error is 0");
    return err != 0;
}
