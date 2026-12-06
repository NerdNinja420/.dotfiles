// Each feature is a folder next to this file. One that fails to start leaves the others running.

import * as iw from "./iw/index.js";
import * as lualine from "./lualine/index.js";
import * as nbvim from "./nbvim/index.js";
import * as neoTree from "./neo-tree/index.js";

const FEATURES = { nbvim, "neo-tree": neoTree, lualine, iw };

export function activate(ctx) {
  for (const [name, feature] of Object.entries(FEATURES)) {
    try {
      feature.activate(ctx);
    } catch (e) {
      console.error(`editor: ${name} failed to start`, e);
    }
  }
}

export function deactivate() {}
