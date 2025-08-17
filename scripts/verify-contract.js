const { ethers } = require("hardhat");

async function main() {
    console.log("🔍 Verifying PNS contract on PepeUnchained...");

    const CONTRACT_ADDRESS = "0x59DCdf82AC64A0847eeE9aF05CB8C0BFd1a4e418";
    const USDC_ADDRESS = "0x20fB684Bfc1aBAaD3AceC5712f2Aa30bd494dF74";
    const TREASURY_ADDRESS = "0xD1B77E5BE43d705549E38a23b59CF5365f17E227";
    const DEFAULT_PRICE = "10000000"; // 10 USDC with 6 decimals
    const SHORT_NAME_PRICES = ["20000000", "18000000", "15000000", "12000000"]; // 20, 18, 15, 12 USDC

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
            network: "pepe-unchained-mainnet"
        });

        console.log("✅ Contract verified successfully!");
        console.log("🔗 View contract at: https://explorer-pepu-v2-mainnet-0.t.conduit.xyz:443/address/" + CONTRACT_ADDRESS);

    } catch (error) {
        console.error("❌ Verification failed:", error.message);

        if (error.message.includes("Already Verified")) {
            console.log("✅ Contract is already verified!");
            console.log("🔗 View contract at: https://explorer-pepu-v2-mainnet-0.t.conduit.xyz:443/address/" + CONTRACT_ADDRESS);
        } else {
            console.log("\n📝 Manual verification command:");
            console.log(`npx hardhat verify --network pepe-unchained-mainnet ${CONTRACT_ADDRESS} "${USDC_ADDRESS}" "${TREASURY_ADDRESS}" "${DEFAULT_PRICE}" '["${SHORT_NAME_PRICES.join('","')}"]'`);

            console.log("\n📝 Or try this alternative format:");
            console.log(`npx hardhat verify --network pepe-unchained-mainnet ${CONTRACT_ADDRESS} "${USDC_ADDRESS}" "${TREASURY_ADDRESS}" "${DEFAULT_PRICE}" "[${SHORT_NAME_PRICES.join(',')}]"`);
        }
    }
}

main()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error("❌ Verification script failed:", error);
        process.exit(1);
    });