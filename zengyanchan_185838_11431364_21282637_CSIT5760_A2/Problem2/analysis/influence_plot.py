import sys
import pandas as pd
import matplotlib.pyplot as plt

# === Usage ===
# python influence_plot.py [path_to_csv] [output_png]
csv_path = sys.argv[1] if len(sys.argv) > 1 else "influence_logs.csv"
out_path = sys.argv[2] if len(sys.argv) > 2 else "influence_growth.png"

# === Load and prepare data ===
df = pd.read_csv(csv_path)
required_cols = {"creator", "timestamp", "score"}
if not required_cols.issubset(df.columns):
    raise SystemExit(f"❌ CSV must contain columns: {required_cols}")

df["timestamp"] = pd.to_datetime(df["timestamp"], errors="coerce")
df = df.dropna(subset=["timestamp"]).sort_values(["creator", "timestamp"])

# === Plot ===
plt.figure(figsize=(9, 5))

for creator, g in df.groupby("creator"):
    plt.plot(
        g["timestamp"],
        g["score"],
        marker="o",
        linewidth=2,
        markersize=5,
        label=str(creator)
    )

# === Tier threshold lines (Bronze/Silver/Gold) ===
plt.axhline(500, color="gray", linestyle="--", linewidth=1, label="Silver Tier (500)")
plt.axhline(1000, color="gold", linestyle="--", linewidth=1, label="Gold Tier (1000)")

# === Labels, style ===
plt.title("Influence Growth per Creator", fontsize=14, fontweight="bold")
plt.xlabel("Time", fontsize=12)
plt.ylabel("Influence Score", fontsize=12)
plt.legend(title="Creator", fontsize=9)
plt.grid(True, linestyle="--", alpha=0.4)
plt.tight_layout()

# === Save ===
plt.savefig(out_path, dpi=200)
print(f"✅ Saved plot to {out_path}")
