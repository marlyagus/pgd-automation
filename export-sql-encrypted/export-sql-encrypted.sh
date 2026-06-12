#!/bin/bash
set -euo pipefail

# Konfigurasi umum
BUCKET="pgd-cloudsql-backup-enc"
PROJECT="pgd-prd-pasti-pds2"
DATE=$(date +"%Y-%m-%d_%H-%M-%S")

# KMS Key untuk enkripsi DEK (gunakan resource full path)
KMS_KEY="projects/pgd-prd-shr-svc-d5aed4a5/locations/asia-southeast2/keyRings/pgd-prd-encrypt-gcs-pds2/cryptoKeys/pgd-prd-gcs-export-key"

# Daftar target (instance:database)
TARGETS=(
  "audit-pds2:audit_db"
  "customer-pds2-2:customer_db"
  "misc-pds2:content_db"
  "misc-pds2:marketing_db"
  "misc-pds2:parameter_db"
  "misc-pds2:portal_db"
  "notification-pds2-2:notification_db"
  "transaction-pds2:transaction_db"
)

for target in "${TARGETS[@]}"; do
  INSTANCE="${target%%:*}"
  DATABASE="${target##*:}"
  BASENAME="${DATABASE}-backup-${DATE}.sql"
  
  LOCALFILE="/tmp/$BASENAME"
  ENCRYPTEDFILE="/tmp/$BASENAME.enc"
  DEK_FILE="/tmp/$BASENAME.dek"
  DEK_ENC_FILE="/tmp/$BASENAME.dek.enc"

  echo "=== Exporting ${INSTANCE}/${DATABASE} → ${BUCKET}/${INSTANCE}/sql & dek ==="

  # 1. Export SQL langsung ke GCS sementara (akar bucket)
  gcloud sql export sql $INSTANCE gs://${BUCKET}/${INSTANCE}/${BASENAME} \
    --database=$DATABASE \
    --project=$PROJECT

  # 2. Download file ke lokal
  gsutil cp gs://${BUCKET}/${INSTANCE}/${BASENAME} $LOCALFILE

  # 3. Generate random 256-bit key (DEK)
  openssl rand -out "$DEK_FILE" 32

  # 4. Encrypt data dengan DEK (AES-256-CBC)
  openssl enc -aes-256-cbc -pbkdf2 -in "$LOCALFILE" -out "$ENCRYPTEDFILE" -pass file:"$DEK_FILE"

  # 5. Encrypt DEK dengan Cloud KMS
  gcloud kms encrypt \
    --key="$KMS_KEY" \
    --plaintext-file="$DEK_FILE" \
    --ciphertext-file="$DEK_ENC_FILE"

  # 6. Upload hasil ke folder sesuai struktur
  gsutil cp "$ENCRYPTEDFILE" gs://${BUCKET}/${INSTANCE}/sql/
  gsutil cp "$DEK_ENC_FILE" gs://${BUCKET}/${INSTANCE}/dek/

  # 7. Hapus file sementara & SQL plaintext
  gsutil rm gs://${BUCKET}/${INSTANCE}/${BASENAME}
  rm -f "$LOCALFILE" "$ENCRYPTEDFILE" "$DEK_FILE" "$DEK_ENC_FILE"

  echo "🔐 Selesai → ${INSTANCE}/sql/${BASENAME}.enc + ${INSTANCE}/dek/${BASENAME}.dek.enc"
done

echo "🎉 Semua export + envelope encrypt selesai!"