#!/usr/bin/env python3
"""
Small script to plot influence growth per creator from a CSV log.
Requires: pandas, matplotlib
Usage: python3 plot_influence.py influence_logs.csv
"""
import sys
import pandas as pd
import matplotlib.pyplot as plt


def plot(csv_path: str):
    df = pd.read_csv(csv_path, parse_dates=["timestamp"])
    # group by creator and plot total_score over time
    df = df.sort_values("timestamp")
    creators = df["creator"].unique()
    plt.figure(figsize=(8, 4))
    for c in creators:
        sub = df[df["creator"] == c]
        plt.plot(sub["timestamp"], sub["total_score"], marker="o", label=c)
    plt.xlabel("Time")
    plt.ylabel("Total Influence Score")
    plt.title("Influence Growth per Creator")
    plt.legend()
    plt.tight_layout()
    plt.show()


if __name__ == "__main__":
    path = sys.argv[1] if len(sys.argv) > 1 else "influence_logs.csv"
    plot(path)
