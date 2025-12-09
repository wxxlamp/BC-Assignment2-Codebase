
# Generating influence growth plot per creator from fan interaction logs
import pandas as pd
import matplotlib.pyplot as plt
import os
import csv
# complex excel could use openpyxl

os.chdir(os.path.dirname(os.path.abspath(__file__)))

# CSV File path
csv_file_path = r"./example.csv"

# use csv.reader to read data
rows = []
with open(csv_file_path, mode="r", newline="", encoding="utf-8") as f:
    reader = csv.reader(f)
    header = next(reader)  # read header
    for row in reader:
        rows.append(row)

# Convert to DataFrame
df = pd.DataFrame(rows, columns=header)

# Convert data types
df["timestamp"] = pd.to_numeric(df["timestamp"])
df["amount"] = pd.to_numeric(df["amount"])

# Group by creator and accumulate amount
plt.figure(figsize=(10,6))
for creator, group in df.groupby("creator"):
    plt.plot(group["timestamp"], group["amount"].cumsum(), marker="o", label=creator)


# Plot settings
# Labels and title
plt.xlabel("Timestamp")
plt.ylabel("Cumulative Influence Growth")
plt.title("Influence Growth per Creator")
plt.legend(title="Creator Address", loc="best")

# Open Grid 
plt.grid(True)
plt.tight_layout()

# Show plot
plt.show()