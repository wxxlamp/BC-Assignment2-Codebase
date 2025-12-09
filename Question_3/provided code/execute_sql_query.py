import sqlite3
import pandas as pd

def execute_sql_query(query):
    # Load CSV data
    df = pd.read_csv("ethereum_data.csv")
    
    # Create an in-memory SQLite database
    conn = sqlite3.connect(":memory:")
    df.to_sql("eth_prices", conn, index=False, if_exists="replace")
    
    # Execute the query
    result = pd.read_sql_query(query, conn)
    
    # Close the connection
    conn.close()
    return result

# Example structure for the SQL query (modify as needed)
query = """
SELECT * FROM eth_prices
...
...
"""
# Run the query
result = execute_sql_query(query)
print(result)
