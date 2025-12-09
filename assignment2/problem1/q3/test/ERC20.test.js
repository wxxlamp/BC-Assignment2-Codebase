const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DecentralizedTreasury", function () {
  let Treasury, treasury;
  let Token, token;
  let owner, voter1, voter2, recipient;

  beforeEach(async function () {
    [owner, voter1, voter2, recipient] = await ethers.getSigners();

    // 1. 部署代币
    Token = await ethers.getContractFactory("MockERC20");
    token = await Token.deploy();
    await token.waitForDeployment();

    // 2. 部署金库
    Treasury = await ethers.getContractFactory("DecentralizedTreasury");
    treasury = await Treasury.deploy(token.target);
    await treasury.waitForDeployment();

    // 3. 给金库充点钱 (10 ETH)
    await owner.sendTransaction({
      to: treasury.target,
      value: ethers.parseEther("10.0")
    });

    // 4. 分发代币给选民 (总供应 10000)
    // Voter1: 6000 (60%) -> 应该能单票通过
    // Voter2: 1000 (10%) -> 不够
    await token.transfer(voter1.address, ethers.parseEther("6000"));
    await token.transfer(voter2.address, ethers.parseEther("1000"));
  });

  describe("Governance Process", function () {
    it("Should allow creating a proposal", async function () {
      await treasury.connect(voter1).proposeTransfer(
        recipient.address,
        ethers.parseEther("1.0"),
        "Pay developer"
      );
      
      const proposal = await treasury.getProposal(0);
      expect(proposal.to).to.equal(recipient.address);
      expect(proposal.description).to.equal("Pay developer");
    });

    it("Should allow voting", async function () {
      await treasury.connect(voter1).proposeTransfer(recipient.address, ethers.parseEther("1.0"), "Test");
      
      // Voter1 投票 YES
      await treasury.connect(voter1).vote(0, true);
      
      const proposal = await treasury.getProposal(0);
      expect(proposal.yesVotes).to.equal(ethers.parseEther("6000"));
    });

    it("Should execute transfer if votes > 50%", async function () {
      await treasury.connect(voter1).proposeTransfer(recipient.address, ethers.parseEther("1.0"), "Grant");
      
      // Voter1 (60%) 投赞成
      await treasury.connect(voter1).vote(0, true);

      // 执行
      await expect(treasury.connect(voter1).executeTransfer(0))
        .to.changeEtherBalance(recipient, ethers.parseEther("1.0"));
    });

    it("Should execute with minority votes (Failure Demo)", async function () {
        await treasury.connect(voter1).proposeTransfer(recipient.address, ethers.parseEther("1.0"), "Grant");
        
        // Voter2 only has 10% votes
        await treasury.connect(voter2).vote(0, true);
        
        // we assert it should succeed (but it will fail because votes < 50%)
        await treasury.connect(voter1).executeTransfer(0); 
    });
  });
});
