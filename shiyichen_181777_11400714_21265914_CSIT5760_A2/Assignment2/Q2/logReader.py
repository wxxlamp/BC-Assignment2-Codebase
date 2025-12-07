import pandas as pd
import matplotlib.pyplot as plt

# read csv file
csv_path = "logs.csv"
df = pd.read_csv(csv_path)

# analyze timestamp
df["timestamp"] = pd.to_datetime(df["timestamp"])

# sorting by time
df = df.sort_values(by=["creator", "timestamp"])

# draw the line graph
plt.figure(figsize=(8, 5))

for creator, group in df.groupby("creator"):
    plt.plot(
        group["timestamp"],
        group["score"],
        marker="o",
        label=creator[:10] + "..."  # truncated display for long address/username
    )

plt.xlabel("Time")
plt.ylabel("Influence Score")
plt.title("Influence Growth per Creator")
plt.legend()
plt.tight_layout()
plt.show()
