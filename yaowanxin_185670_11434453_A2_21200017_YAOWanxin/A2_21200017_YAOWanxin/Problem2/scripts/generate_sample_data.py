#!/usr/bin/env python3
"""
Sample Data Generator
Generates synthetic event data for testing the visualization scripts
without requiring actual blockchain interaction.
"""

import csv
import random
from datetime import datetime, timedelta
from pathlib import Path


def generate_sample_influence_data(num_creators=5, days=7, updates_per_day=3):
    """Generate sample influence update events"""
    
    # Generate creator addresses
    creators = [f"0x{i:040x}" for i in range(1, num_creators + 1)]
    updater = "0x" + "f" * 40  # Operator address
    
    events = []
    start_time = datetime.now() - timedelta(days=days)
    
    for creator in creators:
        current_score = 0
        current_time = start_time
        
        # Generate updates over time
        for day in range(days):
            for update in range(random.randint(1, updates_per_day)):
                # Random score increase
                delta = random.randint(10, 100)
                current_score += delta
                
                # Random time within the day
                hours_offset = random.uniform(0, 24)
                current_time = start_time + timedelta(days=day, hours=hours_offset)
                
                events.append({
                    'block_number': len(events) + 1000,
                    'transaction_hash': f"0x{random.randint(0, 2**256-1):064x}",
                    'timestamp': current_time.isoformat(),
                    'creator': creator,
                    'new_score': current_score,
                    'updater': updater,
                    'delta': delta
                })
    
    # Sort by timestamp
    events.sort(key=lambda x: x['timestamp'])
    
    return events


def generate_sample_tier_data(influence_events):
    """Generate sample tier change events based on influence updates"""
    
    tier_thresholds = {
        'Bronze': 100,
        'Silver': 500,
        'Gold': 1000
    }
    
    tier_events = []
    creator_tiers = {}  # Track current tier for each creator
    
    for event in influence_events:
        creator = event['creator']
        score = event['new_score']
        
        # Determine new tier
        if score >= tier_thresholds['Gold']:
            new_tier = 'Gold'
        elif score >= tier_thresholds['Silver']:
            new_tier = 'Silver'
        elif score >= tier_thresholds['Bronze']:
            new_tier = 'Bronze'
        else:
            new_tier = 'Newbie'
        
        # Check if tier changed
        old_tier = creator_tiers.get(creator, 'Newbie')
        
        if old_tier != new_tier:
            tier_events.append({
                'block_number': event['block_number'],
                'transaction_hash': event['transaction_hash'],
                'timestamp': event['timestamp'],
                'creator': creator,
                'old_tier': old_tier,
                'new_tier': new_tier
            })
            creator_tiers[creator] = new_tier
    
    return tier_events


def export_to_csv(events, filename):
    """Export events to CSV file"""
    if not events:
        print(f"No events to export to {filename}")
        return
    
    # Create output directory
    output_dir = Path('data')
    output_dir.mkdir(exist_ok=True)
    
    filepath = output_dir / filename
    
    with open(filepath, 'w', newline='') as csvfile:
        writer = csv.DictWriter(csvfile, fieldnames=events[0].keys())
        writer.writeheader()
        writer.writerows(events)
    
    print(f"Generated {len(events)} sample events in {filepath}")


def main():
    """Main execution function"""
    print("=" * 60)
    print("Sample Data Generator")
    print("=" * 60)
    print("\nGenerating synthetic event data for testing...")
    
    # Generate sample data
    influence_events = generate_sample_influence_data(
        num_creators=5,
        days=7,
        updates_per_day=3
    )
    
    tier_events = generate_sample_tier_data(influence_events)
    
    # Export to CSV
    export_to_csv(influence_events, 'influence_updates.csv')
    export_to_csv(tier_events, 'tier_changes.csv')
    
    print("\n" + "=" * 60)
    print("Sample data generation complete!")
    print("=" * 60)
    print("\nYou can now run: python scripts/visualize_growth.py")


if __name__ == '__main__':
    main()
