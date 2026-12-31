# KORG Software Pass under Wine: login fix

This makes the regular online login of KORG's plugin manager work, so you can
install and activate the plugins you own. It does not change how the activation
itself works. Offline authorization has not been looked into.

Worked with KORG Software Pass 1.3.16 on wine-12.0rc3 (TkG Staging), December 2026.

## Apply

1. Install KORG Software Pass in its prefix, then close it.
2. Run this from this directory:

       ./install.sh /path/to/prefix

3. Start KORG Software Pass, leave it open, and click **Login at KORG ID**.
4. When the browser asks to open "KORG Software Pass (login callback)" or
   `xdg-open`, allow it.

Run it again after reinstalling or updating KORG Software Pass, or after
rebuilding or moving the prefix. Repeating it is safe.
Only one prefix at a time can receive the login links: the last one installed.

Needs `wine` and `xdg-utils`. To undo: `./install.sh --uninstall /path/to/prefix`

## What it fixes

| Symptom | Cause | Fix |
|---|---|---|
| "No Internet Connection" screen | Wine's `IsNetworkAlive` leaves an old error code behind; the app reads that as offline | `sensapi.dll` in the app's folder |
| Product list does not load | IE8 DLLs from `winetricks ie8` cannot connect securely to www.korguser.net | Wine's own DLLs, for this app only |
| Browser login never reaches the app | Linux has no handler for `kchub://` links | A desktop entry that passes them on |

## Troubleshooting

- "No Internet Connection" is back: check that `sensapi.dll` is still in
  `drive_c/Program Files/KORG/`, and run `install.sh` again.
- Login finishes in the browser but the app does nothing: this should print
  `korg-software-pass-login.desktop`:

      xdg-mime query default x-scheme-handler/kchub

- Never post a `kchub://` link publicly: it contains a login code.

`isnetworkalive.c` is a small test program that shows whether your version of
Wine has the `IsNetworkAlive` problem. Once Wine fixes that, `sensapi.dll` is no longer needed. The other
two fixes still are.

## Rebuild the DLL

    x86_64-w64-mingw32-gcc -shared -O2 -s -static-libgcc -o sensapi.dll sensapi.c -liphlpapi
