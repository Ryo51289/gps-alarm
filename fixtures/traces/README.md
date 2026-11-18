# Fixture trace GPS (schema v1, bổ sung T11, T11.1, T11.2)

Văn bản chuẩn của định dạng fixture dùng chung cho Trip Engine Dart / Kotlin (T12) / Swift (T13) và chế độ giả lập (T18).
Nguồn thiết kế: [`docs/specs/T02.md`](../../docs/specs/T02.md) §7 (v1), [`docs/specs/T11.md`](../../docs/specs/T11.md) §2–§5
(khoá case mới, quy tắc harness), [`docs/specs/T11.1.md`](../../docs/specs/T11.1.md) (`policyPhaseSweep`, `killSweep`, công thức
`expectFallback` theo T10.2), [`docs/specs/T11.2.md`](../../docs/specs/T11.2.md) (`allowFallbackFirst`, T10.3),
[`docs/specs/T10.md`](../../docs/specs/T10.md) §8 (hợp đồng harness). Bộ sinh:
[`tools/tracegen`](../../tools/tracegen/README.md).

- Mọi file ở đây do `tracegen` sinh, **không sửa tay**. Muốn đổi: sửa `tools/tracegen/data/profiles/<id>.json` (hoặc route),
  chạy `cd tools/tracegen && dart run bin/tracegen.dart generate --all`, commit cả hai. CI kiểm byte bằng
  `test/fixtures_up_to_date_test.dart`.
- Dữ liệu **tổng hợp**, không phải hành trình thật. Toạ độ ga/bến lấy từ © OpenStreetMap contributors, giấy phép
  [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/).

## Mười bảy trace (65 case, tất cả `final`)

| id | Mô tả | Kịch bản chính | Test T10 |
|---|---|---|---|
| `train_hn_dh` | Tàu SE Hà Nội → Đồng Hới (≈ 477 km, ≈ 9,4 h) | 7 lần dừng ga (2–10 phút), không dừng trong 60 phút cuối | TR01, TR02, TR08, TR18, TR22–TR25, TR27, TR28, TR34, TR37, TR45 |
| `train_hn_dh_midgap` | Như `train_hn_dh`, mất GPS 15 phút giữa tuyến | Gap 900 s ở ga Cầu Giát (pha lấy mẫu thưa) | TR15, TR27 |
| `train_hn_dh_stopgap` | Như `train_hn_dh` tới Đồng Lê (trùng từng mẫu), sau Đồng Lê chạy 45 km/h; mất GPS từ lúc đỗ Đồng Lê | Gap từ `arriveT + 5` của lần đỗ Đồng Lê tới `arrivalT + 60` | TR30, TR27, TR37 |
| `train_longstop` | Tàu Đồng Lê → Đồng Hới (≈ 78 km, ≈ 79 phút) | Đỗ ga Minh Lệ ≈ 7 phút, kết thúc ≥ 300 s trước mốc báo 15 phút | TR12, TR27, TR37 |
| `train_longstop_nospd` | Như `train_longstop`, không có tốc độ khi đỗ | GPX giống hệt `train_longstop` trừ `spd` ở mọi tick đang dừng | TR31, TR27 |
| `coach_md_tb` | Xe khách Mỹ Đình → Thái Bình (≈ 102 km, ≈ 2,1 h) | Cao tốc 85 km/h, dừng 3 phút ở Nam Định | TR03, TR09, TR20, TR21, TR26, TR27, TR29, TR37 |
| `bus_hn_brt01` | Buýt BRT01 Kim Mã → Yên Nghĩa (≈ 12,9 km, ≈ 40 phút) | 17 trạm cách ≈ 700 m, tốc độ ≤ 28 km/h | TR04, TR27 |
| `bus_hn_slow` | Buýt Kim Mã → Yên Nghĩa, kẹt xe 30 phút cuối | Từ Vạn Phúc 2: 7,1–11,9 km/h | TR10, TR11, TR27, TR37 |
| `bus_hn_brt01_noisy` | Như `bus_hn_brt01`, GPS nhiễu (phố nhà cao tầng) | σ 25 m, 30 % mẫu thiếu tốc độ, outlier 300–1500 m, 2 nhóm điểm nhảy giả: "còn 600 m" khi thực tế còn 4 km; khi còn 400 m, khoảng cách tới đích tăng vọt lên 1800 m trong 2 mẫu (điểm giả ở phía xe đã đi qua) | TR07, TR27 |
| `bus_hn_brt01_noisy_traps` | Như `bus_hn_brt01_noisy`, thêm 2 nhóm bẫy | Mồi "còn 2 km" khi thực tế còn 5,3–6 km; khi còn 250 m, 3 điểm giả cách đích 1800 m **bên kia đích** | TR16, TR17, TR27 |
| `coach_dn_langco_tunnel` | Xe khách Đà Nẵng → Lăng Cô qua hầm Hải Vân | Mất GPS 360 s trong hầm, đích ≈ 5 km sau cửa Bắc | TR05, TR27 |
| `coach_dn_langco_shortgap` | Như trên, không mất GPS trong hầm | Mất GPS 120 s ở Hoà Khánh, khi còn > 20 km chim bay | TR13, TR27 |
| `coach_dn_langco_neardest` | Đà Nẵng → Lăng Cô (nam) | Mất GPS 360 s trong hầm, đích ≈ 1,15 km chim bay sau cửa Bắc | TR14, TR27 |
| `coach_gb_phuly_overshoot` | Xe khách Giáp Bát → Phủ Lý, ngủ quên, xe chạy tiếp | Dừng 90 s ở đích rồi chạy tiếp ≈ 8 km | TR06, TR19, TR27, TR33, TR35, TR37, TR44 |
| `coach_gb_phuly_offroute` | Như trên, đích dời 1,5 km khỏi đường | `destinationOffsetM: 1500` (phía nam), không bao giờ vào ngưỡng 1 km; xe đỗ ở bến đúng điểm gần đích nhất, báo dự phòng kêu lúc đỗ (`allowFallbackFirst`, T10.3) | TR38, TR27 |
| `coach_gb_phuly_offroute_2k` | Như `coach_gb_phuly_offroute` (trùng từng mẫu GPX), đích dời 2 km | `destinationOffsetM: 2000`; báo `PASSED_CLOSEST` sau khi rời điểm gần nhất | TR32, TR27 |
| `coach_gb_caugie_gappass` | Xe khách Giáp Bát → Cầu Giẽ (T11.3) | Kẹt xe 25 km/h tới Thường Tín rồi cao tốc 85 km/h; mất GPS 960 s từ Thường Tín, đi qua đích trong lúc mất GPS, GPS trở lại ≈ 4,6 km sau đích (T10.5 vòng 3/3b) | TR40, TR27 |

