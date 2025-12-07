# Test Automation Pipeline

This directory contains automation scripts for running comprehensive tests on the smart contracts.

## Available Scripts

### Full Pipeline

Run the complete test automation pipeline including all tests, coverage, and static analysis:

```bash
# Using npm (cross-platform, recommended)
npm run pipeline

# Using bash script (Unix/Linux/macOS)
npm run pipeline:bash
# or directly:
./scripts/run-all-tests.sh
```

### Quick Pipeline

Run compilation and tests only (no coverage or static analysis):

```bash
npm run pipeline:quick
```

### Individual Test Commands

```bash
# Run all tests
npm test

# Run only unit tests
npm run test:unit

# Run only integration tests
npm run test:integration

# Run both unit and integration tests
npm run test:all

# Generate coverage report
npm run coverage

# Run Slither static analysis
npm run slither

# Compile contracts
npm run compile
```

## Pipeline Steps

The full automation pipeline executes the following steps in order:

1. **Compile Contracts** - Compiles all Solidity contracts
2. **Run Unit Tests** - Executes all unit tests in `test/unit/`
3. **Run Integration Tests** - Executes all integration tests in `test/integration/`
4. **Generate Coverage Report** - Creates code coverage report in `coverage/`
5. **Run Static Analysis** - Executes Slither analysis and saves results to `reports/slither/`

## Error Handling

The pipeline is configured to:
- **Halt on test failures** - If any test fails, the pipeline stops immediately
- **Report detailed errors** - Error messages include stack traces and failure details
- **Exit with error code** - Non-zero exit code on failure for CI/CD integration

## Requirements

### Required
- Node.js (v16 or higher)
- npm or yarn
- Hardhat

### Optional
- Slither (for static analysis)
  - Install: `pip3 install slither-analyzer`
  - Requires Python 3.6+

## Output Locations

- **Test Results**: Console output
- **Coverage Report**: `coverage/index.html` (open in browser)
- **Slither Reports**: `reports/slither/`
  - Individual contract reports: `reports/slither/[ContractName].txt`
  - Comprehensive report: `reports/slither/all-contracts.txt`

## CI/CD Integration

The pipeline scripts can be integrated into CI/CD workflows:

### GitHub Actions Example

```yaml
- name: Run Test Pipeline
  run: npm run pipeline
```

### GitLab CI Example

```yaml
test:
  script:
    - npm install
    - npm run pipeline
```

## Troubleshooting

### Slither Not Found

If you see "Slither not found" warnings:
1. Install Python 3.6+
2. Install Slither: `pip3 install slither-analyzer`
3. Verify installation: `slither --version`

### Permission Denied (Bash Script)

If the bash script fails with permission errors:
```bash
chmod +x scripts/run-all-tests.sh
```

### Tests Failing

1. Ensure all contracts are compiled: `npm run compile`
2. Check for syntax errors in test files
3. Verify contract addresses and configurations
4. Review error messages in console output

## Best Practices

1. **Run pipeline before commits** - Ensure all tests pass before pushing code
2. **Review coverage reports** - Maintain >50% line coverage
3. **Address Slither findings** - Review and fix security vulnerabilities
4. **Keep tests updated** - Update tests when modifying contracts
5. **Document test failures** - Record and track any test issues
