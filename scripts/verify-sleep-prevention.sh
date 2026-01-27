#!/bin/bash

# Simple script to verify sleep prevention is working
# Run the app, then run this script to check assertions

echo "Checking power assertions..."
echo ""

# Show all assertions
pmset -g assertions

echo ""
echo "Looking for VibeCaffeine assertions:"
pmset -g assertions | grep -i "caffeine\|AI tool" || echo "No VibeCaffeine assertions found"

echo ""
echo "Tip: Run the app and trigger an AI tool activity, then run this script again."
