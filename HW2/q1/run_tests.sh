#!/bin/bash

echo "🚀 Starting Assignment 1 Test Suite..."

echo "📝 Running unit tests..."
npx hardhat test

echo "📊 Generating test coverage..."
npx hardhat coverage

echo "🔍 Running security analysis..."
node security_analysis.js

echo "📋 Test Coverage Summary:"
cat coverage/lcov-report/index.html | grep -E "(Lines|Statements|Functions|Branches)" | head -4

echo "✅ All tasks completed!"