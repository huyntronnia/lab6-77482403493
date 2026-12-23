# Lab 6 – Từ RTL đến GDSII cho bộ nhân mul16

**Huỳnh Trọng Nghĩa · MSSV 77482403493**

## Bước 1 – Tổng hợp nhanh bằng Yosys

Yosys 0.33 báo `Latch inferred for signal \mul16.\tong from always_comb process`. Verilator chỉ ra khối bắt đầu ở dòng 50. Dòng 51 của `rtl/mul16.sv` chỉ gán `tong` khi `mplier[0]` bằng 1. Khi bit này bằng 0, 32 bit của tổng phải giữ giá trị cũ, dẫn đến suy diễn latch.

Tôi đổi `if (mplier[0]) tong = acc + mcand;` thành `tong = acc + mcand;`. Khối tuần tự vẫn chỉ cập nhật `acc` khi bit nhân bằng 1. Vì vậy giá trị cũ của `tong` không được dùng khi bit nhân bằng 0. Cả trước và sau khi sửa, smoke test đạt 206/206 và testbench đầy đủ đạt 308/308.

Sau khi sửa, Verilator không còn cảnh báo. Yosys tổng hợp được **364 cell, 87 flip-flop và 0 latch**. Datapath có 32 + 32 + 16 + 4 = 84 bit cho acc, mcand, mplier và cnt. FSM khai báo 2 bit nên RTL có 86 bit thanh ghi. Nhật ký Yosys ghi `mapping auto encoding to one-hot` cho 3 trạng thái. Do đó phần cứng dùng 84 + 3 = 87 flip-flop, khớp tổng 30 DFFE + 3 DFF + 2 SDFFCE + 52 SDFFE.

## Bước 2 – Cấu hình

OpenLane 2.3.10 đọc `rtl/mul16.sv` với module đỉnh `mul16`, cổng clock `clk` và chu kỳ 20 ns (50 MHz). Thiết kế dùng PDK sky130A, thư viện sky130_fd_sc_hd. Chu kỳ này là ràng buộc tổng hợp và phân tích timing. Clock 10 ns trong testbench chỉ dùng để mô phỏng chức năng.

## Bước 3 – Chạy OpenLane

Lần chạy `RUN_2026-12-23_14-22-14` hoàn tất 78/78 bước trong 96 giây (1,60 phút, gồm khởi động container). OpenLane báo `Flow complete.` và trả mã 0. Dòng cuối của phần cảnh báo là `documentation for 'VSRC_LOC_FILES'.` Do chưa đặt vị trí nguồn ngoài, kết quả sụt áp IR chỉ có giá trị tham khảo.

## Bước 4 – Tổng hợp và timing ở 20 ns

| Chỉ số | Kết quả |
|---|---:|
| Số cell theo design__instance__count | 735 |
| Diện tích cell | 5.793,06 µm² |
| Diện tích die | 14.202,6 µm² |
| Setup worst slack | +13,2830 ns |
| Hold worst slack | +0,1033 ns |
| Số vi phạm setup / hold | 0 / 0 |

Netlist cuối có 87 cell `sky130_fd_sc_hd__dfxtp_1`, khớp với Yosys. Tổng số cell thay đổi do ánh xạ sang thư viện SKY130 và chèn thêm bộ đệm khi đặt, đi dây và sửa timing.

Trong 9 góc STA sau đi dây, setup có biên nhỏ nhất tại `max_ss_100C_1v60`, còn hold thấp nhất tại `min_ff_n40C_1v95`. Cả hai biên đều dương. Theo cách ước lượng của đề, Tmin ≈ 20 − 13,283 = 6,717 ns và fmax ≈ 1000 / 6,717 = **148,88 MHz**. Cần chạy lại để xác nhận nếu dùng tần số này.

## Bước 5 – Layout

DEF dùng 1.000 đơn vị cho 1 µm. Khung die từ (0, 0) đến (113935, 124655) có kích thước **113,935 × 124,655 µm**. Diện tích tính được 14.202,567425 µm², khớp với metrics sau làm tròn.

![Các lớp liên kết của mul16 ở chu kỳ 20 ns](layout.png)

