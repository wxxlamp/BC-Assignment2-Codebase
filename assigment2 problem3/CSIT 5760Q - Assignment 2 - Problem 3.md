# CSIT 5760Q - Assignment 2 - Problem 3

## Ethereum Trading Strategy Using Simple Moving Averages (SMA)

This project implements a basic trading strategy using 3-day and 7-day simple moving averages (SMA) on Ethereum's daily price data for 150 days before November 1, 2025.

**⚠️ Disclaimer:** This is an extremely basic trading strategy for educational purposes only. Please do not use it for real-world trading.

---

## 📁 Project Files

### Main Submission File
- **`ethereum_sma_trading_strategy_executed.ipynb`** - Complete Jupyter Notebook with executed cells and outputs (SUBMIT THIS FILE)

### Alternative Files
- **`ethereum_sma_trading_strategy.ipynb`** - Clean Jupyter Notebook template without outputs (can be re-executed)

### Supporting Files
- **`ethereum_data.csv`** - Raw Ethereum price data (150 days from June 5 to November 1, 2025)
- **`ethereum_sma_strategy.png`** - Visualization chart showing price, SMAs, and buy/sell signals
- **`observations_analysis.md`** - Detailed written analysis and observations
- **`run_analysis_from_csv.py`** - Python script version of the analysis (for reference)
- **`fetch_historical_data.py`** - Script to fetch historical data for specific date range

---

## 📊 Analysis Summary

### Data Overview
- **Time Period**: June 5, 2025 to November 1, 2025 (150 days)
- **Price Range**: $2,227.43 - $4,829.23
- **Average Price**: $3,713.91
- **Volatility (Std Dev)**: $772.71 (20.8% of average)

### Trading Signals
- **Total Buy Signals**: 11
- **Total Sell Signals**: 11
- **Total Trading Actions**: 22
- **Signal Frequency**: Approximately one signal every 6.8 days

### Strategy Logic
- **Buy Signal**: Generated when 3-day SMA crosses above 7-day SMA (uptrend indication)
- **Sell Signal**: Generated when 3-day SMA crosses below 7-day SMA (downtrend indication)

---

## 🎯 Key Findings

### Strengths
✅ Successfully captured major uptrend from late June to August (~100% gain)
✅ Balanced signal distribution (11 buy, 11 sell) avoiding directional bias
✅ Responsive to price changes with short-term moving averages
✅ Clear visual representation of trend direction

### Limitations
❌ **Lagging Nature**: Signals generated after trends have begun
❌ **Whipsaw Effect**: Frequent false signals during consolidation (August-October)
❌ **No Risk Management**: Lacks stop-loss and position sizing
❌ **Context Ignorance**: Doesn't consider news, fundamentals, or market conditions

---

## 📈 Market Phase Analysis

### Phase 1: Initial Volatility and Decline (June 5-26)
- Price declined from ~$2,610 to ~$2,227
- One whipsaw signal pair (buy June 11, sell June 15)
- Successfully identified bottom with buy signal on June 26

### Phase 2: Strong Uptrend (June 27 - August 17)
- Powerful rally from ~$2,400 to ~$4,800 (100% gain)
- June 26 buy signal captured most of this move
- **Best performance period for the strategy**

### Phase 3: High Volatility Consolidation (August 18 - October 14)
- Price oscillated between $4,000 and $4,800
- Generated 8 signals (4 buy, 4 sell) indicating choppy conditions
- **Most challenging period with frequent whipsaws**

### Phase 4: Increased Volatility with Downward Bias (October 15 - November 1)
- Continued volatility with prices trending lower to ~$3,800
- Multiple alternating signals with mixed results
- Final sell signal on October 31 suggesting continued weakness

---

## 🛠️ Technical Implementation

### Libraries Used
- **requests**: API data fetching
- **pandas**: Data manipulation and analysis
- **matplotlib**: Data visualization
- **numpy**: Numerical operations

### Data Source
- **API**: CoinGecko API (free tier)
- **Endpoint**: `/api/v3/coins/ethereum/market_chart/range`
- **Parameters**: USD currency, custom date range (June 5 - November 1, 2025)