Nhóm điểm nhảy "còn 400 m" của `bus_hn_brt01_noisy` nằm **phía sau** xe, trên đoạn tuyến đã đi (không nằm bên kia đích). Nó đánh
lừa bộ phát hiện quá trạm dựa trên khoảng cách chim bay; với bộ phát hiện chiếu vị trí lên tuyến, nó chỉ trông như xe nhảy lùi.
Biến thể điểm giả nằm bên kia đích (`side: beyond`) có trong `bus_hn_brt01_noisy_traps`.

Số liệu chính xác (độ dài, thời lượng, giờ tới…) nằm trong `truth` của từng `expect.json`. Truy vết TR ↔ case: `testIds` của case.

## 1. Tên file

`<id>.gpx` và `<id>.expect.json`, `id` khớp `^[a-z0-9]+(_[a-z0-9]+)*$`. Thư mục chỉ chứa các cặp này và `README.md`.
Mọi file UTF-8 không BOM, xuống dòng LF, có `\n` cuối file.

## 2. GPX (GPX 1.1 + extension `napstop:`)

```xml
<?xml version="1.0" encoding="UTF-8"?>
<gpx version="1.1" creator="NapStop tracegen" xmlns="http://www.topografix.com/GPX/1/1" xmlns:napstop="https://napstop.app/xmlns/trace/1" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="http://www.topografix.com/GPX/1/1 http://www.topografix.com/GPX/1/1/gpx.xsd">
  <metadata>
    <name>coach_dn_langco_tunnel</name>
    <desc>Synthetic trace generated by NapStop tracegen. Not a real journey.</desc>
    <copyright author="OpenStreetMap contributors">
      <license>https://opendatacommons.org/licenses/odbl/1-0/</license>
    </copyright>
    <time>2026-03-14T02:00:00Z</time>
  </metadata>
  <trk>
    <name>coach_dn_langco_tunnel</name>
    <desc>Xe khách Đà Nẵng → Lăng Cô qua hầm Hải Vân (mất GPS 6 phút)</desc>
    <type>coach</type>
    <trkseg>
      <trkpt lat="16.0549823" lon="108.1733614"><time>2026-03-14T02:00:00Z</time><extensions><napstop:acc>8.1</napstop:acc><napstop:spd>0.17</napstop:spd></extensions></trkpt>
      …
    </trkseg>
    <trkseg>
      …                                          (đoạn mới sau mỗi khoảng mất GPS)
    </trkseg>
  </trk>
</gpx>
```

- `lat`, `lon`: 7 chữ số thập phân. `time`: UTC, giây nguyên, hậu tố `Z`. Con của `trkpt`: `time` rồi `extensions`
  (không có `ele`, không có hướng).
- `napstop:acc` (bắt buộc): độ chính xác ngang, mét, 1 chữ số thập phân, > 0. Ngữ nghĩa như Android
  `Location.getAccuracy()` (bán kính tin cậy 68 %) / iOS `CLLocation.horizontalAccuracy`.
- `napstop:spd` (tuỳ chọn): tốc độ mặt đất, m/s, 2 chữ số thập phân, ≥ 0. **Vắng** = thiết bị không báo tốc độ (Android
  `hasSpeed() == false`, iOS `speed < 0`). Trace sinh với `dropSpeedAtStops` (`train_longstop_nospd`) không có `spd` ở mọi
  tick xe đang dừng (đầu tuyến, ga giữa, đích).
- Mất GPS = **`trkseg` mới** (khuyến nghị của GPX 1.1 khi mất tín hiệu). Trong một `trkseg`, các mẫu cách đều
  `sampleIntervalS`.
- `<type>` = phương tiện (`train`, `coach`, `bus`).

**Cách đọc:** lấy mọi `trk/trkseg/trkpt` theo thứ tự tài liệu, nối thành một chuỗi `LocationSample(lat, lng, accuracy,
speed?, timestamp)`; `t = time − startTime` (giây). Thời gian tăng nghiêm ngặt. Có thể lấy thưa (mỗi k mẫu một) một cách tất
định để mô phỏng chu kỳ lấy mẫu dài.

**Đồng hồ ảo của harness (bắt buộc):** harness cho đồng hồ ảo tiến từng bước `sampleIntervalS` từ `0` tới `durationS`,
**kể cả trong khoảng mất GPS** (các tick `fromT <= t < toT` không có mẫu nào), và gọi engine ở mọi tick để các quy tắc theo
thời gian (phát hiện mất GPS, "đang mất tín hiệu mà ETA < 20 phút thì báo luôn") phát được ngay trong khoảng mất GPS. Không
được chỉ gọi engine khi có mẫu mới: khi đó engine chỉ "thấy" khoảng mất GPS ở mẫu `toT`, tức là sau khi xe đã ra khỏi hầm.
Sự kiện phát ra khi xử lý tick (hoặc mẫu) `t` được tính là xảy ra lúc `t`. Vì vậy cửa sổ `gpsLost`/`alarm` của case hầm nằm
trọn trong khoảng mất GPS (`[gpsGap[0].start, gpsGap[0].start + 90]`), không bao giờ tới `toT`. Quy tắc đầy đủ: §6.

## 3. `expect.json`

Ví dụ rút gọn (`coach_dn_langco_tunnel`):

