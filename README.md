# Bộ nhân mul16 – Lab 6 – Huỳnh Trọng Nghĩa, 77482403493

Repo `lab6-77482403493`: Lab 6 (tổng hợp, place and route, DRC/LVS bằng OpenLane 2 + SKY130), độc lập với các lab trước. Đặc tả: `doc/dac-ta.md`.

| Thư mục / file | Nội dung |
|---|---|
| `rtl/mul16.sv` | mul16 của giảng viên |
| `tb/` | smoke test và testbench đầy đủ `tb_mul16` |
| `sw/model/` | mô hình Python của thuật toán (`make trace`) |
| `doc/dac-ta.md` | đặc tả mul16 |
| `doc/bao-cao-lab6.md` | báo cáo Lab 6 (điền dần) |
| `config.json` | cấu hình OpenLane 2 (viết ở bước 2) |
| `runs/` | kết quả OpenLane (không commit) |

Cách chạy: `make` để xem danh sách lệnh.
