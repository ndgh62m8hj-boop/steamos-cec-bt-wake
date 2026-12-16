# SteamOS CEC + Bluetooth Wake

Makes a DIY SteamOS PC control your TV over HDMI-CEC like a console does, and lets a Bluetooth controller wake the PC from sleep.

| When | What happens | Installed by |
|---|---|---|
| PC goes to sleep | TV turns off | Main script |
| PC wakes from sleep | TV turns on and switches to the PC | Main script |
| Bluetooth controller turns on while the PC is asleep | PC wakes | Main script |
| PC powers on from shutdown | TV turns on and switches to the PC | Extras |
| Controller connects while the PC is awake | TV turns on and switches to the PC, even from another input | Extras |
| PC shuts down fully | TV turns off, but only if it is showing the PC | Extras |
| PC reboots | TV is left alone | Extras |

This is a fork of [xXJSONDeruloXx/steamos-cec-bt-wake](https://github.com/xXJSONDeruloXx/steamos-cec-bt-wake), which is based on [this Reddit guide](https://www.reddit.com/r/SteamOS/comments/1uiuk4m/guide_cec_bluetooth_wake_on_a_diy_steamos_pc/). The main script is unchanged; the fork adds [`extras/`](extras/README.md).

## Before you start

- **Adapter:** this is written for the UGREEN 8K@60Hz Active DisplayPort to HDMI Adapter, model 85996. Update its firmware first: [firmware instructions (PDF)](https://m.media-amazon.com/images/I/81ks1w+SzEL.pdf).
- **TV:** turn on HDMI-CEC in the TV settings. Brands use their own names for it, such as SIMPLINK on LG.
- **Bluetooth:** pair your controller with the PC.
- **Password:** the install needs `sudo`. If you have never set a password on the PC, run `passwd` in Konsole first.

The extras were tested on SteamOS 3.9.8 with an AMD GPU, the UGREEN adapter and an LG C4. Other setups may behave differently.

## Install

1. With the TV on and showing the PC, switch to Desktop Mode and open Konsole.

2. Download this repo:

   ```sh
   git clone https://github.com/ndgh62m8hj-boop/steamos-cec-bt-wake ~/steamos-cec-bt-wake
   cd ~/steamos-cec-bt-wake
   ```

3. Install the main script. It shows the devices it found and asks you to confirm:

   ```sh
   sudo ./steamos-cec-bt-wake.sh --install
   ```

4. Install the extras:

   ```sh
   sudo ./extras/install.sh --install
   ```

5. Reboot into Game Mode.

## Check that it works

Run both checks in Konsole:

```sh
cd ~/steamos-cec-bt-wake
sudo ./steamos-cec-bt-wake.sh --verify
sudo ./extras/install.sh --verify
```

Then try it from Game Mode:

1. Put the PC to sleep. The TV should turn off.
2. Wake it with the controller. The TV should turn on and show the PC.
3. Shut the PC down. The TV should turn off.
4. Power the PC on. The TV should turn on and show the PC. A brief black screen is normal here.
5. Switch the TV to another input, then turn the controller off and on. The TV should switch back to the PC.

If something does not work, see [troubleshooting](extras/README.md#troubleshooting).

Turning the TV off with its remote can also put the PC to sleep. That is SteamOS's own CEC feature, not part of this project.

`steamos-cec-bt-wake.sh --verify` inventories the current install even if the state file is missing. It checks:

- installed services and helper paths
- udev rules
- `/dev/cec*`
- `cecd` D-Bus visibility and current physical address
- detected Bluetooth HCI controller USB parents
- current USB wakeup state
- SteamOS atomic-update persistence coverage
- `/usr/lib/holo/holo-sync-var --dry-run all` when available

If a partial install was damaged by a previous update, `--verify` reports that as recoverable and tells you to re-run `--install`.

## Update

```sh
cd ~/steamos-cec-bt-wake
git pull
sudo ./steamos-cec-bt-wake.sh --install
sudo ./extras/install.sh --install
```

Reboot afterwards.

## Uninstall

```sh
cd ~/steamos-cec-bt-wake
sudo ./extras/install.sh --uninstall
sudo ./steamos-cec-bt-wake.sh --uninstall
```

To remove only the extras, run just the first `sudo` command.

## SteamOS atomic-update persistence

SteamOS updates can replace unmanaged files under `/etc`. This installer now writes `/etc/atomic-update.conf.d/steamos-cec-bt-wake.conf` so SteamOS preserves the project-managed `/etc` paths across atomic updates, including:

- `/etc/steamos-cec-bt-wake.conf`
- `/etc/steamos-cec-bt-wake/**`
- `/etc/systemd/system/cec-sleep.service`
- `/etc/systemd/system/cec-wake.service`
- `/etc/systemd/system/bt-wakeup.service`
- `/etc/udev/rules.d/91-bluetooth-wakeup.rules`
- `/etc/udev/rules.d/99-btusb-mediatek.rules`
- `/etc/atomic-update.conf.d/steamos-cec-bt-wake.conf`

The uninstall path removes that keep-list again. The extras add their own keep-list, `/etc/atomic-update.conf.d/steamos-cec-extras.conf`.

When available, `--verify` also runs:

```sh
/usr/lib/holo/holo-sync-var --dry-run all
```

and reports whether any project files would still be discarded by the next update.

## Persistence layout

New installs prefer `/var/lib/steamos-cec-bt-wake/` for mutable project state and helper executables:

- `/var/lib/steamos-cec-bt-wake/state.conf`
- `/var/lib/steamos-cec-bt-wake/cec-control`
- `/var/lib/steamos-cec-bt-wake/enable-bluetooth-wakeup`

The systemd service units and udev rules still live under `/etc`, but they now point at the helpers in `/var/lib/steamos-cec-bt-wake/`.

## Migration and recovery

Existing installs that still use these legacy paths are supported:

- `/etc/steamos-cec-bt-wake.conf`
- `/etc/steamos-cec-bt-wake/cec-control`
- `/etc/steamos-cec-bt-wake/enable-bluetooth-wakeup`

To migrate an older install to the new persistence layout, just re-run `--install`. That refreshes the services, regenerates the helpers under `/var/lib/steamos-cec-bt-wake/`, and writes the atomic-update keep-list.

If a SteamOS update or manual cleanup left you with a partial install:

1. Run `sudo ./steamos-cec-bt-wake.sh --verify`
2. Review any reported missing files or disabled services
3. Re-run `sudo ./steamos-cec-bt-wake.sh --install`
4. Reboot back into Game Mode and test sleep/wake again

## Supported environment overrides

- `CEC_DEVICE=/dev/cec0`
- `CEC_PHYSICAL_ADDRESS=3.0.0.0`
- `DESKTOP_USER=deck`
- `BT_VENDOR=0e8d`
- `BT_PRODUCT=0616`