### Calculation Method
- **SMA Calculation**: Pandas `rolling()` function with windows of 3 and 7 days
- **Signal Detection**: Position difference calculation to identify crossover points
- **Crossover Logic**: Buy when 3-day SMA crosses above 7-day SMA, sell when it crosses below

---

## 📝 How to Use

### Option 1: Submit the Executed Notebook (Recommended)
Simply submit `ethereum_sma_trading_strategy_executed.ipynb` - it already contains all outputs and visualizations.

### Option 2: Run the Analysis from CSV
```bash
python3 run_analysis_from_csv.py
```
This will use the existing `ethereum_data.csv` file and regenerate the analysis and visualization.

### Option 3: Fetch Fresh Data
```bash
python3 fetch_historical_data.py
python3 run_analysis_from_csv.py
```
This will fetch new data from the API for the specified date range.

---

## 💡 Recommendations for Improvement

To enhance this basic strategy for real-world application:

1. **Add Confirmation Indicators**: RSI, MACD, volume analysis to filter false signals

2. **Implement Risk Management**: 
   - Stop-loss orders (e.g., 5-7% below entry)
   - Position sizing based on volatility
   - Take-profit targets at resistance levels

3. **Filter Market Conditions**: 
   - Use 50-day and 200-day MAs for overall trend
   - Only trade in direction of major trend

4. **Optimize Parameters**: 
   - Backtest different SMA periods (5/15, 10/20, etc.)
   - Test across different timeframes

5. **Consider Transaction Costs**: 
   - Account for trading fees (0.1-0.5% per trade)
   - Factor in slippage during volatile periods

6. **Add Fundamental Analysis**: 
   - Monitor Ethereum network metrics
   - Track development updates and upgrades
   - Consider broader crypto market sentiment

---

## 📚 Learning Outcomes

This assignment demonstrates:
- ✓ Fetching historical cryptocurrency data from APIs
- ✓ Time series analysis with moving averages
- ✓ Signal generation using crossover strategies
- ✓ Data visualization with matplotlib
- ✓ Critical evaluation of trading strategy effectiveness
- ✓ Understanding technical analysis limitations
- ✓ Importance of risk management in trading

---

## 📊 Performance Summary

**Best Trade Opportunity**: 
- Buy signal on June 26, 2025 at $2,417.23
- Potential exit near peak around $4,800
- Theoretical gain: ~98% (before fees)

**Most Challenging Period**:
- August 18 - October 14, 2025
- 8 signals in ~2 months
- Sideways market with high volatility
- Likely resulted in multiple small losses

**Overall Observation**:
The strategy works exceptionally well in trending markets but struggles significantly during consolidation and choppy conditions. Transaction costs would substantially impact profitability during high-frequency signal periods.

---

## 🔗 References

- [CoinGecko API Documentation](https://www.coingecko.com/en/api/documentation)
- [Pandas Documentation](https://pandas.pydata.org/docs/)
- [Matplotlib Documentation](https://matplotlib.org/stable/contents.html)
- [Simple Moving Average (Investopedia)](https://www.investopedia.com/terms/s/sma.asp)
- [Technical Analysis of Financial Markets](https://www.investopedia.com/terms/t/technicalanalysis.asp)

---

## 👤 Author Information

**Course**: CSIT 5760Q - Blockchain and Smart Contracts
**Assignment**: Assignment 2 - Problem 3
**Date**: November 2025
**Data Period**: June 5, 2025 - November 1, 2025 (150 days)

---

## ⚠️ Important Disclaimer

This is a basic educational exercise and should **NOT** be used for actual trading decisions without:

- Substantial additional research and strategy development
- Comprehensive backtesting across multiple market conditions
- Proper risk management implementation (stop-losses, position sizing)
- Paper trading validation before using real capital
- Professional financial advice

Cryptocurrency markets are extremely volatile and risky. The 100%+ gains shown in this analysis come with equally significant downside risks. Only trade with capital you can afford to lose completely. Past performance does not guarantee future results.

**Key Risk Factors**:
- High volatility (20.8% standard deviation)
- Lagging indicators miss optimal entry/exit points
- Whipsaw losses during consolidation periods
- No protection against black swan events
- Regulatory and technological risks specific to cryptocurrencies
