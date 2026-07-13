# 🖥️ VPS Setup — miclubpadel

Guía completa para levantar el servidor desde cero en Ubuntu (OVH).

> ⚠️ **Este repositorio es público.** Nunca escribas acá la IP real del servidor,
> el puerto SSH real, usuarios ni contraseñas. Usá los placeholders
> (`<IP_DEL_VPS>`, `<PUERTO_SSH>`, `<USUARIO>`) y guardá los valores reales en un
> gestor de contraseñas o en tu `~/.ssh/config` local.

> 💡 Preferí una versión **LTS** de Ubuntu (ej. 24.04 / 26.04): las versiones
> intermedias (como 25.04) dejan de recibir parches de seguridad a los 9 meses.

---

## 1. Conexión inicial

```bash
# Limpiar el known_hosts si el servidor cambió
ssh-keygen -R <IP_DEL_VPS>

# Primera conexión (aceptar fingerprint)
ssh <USUARIO>@<IP_DEL_VPS>
```

### Configurar acceso por clave SSH (obligatorio)

```bash
# En tu máquina local: generar clave si no tenés una
ssh-keygen -t ed25519

# Copiar la clave pública al servidor
ssh-copy-id <USUARIO>@<IP_DEL_VPS>
```

Después, deshabilitar el login por contraseña y el login de root:

```bash
sudo nano /etc/ssh/sshd_config
# PasswordAuthentication no
# PermitRootLogin no

sudo systemctl restart ssh
```

> ⚠️ Verificá que podés entrar con tu clave **antes** de cerrar la sesión actual.

---

## 2. Actualización del sistema

```bash
sudo apt update && sudo apt upgrade -y
sudo apt install -y curl git ufw fail2ban unattended-upgrades
```

Activar actualizaciones de seguridad automáticas:

```bash
sudo dpkg-reconfigure -plow unattended-upgrades
```

---

## 3. Cambiar el puerto SSH

Editar el archivo de configuración SSH:

```bash
sudo nano /etc/ssh/sshd_config
# Cambiar: #Port 22  →  Port <PUERTO_SSH>

sudo nano /lib/systemd/system/ssh.socket
# Cambiar: ListenStream=22  →  ListenStream=<PUERTO_SSH>
```

Aplicar cambios:

```bash
sudo systemctl daemon-reload
sudo systemctl restart ssh.socket
sudo systemctl restart ssh

# Verificar que el puerto está activo
sudo ss -tulpn | grep <PUERTO_SSH>
# Debe mostrar una línea con LISTEN
```

A partir de ahora conectarse con:

```bash
ssh <USUARIO>@<IP_DEL_VPS> -p <PUERTO_SSH>
```

> El puerto real conviene guardarlo en tu `~/.ssh/config` local, no en este repo.

---

## 4. Firewall (UFW)

```bash
# Política base
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Puertos necesarios
sudo ufw allow 80/tcp             # HTTP
sudo ufw allow 443/tcp            # HTTPS
sudo ufw allow <PUERTO_SSH>/tcp   # SSH personalizado

# Activar
sudo ufw enable
```

> ⚠️ **Docker ignora UFW.** Cualquier puerto publicado con `ports:` en
> `docker-compose.yml` queda abierto a internet aunque UFW lo bloquee, porque
> Docker escribe sus propias reglas de iptables. Por eso en este proyecto solo
> nginx publica puertos (80/443); Postgres y las apps quedan únicamente en la
> red interna de Docker. Nunca agregues `ports: "5432:5432"` al servicio de
> Postgres.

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

# Crear el .env de la raíz (lo lee docker-compose para Postgres)
sudo nano .env
```

Contenido del `.env` de la raíz:

```env
POSTGRES_USER=<usuario_db>
POSTGRES_PASSWORD=<contraseña_larga_y_aleatoria>
POSTGRES_DB=<nombre_db>
```

Generar una contraseña fuerte:

```bash
openssl rand -base64 32
```

> ⚠️ **Nunca subas los archivos `.env` al repositorio.** Contienen contraseñas y secrets sensibles. Las credenciales de la base de datos tampoco van hardcodeadas en `docker-compose.yml`.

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
