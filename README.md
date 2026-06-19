# Cấu trúc thư mục
```
AXI4_Design_Project_HUST/
├── docs/                               # Tài liệu dự án và sơ đồ bổ trợ
│   ├── Read datapath.pdf               # Sơ đồ khối đường truyền dữ liệu đọc (Read Datapath)
│   ├── Write datapath.pdf              # Sơ đồ khối đường truyền dữ liệu ghi (Write Datapath)
│   ├── BaoCaoCK_Nhom2.pdf              # File báo cáo cuối kỳ chính thức (PDF)
│   ├── Slide_Nhom2.pdf                 # Slide thuyết trình cuối kỳ (PDF)
│   └── Appendix.pdf                    # Tài liệu phụ lục đính kèm
│
├── rtl/                                # Mã nguồn RTL Verilog
│   ├── include/                        # File định nghĩa dùng chung
│   │   ├── axi_defs.vh                 # DATA_WIDTH, ADDR_WIDTH, RESP, BURST...
│   │   └── axi_memory_map.vh           # RAM_BASE, RAM_END, FIFO_DATA_ADDR...
│   │
│   ├── common/                         # [TV3 - Tuấn] Module dùng chung
│   │   ├── axi_address_generator.v     # Tạo địa chỉ FIXED/INCR/WRAP
│   │   ├── axi_beat_counter.v          # Bộ đếm beat
│   │   ├── axi_wrap_boundary.v         # Tính biên WRAP burst
│   │   └── axi_wstrb_apply.v           # Xử lý WSTRB byte-enable
│   │
│   ├── master/                         # [TV2 - Trường] AXI Master
│   │   ├── axi_master_ctrl.v           # Điều khiển start/done transaction
│   │   ├── axi_master_read.v           # FSM đọc: AR, R
│   │   └── axi_master_write.v          # FSM ghi: AW, W, B
│   │
│   ├── slave/                          # [TV3 - Tuấn] AXI Slave Controller
│   │   ├── axi_response_logic.v        # Sinh BRESP/RRESP
│   │   ├── axi_slave_controller.v      # Top slave: nối write/read FSM response, memory
│   │   ├── axi_slave_read_fsm.v        # Xử lý AR, phát R
│   │   ├── axi_slave_write_fsm.v       # Xử lý AW, W, phát B
│   │   └── memory_model.v              # RAM behavioral, hỗ trợ WSTRB
│   │
│   ├── interconnect/                   # [TV1 - Vinh] Decode và định tuyến
│   │   ├── address_decoder.v           # Decode địa chỉ RAM/FIFO/invalid
│   │   ├── read_data_mux.v             # Chọn dữ liệu đọc trả về RDATA
│   │   └── write_router.v              # Định tuyến ghi vào RAM hoặc FIFO
│   │
│   ├── peripheral/                     # [TV1 - Vinh] Peripheral đơn giản
│   │   └── fifo_peripheral.v           # FIFO (thiết kế đơn giản chỉ để xem cách FIXED BURST hoạt động)
│   │
│   └── top/                            # [TV1 - Vinh] Tích hợp hệ thống
│       └── axi_system_top.v            # Nối master, slave, RAM, FIFO, interconnect
│
├── sim/                                # [TV4 - An] Môi trường mô phỏng rút gọn
│   ├── tb/
│   │   └── tb_system_top.v            # Testbench duy nhất cho toàn hệ thống
│   │
│   ├── scripts/
│   │   ├── compile.tcl                 # Script dịch RTL + testbench bằng Vivado
│   │   ├── run.tcl                     # Script chạy mô phỏng bằng Vivado xsim
│   │   └── wave.tcl                    # Cấu hình sóng waveform cho Vivado xsim
│   │
│   └── waves/                          # Lưu waveform/screenshot
│       ├── write_read_verify/
│       ├── incr_burst/
│       ├── wrap_burst/
│       ├── fixed_fifo/
│       ├── wstrb_partial/
│       └── invalid_addr/
│
├── build/                              # File sinh ra khi compile/simulate
├── .gitignore                          # Bỏ qua file build, waveform lớn, file rác
├── Limit.md                            # Mô tả giới hạn và quy chuẩn của thiết kế
└── README.md                           # Hướng dẫn project và cấu trúc thư mục
```

