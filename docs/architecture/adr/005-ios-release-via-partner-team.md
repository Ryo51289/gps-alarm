# ADR-005 — Phát hành iOS (TestFlight) dưới team Apple Developer của người bạn, ký số và tải lên từ CI

Trạng thái: **Chấp nhận** (đề xuất 08/12/2026 kèm spec `docs/specs/T40.1.md`; PO chốt 18/12/2026: Q1 = B ký thủ công,
flavor dev/prod tách sang T40.2).

## Bối cảnh

- PO không có tài khoản Apple Developer Program trả phí. Bản cài bằng xtool (Apple ID miễn phí) hết hạn sau 7 ngày,
  bundle id bị đổi thành `XTL-<TeamID>.app.napstop`, không có Time Sensitive, không có TestFlight (`docs/PLAN-ios.md` §1).
- Ngày 08/12/2026, PO chọn hướng: một người bạn có tài khoản trả phí cho app đứng tên team của bạn ấy. GitHub Actions macOS
  tự archive, ký và đẩy bản dựng lên TestFlight bằng App Store Connect API key của team đó. Không dùng mật khẩu Apple ID.
  Secret do PO tự dán vào GitHub, không đưa qua chat hay log.
- Máy dev là Windows, không có Mac (CLAUDE.md). Mọi bước dựng iOS chạy trên CI macOS (`ios-compile.yml`, T01.2).
- Tài liệu Apple:
  - Chỉ Admin và Account Holder mặc định được ký qua cloud-managed certificate (WWDC21-10204). Tài liệu không nói gì về
    App Manager.
  - Với target ký tự động, `-allowProvisioningUpdates` cho phép xcodebuild "create and update profiles, app IDs, and
    certificates" (`man xcodebuild`, Apple DTS trích lại trong forum 764554). Trên runner dùng một lần rồi bỏ, mỗi lượt
    chạy có thể tạo thêm một chứng chỉ Development mới.
  - Individual key không gọi được các endpoint Provisioning, nên phải dùng **team key**.

## Quyết định

1. App iOS `app.napstop` (extension `app.napstop.LiveActivity`) đăng ký trong team của người bạn. Record App Store Connect
   cũng thuộc team đó. PO là **người dùng App Store Connect** của team (vai trò Developer, chỉ được xem NapStop) và là
   **tester nội bộ** TestFlight.
2. Workflow riêng `.github/workflows/ios-testflight.yml` làm các bước: archive Release, kiểm bản dựng, export, rồi tải lên
   bằng `xcodebuild -exportArchive` (`method = app-store-connect`, `destination = upload`) với cờ
   `-authenticationKeyPath/-authenticationKeyID/-authenticationKeyIssuerID`. Không dùng fastlane.
3. **Cách ký mặc định (chờ PO chốt ở Q1 của spec): ký thủ công.**
   - Dùng chứng chỉ Apple Distribution. PO tự sinh khoá riêng trên Windows, người bạn chỉ ký CSR.
   - Thêm 2 hồ sơ App Store, lưu ở GitHub Environment `testflight`.
   - API key vai trò **App Manager** chỉ dùng để tải lên.
   - Workflow cũng hỗ trợ ký tự động (cloud signing) khi không có secret chứng chỉ. Cách này cần key **Admin** và chấp nhận
     tác dụng phụ ở mục Hệ quả.
4. Team ID không ghi vào repo: Environment secret `IOS_TEAM_ID` (secret chứ không phải variable, để không hiện rõ trong log), CI ghi vào `Flutter/Signing.xcconfig` (gitignored).
   Bundle id thì commit một chỗ duy nhất: `app/ios/Flutter/AppIdentity.xcconfig`.
5. Bản TestFlight luôn là bản Release **không** có `NAPSTOP_DIAG` và không có dart-define nào. CI kiểm và chặn nếu sai.

## Phương án đã loại

| Phương án | Lý do loại |
|---|---|
| PO tự mua tài khoản trả phí | PO đã chọn không (08/12/2026). Nếu sau này mua, chuyển app theo App Transfer (xem Hệ quả) |
| Tiếp tục chỉ dùng xtool | Hết hạn sau 7 ngày, không có Time Sensitive/TestFlight, không kiểm được bản phân phối (S3 R7) |
| Người bạn tự build trên Mac của họ | Phụ thuộc lịch người bạn mỗi lần ra bản; không tái lập được; mã nguồn và secret phải chuyển qua lại |
| fastlane (match/gym/pilot) | Thêm Ruby + một repo chứng chỉ; xcodebuild đã đủ (WWDC21-10204). Tránh theo yêu cầu PO |
| Gửi mật khẩu Apple ID của người bạn cho CI | PO loại; 2FA không chạy tự động được |
| Ký tự động bằng key App Manager | Không có tài liệu Apple nói App Manager ký cloud được; cộng đồng báo lỗi. Để làm phương án thử (Q1-C), không làm mặc định |

## Hệ quả

- App thuộc team người bạn. Sau khi đã tải lên build đầu tiên thì **không đổi được bundle id** của record. Muốn đưa app về
  tài khoản PO sau này phải theo App Transfer: tắt TestFlight, gỡ build/tester trước khi chuyển, và đáp ứng điều kiện
  chuyển của Apple.
  - https://developer.apple.com/help/app-store-connect/transfer-an-app/overview-of-app-transfer
  - https://developer.apple.com/help/app-store-connect/transfer-an-app/app-transfer-criteria
- Chứng chỉ Distribution và hồ sơ App Store hết hạn sau khoảng 1 năm. Bật thêm capability thì phải tạo lại hồ sơ. Việc này
  cần người bạn làm.
- Ký tự động (Q1-A/C) có thể tạo một chứng chỉ "Apple Development: Created via API" mỗi lượt chạy. Tới giới hạn chứng chỉ
  của team thì người bạn phải thu hồi bớt. Ký thủ công không có vấn đề này.
- Secret nằm ở GitHub Environment `testflight`, chỉ dùng được từ `main`/`release/testflight`. Repo public, nên workflow
  không bao giờ in secret, không tải IPA đã ký lên artifact, và kết quả công khai được lọc (spec T40.1 §3.7).
- Firebase không đổi: vẫn app iOS `app.napstop` của dự án `napstop-dev-10636`. Đăng ký app iOS trong Firebase không phụ
  thuộc team Apple.
- Tài liệu cần đồng bộ (T19.1 hoặc orchestrator): `docs/PLAN-ios.md` §1/§3 (tài khoản trả phí → team người bạn),
  ARCHITECTURE (mục phát hành iOS), `app/README.md` mục CI.
