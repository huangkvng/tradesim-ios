# TradeSim — Virtual Stock Market Game

## What This Is

TradeSim là một iOS game mô phỏng giao dịch chứng khoán sử dụng tiền ảo (xu). Người dùng kiếm xu bằng cách xem rewarded ads, sau đó quay vòng may mắn (lucky spin) để nhận xu, rồi dùng xu đó để mua/bán các tài sản tài chính thật (crypto, vàng, cổ phiếu, futures, forex) theo giá thật từ API. App hướng đến trải nghiệm giải trí hàng ngày — không rủi ro tiền thật, nhưng cảm giác thật như giao dịch thật.

## Core Value

Người dùng được trải nghiệm cảm giác giao dịch thật (lời/lỗ thật sự theo thị trường) mà không cần bỏ tiền thật — động lực quay lại hàng ngày là kiếm xu qua ads và cạnh tranh trên leaderboard.

## Requirements

### Validated

(None yet — ship to validate)

### Active

- [ ] Người dùng nhận được spin miễn phí khi mở app lần đầu (onboarding)
- [ ] Người dùng xem rewarded ad để nhận lượt quay vòng may mắn
- [ ] Vòng quay may mắn có xác suất phân tầng (xu nhỏ phổ biến, jackpot hiếm)
- [ ] Người dùng dùng xu để mua tài sản tài chính (crypto, gold, stocks, futures, forex)
- [ ] Giá tài sản cập nhật theo thời gian thật từ API (Yahoo Finance hoặc tương đương)
- [ ] Người dùng bán tài sản để lấy xu lại (lời hoặc lỗ theo giá thị trường)
- [ ] Người dùng xem portfolio: danh sách tài sản đang nắm + P&L
- [ ] Người dùng chơi guest mode ngay (không cần đăng ký)
- [ ] Người dùng có thể link account sau (cloud save)
- [ ] Leaderboard xếp hạng người chơi theo tổng giá trị portfolio

### Out of Scope

- Giao dịch tiền thật — app chỉ dùng xu ảo, không liên kết ví tiền thật
- Social trading / copy trade — phức tạp, defer v2
- Tin tức tài chính in-app — ngoài phạm vi v1
- Margin trading / short selling — phức tạp, defer v2

## Context

- Nền tảng: iOS native (SwiftUI)
- Thị trường mục tiêu: Người dùng mobile thích game giải trí, không nhất thiết biết về tài chính
- Monetization chính: Rewarded ads (Google AdMob hoặc tương đương)
- Dữ liệu thị trường: API giá thật (Yahoo Finance, Alpha Vantage, hoặc Polygon.io)
- Các loại tài sản: Crypto (Crystal), Gold/Silver, Stocks, Futures, Forex
- Retention loop: Ads → Spin → Xu → Giao dịch → Leaderboard → Quay lại hàng ngày

## Constraints

- **Platform**: iOS only — SwiftUI native
- **Monetization**: Rewarded ads phải comply với App Store guidelines (không ép buộc)
- **Data**: Cần API key cho market data — cân nhắc rate limits và cost
- **Privacy**: Guest mode local-first, GDPR/CCPA compliance cần thiết cho ads

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Guest mode trước | Giảm friction onboarding, user chơi ngay | — Pending |
| Giá tài sản từ API thật | Tăng tính thật, user cảm giác giao dịch thật | — Pending |
| Rewarded ads là nguồn xu chính | Monetization tự nhiên, không pay-to-win | — Pending |
| Probability-based spin (có jackpot) | Tăng excitement, retention loop mạnh | — Pending |

---
*Last updated: 2026-03-06 after initialization*
