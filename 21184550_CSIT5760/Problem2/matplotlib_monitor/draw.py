import pandas as pd
import matplotlib.pyplot as plt

# 1. Load CSV logs
df = pd.read_csv(r"C:\Users\htjol\Desktop\作业\21184550_CSIT5760\Problem2\matplotlib_monitor\influence_logs.csv")

# 2. Convert timestamp to something plottable (optional)
# If you use ISO timestamps, uncomment this:
# df["timestamp"] = pd.to_datetime(df["timestamp"])

# 3. Sort by time in case logs are unordered
df = df.sort_values(by=["creator", "timestamp"])

# 4. Plot influence growth per creator
plt.figure()

for creator, group in df.groupby("creator"):
    plt.plot(group["timestamp"], group["score"], marker="o", label=creator)

plt.xlabel("Time")
plt.ylabel("Influence score")
plt.title("Influence growth per creator")
plt.legend()
plt.xticks(rotation=45)
plt.tight_layout()

plt.savefig("influence_growth.png")
plt.show()
