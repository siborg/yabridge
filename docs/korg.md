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

### Wrong window used for keyboard focus

The X11 root window or a window manager frame could be mistaken for the host's
window, which is the window that keyboard focus is given back to.

## Results

"Position" means that Wine's idea of the editor's position and size matched the X
server's after opening, moving, and reopening the editor. "Display" is whether
the GUI was visible in a screenshot.

| Plugin                | Version | Position before       | Position now | Display             |
| --------------------- | ------- | --------------------- | ------------ | ------------------- |
| ARP 2600              | 1.2.2   | OK                    | OK           | Sometimes black     |
| ARP 2600 FX           | 1.2.2   | OK                    | OK           | Sometimes black     |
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
| SGX-2                 | 1.0.3   | Wrong in nested hosts | OK           | OK                  |
| TRINITY               | 1.1.4   | OK                    | OK           | **Blank**           |
| TRITON                | 1.4.1   | OK                    | OK           | OK                  |
| TRITON Extreme        | 1.1.1   | OK                    | OK           | OK                  |
| VOX Super Continental | 1.2.1   | OK                    | OK           | OK                  |
| WAVESTATION           | 2.5.0   | Wrong until moved     | OK           | **Black**           |

Before the changes only EP-1, SGX-2, MonoPoly, MS-20 and Polysix were tested in
nested windows, and all five were positioned incorrectly there. "OK" in the
"Position before" column only covers a host with a single window.

## Known problems

- **Filter Ark** and **TRINITY** are always blank. They draw using
  DirectComposition, and DXVK 3.2 reports `CreateSwapChainForComposition: Not
  implemented`. Using Wine's own Direct3D implementation instead did not help.
  This can't be fixed in yabridge.
- **WAVESTATION** stays black, with and without these changes. The cause is not
  known yet.
- **ARP 2600** and **ARP 2600 FX** are sometimes black. For ARP 2600 this also
  happens without these changes. The headless test environment may be to blame,
  since these are OpenGL plugins and hardware EGL setup failed there.

## How this was tested

- The VST3 versions, with Wine 12.0-rc3 (TkG Staging) and DXVK 3.2.
- In a small purpose-built VST3 host running under a headless KWin Wayland session
  with Xwayland, using one to three levels of nested windows.

Not tested yet:

- Real DAWs such as REAPER and Bitwig Studio.
- Actually opening popups and menus. Only the coordinates Wine uses to position
  them were checked.
- The VST2 versions of these plugins, and CLAP plugins.
- Audio output.
