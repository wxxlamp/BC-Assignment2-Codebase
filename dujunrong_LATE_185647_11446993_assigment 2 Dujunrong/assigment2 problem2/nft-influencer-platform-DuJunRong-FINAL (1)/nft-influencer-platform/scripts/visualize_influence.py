#!/usr/bin/env python3
"""
Visualize Influence Growth from CSV Logs
Generates a matplotlib plot showing influence score growth over time for multiple creators.
"""

import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.dates as mdates
from datetime import datetime
import sys

# Set font for better rendering
plt.rcParams['font.family'] = 'DejaVu Sans'
plt.rcParams['font.size'] = 10
plt.rcParams['figure.dpi'] = 150

def load_and_process_data(csv_path):
    """Load CSV data and convert timestamps to datetime."""
    df = pd.read_csv(csv_path)
    df['datetime'] = pd.to_datetime(df['timestamp'], unit='ms')
    return df

def create_influence_growth_plot(df, output_path):
    """Create a line plot showing influence score growth over time."""
    fig, ax = plt.subplots(figsize=(14, 8))
    
    # Define colors for each creator
    colors = {
        'GamerPro': '#3498db',      # Blue
        'FashionQueen': '#e74c3c',  # Red
        'TechGuru': '#2ecc71'       # Green
    }
    
    # Plot each creator's influence growth
    for creator_name in df['creatorName'].unique():
        creator_data = df[df['creatorName'] == creator_name].sort_values('datetime')
        ax.plot(creator_data['datetime'], creator_data['totalScore'], 
                marker='o', linewidth=2.5, markersize=6,
                label=creator_name, color=colors.get(creator_name, '#95a5a6'),
                alpha=0.9)
    
    # Add tier threshold lines
    tier_thresholds = {
        'Bronze': 0,
        'Silver': 1000,
        'Gold': 5000,
        'Platinum': 10000,
        'Diamond': 50000
    }
    
    tier_colors = {
        'Bronze': '#cd7f32',
        'Silver': '#c0c0c0',
        'Gold': '#ffd700',
        'Platinum': '#e5e4e2',
        'Diamond': '#b9f2ff'
    }
    
    for tier_name, threshold in tier_thresholds.items():
        if threshold > 0 and threshold <= df['totalScore'].max() * 1.2:
            ax.axhline(y=threshold, color=tier_colors[tier_name], 
                      linestyle='--', linewidth=1.5, alpha=0.6,
                      label=f'{tier_name} Tier ({threshold:,})')
    
    # Formatting
    ax.set_xlabel('Date', fontsize=12, fontweight='bold')
    ax.set_ylabel('Influence Score', fontsize=12, fontweight='bold')
    ax.set_title('Creator Influence Score Growth Over Time', 
                fontsize=16, fontweight='bold', pad=20)
    
    # Format x-axis to show dates nicely
    ax.xaxis.set_major_formatter(mdates.DateFormatter('%Y-%m-%d'))
    ax.xaxis.set_major_locator(mdates.DayLocator(interval=7))
    plt.xticks(rotation=45, ha='right')
    
    # Format y-axis with thousands separator
    ax.yaxis.set_major_formatter(plt.FuncFormatter(lambda x, p: f'{int(x):,}'))
    
    # Grid and legend
    ax.grid(True, alpha=0.3, linestyle=':', linewidth=0.8)
    ax.legend(loc='upper left', fontsize=10, framealpha=0.95, 
             shadow=True, borderpad=1)
    
    # Set y-axis to start from 0
    ax.set_ylim(bottom=0)
    
    plt.tight_layout()
    plt.savefig(output_path, dpi=150, bbox_inches='tight')
    print(f"✓ Influence growth plot saved to: {output_path}")
    
    return fig

