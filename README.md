# Cẩu trúc thư mục, các thành viên tự đặt tên file theo dưới đây

AXI4_Design_Project_HUST/
├── docs/                   # Tài liệu dự án
│   ├── spec/               # Chứa file AMBA AXI Spec PDF
│   ├── report/             # Source code LaTeX và bản PDF báo cáo
│   │   ├── images/         # Ảnh chụp waveform, sơ đồ cho báo cáo
│   │   └── bao_cao.pdf
│   └── presentation/       # File Slide thuyết trình (PPTX/Beamer)
│
├── rtl/                    # Toàn bộ mã nguồn Verilog/SystemVerilog
│   ├── include/            # Chứa file header (.vh) định nghĩa hằng số/interface
│   ├── master/             # Code của Người 1 & Người 2
│   │   ├── axi_master_write.v
│   │   └── axi_master_read.v
│   ├── slave/              # Code của Người 3 (Gồm cả Kênh B và Memory)
│   │   ├── axi_slave_controller.v
│   │   └── memory_model.v
│   └── top/                # Code của Người 4
│       └── axi_system_top.v
│
├── sim/                    # Môi trường mô phỏng (Simulation)
│   ├── tb/                 # Chứa các file Testbench (.sv)
│   │   ├── tb_master_lite.sv
│   │   └── tb_system_top.sv        
│   └── waves/              # Lưu các file cấu hình dạng sóng (.do/.wcfg)
│
├── build/                  # Các file tạm do phần mềm (Vivado/ModelSim) sinh ra
│                           # (Thư mục này thường để trống khi upload lên Drive/Git)
│
├── tools/                  # Các công cụ hỗ trợ nhỏ (nếu có)
├── README.md               # File hướng dẫn chạy code và giới thiệu dự án
└── .gitignore              # File để loại bỏ các file rác khi dùng Git