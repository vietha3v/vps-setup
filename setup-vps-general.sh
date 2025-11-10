#!/bin/bash

# ============================================
# VPS General Setup Script
# Setup môi trường chung cho nhiều dự án
# ============================================

set -e

# Get VPS info from user
read -p "VPS IP: " VPS_HOST
read -p "VPS User (default: root): " VPS_USER
VPS_USER=${VPS_USER:-root}
read -sp "VPS Password: " VPS_PASS
echo ""

echo ""
echo "🔧 Setting up VPS: $VPS_USER@$VPS_HOST"
echo "========================================"
echo ""

# ============================================
# 1. Check sshpass
# ============================================
if ! command -v sshpass &> /dev/null; then
    echo "❌ sshpass not installed"
    read -p "Install now? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        sudo apt-get update -qq
        sudo apt-get install -y sshpass
    else
        exit 1
    fi
fi

# ============================================
# 2. Test connection
# ============================================
echo "🔌 Testing connection..."
if ! sshpass -p "$VPS_PASS" ssh -o StrictHostKeyChecking=no $VPS_USER@$VPS_HOST "echo 'OK'" 2>/dev/null; then
    echo "❌ Cannot connect to VPS"
    exit 1
fi
echo "✅ Connected"
echo ""

# ============================================
# 3. Setup SSH Key
# ============================================
echo "🔐 Setting up SSH key authentication..."

SSH_KEY_PATH="$HOME/.ssh/id_ed25519"

if [ ! -f "$SSH_KEY_PATH" ]; then
    echo "Generating SSH key..."
    ssh-keygen -t ed25519 -f "$SSH_KEY_PATH" -C "$USER@$(hostname)" -N ""
    echo "✅ SSH key generated"
else
    echo "✅ SSH key already exists"
fi

echo "Copying public key to VPS..."
sshpass -p "$VPS_PASS" ssh-copy-id -i "$SSH_KEY_PATH.pub" -o StrictHostKeyChecking=no $VPS_USER@$VPS_HOST

# Test SSH key
if ssh -i "$SSH_KEY_PATH" -o StrictHostKeyChecking=no $VPS_USER@$VPS_HOST "echo 'SSH key works'" 2>/dev/null; then
    echo "✅ SSH key authentication working"
else
    echo "❌ SSH key failed"
    exit 1
fi

echo ""

# ============================================
# 4. Disable password authentication
# ============================================
read -p "🔒 Disable password authentication? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "Disabling password auth..."
    ssh -i "$SSH_KEY_PATH" $VPS_USER@$VPS_HOST << 'ENDSSH'
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup
sed -i 's/.*PasswordAuthentication.*/PasswordAuthentication no/g' /etc/ssh/sshd_config
sed -i 's/.*PubkeyAuthentication.*/PubkeyAuthentication yes/g' /etc/ssh/sshd_config
systemctl restart sshd || service ssh restart
ENDSSH
    echo "✅ Password auth disabled - Only SSH key works now"
fi

echo ""

# ============================================
# 5. Install software on VPS
# ============================================
echo "📦 Installing software on VPS..."
echo ""

ssh -i "$SSH_KEY_PATH" $VPS_USER@$VPS_HOST << 'ENDSSH'

# ============================================
# Update system
# ============================================
echo "📦 Updating system packages..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get upgrade -y -qq

# ============================================
# Essential tools
# ============================================
echo "📦 Installing essential tools..."
apt-get install -y -qq \
  curl \
  wget \
  git \
  vim \
  nano \
  htop \
  net-tools \
  ufw \
  unzip \
  software-properties-common \
  build-essential \
  apt-transport-https \
  ca-certificates \
  gnupg \
  lsb-release

echo "✅ Essential tools installed"

# ============================================
# Docker
# ============================================
echo ""
echo "🐳 Installing Docker..."

if ! command -v docker &> /dev/null; then
    curl -fsSL https://get.docker.com -o get-docker.sh
    sh get-docker.sh
    rm get-docker.sh
    
    systemctl enable docker
    systemctl start docker
    
    echo "✅ Docker installed: $(docker --version)"
else
    echo "✅ Docker already installed: $(docker --version)"
fi

# ============================================
# Docker Compose
# ============================================
echo ""
echo "🐳 Installing Docker Compose..."

