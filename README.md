# Cấu trúc thư mục, các thành viên tự đặt tên file theo dưới đây

```bash
AXI4_Design_Project_HUST/
├── docs/                      # Tài liệu dự án
│   ├── spec/                  # Chứa file AMBA AXI Spec PDF
│   ├── report/                # Source code LaTeX và bản PDF báo cáo
│   │   ├── images/            # Ảnh waveform, sơ đồ
│   │   └── bao_cao.pdf
│   └── presentation/          # Slide thuyết trình
├── rtl/                       # Mã nguồn Verilog/SystemVerilog
│   ├── include/               # File header (.vh)
│   ├── master/                # Người 1 & Người 2
│   │   ├── axi_master_write.v
│   │   └── axi_master_read.v
│   ├── slave/                 # Người 3
│   │   ├── axi_slave_controller.v
│   │   └── memory_model.v
│   └── top/                   # Người 4
│       └── axi_system_top.v
├── sim/                       # Môi trường mô phỏng
│   ├── tb/                    # Testbench
│   │   ├── tb_master_lite.sv
│   │   └── tb_system_top.sv
│   └── waves/                 # File waveform (.do/.wcfg)
├── build/                     # File sinh ra (ignore khi commit)
├── tools/                     # Tool hỗ trợ
├── README.md                  # Hướng dẫn project
└── .gitignore                 # Bỏ file rác
```
