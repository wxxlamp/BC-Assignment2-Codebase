import { expect } from "chai";
import { ethers } from "hardhat";

describe("FanToken - ERC20 Fan Token Tests", function () {
  let fanToken: any;
  let owner: any;
  let user1: any;
  let user2: any;
  let spender: any;

  const INITIAL_SUPPLY = ethers.utils.parseEther("1000000"); // 1 million
  const TOKENS_PER_BOOST = ethers.utils.parseEther("10"); // 10 tokens

  beforeEach(async function () {
    [owner, user1, user2, spender] = await ethers.getSigners();

    const FanTokenFactory = await ethers.getContractFactory("FanToken");
    fanToken = await FanTokenFactory.deploy();
    await fanToken.deployed();
  });

  describe("Deployment", function () {
    it("should set correct name and symbol", async function () {
      expect(await fanToken.name()).to.equal("FanToken");
      expect(await fanToken.symbol()).to.equal("FAN");
    });

    it("should mint initial supply to deployer", async function () {
      expect(await fanToken.balanceOf(owner.address)).to.equal(INITIAL_SUPPLY);
    });

    it("should set correct initial supply constant", async function () {
      expect(await fanToken.INITIAL_SUPPLY()).to.equal(INITIAL_SUPPLY);
    });

    it("should set correct tokens per boost constant", async function () {
      expect(await fanToken.TOKENS_PER_BOOST()).to.equal(TOKENS_PER_BOOST);
    });

    it("should set deployer as owner", async function () {
      expect(await fanToken.owner()).to.equal(owner.address);
    });
  });

  describe("Minting", function () {
    it("should allow owner to mint new tokens", async function () {
      const mintAmount = ethers.utils.parseEther("1000");
      await fanToken.mint(user1.address, mintAmount);
      
      expect(await fanToken.balanceOf(user1.address)).to.equal(mintAmount);
    });

    it("should increase total supply when minting", async function () {
      const mintAmount = ethers.utils.parseEther("1000");
      const initialSupply = await fanToken.totalSupply();
      
      await fanToken.mint(user1.address, mintAmount);
      
      expect(await fanToken.totalSupply()).to.equal(initialSupply.add(mintAmount));
    });

    it("should reject minting from non-owner", async function () {
      const mintAmount = ethers.utils.parseEther("1000");
      await expect(
        fanToken.connect(user1).mint(user2.address, mintAmount)
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });

    it("should allow minting to zero address to be rejected by ERC20", async function () {
      const mintAmount = ethers.utils.parseEther("1000");
      await expect(
        fanToken.mint(ethers.constants.AddressZero, mintAmount)
      ).to.be.revertedWith("ERC20: mint to the zero address");
    });
  });

  describe("Authorized Spenders", function () {
    it("should allow owner to add authorized spender", async function () {
      await fanToken.addAuthorizedSpender(spender.address);
      expect(await fanToken.authorizedSpenders(spender.address)).to.be.true;
    });

    it("should emit event when adding authorized spender", async function () {
      await expect(fanToken.addAuthorizedSpender(spender.address))
        .to.emit(fanToken, "AuthorizedSpenderAdded")
        .withArgs(spender.address);
    });

    it("should allow owner to remove authorized spender", async function () {
      await fanToken.addAuthorizedSpender(spender.address);
      await fanToken.removeAuthorizedSpender(spender.address);
      expect(await fanToken.authorizedSpenders(spender.address)).to.be.false;
    });

    it("should emit event when removing authorized spender", async function () {
      await fanToken.addAuthorizedSpender(spender.address);
      await expect(fanToken.removeAuthorizedSpender(spender.address))
        .to.emit(fanToken, "AuthorizedSpenderRemoved")
        .withArgs(spender.address);
    });

    it("should reject adding zero address as spender", async function () {
      await expect(
        fanToken.addAuthorizedSpender(ethers.constants.AddressZero)
      ).to.be.revertedWith("Invalid spender address");
    });

    it("should reject non-owner adding spender", async function () {
      await expect(
        fanToken.connect(user1).addAuthorizedSpender(spender.address)
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });

    it("should reject non-owner removing spender", async function () {
      await fanToken.addAuthorizedSpender(spender.address);
      await expect(
        fanToken.connect(user1).removeAuthorizedSpender(spender.address)
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });
  });

  describe("Burning Tokens for Boost", function () {
    beforeEach(async function () {
      // Transfer some tokens to user1 for testing
      await fanToken.transfer(user1.address, ethers.utils.parseEther("1000"));
      // Authorize spender
      await fanToken.addAuthorizedSpender(spender.address);
    });

    it("should allow authorized spender to burn tokens for boost", async function () {
      const burnAmount = ethers.utils.parseEther("10"); // TOKENS_PER_BOOST
      const initialBalance = await fanToken.balanceOf(user1.address);
      
      await fanToken.connect(spender).burnForBoost(user1.address, burnAmount, user2.address);
      
      expect(await fanToken.balanceOf(user1.address)).to.equal(
        initialBalance.sub(burnAmount)
      );
    });

    it("should emit TokensBurned event", async function () {
      const burnAmount = ethers.utils.parseEther("10");
      
      await expect(
        fanToken.connect(spender).burnForBoost(user1.address, burnAmount, user2.address)
      )
        .to.emit(fanToken, "TokensBurned")
        .withArgs(user1.address, burnAmount, user2.address);
    });

    it("should decrease total supply when burning", async function () {
      const burnAmount = ethers.utils.parseEther("10");
      const initialSupply = await fanToken.totalSupply();
      
      await fanToken.connect(spender).burnForBoost(user1.address, burnAmount, user2.address);
      
      expect(await fanToken.totalSupply()).to.equal(initialSupply.sub(burnAmount));
    });

    it("should reject burning from unauthorized spender", async function () {
      const burnAmount = ethers.utils.parseEther("10");
      
      await expect(
        fanToken.connect(user2).burnForBoost(user1.address, burnAmount, user2.address)
      ).to.be.revertedWith("Not authorized spender");
    });

    it("should reject burning insufficient amount", async function () {
      const burnAmount = ethers.utils.parseEther("5"); // Less than TOKENS_PER_BOOST
      
      await expect(
        fanToken.connect(spender).burnForBoost(user1.address, burnAmount, user2.address)
      ).to.be.revertedWith("Insufficient tokens for boost");
    });

    it("should reject burning more than balance", async function () {
      const burnAmount = ethers.utils.parseEther("10000"); // More than user1 has
      
      await expect(
        fanToken.connect(spender).burnForBoost(user1.address, burnAmount, user2.address)
      ).to.be.revertedWith("ERC20: burn amount exceeds balance");
    });

    it("should allow user to burn their own tokens", async function () {
      const burnAmount = ethers.utils.parseEther("100");
      const initialBalance = await fanToken.balanceOf(user1.address);
      
      await fanToken.connect(user1).burn(burnAmount);
      
      expect(await fanToken.balanceOf(user1.address)).to.equal(
        initialBalance.sub(burnAmount)
      );
    });
  });

  describe("Standard ERC20 Functions", function () {
    beforeEach(async function () {
      await fanToken.transfer(user1.address, ethers.utils.parseEther("1000"));
    });

    it("should allow transfers between accounts", async function () {
      const transferAmount = ethers.utils.parseEther("100");
      await fanToken.connect(user1).transfer(user2.address, transferAmount);
      
      expect(await fanToken.balanceOf(user2.address)).to.equal(transferAmount);
    });

    it("should allow approvals and transferFrom", async function () {
      const approveAmount = ethers.utils.parseEther("100");
      await fanToken.connect(user1).approve(user2.address, approveAmount);
      
      expect(await fanToken.allowance(user1.address, user2.address)).to.equal(approveAmount);
      
      await fanToken.connect(user2).transferFrom(user1.address, spender.address, approveAmount);
      expect(await fanToken.balanceOf(spender.address)).to.equal(approveAmount);
    });

    it("should reject transfers exceeding balance", async function () {
      const transferAmount = ethers.utils.parseEther("10000");
      
      await expect(
        fanToken.connect(user1).transfer(user2.address, transferAmount)
      ).to.be.revertedWith("ERC20: transfer amount exceeds balance");
    });
  });

  describe("Ownership", function () {
    it("should allow owner to transfer ownership", async function () {
      await fanToken.transferOwnership(user1.address);
      expect(await fanToken.owner()).to.equal(user1.address);
    });

    it("should allow new owner to perform owner functions", async function () {
      await fanToken.transferOwnership(user1.address);
      
      await expect(
        fanToken.connect(user1).addAuthorizedSpender(spender.address)
      ).to.not.be.reverted;
    });

    it("should prevent old owner from performing owner functions", async function () {
      await fanToken.transferOwnership(user1.address);
      
      await expect(
        fanToken.addAuthorizedSpender(spender.address)
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });
  });

  describe("Edge Cases", function () {
    it("should handle zero amount transfers", async function () {
      await fanToken.transfer(user1.address, 0);
      expect(await fanToken.balanceOf(user1.address)).to.equal(0);
    });

    it("should handle multiple authorized spenders", async function () {
      await fanToken.addAuthorizedSpender(user1.address);
      await fanToken.addAuthorizedSpender(user2.address);
      await fanToken.addAuthorizedSpender(spender.address);
      
      expect(await fanToken.authorizedSpenders(user1.address)).to.be.true;
      expect(await fanToken.authorizedSpenders(user2.address)).to.be.true;
      expect(await fanToken.authorizedSpenders(spender.address)).to.be.true;
    });

    it("should correctly report decimals", async function () {
      expect(await fanToken.decimals()).to.equal(18);
    });
  });
});
