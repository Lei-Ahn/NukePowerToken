// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// ============================================================================
// NukePower Token (NPT) — Distributor.sol
// SMR Revenue Distribution Contract (Demo / Testnet Version)
// ============================================================================
// 역할: SMR 파트너사로부터 수익(USDC)을 수령하여
//       NPT 보유 비율에 따라 30%를 홀더에게 자동 분배
// 네트워크: Ethereum Sepolia Testnet
// NPT CA: 0xE84fbE29aBb356c4D3d4eC1605084d0561D49c22
// ============================================================================

// ─── Minimal Interfaces ───

interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return msg.sender;
    }
}

abstract contract Ownable is Context {
    address private _owner;
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    constructor() {
        _owner = _msgSender();
        emit OwnershipTransferred(address(0), _owner);
    }
    modifier onlyOwner() {
        require(_msgSender() == _owner, "Ownable: not owner");
        _;
    }
    function owner() public view returns (address) { return _owner; }
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Ownable: zero address");
        emit OwnershipTransferred(_owner, newOwner);
        _owner = newOwner;
    }
}

abstract contract ReentrancyGuard {
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;
    uint256 private _status;
    constructor() { _status = _NOT_ENTERED; }
    modifier nonReentrant() {
        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }
}

// ============================================================================
// Distributor Contract
// ============================================================================

