import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.dates as mdates
from datetime import datetime

# Read the CSV data
df = pd.read_csv('influencer_growth_logs.csv')
df['timestamp'] = pd.to_datetime(df['timestamp'])

# Create figure with subplots
fig = plt.figure(figsize=(16, 10))
fig.suptitle('NFT-Based Influencer Reputation Platform - Growth Analysis', fontsize=16, fontweight='bold')

# Color mapping for creators
creator_colors = {
    'Alice': '#FF6B6B',
    'Bob': '#4ECDC4',
    'Charlie': '#FFD93D',
    'Diana': '#95E1D3',
    'Eve': '#C44569'
}

# 1. Reputation Score Growth Over Time
ax1 = plt.subplot(2, 3, 1)
for creator in df['creator_name'].unique():
    creator_data = df[df['creator_name'] == creator]
    ax1.plot(creator_data['timestamp'], creator_data['reputation_score'], 
             marker='o', linewidth=2, label=creator, color=creator_colors[creator])
ax1.set_xlabel('Date')
ax1.set_ylabel('Reputation Score')
ax1.set_title('Reputation Score Growth Over Time')
ax1.legend()
ax1.grid(True, alpha=0.3)
ax1.xaxis.set_major_formatter(mdates.DateFormatter('%b %Y'))
plt.setp(ax1.xaxis.get_majorticklabels(), rotation=45)

# Add tier threshold lines
ax1.axhline(y=500, color='gray', linestyle='--', alpha=0.5, label='Silver Threshold')
ax1.axhline(y=750, color='gold', linestyle='--', alpha=0.5, label='Gold Threshold')

# 2. Endorsement Count Trends
ax2 = plt.subplot(2, 3, 2)
for creator in df['creator_name'].unique():
    creator_data = df[df['creator_name'] == creator]
    ax2.plot(creator_data['timestamp'], creator_data['endorsement_count'], 
             marker='s', linewidth=2, label=creator, color=creator_colors[creator])
ax2.set_xlabel('Date')
ax2.set_ylabel('Endorsement Count')
ax2.set_title('Endorsement Count Trends')
ax2.legend()
ax2.grid(True, alpha=0.3)
ax2.xaxis.set_major_formatter(mdates.DateFormatter('%b %Y'))
plt.setp(ax2.xaxis.get_majorticklabels(), rotation=45)

# 3. Current Status - Bar Chart Comparison
ax3 = plt.subplot(2, 3, 3)
latest_data = df.groupby('creator_name').last()
x_pos = range(len(latest_data))
colors = [creator_colors[name] for name in latest_data.index]

bars = ax3.bar(x_pos, latest_data['reputation_score'], color=colors, alpha=0.7, edgecolor='black')
ax3.set_xticks(x_pos)
ax3.set_xticklabels(latest_data.index)
ax3.set_ylabel('Current Reputation Score')
ax3.set_title('Current Reputation Score by Creator')
ax3.grid(True, alpha=0.3, axis='y')

# Add tier labels on bars
for i, (idx, row) in enumerate(latest_data.iterrows()):
    ax3.text(i, row['reputation_score'] + 20, row['tier'], 
             ha='center', fontweight='bold', fontsize=10)

# 4. Content Quality vs Engagement Scatter
ax4 = plt.subplot(2, 3, 4)
latest_data = df.groupby('creator_name').last()
for creator in latest_data.index:
    ax4.scatter(latest_data.loc[creator, 'content_quality'], 
                latest_data.loc[creator, 'engagement_score'],
                s=latest_data.loc[creator, 'reputation_score'],
                alpha=0.6, label=creator, color=creator_colors[creator])

ax4.set_xlabel('Content Quality Score')
ax4.set_ylabel('Engagement Score')
ax4.set_title('Content Quality vs Engagement (bubble size = reputation)')
ax4.legend()
ax4.grid(True, alpha=0.3)

# 5. Growth Rate Analysis
ax5 = plt.subplot(2, 3, 5)
for creator in df['creator_name'].unique():
    creator_data = df[df['creator_name'] == creator].copy()
    creator_data['growth_rate'] = creator_data['reputation_score'].diff().fillna(0)
    ax5.plot(creator_data['timestamp'], creator_data['growth_rate'], 
             marker='^', linewidth=2, label=creator, color=creator_colors[creator])

ax5.set_xlabel('Date')
ax5.set_ylabel('Reputation Growth Rate (points/event)')
ax5.set_title('Reputation Growth Rate Over Time')
ax5.legend()
ax5.grid(True, alpha=0.3)
ax5.xaxis.set_major_formatter(mdates.DateFormatter('%b %Y'))
plt.setp(ax5.xaxis.get_majorticklabels(), rotation=45)

# 6. Event Type Distribution
ax6 = plt.subplot(2, 3, 6)
event_counts = df.groupby(['creator_name', 'event_type']).size().unstack(fill_value=0)

# Select most common event types
top_events = ['Registration', 'Endorsement Received', 'Content Quality Updated', 
              'Engagement Increased', 'Multiple Updates']
event_counts_filtered = event_counts[[col for col in top_events if col in event_counts.columns]]

x = range(len(event_counts_filtered.index))
width = 0.15
multiplier = 0

for i, event_type in enumerate(event_counts_filtered.columns):
    offset = width * multiplier
    bars = ax6.bar([p + offset for p in x], event_counts_filtered[event_type], 
                    width, label=event_type, alpha=0.8)
    multiplier += 1

ax6.set_xlabel('Creator')
ax6.set_ylabel('Event Count')
ax6.set_title('Event Type Distribution by Creator')
ax6.set_xticks([p + width * 2 for p in x])
ax6.set_xticklabels(event_counts_filtered.index)
ax6.legend(loc='upper left', fontsize=8)
ax6.grid(True, alpha=0.3, axis='y')

# Adjust layout and save
plt.tight_layout()
plt.savefig('influencer_growth_analysis.png', dpi=300, bbox_inches='tight')
print("Visualization saved as 'influencer_growth_analysis.png'")

# Display statistics
print("\n=== Influencer Platform Statistics ===")
print(f"\nTotal Creators: {df['creator_name'].nunique()}")
print(f"Total Events Logged: {len(df)}")
print(f"Date Range: {df['timestamp'].min()} to {df['timestamp'].max()}")

print("\n--- Current Standings ---")
latest = df.groupby('creator_name').last()[['reputation_score', 'endorsement_count', 'tier']]
latest = latest.sort_values('reputation_score', ascending=False)
print(latest)

print("\n--- Tier Distribution ---")
print(df.groupby('creator_name').last()['tier'].value_counts())

plt.show()
