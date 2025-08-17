const { ethers } = require("hardhat");

async function main() {
    console.log("🔍 Verifying PNS contract...");

    // Contract address from deployment (replace with actual address after deployment)
    const CONTRACT_ADDRESS = "0x59DCdf82AC64A0847eeE9aF05CB8C0BFd1a4e418"; // Replace this after deployment

    // Constructor arguments (same as deployment)
    const USDC_ADDRESS = "0x20fB684Bfc1aBAaD3AceC5712f2Aa30bd494dF74";
    const TREASURY_ADDRESS = "0xD1B77E5BE43d705549E38a23b59CF5365f17E227";

    // Pricing configuration (in USDC with 6 decimals)
    const DEFAULT_PRICE = ethers.parseUnits("10", 6); // $10 USDC for names >= 5 characters
    const SHORT_NAME_PRICES = [
        ethers.parseUnits("20", 6), // 1 character: $20 USDC
        ethers.parseUnits("18", 6), // 2 characters: $18 USDC
        ethers.parseUnits("15", 6), // 3 characters: $15 USDC
        ethers.parseUnits("12", 6) // 4 characters: $12 USDC
    ];

    console.log("📋 Verification Details:");
    console.log("   Contract Address:", CONTRACT_ADDRESS);
    console.log("   USDC Address:", USDC_ADDRESS);
    console.log("   Treasury Address:", TREASURY_ADDRESS);
    console.log("   Default Price:", ethers.formatUnits(DEFAULT_PRICE, 6), "USDC");
    console.log("   Short Name Prices:", SHORT_NAME_PRICES.map(price => ethers.formatUnits(price, 6) + " USDC"));

    try {
        // Verify the contract
        await hre.run("verify:verify", {
            address: CONTRACT_ADDRESS,
            constructorArguments: [
                USDC_ADDRESS,
                TREASURY_ADDRESS,
                DEFAULT_PRICE,
                SHORT_NAME_PRICES
            ],
            network: "pepeUnchained"
        });

        console.log("✅ Contract verified successfully!");
        console.log("🔗 View contract at: https://pepuscan.com/address/" + CONTRACT_ADDRESS);

    } catch (error) {
        if (error.message.includes("Already Verified")) {
            console.log("✅ Contract is already verified!");
        } else {
            console.error("❌ Verification failed:", error.message);
            console.log("\n📝 Manual verification steps for PepuScan:");
            console.log("1. Go to: https://pepuscan.com/address/" + CONTRACT_ADDRESS);
            console.log("2. Click 'Contract' tab");
            console.log("3. Click 'Verify and Publish' (if available)");
            console.log("4. If verification is not available, you can:");
            console.log("   - Share the contract source code on GitHub");
            console.log("   - Document the deployment details");
            console.log("   - Use the contract address for frontend integration");
            console.log("\n📋 Contract Details for Documentation:");
            console.log("   Contract Address:", CONTRACT_ADDRESS);
            console.log("   USDC Address:", USDC_ADDRESS);
            console.log("   Treasury Address:", TREASURY_ADDRESS);
            console.log("   Default Price:", ethers.formatUnits(DEFAULT_PRICE, 6), "USDC");
            console.log("   Short Name Prices:", SHORT_NAME_PRICES.map(price => ethers.formatUnits(price, 6) + " USDC"));
            console.log("   Compiler Version: 0.8.20");
            console.log("   Optimization: Yes (200 runs)");
        }
    }
}

main()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error("❌ Verification script failed:", error);
        process.exit(1);
    });