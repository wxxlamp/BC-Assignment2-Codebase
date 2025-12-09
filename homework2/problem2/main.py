# influence_tracker.py
import requests
import csv
import matplotlib.pyplot as plt
import matplotlib.dates as mdates
from datetime import datetime
import time

# ===== 配置 =====
CONTRACT_ADDRESS = "0xAcD8948ceD3522BA839ef68E911159612111Be67"
BLOCKSCOUT_API = "https://eth-sepolia.blockscout.com/api"
EVENT_TOPIC0 = "0x798b0091a4723034912e9709e44d3648844a13048313ae4f9590c21bfc56586b"

def fetch_events():
    params = {
        "module": "logs",
        "action": "getLogs",
        "address": CONTRACT_ADDRESS,
        "topic0": EVENT_TOPIC0,
        "page": 1,
        "offset": 1000  # 最多取1000条
    }
    response = requests.get(BLOCKSCOUT_API, params=params)
    if response.status_code != 200:
        raise Exception(f"API error: {response.status_code}")
    data = response.json()
    if data["status"] != "1":
        print("No events found or API error:", data.get("message", ""))
        return []
    return data["result"]

def decode_event(log):
    # log["topics"][1] 是 indexed 的 creator 地址（带 0x）
    creator = "0x" + log["topics"][1][26:]  # 去掉前缀，保留最后40字符
    # data 字段包含 non-indexed 参数: newScore (uint256) + tier (string)
    data = log["data"][2:]  # 去掉 0x
    # 前 64 字符是 newScore (hex)
    score_hex = data[:64]
    new_score = int(score_hex, 16)
    # 剩下的是动态字符串
    # 先读 offset (通常为 0x20 = 32 bytes)
    offset = int(data[64:128], 16)
    # 实际字符串长度（32字节对齐）
    str_len = int(data[128:192], 16)
    # 字符串内容（UTF-8）
    hex_str = data[192:192 + str_len * 2]
    tier = bytes.fromhex(hex_str).decode('utf-8')
    # 获取时间戳
    block_number = int(log["blockNumber"], 16)
    # 通过 block 获取 timestamp
    ts = get_block_timestamp(block_number)
    return {
        "timestamp": ts,
        "creator": creator,
        "new_score": new_score,
        "tier": tier
    }

def get_block_timestamp(block_num):
    params = {
        "module": "block",
        "action": "getblocknobytime",
        "timestamp": block_num,
        "closest": "before"
    }
    # Blockscout 不直接提供 block timestamp via API easily
    # 改用 etherscan-style block API
    url = f"https://eth-sepolia.blockscout.com/api?module=block&action=getblockreward&blockno={block_num}"
    resp = requests.get(url)
    if resp.status_code == 200:
        try:
            return int(resp.json()["result"]["timeStamp"])
        except:
            pass
    # fallback: estimate (not perfect, but ok for demo)
    return block_num * 12  # ~12 sec/block

def main():
    print("Fetching InfluenceUpdated events...")
    logs = fetch_events()
    if not logs:
        print("No events found. Have you called updateScore()?")
        return

    events = []
    for log in logs:
        try:
            event = decode_event(log)
            events.append(event)
            print(f"[{datetime.fromtimestamp(event['timestamp'])}] {event['creator']} -> Score: {event['new_score']}, Tier: {event['tier']}")
        except Exception as e:
            print("Skip invalid log:", e)
        time.sleep(0.1)  # avoid rate limit

    # 按时间排序
    events.sort(key=lambda x: x["timestamp"])

    # 保存 CSV
    with open("influence_log.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=["timestamp", "creator", "new_score", "tier"])
        writer.writeheader()
        for e in events:
            e["timestamp"] = datetime.fromtimestamp(e["timestamp"]).isoformat()
            writer.writerow(e)

    print("\n✅ Saved to influence_log.csv")

    # 画图（只画第一个 creator）
    if events:
        first_creator = events[0]["creator"]
        creator_events = [e for e in events if e["creator"] == first_creator]
        times = [datetime.fromtimestamp(e["timestamp"]) if isinstance(e["timestamp"], int) else datetime.fromisoformat(e["timestamp"].replace("Z", "+00:00")) for e in creator_events]
        scores = [e["new_score"] for e in creator_events]

        plt.figure(figsize=(10, 5))
        plt.plot(times, scores, marker='o')
        plt.title(f"Influence Growth for {first_creator[:10]}...")
        plt.xlabel("Time")
        plt.ylabel("Influence Score")
        plt.grid(True)
        plt.gca().xaxis.set_major_formatter(mdates.DateFormatter("%m-%d %H:%M"))
        plt.xticks(rotation=45)
        plt.tight_layout()
        plt.savefig("influence_growth.png")
        plt.show()

        print("✅ Plot saved as influence_growth.png")

if __name__ == "__main__":
    main()
    