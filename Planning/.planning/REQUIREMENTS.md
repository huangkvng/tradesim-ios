# Requirements: TradeSim

**Defined:** 2026-03-06
**Core Value:** Người dùng trải nghiệm giao dịch thật (lời/lỗ theo thị trường) bằng tiền ảo kiếm từ ads — không rủi ro, nhưng cảm giác thật, động lực quay lại hàng ngày.

## v1 Requirements

### Onboarding

- [x] **ONB-01**: Người dùng nhận 1 lần quay spin miễn phí khi mở app lần đầu tiên *(DailyFreeSpinTracker.hasFreeSpinAvailable + Free Spin button in EarnCoinsView implemented in Phase 4 Plan 03)*
- [x] **ONB-02**: Người dùng hoàn thành tutorial tương tác (hướng dẫn đặt lệnh đầu tiên trong < 3 phút)
- [x] **ONB-03**: Người dùng nhận 1 lần quay spin miễn phí mỗi ngày (không cần xem ads)
- [x] **ONB-04**: Người dùng chơi được ngay không cần đăng ký (guest mode với UUID local) *(GuestUserService implemented in Phase 1 Plan 01; UUID generated on first launch, persisted in UserDefaults)*

### Rewarded Ads & Spin Wheel

- [x] **ADS-01**: Người dùng xem rewarded ad để nhận 1 lượt quay spin (tối đa 10 ads/ngày) *(AdService.presentAd() + EarnCoinsView Watch Ad button with X/10 counter implemented in Phase 4 Plan 03)*
- [x] **ADS-02**: Vòng quay may mắn có xác suất phân tầng: 40% = 100xu, 35% = 250xu, 20% = 500xu, 4% = 1,000xu, 1% = 5,000xu (jackpot) *(SpinService cumulative probability engine + SpinWheelView implemented in Phase 4 Plan 02)*
- [x] **ADS-03**: Tỷ lệ trúng thưởng được hiển thị công khai trong UI (App Store compliance) *(OddsTableView with 5 tiers + exact percentages accessible from EarnCoinsView toolbar, implemented in Phase 4 Plan 03)*
- [x] **ADS-04**: Giới hạn 10 rewarded ads/ngày/người dùng (reset lúc nửa đêm) *(DailyAdTracker.canWatchAd + recordAdWatched() with midnight calendar-day reset implemented in Phase 4 Plans 01 and 03)*

### Trading

- [x] **TRD-01**: Người dùng dùng xu để mua tài sản tài chính (crypto, gold, stocks, forex, futures)
- [x] **TRD-02**: Người dùng bán tài sản để lấy xu lại (lời hoặc lỗ theo giá thị trường thật)
- [x] **TRD-03**: Giá tài sản được cập nhật từ API thật (Alpha Vantage + CoinGecko) với chu kỳ 30 giây
- [x] **TRD-04**: App hỗ trợ đầy đủ 5 loại tài sản: Crypto (Crystal), Gold/Silver, Stocks, Forex, Futures
- [x] **TRD-05**: Giao dịch thực thi theo giá thị trường hiện tại tại thời điểm xác nhận

### Portfolio

- [x] **PRT-01**: Người dùng xem danh sách tài sản đang nắm giữ (holdings) và số lượng từng loại
- [x] **PRT-02**: Người dùng xem P&L (lãi/lỗ) của từng tài sản và tổng portfolio theo giá thời gian thật
- [x] **PRT-03**: Người dùng xem tổng giá trị portfolio (xu hiện có + giá trị tài sản quy ra xu)
- [x] **PRT-04**: Người dùng xem lịch sử giao dịch (danh sách lệnh đã thực hiện)
- [x] **PRT-05**: Người dùng thêm tài sản vào watchlist để theo dõi giá mà không cần mua

### Leaderboard