```json
{
  "schemaVersion": 1,
  "generator": {"name": "tracegen", "version": "1.3.0"},
  "trace": {
    "id": "coach_dn_langco_tunnel",
    "title": "Xe khách Đà Nẵng → Lăng Cô qua hầm Hải Vân (mất GPS 6 phút)",
    "vehicle": "coach",
    "gpx": "coach_dn_langco_tunnel.gpx",
    "seed": 4001,
    "noiseSeed": 4001,
    "startTime": "2026-03-14T02:00:00Z",
    "sampleIntervalS": 5,
    "durationS": 2040,
    "sampleCount": 337
  },
  "destination": {"id": "lang_co_center", "name": "Lăng Cô (trung tâm, QL1)", "lat": 16.2560000, "lng": 108.0700000},
  "truth": {
    "routeLengthM": 25508,
    "destinationRouteM": 25508,
    "arrivalT": 1925,
    "stops": [],
    "gpsGaps": [{"fromT": 1175, "toT": 1535}],
    "outliers": []
  },
  "milestones": {
    "distance": [{"thresholdM": 1000, "routeT": 1835, "straightT": 1835}],
    "time": [{"beforeArrivalMin": 15, "t": 1025}]
  },
  "cases": [
    {
      "id": "distance_1000_gps_lost",
      "status": "final",
      "testIds": ["TR05"],
      "config": {"mode": "distance", "thresholdM": 1000, "preAlert": false},
      "expect": [
        {
          "event": "alarm",
          "reason": "GPS_LOST",
          "notBefore": 1175,
          "notAfter": 1265,
          "window": {
            "notBefore": {"anchor": "gpsGap[0].start", "offsetS": 0},
            "notAfter": {"anchor": "gpsGap[0].start", "offsetS": 90}
          },
          "ref": "PRD §4 Mất GPS: ETA ước tính < 20 phút khi đang mất tín hiệu thì báo luôn"
        }
      ],
      "forbid": ["overshoot"]
    }
  ]
}
```

(File thật viết mỗi phần tử một dòng, thụt lề 2 dấu cách, như `JsonEncoder.withIndent('  ')`.)

| Đường dẫn | Kiểu | Ý nghĩa |
|---|---|---|
| `schemaVersion` | int | `1`. Consumer gặp số lớn hơn bản mình hỗ trợ thì **phải fail** |
| `generator.name`, `.version` | string | `tracegen`, semver của generator (hiện `1.3.0`) |
| `trace.id`, `.title`, `.vehicle`, `.gpx` | string | `vehicle` ∈ `train`, `coach`, `bus`; `gpx` = tên file cùng thư mục |
| `trace.seed`, `.noiseSeed` | int | để tái tạo |
| `trace.startTime` | string | = `time` của trkpt đầu |
| `trace.sampleIntervalS`, `.durationS`, `.sampleCount` | int | `durationS` = t của trkpt cuối; `sampleCount` = số trkpt |
| `destination.id`, `.name`, `.lat`, `.lng` | string, number (7 số lẻ) | `lat`/`lng` là **đích hiệu dụng** engine dùng (`destLat/Lng`). `id`/`name` là waypoint đích trên tuyến; `name` có thể vắng |
| `destination.offsetM` | int (tuỳ chọn) | chỉ có khi đích bị dời khỏi waypoint (≠ 0): dương = bên trái hướng đi tới waypoint, âm = bên phải. Khi đó `lat`/`lng` là điểm đã dời |
| `truth.routeLengthM`, `.destinationRouteM`, `.arrivalT` | int | độ dài tuyến; vị trí của waypoint đích dọc tuyến; tick đầu tiên tới waypoint đích |
| `truth.stops[]` | `{routeM, arriveT, departT, name?}` | các lần dừng giữa tuyến (ga, bến, trạm buýt, kể cả dừng tại đích); `name` chỉ có với stop là waypoint có tên |
| `truth.gpsGaps[]` | `{fromT, toT}` | không có mẫu nào với `fromT <= t < toT`; mẫu đầu tiên sau khi có lại GPS ở `toT` |
| `truth.outliers[]` | `{t, kind, errorM}` | `kind` ∈ `random`, `scripted`; `errorM` = sai số so với vị trí thật |
| `truth.overshoot` | `{closestT, closestM, t}` (tuỳ chọn) | chỉ có khi tuyến chạy tiếp ≥ 1 km sau đích; `t` = tick đầu tiên sau khi rời đích có khoảng cách chim bay (tới đích hiệu dụng) ≥ `closestM + 1000`. Trên trace có `destination.offsetM`, đây là quá trạm **hình học** tính theo đích dời: khi `closestM ≥ max(1000, thresholdM nếu mode distance)` (`nearRadius`, T10 §4.11) engine không bao giờ phát quá trạm, nên **không** dùng anchor `overshoot` của trace đó để đặt kỳ vọng |
| `truth.closest` | `{t, straightM, departT}` (tuỳ chọn) | chỉ có khi có `destination.offsetM`. `t` = tick **đầu tiên** có khoảng cách chim bay nhỏ nhất `dMin`; `straightM` = `round(dMin)`; `departT` = tick đầu tiên sau `t` có khoảng cách ≥ `dMin + max(500, 0,5·dMin)` (mặc định `passedClosestOpenMinM`/`passedClosestOpenFrac` của T10 §5) |
| `milestones.distance[]` | `{thresholdM, routeT, straightT}` | tick đầu tiên còn ≤ X m (dọc tuyến; chim bay tới đích hiệu dụng). `straightT = null` nếu ngay từ đầu đã ≤ X **hoặc không bao giờ** ≤ X (chỉ xảy ra khi đích ngoài tuyến). X ∈ 200, 500, 1000, 2000, 3000, 5000, 10000, 25000, 50000, chỉ ghi X < quãng đường ban đầu |
| `milestones.time[]` | `{beforeArrivalMin, t}` | `t = arrivalT − 60·N`, N ∈ 5, 10, 15, 20, 30, 60, chỉ ghi khi `t >= 0` |
| `cases[]` | object | kỳ vọng sự kiện cho một cấu hình chuyến (§3.1) |

Thứ tự key: `destination`: `id`, `name`?, `lat`, `lng`, `offsetM`?; `truth`: `routeLengthM`, `destinationRouteM`, `arrivalT`,
`stops`, `gpsGaps`, `outliers`, `overshoot`?, `closest`?.

Mọi thời điểm là **số nguyên giây kể từ `startTime`**, mọi khoảng cách là **mét nguyên** (trừ lat/lng). Trường tuỳ chọn thì
**bỏ hẳn key** (không ghi `null`), trừ `straightT`. Mảng của v1 (`stops`, `gpsGaps`, `outliers`, `distance`, `time`, `cases`,
`expect`, `forbid`) luôn có mặt (có thể rỗng); mảng mới của T11 (`testIds`, `battery`, `actions`, `expectAfter`, `forbidMatch`,
`forbidAfter`) chỉ ghi khi khác rỗng.

