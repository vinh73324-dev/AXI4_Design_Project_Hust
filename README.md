# Timescale chung: `1ns/1ps'
# Các thành viên chú ý đến thư mục rtl/include

# Cấu trúc thư mục
```
AXI4_Design_Project_HUST/
├── docs/                               # Tài liệu dự án
│   ├── report/                         # Báo cáo
│   │   ├── images/                     # Ảnh sơ đồ, waveform, bảng biểu
│   │   └── bao_cao.pdf                 # File báo cáo xuất ra
│   └── presentation/                   # Slide thuyết trình
│
├── rtl/                                # Mã nguồn RTL Verilog
│   ├── include/                        # [TV1 - Vinh] File định nghĩa dùng chung
│   │   ├── axi_defs.vh                 # DATA_WIDTH, ADDR_WIDTH, RESP, BURST...
│   │   └── axi_memory_map.vh           # RAM_BASE, RAM_END, FIFO_DATA_ADDR...
│   │
│   ├── common/                         # [TV3 - Tuấn] Module dùng chung
│   │   ├── axi_beat_counter.v          # Bộ đếm beat
│   │   ├── axi_address_generator.v     # Tạo địa chỉ FIXED/INCR/WRAP
│   │   ├── axi_wrap_boundary.v         # Tính biên WRAP burst
│   │   └── axi_wstrb_apply.v           # Xử lý WSTRB byte-enable
│   │
│   ├── master/                         # [TV2 - Trường] AXI Master
│   │   ├── axi_master_write.v          # FSM ghi: AW, W, B
│   │   ├── axi_master_read.v           # FSM đọc: AR, R
│   │   └── axi_master_ctrl.v           # Điều khiển start/done transaction
│   │
│   ├── slave/                          # [TV3 - Tuấn] AXI Slave Controller
│   │   ├── axi_slave_controller.v      # Top slave: nối write/read FSM response, memory
│   │   ├── axi_slave_write_fsm.v       # Xử lý AW, W, phát B
│   │   ├── axi_slave_read_fsm.v        # Xử lý AR, phát R
│   │   ├── axi_response_logic.v        # Sinh BRESP/RRESP
│   │   └── memory_model.v              # RAM behavioral, hỗ trợ WSTRB
│   │
│   ├── interconnect/                   # [TV1 - Vinh] Decode và định tuyến
│   │   ├── address_decoder.v           # Decode địa chỉ RAM/FIFO/invalid
│   │   ├── read_data_mux.v             # Chọn dữ liệu đọc trả về RDATA
│   │   └── write_router.v              # Định tuyến ghi vào RAM hoặc FIFO
│   │
│   ├── peripheral/                     # [TV1 - Vinh] Peripheral đơn giản
│   │   └── fifo_peripheral.v           # FIFO (thiết kê đơn giản chỉ để xem cách FIXED BURST hoạt động)
│   │
│   └── top/                            # [TV1 - Vinh] Tích hợp hệ thống
│       └── axi_system_top.v            # Nối master, slave, RAM, FIFO, interconnect
│
├── sim/                                # [TV4 - An] Môi trường mô phỏng rút gọn
│   ├── tb/
│   │   └── tb_system_top.v            # Testbench duy nhất cho toàn hệ thống
│   │
│   ├── scripts/
│   │   ├── compile.do                  # Compile RTL + testbench
│   │   ├── run.do                      # Chạy mô phỏng
│   │   └── wave.do                     # Add wave signal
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
├── README.md                           # Hướng dẫn project
└── .gitignore                          # Bỏ qua file build, waveform lớn, file rác
```
