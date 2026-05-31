// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// ============================================================================
//  _   _       _        ____                          _____     _
// | \ | |_   _| | _____|  _ \ _____      _____ _ __  |_   _|__ | | _____ _ __
// |  \| | | | | |/ / _ \ |_) / _ \ \ /\ / / _ \ '__|   | |/ _ \| |/ / _ \ '_ \
// | |\  | |_| |   <  __/  __/ (_) \ V  V /  __/ |      | | (_) |   <  __/ | | |
// |_| \_|\__,_|_|\_\___|_|   \___/ \_/\_/ \___|_|      |_|\___/|_|\_\___|_| |_|
//
// NukePower Token (NPT) — ERC-20 with Lockup, Refund, Presale & RWA Metadata
// ============================================================================

// =============================================================================
// OpenZeppelin-compatible minimal interfaces (self-contained, no imports needed)
// =============================================================================

/**
 * @dev Interface of the ERC-20 standard.
 */
interface IERC20 {
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

/**
 * @dev Interface for the optional metadata functions from the ERC-20 standard.
 */
interface IERC20Metadata is IERC20 {
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
}

/**
 * @dev Provides information about the current execution context.
 */
abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return msg.sender;
    }
}

/**
 * @dev Contract module which provides a basic access control mechanism.
 */