if ! command -v docker-compose &> /dev/null; then
    COMPOSE_VERSION=$(curl -s https://api.github.com/repos/docker/compose/releases/latest | grep 'tag_name' | cut -d'"' -f4)
    curl -L "https://github.com/docker/compose/releases/download/${COMPOSE_VERSION}/docker-compose-$(uname -s)-$(uname -m)" \
      -o /usr/local/bin/docker-compose
    chmod +x /usr/local/bin/docker-compose
    
    echo "✅ Docker Compose installed: $(docker-compose --version)"
else
    echo "✅ Docker Compose already installed: $(docker-compose --version)"
fi

# ============================================
# Node.js (Latest - v24)
# ============================================
echo ""
echo "📗 Installing Node.js 24..."

if ! command -v node &> /dev/null; then
    curl -fsSL https://deb.nodesource.com/setup_24.x | bash -
    apt-get install -y nodejs
    
    echo "✅ Node.js installed: $(node --version)"
    echo "✅ npm installed: $(npm --version)"
else
    CURRENT_VERSION=$(node --version | cut -d'v' -f2 | cut -d'.' -f1)
    if [ "$CURRENT_VERSION" -lt 24 ]; then
        echo "Upgrading Node.js to v24..."
        curl -fsSL https://deb.nodesource.com/setup_24.x | bash -
        apt-get install -y nodejs
        echo "✅ Node.js upgraded: $(node --version)"
    else
        echo "✅ Node.js already installed: $(node --version)"
    fi
fi

# Install global npm tools
npm install -g pm2 pnpm yarn 2>/dev/null || true

# ============================================
# PostgreSQL 18 (Latest)
# ============================================
echo ""
echo "🐘 Installing PostgreSQL 18..."

if ! command -v psql &> /dev/null; then
    # Add PostgreSQL official repository
    curl -fsSL https://www.postgresql.org/media/keys/ACCC4CF8.asc | gpg --dearmor -o /usr/share/keyrings/postgresql-keyring.gpg
    
    echo "deb [signed-by=/usr/share/keyrings/postgresql-keyring.gpg] http://apt.postgresql.org/pub/repos/apt $(lsb_release -cs)-pgdg main" | \
      tee /etc/apt/sources.list.d/pgdg.list
    
    apt-get update -qq
    apt-get install -y postgresql-18 postgresql-contrib-18
    
    systemctl enable postgresql
    systemctl start postgresql
    
    echo "✅ PostgreSQL installed: $(psql --version | head -1)"
else
    CURRENT_PG=$(psql --version | grep -oP '\d+' | head -1)
    if [ "$CURRENT_PG" -lt 18 ]; then
        echo "⚠️  PostgreSQL $CURRENT_PG detected, consider upgrading to 18"
    fi
    echo "✅ PostgreSQL already installed: $(psql --version | head -1)"
fi

# ============================================
# PostgreSQL Remote Access Configuration
# ============================================
echo ""
read -p "🌐 Enable PostgreSQL remote access? (y/N): " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "Configuring PostgreSQL for remote access..."
    
    # Generate random password for postgres user
    PG_PASSWORD=$(openssl rand -base64 32 | tr -d "=+/" | cut -c1-25)
    
    # Set postgres password
    sudo -u postgres psql -c "ALTER USER postgres PASSWORD '$PG_PASSWORD';"
    
    # Configure postgresql.conf to listen on all interfaces
    PG_CONF=$(sudo -u postgres psql -t -P format=unaligned -c 'SHOW config_file;')
    
    # Backup original config
    cp "$PG_CONF" "${PG_CONF}.backup"
    
    # Set listen_addresses
    if grep -q "^listen_addresses" "$PG_CONF"; then
        sed -i "s/^listen_addresses.*/listen_addresses = '*'/" "$PG_CONF"
    else
        echo "listen_addresses = '*'" >> "$PG_CONF"
    fi
    
    # Configure pg_hba.conf for remote access
    PG_HBA=$(dirname "$PG_CONF")/pg_hba.conf
    
    # Backup original pg_hba.conf
    cp "$PG_HBA" "${PG_HBA}.backup"
    
    # Add rule for remote access (require password authentication)
    if ! grep -q "host.*all.*all.*0.0.0.0/0.*scram-sha-256" "$PG_HBA"; then
        echo "# Remote access" >> "$PG_HBA"
        echo "host    all             all             0.0.0.0/0               scram-sha-256" >> "$PG_HBA"
    fi
    
    # Restart PostgreSQL
    systemctl restart postgresql
    
    # Save credentials to file
    cat > /root/.pgpass << EOF
# PostgreSQL Credentials
Host: 0.0.0.0 (all interfaces)
Port: 5432
User: postgres
Password: $PG_PASSWORD

# Connection string:
postgresql://postgres:$PG_PASSWORD@YOUR_VPS_IP:5432/postgres
EOF
    
    chmod 600 /root/.pgpass
    
    echo "✅ PostgreSQL remote access enabled"
    echo "📝 Credentials saved to: /root/.pgpass"
    echo "🔐 Postgres password: $PG_PASSWORD"
    echo ""
    echo "⚠️  IMPORTANT: Save this password! You'll need it for remote connections."
    echo ""
else
    echo "⚠️  PostgreSQL remote access disabled (localhost only)"
fi

# ============================================
# Redis
# ============================================
echo ""
echo "📮 Installing Redis..."

if ! command -v redis-server &> /dev/null; then
    apt-get install -y redis-server
    
    systemctl enable redis-server
    systemctl start redis-server
    
    echo "✅ Redis installed: $(redis-server --version)"
else
    echo "✅ Redis already installed: $(redis-server --version)"
fi

# ============================================
# Nginx
# ============================================
echo ""
echo "🌐 Installing Nginx..."

if ! command -v nginx &> /dev/null; then
    apt-get install -y nginx
    
    systemctl enable nginx
    systemctl start nginx
    
    echo "✅ Nginx installed: $(nginx -v 2>&1)"
else
    echo "✅ Nginx already installed: $(nginx -v 2>&1)"
fi

# ============================================
# Certbot (for SSL)
# ============================================
echo ""
echo "🔒 Installing Certbot..."

if ! command -v certbot &> /dev/null; then
    apt-get install -y certbot python3-certbot-nginx
    
    echo "✅ Certbot installed"
else
    echo "✅ Certbot already installed"
fi

# ============================================
# Fail2ban - Brute Force Protection
# ============================================
echo ""
echo "🛡️  Installing Fail2ban..."

if ! command -v fail2ban-client &> /dev/null; then
    apt-get install -y fail2ban
    
    # Configure fail2ban for SSH
    cat > /etc/fail2ban/jail.local << 'EOF'
[DEFAULT]
bantime = 600
findtime = 600
maxretry = 5
destemail = root@localhost
sendername = Fail2Ban
action = %(action_)s

[sshd]
enabled = true
port = 22
filter = sshd
logpath = /var/log/auth.log
maxretry = 3
bantime = 3600

[nginx-http-auth]
enabled = true
filter = nginx-http-auth
port = http,https
logpath = /var/log/nginx/error.log

[nginx-limit-req]
enabled = true
filter = nginx-limit-req
port = http,https
logpath = /var/log/nginx/error.log
maxretry = 10
findtime = 600
bantime = 7200
EOF

    systemctl enable fail2ban
    systemctl start fail2ban
    
    echo "✅ Fail2ban installed and configured"
else
    echo "✅ Fail2ban already installed"
fi

# ============================================
# DDoS Protection - Kernel Parameters
# ============================================
echo ""
echo "🛡️  Configuring DDoS protection..."

cat >> /etc/sysctl.conf << 'EOF'

# DDoS Protection
net.ipv4.tcp_syncookies = 1
net.ipv4.tcp_syn_retries = 2
net.ipv4.tcp_synack_retries = 2
net.ipv4.tcp_max_syn_backlog = 4096
net.ipv4.tcp_fin_timeout = 15
net.ipv4.tcp_keepalive_time = 300
net.ipv4.tcp_keepalive_probes = 5
net.ipv4.tcp_keepalive_intvl = 15
net.ipv4.ip_local_port_range = 1024 65535
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv4.icmp_ignore_bogus_error_responses = 1
EOF

sysctl -p > /dev/null 2>&1

echo "✅ DDoS protection configured"

# ============================================
# Firewall with Rate Limiting
# ============================================
echo ""
echo "🔥 Configuring firewall with rate limiting..."

ufw --force enable

# Essential ports with rate limiting
ufw limit 22/tcp      # SSH - rate limited
ufw allow 80/tcp      # HTTP
ufw allow 443/tcp     # HTTPS
ufw allow 5432/tcp    # PostgreSQL
ufw allow 6379/tcp    # Redis

echo "✅ Firewall configured with rate limiting"

# ============================================
# SSH Hardening
# ============================================
echo ""
echo "🔒 Hardening SSH configuration..."

cp /etc/ssh/sshd_config /etc/ssh/sshd_config.security_backup

cat >> /etc/ssh/sshd_config << 'EOF'

# SSH Security Hardening
MaxAuthTries 3
LoginGraceTime 30
ClientAliveInterval 300
ClientAliveCountMax 2
MaxSessions 10
MaxStartups 10:30:60
EOF

systemctl restart sshd || service ssh restart

echo "✅ SSH hardened"

# ============================================
# Auto Security Updates
# ============================================
echo ""
echo "🔄 Configuring automatic security updates..."

apt-get install -y unattended-upgrades apt-listchanges

cat > /etc/apt/apt.conf.d/50unattended-upgrades << 'EOF'
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}-security";
};
Unattended-Upgrade::AutoFixInterruptedDpkg "true";
Unattended-Upgrade::MinimalSteps "true";
Unattended-Upgrade::InstallOnShutdown "false";
Unattended-Upgrade::Automatic-Reboot "false";
EOF

