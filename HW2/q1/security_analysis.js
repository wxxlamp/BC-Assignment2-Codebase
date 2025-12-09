const { execSync } = require('child_process');
const fs = require('fs');

class SecurityAnalyzer {
  constructor() {
    this.contracts = [
      'SupplyChainTracker',
      'EnergyCreditTrading', 
      'DAOTreasury',
      'MultiSignatureEscrow'
    ];
    this.findings = [];
  }

  runSlitherAnalysis() {
    console.log('🔍 Running Slither Security Analysis...\n');
    
    this.contracts.forEach(contract => {
      try {
        const command = `slither contracts/${contract}.sol --json -`;
        const output = execSync(command, { encoding: 'utf8' });
        const results = JSON.parse(output);
        
        this.parseSlitherResults(contract, results);
      } catch (error) {
        console.log(`⚠️  Could not analyze ${contract}: ${error.message}`);
      }
    });
  }

  parseSlitherResults(contractName, results) {
    if (results.results && results.results.detectors) {
      results.results.detectors.forEach(detector => {
        this.findings.push({
          contract: contractName,
          check: detector.check,
          impact: detector.impact,
          confidence: detector.confidence,
          description: detector.description,
          elements: detector.elements
        });
      });
    }
  }

  generateVulnerabilityReport() {
    console.log('📋 VULNERABILITY REPORT');
    console.log('=' .repeat(80));
    
    const report = {
      timestamp: new Date().toISOString(),
      contractsAnalyzed: this.contracts,
      totalFindings: this.findings.length,
      findings: this.findings
    };

    // Group by severity
    const highSeverity = this.findings.filter(f => f.impact === 'High');
    const mediumSeverity = this.findings.filter(f => f.impact === 'Medium');
    const lowSeverity = this.findings.filter(f => f.impact === 'Low');

    console.log(`\n📊 Summary:`);
    console.log(`High Severity: ${highSeverity.length}`);
    console.log(`Medium Severity: ${mediumSeverity.length}`);
    console.log(`Low Severity: ${lowSeverity.length}`);

    // Detailed findings table
    console.log(`\n📝 Detailed Findings:`);
    console.log('-'.repeat(120));
    console.log('Contract | Severity | Check | Description');
    console.log('-'.repeat(120));

    this.findings.forEach(finding => {
      console.log(
        `${finding.contract.padEnd(12)} | ${finding.impact.padEnd(8)} | ${finding.check.padEnd(20)} | ${finding.description}`
      );
    });

    // Save report to file
    fs.writeFileSync('security_report.json', JSON.stringify(report, null, 2));
    fs.writeFileSync('vulnerability_table.md', this.generateMarkdownTable());
    
    console.log('\n💾 Reports saved: security_report.json, vulnerability_table.md');
  }

  generateMarkdownTable() {
    let table = `# Vulnerability Report\n\n`;
    table += `| Contract | Severity | Vulnerability | Description | Fix |\n`;
    table += `|----------|----------|---------------|-------------|-----|\n`;

    this.findings.forEach(finding => {
      const fix = this.getFixRecommendation(finding.check);
      table += `| ${finding.contract} | ${finding.impact} | ${finding.check} | ${finding.description} | ${fix} |\n`;
    });

    return table;
  }

  getFixRecommendation(vulnerabilityType) {
    const fixes = {
      'reentrancy-eth': 'Use Checks-Effects-Interactions pattern, implement reentrancy guard',
      'suicidal': 'Implement multi-sig for selfdestruct, add timelock',
      'controlled-delegatecall': 'Avoid delegatecall to user-input addresses',
      'tx-origin': 'Use msg.sender instead of tx.origin',
      'integer-overflow': 'Use SafeMath or Solidity 0.8+ built-in checks',
      'uninitialized-state': 'Initialize all state variables in constructor',
      'uninitialized-storage': 'Explicitly initialize storage pointers',
      'arbitrary-send-eth': 'Implement withdrawal pattern, access controls',
      'incorrect-equality': 'Use strict equality checks for addresses',
      'locked-ether': 'Implement withdrawal function for contract owner'
    };

    return fixes[vulnerabilityType] || 'Review code and implement appropriate safeguards';
  }
}

// Run analysis
const analyzer = new SecurityAnalyzer();
analyzer.runSlitherAnalysis();
analyzer.generateVulnerabilityReport();