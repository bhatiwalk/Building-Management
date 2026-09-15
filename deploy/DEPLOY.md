# 🚀 Server Deploy — Sadguru Building Management

Ubuntu **22.04 / 24.04** VPS. दोन मार्ग आहेत — **एक निवडा**.

| | मार्ग A — GitHub (शिफारस) | मार्ग B — ZIP upload |
|---|---|---|
| Server वर काय लागतं | git + .NET SDK (script install करतो) | फक्त .NET runtime |
| Upload | काहीच नाही — server स्वतः clone करतो | `BuildingManagement-server.zip` एक file |
| Update | एक command | नवीन zip upload + एक command |

---

## 📁 Server वर folders कसे असतात

| Path | काय | Update ला बदलतं? |
|---|---|---|
| `/var/www/building/` | app files (dll, wwwroot) | ✅ प्रत्येक deploy ला नवीन |
| `/var/lib/building/buildingmanagement.db` | **Database** | ❌ कधीच नाही |
| `/var/lib/building/keys/` | Login cookie keys | ❌ कधीच नाही |
| `/etc/building/building.env` | Secrets (admin password, paths) | ❌ कधीच नाही |
| `/var/backups/building/` | रोजचे DB backups (३० दिवस) | — |
| `/etc/systemd/system/building.service` | App service | — |
| `/etc/nginx/sites-available/building` | Reverse proxy | — |

---

## 🅰️ मार्ग A — GitHub वरून (शिफारस)

### 1. Server ला login
```bash
ssh root@YOUR_SERVER_IP
```

### 2. Code clone करा
```bash
apt-get update && apt-get install -y git && git clone https://github.com/bhatiwalk/Building-Management.git /opt/building/src
```
> Repo **private** असेल तर GitHub username + **Personal Access Token** (password नाही) विचारेल.

### 3. Setup चालवा (एकदाच)
```bash
sudo bash /opt/building/src/deploy/setup-server.sh yourdomain.com owner@yourbuilding.com
```
शेवटी **Admin email + password** छापला जातो — **लगेच लिहून ठेवा**.

### 4. HTTPS (domain server कडे point झाल्यावर)
```bash
sudo certbot --nginx -d yourdomain.com
```

### 🔄 पुढे code बदलल्यावर update
PC वरून GitHub ला push करा, मग server वर:
```bash
sudo bash /opt/building/src/deploy/update.sh
```

---

## 🅱️ मार्ग B — ZIP upload

### 1. PC वर package (आधीच बनवलेलं असेल तर skip)
PowerShell मध्ये project folder मधून:
```powershell
dotnet publish -c Release -o ..\server-package\app
```
मग `deploy` folder `..\server-package\deploy` मध्ये copy करून दोन्ही एकत्र zip करा → `BuildingManagement-server.zip`.

### 2. Server वर upload
```bash
scp BuildingManagement-server.zip root@YOUR_SERVER_IP:/root/
```

### 3. Unzip + setup
```bash
ssh root@YOUR_SERVER_IP
```
```bash
apt-get update && apt-get install -y unzip && mkdir -p /opt/building/package && unzip -o /root/BuildingManagement-server.zip -d /opt/building/package
```
```bash
sudo bash /opt/building/package/deploy/setup-server.sh yourdomain.com owner@yourbuilding.com
```

### 4. HTTPS
```bash
sudo certbot --nginx -d yourdomain.com
```

### 🔄 Update
नवीन zip upload → पुन्हा unzip (वरची command) →
```bash
sudo bash /opt/building/package/deploy/update.sh
```

---

## 🛠 रोजच्या कामाच्या commands

| काम | Command |
|---|---|
| App चालू आहे का | `sudo systemctl status building` |
| Live logs | `sudo journalctl -u building -f` |
| Restart | `sudo systemctl restart building` |
| आत्ता backup | `sudo /opt/building/backup.sh` |
| Backups बघा | `ls -lh /var/backups/building` |
| Admin password बघा | `sudo cat /etc/building/building.env` |

### Backup मधून DB परत आणणे
```bash
sudo systemctl stop building && gunzip -c /var/backups/building/bm-YYYY-MM-DD-HHMM.db.gz | sudo tee /var/lib/building/buildingmanagement.db > /dev/null && sudo rm -f /var/lib/building/buildingmanagement.db-wal /var/lib/building/buildingmanagement.db-shm && sudo chown building:building /var/lib/building/buildingmanagement.db && sudo systemctl start building
```

### Firewall (ऐच्छिक, SSH आधी allow करा!)
```bash
sudo ufw allow OpenSSH && sudo ufw allow 'Nginx Full' && sudo ufw enable
```

---

## ⚠️ लक्षात ठेवा

- Domain नसेल तर `yourdomain.com` ऐवजी **server IP** द्या — चालेल, पण certbot (HTTPS) फक्त domain वर होतो.
- पहिल्या login नंतर Admin password **Users & Access → Edit** मधून बदला.
- `/var/lib/building/keys/` delete केला तर सगळे users logout होतात (data जात नाही).
- Production मध्ये **demo data / demo logins तयार होत नाहीत** — Flats, Staff, tenant logins स्वतः टाका.

## ❓ काही चुकलं तर

| लक्षण | उपाय |
|---|---|
| `502 Bad Gateway` | App बंद आहे → `sudo journalctl -u building -n 100 --no-pager` |
| `\r: command not found` | Script Windows line-endings सह आली → `sudo apt install dos2unix && dos2unix deploy/*.sh` |
| Login नंतर लगेच logout | `/var/lib/building/keys` ला `building` user ची permission → `sudo chown -R building:building /var/lib/building` |
| `dotnet: not found` | `sudo apt install -y aspnetcore-runtime-8.0` |
