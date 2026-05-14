# Asterisk IVR Boilerplate

A production-ready Asterisk IVR framework with subscriber management, package billing, topup, OBD campaign support, and real-time monitoring.

Built from 12+ years of hands-on experience deploying IVR services for major telecom operators.

---

## Features

- Subscriber authentication via ODBC
- Multi-package subscription (daily / weekly / monthly)
- Auto-renewal on expiry
- Minute-based quota management
- Topup / add-on minute purchase
- Unsubscription via IVR
- SMS notification queue (outbox table)
- Charge logging for every transaction
- OBD (Outbound Dialer) campaign launcher
- Health check + alerting script
- Prometheus metrics exporter (AMI-based)
- Grafana dashboard JSON

---

## Project Structure

```
asterisk-ivr-boilerplate/
├── dialplan/
│   └── extensions.conf       # Full IVR dialplan
├── func_odbc/
│   └── func_odbc.conf        # ODBC function definitions
├── conf/
│   ├── sip.conf              # SIP trunk configuration
│   ├── odbc.ini              # ODBC DSN definition
│   └── res_odbc.conf         # Asterisk ODBC connector
├── scripts/
│   ├── health_check.sh       # Asterisk monitoring + auto-restart
│   └── obd_campaign.sh       # Outbound dialer campaign launcher
├── monitoring/
│   ├── asterisk_exporter.py  # Prometheus metrics via AMI
│   └── grafana_dashboard.json
└── docs/
    └── schema.sql            # MariaDB/MySQL database schema
```

---

## Call Flow

```
CALLER DIALS SHORTCODE
        │
        ▼
[IVR_ENTRY] → Answer + Set MSISDN
        │
        ▼
[IVR_CHECKSUB] → ODBC: check subscriber status
        │
   ┌────┴────┐
ACTIVE    INACTIVE
   │           │
   ▼           ▼
[IVR_CHKVALIDITY]   [IVR_PKGOFFER]
   │                     │
   ├── valid ──────────► [IVR_CHKMINUTES]
   └── expired ────────► [IVR_AUTORENEW]
                              │
                         [IVR_MAINMENU]
                              │
               ┌──────────────┼──────────────┐
               ▼              ▼              ▼
        [CONTENT_A]    [CONTENT_B]    [CONTENT_C]
               │
               ▼
          [IVR_NAVMENU]  ──► # repeat | * main | 0 help
               │
          [IVR_HELPMENU]
               │
        ┌──────┴──────┐
        ▼             ▼
  Balance Info    Unsubscribe

  [T] timeout → [IVR_TOPUP]
```

---

## Database Tables

| Table | Purpose |
|---|---|
| `TBL_SUBSCRIBERS` | Active subscriber records with quota tracking |
| `TBL_CHARGE_LOG` | Every charge transaction logged |
| `TBL_SMS_OUTBOX` | Outbound SMS queue for notifications |
| `TBL_RENEWAL` | Pending auto-renewal tracking |

---

## Quick Setup

### 1. Database
```bash
mysql -u root -p < docs/schema.sql
```

### 2. ODBC
```bash
cp conf/odbc.ini /etc/odbc.ini
# Edit YOUR_DB_HOST, YOUR_DB_NAME, YOUR_DB_USER, YOUR_DB_PASS
```

### 3. Asterisk config
```bash
cp conf/res_odbc.conf /etc/asterisk/res_odbc.conf
cp func_odbc/func_odbc.conf /etc/asterisk/func_odbc.conf
cp dialplan/extensions.conf /etc/asterisk/extensions.conf
cp conf/sip.conf /etc/asterisk/sip.conf
# Update YOUR_* placeholders in each file
asterisk -rx "core reload"
```

### 4. Health monitoring (cron)
```bash
chmod +x scripts/health_check.sh
echo "*/5 * * * * root /path/to/scripts/health_check.sh" >> /etc/crontab
```

### 5. Prometheus metrics
```bash
pip3 install prometheus_client
python3 monitoring/asterisk_exporter.py &
# Metrics available at http://YOUR_SERVER:9100/metrics
```

---

## OBD Campaign Usage

```bash
chmod +x scripts/obd_campaign.sh

# Prepare MSISDN list (one per line)
cat > campaign_list.txt <<EOF
01700000001
01700000002
01700000003
EOF

# Launch campaign
./scripts/obd_campaign.sh PROMO_MAY2026 campaign_list.txt 99999
```

---

## Configuration Placeholders

| Placeholder | Replace With |
|---|---|
| `YOUR_DSN` | ODBC DSN name from odbc.ini |
| `YOUR_DB_HOST` | MariaDB / MySQL server IP |
| `YOUR_DB_NAME` | Database name |
| `YOUR_DB_USER` | Database username |
| `YOUR_DB_PASS` | Database password |
| `YOUR_SDP_HOST` | Operator SDP/charging API host |
| `YOUR_CHARGE_GW_HOST` | Charging gateway host |
| `YOUR_OPERATOR_SIP_HOST` | Operator SIP gateway IP |
| `YOUR_SIP_USERNAME` | SIP trunk username |
| `YOUR_SIP_SECRET` | SIP trunk password |
| `YOUR_AMI_USER` | Asterisk AMI username |
| `YOUR_AMI_SECRET` | Asterisk AMI password |

---

## Tech Stack

- **Asterisk 13.x / 16.x / 18.x** — IVR engine
- **MariaDB / MySQL** — subscriber and transaction database
- **ODBC + unixODBC** — Asterisk database integration via func_odbc
- **SIP** — operator trunk connectivity
- **DAHDI** — PSTN/E1 support for direct operator links
- **Prometheus + Grafana** — real-time monitoring and alerting
- **Bash + Python 3** — automation and metrics

---

## Author

**Md Rezuan Hossain**
Senior Telecom & IVR Infrastructure Engineer
12+ years | Asterisk | SIP | Linux | VAS Platforms
[linkedin.com/in/rezuanh](https://linkedin.com/in/rezuanh)
