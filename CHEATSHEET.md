# 📋 VPS Commands Cheat Sheet

**Quick reference cho TẤT CẢ commands sau khi setup VPS.**

> 💡 **Đây là file chính để tra cứu commands!** README.md chỉ có overview.

## 📚 Nội dung:
- [SSH Login](#-ssh-login)
- [System Monitoring](#-system-monitoring)
- [System Management](#-system-management)
- [Docker](#-docker)
- [Node.js & PM2](#-nodejs--pm2)
- [PostgreSQL](#-postgresql)
- [Redis](#-redis)
- [Nginx](#-nginx)
- [Firewall (UFW)](#-firewall-ufw)
- [Fail2ban](#-fail2ban)
- [Swap Management](#-swap-management)
- [Process Management](#-process-management)
- [File Operations](#-file-operations)
- [User Management](#-user-management)
- [Troubleshooting](#-quick-troubleshooting)
- [Tips](#-tips)

---

## 🔐 SSH Login

```bash
ssh root@your_vps_ip
# Hoặc với key cụ thể:
ssh -i ~/.ssh/id_ed25519 root@your_vps_ip
```

---

## 📊 System Monitoring

### CPU & RAM
```bash
htop                    # Interactive monitor (F10 to quit)
top                     # Basic monitor
free -h                 # RAM usage
uptime                  # Load average
```

### Disk
```bash
df -h                   # Disk space
du -sh /path/*          # Folder sizes
ncdu /                  # Interactive disk analyzer
```

### Network
```bash
sudo nethogs            # Bandwidth by process
ifconfig                # Network interfaces
netstat -tulpn          # Open ports
ss -tulpn               # Socket statistics
```

### I/O
```bash
sudo iotop              # Disk I/O monitor
iostat                  # I/O statistics
```

---

## 🔧 System Management

### Services
```bash
sudo systemctl status service_name
sudo systemctl start service_name
sudo systemctl stop service_name
sudo systemctl restart service_name
sudo systemctl enable service_name    # Auto-start on boot
sudo systemctl disable service_name   # Disable auto-start

# Common services:
sudo systemctl status docker
sudo systemctl status postgresql
sudo systemctl status redis-server
sudo systemctl status nginx
sudo systemctl status fail2ban
```

### Logs
```bash
sudo journalctl -u service_name           # Service logs
sudo journalctl -u service_name -f        # Follow logs
sudo journalctl -u service_name --since today
sudo journalctl -u service_name --since "1 hour ago"

sudo tail -f /var/log/syslog              # System log
sudo tail -f /var/log/auth.log            # Auth log
```

### Updates
```bash
sudo apt update                           # Update package list
sudo apt upgrade -y                       # Upgrade packages
sudo apt autoremove -y                    # Remove unused packages
sudo reboot                               # Reboot VPS
```

---

## 🐳 Docker

### Containers
```bash
docker ps                                 # Running containers
docker ps -a                              # All containers
docker logs container_name                # View logs
docker logs -f container_name             # Follow logs
docker exec -it container_name bash       # Enter container
docker start container_name
docker stop container_name
docker restart container_name
docker rm container_name                  # Remove container
docker rm -f container_name               # Force remove
```

### Images
```bash
docker images                             # List images
docker pull image_name                    # Download image
docker rmi image_name                     # Remove image
docker rmi -f image_name                  # Force remove
```

### Cleanup
```bash
docker system prune                       # Remove unused data
docker system prune -a                    # Remove all unused
docker system df                          # Disk usage
```

### Docker Compose
```bash
docker-compose up -d                      # Start in background
docker-compose down                       # Stop and remove
docker-compose ps                         # List services
docker-compose logs -f                    # Follow logs
docker-compose restart                    # Restart all
docker-compose restart service_name       # Restart one service
docker-compose pull                       # Update images
```

---

## 📗 Node.js & PM2

### PM2 Process Manager
```bash
pm2 start app.js --name myapp             # Start app
pm2 start ecosystem.config.js             # Start with config
pm2 list                                  # List all apps
pm2 show myapp                            # App details
pm2 logs                                  # All logs
pm2 logs myapp                            # App logs
pm2 logs myapp --lines 100                # Last 100 lines
pm2 restart myapp                         # Restart
pm2 reload myapp                          # Zero-downtime restart
pm2 stop myapp                            # Stop
pm2 delete myapp                          # Remove from PM2
pm2 monit                                 # Monitor
```

### PM2 Startup
```bash
pm2 startup                               # Get startup command
pm2 save                                  # Save current list
pm2 resurrect                             # Restore saved list
pm2 unstartup systemd                     # Remove startup
```

### NPM/Yarn/PNPM
```bash
npm install                               # Install dependencies
npm run build                             # Build project
npm start                                 # Start app

yarn install
yarn build
yarn start

pnpm install
pnpm build
pnpm start
```

---

## 🐘 PostgreSQL

### psql Commands
```bash
sudo -u postgres psql                     # Login as postgres
psql -h localhost -U username -d dbname   # Login with user

# Inside psql:
\l                                        # List databases
\c dbname                                 # Connect to database
\dt                                       # List tables
\d tablename                              # Describe table
\du                                       # List users
\q                                        # Quit
```

### Database Management
```bash
sudo -u postgres createdb mydb            # Create database
sudo -u postgres dropdb mydb              # Delete database

# Create user
sudo -u postgres psql -c "CREATE USER myuser WITH PASSWORD 'password';"
sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE mydb TO myuser;"

# Change password
sudo -u postgres psql -c "ALTER USER postgres PASSWORD 'newpassword';"
```

### Backup & Restore
```bash
# Backup
pg_dump -U postgres dbname > backup.sql
pg_dump -U postgres -Fc dbname > backup.dump   # Compressed

# Restore
psql -U postgres dbname < backup.sql
pg_restore -U postgres -d dbname backup.dump   # From compressed
```

### Service
```bash
sudo systemctl status postgresql
sudo systemctl restart postgresql
sudo tail -f /var/log/postgresql/postgresql-18-main.log
```

---

## 📮 Redis

### CLI
```bash
redis-cli                                 # Connect to Redis

# Inside redis-cli:
PING                                      # Test connection
KEYS *                                    # List all keys
GET keyname                               # Get value
SET key value                             # Set value
DEL key                                   # Delete key
EXISTS key                                # Check if exists
TTL key                                   # Time to live
EXPIRE key 3600                           # Set expiry (seconds)
FLUSHALL                                  # Clear all (⚠️ dangerous!)
INFO                                      # Server info
DBSIZE                                    # Number of keys
exit                                      # Quit
```

### Service
```bash
sudo systemctl status redis-server
sudo systemctl restart redis-server
redis-cli ping                            # Test from command line
```

---

## 🌐 Nginx

### Configuration
```bash
sudo nano /etc/nginx/sites-available/default   # Edit config
sudo nano /etc/nginx/nginx.conf                # Main config
sudo nginx -t                                  # Test config
sudo nginx -s reload                           # Reload (no downtime)
sudo systemctl restart nginx                   # Full restart
```

### Logs
```bash
sudo tail -f /var/log/nginx/access.log
sudo tail -f /var/log/nginx/error.log
```

### SSL (Certbot)
```bash
sudo certbot --nginx -d domain.com -d www.domain.com
sudo certbot renew                             # Renew all
sudo certbot renew --dry-run                   # Test renewal
sudo certbot certificates                      # List certs
sudo certbot delete --cert-name domain.com     # Delete cert
```

---

## 🔥 Firewall (UFW)

```bash
sudo ufw status                           # Show status
sudo ufw status numbered                  # Show with numbers
sudo ufw allow 8080/tcp                   # Allow port
sudo ufw deny 8080/tcp                    # Deny port
sudo ufw delete 5                         # Delete rule #5
sudo ufw delete allow 8080/tcp            # Delete rule by spec
sudo ufw limit 22/tcp                     # Rate limit SSH
sudo ufw enable                           # Enable firewall
sudo ufw disable                          # Disable firewall
sudo ufw reset                            # Reset all rules
```

---

## 🛡️ Fail2ban

```bash
sudo fail2ban-client status               # Show jails
sudo fail2ban-client status sshd          # Show SSH jail
sudo fail2ban-client status nginx-http-auth
sudo fail2ban-client set sshd unbanip 1.2.3.4   # Unban IP
sudo fail2ban-client set sshd banip 1.2.3.4     # Ban IP
sudo systemctl restart fail2ban           # Restart service

# Logs
sudo tail -f /var/log/fail2ban.log
```

---

## 💾 Swap Management

### View Swap
```bash
free -h                                   # Show swap usage
swapon --show                             # Show swap devices
cat /proc/swaps                           # Swap info
cat /proc/sys/vm/swappiness               # Swappiness value
```

### Create Swap (2GB)
```bash
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
```

### Adjust Swappiness
```bash
sudo sysctl vm.swappiness=10              # Set to 10
echo 'vm.swappiness=10' | sudo tee -a /etc/sysctl.conf  # Permanent
```

### Remove Swap
```bash
sudo swapoff /swapfile
sudo rm /swapfile
# Remove from /etc/fstab: sudo nano /etc/fstab
```

---

## 🔍 Process Management

```bash
ps aux                                    # List all processes
ps aux | grep app_name                    # Find process
kill PID                                  # Kill process
kill -9 PID                               # Force kill
killall process_name                      # Kill by name
pkill -f "pattern"                        # Kill by pattern

# Find process using port
sudo lsof -i :3000
sudo netstat -tulpn | grep :3000
sudo ss -tulpn | grep :3000

# Kill process on port
sudo fuser -k 3000/tcp
```

---

## 📁 File Operations

```bash
# Copy
scp file.txt root@vps_ip:/path/to/dest
scp -r folder/ root@vps_ip:/path/to/dest
scp root@vps_ip:/path/file.txt ./

# Archive
tar -czf archive.tar.gz folder/           # Compress
tar -xzf archive.tar.gz                   # Extract

# Permissions
chmod 644 file                            # rw-r--r--
chmod 755 file                            # rwxr-xr-x
chmod +x script.sh                        # Make executable
chown user:group file                     # Change owner
```

---

## 🔐 User Management

```bash
adduser username                          # Create user
usermod -aG sudo username                 # Add to sudo group
passwd username                           # Change password
deluser username                          # Delete user
su - username                             # Switch user
whoami                                    # Current user
```

---

## 🎯 Quick Troubleshooting

### High CPU
```bash
htop                                      # Find process
ps aux --sort=-%cpu | head -10            # Top CPU users
```

### High RAM
```bash
htop                                      # Find process
ps aux --sort=-%mem | head -10            # Top memory users
```

### Disk Full
```bash
df -h                                     # Check space
ncdu /                                    # Find large folders
docker system prune -a                    # Clean Docker
sudo journalctl --vacuum-time=7d          # Clean logs
```

### Service Won't Start
```bash
sudo systemctl status service_name
sudo journalctl -u service_name -n 50
sudo nginx -t                             # Test Nginx config
```

### Can't Connect
```bash
sudo ufw status                           # Check firewall
sudo systemctl status ssh
ping your_vps_ip                          # Test connectivity
```

---

## 💡 Tips

1. **Always backup before making changes**
2. **Test Nginx config before reload:** `sudo nginx -t`
3. **Monitor resources:** `htop` and `docker stats`
4. **Check logs when errors occur**
5. **Keep system updated:** `sudo apt update && sudo apt upgrade`
6. **Use PM2 for Node.js apps** (auto-restart, logs, monitoring)
7. **Setup swap if RAM < 2GB**
8. **Regular database backups**
9. **Use fail2ban logs to see attacks:** `sudo tail -f /var/log/fail2ban.log`
10. **Docker cleanup weekly:** `docker system prune -a`

---

**📖 See README.md for detailed guides!**

