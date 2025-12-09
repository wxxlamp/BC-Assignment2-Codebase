import pandas as pd
import matplotlib.pyplot as plt
import numpy as np
from datetime import datetime
import seaborn as sns

# Set style for better looking plots
plt.style.use('seaborn-v0_8')
sns.set_palette("husl")


def load_and_analyze_influence_data(csv_file_path):
    """
    Load CSV data and generate influence growth charts for creators

    Args:
        csv_file_path (str): Path to the CSV file containing influence data
    """
    # Load data from CSV
    try:
        df = pd.read_csv(csv_file_path)
        print(f"Successfully loaded data with {len(df)} records")
        print(f"Columns: {df.columns.tolist()}")
    except Exception as e:
        print(f"Error loading CSV file: {e}")
        return

    # Ensure required columns exist
    required_columns = ['date', 'creator', 'influence_score']
    for col in required_columns:
        if col not in df.columns:
            print(f"Error: Required column '{col}' not found in CSV")
            return

    # Convert date column to datetime if it's not
    if not pd.api.types.is_datetime64_any_dtype(df['date']):
        df['date'] = pd.to_datetime(df['date'])

    # Create comprehensive analysis
    create_influence_growth_charts(df)


def create_influence_growth_charts(df):
    """
    Create multiple charts showing influencer growth patterns

    Args:
        df (DataFrame): DataFrame containing influence data
    """

    # Create figure with subplots
    fig = plt.figure(figsize=(20, 15))

    # Chart 1: Influence score trends over time
    ax1 = plt.subplot(2, 2, 1)
    creators = df['creator'].unique()

    for creator in creators:
        creator_data = df[df['creator'] == creator]
        plt.plot(creator_data['date'], creator_data['influence_score'],
                 marker='o', linewidth=2.5, markersize=6, label=creator)

    plt.title('Influence Score Growth Over Time', fontsize=14, fontweight='bold')
    plt.xlabel('Date', fontsize=12)
    plt.ylabel('Influence Score', fontsize=12)
    plt.legend(bbox_to_anchor=(1.05, 1), loc='upper left')
    plt.xticks(rotation=45)
    plt.grid(True, alpha=0.3)

    # Chart 2: Final score comparison (bar chart)
    ax2 = plt.subplot(2, 2, 2)
    final_scores = []
    growth_rates = []

    for creator in creators:
        creator_data = df[df['creator'] == creator]
        final_score = creator_data['influence_score'].iloc[-1]
        initial_score = creator_data['influence_score'].iloc[0]
        growth_rate = ((final_score - initial_score) / initial_score) * 100

        final_scores.append(final_score)
        growth_rates.append(growth_rate)

    bars = plt.bar(creators, final_scores, alpha=0.7)

    # Add value labels on bars
    for bar, score in zip(bars, final_scores):
        plt.text(bar.get_x() + bar.get_width() / 2, bar.get_height() + 5,
                 f'{int(score)}', ha='center', va='bottom', fontweight='bold')

    plt.title('Final Influence Score Comparison', fontsize=14, fontweight='bold')
    plt.xlabel('Creators', fontsize=12)
    plt.ylabel('Final Influence Score', fontsize=12)
    plt.xticks(rotation=45)
    plt.grid(True, alpha=0.3, axis='y')

    # Chart 3: Growth rate comparison
    ax3 = plt.subplot(2, 2, 3)

    colors = ['green' if rate >= 0 else 'red' for rate in growth_rates]
    bars_growth = plt.bar(creators, growth_rates, color=colors, alpha=0.7)

    for bar, rate in zip(bars_growth, growth_rates):
        plt.text(bar.get_x() + bar.get_width() / 2,
                 bar.get_height() + (1 if rate >= 0 else -10),
                 f'{rate:.1f}%', ha='center', va='bottom' if rate >= 0 else 'top',
                 fontweight='bold')

    plt.axhline(y=0, color='black', linestyle='-', alpha=0.3)
    plt.title('Influence Growth Rate (%)', fontsize=14, fontweight='bold')
    plt.xlabel('Creators', fontsize=12)
    plt.ylabel('Growth Rate (%)', fontsize=12)
    plt.xticks(rotation=45)
    plt.grid(True, alpha=0.3, axis='y')

    # Chart 4: Daily influence score heatmap
    ax4 = plt.subplot(2, 2, 4)

    # Create pivot table for heatmap
    pivot_df = df.pivot(index='date', columns='creator', values='influence_score')

    # Create heatmap
    im = plt.imshow(pivot_df.T, cmap='YlOrRd', aspect='auto')

    # Set labels
    plt.xticks(range(len(pivot_df.index)),
               [date.strftime('%m/%d') for date in pivot_df.index], rotation=45)
    plt.yticks(range(len(pivot_df.columns)), pivot_df.columns)

    # Add colorbar
    cbar = plt.colorbar(im, shrink=0.8)
    cbar.set_label('Influence Score', fontsize=12)

    plt.title('Influence Score Heatmap', fontsize=14, fontweight='bold')

    # Adjust layout and save
    plt.tight_layout()
    plt.savefig('influence_growth_analysis.png', dpi=300, bbox_inches='tight')
    plt.show()

    # Generate detailed statistics report
    generate_statistics_report(df, creators, final_scores, growth_rates)


