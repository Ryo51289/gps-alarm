# ADR-004 — Quảng cáo nhỏ (AdMob) và gói "NapStop Pro" (IAP không backend)

Trạng thái: **Accepted** (PO 14/11/2026 sau E1: Q9 = B không ATT, Q10 = bỏ SDK nếu App Review từ chối, Q11 = có). Trước đó: Proposed. Bản đầu 14/11/2026; sửa cùng ngày theo quyết định của PO (spike `docs/spikes/T42.md`, mục "PO đã chốt ngày
14/11/2026").
**Chỉ chuyển sang Accepted khi thí nghiệm E1 (T42.1 bước A) đạt Go.** Khi Accepted, áp dụng đúng danh sách ở §"Thay đổi khi Accepted".
Phần Android (AdMob + Play Billing) còn chờ thêm E3 (T42.4).

**Cập nhật 14/11/2026 sau E1:** đạt đủ 5 tiêu chí Go của spec, tức là **Go kỹ thuật có điều kiện** (spike §11). ADR **vẫn Proposed**,
vì E1 phát hiện GMA khai Device ID "dùng để theo dõi", một điểm tiêu chí Go không tính tới. Điểm này quyết định nhãn App Privacy và
nghĩa vụ ATT, nên cần PO trả lời Q9–Q11 (spike §11.6). Q9 = B → Accepted, kèm các sửa đổi ghi "(E1)" dưới đây. Q9 = D → sửa ADR thành
"Pro + banner nhà, AdMob iOS hoãn". Q9 = A → cần ADR mới.
Task: T42 (spike), T42.1 (P0), T42.2 (P1), T42.3 (P2), T42.4 (Android). Spec P0: `docs/specs/T42.1.md`.

## Bối cảnh

- PO (14/11/2026) muốn quảng cáo nhỏ, ít ảnh hưởng trải nghiệm, và một gói trả tiền để bỏ quảng cáo.
- PRD §2 để "thanh toán" ngoài MVP 1. PRD §5 hứa "vị trí không rời khỏi máy". MVP 1 không có backend, không có tài khoản.
- T29/T29.2 (D6) chủ ý **không** dùng IDFA hay ATT. CI (`app/ios/scripts/firebase-ci-check.sh`) chặn:
  - C2: `NSUserTrackingUsageDescription` và 7 khoá thu thập của Firebase phải `false`;
  - C3: AdSupport, AppTrackingTransparency, `ASIdentifierManager`, `ATTrackingManager` trong **mọi** binary;
  - C4: mọi privacy manifest có `NSPrivacyTracking = true` hoặc có tracking domain.
- Android gỡ quyền `AD_ID` (T29).
- Google Mobile Ads (GMA) iOS dùng IDFA khi có ATT. Từ SDK 13.12.0, GMA mặc định thu vị trí thô của thiết bị nếu app có quyền vị trí;
  tắt bằng `coarseLocationCollectionEnabled = false`. Quảng cáo không cá nhân hoá vẫn dùng định danh để giới hạn tần suất, và vị trí cấp
  thành phố suy từ IP (spike F1–F4).
- StoreKit 2 xác minh giao dịch trên máy; `Transaction.currentEntitlements` loại giao dịch đã hoàn tiền. Play Billing cho phép app không
  backend acknowledge ở client, bắt buộc trong 3 ngày (spike F9–F11).

### Kết quả E1 (14/11/2026, spike §11)

Số liệu từ run [43609942309](https://github.com/Ryo51289/gps-alarm/actions/runs/43609942309) (base),
[43609942208](https://github.com/Ryo51289/gps-alarm/actions/runs/43609942208) (gma) và
[43609942131](https://github.com/Ryo51289/gps-alarm/actions/runs/43609942131) (sim). `google_mobile_ads` 9.2.0 kéo GMA iOS **13.12.0**,
UMP 3.1.0.

- **Link tĩnh vào `Runner`.** Runner có load command mạnh `LC_LOAD_DYLIB AdSupport` và tham chiếu `_OBJC_CLASS_$_ASIdentifierManager`, nên
  C3 hiện tại đỏ.
  - Tín hiệu do gói GMA (`linkedFramework("AdSupport")`) mang vào, không do mã của ta: base sạch.
  - Không binary nào link `AppTrackingTransparency` hay tham chiếu `ATTrackingManager`.
  - Không nhúng framework IDFA nào của Firebase.
- **Manifest:**
  - Không manifest nào có `NSPrivacyTracking = true` hay tracking domain, nên C4 xanh.
  - Manifest của GMA khai **DeviceID linked, `NSPrivacyCollectedDataTypeTracking = true`**, cùng CoarseLocation, AdvertisingData,
    ProductInteraction (linked) và Diagnostic/Performance/Crash.
  - Manifest của UMP khai CoarseLocation, Performance, ProductInteraction (không linked).
- **Cờ quyền riêng tư:** `publisherPrivacyPersonalizationState = .disabled` và `coarseLocationCollectionEnabled = false` đặt được bằng Swift
  ở dòng đầu `didFinishLaunching`; XCTest pass. Ở 13.12.0 cờ vị trí thô mặc định **bật**, nên bắt buộc phải đặt.
- **Kích thước:** IPA +1,66 MB (16.491.307 → 18.154.409 byte); `Runner.app` +5.204 KiB. Plugin kéo theo `webview_flutter`.
- **Mâu thuẫn với lời hứa quyền riêng tư:**
  - Apple: có tracking thì bắt buộc xin quyền qua ATT (5.1.2(i)); nhà phát triển chịu trách nhiệm cho SDK; không có quyền ATT thì IDFA
    toàn số 0, và không được dùng định danh khác để theo dõi.
  - Ta không hỏi ATT (QĐ 5), vậy chỉ còn cách khai Device ID "không dùng để theo dõi", với lý do và biện pháp ở QĐ 5 (E1). Đây là diễn giải
    khác với manifest của Google → PO quyết (Q9).

### Quyết định của PO (14/11/2026)

| # | Chốt |
|---|---|
| Q1 | **AdMob ngay**, không có giai đoạn "chỉ banner nhà". Banner "nhà" chỉ là phương án dự phòng: người dùng không đồng ý quảng cáo Google, hoặc SDK không tải được |
| Q2 | Chỉ phát hành ở Việt Nam (chưa cần UMP/CMP) |
| Q3 | Tuyến đi làm (T23.8) thuộc Pro; bắt đầu chuyến thủ công luôn miễn phí |
| Q4 | **Chỉ mua một lần**, khoảng 79.000 đ (mức gần nhất trong bảng giá store). Không gói năm, không gói tháng |
| Q5 | Hỏi đồng ý **trước khi** bật SDK quảng cáo; không đồng ý → banner "nhà" |
| Q6 | Chỉ hiện quảng cáo sau ≥ 1 chuyến thật đã hoàn thành |
| Q7 | Bật Family Sharing cho gói mua một lần |
| Q8 | P0 làm ngay; IAP và quảng cáo thật phát hành ở **MVP 1.1**, sau T40/T41 |

## Quyết định

1. **Pro = một sản phẩm non-consumable `app.napstop.pro.lifetime`**, giá ~79.000 đ, Family Sharing bật.
   - Plugin `in_app_purchase` (StoreKit 2 trên iOS, Billing 9.x trên Android); thêm vào app ở T42.2, **không** ở P0.
   - Entitlement kiểm lúc mở app và mỗi lần resume, lưu đệm cục bộ: store lỗi/mất mạng → giữ giá trị đệm; store trả lời rõ "không sở
     hữu" → bỏ Pro. Giao dịch Family Sharing tính như đã mua.
   - Chỉ gọi khôi phục (`AppStore.sync()`) khi người dùng bấm nút "Khôi phục giao dịch".
   - Android: acknowledge ở client ngay sau khi cấp Pro và thử lại mỗi lần mở app.
   - Chấp nhận rủi ro client bị can thiệp, vì Pro không chứa gì liên quan an toàn.
2. **Lõi báo thức không bao giờ thu phí.** Miễn phí mãi mãi: mọi hành vi ở PRD §4, các màn 0–9 và 11, 3 điểm Nhà/Quê/Công ty, bắt đầu
   chuyến thủ công, giả lập, T44 (chỉ báo qua tai nghe). **Pro gồm đúng 5 quyền lợi**: không quảng cáo; tuyến đi làm tự bật (T23.8);
   widget 1 chạm (T43); âm báo tuỳ chỉnh; điểm đã lưu không giới hạn (ngoài 3 ô). Thêm quyền lợi mới vào Pro phải sửa ADR này.
   - Cổng Pro chỉ có hiệu lực khi IAP đã phát hành (cờ biên dịch, T42.1 §D9), để tính năng đã có không bị khoá khi chưa mua được.
   - Mất Pro (hoàn tiền) trong lúc đang dùng tính năng Pro có ảnh hưởng tới việc dậy đúng trạm (tuyến đi làm tự bật) → phải báo rõ trên
     màn 1, không tắt âm thầm (T42.1 §D10).
3. **Một ô quảng cáo `AdSlot` mỗi màn, chỉ ở màn 1 và 11.**
   - Nằm trong nội dung, **là mục cuối của danh sách cuộn** (màn 1: sau thẻ sẵn sàng; màn 11: sau danh sách chuyến). Có nhãn chữ "Quảng
     cáo" và nút "Báo cáo quảng cáo" (App Store 2.5.18). Không neo sát `NavigationBar`.
   - Chỉ banner. Không interstitial, rewarded, video, app-open, native.
   - Không bao giờ hiện ở màn 0, onboarding, màn 2–9, 12, widget, Live Activity hay thông báo; không hiện khi có chuyến hoặc khi chưa biết
     có chuyến hay không.
   - Hiện hay không do **hàm Dart thuần** `decideAd(...)` quyết định, theo Remote Config `ads_config` (JSON, mặc định tắt, fail-closed).
4. **Nguồn quảng cáo: AdMob trước, banner "nhà" dự phòng** (Q1). Thứ tự trong `decideAd`: đủ điều kiện mạng + đã đồng ý + SDK khoẻ →
   AdMob; chưa trả lời → thẻ hỏi đồng ý (nằm trong ô, không phải hộp thoại); từ chối hoặc SDK lỗi → banner "nhà" (mời mua Pro, chữ +
   biểu tượng đóng gói sẵn, không mạng).
5. **Ràng buộc khi bật AdMob** (iOS ở T42.3, Android ở T42.4):
   - Đồng ý trước (Q5). Chưa đồng ý thì **không gọi bất kỳ API nào của SDK quảng cáo** (kể cả khởi tạo).
   - Khởi tạo SDK lần đầu khi ô quảng cáo sắp hiện, không ở `main()`, không khi có chuyến.
   - iOS: `coarseLocationCollectionEnabled = false` và `publisherPrivacyPersonalizationState = .disabled`, đặt bằng Swift **lúc khởi động
     app** (trước khi Dart có thể gọi khởi tạo SDK). Android: `setPublisherPrivacyPersonalizationState(DISABLED)`, giữ gỡ `AD_ID`.
   - Dart: `AdRequest(nonPersonalizedAds: true)`; không `keywords`, không `contentUrl`, không tên ga/điểm đến.
   - Không bao giờ hỏi ATT; không có `NSUserTrackingUsageDescription`.
   - (E1) iOS: thêm `MobileAds.shared.requestConfiguration.setPublisherFirstPartyIDEnabled(false)`. Đặt cùng chỗ với hai cờ trên, trước khi
     SDK khởi động. Cờ này mặc định bật từ SDK 10.14.0.
   - (E1) Nhãn App Privacy theo phương án B (spike §11.3, chờ PO Q9): khai Device ID là "Linked to You", mục đích Third-Party Advertising,
     **không** "Used to Track You". Lý do:
     - không có quyền ATT thì IDFA toàn số 0 (do iOS bảo đảm);
     - quảng cáo không cá nhân hoá; first‑party ID tắt;
     - không liên kết với GA4; không truyền dữ liệu vào `AdRequest`.
     Trước khi gửi duyệt T42.3, phải có câu trả lời bằng văn bản của Google hoặc ít nhất ghi lý do này vào App Review notes. App Review đòi
     ATT hoặc đòi nhãn tracking → phát hành bản **không** có SDK quảng cáo; không thêm ATT. Vì vậy T42.3 để SDK sau một cờ biên dịch.
   - Mỗi lượt vào màn tải tối đa 1 lần; tắt tự làm mới; dispose khi chuyến bắt đầu, khi rời màn hoặc app vào nền.
   - **Ghim chính xác** phiên bản `google_mobile_ads` và GMA iOS/Android SDK. Nâng phiên bản phải chạy lại E1 (iOS) / E3 (Android).
   - Chỉ storefront Việt Nam (Q2). Phát hành ra ngoài VN phải tích hợp UMP và sửa ADR này.
   - Không liên kết AdMob với GA4.

## Phương án đã loại

| Phương án | Lý do loại |
|---|---|
| Chỉ banner "nhà" trước, AdMob sau (khuyến nghị ban đầu của spike) | PO chọn AdMob ngay (Q1); banner "nhà" giữ vai trò dự phòng |
| AdMob có ATT / quảng cáo cá nhân hoá | Trái T29.2 D6 và lời hứa quyền riêng tư; thêm hộp thoại ATT; nhãn "Data Used to Track You" |
| Interstitial / rewarded / video / app-open | Gián đoạn đúng lúc người dùng sắp lên xe hoặc vừa tỉnh; trái yêu cầu "gần như không ảnh hưởng" |
| Banner neo sát trên thanh tab | AdMob khuyên tránh đặt cạnh phần tử điều hướng (bấm nhầm) |
| Hộp thoại hỏi đồng ý quảng cáo bật lên khi mở màn 1 | Gián đoạn; thay bằng thẻ hỏi nằm trong ô quảng cáo |
| Mạng quảng cáo khác (AppLovin, Unity, Meta AN, Pangle) | Cũng dùng IDFA/Ad ID, không tốt hơn về quyền riêng tư, thêm adapter |
| Gói năm / gói tháng | Q4: chỉ mua một lần; thuê bao chỉ để bỏ quảng cáo có rủi ro 3.1.2(a) |
| Backend xác minh giao dịch | MVP không backend; Pro chỉ là tiện ích nên rủi ro gian lận chấp nhận được |
| Thu phí tính năng an toàn (báo dự phòng, mất GPS, chỉ báo qua tai nghe…) | Trái nguyên tắc "không thu phí thứ giúp không lỡ trạm" |
| Khoá mở bằng mã/licence ngoài store | Cấm theo App Store 3.1.1 |
| Bỏ hẳn C3/C4 khi có AdMob | Mất lưới chặn IDFA cho phần còn lại của app (Firebase, code của ta) |
| (E1) Khai Device ID "Used to Track You" mà không hỏi ATT | Trái App Store 5.1.2(i): có tracking thì phải xin quyền bằng ATT |
| (E1) Bọc GMA thành framework động riêng để giữ C3 "theo binary" | Phải tự đóng gói, lệch khỏi gói SwiftPM chính thức, mỗi lần nâng phiên bản lại phải làm lại; kiểm theo object file đạt cùng mục tiêu |
| (E1) Kiểm cờ quyền riêng tư bằng chuỗi trong Runner | Chuỗi `coarseLocationCollectionEnabled`… có sẵn trong metadata của GMA, nên không chứng minh được mã của ta đã đặt cờ |

## Thay đổi khi Accepted

Áp dụng **cùng một lần** ở T42.3 (iOS) — không áp dụng từng phần. Mỗi mục là một "Thay đổi phá vỡ" so với spec đã `done`/`testing`.

1. **CI `firebase-ci-check.sh` (T29.2 D6, FD01):**
   - **C2 giữ nguyên** (vẫn cấm `NSUserTrackingUsageDescription`; 7 khoá Firebase vẫn `false`).
   - **C3 → danh sách cho phép theo binary.** Chỉ các binary có tên trong `ADS_C3_ALLOW` (dự kiến `GoogleMobileAds`,
     `UserMessagingPlatform`; danh sách chốt theo số liệu E1) được phép link AdSupport/AppTrackingTransparency hay tham chiếu
     `ASIdentifierManager`/`ATTrackingManager`. **Runner, mọi framework Firebase và mọi binary khác vẫn cấm như cũ.** Hai framework IDFA của
     Firebase (`GoogleAppMeasurementIdentitySupport`, `GoogleAdsOnDeviceConversion`) vẫn cấm nhúng.
     - Nếu E1 cho thấy GMA được **link tĩnh vào Runner** (không có binary riêng), quy tắc theo binary không làm được. Khi đó C3 kiểm
       theo **object file** trước khi link (code của Runner + plugin của ta không được tham chiếu các ký hiệu trên; chỉ thư viện tĩnh GMA/UMP
       được phép), cộng một kiểm mã nguồn (`ASIdentifierManager`, `ATTrackingManager`, `requestTrackingAuthorization` không xuất hiện trong
       `app/ios`, `app/lib`). Phương án cụ thể do T42.3 chốt theo dữ liệu E1.
     - **(E1) Đã xác nhận: link tĩnh.** Vì vậy C3 làm như sau (chi tiết ở spike §11.4):
       - **ATT** (`AppTrackingTransparency`, `ATTrackingManager`) vẫn cấm ở **mọi** binary, kể cả Runner.
       - **AdSupport/`ASIdentifierManager`** chỉ được có trong Runner khi đủ ba điều kiện:
         - `nm -u` trên mọi `.o` trong `Runner.LinkFileList` không thấy các ký hiệu này, trừ thành viên archive dưới
           `SourcePackages/artifacts/swift-package-manager-google-{mobile-ads,user-messaging-platform}/`;
         - checksum xcframework khớp phiên bản ghim;
         - kiểm mã nguồn sạch (thêm `advertisingIdentifier`).
       - Hai vỏ `GoogleMobileAds.framework`/`UserMessagingPlatform.framework` và mọi binary khác vẫn cấm như cũ.
   - **C4 → danh sách cho phép theo manifest:** chỉ manifest của GMA/UMP (đường dẫn ghi ở E1) được phép khác quy tắc cũ, và **chỉ** ở phần
     `NSPrivacyCollectedDataTypes`. `NSPrivacyTracking = true` hoặc `NSPrivacyTrackingDomains` khác rỗng ở **bất kỳ** manifest nào (kể cả
     GMA) vẫn đỏ — đó là điều kiện Go của E1. Manifest của app vẫn bắt buộc có.
     - (E1) Đường dẫn được miễn: `Frameworks/GoogleMobileAds.framework/PrivacyInfo.xcprivacy` và
       `Frameworks/UserMessagingPlatform.framework/PrivacyInfo.xcprivacy`.
     - (E1) Thêm kiểm `NSPrivacyCollectedDataTypeTracking`: chỉ manifest GMA, và chỉ loại `NSPrivacyCollectedDataTypeDeviceID`, được là
       `true`. Mọi manifest hoặc loại khác có giá trị `true` → đỏ. Mục đích: phát hiện khi Google mở rộng phạm vi "tracking".
   - **Thêm C5 (quảng cáo):**
     - Info.plist có `GADApplicationIdentifier` (đúng định dạng `ca-app-pub-<16 số>~<10 số>`) và `SKAdNetworkItems` có
       `cstr6suwn9.skadnetwork`; bản prod **không** dùng app ID mẫu của Google.
     - Phiên bản GMA trong `Package.resolved` **bằng đúng** giá trị ghim trong script (`ADS_GMA_IOS_VERSION`); khác → đỏ.
     - `coarseLocationCollectionEnabled = false`: nếu phiên bản ghim ≥ 13.12.0, mã Swift khởi động phải đặt cờ này (kiểm bằng chuỗi/ký hiệu
       trong Runner hoặc test XCTest do T42.3 chọn, theo kết quả E1); nếu < 13.12.0, ghi rõ "SDK chưa có thu vị trí thô" trong tóm tắt.
     - `publisherPrivacyPersonalizationState = .disabled` được đặt (cùng cách kiểm).
     - (E1) Ghim là 13.12.0 (hoặc cao hơn), nên cờ vị trí thô là bắt buộc. Ba cờ (cá nhân hoá, vị trí thô, first‑party ID) kiểm bằng
       **XCTest** trong job ios-sim, như `AdsPrivacyConfigTests` của E1; không kiểm bằng chuỗi. `Package.resolved` phải được commit.
   - Self-test thêm ca âm/dương cho từng thay đổi: binary GMA link AdSupport → xanh; Runner link AdSupport → đỏ; framework Firebase tham chiếu
     `ATTrackingManager` → đỏ; manifest GMA có tracking → đỏ; thiếu `GADApplicationIdentifier` → đỏ; lệch phiên bản → đỏ.
     - (E1) Vì link tĩnh, ca "binary GMA link AdSupport" đổi thành hai ca: chỉ archive GMA tham chiếu `ASIdentifierManager` → xanh; một `.o`
       của Runner/plugin tham chiếu → đỏ. Thêm ca: Runner link `AppTrackingTransparency` → đỏ; manifest GMA có tracking ở loại khác DeviceID
       → đỏ.
2. **PRD:**
   - §2: chuyển "thanh toán" thành "**IAP mua một lần, không tài khoản** — MVP 1.1"; thêm "quảng cáo banner (AdMob, không cá nhân hoá) ở màn
     1 và 11 — MVP 1.1".
   - §3: màn 12 thêm mục "NapStop Pro"; thêm màn mua (paywall).
   - §5: "vị trí không rời khỏi máy" → "**vị trí GPS không rời máy**; SDK quảng cáo (Google AdMob) có thể ước lượng vị trí gần đúng cấp thành
     phố từ địa chỉ IP".
3. **Copy trong app (ARB), sửa câu tuyệt đối thành câu về vị trí GPS:** `onboardingPrivacyNote`, `permLocationBody`, `iosLocationUsage`
   (chuỗi Info.plist), `settingsCrashReportsHint`/`settingsUsageStatsHint` không đổi. Câu mới do T42.3 đưa PO duyệt.
4. **T29 §9 / T29.2 / S5 (`docs/spikes/S5-store-drafts.md`):**
   - App Privacy (iOS) thêm theo tài liệu GMA: Device ID, Advertising Data, Coarse Location, Product Interaction, Performance/Crash data —
     mục đích Third-Party Advertising/Analytics; **không** đánh dấu "Used to Track You" (không ATT).
     - (E1) Manifest GMA đánh dấu DeviceID là tracking. Việc khai khác vendor phải theo đúng lý do và điều kiện ở QĐ 5 (E1), và phụ thuộc
       câu trả lời của PO cho Q9. Purchases → Purchase History nếu GA4 tự
     ghi `in_app_purchase` (T40 kiểm).
   - Play Data safety (T42.4): vị trí ước lượng (IP), Device IDs, App interactions, Diagnostics; "Contains ads".
   - S5 checklist: "Ads: không" → "**có**"; "Contains ads" ở cả hai store; câu chính sách "không dùng cho quảng cáo" giữ đúng cho vị trí GPS,
     thêm Google AdMob là bên nhận dữ liệu (định danh, IP) và loại dữ liệu.
   - `app-ads.txt` trên `napstop.app` (E4, PO).
5. **T29 (Android, ở T42.4):** giữ `AD_ID` `tools:node="remove"`; Data safety như mục 4.
6. **ARCHITECTURE:** §1 thêm feature `monetization`; tech stack thêm `in_app_purchase` (T42.2) và `google_mobile_ads` ghim chính xác (T42.3).
7. **TASKS:** T42.3 (iOS AdMob) chỉ mở khi ADR Accepted.

### Nếu E1 là No-go
ADR giữ Proposed, AdMob iOS không làm. P0 vẫn có giá trị (Pro + banner "nhà" dự phòng chạy được không cần SDK). Orchestrator báo PO kèm số
liệu E1 để chọn: chỉ banner "nhà" + Pro, hay chờ phiên bản GMA khác (spec T42.1 "Câu hỏi mở").

## Hệ quả

- **Phạm vi:** MVP 1.1 có IAP + quảng cáo. P0 (T42.1) không thêm SDK nào vào bản phát hành: UI Pro/quảng cáo bị ẩn ở prod (cờ biên dịch +
  `ads_config` mặc định tắt).
- **Quyền riêng tư:** P0 và P1 không đổi nhãn store về vị trí. P2 đổi theo §"Thay đổi khi Accepted".
- **Không đổi:** ADR-001, ADR-002, ADR-003; Trip Engine; Pigeon (Pro đọc ở Dart; widget đọc qua App Group, T43 chốt); quy tắc không gửi toạ
  độ; Analytics không có vị trí.
- **Kiểm thử:** `decideAd`, parse `ads_config`, `resolveEntitlement` có unit test; ô quảng cáo và paywall có widget test với gateway giả;
  StoreKit 2 kiểm bằng `SKTestSession` trên CI (E2); sandbox/TestFlight sau T40.1. Mọi thay đổi chạm luồng chuyến phải có test bảo đảm ô
  quảng cáo biến mất khi chuyến bắt đầu.
- **Độ tin cậy:** lỗi IAP/quảng cáo chỉ ẩn ô hoặc giữ trạng thái đệm, không bao giờ chặn bắt đầu chuyến hay báo thức.
- **(E1) Kích thước:** +1,66 MB tải về, +5,1 MB trên máy (iOS).

## Tài liệu tham khảo (bổ sung sau E1)

- App Store Review Guidelines 5.1.2(i): https://developer.apple.com/app-store/review/guidelines/
- User Privacy and Data Use: https://developer.apple.com/app-store/user-privacy-and-data-use/
- App privacy details: https://developer.apple.com/app-store/app-privacy-details/
- Describing data use in privacy manifests: https://developer.apple.com/documentation/bundleresources/describing-data-use-in-privacy-manifests
- Privacy manifest files: https://developer.apple.com/documentation/bundleresources/privacy-manifest-files
- AdMob iOS targeting (vị trí thô, Publisher Privacy Treatment): https://developers.google.com/admob/ios/targeting
- AdMob iOS privacy strategies (ATT, Publisher first-party ID): https://developers.google.com/admob/ios/privacy/strategies
- AdMob iOS App Store data disclosure: https://developers.google.com/admob/ios/privacy/data-disclosure
- Số liệu E1 đầy đủ: `docs/spikes/T42.md` §11
