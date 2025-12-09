# Problem 3: Ethereum SMA Trading Strategy

## 📊 Overview

This project implements a basic trading strategy using 3-day and 7-day Simple Moving Averages (SMA) on Ethereum's daily price data for the past 150 days.

---

## 🎯 Objectives

1. Fetch Ethereum price data for the last 150 days
2. Calculate 3-day and 7-day Simple Moving Averages
3. Generate buy/sell signals based on SMA crossovers
4. Visualize the strategy with price charts and signals
5. Analyze and describe observations

---

## 📈 Trading Strategy Logic

### Simple Moving Average (SMA)

- **3-Day SMA**: Average of the last 3 days' prices (short-term trend)
- **7-Day SMA**: Average of the last 7 days' prices (medium-term trend)

### Signal Generation

- **Buy Signal** 🟢: When 3-day SMA crosses **above** 7-day SMA
  - Indicates potential uptrend
  - Suggests entering a long position

- **Sell Signal** 🔴: When 3-day SMA crosses **below** 7-day SMA
  - Indicates potential downtrend
  - Suggests exiting or shorting

### Calculation Formula

```
SMA_n = (P1 + P2 + ... + Pn) / n

Where:
- P = Price on each day
- n = Number of days in the window
```

---

## 📊 Visualization

The generated plot includes:

- **Black line**: Ethereum daily price
- **Blue dashed line**: 3-Day SMA
- **Orange dashed line**: 7-Day SMA
- **Green triangles (▲)**: Buy signals
- **Red triangles (▼)**: Sell signals

---

## 🔍 Key Observations

### 1. Signal Alignment
- Buy signals generally appear at the start of upward trends
- Sell signals typically occur when prices begin to decline
- The strategy captures major trend changes reasonably well

### 2. SMA Behavior
- 3-day SMA is more responsive and follows price closely
- 7-day SMA is smoother and represents longer-term trends
- The gap between SMAs indicates trend strength

### 3. Strategy Limitations

**Lagging Indicator**:
- SMAs are based on past prices
- Signals may come after trends have started

**Whipsaws**:
- In sideways markets, frequent false signals may occur
- Can lead to multiple small losses

**No Risk Management**:
- No stop-loss or take-profit levels
- No position sizing strategy
- No consideration of transaction costs

### 4. Potential Improvements

- Add volume analysis for confirmation
- Implement stop-loss and take-profit levels
- Use additional indicators (RSI, MACD)
- Backtest with transaction costs
- Consider longer SMA periods (50-day, 200-day)

---

## 📦 Dependencies

- **requests**: Fetch data from CoinGecko API
- **pandas**: Data manipulation and analysis
- **numpy**: Numerical operations
- **matplotlib**: Data visualization
- **jupyter**: Notebook environment


---

## 📝 Data Source

**API**: CoinGecko API  
**Endpoint**: `https://api.coingecko.com/api/v3/coins/ethereum/market_chart`  
**Parameters**:
- `vs_currency`: USD
- `days`: 150
- `interval`: daily

---

## 📁 Project Files
- `ethereum_trading_strategy.ipynb`: Main analysis notebook
- `ethereum_data.csv`: Raw price data
- `ethereum_with_signals.csv`: Processed data with signals  
- `ethereum_sma_strategy.png`: Strategy visualization