cat > /etc/apt/apt.conf.d/20auto-upgrades << 'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF

systemctl enable unattended-upgrades
systemctl start unattended-upgrades

echo "✅ Auto security updates enabled"

# ============================================
# Create common directories
# ============================================
echo ""
echo "📁 Creating directories..."

mkdir -p /var/www
mkdir -p /var/log/apps
mkdir -p /root/projects
mkdir -p /root/backups
mkdir -p /root/scripts

echo "✅ Directories created"

# ============================================
# Install monitoring tools
# ============================================
echo ""
echo "📊 Installing monitoring tools..."

apt-get install -y -qq \
  htop \
  iotop \
  ncdu \
  nethogs

echo "✅ Monitoring tools installed"

# ============================================
# System info
# ============================================
echo ""
echo "════════════════════════════════════════"
echo "📊 System Information"
echo "════════════════════════════════════════"
echo ""
echo "💻 OS: $(lsb_release -d | cut -f2)"
echo "🧠 CPU: $(nproc) cores"
echo "💾 RAM: $(free -h | awk '/^Mem:/ {print $2}')"
echo "💿 Disk: $(df -h / | awk 'NR==2 {print $2}')"
echo ""

# ============================================
# Service status
# ============================================
echo "📊 Service Status:"
echo "════════════════════════════════════════"
systemctl is-active docker && echo "✅ Docker: Running" || echo "❌ Docker: Stopped"
systemctl is-active postgresql && echo "✅ PostgreSQL: Running" || echo "❌ PostgreSQL: Stopped"
systemctl is-active redis-server && echo "✅ Redis: Running" || echo "❌ Redis: Stopped"
systemctl is-active nginx && echo "✅ Nginx: Running" || echo "❌ Nginx: Stopped"
systemctl is-active fail2ban && echo "✅ Fail2ban: Running" || echo "❌ Fail2ban: Stopped"
systemctl is-active unattended-upgrades && echo "✅ Auto-Updates: Running" || echo "❌ Auto-Updates: Stopped"
echo ""

