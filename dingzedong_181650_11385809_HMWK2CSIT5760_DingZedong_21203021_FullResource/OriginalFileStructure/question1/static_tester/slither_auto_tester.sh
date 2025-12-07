#!/bin/bash

# Create a directory for slither results if not exists
if [ ! -d "slither_results" ]; then
  mkdir slither_results
fi

# Record the current directory for recovery later
CURRENT_DIR=$(pwd)

# Goto the ../src/ directory
cd ..
# Record the source directory
SRC_DIR=$(pwd)/src

# Concatenate the output folder path
output_file="$CURRENT_DIR/slither_results/"

# empty json files before running
rm -f "$output_file"*_slither_report.json

# Loop through each .sol file in the src directory
for file in "$SRC_DIR"/*.sol; do
  # Get the filename without the path
    filename=$(basename "$file")
    # Document all findings in a concise “Vulnerability Report” table includingdescription, severity, and fix.


    # Run slither and redirect output to the corresponding file
    slither "$file" --json "$output_file${filename}_slither_report.json"
done

# Return to the original directory
cd "$CURRENT_DIR"