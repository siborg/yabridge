# KORG plugins under yabridge

This documents the work done in the `korg-compat` branch of this fork to get the
plugins made by KORG working better under Wine. It is based on yabridge's
`new-wine10-embedding` branch (`ba7022df`).

Arturia's KORG-branded plugins, such as _KORG MS-20 V_, are unrelated to this.
Those already largely worked, and one was only used as a control.

## What was fixed

### Editors positioned at (0, 0) until the window was moved

Wine relies on `ConfigureNotify` events to know where its windows are. yabridge
only sent these after the host's window had moved or changed size. Plugins that
don't resize themselves while opening never got one, so Wine thought their editor
was in the top left corner of the screen. Popups and menus are positioned using
those coordinates.

The position was also calculated from the host's own events, which gave the wrong
result with multiple levels of nested windows. The reported size was that of the
host's window instead of the editor's.

yabridge now asks the X server where the editor actually is, and reports that to
Wine whenever it changes.

### Slow loading and opening

During their license check, the older KORG Collection plugins load and unload
`netapi32.dll` thousands of times. Wine had to fully load the library and its
dependencies every time. yabridge's plugin host now keeps the library loaded. The
license check itself is not modified or bypassed.

Single runs, with nothing else being tested at the same time:

| Plugin | Step               | Before | After |
| ------ | ------------------ | ------ | ----- |
| MS-20  | Create the plugin  | 5.9 s  | 3.0 s |
| MS-20  | Open the editor    | 6.5 s  | 3.3 s |
| M1     | Create the plugin  | 6.2 s  | 3.2 s |
| M1     | Open the editor    | 6.6 s  | 3.1 s |

### ARP 2600 opening with a black window

ARP 2600 draws a single OpenGL frame when its editor opens, and then doesn't draw
anything until something changes. That frame could get lost while the window was
still being set up. yabridge now asks the plugin to redraw its editor 0.5 and 2
seconds after the window appears. Out of 24 editor openings without the redraw 12
were black. With it, none were in 40 openings of ARP 2600 and ARP 2600 FX.

Using GLX instead of EGL or lowering Wine's DPI setting did not help.

### Wrong window used for keyboard focus

The X11 root window or a window manager frame could be mistaken for the host's
window, which is the window that keyboard focus is given back to.

## KORG Software Pass

KORG's plugin manager did not work under Wine: it showed a "No Internet
Connection" screen, its product list didn't load, and the browser login never
made it back to the application. These are problems with Wine and the desktop
integration and not with yabridge, so the fix is a separate script. See
[`tools/korg-software-pass`](../tools/korg-software-pass/README.md) for
instructions. With it, logging in with a real KORG account and seeing the
registered plugins works. The login and activation themselves are not modified or
bypassed.

## Results

"Position" means that Wine's idea of the editor's position and size matched the X
server's after opening, moving, and reopening the editor. "Display" is whether
the GUI was visible in a screenshot.

| Plugin                | Version | Position before       | Position now | Display             |
| --------------------- | ------- | --------------------- | ------------ | ------------------- |
| ARP 2600              | 1.2.2   | OK                    | OK           | OK                  |
| ARP 2600 FX           | 1.2.2   | OK                    | OK           | OK                  |
| ARP ODYSSEY           | 1.5.3   | OK                    | OK           | OK                  |
| ELECTRIBE-R           | 1.0.2   | OK                    | OK           | OK                  |
| EP-1                  | 1.2.1   | Wrong in nested hosts | OK           | OK                  |
| Filter Ark            | 1.0.6   | OK                    | OK           | **Blank**           |
| KAOSS PAD             | 1.1.0   | OK                    | OK           | OK                  |
| KORG PS-3300          | 1.0.4   | OK                    | OK           | OK                  |
| M1                    | 2.5.0   | Wrong until moved     | OK           | OK                  |
| MDE-X                 | 2.5.0   | Wrong until moved     | OK           | OK                  |
| microKORG             | 1.1.0   | OK                    | OK           | OK                  |
| miniKORG              | 1.1.1   | OK                    | OK           | OK                  |
| MonoPoly              | 2.5.0   | Wrong until moved     | OK           | OK                  |
| MS-20                 | 2.5.0   | Wrong until moved     | OK           | OK                  |
| MS-20FX               | 2.5.0   | Wrong until moved     | OK           | OK                  |
| Polysix               | 2.5.0   | Wrong until moved     | OK           | OK                  |
| Prophecy              | 1.6.0   | OK                    | OK           | OK                  |
| Prophecy              | 1.7.2   | Not tested            | OK           | **Blank**           |
| SGX-2                 | 1.0.3   | Wrong in nested hosts | OK           | OK                  |
| TRINITY               | 1.1.4   | OK                    | OK           | **Blank**           |
| TRITON                | 1.4.1   | OK                    | OK           | OK                  |
| TRITON                | 1.4.7   | Not tested            | OK           | **Blank**           |
| TRITON Extreme        | 1.1.1   | OK                    | OK           | OK                  |
| VOX Super Continental | 1.2.1   | OK                    | OK           | OK                  |
| WAVESTATION           | 2.5.0   | Wrong until moved     | OK           | OK (in Bitwig)      |

Before the changes only EP-1, SGX-2, MonoPoly, MS-20 and Polysix were tested in
nested windows, and all five were positioned incorrectly there. "OK" in the
"Position before" column only covers a host with a single window.

## Known problems

- **Filter Ark**, **TRINITY** and recent versions of **TRITON** (1.4.7) and
  **Prophecy** (1.7.2) are always blank. They draw using DirectComposition, and
  DXVK 3.2 reports `CreateSwapChainForComposition: Not implemented`. For Filter
  Ark and TRINITY, using Wine's own Direct3D implementation instead did not help.
  This can't be fixed in yabridge. The older TRITON 1.4.1 and Prophecy 1.6.0 do
  work.

## How this was tested

- The VST3 versions, with Wine 12.0-rc3 (TkG Staging) and DXVK 3.2.
- In a small purpose-built VST3 host running under a headless KWin Wayland session
  with Xwayland, using one to three levels of nested windows.

- In Bitwig Studio 6.2 on KDE Plasma (Wayland), menus in WAVESTATION, MS-20 and
  Polysix open in the right place before and after moving the window. TRITON and
  Prophecy also load there. This was before the ARP 2600 fix was added.

WAVESTATION was always black in the headless environment, but it works in Bitwig.

Not tested yet:

- The ARP 2600 fix in a real DAW.
- Other DAWs, such as REAPER.
- The VST2 versions of these plugins, and CLAP plugins.
- Audio output.
