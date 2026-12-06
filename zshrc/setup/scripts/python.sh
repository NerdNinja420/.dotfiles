#!/usr/bin/env zsh
# python.sh — the school_venv and sage_venv venvs in venvs/ and their Jupyter kernels
#
# Sourced by main.sh, or run on its own as your user (e.g. after a pull on the other machine).
# Safe to re-run: pip skips what is installed and the kernelspecs are rewritten in place.

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then   # run directly, not sourced by main.sh
  set -euo pipefail
  SCRIPT_DIR="${0:A:h}"
  source "$HOME/.config/zshrc/scripts/logging.sh"
fi

# ─── school_venv ──────────────────────────────────────────────────────────────
# The system python stays bare (pacman owns it); scripts, notebooks and VSCodium all use this one.
setup_python_venv() {
  local venv="${SCRIPT_DIR:h:h:h}/venvs/school_venv"
  info "Setting up the school_venv Python venv..."
  cmd "python -m venv venvs/school_venv; pip install <science stack>; ipykernel install school_venv"
  [[ -x "$venv/bin/python" ]] || python -m venv "$venv"
  # catppuccin 2.5 fails to import with matplotlib 3.11.
  "$venv/bin/python" -m pip install --quiet \
    numpy scipy pandas sympy 'matplotlib<3.11' catppuccin ipykernel ||
    { warn "pip install into school_venv failed."; return }
  # A named kernelspec, so notebooks asking for "school_venv" find it.
  "$venv/bin/python" -m ipykernel install --user --name school_venv --display-name school_venv
}

# ─── sage_venv ────────────────────────────────────────────────────────────────
# SageMath from PyPI (passagemath), so its ~60 libraries stay out of pacman's python-* packages.
setup_sage_venv() {
  local venv="${SCRIPT_DIR:h:h:h}/venvs/sage_venv"
  info "Setting up the sage_venv SageMath venv..."
  cmd "python -m venv venvs/sage_venv; pip install passagemath-standard; install the SageMath kernel"
  [[ -x "$venv/bin/python" ]] || python -m venv "$venv"
  # The Sage kernel needs the whole standard set; it cannot start with only some passagemath-* parts.
  "$venv/bin/python" -m pip install --quiet \
    passagemath-standard ipykernel catppuccin 'matplotlib<3.11' ||
    { warn "pip install into sage_venv failed."; return }
  # The generated kernel.json starts a bare "python3", which is the system python without Sage.
  # The kernel name "sagemath" is what the temp python-sage template asks for.
  "$venv/bin/python" -c '
import json, os, sys
from sage.repl.ipython_kernel.install import SageKernelSpec
SageKernelSpec.update(prefix=os.path.expanduser("~/.local"))
path = os.path.expanduser("~/.local/share/jupyter/kernels/sagemath/kernel.json")
spec = json.load(open(path))
spec["argv"][0] = sys.executable
spec["display_name"] = "SageMath"
json.dump(spec, open(path, "w"), indent=1)
' || warn "SageMath kernel install failed."
}

setup_python_venv
setup_sage_venv
