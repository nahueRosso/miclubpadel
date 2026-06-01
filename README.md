# 🖥️ VPS Setup — miclubpadel

Guía completa para levantar el servidor desde cero en Ubuntu 25.04 (OVH).

---

## 1. Conexión inicial

```bash
# Limpiar el known_hosts si el servidor cambió
ssh-keygen -R 192.99.166.20

# Primera conexión (aceptar fingerprint y poner contraseña)
ssh ubuntu@192.99.166.20
```

---

## 2. Actualización del sistema

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y curl git ufw fail2ban
```

---

## 3. Cambiar el puerto SSH

Editar el archivo de configuración SSH:

```bash
sudo nano /etc/ssh/sshd_config
# Cambiar: #Port 22  →  Port 22345

sudo nano /lib/systemd/system/ssh.socket
# Cambiar: ListenStream=22  →  ListenStream=22345
```

Aplicar cambios:

```bash
sudo systemctl daemon-reload
sudo systemctl restart ssh.socket
sudo systemctl restart ssh

# Verificar que el puerto está activo
sudo ss -tulpn | grep 22345
# Debe mostrar una línea con LISTEN
```

A partir de ahora conectarse con:

```bash
ssh ubuntu@192.99.166.20 -p 22345
```

---

## 4. Firewall (UFW)

```bash
# Política base
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Puertos necesarios
sudo ufw allow 80/tcp      # HTTP
sudo ufw allow 443/tcp     # HTTPS
sudo ufw allow 22345/tcp   # SSH personalizado

# Activar
sudo ufw enable
```

---

## 5. Fail2Ban (protección contra ataques)

```bash
sudo systemctl enable fail2ban --now
```

---

## 6. Docker

```bash
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
```

---

## 7. Certificados SSL (Certbot)

```bash
sudo apt install -y certbot

sudo certbot certonly --standalone \
  -d api.miclubpadel.com \
  -d admin.miclubpadel.com \
  -d superadmin.miclubpadel.com \
  -d miclubpadel.com \
  -d www.miclubpadel.com
```

---

## 8. Swap (memoria de intercambio)

Útil si el servidor tiene poca RAM.

```bash
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

---

## 9. Clonar repositorios

```bash
mkdir miclubpadel && cd miclubpadel

git clone https://github.com/nahueRosso/backend-paddle.git api
git clone https://github.com/nahueRosso/frontend-paddle-public.git web
git clone https://github.com/nahueRosso/frontend-paddle-admin.git admin
git clone https://github.com/nahueRosso/frontend-paddle-superadmin.git superadmin
```

---

## 10. Configurar el proyecto

```bash
# Crear archivo docker-compose.yml en la raíz
sudo nano docker-compose.yml

# Crear configuración de Nginx
mkdir nginx && cd nginx
sudo nano default.conf
cd ..

# Crear variables de entorno para cada servicio
sudo nano api/.env
sudo nano web/.env
sudo nano admin/.env
sudo nano superadmin/.env
```

> ⚠️ **Nunca subas los archivos `.env` al repositorio.** Contienen contraseñas y secrets sensibles.

Levantar los contenedores:

```bash
sudo docker compose up -d
```

---

## 11. Monitoreo con Netdata

```bash
rm -f /tmp/netdata-kickstart.sh
wget -O /tmp/netdata-kickstart.sh https://get.netdata.cloud/kickstart.sh
sudo sh /tmp/netdata-kickstart.sh

# Si falla, usar instalación estática
sudo sh /tmp/netdata-kickstart.sh --static-only
```

Dashboard: [app.netdata.cloud](https://app.netdata.cloud)

---

## Estructura del proyecto

```
miclubpadel/
├── api/                  # Backend (Node/Express u otro)
├── web/                  # Frontend público
├── admin/                # Panel de administración
├── superadmin/           # Panel superadmin
├── nginx/
│   └── default.conf      # Configuración del reverse proxy
└── docker-compose.yml    # Orquestación de contenedores
```

---

## .gitignore recomendado

```gitignore
**/.env
**/node_modules/
**/dist/
**/*.log
**/data/
```