### 3.1 `cases[]`

Mỗi case là một lần chạy engine trên trace với một cấu hình. Thứ tự key (`?` = tuỳ chọn):

```
id, status, testIds?, config, samplingModes?, policyPhaseSweep?, allowFallbackFirst?, expect, expectAfter?, expectFallback?,
killSweep?, expectOutcome?, expectSummary?, forbid, forbidMatch?, forbidAfter?
config: mode, thresholdM? | thresholdMin?, preAlert, vehicleHint?, params?, battery?, actions?, kill?, relaunch?, osDismiss?,
        osSim?, osRingMaxS?
killSweep: from, everyS, notAfter, earlyFrom, statsOnly?
expectFallback.window: modeAt, modeAtT, killT, estimateT, asOfStraightM, hintEstimateT, toleranceS
```

Quy ước: tên sự kiện lowerCamel; giá trị enum **sinh ra từ engine** (`reason`, `cause`, `expectOutcome`, `vehicleGuess`) viết
`UPPER_SNAKE` như JSON enum của T10 §2; giá trị **cấu hình đầu vào** (`mode`, `vehicleHint`, `action`) viết thường/lowerCamel,
`fallbackStatus` là `auto` hoặc `UPPER_SNAKE`. Trong các khoá mới (T11), mọi `t` và `offsetS` là **bội số của `sampleIntervalS`**.

| Trường | Kiểu | Ý nghĩa / ràng buộc |
|---|---|---|
| `id` | string | duy nhất trong file |
| `status` | `draft` / `final` | `final` = đã duyệt (T11 §7). Mọi case hiện có đều `final`; đổi case `final` phải qua designer |
| `testIds` | `string[]` | ID test T10 (`^TR\d{2}$`, không trùng) mà case phục vụ; bắt buộc khác rỗng khi `final`. Chỉ để truy vết, harness không dùng |
| `config.mode` | `distance` / `time` / `smart` | `distance` kèm `thresholdM` ∈ [200, 10000]; `time` kèm `thresholdMin` ∈ [5, 60]; `smart` không có ngưỡng |
| `config.preAlert` | bool | luôn có |
| `config.vehicleHint` | `train`/`coach`/`bus`/`unknown` | vắng = `trace.vehicle` |
| `config.params` | `{tên: số}` | override `EngineParams` (tên thuộc T10 §5, khoá theo thứ tự ASCII). Kiểu I là số nguyên JSON; kiểu D in 4 chữ số thập phân. Khoảng và ràng buộc chéo do harness kiểm: bị từ chối là **fail** |
| `config.battery` | `[{t, levelPct, charging}]` | `t` tăng nghiêm ngặt trong `[0, durationS]`, `levelPct` 0..100. Harness chỉ gửi `BatterySample` ở các `t` này |
| `config.actions` | `[{at, action}]` | `action` ∈ `dismiss`, `snooze`, `stop`, `batteryMaxSaving`, `batteryAlarmAt5`, `batteryAlarmEarlier`, `locationOff`, `permissionRevoked`, `locationOn` (ánh xạ: §6 điểm 7) |
| `config.kill` | `At` tĩnh | process chết ở tick này: không xử lý tick `kill` trở đi; snapshot = state sau tick `kill − I` |
| `config.relaunch` | `{at, fallbackStatus}` | cần `kill`; `at` tĩnh (phải > `kill.t`) hoặc chạy. `fallbackStatus` ∈ `auto`, `PENDING`, `RANG`, `DISMISSED`, `MISSING`, `UNKNOWN` (§6) |
| `config.osDismiss` | `{offsetS}` | cần `relaunch.fallbackStatus == auto`; người dùng tắt báo của OS `offsetS` (> 0) giây sau `osFallbackFired` |
| `config.osSim` | bool | vắng = `true`; `relaunch: auto` đòi `osSim` bật |
| `config.osRingMaxS` | int > 0 | báo của nền tảng tự ngừng sau N giây (T10 §8.1-4); vắng = kêu tới khi bấm |
| `samplingModes` | `["all"]` / `["policy"]` | vắng = chạy cả hai chế độ lấy mẫu (§6) (sau T11.1 không case nào dùng) |
| `policyPhaseSweep` | bool, vắng = `false` | T10 §8.1-3, §6 dưới. `true` → harness thay lượt `policy` bằng quét `K = samplingSparseIntervalS / I` pha. Chỉ ghi khi `true`. Không đi cùng `samplingModes: ["all"]` hoặc action `batteryMaxSaving`; `samplingSparseIntervalS` hiệu lực (override hoặc 180) phải chia hết cho `sampleIntervalS` |
| `allowFallbackFirst` | bool, vắng = `false` | T10 §8.1-4, §8.2, T10.3. `true` → harness **không** kiểm P02 cho case: `alarm` đầu tiên được phép là `ringNow=false` khi không có `kill` (báo dự phòng kêu lúc engine còn sống, RK2). Chỉ ghi khi `true`. Không đi cùng `config.kill` hoặc `killSweep` (V15); case phải tự kỳ vọng alarm đó: cần ít nhất một `expect[]` có `event: "alarm"` và `ringNow: false` (V16) |
| `expect[]` | `{event, reason?, ringNow?, cause?, notBefore, notAfter, window, ref}` | **lần xuất hiện đầu tiên** của sự kiện khớp bộ lọc phải có `t ∈ [notBefore, notAfter]` (gồm 2 đầu); không có là fail. `window` lưu anchor gốc (`clamp(anchor + offsetS, 0, durationS)`, quy tắc v1); `ref` trích quy tắc |
| `expectAfter[]` | `{event, reason?, ringNow?, cause?, after, withinS: [lo, hi], ref}` | `B` = mốc của `after`. Lần đầu tiên sự kiện khớp có `t ≥ B` phải có `t − B ∈ [lo, hi]` (gồm 2 đầu, `0 ≤ lo ≤ hi`); không có là fail |
| `expectFallback` | `{asOfT, notBefore, notAfter, window, ref}` | cần `kill`. Xét `FallbackAlarmChanged` **cuối cùng** có `t ≤ asOfT`: phải có `fallbackAtMs ≠ null` và `floor((fallbackAtMs − startMs)/1000) ∈ [notBefore, notAfter]`. `window = {modeAt, modeAtT, killT, estimateT, asOfStraightM, hintEstimateT, toleranceS}` ghi cách tính (dưới đây); harness không dùng `window` nhưng phải biết tên khoá (§5) |
| `killSweep` | `{from, everyS, notAfter, earlyFrom, statsOnly?}` | T10 §8.1-6, §6 dưới. Quét thời điểm chết. `from`: `At` tĩnh, `t ≥ sampleIntervalS` (dạng `{"t": 60}` khi profile cho `t`); `everyS`: int > 0, bội số của `sampleIntervalS`; `notAfter`: `At` tĩnh, giờ dự phòng còn lại không được sau mốc này (trừ `statsOnly`); `earlyFrom`: `At` tĩnh, gốc tính độ sớm M (DISTANCE `straight<=thresholdM`, TIME `arrival − 60·thresholdMin`, SMART `straight<=1000`); `statsOnly`: bool, vắng = `false`, chỉ ghi khi `true` → không kiểm `notAfter`, chỉ in thống kê. Không có `ref`. Không đi cùng `config.kill`, `config.relaunch`, `config.osDismiss`, `config.osSim: false` |
| `expectOutcome` | `ON_TIME`/`SNOOZED`/`MISSED`/`CANCELLED` | `outcome` của `tripEnded` đầu tiên; không có `tripEnded` là fail |
| `expectSummary` | `{vehicleGuess}` | `tripEnded.summary.vehicleGuess` ∈ `TRAIN`/`COACH`/`BUS`/`UNKNOWN`; không có `tripEnded` là fail |
| `forbid[]` | `string[]` | tên sự kiện **không được** xuất hiện ở bất kỳ thời điểm nào |
| `forbidMatch[]` | `{event, reason?, ringNow?, cause?}` | không được có sự kiện khớp ở bất kỳ thời điểm nào |
| `forbidAfter[]` | `{event, reason?, ringNow?, cause?, after}` | không được có sự kiện khớp với `t > B` (chính tick `B` được phép) |

