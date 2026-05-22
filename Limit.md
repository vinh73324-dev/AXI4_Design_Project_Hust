# Nhóm tập trung hiện thực:
- 1 Master – 1 Slave Controller
- RAM model và FIFO peripheral
- 5 kênh AW, W, B, AR, R
- VALID/READY handshake
- INCR, WRAP, FIXED burst
- WSTRB partial write
- BRESP/RRESP
- Testbench top-level và waveform

# Nhóm chưa hiện thực:
- Multi-master / multi-slave
- AXI Interconnect hoặc Crossbar đầy đủ
- Arbitration giữa nhiều master
- Transaction ID xử lý đầy đủ
- Outstanding transaction
- Out-of-order response
- Cache controller
- QoS arbitration
- Protection/cache attribute handling đầy đủ