## Hướng dẫn chạy mô phỏng bằng Vivado

Toàn bộ các file script chạy tự động (`.tcl`) đều sử dụng đường dẫn tương đối, do đó bạn bắt buộc phải thực hiện các lệnh từ **thư mục gốc (`AXI4_Design_Project_Hust`)** của dự án.

### 1. Cấu hình môi trường (Nếu cần)
Để chạy được các lệnh của Vivado trực tiếp từ Terminal hoặc Command Prompt, thư mục `bin` của Vivado (ví dụ: `C:\Vivado\2025.2\Vivado\bin`) phải được thêm vào biến môi trường `PATH`. 
Nếu chưa cấu hình vĩnh viễn, bạn có thể chạy lệnh cấu hình nhanh cho phiên làm việc hiện tại:

- **Windows Command Prompt (CMD):**
  ```cmd
  set PATH=C:\Vivado\2025.2\Vivado\bin;%PATH%
  ```
- **Windows PowerShell:**
  ```powershell
  $env:Path = "C:\Vivado\2025.2\Vivado\bin;" + $env:Path
  ```
- **Linux / macOS:**
  ```bash
  export PATH=/tools/Xilinx/Vivado/2025.2/Vivado/bin:$PATH
  ```

### 2. Thực thi chạy mô phỏng
Từ thư mục gốc của dự án, bạn có thể chọn một trong hai lựa chọn chạy sau:

#### Lựa chọn 1: Chỉ chạy Biên dịch và Liên kết (Compile-only)
Dùng để kiểm tra lỗi cú pháp và liên kết phần cứng mà không chạy mô phỏng. Khi thành công, terminal sẽ in ra `INFO: Elaboration complete.`.

- **Linux / macOS / Windows PowerShell (dùng `\`):**
  ```bash
  vivado -mode batch \
         -source sim/scripts/compile.tcl \
         -log build/compile.log
  ```
- **Windows Command Prompt - CMD (dùng `^`):**
  ```cmd
  vivado -mode batch ^
         -source sim/scripts/compile.tcl ^
         -log build/compile.log
  ```

#### Lựa chọn 2: Chạy mô phỏng toàn bộ (Full Simulation)
Dịch mã nguồn, chạy testbench toàn bộ kịch bản, xuất báo cáo kết quả và sinh dữ liệu dạng sóng. Khi thành công, terminal sẽ in ra `Simulation complete!`.

- **Linux / macOS / Windows PowerShell (dùng `\`):**
  ```bash
  vivado -mode batch \
         -source sim/scripts/run.tcl \
         -log build/vivado.log \
         -journal build/vivado.jou
  ```
- **Windows Command Prompt - CMD (dùng `^`):**
  ```cmd
  vivado -mode batch ^
         -source sim/scripts/run.tcl ^
         -log build/vivado.log ^
         -journal build/vivado.jou
  ```

### 3. Xem kết quả dạng sóng (Waveform GUI)
Sau khi chạy Lựa chọn 2 thành công, chạy lệnh sau để mở giao diện GUI của Vivado và xem dạng sóng trực quan:
```bash
vivado -mode gui -wdb build/tb_system_top.wdb
```

### 4. Quy trình chạy lại sau khi sửa đổi mã nguồn (RTL/Testbench)
Khi bạn chỉnh sửa mã nguồn RTL trong `rtl/` hoặc file testbench `sim/tb/tb_system_top.v`:
- **Nếu chạy tự động:** Chạy lại lệnh ở **Lựa chọn 2**.
- **Nếu chạy từng bước (tiết kiệm thời gian debug):**
  1. Biên dịch lại thiết kế:
     ```bash
     vivado -mode batch -source sim/scripts/compile.tcl
     ```
  2. Mô phỏng lại để cập nhật waveform:
     ```bash
     xsim tb_system_top_sim -R -wdb build/tb_system_top.wdb
     ```
- **Nếu đang mở GUI:** Không cần tắt đi mở lại. Hãy nhấn nút **Relaunch Simulation** (hoặc gõ `relaunch` trong Tcl Console của Vivado) để tự động biên dịch và nạp lại dạng sóng mới nhất.