contract NPTDistributor is Ownable, ReentrancyGuard {

    // ─── 상수 ───
    uint256 public constant DISTRIBUTION_RATE = 30;   // 30% 홀더 분배
    uint256 public constant PROTOCOL_FEE_RATE = 15;   // 15% 프로토콜 운영비
    uint256 public constant RESERVE_RATE      = 55;   // 55% SMR 파트너/운영 적립

    // ─── 토큰 주소 ───
    address public nptToken;   // NPT ERC-20 토큰
    address public usdcToken;  // USDC (테스트넷: Mock USDC)

    // ─── 분배 라운드 ───
    struct Round {
        uint256 roundId;
        uint256 totalRevenue;       // 입금된 총 수익 (USDC)
        uint256 distributionPool;   // 30% 분배 풀
        uint256 protocolFee;        // 15% 프로토콜 비용
        uint256 reserve;            // 55% 적립
        uint256 nptTotalSupply;     // 분배 시점 NPT 총공급량
        uint256 timestamp;
        bool distributed;
        string smrPartner;          // SMR 파트너사 식별자
    }

    mapping(uint256 => Round) public rounds;
    uint256 public currentRoundId;

    // ─── 홀더별 수령 기록 ───
    mapping(address => mapping(uint256 => bool)) public claimed;
    mapping(address => uint256) public totalClaimed;

    // ─── 통계 ───
    uint256 public totalRevenueReceived;
    uint256 public totalDistributed;

    // ─── 이벤트 ───
    event RevenueDeposited(
        uint256 indexed roundId,
        string smrPartner,
        uint256 totalRevenue,
        uint256 distributionPool,
        uint256 timestamp
    );
    event RewardClaimed(
        address indexed holder,
        uint256 indexed roundId,
        uint256 amount
    );
    event BatchDistributed(
        uint256 indexed roundId,
        uint256 holderCount,
        uint256 totalAmount
    );

    // ─── 생성자 ───
    constructor(address _nptToken, address _usdcToken) {
        require(_nptToken  != address(0), "NPT: zero address");
        require(_usdcToken != address(0), "USDC: zero address");
        nptToken  = _nptToken;
        usdcToken = _usdcToken;
    }

    // =========================================================================
    // 1. 수익 입금 (SMR 파트너사 → 이 컨트랙트)
    // =========================================================================

    /**
     * @notice SMR 파트너사 수익을 입금합니다.
     * @param amount      입금할 USDC 금액 (6 decimals 기준)
     * @param smrPartner  SMR 파트너사 식별자 (예: "Last Energy - TX Plant 1")
     */
    function depositRevenue(
        uint256 amount,
        string calldata smrPartner
    ) external onlyOwner nonReentrant {
        require(amount > 0, "NPT: amount must be > 0");

        // USDC 전송 (owner → 컨트랙트)
        require(
            IERC20(usdcToken).transferFrom(_msgSender(), address(this), amount),
            "NPT: USDC transfer failed"
        );

        // 분배 계산
        uint256 distributionPool = (amount * DISTRIBUTION_RATE) / 100;
        uint256 protocolFee      = (amount * PROTOCOL_FEE_RATE) / 100;
        uint256 reserve          = amount - distributionPool - protocolFee;

        // 라운드 생성
        currentRoundId++;
        rounds[currentRoundId] = Round({
            roundId:          currentRoundId,
            totalRevenue:     amount,
            distributionPool: distributionPool,
            protocolFee:      protocolFee,
            reserve:          reserve,
            nptTotalSupply:   IERC20(nptToken).totalSupply(),
            timestamp:        block.timestamp,
            distributed:      false,
            smrPartner:       smrPartner
        });

        totalRevenueReceived += amount;

        emit RevenueDeposited(
            currentRoundId,
            smrPartner,
            amount,
            distributionPool,
            block.timestamp
        );
    }

    // =========================================================================
    // 2. 홀더 개별 수령 (Pull 방식)
    // =========================================================================

    /**
     * @notice 특정 라운드의 수익을 수령합니다.
     * @param roundId  수령할 라운드 ID
     */
    function claimReward(uint256 roundId) external nonReentrant {
        require(roundId > 0 && roundId <= currentRoundId, "NPT: invalid round");
        require(!claimed[_msgSender()][roundId], "NPT: already claimed");

        Round storage round = rounds[roundId];

        // 홀더의 NPT 잔액 조회
        uint256 holderBalance = IERC20(nptToken).balanceOf(_msgSender());
        require(holderBalance > 0, "NPT: no NPT balance");

        // 비율 계산: (홀더 잔액 / 총공급량) * 분배 풀
        uint256 reward = (holderBalance * round.distributionPool) / round.nptTotalSupply;
        require(reward > 0, "NPT: reward too small");

        claimed[_msgSender()][roundId] = true;
        totalClaimed[_msgSender()] += reward;
        totalDistributed += reward;

        require(
            IERC20(usdcToken).transfer(_msgSender(), reward),
            "NPT: USDC transfer failed"
        );

        emit RewardClaimed(_msgSender(), roundId, reward);
    }

    // =========================================================================
    // 3. 배치 분배 (Push 방식 — 오너가 홀더 목록 제공)
    // =========================================================================

    /**
     * @notice 홀더 목록에 일괄 분배합니다. (데모용)
     * @param roundId  분배할 라운드 ID
     * @param holders  NPT 홀더 주소 목록
     */
    function batchDistribute(
        uint256 roundId,
        address[] calldata holders
    ) external onlyOwner nonReentrant {
        require(roundId > 0 && roundId <= currentRoundId, "NPT: invalid round");
        Round storage round = rounds[roundId];
        require(!round.distributed, "NPT: already distributed");

        uint256 totalSent = 0;

        for (uint256 i = 0; i < holders.length; i++) {
            address holder = holders[i];
            if (claimed[holder][roundId]) continue;

            uint256 holderBalance = IERC20(nptToken).balanceOf(holder);
            if (holderBalance == 0) continue;

            uint256 reward = (holderBalance * round.distributionPool) / round.nptTotalSupply;
            if (reward == 0) continue;

            claimed[holder][roundId] = true;
            totalClaimed[holder] += reward;
            totalSent += reward;

            IERC20(usdcToken).transfer(holder, reward);
            emit RewardClaimed(holder, roundId, reward);
        }

        round.distributed = true;
        totalDistributed += totalSent;

        emit BatchDistributed(roundId, holders.length, totalSent);
    }

    // =========================================================================
    // 4. 조회 함수
    // =========================================================================

    /**
     * @notice 특정 라운드에서 홀더가 수령할 예상 금액 조회
     */
    function pendingReward(
        address holder,
        uint256 roundId
    ) external view returns (uint256) {
        if (roundId == 0 || roundId > currentRoundId) return 0;
        if (claimed[holder][roundId]) return 0;

        Round storage round = rounds[roundId];
        uint256 holderBalance = IERC20(nptToken).balanceOf(holder);
        if (holderBalance == 0) return 0;

        return (holderBalance * round.distributionPool) / round.nptTotalSupply;
    }

    /**
     * @notice 라운드 정보 조회
     */
    function getRound(uint256 roundId) external view returns (Round memory) {
        require(roundId > 0 && roundId <= currentRoundId, "NPT: invalid round");
        return rounds[roundId];
    }

    /**
     * @notice 최신 라운드 정보 조회
     */
    function getLatestRound() external view returns (Round memory) {
        require(currentRoundId > 0, "NPT: no rounds yet");
        return rounds[currentRoundId];
    }

    /**
     * @notice 컨트랙트 USDC 잔액 조회
     */
    function getContractBalance() external view returns (uint256) {
        return IERC20(usdcToken).balanceOf(address(this));
    }

    // =========================================================================
    // 5. 어드민 함수
    // =========================================================================

    /**
     * @notice 프로토콜 수수료 출금 (owner 전용)
     */
    function withdrawProtocolFee(uint256 amount) external onlyOwner nonReentrant {
        require(amount > 0, "NPT: amount must be > 0");
        require(
            IERC20(usdcToken).transfer(owner(), amount),
            "NPT: transfer failed"
        );
    }

    /**
     * @notice NPT 토큰 주소 업데이트
     */
    function setNPTToken(address _nptToken) external onlyOwner {
        require(_nptToken != address(0), "NPT: zero address");
        nptToken = _nptToken;
    }

    /**
     * @notice USDC 토큰 주소 업데이트
     */
    function setUSDCToken(address _usdcToken) external onlyOwner {
        require(_usdcToken != address(0), "USDC: zero address");
        usdcToken = _usdcToken;
    }
}
