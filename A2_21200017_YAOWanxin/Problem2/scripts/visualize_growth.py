#!/usr/bin/env python3
"""
Influence Growth Visualization Script
Generates charts showing creator influence score growth over time using Matplotlib.
Reads data from CSV files exported by extract_events.py
"""

import pandas as pd
import matplotlib.pyplot as plt
import matplotlib.dates as mdates
from pathlib import Path
from datetime import datetime
import sys


def load_influence_data(filepath='data/influence_updates.csv'):
    """Load influence update data from CSV"""
    try:
        df = pd.read_csv(filepath)
        df['timestamp'] = pd.to_datetime(df['timestamp'])
        df = df.sort_values('timestamp')
        return df
    except FileNotFoundError:
        print(f"ERROR: File not found: {filepath}")
        print("Please run extract_events.py first to generate the CSV data.")
        sys.exit(1)


def load_tier_data(filepath='data/tier_changes.csv'):
    """Load tier change data from CSV"""
    try:
        df = pd.read_csv(filepath)
        df['timestamp'] = pd.to_datetime(df['timestamp'])
        df = df.sort_values('timestamp')
        return df
    except FileNotFoundError:
        print(f"WARNING: Tier changes file not found: {filepath}")
        return pd.DataFrame()


def plot_overall_growth(df, output_dir):
    """Plot overall influence growth across all creators"""
    fig, ax = plt.subplots(figsize=(12, 6))
    
    # Group by creator and plot each creator's growth
    creators = df['creator'].unique()
    
    for creator in creators:
        creator_data = df[df['creator'] == creator].copy()
        # Shorten address for legend
        short_addr = f"{creator[:6]}...{creator[-4:]}"
        ax.plot(creator_data['timestamp'], creator_data['new_score'], 
                marker='o', label=short_addr, linewidth=2, markersize=4)
    
    ax.set_xlabel('Time', fontsize=12)
    ax.set_ylabel('Influence Score', fontsize=12)
    ax.set_title('Creator Influence Score Growth Over Time', fontsize=14, fontweight='bold')
    ax.legend(loc='best', fontsize=9)
    ax.grid(True, alpha=0.3)
    
    # Format x-axis dates
    ax.xaxis.set_major_formatter(mdates.DateFormatter('%Y-%m-%d %H:%M'))
    plt.xticks(rotation=45, ha='right')
    
    plt.tight_layout()
    output_path = output_dir / 'overall_growth.png'
    plt.savefig(output_path, dpi=300, bbox_inches='tight')
    print(f"Saved: {output_path}")
    plt.close()


def plot_individual_creators(df, output_dir, top_n=5):
    """Plot individual growth charts for top N creators"""
    # Get top creators by final score
    final_scores = df.groupby('creator')['new_score'].last().sort_values(ascending=False)
    top_creators = final_scores.head(top_n).index
    
    fig, axes = plt.subplots(len(top_creators), 1, figsize=(12, 4*len(top_creators)))
    
    if len(top_creators) == 1:
        axes = [axes]
    
    for idx, creator in enumerate(top_creators):
        creator_data = df[df['creator'] == creator].copy()
        short_addr = f"{creator[:6]}...{creator[-4:]}"
        
        ax = axes[idx]
        ax.plot(creator_data['timestamp'], creator_data['new_score'], 
                marker='o', color='#2E86AB', linewidth=2.5, markersize=6)
        ax.fill_between(creator_data['timestamp'], creator_data['new_score'], 
                        alpha=0.3, color='#2E86AB')
        
        ax.set_xlabel('Time', fontsize=11)
        ax.set_ylabel('Influence Score', fontsize=11)
        ax.set_title(f'Creator {short_addr} - Influence Growth', fontsize=12, fontweight='bold')
        ax.grid(True, alpha=0.3)
        
        # Format x-axis dates
        ax.xaxis.set_major_formatter(mdates.DateFormatter('%Y-%m-%d %H:%M'))
        plt.setp(ax.xaxis.get_majorticklabels(), rotation=45, ha='right')
        
        # Add final score annotation
        final_score = creator_data['new_score'].iloc[-1]
        ax.annotate(f'Final: {final_score}', 
                   xy=(creator_data['timestamp'].iloc[-1], final_score),
                   xytext=(10, 10), textcoords='offset points',
                   bbox=dict(boxstyle='round,pad=0.5', fc='yellow', alpha=0.7),
                   fontsize=10, fontweight='bold')
    
    plt.tight_layout()
    output_path = output_dir / 'individual_creators.png'
    plt.savefig(output_path, dpi=300, bbox_inches='tight')
    print(f"Saved: {output_path}")
    plt.close()


def plot_score_distribution(df, output_dir):
    """Plot distribution of current scores across creators"""
    # Get latest score for each creator
    latest_scores = df.groupby('creator')['new_score'].last()
    
    fig, ax = plt.subplots(figsize=(10, 6))
    
    ax.hist(latest_scores, bins=20, color='#A23B72', alpha=0.7, edgecolor='black')
    ax.set_xlabel('Influence Score', fontsize=12)
    ax.set_ylabel('Number of Creators', fontsize=12)
    ax.set_title('Distribution of Creator Influence Scores', fontsize=14, fontweight='bold')
    ax.grid(True, alpha=0.3, axis='y')
    
    # Add statistics
    mean_score = latest_scores.mean()
    median_score = latest_scores.median()
    ax.axvline(mean_score, color='red', linestyle='--', linewidth=2, label=f'Mean: {mean_score:.1f}')
    ax.axvline(median_score, color='green', linestyle='--', linewidth=2, label=f'Median: {median_score:.1f}')
    ax.legend()
    
    plt.tight_layout()
    output_path = output_dir / 'score_distribution.png'
    plt.savefig(output_path, dpi=300, bbox_inches='tight')
    print(f"Saved: {output_path}")
    plt.close()


