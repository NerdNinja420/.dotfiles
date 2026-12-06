import catppuccin
import matplotlib.pyplot as plt
import numpy as np

plt.style.use(catppuccin.PALETTE.macchiato.identifier)
plt.rcParams["toolbar"] = "None"

x = np.linspace(0, 2 * np.pi, 400)
y = np.sin(x)

plt.figure(figsize=(8, 5))
plt.plot(x, y, label="sin(x)")

plt.title("Plot of sin(x)")
plt.xlabel("x")
plt.ylabel("y")
plt.grid(True, which="both")
plt.legend()

def center(axes, x, y, zoom=1.1, x_lim=None, y_lim=None):
    ax = axes if axes else plt.gca()
    ax.spines["left"].set_position("zero")
    ax.spines["bottom"].set_position("zero")
    ax.spines["top"].set_color("none")
    ax.spines["right"].set_color("none")

    # Handle X limits
    if x_lim is not None:
        ax.set_xlim(x_lim)
    else:
        max_val = max(np.abs(x).max(), np.abs(y).max())
        limit = max_val * zoom
        ax.set_xlim(-limit, limit)

    # Handle Y limits
    if y_lim is not None:
        ax.set_ylim(y_lim)
    else:
        max_val = max(np.abs(x).max(), np.abs(y).max())
        limit = max_val * zoom
        ax.set_ylim(-limit, limit)

plt.show()
