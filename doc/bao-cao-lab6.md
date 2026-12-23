# Lab 6 – Từ RTL đến GDSII cho bộ nhân mul16

**Huỳnh Trọng Nghĩa · MSSV 77482403493**

## Bước 1 – Tổng hợp nhanh bằng Yosys

Yosys 0.33 báo `Latch inferred for signal \\mul16.\\tong from always_comb process`. Verilator chỉ ra khối bắt đầu ở dòng 50. Dòng 51 của `rtl/mul16.sv` chỉ gán `tong` khi `mplier[0]` bằng 1. Khi bit này bằng 0, 32 bit của tổng phải giữ giá trị cũ, dẫn đến suy diễn latch.

Tôi đổi `if (mplier[0]) tong = acc + mcand;` thành `tong = acc + mcand;`. Khối tuần tự vẫn chỉ cập nhật `acc` khi bit nhân bằng 1. Vì vậy giá trị cũ của `tong` không được dùng khi bit nhân bằng 0. Cả trước và sau khi sửa, smoke test đạt 206/206 và testbench đầy đủ đạt 308/308.

