# Timescale chung: `1ns/1ps'
# Các thành viên chú ý đến thư mục rtl/include

# Cấu trúc thư mục
```
AXI4_Design_Project_HUST/
├── docs/                               # Tài liệu dự án
│   ├── presentation/                   # Slide thuyết trình
│   ├── report/                         # Báo cáo
│   │   ├── images/                     # Ảnh sơ đồ, waveform, bảng biểu
│   │   │   ├── Read datapath.pdf       # Sơ đồ khối đường truyền dữ liệu đọc (Read Datapath)
│   │   │   └── Write datapath.pdf      # Sơ đồ khối đường truyền dữ liệu ghi (Write Datapath)
│   │   └── bao_cao.pdf                 # File báo cáo xuất ra
│   └── spec/                           # Tài liệu đặc tả kỹ thuật (Specification)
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

Chạy các lệnh sau từ **thư mục gốc (project root)** để biên dịch và mô phỏng. Toàn bộ file rác và log sẽ tự động được gom vào thư mục `build/`.

### 1. Biên dịch và Chạy mô phỏng (Batch Mode)
Chạy toàn bộ luồng mô phỏng (xvlog -> xelab -> xsim) và xuất kết quả:
```bash
vivado -mode batch -source sim/scripts/run.tcl -log build/vivado.log -journal build/vivado.jou
```
### 2. Xem dạng sóng (Waveform GUI)
Mở giao diện đồ họa Vivado để xem dạng sóng đã lưu sau khi chạy mô phỏng:
```bash
vivado -mode gui -wdb build/tb_system_top.wdb
```
