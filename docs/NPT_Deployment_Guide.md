# NukePower Token (NPT) — 배포 & 검증 가이드

---

## 📋 토큰 스펙 요약

| 항목 | 값 |
|------|------|
| 토큰명 | NukePower Token |
| 심볼 | NPT |
| Decimals | 18 |
| 총 공급량 | 50,000,000 NPT |
| Solidity | ^0.8.20 |
| 라이선스 | MIT |

---

## ✅ 배포 현황

| 항목 | 값 |
|------|------|
| 네트워크 | Ethereum Sepolia Testnet |
| Contract Address | `0xE84fbE29aBb356c4D3d4eC1605084d0561D49c22` |
| Etherscan | [검증 완료 ✅](https://sepolia.etherscan.io/address/0xE84fbE29aBb356c4D3d4eC1605084d0561D49c22#code) |
| 배포일 | May 2026 |
| 컴파일러 | v0.8.20+commit.a1b79de6 |
| EVM Version | paris |
| Optimization | Yes (200 runs) |

---

## 💼 지갑 분리 현황

| 카테고리 | 비율 | 수량 |
|------|------|------|
| Community | 45% | 22,500,000 NPT |
| RWA Partners | 25% | 12,500,000 NPT |
| Public Sale | 20% | 10,000,000 NPT |
| Team (Locked) | 10% | 5,000,000 NPT |

---

## 🔑 핵심 기능

1. **12개월 락업 + 환불** — 토큰 구매 후 12개월 잠금, 기간 내 ETH 환불 가능
2. **프리세일 할당량 관리** — Seed(5M) / Private(10M) / Public(15M) 3개 티어, 화이트리스트 기반
3. **SMR RWA 투자 증명** — 소형 모듈 원자로(SMR) 실물자산 투자 메타데이터 온체인 기록
4. **긴급 정지(Pausable)** — 비상 시 전체 전송 일시정지
5. **재진입 공격 방지(ReentrancyGuard)** — ETH 환불 시 보안

---

## 🚀 Remix IDE 배포 가이드

### 1. Remix 접속
```
https://remix.ethereum.org
```

### 2. 컴파일 설정
- Compiler: **0.8.20**
- EVM Version: **paris**
- ✅ Enable optimization → Runs: **200**

### 3. 배포 설정
- Environment: **Browser Extension - MetaMask**
- Network: **Sepolia Testnet**
- Contract: **NukePowerToken**

### 4. 배포 후 Etherscan 검증
- Compiler Type: **Solidity (Single file)**
- Compiler Version: **v0.8.20+commit.a1b79de6**
- License: **MIT**
- Optimization: **Yes** / Runs: **200**
- EVM Version: **paris**

---

## 📊 주요 함수 가이드

### 사용자 기능
| 함수 | 설명 |
|------|------|
| `buyPresale()` | 프리세일 참여 (ETH 전송 필요) |
| `releaseTokens(lockIndex)` | 12개월 후 잠긴 토큰 해제 |
| `claimRefund(lockIndex)` | 락업 기간 내 ETH 환불 요청 |
| `getLocksCount(address)` | 락업 개수 조회 |

### 관리자 기능
| 함수 | 설명 |
|------|------|
| `startPresale(...)` | 프리세일 시작 |
| `endPresale()` | 프리세일 종료 |
| `setAllocation(...)` | 화이트리스트 등록 |
| `addRWAInvestment(...)` | RWA 투자 증명 추가 |
| `pause() / unpause()` | 긴급 정지 / 해제 |

---

## 🛡️ 보안 체크리스트

- [x] ReentrancyGuard
- [x] Ownable
- [x] Pausable
- [x] Zero-address 검증
- [x] Etherscan 소스 검증 완료
- [ ] 메인넷 배포 전 전문 감사(Audit) 권장

---

## 🌐 참고 링크

| 리소스 | URL |
|--------|-----|
| Remix IDE | https://remix.ethereum.org |
| Sepolia Faucet | https://sepoliafaucet.com |
| Sepolia Etherscan | https://sepolia.etherscan.io |
| NPT Contract | https://sepolia.etherscan.io/address/0xE84fbE29aBb356c4D3d4eC1605084d0561D49c22#code |