def plot_tier_progression(df_influence, df_tier, output_dir):
    """Plot tier progression over time"""
    if df_tier.empty:
        print("Skipping tier progression chart (no tier change data)")
        return
    
    fig, ax = plt.subplots(figsize=(12, 6))
    
    # Define tier levels for plotting
    tier_levels = {'Newbie': 0, 'Bronze': 1, 'Silver': 2, 'Gold': 3}
    
    creators = df_tier['creator'].unique()
    
    for creator in creators:
        creator_tiers = df_tier[df_tier['creator'] == creator].copy()
        short_addr = f"{creator[:6]}...{creator[-4:]}"
        
        # Convert tiers to numeric levels
        creator_tiers['tier_level'] = creator_tiers['new_tier'].map(tier_levels)
        
        ax.plot(creator_tiers['timestamp'], creator_tiers['tier_level'], 
                marker='o', label=short_addr, linewidth=2, markersize=6)
    
    ax.set_xlabel('Time', fontsize=12)
    ax.set_ylabel('Tier Level', fontsize=12)
    ax.set_yticks([0, 1, 2, 3])
    ax.set_yticklabels(['Newbie', 'Bronze', 'Silver', 'Gold'])
    ax.set_title('Creator Tier Progression Over Time', fontsize=14, fontweight='bold')
    ax.legend(loc='best', fontsize=9)
    ax.grid(True, alpha=0.3)
    
    # Format x-axis dates
    ax.xaxis.set_major_formatter(mdates.DateFormatter('%Y-%m-%d %H:%M'))
    plt.xticks(rotation=45, ha='right')
    
    plt.tight_layout()
    output_path = output_dir / 'tier_progression.png'
    plt.savefig(output_path, dpi=300, bbox_inches='tight')
    print(f"Saved: {output_path}")
    plt.close()


def plot_activity_timeline(df, output_dir):
    """Plot activity timeline showing update frequency"""
    fig, ax = plt.subplots(figsize=(12, 6))
    
    # Count updates per day
    df['date'] = df['timestamp'].dt.date
    daily_updates = df.groupby('date').size()
    
    ax.bar(daily_updates.index, daily_updates.values, color='#F18F01', alpha=0.7, edgecolor='black')
    ax.set_xlabel('Date', fontsize=12)
    ax.set_ylabel('Number of Score Updates', fontsize=12)
    ax.set_title('Platform Activity Timeline', fontsize=14, fontweight='bold')
    ax.grid(True, alpha=0.3, axis='y')
    
    plt.xticks(rotation=45, ha='right')
    plt.tight_layout()
    output_path = output_dir / 'activity_timeline.png'
    plt.savefig(output_path, dpi=300, bbox_inches='tight')
    print(f"Saved: {output_path}")
    plt.close()


def generate_summary_stats(df_influence, df_tier):
    """Generate and print summary statistics"""
    print("\n" + "=" * 60)
    print("SUMMARY STATISTICS")
    print("=" * 60)
    
    total_creators = df_influence['creator'].nunique()
    total_updates = len(df_influence)
    total_tier_changes = len(df_tier)
    
    print(f"\nTotal Creators: {total_creators}")
    print(f"Total Score Updates: {total_updates}")
    print(f"Total Tier Changes: {total_tier_changes}")
    
    if total_creators > 0:
        avg_updates_per_creator = total_updates / total_creators
        print(f"Average Updates per Creator: {avg_updates_per_creator:.2f}")
    
    # Score statistics
    latest_scores = df_influence.groupby('creator')['new_score'].last()
    print(f"\nScore Statistics:")
    print(f"  Mean Score: {latest_scores.mean():.2f}")
    print(f"  Median Score: {latest_scores.median():.2f}")
    print(f"  Min Score: {latest_scores.min()}")
    print(f"  Max Score: {latest_scores.max()}")
    
    # Top creators
    print(f"\nTop 5 Creators by Score:")
    top_creators = latest_scores.sort_values(ascending=False).head(5)
    for idx, (creator, score) in enumerate(top_creators.items(), 1):
        short_addr = f"{creator[:6]}...{creator[-4:]}"
        print(f"  {idx}. {short_addr}: {score}")
    
    print("\n" + "=" * 60)


def main():
    """Main execution function"""
    print("=" * 60)
    print("Influencer Reputation Platform - Growth Visualization")
    print("=" * 60)
    
    # Load data
    print("\nLoading data...")
    df_influence = load_influence_data()
    df_tier = load_tier_data()
    
    print(f"Loaded {len(df_influence)} influence updates")
    print(f"Loaded {len(df_tier)} tier changes")
    
    if len(df_influence) == 0:
        print("\nNo data to visualize. Please ensure events have been extracted.")
        return
    
    # Create output directory
    output_dir = Path('visualizations')
    output_dir.mkdir(exist_ok=True)
    
    # Generate visualizations
    print("\nGenerating visualizations...")
    plot_overall_growth(df_influence, output_dir)
    plot_individual_creators(df_influence, output_dir)
    plot_score_distribution(df_influence, output_dir)
    plot_activity_timeline(df_influence, output_dir)
    
    if not df_tier.empty:
        plot_tier_progression(df_influence, df_tier, output_dir)
    
    # Generate summary statistics
    generate_summary_stats(df_influence, df_tier)
    
    print("\n" + "=" * 60)
    print(f"Visualization complete! Charts saved to {output_dir}/")
    print("=" * 60)


if __name__ == '__main__':
    main()
