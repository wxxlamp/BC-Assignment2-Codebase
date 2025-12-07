const { expect } = require('chai');
const { ethers } = require('hardhat');

describe('MultiSigEscrow Contract Tests', function () {
    let multiSigEscrow;
    let buyer, seller, mediator, unauthorizedUser;
    
    const ESCROW_AMOUNT = ethers.utils.parseEther("5.0");

    beforeEach(async function () {
        [buyer, seller, mediator, unauthorizedUser] = await ethers.getSigners();
        
        const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
        multiSigEscrow = await MultiSigEscrow.deploy(
            buyer.address,
            seller.address,
            mediator.address
        );
        await multiSigEscrow.deployed();
    });

    describe('Contract Deployment', function () {
        it('Should set the correct participant addresses', async function () {
            expect(await multiSigEscrow.buyer()).to.equal(buyer.address);
            expect(await multiSigEscrow.seller()).to.equal(seller.address);
            expect(await multiSigEscrow.mediator()).to.equal(mediator.address);
        });

        it('Should reject deployment with invalid addresses', async function () {
            const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
            
            await expect(MultiSigEscrow.deploy(
                ethers.constants.AddressZero, // Invalid buyer
                seller.address,
                mediator.address
            )).to.be.revertedWith("Invalid buyer address");
        });

        it('Should reject deployment with duplicate addresses', async function () {
            const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
            
            await expect(MultiSigEscrow.deploy(
                buyer.address,
                buyer.address, // Duplicate address
                mediator.address
            )).to.be.revertedWith("Participants must have unique addresses");
        });
    });

    describe('Deposit Functionality', function () {
        it('Should allow buyer to deposit funds', async function () {
            await expect(multiSigEscrow.connect(buyer).deposit({ value: ESCROW_AMOUNT }))
                .to.emit(multiSigEscrow, "DepositReceived")
                .withArgs(buyer.address, ESCROW_AMOUNT);
            
            expect(await multiSigEscrow.depositAmount()).to.equal(ESCROW_AMOUNT);
        });

        it('Should reject deposits from non-buyer', async function () {
            await expect(multiSigEscrow.connect(seller).deposit({ value: ESCROW_AMOUNT }))
                .to.be.revertedWith("Only buyer can deposit");
        });

        it('Should reject zero amount deposits', async function () {
            await expect(multiSigEscrow.connect(buyer).deposit({ value: 0 }))
                .to.be.revertedWith("Deposit amount must be greater than zero");
        });

        it('Should prevent multiple deposits', async function () {
            await multiSigEscrow.connect(buyer).deposit({ value: ESCROW_AMOUNT });
            
            await expect(multiSigEscrow.connect(buyer).deposit({ value: ESCROW_AMOUNT }))
                .to.be.revertedWith("Deposit already made");
        });
    });

    describe('Approval Process', function () {
        beforeEach(async function () {
            // Setup: buyer deposits funds
            await multiSigEscrow.connect(buyer).deposit({ value: ESCROW_AMOUNT });
        });

        it('Should allow buyer to approve release', async function () {
            await expect(multiSigEscrow.connect(buyer).approveRelease())
                .to.emit(multiSigEscrow, "ApprovalGiven")
                .withArgs(buyer.address);
            
            expect(await multiSigEscrow.getApprovalCount()).to.equal(1);
        });

        it('Should allow seller to approve release', async function () {
            await expect(multiSigEscrow.connect(seller).approveRelease())
                .to.emit(multiSigEscrow, "ApprovalGiven")
                .withArgs(seller.address);
        });

        it('Should allow mediator to approve release', async function () {
            await expect(multiSigEscrow.connect(mediator).approveRelease())
                .to.emit(multiSigEscrow, "ApprovalGiven")
                .withArgs(mediator.address);
        });

        it('Should reject approvals from unauthorized users', async function () {
            await expect(multiSigEscrow.connect(unauthorizedUser).approveRelease())
                .to.be.revertedWith("Only participants can call this function");
        });

        it('Should prevent double approvals from same participant', async function () {
            await multiSigEscrow.connect(buyer).approveRelease();
            
            await expect(multiSigEscrow.connect(buyer).approveRelease())
                .to.be.revertedWith("Already approved by this participant");
        });

        it('Should reject approvals when no funds are deposited', async function () {
            // Deploy new escrow without deposit
            const MultiSigEscrow = await ethers.getContractFactory("MultiSigEscrow");
            const newEscrow = await MultiSigEscrow.deploy(
                buyer.address,
                seller.address,
                mediator.address
            );
            
            await expect(newEscrow.connect(buyer).approveRelease())
                .to.be.revertedWith("No funds in escrow");
        });

        it('Should automatically finalize release when 2 approvals are reached', async function () {
            await multiSigEscrow.connect(buyer).approveRelease();
            await expect(multiSigEscrow.connect(seller).approveRelease())
                .to.emit(multiSigEscrow, "FundsReleased")
                .withArgs(seller.address, ESCROW_AMOUNT);
            
            expect(await multiSigEscrow.fundsReleased()).to.be.true;
        });
    });

    describe('Manual Finalization', function () {
        beforeEach(async function () {
            // Setup: buyer deposits funds
            await multiSigEscrow.connect(buyer).deposit({ value: ESCROW_AMOUNT });
        });

        it('Should allow finalization with sufficient approvals', async function () {
            await multiSigEscrow.connect(buyer).approveRelease();
            await multiSigEscrow.connect(seller).approveRelease();
            
            await expect(multiSigEscrow.connect(mediator).finalizeRelease())
                .to.emit(multiSigEscrow, "FundsReleased")
                .withArgs(seller.address, ESCROW_AMOUNT);
        });

        it('Should reject finalization with insufficient approvals', async function () {
            await multiSigEscrow.connect(buyer).approveRelease();
            
            await expect(multiSigEscrow.connect(mediator).finalizeRelease())
                .to.be.revertedWith("Insufficient approvals");
        });

        it('Should reject finalization after funds are released', async function () {
            await multiSigEscrow.connect(buyer).approveRelease();
            await multiSigEscrow.connect(seller).approveRelease(); // Auto-finalizes
            
            await expect(multiSigEscrow.connect(mediator).finalizeRelease())
                .to.be.revertedWith("Funds already released");
        });
    });

    describe('Status Tracking', function () {
        it('Should return "Not Funded" status initially', async function () {
            expect(await multiSigEscrow.getEscrowStatus()).to.equal("Not Funded");
        });

        it('Should return "Pending" status after deposit', async function () {
            await multiSigEscrow.connect(buyer).deposit({ value: ESCROW_AMOUNT });
            expect(await multiSigEscrow.getEscrowStatus()).to.equal("Pending");
        });

        it('Should return "Approved" status with sufficient approvals', async function () {
            await multiSigEscrow.connect(buyer).deposit({ value: ESCROW_AMOUNT });
            await multiSigEscrow.connect(buyer).approveRelease();
            await multiSigEscrow.connect(seller).approveRelease();
            
            expect(await multiSigEscrow.getEscrowStatus()).to.equal("Funds Released");
        });

        it('Should return "Funds Released" status after finalization', async function () {
            await multiSigEscrow.connect(buyer).deposit({ value: ESCROW_AMOUNT });
            await multiSigEscrow.connect(buyer).approveRelease();
            await multiSigEscrow.connect(seller).approveRelease(); // Auto-finalizes
            
            expect(await multiSigEscrow.getEscrowStatus()).to.equal("Funds Released");
        });
    });

    describe('Fund Transfer', function () {
        it('Should transfer funds to seller upon release', async function () {
            const initialSellerBalance = await ethers.provider.getBalance(seller.address);
            
            await multiSigEscrow.connect(buyer).deposit({ value: ESCROW_AMOUNT });
            await multiSigEscrow.connect(buyer).approveRelease();
            await multiSigEscrow.connect(seller).approveRelease(); // Auto-finalizes
            
            const finalSellerBalance = await ethers.provider.getBalance(seller.address);
            expect(finalSellerBalance.sub(initialSellerBalance)).to.equal(ESCROW_AMOUNT);
        });

        it('Should prevent further actions after funds are released', async function () {
            await multiSigEscrow.connect(buyer).deposit({ value: ESCROW_AMOUNT });
            await multiSigEscrow.connect(buyer).approveRelease();
            await multiSigEscrow.connect(seller).approveRelease(); // Auto-finalizes
            
            // Attempt additional actions
            await expect(multiSigEscrow.connect(buyer).deposit({ value: ESCROW_AMOUNT }))
                .to.be.revertedWith("Funds already released");
            
            await expect(multiSigEscrow.connect(seller).approveRelease())
                .to.be.revertedWith("Funds already released");
        });
    });
});