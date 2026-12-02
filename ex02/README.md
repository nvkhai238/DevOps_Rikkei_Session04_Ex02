# Ex02 - Tối ưu hóa biến môi trường và Custom Network

## Thay đổi so với file gốc

| Vấn đề | Cách sửa |
|---|---|
| Mật khẩu DB hardcode trong `docker-compose.yml` | Đưa vào `.env`, compose dùng `${DB_USER}`, `${DB_PASS}`, `${DB_NAME}`. `.env` nằm trong [.gitignore](.gitignore), repo chỉ có [.env.example](.env.example) |
| `postgres` mở `5432:5432` ra host | Xóa `ports` của `postgres`. Chỉ `backend` publish `8080` |
| Mọi container dùng chung default bridge | Khai báo network `storex-net`, cả 2 service chỉ nằm trong network này |

Cú pháp `${DB_PASS:?set DB_PASS in .env}` làm Compose dừng ngay với thông báo rõ ràng nếu thiếu biến, thay vì chạy với mật khẩu rỗng.

File: [docker-compose.yml](docker-compose.yml)

```mermaid
flowchart LR
  H["Host"] -- "8080" --> B
  subgraph net["storex-net"]
    B["backend"] -- "postgres:5432" --> P["postgres<br/>(không publish port)"]
  end
  O["Container khác trên default bridge"] -. "bị chặn" .-> P
  H -. "5432 đóng" .-> P
  classDef g fill:#f1f5f9,stroke:#475569,color:#0f172a
  class H,B,P,O g
  style net fill:#e2e8f0,stroke:#475569,color:#0f172a
```

## Chạy

```bash
cp .env.example .env      # rồi sửa DB_PASS
docker compose up -d --build
```

## Kiểm thử ([run-demo.sh](run-demo.sh))

1. `git check-ignore -v .env` xác nhận `.env` bị git bỏ qua; trong compose không còn mật khẩu thật.
2. `docker compose ps`: `postgres` chỉ có `5432/tcp` (nội bộ), không có mapping ra host.
3. Backend log `Connected to database jdbc:postgresql://postgres:5432/storex`, health `UP`.
4. Từ host: `nc -zv 127.0.0.1 5432` bị `Connection refused`.
5. Container trên default bridge: `ping postgres` báo `bad address`, ping thẳng IP của postgres mất 100% gói.
6. Container trong `storex-net`: `ping postgres` thành công.

Backend (`storex-backend:v3`) là bản Spring Boot nhỏ build từ [backend/](backend/), đọc `DB_HOST`, `DB_NAME`, `DB_USER`, `DB_PASS`.

![evidence_02](evidence_02.png)

Môi trường chạy: Ubuntu 24.04 (container `rikkei-lab`, Docker Engine 29.1). Toàn bộ text trong [run-output.txt](run-output.txt).
