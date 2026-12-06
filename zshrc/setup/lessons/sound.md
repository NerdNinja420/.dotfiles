# Sound

PipeWire with WirePlumber, installed by `scripts/sound.sh` and started by `enable_services()` in
`scripts/main.sh`. The ThinkPad's speakers run on SOF (`sof-firmware`, in `scripts/packages.txt`).

## Recurring operations
- No sound: in `wpctl status`, disable the HDMI sinks and the EasyEffects sink. The default sink
  should be the speaker, `alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__Speaker__sink`.
- Still no sound on the ThinkPad: force the Intel HDA driver instead of SOF (it was needed on
  Fedora; Arch works on SOF today), then reboot:
  `sudo ln -sf ~/.config/modprobe.d/disable-sof.conf /etc/modprobe.d/`
- Headphones: Bluetooth outputs get `priority.session` 4000
  (`wireplumber.conf.d/52-bluetooth-default.conf`), above the speaker's 3000, so WirePlumber
  makes them the default on connect. The volume keys (`swayosd-client --output-volume`) change the
  default sink, and EasyEffects is set to "use default output" (`sound.sh` writes
  `useDefaultOutputDevice=true`), so both follow. If sound still goes to the speaker, check that
  setting: with it off, EasyEffects stays on whatever output was picked in its window.
- Bluetooth headphones sound dry: switch the card to A2DP,
  `pactl set-card-profile bluez_card.AC_80_0A_57_43_07 a2dp-sink`.