def create_creator_comparison_bar(df, output_path):
    """Create a bar chart comparing final influence scores."""
    fig, ax = plt.subplots(figsize=(10, 6))
    
    # Get final scores for each creator
    final_scores = df.groupby('creatorName')['totalScore'].max().sort_values(ascending=False)
    
    colors = ['#3498db', '#e74c3c', '#2ecc71']
    bars = ax.bar(final_scores.index, final_scores.values, color=colors, alpha=0.8, edgecolor='black', linewidth=1.5)
    
    # Add value labels on bars
    for bar in bars:
        height = bar.get_height()
        ax.text(bar.get_x() + bar.get_width()/2., height,
                f'{int(height):,}',
                ha='center', va='bottom', fontsize=11, fontweight='bold')
    
    # Formatting
    ax.set_xlabel('Creator', fontsize=12, fontweight='bold')
    ax.set_ylabel('Final Influence Score', fontsize=12, fontweight='bold')
    ax.set_title('Final Influence Score Comparison', fontsize=16, fontweight='bold', pad=20)
    
    # Format y-axis
    ax.yaxis.set_major_formatter(plt.FuncFormatter(lambda x, p: f'{int(x):,}'))
    ax.grid(True, axis='y', alpha=0.3, linestyle=':', linewidth=0.8)
    
    plt.tight_layout()
    plt.savefig(output_path, dpi=150, bbox_inches='tight')
    print(f"✓ Creator comparison chart saved to: {output_path}")
    
    return fig

def create_tier_progression_plot(df, output_path):
    """Create a plot showing tier progression over time."""
    fig, ax = plt.subplots(figsize=(14, 6))
    
    # Map tiers to numeric values for plotting
    tier_mapping = {
        'Bronze': 1,
        'Silver': 2,
        'Gold': 3,
        'Platinum': 4,
        'Diamond': 5
    }
    
    colors = {
        'GamerPro': '#3498db',
        'FashionQueen': '#e74c3c',
        'TechGuru': '#2ecc71'
    }
    
    for creator_name in df['creatorName'].unique():
        creator_data = df[df['creatorName'] == creator_name].sort_values('datetime')
        creator_data['tier_numeric'] = creator_data['tier'].map(tier_mapping)
        
        ax.plot(creator_data['datetime'], creator_data['tier_numeric'],
                marker='o', linewidth=2.5, markersize=7,
                label=creator_name, color=colors.get(creator_name, '#95a5a6'),
                alpha=0.9, drawstyle='steps-post')
    
    # Formatting
    ax.set_xlabel('Date', fontsize=12, fontweight='bold')
    ax.set_ylabel('Influence Tier', fontsize=12, fontweight='bold')
    ax.set_title('Creator Tier Progression Over Time', fontsize=16, fontweight='bold', pad=20)
    
    # Set y-axis ticks to tier names
    ax.set_yticks(list(tier_mapping.values()))
    ax.set_yticklabels(list(tier_mapping.keys()))
    ax.set_ylim(0.5, 5.5)
    
    # Format x-axis
    ax.xaxis.set_major_formatter(mdates.DateFormatter('%Y-%m-%d'))
    ax.xaxis.set_major_locator(mdates.DayLocator(interval=7))
    plt.xticks(rotation=45, ha='right')
    
    # Grid and legend
    ax.grid(True, alpha=0.3, linestyle=':', linewidth=0.8)
    ax.legend(loc='upper left', fontsize=10, framealpha=0.95, shadow=True)
    
    plt.tight_layout()
    plt.savefig(output_path, dpi=150, bbox_inches='tight')
    print(f"✓ Tier progression plot saved to: {output_path}")
    
    return fig

def main():
    csv_path = './data/influence-growth.csv'
    
    print("Loading influence growth data...")
    df = load_and_process_data(csv_path)
    
    print(f"Loaded {len(df)} data points for {df['creatorName'].nunique()} creators\n")
    
    # Create visualizations
    print("Generating visualizations...")
    create_influence_growth_plot(df, './data/influence-growth-plot.png')
    create_creator_comparison_bar(df, './data/creator-comparison.png')
    create_tier_progression_plot(df, './data/tier-progression.png')
    
    print("\n✓ All visualizations generated successfully!")
    
    # Print summary statistics
    print("\n" + "="*60)
    print("SUMMARY STATISTICS")
    print("="*60)
    for creator in df['creatorName'].unique():
        creator_data = df[df['creatorName'] == creator]
        final_score = creator_data['totalScore'].max()
        final_tier = creator_data[creator_data['totalScore'] == final_score]['tier'].iloc[0]
        print(f"{creator}:")
        print(f"  Final Score: {final_score:,}")
        print(f"  Final Tier: {final_tier}")
        print(f"  Data Points: {len(creator_data)}")
        print()

if __name__ == "__main__":
    main()