**Tên sự kiện:** `preAlert`, `alarm`, `snoozed`, `gpsLost`, `gpsRecovered`, `lowBatteryRisk`, `overshoot`, `arrived`,
`fallbackAlarmChanged`, `samplingPolicyChanged`, `tripEnded` (T10 §2.3).

**Bộ lọc sự kiện.** Một sự kiện **khớp** mục `m` khi cùng tên và mọi khoá lọc có trong `m` bằng trường tương ứng của sự kiện.

| Khoá | Chỉ dùng với | Giá trị |
|---|---|---|
| `reason` | `alarm` | `DISTANCE`, `TIME`, `SMART_TIME`, `SMART_DISTANCE`, `SMART_SLOW_DISTANCE`, `GPS_LOST`, `LOW_BATTERY`, `PASSED_CLOSEST`, `OVERSHOOT`, `SNOOZE_END`, `TIMEOUT`, `FALLBACK`, `FALLBACK_MISSED` |
| `ringNow` | `alarm` | bool |
| `cause` | `gpsLost` | `NO_FIX_TIMEOUT`, `NEVER_ACQUIRED`, `PERMISSION_REVOKED`, `SERVICES_OFF` |
| `cause` | `fallbackAlarmChanged` | `ETA`, `SNOOZE`, `SUPERSEDED`, `TRIP_ENDED`, `RESYNC` |

Ví dụ: case có cả `{alarm}` và `{alarm, reason: DISTANCE}` cùng cửa sổ nghĩa là **lần báo đầu tiên** (mọi lý do) nằm ở mốc khoảng
cách và có đúng lý do `DISTANCE`.

**Mốc thời gian `At` và anchor.**

```
staticAnchor := "start" | "end" | "arrival" | "overshoot" | "gpsGap[" i "]." ("start"|"end") | ("route"|"straight") "<=" M
              | "closest" | "closest.departT" | "kill"
runAnchor    := "event:" <tên sự kiện> | "relaunch" | "osFallbackFired"
```

- `start` = 0, `end` = tick cuối, `arrival` = `truth.arrivalT`, `overshoot` = `truth.overshoot.t`, `gpsGap[i].start|end` =
  `fromT|toT`, `route<=M` / `straight<=M` = tick đầu tiên còn ≤ M m (dọc tuyến / chim bay), `closest` / `closest.departT` =
  `truth.closest.t|departT`, `kill` = `config.kill.t`.
- `event:X` = `t` của sự kiện tên `X` đầu tiên (không lọc; kể cả sự kiện phát trong Step của `restore`); `relaunch` = tick
  relaunch; `osFallbackFired` = tick đầu tiên osSim cho báo dự phòng kêu **khi engine đang chết** (từ `kill` tới trước relaunch).
- Dạng ghi: `{"t": 600}` (profile cho `t`); `{"t": <anchor + offsetS>, "anchor": "...", "offsetS": n}` (anchor tĩnh, `t` **đã
  gồm** `offsetS`, không kẹp, luôn trong `[0, durationS]`); `{"anchor": "...", "offsetS": n}` (anchor chạy, không có `t`).
  Consumer dùng `t` nếu có, nếu không thì tự giải anchor chạy. Mốc `B = anchor + offsetS`; hành động/relaunch chạy ở tick `B`
  (bội số của `sampleIntervalS`), tại đúng bước của nó trong thứ tự tick (§6 điểm 1). Trong `config.actions[].at` và
  `config.relaunch.at`, anchor chạy bắt buộc có `offsetS ≥ sampleIntervalS`. Lý do: sự kiện có thể phát ở bất kỳ bước nào của
  tick, còn `osFallbackFired` phát ở bước osSim (sau bước relaunch), nên `offsetS ≤ 0` không có một cách hiểu duy nhất. Với
  `offsetS ≥ sampleIntervalS`, `B` luôn muộn hơn tick anchor ít nhất một tick. `expectAfter`/`forbidAfter` chỉ là phép kiểm nên được dùng
  `offsetS ≤ 0`. Lỗi cấu hình, **fail case**: anchor chạy không bao giờ xảy ra; hành động/relaunch có `B > durationS`; relaunch
  theo `event:*` có `B ≤ kill.t`.

