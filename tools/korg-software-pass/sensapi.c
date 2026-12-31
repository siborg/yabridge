/* Replacement for Wine's sensapi: IsNetworkAlive must leave GetLastError()==0 on
 * success, which Wine's builtin does not do. Reports online iff an IPv4 route
 * to the internet exists. */
#include <winsock2.h>
#include <windows.h>
#include <iphlpapi.h>
__declspec(dllexport) BOOL WINAPI IsNetworkAlive(LPDWORD flags){
  DWORD idx; BOOL up;
  if(!flags){SetLastError(ERROR_INVALID_PARAMETER);return FALSE;}
  up = GetBestInterface(0x08080808,&idx)==NO_ERROR;
  *flags = up ? 1 /* NETWORK_ALIVE_LAN */ : 0;
  SetLastError(ERROR_SUCCESS);
  return up;
}