Ảnh KLayout từ GDSII ở 20 ns. Li1 màu xám, met1 xanh lam, met2 vàng, met3 xanh lục, met4 đỏ.

- DEF có 72 chân kể cả nguồn. Các chân clk, rst và a[0] nằm bên trái trên met3. Chân p[0] ở cạnh trên, thuộc lớp met2.
- 37 hàng cell chạy ngang, cách nhau 2,72 µm. KLayout đếm được 87 flip-flop loại dfxtp_1. CTS tạo 9 bộ đệm để phân phối clock cho 87 điểm nhận.
- VPWR và VGND chạy dọc các hàng trên met1, nối với các dải nguồn đứng trên met4.
- Li1 nối cục bộ. Ở cấp đỉnh, met1 và met3 chủ yếu chạy ngang, met2 chủ yếu chạy dọc. Không thấy đường met5 trên lớp vẽ 72/20.

## Bước 6 – DRC, LVS và antenna

| Kiểm tra | Kết quả |
|---|---|
| Router / Magic / KLayout DRC | 0 / 0 / 0 lỗi |
| Netgen LVS | Circuits match uniquely. |
| Thiết bị sau khi Netgen gộp song song | Layout 607, netlist 607 |
| Số net | Layout 637, netlist 637 |
| Antenna | 0 net và 0 chân vi phạm |

DRC xác nhận hình học thỏa các luật đã kiểm tra. LVS xác nhận mạch trích xuất khớp với netlist. Số thiết bị trong báo cáo LVS là số sau khi gộp nên không dùng để thay thế số cell ở bước 4.

## Bước 7 – Thử rút ngắn chu kỳ

Từ kết quả bước 4, tôi chọn ⌊6,717 / 2⌋ = **3 ns**. Lần chạy `RUN_2026-12-23_14-25-14` kéo dài 116 giây và trả mã 2 vì `Checker.SetupViolations` phát hiện vi phạm setup.

| Chỉ số sau đi dây | 20 ns | 3 ns |
|---|---:|---:|
| Số cell | 735 | 840 |
| Diện tích cell (µm²) | 5.793,06 | 7.100,56 |
| Setup worst slack (ns) | +13,2830 | −2,7164 |
| Số vi phạm setup trên 9 góc | 0 | 256 |
| Góc setup xấu nhất | max_ss_100C_1v60 | max_ss_100C_1v60 |
| Hold worst slack (ns) | +0,1033 | +0,1022 |
| Số vi phạm hold | 0 | 0 |

Ở 3 ns, ba góc chậm có 84 + 80 + 84 = 248 vi phạm, ba góc điển hình có 3 + 2 + 3 = 8, còn ba góc nhanh đều đạt. Tổng 256 là số lượt vi phạm cộng qua các góc, một điểm nhận có thể được đếm nhiều lần. Công cụ dùng thêm 105 cell (+14,29%) và 1.307,50 µm² (+22,57%) nhưng vẫn thiếu 2,7164 ns trên đường xấu nhất. Bản nộp giữ chu kỳ 20 ns.

### Đối chiếu kết quả

- Lấy timing từ dòng Overall trong `54-openroad-stapostpnr/summary.rpt`. Lần chạy 3 ns không tạo `final/metrics.csv`, nên tôi so sánh cùng chỉ số ở `54-openroad-stapostpnr/state_out.json` và kiểm tra lại tại `74-misc-reportmanufacturability/state_out.json`. Các giá trị trùng nhau.
- Ở 20 ns, 441 cảnh báo `TIMESCALEMOD` của bước lint trong OpenLane thuộc tệp mô hình thư viện `.bb.v` thiếu chỉ thị timescale. Không còn cảnh báo latch trong RTL. Flow dùng SDC mặc định vì cấu hình của bài chỉ có bốn biến.
- Để chạy lại, dùng `make lint`, `make synth`, `make sim`, `make sim TB_TOP=tb_mul16`, rồi `python3 -m openlane --dockerized config.json` trong thư mục gốc repo. Kết quả GDSII nằm tại `runs/RUN_…/final/gds/mul16.gds` của lần chạy đạt 20 ns.
