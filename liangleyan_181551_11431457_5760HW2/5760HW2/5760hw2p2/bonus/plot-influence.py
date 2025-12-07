import pandas as pd
import matplotlib.pyplot as plt

CSV_FILE = "influence_logs.csv"

df = pd.read_csv(CSV_FILE)

# 按 creator 分组画折线
for creator, sub in df.groupby("creator"):
    # 以区块号作为时间轴（也可以换成实际 timestamp）
    sub = sub.sort_values("blockNumber")
    plt.plot(sub["blockNumber"], sub["newScore"], label=creator)

plt.xlabel("Block Number")
plt.ylabel("Influence Score")
plt.title("Influence Growth per Creator (from InfluenceUpdated logs)")
plt.legend()
plt.tight_layout()
plt.show()