def generate_statistics_report(df, creators, final_scores, growth_rates):
    """
    Generate a detailed statistics report based on the influence data

    Args:
        df (DataFrame): Influence data
        creators (list): List of creator names
        final_scores (list): Final influence scores for each creator
        growth_rates (list): Growth rates for each creator
    """

    print("\n" + "=" * 60)
    print("INFLUENCE GROWTH ANALYSIS REPORT")
    print("=" * 60)

    print(f"\nAnalysis Period: {df['date'].min().strftime('%Y-%m-%d')} to {df['date'].max().strftime('%Y-%m-%d')}")
    print(f"Number of Creators: {len(creators)}")
    print(f"Total Data Points: {len(df)}")

    # Calculate additional statistics
    max_score_creator = creators[np.argmax(final_scores)]
    max_growth_creator = creators[np.argmax(growth_rates)]

    print(f"\n--- KEY STATISTICS ---")
    print(f"Highest Influence Score: {max(final_scores)} ({max_score_creator})")
    print(f"Highest Growth Rate: {max(growth_rates):.1f}% ({max_growth_creator})")
    print(f"Average Final Score: {np.mean(final_scores):.1f}")
    print(f"Average Growth Rate: {np.mean(growth_rates):.1f}%")

    print(f"\n--- DETAILED CREATOR STATISTICS ---")
    for i, creator in enumerate(creators):
        creator_data = df[df['creator'] == creator]

        print(f"\n{creator}:")
        print(f"  Final Score: {final_scores[i]}")
        print(f"  Growth Rate: {growth_rates[i]:.1f}%")
        print(f"  Data Points: {len(creator_data)}")

        # Determine tier based on final score
        tier = determine_tier(final_scores[i])
        print(f"  Tier: {tier}")


def determine_tier(score):
    """Determine the tier based on influence score"""
    if score >= 2000:
        return "Gold"
    elif score >= 500:
        return "Silver"
    elif score >= 100:
        return "Bronze+"
    else:
        return "Bronze"


def create_additional_analysis(csv_file_path):
    """
    Create additional specialized analysis charts

    Args:
        csv_file_path (str): Path to the CSV file
    """

    df = pd.read_csv(csv_file_path)
    df['date'] = pd.to_datetime(df['date'])

    # Create additional analysis: Daily growth trends
    plt.figure(figsize=(12, 8))

    # Calculate daily growth for each creator
    creators = df['creator'].unique()

    for creator in creators:
        creator_data = df[df['creator'] == creator].sort_values('date')
        creator_data['daily_growth'] = creator_data['influence_score'].diff().fillna(0)

        # Plot daily growth
        plt.plot(creator_data['date'], creator_data['daily_growth'],
                 marker='s', linewidth=2, label=creator, alpha=0.8)

    plt.title('Daily Influence Score Growth', fontsize=14, fontweight='bold')
    plt.xlabel('Date', fontsize=12)
    plt.ylabel('Daily Growth', fontsize=12)
    plt.legend()
    plt.xticks(rotation=45)
    plt.grid(True, alpha=0.3)
    plt.axhline(y=0, color='black', linestyle='-', alpha=0.5)

    plt.tight_layout()
    plt.savefig('daily_growth_analysis.png', dpi=300, bbox_inches='tight')
    plt.show()


# Main execution block
if __name__ == "__main__":
    # Replace with your actual CSV file path
    csv_file_path = "influence_data.csv"  # Change this to your CSV file path

    # Generate main analysis
    load_and_analyze_influence_data(csv_file_path)

    # Generate additional analysis
    create_additional_analysis(csv_file_path)

    print("\nAnalysis complete! Check the generated PNG files for charts.")