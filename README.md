# Pocket ⚡

See how much power your MacBook is using and how fast the battery is charging, right in the macOS menu bar.

**[Download Pocket for Apple silicon](https://github.com/sidhanthp/pocket-power/releases/latest)** · macOS 14 or later · SwiftUI and AppKit

## Install

1. Download the ZIP from Releases and double-click it to extract **Pocket.app**.
2. Move Pocket to Applications and open it. Look for the laptop icon in the menu bar. Pocket has no Dock icon.
3. Click the wattage, then the sliders at the bottom to enable **Launch at login**, switch to compact mode, or hide the graph or app list.

The downloadable app is ad hoc signed and has not been notarized by Apple. macOS may block the first launch. You can build the app locally using the instructions below.

## Read the menu bar

The battery icon shows watts flowing into the battery. It disappears when charging stops. The laptop icon shows power used to run the Mac. Click either reading to see the details.

| In the panel | What to look for |
| --- | --- |
| To battery and Mac use | Hover over a number for its recent average, high and low. Hover over the split bar for percentages. |
| Last 15 minutes | Move the pointer along the chart to compare both readings at a specific time. It fills in every five seconds while Pocket runs. |
| Charger input | Power delivered to the Mac. The adapter rating in the footer is the reported capacity. |
| Top energy users | Expand from three to five entries. Hover for CPU, memory footprint and process count. One fully used CPU core is 100%. |
| Battery face | Hover for estimated battery health and cycle count. |

## What the numbers mean

Pocket reads AppleSmartBattery telemetry through IOKit. Available fields depend on hardware and macOS version. Missing readings may appear as a dash. Charger input is measured on the Mac side, so a wall meter can show a higher value.

App watts are estimates from changes in the process energy counter over each sampling interval. Pocket groups helpers inside the same app bundle and groups standalone processes by executable name. It can only include accessible processes with usable samples. The display, other hardware and some system activity can consume power outside those estimates. Adding up the rows won't reproduce the total Mac reading.

Pocket keeps history in memory and preferences on your Mac. It sends no telemetry and requires no account.

## Build from source

Use an Apple silicon Mac with a recent macOS SDK and the Xcode Command Line Tools. No third-party packages are needed.

```sh
git clone https://github.com/sidhanthp/pocket-power.git
cd pocket-power
./build.sh test
./build.sh
open build/Pocket.app
```

For launch at login, move the built app to Applications before enabling the setting. To remove Pocket, turn off Launch at login, quit with the power button, and move the app to Trash.
