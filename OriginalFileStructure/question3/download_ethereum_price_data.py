import requests
import pandas as pd


def fetch_market_data(token: str, days: int):
    """
    Fetch daily market data for a given token (e.g., Ethereum 'ethereum')
    over the last N days from CoinGecko API.
    """

    # API endpoint
    url = f"https://api.coingecko.com/api/v3/coins/{token}/market_chart"
    params = {
        "vs_currency": "usd",
        "days": days,
        "interval": "daily"
    }

    # Fetch data
    response = requests.get(url, params=params)
    data = response.json()

    # Process data into DataFrame
    timestamps = [item[0] for item in data['prices']]
    prices = [item[1] for item in data['prices']]
    df = pd.DataFrame({
        "timestamp": pd.to_datetime(timestamps, unit='ms'),
        "price": prices
    })

    # Save to CSV
    df.to_csv("ethereum_data.csv", index=False)
    print("Data fetched and saved as ethereum_data.csv")


# Run this function with the appropriate
# function parameters to get the data.
# Example usage:
# fetch_market_data("ethereum", 150)
