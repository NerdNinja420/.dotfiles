// Symlinked to /opt/zen-browser-bin/defaults/pref/autoconfig-zen.js by ../install.
//
// Points Zen at ../../zen.cfg, i.e. /opt/zen-browser-bin/zen.cfg.
// This is Mozilla's AutoConfig mechanism: supported on release builds, needs no
// extension and no add-on signing. sandbox_enabled=false is what grants the
// .cfg the chrome privileges it needs to reach nsIStyleSheetService.
pref("general.config.filename", "zen.cfg");
pref("general.config.obscure_value", 0);
pref("general.config.sandbox_enabled", false);
