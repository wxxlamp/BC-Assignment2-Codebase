"""
Influence Growth Visualization for NFT-Based Influencer Platform
Bonus Deliverable for Problem 2
"""

import matplotlib.pyplot as plt
import pandas as pd
import numpy as np
from datetime import datetime, timedelta

# Sample data simulating creator influence growth over time
# In production, this would be fetched from blockchain events

def generate_sample_data():
    """Generate sample influence growth data for demonstration"""
    
    # Time range: 30 days
    dates = pd.date_range(start='2025-11-01', periods=30, freq='D')
    
    # Creator 1: Alice (Gaming) - Steady organic growth
    alice_scores = np.cumsum(np.random.randint(20, 50, 30))
    
    # Creator 2: Bob (Art) - Spike from viral content
    bob_base = np.cumsum(np.random.randint(10, 30, 30))
    bob_spike = np.zeros(30)
    bob_spike[15:20] = [200, 300, 250, 150, 100]  # Viral spike
    bob_scores = bob_base + bob_spike
    
    # Creator 3: Charlie (Music) - Donation-driven growth
    charlie_scores = np.cumsum(np.random.randint(5, 20, 30))
    charlie_scores[10] += 500  # Large donation
    charlie_scores[20] += 800  # Another large donation
    charlie_scores = np.cumsum(np.diff(charlie_scores, prepend=0))
    
    return pd.DataFrame({
        'Date': dates,
        'Alice (Gaming)': alice_scores,
        'Bob (Art)': bob_scores,
        'Charlie (Music)': charlie_scores
    })

def plot_influence_growth(df):
    """Plot 1: Influence Score Over Time (Line Chart)"""
    
    plt.figure(figsize=(12, 6))
    
    plt.plot(df['Date'], df['Alice (Gaming)'], 
             marker='o', linewidth=2, label='Alice (Gaming)', color='#FF6B6B')
    plt.plot(df['Date'], df['Bob (Art)'], 
             marker='s', linewidth=2, label='Bob (Art)', color='#4ECDC4')
    plt.plot(df['Date'], df['Charlie (Music)'], 
             marker='^', linewidth=2, label='Charlie (Music)', color='#95E1D3')
    
    # Add tier threshold lines
    plt.axhline(y=1000, color='silver', linestyle='--', alpha=0.7, label='Silver Tier (1,000)')
    plt.axhline(y=5000, color='gold', linestyle='--', alpha=0.7, label='Gold Tier (5,000)')
    
    plt.xlabel('Date', fontsize=12, fontweight='bold')
    plt.ylabel('Influence Score', fontsize=12, fontweight='bold')
    plt.title('Creator Influence Growth Over Time', fontsize=14, fontweight='bold', pad=20)
    plt.legend(loc='upper left', framealpha=0.9)
    plt.grid(True, alpha=0.3)
    plt.tight_layout()
    
    plt.savefig('visualization/influence_growth_timeline.png', dpi=300, bbox_inches='tight')
    print("✓ Saved: influence_growth_timeline.png")
    plt.close()

def plot_tier_distribution():
    """Plot 2: Current Tier Distribution (Pie Chart)"""
    
    # Sample tier distribution
    tiers = ['Bronze', 'Silver', 'Gold']
    counts = [45, 30, 25]  # Percentage of creators in each tier
    colors = ['#CD7F32', '#C0C0C0', '#FFD700']
    explode = (0.05, 0.05, 0.1)  # Explode Gold tier
    
    plt.figure(figsize=(8, 8))
    
    wedges, texts, autotexts = plt.pie(counts, 
                                        labels=tiers,
                                        colors=colors,
                                        autopct='%1.1f%%',
                                        explode=explode,
                                        shadow=True,
                                        startangle=90,
                                        textprops={'fontsize': 12, 'fontweight': 'bold'})
    
    # Make percentage text white
    for autotext in autotexts:
        autotext.set_color('white')
        autotext.set_fontsize(14)
    
    plt.title('Creator Tier Distribution', fontsize=14, fontweight='bold', pad=20)
    plt.tight_layout()
    
    plt.savefig('visualization/tier_distribution.png', dpi=300, bbox_inches='tight')
    print("✓ Saved: tier_distribution.png")
    plt.close()

