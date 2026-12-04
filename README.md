# 🔐 Secure Access & Auth

[← Back to Area57 Homelab](https://github.com/Paul-Kurenkov/area57-homelab)

Обеспечение безопасного доступа к узлам лаборатории **Area57** с использованием SSH-сертификатов (вместо обычных ключей), двухфакторной аутентификации (2FA) и TLS-сертификатов для шифрования трафика.

## 🏗️ Архитектура

В основе безопасности лежит центр сертификации (CA), который развернут на узле **london** (`192.168.15.220`). Он выдает SSH-сертификаты для пользователей и TLS-сертификаты для веб-сервисов.

| Компонент | Узел | Назначение |
| :--- | :--- | :--- |
| **SSH CA** | london | Подпись пользовательских SSH-ключей |
| **TLS CA** | london | Выпуск сертификатов для Nginx и Rsyslog |
| **2FA (Google Authenticator)** | Все узлы | Дополнительная защита при входе по SSH |

## 🚀 Развертывание

### 1. Настройка SSH CA (на london)

Создаем ключи центра сертификации:

```bash
sudo mkdir -p /root/ssh-ca
sudo chmod 700 /root/ssh-ca
sudo ssh-keygen -t ed25519 -f /root/ssh-ca/user_ca -C "SSH User CA"
```
Копируем публичный ключ CA на все целевые узлы (например, на tokyo):

```bash
sudo scp /root/ssh-ca/user_ca.pub astra@192.168.15.222:/tmp/user_ca.pub
```

На целевых узлах устанавливаем ключ CA и настраиваем sshd_config:

```bash
sudo install -o root -g root -m 644 /tmp/user_ca.pub /etc/ssh/user_ca.pub
rm /tmp/user_ca.pub
```

В файле /etc/ssh/sshd_config добавляем:

```text

TrustedUserCAKeys /etc/ssh/user_ca.pub
PubkeyAuthentication yes
```

Перезапускаем SSH:

```bash
sudo sshd -t
sudo systemctl reload ssh
```


### 2. Выпуск SSH-сертификата для пользователя

На london (где находится CA):

```bash
sudo ssh-keygen -s /root/ssh-ca/user_ca \
  -I "user-key-2026" \
  -n user,astra \
  -V +52w \
  -z 20260001 \
  /tmp/user_key.pub
```

    -I — идентификатор сертификата.

    -n — список пользователей, которым разрешен вход.

    -V +52w — срок действия (52 недели).


### 3. Настройка 2FA (Google Authenticator)

На узле, куда мы будем заходить (например, tokyo):
```bash
sudo apt install -y libpam-google-authenticator
```
Настраиваем PAM (файл /etc/pam.d/sshd). Добавляем строку:

```text
auth required pam_google_authenticator.so
```

В файле /etc/ssh/sshd_config включаем:
```text
UsePAM yes
KbdInteractiveAuthentication yes
AuthenticationMethods publickey,keyboard-interactive:pam
```

Перезапускаем SSH:
```bash
sudo systemctl reload ssh
```

Теперь при входе нужно будет ввести код из приложения.


### 4. Настройка TLS-сертификатов (для Nginx)

Генерируем самоподписанный сертификат для сайта site1.example.com:
```bash
sudo mkdir -p /etc/ssl/site1
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/site1/site1.key \
  -out /etc/ssl/site1/site1.crt \
  -subj "/C=RU/ST=Москва/L=Москва/O=Area57/CN=site1.example.com"
```

Настраиваем Nginx для работы по HTTPS (файл /etc/nginx/sites-available/site1-ssl):

```nginx

server {
    listen 443 ssl;
    server_name site1.example.com;

    root /var/www/site1;
    index index.html index.php;

    ssl_certificate /etc/ssl/site1/site1.crt;
    ssl_certificate_key /etc/ssl/site1/site1.key;

    ssl_protocols TLSv1.2 TLSv1.3;
    # ... остальные настройки
}
```

## 🔧 Troubleshooting
Ошибка "Permission denied (publickey)"

Если SSH не пускает, проверь:

    Сертификат подписан тем же CA, который указан в TrustedUserCAKeys.

    В сертификате указан правильный пользователь (флаг -n).

    Сертификат не истек.

2FA не запрашивается

Убедись, что в sshd_config стоит KbdInteractiveAuthentication yes и AuthenticationMethods publickey,keyboard-interactive:pam. Также проверь, что в /etc/pam.d/sshd есть строка с pam_google_authenticator.so.
📁 Структура репозитория

```text

├── README.md
├── ssh_ca/
│   ├── sshd_config.example
│   └── pam_sshd.example
├── tls_certs/
│   └── openssl.cnf
└── scripts/
    └── generate_cert.sh
```

## 📄 Лицензия

MIT
