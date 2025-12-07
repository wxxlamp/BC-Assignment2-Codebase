import requests
import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.dates as mdates

def fetch_market_data(token, days):
    """从 CoinGecko API 获取市场数据并保存到 CSV"""
    url = f"https://api.coingecko.com/api/v3/coins/{token}/market_chart"
    params = {"vs_currency": "usd", "days": days, "interval": "daily"}
    
    try:
        response = requests.get(url, params=params)
        response.raise_for_status() # 检查HTTP错误
        data = response.json()
    except requests.exceptions.RequestException as e:
        print(f"Error fetching data: {e}")
        return None

    # 提取时间戳和价格
    timestamps = [item[0] for item in data.get('prices', [])]
    prices = [item[1] for item in data.get('prices', [])]
    
    # 创建 DataFrame
    df = pd.DataFrame({"timestamp": pd.to_datetime(timestamps, unit='ms'), "price": prices})
    
    # 保存到 CSV
    df.to_csv("ethereum_data.csv", index=False)
    print("Data fetched and saved as ethereum_data.csv")
    return df

# 运行数据获取函数
# **注意：只运行一次获取数据，之后可以注释掉这行**
eth_data = fetch_market_data('ethereum', 150)

# --- 阶段 B: 计算 SMA 和交易信号 ---

# 如果数据没有成功获取，尝试从 CSV 文件中加载
if eth_data is None:
    try:
        eth_data = pd.read_csv("ethereum_data.csv", parse_dates=['timestamp'])
    except FileNotFoundError:
        print("错误：未找到数据文件。请确保阶段 A 成功运行。")
        exit()

# 1. 计算移动平均线
eth_data['SMA3'] = eth_data['price'].rolling(window=3).mean()
eth_data['SMA7'] = eth_data['price'].rolling(window=7).mean()

# 2. 生成信号
# 初始化 Signal 列：1.0 表示 SMA3 > SMA7，0.0 表示 SMA3 <= SMA7
eth_data['Signal'] = 0.0
eth_data['Signal'][eth_data['SMA3'] > eth_data['SMA7']] = 1.0

# 计算 Position 列，diff() 用于找到信号发生变化的行
# Position == 1.0 (从 0 到 1) -> 买入交叉
# Position == -1.0 (从 1 到 0) -> 卖出交叉
eth_data['Position'] = eth_data['Signal'].diff()

# 将 DataFrame 的 timestamp 设置为索引
eth_data.set_index('timestamp', inplace=True)
eth_data = eth_data.dropna() # 移除包含 NaN 的行（SMA计算的最初几天）

# 标记买入和卖出点的价格
# 买入点：当 Position 从 0 变为 1 时，在 price 列记录价格，否则为 NaN
eth_data['Buy'] = eth_data[eth_data['Position'] == 1.0]['price']

# 卖出点：当 Position 从 1 变为 -1 时，在 price 列记录价格，否则为 NaN
eth_data['Sell'] = eth_data[eth_data['Position'] == -1.0]['price']

print("\nSMA 和信号计算完成。")

# --- 阶段 C: 可视化策略 ---

plt.figure(figsize=(14, 7))

# 1. 绘制每日以太坊价格线
plt.plot(eth_data.index, eth_data['price'], label='Ethereum Price', color='blue', linewidth=2, alpha=0.6)

# 2. 绘制 3 日和 7 日 SMA 线
plt.plot(eth_data.index, eth_data['SMA3'], label='3-Day SMA', color='orange', linewidth=1.5)
plt.plot(eth_data.index, eth_data['SMA7'], label='7-Day SMA', color='purple', linewidth=1.5)

# 3. 标记买入和卖出信号
# 买入信号：绿色三角形
plt.scatter(eth_data.index, eth_data['Buy'], label='Buy Signal', marker='^', color='green', s=100) 
# 卖出信号：红色倒三角形
plt.scatter(eth_data.index, eth_data['Sell'], label='Sell Signal', marker='v', color='red', s=100) 

# 添加图表美化元素
plt.title('Ethereum Price and 3/7-Day SMA Trading Strategy', fontsize=16)
plt.xlabel('Date', fontsize=12)
plt.ylabel('Price in USD', fontsize=12)

# 设置 X 轴日期格式
locator = mdates.DayLocator(interval=30)
formatter = mdates.DateFormatter('%Y-%m-%d')
plt.gca().xaxis.set_major_locator(locator)
plt.gca().xaxis.set_major_formatter(formatter)
plt.gcf().autofmt_xdate() 

plt.legend(loc='upper left')
plt.grid(True, linestyle='--', alpha=0.5)

# 显示图表
plt.show()

print("\n图表已生成。")