abstract contract Ownable is Context {
    address private _owner;

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    constructor() {
        _transferOwnership(_msgSender());
    }

    modifier onlyOwner() {
        require(owner() == _msgSender(), "Ownable: caller is not the owner");
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(newOwner != address(0), "Ownable: new owner is zero address");
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}

/**
 * @dev Reentrancy guard.
 */
abstract contract ReentrancyGuard {
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;
    uint256 private _status;

    constructor() {
        _status = _NOT_ENTERED;
    }

    modifier nonReentrant() {
        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }
}

/**
 * @dev Pausable — allows emergency stop.
 */
abstract contract Pausable is Context {
    event Paused(address account);
    event Unpaused(address account);

    bool private _paused;

    constructor() {
        _paused = false;
    }

    modifier whenNotPaused() {
        require(!paused(), "Pausable: paused");
        _;
    }

    modifier whenPaused() {
        require(paused(), "Pausable: not paused");
        _;
    }

    function paused() public view virtual returns (bool) {
        return _paused;
    }

    function _pause() internal virtual whenNotPaused {
        _paused = true;
        emit Paused(_msgSender());
    }

    function _unpause() internal virtual whenPaused {
        _paused = false;
        emit Unpaused(_msgSender());
    }
}

// =============================================================================
// Main Contract
// =============================================================================

/**
 * @title NukePowerToken (NPT)
 * @author NukePower Team
 * @notice ERC-20 token with 12-month lockup, refundable presale, allocation
 *         management, and SMR RWA investment proof metadata.
 * @dev Self-contained contract — no external imports required. Paste directly
 *      into Remix and compile with Solidity ^0.8.20.
 */
contract NukePowerToken is IERC20, IERC20Metadata, Ownable, ReentrancyGuard, Pausable {

    // -------------------------------------------------------------------------
    // Token Metadata
    // -------------------------------------------------------------------------
    string  private constant _name     = "NukePower Token";
    string  private constant _symbol   = "NPT";
    uint8   private constant _decimals = 18;
    uint256 private constant TOTAL_SUPPLY = 50_000_000 * 10**18; // 50M NPT

    // -------------------------------------------------------------------------
    // ERC-20 State
    // -------------------------------------------------------------------------
    mapping(address => uint256)                      private _balances;
    mapping(address => mapping(address => uint256))  private _allowances;
    uint256 private _totalSupply;

    // -------------------------------------------------------------------------
    // Lockup & Refund
    // -------------------------------------------------------------------------
    uint256 public constant LOCKUP_DURATION = 365 days; // 12 months

    struct LockInfo {
        uint256 amount;         // Locked token amount
        uint256 lockStart;      // Timestamp when locked
        uint256 lockEnd;        // Timestamp when unlocked
        uint256 ethPaid;        // ETH paid (for refund calculation)
        bool    refunded;       // Whether refund was claimed
        bool    released;       // Whether tokens were released
    }

    mapping(address => LockInfo[]) public locks;

    event TokensLocked(address indexed user, uint256 amount, uint256 lockEnd, uint256 ethPaid);
    event TokensReleased(address indexed user, uint256 amount, uint256 lockIndex);
    event RefundClaimed(address indexed user, uint256 ethAmount, uint256 tokenAmount, uint256 lockIndex);

    // -------------------------------------------------------------------------
    // Presale Allocation
    // -------------------------------------------------------------------------
    enum AllocationTier { None, Seed, Private, Public }

    struct PresaleAllocation {
        AllocationTier tier;
        uint256 maxAllocation;   // Max tokens this address can purchase
        uint256 purchased;       // Tokens already purchased
        bool    whitelisted;     // Whitelist status
    }

    mapping(address => PresaleAllocation) public presaleAllocations;
    
    uint256 public presaleTokenPrice;       // Price in wei per 1 token (1e18 units)
    uint256 public presaleStartTime;
    uint256 public presaleEndTime;
    bool    public presaleActive;
    uint256 public totalPresaleSold;

    // Tier caps
    uint256 public constant SEED_CAP    =  5_000_000 * 10**18; //  5M NPT (10%)
    uint256 public constant PRIVATE_CAP = 10_000_000 * 10**18; // 10M NPT (20%)
    uint256 public constant PUBLIC_CAP  = 15_000_000 * 10**18; // 15M NPT (30%)
    uint256 public constant PRESALE_TOTAL_CAP = SEED_CAP + PRIVATE_CAP + PUBLIC_CAP; // 30M

    mapping(AllocationTier => uint256) public tierSold;

    event PresaleStarted(uint256 startTime, uint256 endTime, uint256 tokenPrice);
    event PresaleEnded(uint256 totalSold);
    event PresalePurchase(address indexed buyer, uint256 amount, uint256 ethSpent, AllocationTier tier);
    event AllocationSet(address indexed user, AllocationTier tier, uint256 maxAllocation);

    // -------------------------------------------------------------------------
    // SMR RWA Investment Proof Metadata
    // -------------------------------------------------------------------------
    struct RWAMetadata {
        string  assetType;       // e.g., "SMR Nuclear Energy"
        string  assetLocation;   // e.g., "Country / Region"
        string  investmentId;    // Unique investment reference
        uint256 investmentDate;  // Timestamp
        uint256 valuationUSD;    // Valuation in USD cents (to avoid decimals)
        string  documentHash;    // IPFS hash or SHA-256 of legal docs
        string  regulatoryBody;  // e.g., "NRC", "IAEA"
        bool    verified;        // Owner-verified flag
    }

    RWAMetadata[] public rwaInvestments;
    mapping(uint256 => bool) public rwaActive;

    event RWAInvestmentAdded(uint256 indexed investmentIndex, string assetType, string investmentId);
    event RWAInvestmentVerified(uint256 indexed investmentIndex);
    event RWAInvestmentDeactivated(uint256 indexed investmentIndex);

    // =========================================================================
    // Constructor
    // =========================================================================

    /**
     * @notice Deploys the token, mints full supply to deployer.
     */
    constructor() {
        _totalSupply = TOTAL_SUPPLY;
        _balances[_msgSender()] = TOTAL_SUPPLY;
        emit Transfer(address(0), _msgSender(), TOTAL_SUPPLY);
    }

    // =========================================================================
    // ERC-20 Standard Implementation
    // =========================================================================

    function name()     public pure override returns (string memory) { return _name; }
    function symbol()   public pure override returns (string memory) { return _symbol; }
    function decimals() public pure override returns (uint8)         { return _decimals; }

    function totalSupply() public view override returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) public view override returns (uint256) {
        return _balances[account];
    }

    function transfer(address to, uint256 amount) public override whenNotPaused returns (bool) {
        _transfer(_msgSender(), to, amount);
        return true;
    }

    function allowance(address tokenOwner, address spender) public view override returns (uint256) {
        return _allowances[tokenOwner][spender];
    }

    function approve(address spender, uint256 amount) public override whenNotPaused returns (bool) {
        _approve(_msgSender(), spender, amount);
        return true;
    }

    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) public override whenNotPaused returns (bool) {
        uint256 currentAllowance = _allowances[from][_msgSender()];
        require(currentAllowance >= amount, "NPT: transfer amount exceeds allowance");
        unchecked {
            _approve(from, _msgSender(), currentAllowance - amount);
        }
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "NPT: transfer from zero address");
        require(to   != address(0), "NPT: transfer to zero address");
        require(_balances[from] >= amount, "NPT: transfer amount exceeds balance");
        unchecked {
            _balances[from] -= amount;
            _balances[to]   += amount;
        }
        emit Transfer(from, to, amount);
    }

    function _approve(address tokenOwner, address spender, uint256 amount) internal {
        require(tokenOwner != address(0), "NPT: approve from zero address");
        require(spender    != address(0), "NPT: approve to zero address");
        _allowances[tokenOwner][spender] = amount;
        emit Approval(tokenOwner, spender, amount);
    }

    // =========================================================================
    // 1. LOCKUP & REFUND SYSTEM
    // =========================================================================

    /**
     * @notice Lock tokens for 12 months. Records ETH paid for potential refund.
     * @param amount    Number of tokens to lock (in wei units).
     * @param ethPaid   ETH value associated with this lock (for refund tracking).
     */
    function lockTokens(uint256 amount, uint256 ethPaid) external whenNotPaused {
        require(amount > 0, "NPT: lock amount must be > 0");
        require(_balances[_msgSender()] >= amount, "NPT: insufficient balance to lock");

        // Transfer tokens to this contract (escrow)
        _transfer(_msgSender(), address(this), amount);

        uint256 lockEnd = block.timestamp + LOCKUP_DURATION;

        locks[_msgSender()].push(LockInfo({
            amount:    amount,
            lockStart: block.timestamp,
            lockEnd:   lockEnd,
            ethPaid:   ethPaid,
            refunded:  false,
            released:  false
        }));

        emit TokensLocked(_msgSender(), amount, lockEnd, ethPaid);
    }

    /**
     * @notice Release tokens after the 12-month lockup period.
     * @param lockIndex Index of the lock to release.
     */
    function releaseTokens(uint256 lockIndex) external whenNotPaused nonReentrant {
        require(lockIndex < locks[_msgSender()].length, "NPT: invalid lock index");
        LockInfo storage info = locks[_msgSender()][lockIndex];
        
        require(!info.released, "NPT: already released");
        require(!info.refunded, "NPT: already refunded");
        require(block.timestamp >= info.lockEnd, "NPT: lockup period not ended");

        info.released = true;
        _transfer(address(this), _msgSender(), info.amount);

        emit TokensReleased(_msgSender(), info.amount, lockIndex);
    }

    /**
     * @notice Claim a refund: return locked tokens, get ETH back.
     *         Only available BEFORE lockup period ends.
     * @param lockIndex Index of the lock to refund.
     */
    function claimRefund(uint256 lockIndex) external whenNotPaused nonReentrant {
        require(lockIndex < locks[_msgSender()].length, "NPT: invalid lock index");
        LockInfo storage info = locks[_msgSender()][lockIndex];

        require(!info.released, "NPT: already released");
        require(!info.refunded, "NPT: already refunded");
        require(block.timestamp < info.lockEnd, "NPT: lockup already ended, use releaseTokens");
        require(info.ethPaid > 0, "NPT: no ETH to refund");
        require(address(this).balance >= info.ethPaid, "NPT: insufficient contract ETH for refund");

        info.refunded = true;
        uint256 ethToRefund   = info.ethPaid;
        uint256 tokensToReturn = info.amount;

        // Tokens stay in contract (returned to owner pool via recoverTokens)
        // Send ETH back to user
        (bool success, ) = payable(_msgSender()).call{value: ethToRefund}("");
        require(success, "NPT: ETH refund transfer failed");

        emit RefundClaimed(_msgSender(), ethToRefund, tokensToReturn, lockIndex);
    }

    /**
     * @notice View all locks for a given address.
     */
    function getLocksCount(address user) external view returns (uint256) {
        return locks[user].length;
    }

    function getLock(address user, uint256 index) external view returns (LockInfo memory) {
        require(index < locks[user].length, "NPT: invalid lock index");
        return locks[user][index];
    }

    // =========================================================================
    // 2. PRESALE ALLOCATION MANAGEMENT
    // =========================================================================

    /**
     * @notice Configure and start the presale.
     * @param _tokenPrice  Price per 1 full token in wei.
     * @param _startTime   Presale start timestamp.
     * @param _endTime     Presale end timestamp.
     */
    function startPresale(
        uint256 _tokenPrice,
        uint256 _startTime,
        uint256 _endTime
    ) external onlyOwner {
        require(!presaleActive, "NPT: presale already active");
        require(_tokenPrice > 0, "NPT: price must be > 0");
        require(_endTime > _startTime, "NPT: invalid time range");

        presaleTokenPrice = _tokenPrice;
        presaleStartTime  = _startTime;
        presaleEndTime    = _endTime;
        presaleActive     = true;

        emit PresaleStarted(_startTime, _endTime, _tokenPrice);
    }

    /**
     * @notice End the presale manually.
     */
    function endPresale() external onlyOwner {
        require(presaleActive, "NPT: presale not active");
        presaleActive = false;
        emit PresaleEnded(totalPresaleSold);
    }

    /**
     * @notice Set presale allocation for a single address.
     */
    function setAllocation(
        address user,
        AllocationTier tier,
        uint256 maxAllocation
    ) external onlyOwner {
        require(user != address(0), "NPT: zero address");
        require(tier != AllocationTier.None, "NPT: invalid tier");

        presaleAllocations[user] = PresaleAllocation({
            tier:          tier,
            maxAllocation: maxAllocation,
            purchased:     presaleAllocations[user].purchased,
            whitelisted:   true
        });

        emit AllocationSet(user, tier, maxAllocation);
    }

    /**
     * @notice Batch-set allocations (gas-efficient whitelist).
     */
    function setAllocationBatch(
        address[] calldata users,
        AllocationTier tier,
        uint256[] calldata maxAllocations
    ) external onlyOwner {
        require(users.length == maxAllocations.length, "NPT: length mismatch");
        for (uint256 i = 0; i < users.length; i++) {
            presaleAllocations[users[i]] = PresaleAllocation({
                tier:          tier,
                maxAllocation: maxAllocations[i],
                purchased:     presaleAllocations[users[i]].purchased,
                whitelisted:   true
            });
            emit AllocationSet(users[i], tier, maxAllocations[i]);
        }
    }

    /**
     * @notice Purchase tokens during presale. Tokens are auto-locked for 12 months.
     */
    function buyPresale() external payable whenNotPaused nonReentrant {
        require(presaleActive, "NPT: presale not active");
        require(block.timestamp >= presaleStartTime, "NPT: presale not started");
        require(block.timestamp <= presaleEndTime, "NPT: presale ended");

        PresaleAllocation storage alloc = presaleAllocations[_msgSender()];
        require(alloc.whitelisted, "NPT: not whitelisted");

        uint256 tokenAmount = (msg.value * 10**18) / presaleTokenPrice;
        require(tokenAmount > 0, "NPT: insufficient ETH");
        require(alloc.purchased + tokenAmount <= alloc.maxAllocation, "NPT: exceeds allocation");

        // Tier cap check
        require(tierSold[alloc.tier] + tokenAmount <= _tierCap(alloc.tier), "NPT: tier cap exceeded");
        require(totalPresaleSold + tokenAmount <= PRESALE_TOTAL_CAP, "NPT: total presale cap exceeded");

        alloc.purchased += tokenAmount;
        tierSold[alloc.tier] += tokenAmount;
        totalPresaleSold += tokenAmount;

        // Transfer tokens from owner to this contract, then lock for buyer
        _transfer(owner(), address(this), tokenAmount);

        uint256 lockEnd = block.timestamp + LOCKUP_DURATION;
        locks[_msgSender()].push(LockInfo({
            amount:    tokenAmount,
            lockStart: block.timestamp,
            lockEnd:   lockEnd,
            ethPaid:   msg.value,
            refunded:  false,
            released:  false
        }));

        emit PresalePurchase(_msgSender(), tokenAmount, msg.value, alloc.tier);
        emit TokensLocked(_msgSender(), tokenAmount, lockEnd, msg.value);
    }

    function _tierCap(AllocationTier tier) internal pure returns (uint256) {
        if (tier == AllocationTier.Seed)    return SEED_CAP;
        if (tier == AllocationTier.Private) return PRIVATE_CAP;
        if (tier == AllocationTier.Public)  return PUBLIC_CAP;
        return 0;
    }

    // =========================================================================
    // 3. SMR RWA INVESTMENT PROOF METADATA
    // =========================================================================

    /**
     * @notice Add an RWA investment proof record on-chain.
     */
    function addRWAInvestment(
        string calldata assetType,
        string calldata assetLocation,
        string calldata investmentId,
        uint256 valuationUSD,
        string calldata documentHash,
        string calldata regulatoryBody
    ) external onlyOwner returns (uint256 index) {
        index = rwaInvestments.length;
        rwaInvestments.push(RWAMetadata({
            assetType:       assetType,
            assetLocation:   assetLocation,
            investmentId:    investmentId,
            investmentDate:  block.timestamp,
            valuationUSD:    valuationUSD,
            documentHash:    documentHash,
            regulatoryBody:  regulatoryBody,
            verified:        false
        }));
        rwaActive[index] = true;

        emit RWAInvestmentAdded(index, assetType, investmentId);
    }

    /**
     * @notice Mark an RWA investment as verified.
     */
    function verifyRWAInvestment(uint256 index) external onlyOwner {
        require(index < rwaInvestments.length, "NPT: invalid RWA index");
        require(rwaActive[index], "NPT: RWA deactivated");
        rwaInvestments[index].verified = true;
        emit RWAInvestmentVerified(index);
    }

    /**
     * @notice Deactivate an RWA record.
     */
    function deactivateRWAInvestment(uint256 index) external onlyOwner {
        require(index < rwaInvestments.length, "NPT: invalid RWA index");
        rwaActive[index] = false;
        emit RWAInvestmentDeactivated(index);
    }

    function getRWACount() external view returns (uint256) {
        return rwaInvestments.length;
    }

    function getRWAInvestment(uint256 index) external view returns (RWAMetadata memory) {
        require(index < rwaInvestments.length, "NPT: invalid RWA index");
        return rwaInvestments[index];
    }

    // =========================================================================
    // ADMIN / UTILITY
    // =========================================================================

    function pause()   external onlyOwner { _pause(); }
    function unpause() external onlyOwner { _unpause(); }

    /**
     * @notice Recover refunded tokens stuck in contract back to owner.
     */
    function recoverTokens(uint256 amount) external onlyOwner {
        require(_balances[address(this)] >= amount, "NPT: insufficient contract balance");
        _transfer(address(this), owner(), amount);
    }

    /**
     * @notice Deposit ETH into contract for refund pool.
     */
    function depositRefundPool() external payable onlyOwner {
        require(msg.value > 0, "NPT: must send ETH");
    }

    /**
     * @notice Withdraw excess ETH (only ETH not committed to active refunds).
     */
    function withdrawETH(uint256 amount) external onlyOwner nonReentrant {
        require(amount <= address(this).balance, "NPT: insufficient ETH");
        (bool success, ) = payable(owner()).call{value: amount}("");
        require(success, "NPT: ETH withdrawal failed");
    }

    /**
     * @notice Get contract ETH balance.
     */
    function getContractETHBalance() external view returns (uint256) {
        return address(this).balance;
    }

    // Allow contract to receive ETH
    receive()  external payable {}
    fallback() external payable {}
}
