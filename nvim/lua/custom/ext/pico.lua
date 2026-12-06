-- Bare-metal RP2350 (Raspberry Pi Pico 2 / 2 W) debugging over the Debug Probe.
--
-- nvim-dap <-> riscv64-elf-gdb <-> OpenOCD on :3333 <-> SWD <-> the chip.
-- GDB 14+ speaks DAP natively, and its `attach` request takes a `target` key
-- that it turns into `target remote <target>` - that is the whole trick, no
-- cortex-debug and no probe-rs needed.
--
-- Wired up from plugins/code/debug.lua:
--     require('custom.ext.pico').setup(dap)
-- which registers the adapter, the OpenOCD lifecycle and the configurations
-- into dap.configurations.c. Its quit maps also route through
-- M.resume_if_board so the board is never left halted.

local M = {}

local ocd = { job = nil, ready = false, log = {} }

-- Kill our server and WAIT for it to actually be gone. The wait is the point:
-- OpenOCD holds the probe's USB interface, and both `make flash` and the next
-- OpenOCD claim the same one. Returning early gets
--     Warn : could not claim interface: Resource busy
--     Error: error submitting USB read: Input/Output Error   (x25)
-- which is what <leader>dr used to do - restart re-enters the adapter before
-- the disconnect listener has finished tearing the old session down.
local function openocd_stop ()
  if not ocd.job then return end
  vim.fn.jobstop(ocd.job)
  vim.wait(5000, function () return ocd.job == nil end, 50)
  ocd.ready = false
end

