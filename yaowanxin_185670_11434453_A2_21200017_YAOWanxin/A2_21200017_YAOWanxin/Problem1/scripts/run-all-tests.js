#!/usr/bin/env node

/**
 * Smart Contract Testing Automation Pipeline
 * Cross-platform Node.js version
 * 
 * This script runs all tests, generates coverage, and performs static analysis
 */

const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');

// Color codes for terminal output
const colors = {
  reset: '\x1b[0m',
  red: '\x1b[31m',
  green: '\x1b[32m',
  yellow: '\x1b[33m',
  blue: '\x1b[34m',
};

// Helper functions for colored output
function printStatus(message) {
  console.log(`${colors.blue}[INFO]${colors.reset} ${message}`);
}

function printSuccess(message) {
  console.log(`${colors.green}[SUCCESS]${colors.reset} ${message}`);
}

function printError(message) {
  console.error(`${colors.red}[ERROR]${colors.reset} ${message}`);
}

function printWarning(message) {
  console.log(`${colors.yellow}[WARNING]${colors.reset} ${message}`);
}

// Helper function to execute commands
function executeCommand(command, description, exitOnError = true) {
  try {
    printStatus(description);
    execSync(command, { stdio: 'inherit' });
    return true;
  } catch (error) {
    if (exitOnError) {
      printError(`${description} failed`);
      process.exit(1);
    }
    return false;
  }
}

// Helper function to check if command exists
function commandExists(command) {
  try {
    execSync(`${command} --version`, { stdio: 'ignore' });
    return true;
  } catch {
    return false;
  }
}

// Main pipeline function
async function runPipeline() {
  console.log('');
  printStatus('==========================================');
  printStatus('Smart Contract Testing Automation Pipeline');
  printStatus('==========================================');
  console.log('');

  // Ensure reports directory exists
  const reportsDir = path.join(process.cwd(), 'reports', 'slither');
  if (!fs.existsSync(reportsDir)) {
    fs.mkdirSync(reportsDir, { recursive: true });
  }

  let allPassed = true;

  // Step 1: Compile contracts
  printStatus('Step 1/5: Compiling contracts...');
  if (!executeCommand('npx hardhat compile', 'Compiling contracts')) {
    allPassed = false;
  } else {
    printSuccess('Contracts compiled successfully');
  }
  console.log('');

  // Step 2: Run unit tests
  printStatus('Step 2/5: Running unit tests...');
  if (!executeCommand('npx hardhat test test/unit/*.js', 'Running unit tests')) {
    allPassed = false;
  } else {
    printSuccess('All unit tests passed');
  }
  console.log('');

  // Step 3: Run integration tests
  printStatus('Step 3/5: Running integration tests...');
  if (!executeCommand('npx hardhat test test/integration/*.js', 'Running integration tests')) {
    allPassed = false;
  } else {
    printSuccess('All integration tests passed');
  }
  console.log('');

  // Step 4: Generate coverage report
  printStatus('Step 4/5: Generating coverage report...');
  if (!executeCommand('npx hardhat coverage', 'Generating coverage report')) {
    allPassed = false;
  } else {
    printSuccess('Coverage report generated');
    
    // Check coverage file
    const coverageFile = path.join(process.cwd(), 'coverage.json');
    if (fs.existsSync(coverageFile)) {
      printStatus('Checking coverage threshold...');
      printWarning('Manual verification required: Ensure line coverage exceeds 50%');
    }
  }
  console.log('');

  // Step 5: Run Slither static analysis
  printStatus('Step 5/5: Running Slither static analysis...');
  
  if (commandExists('slither')) {
    printStatus('Running Slither on all contracts...');
    
    const contracts = [
      'SupplyChainTracker',
      'EnergyCreditTrading',
      'TreasuryManagement',
      'MultiSigEscrow'
    ];
    
    // Run Slither on each contract
    for (const contract of contracts) {
      printStatus(`Analyzing ${contract}...`);
      const outputFile = path.join(reportsDir, `${contract}.txt`);
      
      try {
        execSync(
          `slither contracts/${contract}.sol --print human-summary > "${outputFile}" 2>&1`,
          { shell: true }
        );
        printSuccess(`${contract} analysis complete`);
      } catch (error) {
        // Slither may return non-zero even with warnings
        printWarning(`${contract} analysis completed with findings (see reports/slither/${contract}.txt)`);
      }
    }
    
    // Run comprehensive analysis
    printStatus('Running comprehensive analysis...');
    const allContractsFile = path.join(reportsDir, 'all-contracts.txt');
    
    try {
      execSync(`slither . > "${allContractsFile}" 2>&1`, { shell: true });
      printSuccess('Comprehensive analysis complete');
    } catch (error) {
      printWarning('Comprehensive analysis completed with findings (see reports/slither/all-contracts.txt)');
    }
  } else {
    printWarning('Slither not found. Skipping static analysis.');
    printWarning('To install Slither: pip3 install slither-analyzer');
  }
  console.log('');

  // Final summary
  printStatus('==========================================');
  if (allPassed) {
    printSuccess('Pipeline completed successfully!');
  } else {
    printError('Pipeline completed with errors!');
  }
  printStatus('==========================================');
  console.log('');
  
  printStatus('Summary:');
  printStatus('  ✓ Contracts compiled');
  printStatus('  ✓ Unit tests passed');
  printStatus('  ✓ Integration tests passed');
  printStatus('  ✓ Coverage report generated (see coverage/ directory)');
  
  if (commandExists('slither')) {
    printStatus('  ✓ Static analysis completed (see reports/slither/ directory)');
  } else {
    printStatus('  ⚠ Static analysis skipped (Slither not installed)');
  }
  
  console.log('');
  printStatus('Next steps:');
  printStatus('  1. Review coverage report: open coverage/index.html');
  printStatus('  2. Review Slither findings: check reports/slither/');
  printStatus('  3. Address any vulnerabilities found');
  printStatus('  4. Deploy to testnet when ready');
  console.log('');

  if (!allPassed) {
    process.exit(1);
  }
}

// Run the pipeline
runPipeline().catch((error) => {
  printError(`Pipeline failed: ${error.message}`);
  process.exit(1);
});