def plot_interaction_breakdown():
    """Plot 3: Interaction Type Breakdown (Bar Chart)"""
    
    interaction_types = ['Likes', 'Comments', 'Shares', 'Donations', 'Token Boosts']
    counts = [1250, 380, 520, 85, 45]
    colors = ['#FF6B6B', '#4ECDC4', '#95E1D3', '#F38181', '#AA96DA']
    
    plt.figure(figsize=(10, 6))
    
    bars = plt.bar(interaction_types, counts, color=colors, alpha=0.8, edgecolor='black', linewidth=1.5)
    
    # Add value labels on bars
    for bar in bars:
        height = bar.get_height()
        plt.text(bar.get_x() + bar.get_width()/2., height,
                f'{int(height)}',
                ha='center', va='bottom', fontsize=11, fontweight='bold')
    
    plt.xlabel('Interaction Type', fontsize=12, fontweight='bold')
    plt.ylabel('Total Count', fontsize=12, fontweight='bold')
    plt.title('Platform Interaction Breakdown', fontsize=14, fontweight='bold', pad=20)
    plt.grid(axis='y', alpha=0.3)
    plt.tight_layout()
    
    plt.savefig('visualization/interaction_breakdown.png', dpi=300, bbox_inches='tight')
    print("✓ Saved: interaction_breakdown.png")
    plt.close()

def plot_creator_comparison():
    """Plot 4: Creator Comparison (Grouped Bar Chart)"""
    
    creators = ['Alice', 'Bob', 'Charlie']
    likes = [450, 380, 420]
    shares = [180, 220, 120]
    donations = [35, 25, 25]
    
    x = np.arange(len(creators))
    width = 0.25
    
    plt.figure(figsize=(10, 6))
    
    plt.bar(x - width, likes, width, label='Likes', color='#FF6B6B', alpha=0.8)
    plt.bar(x, shares, width, label='Shares', color='#4ECDC4', alpha=0.8)
    plt.bar(x + width, donations, width, label='Donations', color='#95E1D3', alpha=0.8)
    
    plt.xlabel('Creator', fontsize=12, fontweight='bold')
    plt.ylabel('Interaction Count', fontsize=12, fontweight='bold')
    plt.title('Creator Engagement Comparison', fontsize=14, fontweight='bold', pad=20)
    plt.xticks(x, creators)
    plt.legend()
    plt.grid(axis='y', alpha=0.3)
    plt.tight_layout()
    
    plt.savefig('visualization/creator_comparison.png', dpi=300, bbox_inches='tight')
    print("✓ Saved: creator_comparison.png")
    plt.close()

def main():
    """Generate all visualizations"""
    
    print("=" * 60)
    print("Generating Influence Growth Visualizations")
    print("=" * 60)
    print()
    
    # Generate sample data
    df = generate_sample_data()
    
    # Save data to CSV
    df.to_csv('visualization/influence_data.csv', index=False)
    print("✓ Saved: influence_data.csv")
    print()
    
    # Generate all plots
    print("Generating plots...")
    plot_influence_growth(df)
    plot_tier_distribution()
    plot_interaction_breakdown()
    plot_creator_comparison()
    
    print()
    print("=" * 60)
    print("✅ All visualizations generated successfully!")
    print("=" * 60)
    print()
    print("Output files:")
    print("  - influence_data.csv")
    print("  - influence_growth_timeline.png")
    print("  - tier_distribution.png")
    print("  - interaction_breakdown.png")
    print("  - creator_comparison.png")
    print()
    print("Note: This uses sample data for demonstration.")
    print("In production, data would be fetched from blockchain events.")

if __name__ == "__main__":
    main()