-- Always start our own server; never assume one is up. If something else is
-- already holding :3333 OpenOCD fails to bind and exits, and the branch below
-- says so with OpenOCD's own words - a better answer than silently attaching to
-- a server configured for who knows which target.
--
-- Readiness comes from OpenOCD's banner rather than from polling the port: it
-- cannot race the listen(), and noticing the process die turns "probe
-- unplugged" or "bad target cfg" into an immediate, specific error instead of a
-- 15-second stall.
local function openocd_start (config)
  ocd.ready, ocd.log = false, {}
  local exited = false
  local function scan (_, data)
    for _, line in ipairs(data or {}) do
      if line ~= '' then table.insert(ocd.log, line) end
      if line:match 'Listening on port %d+ for gdb' then ocd.ready = true end
    end
  end
  -- Single core, deliberately. RP2350 has two harts and the stock target config
  -- defaults to USE_CORE=SMP, which puts them in an SMP group with
  -- `-rtos hwthread` and presents core1 to gdb as a second thread. Two things go
  -- wrong with that:
  --
  --   * `next` on core1 returns success but never produces a stopped event, and
  --     gdb's DAP layer tracks "is the inferior running" as one global flag - so
  --     one stray step wedges the whole session and everything afterwards
  --     answers notStopped ("Error on next: notStopped", then "No stopped
  --     threads. Cannot move").
  --   * core1's polling spams "rp2350.dap.core1 halted due to debug-request".
  --
  -- startup.c never launches core1, so there is nothing to debug there. The
  -- variable has to be set before the target config is sourced.
  local cmd = {
    'openocd',
    '-f',
    config.interface_cfg,
    '-c',
    'adapter speed ' .. config.adapter_speed,
    '-c',
    'set USE_CORE ' .. config.use_core,
    '-f',
    config.target_cfg,
  }
  -- `riscv set_mem_access` is not a command on an Arm target, so it is per-config
  -- rather than unconditional.
  vim.list_extend(cmd, config.ocd_extra or {})
  ocd.job = vim.fn.jobstart(cmd, {
    cwd = config.cwd,
    on_stdout = scan,
    on_stderr = scan,
    on_exit = function () ocd.job, exited = nil, true end,
  })
  if not ocd.job or ocd.job <= 0 then
    vim.notify('could not run openocd', vim.log.levels.ERROR)
    return false
  end
  vim.wait(15000, function () return ocd.ready or exited end, 100)
  if not ocd.ready then
    vim.notify('openocd failed:\n' .. table.concat(ocd.log, '\n'), vim.log.levels.ERROR)
    return false
  end
  return true
end

-- Debug builds are -O0: one contiguous run of instructions per C statement, in
-- source order, so stepping lands where you point it. At -Os the optimiser
-- reorders and inlines across statements and a breakpoint on one line reports a
-- stack three frames deep. -g3 needs no switch, it is unconditional in every
-- Makefile at every level.
--
-- The build runs before OpenOCD is spawned, because `make flash` starts an
-- OpenOCD of its own and the two would fight over :3333. Flashing is part of it
-- on purpose: gdb reads symbols from the ELF, so an image on the chip built at a
-- different level would put every line number subtly wrong.
local function run_build (config)
  if not config.build then return true end
  vim.notify('$ ' .. config.build, vim.log.levels.INFO)
  local out = vim.system({ 'sh', '-c', config.build }, { cwd = config.cwd, text = true }):wait()
  if out.code ~= 0 then
    vim.notify(
      ('%s failed (exit %d)\n%s'):format(config.build, out.code, (out.stdout or '') .. (out.stderr or '')),
      vim.log.levels.ERROR
    )
    return false
  end
  return true
end

local function elf_path () return vim.fn.input('ELF: ', vim.fn.getcwd() .. '/build/main.elf', 'file') end

local rp2350 = {
  type = 'gdb-openocd',
  request = 'attach',
  target = '127.0.0.1:3333',
  cwd = '${workspaceFolder}',
  program = elf_path,
  gdb_port = 3333,
  adapter_speed = 5000,
  interface_cfg = 'interface/cmsis-dap.cfg',
  use_core = 0,
}

local riscv = {
  gdb = 'riscv64-elf-gdb',
  target_cfg = 'target/rp2350-riscv.cfg',
  ocd_extra = { '-c', 'riscv set_mem_access sysbus' },
}

-- gdb's DAP `disconnect` only shuts the adapter down - it never issues `detach`
-- - so quitting leaves the core halted and the board looks dead until
-- `make reset`. Resume it first. debug.lua wraps its existing <leader>dq and
-- <leader>dQ with this rather than binding a new key: there is no correct case
-- for walking away from a halted board, so it should not be something to
-- remember. Falls through untouched for every non-Pico session.
function M.resume_if_board (done)
  local dap = require 'dap'
  local s = dap.session()
  if not (s and s.config.type == 'gdb-openocd') then
    done()
    return
  end
  s:request('evaluate', { expression = 'monitor resume', context = 'repl' }, done)
end

function M.setup (dap)
  dap.adapters['gdb-openocd'] = function (callback, config)
    -- A restart lands here again with the old server possibly still up, and it
    -- owns the probe that `make flash` is about to want.
    openocd_stop()
    -- Both of these report their own failures; nothing to add here.
    if not run_build(config) then return end
    if not openocd_start(config) then return end
    callback {
      type = 'executable',
      command = config.gdb,
      -- The ELF goes on argv as well as in the attach request. gdb runs its
      -- `file` command as part of attach, and attach is deferred until
      -- configurationDone - which arrives *after* nvim-dap has sent its
      -- breakpoints. Without the ELF here they all come back unverified.
      args = { '--interpreter=dap', '--eval-command', 'set print pretty on', config.program },
    }
  end

  -- Post-attach sequence, in order and each waiting on the last:
  --
  --   monitor reset halt  the core restarts, but lands in the boot ROM (~0x7404)
  --                       - RP2350 always resets into Arm mode and the ROM has
  --                         to re-read flash and flip ARCHSEL to reach RISC-V.
  --   flushregs           reset moved the pc behind gdb's back; without this gdb
  --                       keeps serving the register cache it filled on attach
  --                       and the UI sits on a stale frame.
  --   tbreak <stop_at>    the ROM has no source, so stopping there just gets
  --   continue            "Source missing, cannot jump to frame: ???". Run on
  --                       through the ROM's architecture switch and stop in
  --                       actual code instead.
  dap.listeners.after.attach['rp2350'] = function (session)
    local cfg = session.config
    if cfg.type ~= 'gdb-openocd' or not cfg.reset_on_attach then return end
    local function repl (expr, next) session:request('evaluate', { expression = expr, context = 'repl' }, next) end
    repl('monitor reset halt', function ()
      repl('flushregs', function ()
        if not cfg.stop_at then return end
        repl('tbreak ' .. cfg.stop_at, function () vim.schedule(dap.continue) end)
      end)
    end)
  end

  dap.listeners.after.disconnect['rp2350'] = function () openocd_stop() end

  local configs = {
    vim.tbl_extend('force', rp2350, riscv, {
      name = 'RP2350 RISC-V: build -O0, flash, break at main',
      build = 'make OPT=-O0 flash',
      reset_on_attach = true,
      stop_at = 'main',
    }),
    vim.tbl_extend('force', rp2350, riscv, {
      name = 'RP2350 RISC-V: attach only, no build',
      reset_on_attach = false,
    }),
    -- No build step on the Arm side. `make flash` there is `probe-rs run`, which
    -- streams RTT and never returns, so it cannot be a pre-launch step. Build
    -- and flash by hand, then attach.
    vim.tbl_extend('force', rp2350, {
      name = 'RP2350 Arm: attach only, no build',
      gdb = 'arm-none-eabi-gdb',
      target_cfg = 'target/rp2350.cfg',
      reset_on_attach = false,
    }),
  }

  -- Hand-written assembly gets the same treatment as C. gcc passes -g3 down to
  -- the assembler for a .S, so main.S lands in the DWARF line table and gdb can
  -- break and step by source line there exactly as it does in C - `break
  -- main.S:42` and stepi/next both work. nvim-dap picks configurations by
  -- filetype and a .S buffer is filetype "asm", so without this the picker comes
  -- up empty in the one project written entirely in assembly.
  dap.configurations.c = vim.list_extend(dap.configurations.c or {}, configs)
  dap.configurations.asm = vim.list_extend(dap.configurations.asm or {}, configs)
end

return M
