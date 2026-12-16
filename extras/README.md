# CEC extras

Adds what `steamos-cec-bt-wake` does not cover:

| When | What happens |
|---|---|
| Power on from shutdown | TV turns on and switches to this PC |
| A controller connects | Same, even if the TV is on another input |
| Full shutdown | TV turns off, but only if it is showing this PC |
| Reboot | TV is left alone |

Sleep and wake are still handled by the main script.

Tested on SteamOS 3.9.8 with an AMD GPU, the UGREEN DP to HDMI adapter and an LG C4.

## Install

Install the main script first, and check that CEC is enabled on the TV (SIMPLINK on LG). Then, on the SteamOS PC:

```sh
git clone https://github.com/ndgh62m8hj-boop/steamos-cec-bt-wake
cd steamos-cec-bt-wake
sudo ./steamos-cec-bt-wake.sh --install
sudo ./extras/install.sh --install
```

Reboot afterwards. `--verify` checks the install and `--uninstall` removes it.

## How it works

- Valve's CEC daemon, `cecd`, sends a TV wake on resume from sleep but not at startup. `cec-power.service` sends it at boot, then switches the input once the TV reports that it is on.
- If the TV was off when the PC set its display mode, it can wake to "no signal". The helper then emulates an unplug and replug (amdgpu's `trigger_hotplug` in debugfs), so the screen goes black briefly before the picture appears.
- `92-cec-controller.rules` starts `cec-controller.service` for real gamepads only. Steam Input's virtual pads are ignored.
- `steamos-cec-extras.conf` asks SteamOS to keep these files across updates.

## Troubleshooting

```sh
sudo /var/lib/steamos-cec-extras/cec-extras status   # tv_power: 0 on, 1 standby
sudo /var/lib/steamos-cec-extras/cec-extras on       # wake the TV and switch input
sudo /var/lib/steamos-cec-extras/cec-extras relink   # fix a blank screen
journalctl -b -u cec-power -u cec-controller
```

The helper expects the adapter at `/dev/cec0`.