| Nơi dùng | Anchor được phép |
|---|---|
| `expect[].window`, `expectFallback.window.modeAt` | tĩnh |
| `config.kill` | tĩnh, trừ `kill` |
| `config.actions[].at` | tĩnh, `event:*`, `relaunch` |
| `config.relaunch.at` | tĩnh, `event:*`, `osFallbackFired` |
| `expectAfter[].after`, `forbidAfter[].after` | tĩnh, `event:*`, `relaunch`, `osFallbackFired` |
| `killSweep.from`, `.notAfter`, `.earlyFrom` | tĩnh, trừ `kill` |

`kill`, `osFallbackFired` cần `config.kill`; `relaunch` cần `config.relaunch`; `closest*` cần `truth.closest`; `overshoot` cần
`truth.overshoot`.

**`expectFallback`** (T11 §5.3 theo T10.2 / T11.1 §4, tham số mặc định T10 §5, toàn số nguyên; `~/` là chia nguyên, đối số ≥ 0):

```
killT     = config.kill.t;   asOfT = killT − sampleIntervalS
modeAtT   = anchor(modeAt) + modeAt.offsetS                       -- giờ báo dự kiến của chế độ
early     = min(3600, max(0, modeAtT − killT − 600) ~/ 4)          -- fallbackEarlyMaxS, fallbackEarlyFrac 1/4, fallbackNearS
estimateT = modeAtT + 30 − early                                   -- fallbackLagS
hintKmh   = {train: 55, coach: 60, bus: 20, unknown: 60}[config.vehicleHint ?? trace.vehicle]
asOfStraightM = floor(khoảng cách chim bay từ vị trí THẬT ở tick asOfT tới đích hiệu dụng, mét)
hT        = distance: (max(0, asOfStraightM − thresholdM) · 432) ~/ (100 · hintKmh)
            time:     max(0, (asOfStraightM · 432) ~/ (100 · hintKmh) + 20 − 60 · thresholdMin)
            smart:    max(0, (asOfStraightM · 432) ~/ (100 · hintKmh) + 20 − 300)
hintEstimateT = asOfT + max(600, hT + 30 − min(3600, max(0, hT − 600) ~/ 4))
notBefore = clamp(min(estimateT, hintEstimateT) + toleranceS[0], 0, durationS)
notAfter  = clamp(estimateT + toleranceS[1], 0, durationS)
```

`432 = 100 · 3,6 · routeFactorPrior (1,2) / fallbackHintSpeedFactor (1,0)`; `20` = `etaStopPenaltyS`; `300` (smart) = `smartTargetS` (mặc định 5 phút từ T46, PO 18/11/2026; trước là 600).
Cận dưới lấy min của hai ước lượng vì engine chọn tốc độ lớn hơn giữa EMA và sàn theo loại xe (T10 §4.10, T10.2); cận trên giữ như
cũ. `asOfStraightM` tính trên vị trí thật, chỉ để truy vết và để `validate` tính lại.

Dung sai lấy từ PRD §1: ±300 m (khoảng cách, đo **dọc tuyến** trên sự thật) và ±60 s (thời gian, so với `arrivalT` thật).

## 4. Kiểm hợp lệ (`tracegen validate`)

GPX: XML well-formed, khai báo UTF-8; root `gpx` namespace GPX 1.1, `version="1.1"`, `creator` khác rỗng; đúng 1 `trk`, ≥ 1
`trkseg`, mỗi `trkseg` ≥ 1 `trkpt`; `lat ∈ [−90, 90]`, `lon ∈ [−180, 180)`; `time` đúng mẫu, tăng nghiêm ngặt; `acc` có, hữu
hạn, > 0; `spd` nếu có thì ≥ 0; không BOM, không `\r`.

Cặp GPX + expect: `schemaVersion == 1`; đủ key bắt buộc, đúng kiểu; `sampleCount`, `startTime`, `durationS` khớp GPX; trong một
`trkseg` khoảng cách thời gian đúng bằng `sampleIntervalS`; mỗi gap không có mẫu trong `[fromT, toT)` và đúng là chỗ ngắt
`trkseg`; số `trkseg` = số gap + 1; `cases[].id` duy nhất. Với mỗi case:

- khoá lạ ở bất kỳ object nào trong `cases[i]` (kể cả `config`, mục `expect`, `At`…) là lỗi (must-understand, §5);
- `mode`/ngưỡng, `vehicleHint`, tên và kiểu `params`, `battery`, `action`, `fallbackStatus`, `expectOutcome`, `vehicleGuess`,
  `samplingModes` hợp lệ; `final` thì `testIds` khác rỗng, đúng mẫu, không trùng;
- `policyPhaseSweep` là bool; `true` không đi cùng `samplingModes: ["all"]` hoặc action `batteryMaxSaving`, và cần
  `samplingSparseIntervalS` hiệu lực chia hết cho `sampleIntervalS`;
- `allowFallbackFirst` là bool (V14); `true` không đi cùng `config.kill` hoặc `killSweep` (V15) và cần một `expect[]` với
  `event: "alarm"`, `ringNow: false` (V16);
- `killSweep` đủ `from`, `everyS`, `notAfter`, `earlyFrom` (`statsOnly` tuỳ chọn, bool); ba `At` tĩnh, không `kill`;
  `from.t ≥ sampleIntervalS`; `everyS > 0`, bội số của `sampleIntervalS`; không đi cùng `config.kill`, `config.relaunch`,
  `config.osDismiss`, `config.osSim: false`;
- `0 <= notBefore <= notAfter <= durationS`; `withinS` có `0 ≤ lo ≤ hi`; anchor đúng cú pháp, đúng nơi dùng, đủ điều kiện tham
  chiếu; `At` tĩnh có `t ∈ [0, durationS]`, anchor chạy không có `t`; `t`/`offsetS` của khoá mới là bội số của `sampleIntervalS`;
  `relaunch` cần `kill`, `relaunch` tĩnh > `kill.t`; `osDismiss` cần `relaunch: auto`; `osSim: false` không đi với `auto`;
