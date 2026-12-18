# GEAR_CAlling · Bàn giao ngày 18/12/2026

**Việc tiếp theo** · Mở [kế hoạch tuần](handoff/CHECKLIST.md) và [DB-17](handoff/DB-17.md). Mốc 17.8.1 đã hoàn tất. Bắt đầu 17.8.2 bằng [từ điển CAT-02](handoff/SHOP-03.md) cho CPU, bo mạch và RAM trước khi viết SP02.

**MySQL** · Dev có 42 bảng, 18 view, 66 CHECK đang bật, SP01 khớp bản sao đã kiểm tra và 0 trigger. Mô hình EER Full v0.7 có 7 sơ đồ. [DDL trong Git](database/README.md) vẫn là thiết kế 37 bảng. Xem [trạng thái và phạm vi kiểm tra](database/docs/DATABASE_STATUS.md) trước khi thay đổi SQL.

**Tài liệu** · PCB-002, ROM-008 và GAM-006 đã vào develop qua PR #4–6. [PR #7](https://github.com/GearCalling-Team/GEAR_CAlling/pull/7) đã tích hợp [bản rà 01–09](handoff/SYNC-01-09.md) tại `f318a4b`. Còn đối chiếu Master v0.6 với tài liệu Git. Xem [quyết định](DECISIONS.md) và [hợp đồng kho còn mở](handoff/OPS-005.md).

**Phạm vi** · Chỉ cập nhật tài liệu. Chưa triển khai migration, trigger hay SP02. Chưa chạy kiểm thử nghiệp vụ trên dữ liệu mẫu.
