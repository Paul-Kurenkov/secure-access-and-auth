#!/bin/bash

# Скрипт для выпуска SSH-сертификата
# Использование: ./generate_cert.sh <путь_к_публичному_ключу> <имя_пользователя>

if [ "$#" -ne 2 ]; then
    echo "Использование: $0 <путь_к_публичному_ключу> <имя_пользователя>"
    exit 1
fi

PUB_KEY_PATH=$1
USERNAME=$2
CA_KEY="/root/ssh-ca/user_ca"
CERT_ID="user-key-$(date +%Y%m%d)"
VALIDITY="+52w"

echo "Выпускаем сертификат для $USERNAME на основе $PUB_KEY_PATH..."

sudo ssh-keygen -s "$CA_KEY" \
  -I "$CERT_ID" \
  -n "$USERNAME" \
  -V "$VALIDITY" \
  -z "$(date +%Y%m%d%H%M)" \
  "$PUB_KEY_PATH"

echo "Готово! Сертификат: ${PUB_KEY_PATH}-cert.pub"