- anchor chạy trong `config.actions[].at`/`config.relaunch.at` có `offsetS ≥ sampleIntervalS`;
- tên sự kiện thuộc tập ở §3.1; bộ lọc đúng sự kiện và đúng giá trị; không có hai mục `expect` cùng bộ `(event, reason, ringNow,
  cause)`;
- `forbid[]` không trùng và không chứa sự kiện có trong `expect`/`expectAfter`; `forbidMatch` mâu thuẫn với một `expect`/
  `expectAfter` khi cùng `event` và mọi khoá lọc của `forbidMatch` có trong mục kia với cùng giá trị; `forbidAfter` (mốc
  `anchor + offF`) mâu thuẫn với `expectAfter` (mốc `anchor + offE`, `[lo, hi]`) khi cùng chuỗi `anchor`, thoả điều kiện bao trên
  và `offE + lo > offF`;
- `expectFallback` cần `kill`, không đi với `params` override một trong 12 tên `fallbackLagS`, `fallbackEarlyFrac`,
  `fallbackEarlyMaxS`, `fallbackNearS`, `fallbackHintSpeedFactor`, `routeFactorPrior`, `expectedSpeedKmhTrain`,
  `expectedSpeedKmhCoach`, `expectedSpeedKmhBus`, `expectedSpeedKmhUnknown`, `etaStopPenaltyS`, `smartTargetS`; `killT`, `asOfT`
  khớp `config.kill`; `window.asOfStraightM` là int ≥ 0; `estimateT`, `hintEstimateT`, `notBefore`, `notAfter` khớp công thức §3.1
  (tính lại từ `window.asOfStraightM`);
- `closest.departT` không đi với `params` override `passedClosestOpenMinM`/`passedClosestOpenFrac`.

Ngoài `cases[]`: `destination.offsetM` (nếu có) là int ≠ 0; `truth.closest` (nếu có) đủ `t`, `straightM`, `departT`.

## 5. Version và quy tắc must-understand

- `schemaVersion` tăng khi có thay đổi **phá vỡ** (đổi tên, bỏ trường, đổi ngữ nghĩa). Thêm trường tuỳ chọn, tên sự kiện mới,
  anchor mới là thay đổi **bổ sung**, giữ nguyên version. T11 bổ sung vào v1 (vẫn `schemaVersion: 1`).
- **Must-understand:** ở **mọi object JSON nằm trong `cases[i]`, ở mọi độ sâu**, harness gặp khoá **không biết** thì **fail case
  đó**, không được bỏ qua. Các object đó gồm: chính `cases[i]`, `config`, `config.params` (khoá là tên tham số),
  `config.battery[i]`, `config.actions[i]` và `.at`, `config.kill`, `config.relaunch` và `.at`, `config.osDismiss`, mục
  `expect[i]` và `.window` (cả `.notBefore`/`.notAfter` bên trong), `expectAfter[i]` và `.after`, `expectFallback` và `.window`
  (cả `.modeAt`; khoá của `.window` gồm cả `asOfStraightM`, `hintEstimateT` từ T11.1), `killSweep` và `.from`, `.notAfter`,
  `.earlyFrom`, `expectSummary`, `forbidMatch[i]`, `forbidAfter[i]` và `.after`. Khoá trực tiếp của `cases[i]` gồm cả
  `policyPhaseSweep`, `killSweep` (T11.1) và `allowFallbackFirst` (T11.2). Áp cả cho khoá chỉ mang thông tin (`ref`,
  `testIds`, `window`): harness phải biết tên chúng dù không dùng. Lý do: harness bỏ qua `config.kill` sẽ chạy sai case, còn
  harness bỏ qua bộ lọc lồng (ví dụ `expect[].reason`) sẽ so như kỳ vọng không lọc; cả hai đều có thể PASS giả. Ngoài `cases[]`
  (`trace`, `destination`, `truth`, `milestones`…) consumer **bỏ qua** khoá lạ như v1. `tracegen validate` kiểm đúng quy tắc này.
  Hệ quả: thêm khoá case mới là thay đổi bổ sung với generator, nhưng phải đi kèm task cập nhật harness.
- Namespace extension GPX có `/1`; thêm phần tử extension mới là thay đổi bổ sung.
- `generator.version` (hiện `1.3.0`): tăng khi code generator làm đổi output với cùng input (patch), thêm tính năng (minor), đổi
  schema (major). Đổi dữ liệu profile/route thì không cần tăng.

## 6. Quy tắc harness (T12 Kotlin, T13 Swift; chuẩn hoá T10 §8.1)

Nhắc lại T10 §8.1 (không đổi nghĩa):

- `startMs` = `trace.startTime`; `TripEngine.start(config, params, startMs)` với config lấy từ `case.config` (`vehicleHint` mặc
  định `trace.vehicle`, `destLat/Lng` = `destination.lat/lng`, `params` = `EngineParamsFactory.fromOverrides(config.params)`; khoá
  bị từ chối là fail).
- Đồng hồ ảo tiến từng tick `t = 0, I, 2I, …, durationS` (§2). Sự kiện phát khi xử lý tick `t` có `t_event = t`.
- **Hai chế độ lấy mẫu**, mọi case phải đạt ở cả hai (trừ khi có `samplingModes`): `all` giao mọi mẫu; `policy` chỉ giao mẫu ở
  `t` nếu `t − tFixGiaoCuối ≥ policy.intervalS` hiện tại của engine.
- **Quét pha `policy`** (T10 §8.1-3, T10.1): case có `policyPhaseSweep: true` chạy `K = samplingSparseIntervalS / I` lượt `policy`
  (mặc định 36; không chia hết là lỗi cấu hình) **thay cho** một lượt `policy`. Lượt `j = 0 … K − 1`: lần giao đầu tiên trong chuyến
  xảy ra khi policy hiện tại là SPARSE cần `t − tFixGiaoCuối ≥ policy.intervalS + j·I`; mọi lần giao khác theo quy tắc `policy`
  thường (`j = 0` là lượt thường). Mỗi lượt là một chuyến độc lập, phải đạt **mọi** kiểm tra của điểm 9 (I8 chỉ bắt buộc ở
  `j = 0`); báo lỗi ghi rõ `j`. Chạy một lượt `policy` cho case này là **sai** (TR30 sẽ "đạt nhầm", T11 RK9).
