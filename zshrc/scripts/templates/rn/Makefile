.PHONY: install lint format tc build bundle run dev start emulator beta release clean wipe backup restore wipe-user log

# Every target is delegated to build.sh (the single source of truth). The device/native ones
# (build, run, dev, emulator, …) need an android/ project — add it first.
install lint format tc build bundle run dev start emulator beta release clean wipe backup restore wipe-user log: ; @./build.sh $@
