// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title Pepu Name Service (PNS)
 * @dev A decentralized naming system that maps .pepu names to token contract addresses
 * @dev Enables users to register human-readable names (e.g., $him.pepu) and map them to token addresses
 * @dev Handles USDC payments for registration and renewal, sending funds to a treasury address
 * @dev Supports dynamic pricing based on name length and admin controls for fee management
 */
contract PNS is Ownable, ReentrancyGuard {
    // ============ STRUCTS ============
    
    /**
     * @dev Structure to store name registration details
     */
    struct NameRecord {
        address tokenAddress;    // The token contract address this name maps to
        address owner;           // The current owner of this name
        uint256 expires;         // Expiration timestamp
        bool exists;             // Whether this name record exists
    }
    
    /**
     * @dev Structure to store pricing information
     */
    struct Pricing {
        uint256 defaultPrice;    // Default price for names >= 5 characters in USDC (6 decimals)
        uint256[] shortNamePrices; // Array of prices for 1-4 character names [1char, 2char, 3char, 4char]
    }
    
    // ============ STATE VARIABLES ============
    
    /// @dev Mapping from name to NameRecord
    mapping(string => NameRecord) public nameRecords;
    
    /// @dev USDC token contract address
    address public usdcAddress;
    
    /// @dev Treasury address to receive USDC payments
    address public treasuryAddress;
    
    /// @dev Pricing configuration
    Pricing public pricing;
    
    /// @dev Total USDC balance in the contract
    uint256 public totalUsdcBalance;
    
    // ============ EVENTS ============
    
    /**
     * @dev Emitted when a name is registered
     * @param name The registered name (e.g., "$him.pepu")
     * @param owner The address that registered the name
     * @param tokenAddress The token contract address this name maps to
     * @param expires The expiration timestamp
     * @param price The price paid in USDC
     */
    event NameRegistered(
        string indexed name,
        address indexed owner,
        address indexed tokenAddress,
        uint256 expires,
        uint256 price
    );
    
    /**
     * @dev Emitted when a name is renewed
     * @param name The renewed name
     * @param expires The new expiration timestamp
     * @param price The price paid in USDC
     */
    event NameRenewed(
        string indexed name,
        uint256 expires,
        uint256 price
    );
    
    /**
     * @dev Emitted when a token address is updated for a name
     * @param name The name whose token address was updated
     * @param oldTokenAddress The previous token address
     * @param newTokenAddress The new token address
     */
    event TokenAddressUpdated(
        string indexed name,
        address indexed oldTokenAddress,
        address indexed newTokenAddress
    );
    
    /**
     * @dev Emitted when pricing is updated
     * @param defaultPrice New default price for names >= 5 characters
     * @param shortNamePrices New prices for 1-4 character names
     */
    event PricingUpdated(
        uint256 defaultPrice,
        uint256[] shortNamePrices
    );
    
    /**
     * @dev Emitted when USDC is withdrawn to treasury
     * @param amount The amount withdrawn
     * @param treasury The treasury address
     */
    event UsdcWithdrawn(
        uint256 amount,
        address indexed treasury
    );
    
    // ============ ERRORS ============
    
    error NameAlreadyTaken(string name);
    error NameExpired(string name);
    error NameNotFound(string name);
    error InvalidNameFormat(string name);
    error InvalidTokenAddress();
    error InsufficientUsdcAllowance(uint256 required, uint256 allowed);
    error InsufficientUsdcBalance(uint256 required, uint256 balance);
    error TransferFailed();
    error InvalidPricing();
    error InvalidAddress();
    error NameNotOwned(string name);
    
    // ============ CONSTRUCTOR ============
    
    /**
     * @dev Constructor to initialize the PNS contract
     * @param _usdcAddress The USDC token contract address
     * @param _treasuryAddress The treasury address to receive payments
     * @param _defaultPrice Default registration price for names >= 5 characters in USDC (6 decimals)
     * @param _shortNamePrices Array of prices for 1-4 character names [1char, 2char, 3char, 4char] in USDC (6 decimals)
     */
    constructor(
        address _usdcAddress,
        address _treasuryAddress,
        uint256 _defaultPrice,
        uint256[] memory _shortNamePrices
    ) Ownable(msg.sender) {
        if (_usdcAddress == address(0)) revert InvalidAddress();
        if (_treasuryAddress == address(0)) revert InvalidAddress();
        if (_defaultPrice == 0) revert InvalidPricing();
        if (_shortNamePrices.length != 4) revert InvalidPricing();
        
        // Validate all short name prices are greater than 0
        for (uint256 i = 0; i < 4; i++) {
            if (_shortNamePrices[i] == 0) revert InvalidPricing();
        }
        
        usdcAddress = _usdcAddress;
        treasuryAddress = _treasuryAddress;
        pricing = Pricing({
            defaultPrice: _defaultPrice,
            shortNamePrices: _shortNamePrices
        });
    }
    
    // ============ PUBLIC FUNCTIONS ============
    
    /**
     * @dev Register a new .pepu name and map it to a token address
     * @param name The name to register (e.g., "$him.pepu")
     * @param tokenAddress The token contract address to map to
     * @notice User must approve USDC spending before calling this function
     */
    function registerName(string calldata name, address tokenAddress) 
        external 
        nonReentrant 
    {
        _validateName(name);
        _validateTokenAddress(tokenAddress);
        
        if (nameRecords[name].exists) {
            if (block.timestamp < nameRecords[name].expires) {
                revert NameAlreadyTaken(name);
            }
        }
        
        uint256 price = _calculatePrice(name);
        _processPayment(msg.sender, price);
        
        uint256 expires = block.timestamp + 365 days;
        
        nameRecords[name] = NameRecord({
            tokenAddress: tokenAddress,
            owner: msg.sender,
            expires: expires,
            exists: true
        });
        
        emit NameRegistered(name, msg.sender, tokenAddress, expires, price);
    }
    
    /**
     * @dev Renew an existing .pepu name for another year
     * @param name The name to renew
     * @notice User must approve USDC spending before calling this function
     */
    function renewName(string calldata name) external nonReentrant {
        _validateName(name);
        
        NameRecord storage record = nameRecords[name];
        if (!record.exists) revert NameNotFound(name);
        if (record.owner != msg.sender) revert NameNotOwned(name);
        
        uint256 price = _calculatePrice(name);
        _processPayment(msg.sender, price);
        
        record.expires = block.timestamp + 365 days;
        
        emit NameRenewed(name, record.expires, price);
    }
    
    /**
     * @dev Update the token address for a name owned by the caller
     * @param name The name to update
     * @param newTokenAddress The new token contract address
     */
    function updateTokenAddress(string calldata name, address newTokenAddress) external {
        _validateName(name);
        _validateTokenAddress(newTokenAddress);
        
        NameRecord storage record = nameRecords[name];
        if (!record.exists) revert NameNotFound(name);
        if (record.owner != msg.sender) revert NameNotOwned(name);
        if (block.timestamp >= record.expires) revert NameExpired(name);
        
        address oldTokenAddress = record.tokenAddress;
        record.tokenAddress = newTokenAddress;
        
        emit TokenAddressUpdated(name, oldTokenAddress, newTokenAddress);
    }
    
    // ============ VIEW FUNCTIONS ============
    
    /**
     * @dev Resolve a .pepu name to its token address
     * @param name The name to resolve
     * @return The token contract address, or address(0) if not found/expired
     */
    function resolveName(string calldata name) external view returns (address) {
        NameRecord storage record = nameRecords[name];
        if (!record.exists || block.timestamp >= record.expires) {
            return address(0);
        }
        return record.tokenAddress;
    }
    
    /**
     * @dev Get detailed information about a .pepu name
     * @param name The name to query
     * @return tokenAddress The token contract address
     * @return owner The current owner
     * @return expires The expiration timestamp
     * @return isValid Whether the name is valid and not expired
     */
    function getNameDetails(string calldata name) 
        external 
        view 
        returns (
            address tokenAddress,
            address owner,
            uint256 expires,
            bool isValid
        ) 
    {
        NameRecord storage record = nameRecords[name];
        if (!record.exists) {
            return (address(0), address(0), 0, false);
        }
        
        bool valid = block.timestamp < record.expires;
        return (record.tokenAddress, record.owner, record.expires, valid);
    }
    
    /**
     * @dev Check if a .pepu name is available for registration
     * @param name The name to check
     * @return True if the name is available, false otherwise
     */
    function isNameAvailable(string calldata name) external view returns (bool) {
        NameRecord storage record = nameRecords[name];
        if (!record.exists) return true;
        return block.timestamp >= record.expires;
    }
    
    /**
     * @dev Calculate the price for registering or renewing a name
     * @param name The name to calculate price for
     * @return The price in USDC (6 decimals)
     */
    function calculatePrice(string calldata name) external view returns (uint256) {
        return _calculatePrice(name);
    }
    
    /**
     * @dev Get current pricing configuration
     * @return defaultPrice Default registration price for names >= 5 characters
     * @return shortNamePrices Array of prices for 1-4 character names
     */
    function getPricing() external view returns (uint256, uint256[] memory) {
        return (pricing.defaultPrice, pricing.shortNamePrices);
    }
    
    // ============ ADMIN FUNCTIONS ============
    
    /**
     * @dev Update pricing configuration (owner only)
     * @param _defaultPrice New default price for names >= 5 characters in USDC (6 decimals)
     * @param _shortNamePrices New prices for 1-4 character names in USDC (6 decimals)
     */
    function updatePricing(
        uint256 _defaultPrice,
        uint256[] memory _shortNamePrices
    ) external onlyOwner {
        if (_defaultPrice == 0) revert InvalidPricing();
        if (_shortNamePrices.length != 4) revert InvalidPricing();
        
        // Validate all short name prices are greater than 0
        for (uint256 i = 0; i < 4; i++) {
            if (_shortNamePrices[i] == 0) revert InvalidPricing();
        }
        
        pricing.defaultPrice = _defaultPrice;
        pricing.shortNamePrices = _shortNamePrices;
        
        emit PricingUpdated(_defaultPrice, _shortNamePrices);
    }
    
    /**
     * @dev Update the USDC contract address (owner only)
     * @param _usdcAddress New USDC contract address
     */
    function setUsdcAddress(address _usdcAddress) external onlyOwner {
        if (_usdcAddress == address(0)) revert InvalidAddress();
        usdcAddress = _usdcAddress;
    }
    
    /**
     * @dev Update the treasury address (owner only)
     * @param _treasuryAddress New treasury address
     */
    function setTreasuryAddress(address _treasuryAddress) external onlyOwner {
        if (_treasuryAddress == address(0)) revert InvalidAddress();
        treasuryAddress = _treasuryAddress;
    }
    
    /**
     * @dev Withdraw accumulated USDC to the treasury (owner only)
     * @param amount Amount of USDC to withdraw
     */
    function withdrawUsdc(uint256 amount) external onlyOwner nonReentrant {
        if (amount == 0) revert InvalidPricing();
        if (amount > totalUsdcBalance) revert InsufficientUsdcBalance(amount, totalUsdcBalance);
        
        totalUsdcBalance -= amount;
        
        bool success = IERC20(usdcAddress).transfer(treasuryAddress, amount);
        if (!success) revert TransferFailed();
        
        emit UsdcWithdrawn(amount, treasuryAddress);
    }
    
    /**
     * @dev Withdraw all accumulated USDC to the treasury (owner only)
     */
    function withdrawAllUsdc() external onlyOwner nonReentrant {
        uint256 amount = totalUsdcBalance;
        if (amount == 0) revert InvalidPricing();
        
        totalUsdcBalance = 0;
        
        bool success = IERC20(usdcAddress).transfer(treasuryAddress, amount);
        if (!success) revert TransferFailed();
        
        emit UsdcWithdrawn(amount, treasuryAddress);
    }
    
    // ============ INTERNAL FUNCTIONS ============
    
    /**
     * @dev Validate that a name has the correct $name.pepu format
     * @param name The name to validate
     */
    function _validateName(string calldata name) internal pure {
        bytes memory nameBytes = bytes(name);
        if (nameBytes.length < 7) revert InvalidNameFormat(name); // Minimum: "$a.pepu"
        
        // Check if name starts with "$"
        if (nameBytes[0] != 0x24) revert InvalidNameFormat(name); // "$"
        
        // Check if name ends with ".pepu"
        if (nameBytes.length >= 6) {
            bool endsWithPepu = 
                nameBytes[nameBytes.length - 5] == 0x2e && // "."
                nameBytes[nameBytes.length - 4] == 0x70 && // "p"
                nameBytes[nameBytes.length - 3] == 0x65 && // "e"
                nameBytes[nameBytes.length - 2] == 0x70 && // "p"
                nameBytes[nameBytes.length - 1] == 0x75;   // "u"
            
            if (!endsWithPepu) revert InvalidNameFormat(name);
        } else {
            revert InvalidNameFormat(name);
        }
        
        // Check for valid characters in the name part (alphanumeric and hyphens only)
        // Skip the first character ($) and last 5 characters (.pepu)
        for (uint256 i = 1; i < nameBytes.length - 5; i++) {
            bytes1 char = nameBytes[i];
            bool isValidChar = 
                (char >= 0x30 && char <= 0x39) || // 0-9
                (char >= 0x41 && char <= 0x5a) || // A-Z
                (char >= 0x61 && char <= 0x7a) || // a-z
                (char == 0x2d);                   // -
            
            if (!isValidChar) revert InvalidNameFormat(name);
        }
    }
    
    /**
     * @dev Validate that a token address is not zero
     * @param tokenAddress The address to validate
     */
    function _validateTokenAddress(address tokenAddress) internal pure {
        if (tokenAddress == address(0)) revert InvalidTokenAddress();
    }
    
    /**
     * @dev Calculate the price for a name based on its length
     * @param name The name to calculate price for
     * @return The price in USDC (6 decimals)
     */
    function _calculatePrice(string calldata name) internal view returns (uint256) {
        // Get the name part without "$" prefix and ".pepu" suffix
        bytes memory nameBytes = bytes(name);
        uint256 nameLength = nameBytes.length - 6; // Subtract "$" and ".pepu" length
        
        if (nameLength <= 4) {
            // Use sliding scale for 1-4 characters
            return pricing.shortNamePrices[nameLength - 1];
        }
        // Use default price for 5+ characters
        return pricing.defaultPrice;
    }
    
    /**
     * @dev Process USDC payment from user to contract
     * @param from The address to transfer USDC from
     * @param amount The amount to transfer
     */
    function _processPayment(address from, uint256 amount) internal {
        IERC20 usdc = IERC20(usdcAddress);
        
        uint256 allowance = usdc.allowance(from, address(this));
        if (allowance < amount) {
            revert InsufficientUsdcAllowance(amount, allowance);
        }
        
        bool success = usdc.transferFrom(from, address(this), amount);
        if (!success) revert TransferFailed();
        
        totalUsdcBalance += amount;
    }
} 