- **Quét thời điểm chết `killSweep`** (T10 §8.1-6, T10.2): chạy case như thường (sống suốt) ở mỗi chế độ (mỗi pha nếu có
  `policyPhaseSweep`). Với mọi `k` = tick đầu ≥ `from`, rồi cách `everyS`, tới tick `alarm` đầu tiên (gồm): giờ dự phòng osSim đang giữ
  sau tick `k − I` phải khác null và, trừ khi `statsOnly: true`, `floor((fbOs − startMs)/1000) ≤ notAfter`. Lượt không có `alarm` là
  fail. Không chạy lại engine cho từng `k`. In thống kê: % và độ muộn của các `k` vượt `notAfter`, độ sớm `earlyFrom − fbOs` theo nhóm
  thời gian còn lại, số lần đặt lại mỗi giờ. Case `killSweep` vẫn qua mọi kiểm tra của điểm 9 (P02 áp vì không có `kill`; `killSweep` không đi cùng
  `allowFallbackFirst`).
- **osSim** (mặc định bật): trạng thái `fbOs`, `ringing ∈ {NONE, ENGINE, FALLBACK}`, `ringStartMs`; xử lý `FallbackAlarmChanged`,
  báo dự phòng kêu, nghĩa vụ 3 ở Step có `Alarm(ringNow=true)`, `osRingMaxS`, `kill`, `AlarmSilenced` sau relaunch — đúng như
  T10 §8.1-4. P02: case không có `kill` và không có `allowFallbackFirst: true` thì `alarm` đầu tiên có `ringNow=true`. P07: (i) không có `Alarm(ringNow=true)` khi
  `ringing == ENGINE`; (ii) sau mỗi Step có `Alarm(ringNow=true)`, `ringing ≠ NONE`.

Bổ sung (ràng buộc với T12/T13):

1. **Thứ tự trong một tick:** relaunch (`restore`) → input osSim tới hạn → `actions` (theo thứ tự khai báo) → `BatterySample` →
   `LocationFix` hoặc `Tick`.
2. **R3-4 (a):** `fallbackStatus: auto` chỉ xét các lần osSim cho báo dự phòng kêu (và `osDismiss`) ở **tick < tick relaunch**:
   đã kêu và có `osDismiss` → `DISMISSED(firedAtMs, dismissedAtMs)`; đã kêu → `RANG(firedAtMs)`; chưa → `PENDING`. Nếu `fbOs` tới
   hạn đúng tick relaunch thì nó được giao cho engine **đã sống lại** dưới dạng `FallbackFired`, sau `restore` (bước 1 trước bước 2).
3. **R3-4 (b):** P07(ii) kiểm **ngay sau** Step có `Alarm(ringNow=true)`, sau phản ứng osSim của chính Step đó (kể cả
   `FallbackFired` gửi ngay trong tick theo nghĩa vụ 3), và **trước** input kế tiếp của cùng tick. P07(i) kiểm `ringing` ngay trước
   khi osSim xử lý Alarm đó.
4. **`fallbackStatus` tường minh** (khác `auto`): harness truyền status đó cho `restore`. `firedAtMs` = giờ bắt đầu kêu của osSim
   nếu báo dự phòng đã kêu trước tick relaunch, nếu không thì vắng; `dismissedAtMs` chỉ có với `DISMISSED` và chỉ khi có
   `osDismiss`. Riêng **`MISSING`** mô phỏng hệ điều hành làm mất báo (ví dụ reboot): ngay trước `restore`, osSim đặt `fbOs = null`
   và `ringing = FALLBACK → NONE`. Các status tường minh khác không đổi trạng thái osSim.
5. **`osDismiss`:** ở tick `osFallbackFired + offsetS`, osSim đặt `ringing = NONE` và ghi `dismissedAtMs = startMs + 1000·tick`. Mốc
   này phải **< tick relaunch**, nếu không thì fail case (lỗi cấu hình).
6. **Engine chết** (từ tick `kill` tới trước tick relaunch, hoặc tới hết trace nếu không có relaunch): không gọi engine, không giao
   fix. Hành động (`actions`) tới hạn trong khoảng này thì fail case. osSim vẫn chạy (báo dự phòng kêu, `osRingMaxS`).
7. **Hành động:** `permissionRevoked` → `LocationAvailability(PERMISSION_REVOKED)`; `locationOff` → `SERVICES_OFF`; `locationOn` →
   `AVAILABLE`. Sau `permissionRevoked`/`locationOff`, harness **không giao `LocationFix`** (gửi `Tick` thay vào) tới khi có
   `locationOn`; ở chế độ `policy`, `tFixGiaoCuối` không đổi trong khoảng đó. Các hành động khác ánh xạ sang `UserAction`:
   `dismiss` → `DISMISS`, `snooze` → `SNOOZE`, `stop` → `STOP_TRIP`, `batteryMaxSaving` → `BATTERY_MAX_SAVING`,
   `batteryAlarmAt5` → `BATTERY_ALARM_AT_5`, `batteryAlarmEarlier` → `BATTERY_ALARM_EARLIER`.
8. **I8 / P04:** điểm kiểm (25 %, 50 %, 90 % `durationS`, tick ngay sau `alarm` đầu tiên) rơi vào khoảng engine chết thì bỏ qua.
   Lần chạy khôi phục phải sao chép cả trạng thái osSim và trạng thái giao fix (`tFixGiaoCuối`, cờ hành động vị trí).
9. **Kiểm:** `expect`, `expectAfter`, `expectFallback`, `killSweep`, `expectOutcome`, `expectSummary`, `forbid`, `forbidMatch`,
   `forbidAfter`, bất biến I1–I7, I9–I12, P02 (case không có `kill` và không có `allowFallbackFirst: true`), P07, I8. Case lỗi cấu hình (khoá lạ theo must-understand,
   `params` bị từ chối, anchor chạy không xảy ra, hành động lúc engine chết, `osDismiss` không trước relaunch, `B > durationS` của
   hành động/relaunch, relaunch theo `event:*` có `B ≤ kill.t`, `policyPhaseSweep` với `samplingSparseIntervalS` không chia hết cho
   `sampleIntervalS`, lượt `killSweep` không có `alarm`) là **fail**, không phải skip.

Case `final` fail là lỗi engine **hoặc** lỗi case: báo designer, không tự sửa fixture cho xanh.