- [x] **LDB-01**: Người dùng xem bảng xếp hạng sắp xếp theo tổng giá trị portfolio (cao nhất lên đầu)
- [x] **LDB-02**: Người dùng thấy rank cá nhân của mình trên leaderboard
- [x] **LDB-03**: Leaderboard reset hàng tháng, giữ all-time board không bao giờ xóa
- [x] **LDB-04**: Leaderboard phân theo giải đấu: Rookie (< 10 giao dịch), Pro (10-50), Expert (50+)

### Compliance & Stability

- [x] **CMP-01**: App hiển thị disclaimer "For entertainment only — not financial advice" rõ ràng
- [x] **CMP-02**: App có Privacy Policy và AdMob consent flow tuân thủ GDPR/CCPA
- [x] **CMP-03**: App xử lý lỗi API gracefully (hiển thị cached data + badge "Using cached prices from [time]", không crash)

## v2 Requirements

### Account & Cloud Sync
- **ACC-01**: Người dùng link guest account với Apple ID / email để sync cross-device
- **ACC-02**: Portfolio sync qua CloudKit / Supabase
- **ACC-03**: Leaderboard cloud (global, không chỉ local)

### Notifications
- **NOT-01**: Push notification khi tài sản tăng/giảm mạnh (> 5% trong 1 ngày)
- **NOT-02**: Daily reminder spin wheel

### Enhanced Features
- **ENH-01**: Historical portfolio chart (giá trị theo thời gian)
- **ENH-02**: Trading achievements và badges
- **ENH-03**: Asset price alerts (notify khi đạt ngưỡng giá user đặt)

## Out of Scope

| Feature | Reason |
|---------|--------|
| Margin trading / leverage | Regulatory risk; teaches bad habits |
| Short selling | Regulatory scrutiny; complexity |
| Options / derivatives | Too complex for casual game |
| Copy-trading | Moderation overhead; trust infrastructure needed |
| Real money conversion | App Store rejection; regulatory nightmare |
| Live chat | Toxicity, moderation, support burden |
| In-app news feed | Requires content team, legal review |
| Tax reporting | Out of game scope |

## Traceability

| Requirement | Phase | Status |
|-------------|-------|--------|
| ONB-01 | 4 | Complete (DailyFreeSpinTracker in 04-01; Free Spin button in EarnCoinsView in 04-03) |
| ONB-02 | 5 | Complete |
| ONB-03 | 5 | Complete |
| ONB-04 | 1 | Complete (01-01, 01-03 verified) |
| ADS-01 | 4 | Complete (AdService in 04-01; Watch Ad button + X/10 counter in EarnCoinsView in 04-03) |
| ADS-02 | 4 | Complete (SpinService + SpinWheelView in 04-02) |
| ADS-03 | 4 | Complete (OddsTableView with 5 tiers + exact percentages in 04-03) |
| ADS-04 | 4 | Complete (DailyAdTracker in 04-01) |
| TRD-01 | 2 | Complete |
| TRD-02 | 2 | Complete |
| TRD-03 | 3 | Complete |
| TRD-04 | 3 | Complete |
| TRD-05 | 2 | Complete |
| PRT-01 | 6 | Complete |
| PRT-02 | 6 | Complete |
| PRT-03 | 6 | Complete |
| PRT-04 | 6 | Complete |
| PRT-05 | 6 | Complete |
| LDB-01 | 7 | Complete |
| LDB-02 | 7 | Complete |
| LDB-03 | 7 | Complete |
| LDB-04 | 7 | Complete |
| CMP-01 | 1 | Complete (01-02, 01-03 verified) |
| CMP-02 | 9 | Complete |
| CMP-03 | 3 | Complete |

**Coverage:**
- v1 requirements: 25 total
- Mapped to phases: 25 (Phases 1-10)
- Unmapped: 0 ✓
- **Coverage: 25/25 (100%)**

---

*Requirements defined: 2026-03-06*
*Last updated: 2026-03-06 after roadmap creation*
*Traceability: All 25 v1 requirements mapped to exactly one phase*
