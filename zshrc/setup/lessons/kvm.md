# KVM: libvirt VMs and the Android emulator

Set up 2026-10-26 on the ThinkPad, mainly so the Android Studio emulator runs with hardware
acceleration. `zshrc/setup/scripts/kvm.sh` starts libvirtd, adds you to `libvirt`
and `kvm`, and autostarts libvirt's `default` NAT network.

## Why
The Android emulator does not go through libvirt: it opens `/dev/kvm` itself, so all it needs is
VT-x/AMD-V and access to that device. libvirt (with virt-manager) is for ordinary VMs. Both use the
same kernel KVM module and can run at the same time.

## Manual checklist
1. Log out and back in so the `libvirt` and `kvm` groups apply.
2. Start Android Studio and run its setup wizard. It downloads the SDK, including the emulator,
   to `~/Android/Sdk`.
3. Device Manager → create a virtual device with an **x86_64** system image. Other images are
   emulated rather than accelerated.
4. Check that acceleration works: `~/Android/Sdk/emulator/emulator -accel-check` should report
   KVM as installed and usable.

## Recurring operations
- `virsh` run as your user talks to `qemu:///session`, not the system instance virt-manager uses.
  Use `virsh -c qemu:///system …`, or export `LIBVIRT_DEFAULT_URI=qemu:///system`.
- Guests have no network: `virsh -c qemu:///system net-list --all` should show `default` as
  active and autostarted.
