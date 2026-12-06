-- Workspace-to-monitor assignments and layout defaults.
for i = 1, 9 do
  hl.workspace_rule {
    workspace = tostring(i),
    monitor = 'eDP-1',
    layout = 'scrolling',
    default = (i == 1),
    gaps_in = 3,
    gaps_out = 4,
  }
end

for i = 10, 19 do
  hl.workspace_rule {
    workspace = tostring(i),
    monitor = 'HDMI-A-1',
    layout = 'scrolling',
    default = (i == 10),
  }
end
