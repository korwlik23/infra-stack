# 21 — MinIO (v2.0) — ⚠️ เลิกแนะนำ (deprecated)

> **ไม่ควรเปิดใช้กับเครื่องใหม่** — MinIO เลิกดูแลรุ่น community แล้ว: repo `minio/minio` ถูก archive
> (เม.ย. 2026, เหลือแต่ source code) และมีรายงานว่า image `minio/minio` / `minio/mc` ถูกลบจาก Docker Hub
> (ก.ย. 2026) → `infra up storage` บนเครื่องใหม่ pull image ไม่ได้ และช่องโหว่ใหม่ไม่มี patch ให้รุ่นนี้
>
> **ใช้แทน:** Cloudflare R2 (ค่า `R2_*` ใน `.env` กลาง — docs/11) · ไฟล์ของ Laravel ที่ไม่อยากขึ้น cloud
> → `FILESYSTEM_DISK=local` + volume `<project>_storage` ที่ template ให้มาแล้ว
>
> เครื่องที่เปิด MinIO อยู่แล้วยังรันต่อได้ (image อยู่ในเครื่อง) แต่ควรย้ายไฟล์ออกไป R2 แล้วปิด:
> `infra stop storage` — volume `minio_data` ยังอยู่จนกว่าจะลบเอง
>
> stack นี้ยังเก็บไว้ให้เครื่องเดิมใช้ได้ และจะถูกเอาออกใน major version ถัดไป


🎯 S3 ของตัวเอง — ทางหนีถ้า R2 แพง หรืออยากเก็บไฟล์ไว้กับตัว

## R2 vs MinIO

| | Cloudflare R2 | MinIO (self-hosted) |
|--|---------------|---------------------|
| พื้นที่ | ไม่จำกัด ($0.015/GB) | จำกัดตามดิสก์ VPS |
| Egress | ฟรี | ผ่าน bandwidth VPS |
| ดูแล | ไม่ต้อง | ต้อง backup เอง |
| เหมาะกับ | media หนัก, public files | ไฟล์ internal, latency ต่ำ, ความเป็นส่วนตัว |

**คำแนะนำ: ใช้ R2 เป็นหลักต่อไป** — เปิด MinIO เมื่อมีเหตุ (R2 แพงขึ้น / ต้อง private จริง ๆ)

## ⚙️ วิธีทำ

```bash
# เพิ่ม MINIO_ROOT_USER / MINIO_ROOT_PASSWORD ใน .env
infra up storage
```

- Console: `https://minio.<BASE_DOMAIN>` → สร้าง bucket + access key ต่อ app
- App ชี้ endpoint `http://minio:9000` (ภายใน) หรือ `https://s3.<BASE_DOMAIN>` (ภายนอก)
- ย้ายจาก R2: แค่เปลี่ยน `AWS_ENDPOINT` + credentials — โค้ดเดิมทุกบรรทัด

## 🧪 ทดสอบ

```bash
docker exec minio mc ready local     # → healthy
```
