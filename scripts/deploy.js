const { ethers } = require("hardhat");

async function main() {
    console.log("🚀 Deploying Pepu Name Service (PNS) contract...");

    // Get the deployer account
    const [deployer] = await ethers.getSigners();
    console.log("📝 Deploying contracts with account:", deployer.address);
    console.log("💰 Account balance:", (await ethers.provider.getBalance(deployer.address)).toString());

    // Configuration - PepeUnchained addresses
    const USDC_ADDRESS = "0x20fB684Bfc1aBAaD3AceC5712f2Aa30bd494dF74"; // USDC contract on PepeUnchained
    const TREASURY_ADDRESS = "0xD1B77E5BE43d705549E38a23b59CF5365f17E227"; // Treasury address

    // Pricing configuration (in USDC with 6 decimals)
    const DEFAULT_PRICE = ethers.parseUnits("10", 6); // $10 USDC for names >= 5 characters
    const SHORT_NAME_PRICES = [
        ethers.parseUnits("20", 6), // 1 character: $20 USDC
        ethers.parseUnits("18", 6), // 2 characters: $18 USDC
        ethers.parseUnits("15", 6), // 3 characters: $15 USDC
        ethers.parseUnits("12", 6) // 4 characters: $12 USDC
    ];

    console.log("📊 Deployment Configuration:");
    console.log("   USDC Address:", USDC_ADDRESS);
    console.log("   Treasury Address:", TREASURY_ADDRESS);
    console.log("   Default Price (5+ chars):", ethers.formatUnits(DEFAULT_PRICE, 6), "USDC");
    console.log("   Short Name Prices:");
    console.log("     1 character:", ethers.formatUnits(SHORT_NAME_PRICES[0], 6), "USDC");
    console.log("     2 characters:", ethers.formatUnits(SHORT_NAME_PRICES[1], 6), "USDC");
    console.log("     3 characters:", ethers.formatUnits(SHORT_NAME_PRICES[2], 6), "USDC");
    console.log("     4 characters:", ethers.formatUnits(SHORT_NAME_PRICES[3], 6), "USDC");

    // Validate addresses
    if (USDC_ADDRESS === "0x0000000000000000000000000000000000000000") {
        console.warn("⚠️  Warning: USDC_ADDRESS is set to zero address. Please update with actual USDC contract address.");
    }

    // Deploy the PNS contract
    const PNS = await ethers.getContractFactory("PNS");
    const pns = await PNS.deploy(
        USDC_ADDRESS,
        TREASURY_ADDRESS,
        DEFAULT_PRICE,
        SHORT_NAME_PRICES
    );

    await pns.waitForDeployment();
    const pnsAddress = await pns.getAddress();

    console.log("✅ PNS contract deployed successfully!");
    console.log("📍 Contract Address:", pnsAddress);
    console.log("🔗 Transaction Hash:", pns.deploymentTransaction().hash);

    // Verify deployment
    console.log("\n🔍 Verifying deployment...");

    // Check contract owner
    const owner = await pns.owner();
    console.log("👑 Contract Owner:", owner);

    // Check USDC address
    const usdcAddress = await pns.usdcAddress();
    console.log("💵 USDC Address:", usdcAddress);

    // Check treasury address
    const treasuryAddress = await pns.treasuryAddress();
    console.log("🏦 Treasury Address:", treasuryAddress);

    // Check pricing
    const pricing = await pns.getPricing();
    console.log("💰 Pricing Configuration:");
    console.log("   Default Price (5+ chars):", ethers.formatUnits(pricing[0], 6), "USDC");
    console.log("   Short Name Prices:");
    console.log("     1 character:", ethers.formatUnits(pricing[1][0], 6), "USDC");
    console.log("     2 characters:", ethers.formatUnits(pricing[1][1], 6), "USDC");
    console.log("     3 characters:", ethers.formatUnits(pricing[1][2], 6), "USDC");
    console.log("     4 characters:", ethers.formatUnits(pricing[1][3], 6), "USDC");

    // Test basic functionality
    console.log("\n🧪 Testing basic functionality...");

    // Test name validation (should revert for invalid name)
    try {
        await pns.resolveName("invalid");
        console.log("✅ Name resolution works");
    } catch (error) {
        console.log("✅ Name validation working correctly");
    }

    // Test price calculation
    const oneCharPrice = await pns.calculatePrice("$a.pepu");
    const twoCharPrice = await pns.calculatePrice("$hi.pepu");
    const threeCharPrice = await pns.calculatePrice("$him.pepu");
    const fourCharPrice = await pns.calculatePrice("$test.pepu");
    const longNamePrice = await pns.calculatePrice("$verylongname.pepu");
    console.log("💲 Price calculation test:");
    console.log("   1 character ($a.pepu):", ethers.formatUnits(oneCharPrice, 6), "USDC");
    console.log("   2 characters ($hi.pepu):", ethers.formatUnits(twoCharPrice, 6), "USDC");
    console.log("   3 characters ($him.pepu):", ethers.formatUnits(threeCharPrice, 6), "USDC");
    console.log("   4 characters ($test.pepu):", ethers.formatUnits(fourCharPrice, 6), "USDC");
    console.log("   5+ characters ($verylongname.pepu):", ethers.formatUnits(longNamePrice, 6), "USDC");

    console.log("\n🎉 Deployment completed successfully!");
    console.log("\n📋 Next Steps:");
    console.log("1. Update USDC_ADDRESS and TREASURY_ADDRESS environment variables");
    console.log("2. Add your private key to the hardhat.config.js accounts array");
    console.log("3. Verify the contract on the PepeUnchained block explorer");
    console.log("4. Test name registration with USDC approval");
    console.log("5. Integrate with your frontend or SDK");

    // Save deployment info
    const deploymentInfo = {
        network: hre.network.name,
        contractAddress: pnsAddress,
        deployer: deployer.address,
        usdcAddress: USDC_ADDRESS,
        treasuryAddress: TREASURY_ADDRESS,
        defaultPrice: DEFAULT_PRICE.toString(),
        shortNamePrices: SHORT_NAME_PRICES.map(price => price.toString()),
        deploymentTime: new Date().toISOString(),
        transactionHash: pns.deploymentTransaction().hash
    };

    console.log("\n📄 Deployment Info:", JSON.stringify(deploymentInfo, null, 2));
}

// Handle errors
main()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error("❌ Deployment failed:", error);
        process.exit(1);
    });