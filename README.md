# Pepu Name Service (PNS) Smart Contracts

A decentralized naming system that maps `.pepu` names (e.g., `$him.pepu`) to token contract addresses on the PepeUnchained blockchain. This enables human-readable names for token trading, making it easier for users to interact with tokens without remembering complex addresses.

## 🚀 Features

- **Name Registration**: Register `$name.pepu` names and map them to token addresses
- **Dynamic Pricing**: Sliding scale pricing based on name length (1 char: $20, 2 chars: $18, 3 chars: $15, 4 chars: $12, 5+ chars: $10)
- **USDC Payments**: Secure payment handling with USDC token
- **Treasury Management**: Automatic fund forwarding to treasury address
- **Name Renewal**: Extend name ownership for another year
- **Token Address Updates**: Update mapped token addresses for owned names
- **Admin Controls**: Manage pricing, USDC address, and treasury settings
- **Gas-Free Queries**: View functions for name resolution and details

## 📋 Prerequisites

- Node.js (v16 or higher)
- npm or yarn
- A wallet with PEPU tokens for gas fees
- USDC tokens for name registration

## 🛠️ Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd pns-contracts
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Set up environment variables**
   ```bash
   cp env.example .env
   # Edit .env with your configuration
   ```

4. **Configure deployment**
   - Update `hardhat.config.js` with your private key in the accounts array
   - Set the correct USDC contract address for PepeUnchained
   - Set your treasury address

## 🔧 Configuration

### Environment Variables

Create a `.env` file with the following variables:

```env
# USDC Contract Address on PepeUnchained
USDC_ADDRESS=0x0000000000000000000000000000000000000000

# Treasury Address to receive USDC payments
TREASURY_ADDRESS=0x0000000000000000000000000000000000000000
```

### Hardhat Configuration

Update `hardhat.config.js` with your private key:

```javascript
accounts: ["your_private_key_here"],
```

## 🚀 Deployment

### Compile Contracts

```bash
npm run compile
```

### Deploy to PepeUnchained

```bash
npm run deploy:mainnet
```

Or manually:

```bash
npx hardhat run scripts/deploy.js --network pepeUnchained
```

## 📖 Usage Examples

### Registering a Name

```javascript
// 1. Check price first
const price = await pnsContract.calculatePrice("$him.pepu");
console.log("Price:", ethers.formatUnits(price, 6), "USDC"); // Will show $15 for 3 characters

// 2. Approve USDC spending
const usdcContract = new ethers.Contract(usdcAddress, usdcABI, signer);
await usdcContract.approve(pnsAddress, price);

// 3. Register the name
const pnsContract = new ethers.Contract(pnsAddress, pnsABI, signer);
await pnsContract.registerName("$him.pepu", tokenAddress);
```

### Resolving a Name

```javascript
// Get token address for a name
const tokenAddress = await pnsContract.resolveName("$him.pepu");
console.log("Token Address:", tokenAddress);
```

### Getting Name Details

```javascript
// Get full name information
const details = await pnsContract.getNameDetails("$him.pepu");
console.log("Token Address:", details.tokenAddress);
console.log("Owner:", details.owner);
console.log("Expires:", new Date(details.expires * 1000));
console.log("Is Valid:", details.isValid);
```

### Renewing a Name

```javascript
// 1. Check price first
const price = await pnsContract.calculatePrice("$him.pepu");

// 2. Approve USDC spending
await usdcContract.approve(pnsAddress, price);

// 3. Renew the name
await pnsContract.renewName("$him.pepu");
```

### Updating Token Address

```javascript
// Update the token address for an owned name
await pnsContract.updateTokenAddress("$him.pepu", newTokenAddress);
```

## 🔍 Contract Functions

### Public Functions

- `registerName(string name, address tokenAddress)` - Register a new name
- `renewName(string name)` - Renew an existing name
- `updateTokenAddress(string name, address newTokenAddress)` - Update token address

### View Functions

- `resolveName(string name) returns (address)` - Get token address for a name
- `getNameDetails(string name) returns (address, address, uint256, bool)` - Get full name details
- `isNameAvailable(string name) returns (bool)` - Check if name is available
- `calculatePrice(string name) returns (uint256)` - Calculate registration price
- `getPricing() returns (uint256, uint256[] memory)` - Get current pricing

### Admin Functions (Owner Only)

- `updatePricing(uint256 defaultPrice, uint256[] memory shortNamePrices)` - Update pricing
- `setUsdcAddress(address usdcAddress)` - Update USDC contract address
- `setTreasuryAddress(address treasuryAddress)` - Update treasury address
- `withdrawUsdc(uint256 amount)` - Withdraw USDC to treasury
- `withdrawAllUsdc()` - Withdraw all USDC to treasury

## 💰 Pricing

- **1 Character**: 20 USDC/year (e.g., `$a.pepu`)
- **2 Characters**: 18 USDC/year (e.g., `$hi.pepu`)
- **3 Characters**: 15 USDC/year (e.g., `$him.pepu`)
- **4 Characters**: 12 USDC/year (e.g., `$test.pepu`)
- **5+ Characters**: 10 USDC/year (e.g., `$verylongname.pepu`)
- **Gas Fees**: ~$2-10 depending on network conditions

## 🔒 Security Features

- **Reentrancy Protection**: All payment functions are protected
- **Input Validation**: Comprehensive name and address validation
- **Access Control**: Admin functions restricted to contract owner
- **Checks-Effects-Interactions**: Secure state change patterns
- **Error Handling**: Custom errors with descriptive messages

## 📊 Events

The contract emits events for indexing and tracking:

- `NameRegistered(string name, address owner, address tokenAddress, uint256 expires, uint256 price)`
- `NameRenewed(string name, uint256 expires, uint256 price)`
- `TokenAddressUpdated(string name, address oldTokenAddress, address newTokenAddress)`
- `PricingUpdated(uint256 defaultPrice, uint256[] shortNamePrices)`
- `UsdcWithdrawn(uint256 amount, address treasury)`

## 🔧 Integration

### Frontend Integration

```javascript
// Example: Resolve name in a DEX
const tokenAddress = await pnsContract.resolveName("$him.pepu");
if (tokenAddress !== ethers.ZeroAddress) {
    // Use tokenAddress for trading
    await dexContract.swap(tokenAddress, amount);
}
```

### SDK Integration

```javascript
// Example: Check name availability before registration
const isAvailable = await pnsContract.isNameAvailable("$him.pepu");
if (isAvailable) {
    const price = await pnsContract.calculatePrice("$him.pepu");
    console.log(`Registration price: ${ethers.formatUnits(price, 6)} USDC`);
}
```

## 🧪 Testing

The contract includes comprehensive validation and error handling. Test scenarios:

1. **Name Registration**: Valid and invalid names
2. **Payment Processing**: USDC approval and transfer
3. **Name Resolution**: Existing and non-existing names
4. **Admin Functions**: Access control and parameter validation
5. **Edge Cases**: Expired names, insufficient balances

## 📝 License

MIT License - see LICENSE file for details.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## 📞 Support

For questions or support:
- Create an issue in the repository
- Contact the development team
- Check the documentation

---

**Note**: This contract is designed for the PepeUnchained blockchain. Ensure you have the correct USDC contract address and sufficient PEPU tokens for gas fees before deployment. 