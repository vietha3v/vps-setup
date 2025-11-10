# 🔧 VPS Setup - Universal Script

## 📋 Mục đích

Dùng để setup **BẤT KỲ VPS** nào với full stack:
- Docker
- Node.js 24
- PostgreSQL 18
- Redis
- Nginx
- SSL (Certbot)
- **+ Security hardening (Fail2ban, DDoS protection, SSH hardening)**

**Setup 1 lần → Deploy nhiều projects!**

## 📚 Files trong project

- **[setup-vps-general.sh](setup-vps-general.sh)** - Script setup VPS (chạy file này)
- **[vps-config.env](vps-config.env)** - Config file (có thể tùy chỉnh)
- **[README.md](README.md)** - Hướng dẫn setup và overview (file này)
- **[CHEATSHEET.md](CHEATSHEET.md)** - ⚡ **Commands chi tiết (XEM ĐÂY!)**

---

## 🚀 Cách sử dụng

```bash
cd /home/vieha/Projects/vps-setup
./setup-vps-general.sh
```

**Script sẽ hỏi:**
- VPS IP
- Username (default: root)
- Password
- Disable password authentication? (recommended: yes)
- Enable PostgreSQL remote access? (optional)

---

## 📦 Software sẽ được cài

| Software | Version | Purpose |
|----------|---------|---------|
| Docker | Latest | Container runtime |
| Docker Compose | Latest | Multi-container apps |
| Node.js | 24 | JavaScript runtime |
| npm/yarn/pnpm/pm2 | Latest | Package managers |
| PostgreSQL | 18 | Database |
| Redis | Latest | Caching |
| Nginx | Latest | Reverse proxy |
| Certbot | Latest | SSL certificates |
| UFW | - | Firewall |
| Fail2ban | Latest | Brute force protection |
| unattended-upgrades | - | Auto security updates |
| htop/iotop/ncdu | - | Monitoring |

---

## 🔑 SSH Key & Login

Script tạo: `~/.ssh/id_ed25519`

**Dùng chung cho TẤT CẢ VPS và projects!**

### Cách login sau khi setup:

**Rất đơn giản - chỉ cần:**
```bash
ssh root@your_vps_ip
```

**Không cần password!** SSH key tự động được sử dụng.

Hoặc nếu muốn rõ ràng:
```bash
ssh -i ~/.ssh/id_ed25519 root@your_vps_ip
```

**Lưu ý:** Nếu chọn disable password authentication, bạn CHỈ có thể login bằng SSH key này. Giữ file `~/.ssh/id_ed25519` cẩn thận!

---

## 🐘 PostgreSQL Remote Access

Script sẽ hỏi có muốn **enable remote access** cho PostgreSQL không.

### Nếu chọn YES (y):

**Script sẽ tự động:**
1. Tạo random password mạnh cho user `postgres`
2. Cấu hình PostgreSQL listen trên tất cả interfaces (0.0.0.0)
3. Cho phép remote connections với password authentication (scram-sha-256)
4. Lưu credentials vào `/root/.pgpass` trên VPS

**Lấy thông tin đăng nhập:**
```bash
ssh root@your_vps_ip
cat /root/.pgpass
```

**Kết nối từ máy local:**
```bash
psql -h your_vps_ip -U postgres -d postgres
# Hoặc dùng connection string:
postgresql://postgres:PASSWORD@your_vps_ip:5432/postgres
```

### Nếu chọn NO (n):

PostgreSQL chỉ listen trên **localhost** - an toàn hơn cho production.

Kết nối qua SSH tunnel:
```bash
ssh -L 5432:localhost:5432 root@your_vps_ip
# Sau đó connect qua localhost:5432
```

### ⚠️ Lưu ý bảo mật:

- Firewall đã mở port 5432 (cần thiết cho remote access)
- Remote access dùng **password authentication** - đảm bảo password mạnh
- Nếu không cần remote access, chọn NO và dùng SSH tunnel

---

## 🔥 Firewall Ports

Tự động mở:
- 22 (SSH) - **Rate limited**
- 80 (HTTP)
- 443 (HTTPS)
- 5432 (PostgreSQL)
- 6379 (Redis)

---

## 🛡️ Security Features

**Fail2ban** - Chống brute force
- SSH: 3 lần failed → ban 1 giờ
- Nginx: 10 lần failed → ban 2 giờ
- Tự động unban sau thời gian

**DDoS Protection**
- SYN cookies enabled
- Connection limits
- Rate limiting trên SSH
- Kernel hardening

**SSH Hardening**
- Max 3 login attempts
- 30s timeout cho login
- 5 phút idle timeout
- Password authentication tùy chọn disable

**Auto Security Updates**
- Tự động update security patches
- Không tự động reboot
- Chạy hàng ngày

---

## 📝 Customize

Edit `vps-config.env` cho VPS của bạn:
- VPS IP, User
- PostgreSQL config
- Firewall ports

---

## 🎯 Sau khi setup

VPS sẵn sàng cho:
- ✅ Docker projects (any language)
- ✅ Node.js applications
- ✅ Next.js, React, Vue...
- ✅ Python, Go, Rust... (via Docker)
- ✅ PostgreSQL databases
- ✅ Nginx reverse proxy

**Deploy bất kỳ project nào!**

---

## 🛠️ Commands & Usage

### ⚡ **Xem [CHEATSHEET.md](CHEATSHEET.md) - TẤT CẢ commands bạn cần!**

CHEATSHEET bao gồm đầy đủ:
- 🔐 SSH Login
- 📊 Monitoring (htop, iotop, ncdu, nethogs)
- 🐳 Docker & Docker Compose
- 📗 Node.js & PM2
- 🐘 PostgreSQL
- 📮 Redis
- 🌐 Nginx & SSL (Certbot)
- 🛡️ Fail2ban & UFW Firewall
- 💾 Swap RAM Setup
- 🔍 Troubleshooting Tips

### Quick Examples:

**Monitor hệ thống:**
```bash
htop                    # CPU, RAM
df -h                   # Disk usage
free -h                 # RAM + Swap
```

**Setup Swap 2GB:**
```bash
ssh root@your_vps_ip
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
sudo sysctl vm.swappiness=10
echo 'vm.swappiness=10' | sudo tee -a /etc/sysctl.conf
```

**Service management:**
```bash
sudo systemctl status docker
sudo systemctl status postgresql
sudo systemctl restart nginx
```

➡️ **Chi tiết đầy đủ: [CHEATSHEET.md](CHEATSHEET.md)**

---

## 🔄 Re-run Script

Script is **idempotent** - safe to run multiple times:
- Skips installed software
- Updates if needed
- No data loss

---

## 📞 Support

This is a **standalone VPS setup tool**.

Use for any VPS, any project!

**📖 Xem [CHEATSHEET.md](CHEATSHEET.md) để tận dụng tối đa VPS!**

**Universal VPS Setup! 🌐**