# ============================================
# Final message
# ============================================
echo "════════════════════════════════════════"
echo "✅ VPS Setup Complete!"
echo "════════════════════════════════════════"
echo ""
echo "🎯 VPS sẵn sàng cho:"
echo "   - Docker containers"
echo "   - Node.js applications"
echo "   - PostgreSQL databases"
echo "   - Redis caching"
echo "   - Nginx reverse proxy"
echo ""
echo "🛡️  Security Features:"
echo "   - Fail2ban (SSH brute force protection)"
echo "   - DDoS protection (kernel tuning)"
echo "   - SSH hardening (max 3 login attempts)"
echo "   - UFW firewall with rate limiting"
echo "   - Auto security updates enabled"
echo ""
echo "🔐 SSH Login (no password needed):"
echo "   ssh root@$VPS_HOST"
echo ""

ENDSSH

# ============================================
# Local summary
# ============================================
echo ""
echo "════════════════════════════════════════"
echo "✅ VPS Setup Complete!"
echo "════════════════════════════════════════"
echo ""
echo "🔑 SSH Key: $SSH_KEY_PATH"
echo ""
echo "📝 Save this for your projects:"
echo "   Host: $VPS_HOST"
echo "   User: $VPS_USER"
echo "   SSH: ssh -i ~/.ssh/id_ed25519 $VPS_USER@$VPS_HOST"
echo ""

