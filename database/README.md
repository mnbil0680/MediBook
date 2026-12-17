# MediBook — Database Connection Guide

This project uses a local **MySQL 8** server with one database: `clinic_system`.

## Connection details

| Setting          | Value                  |
| ---------------- | ---------------------- |
| Host             | `localhost`            |
| Port             | `3306`                 |
| Database         | `clinic_system`        |
| Username         | `clinic_user`          |
| Password         | `clinic_pass`          |
| Auth plugin      | `caching_sha2_password` |
| JDBC URL         | `jdbc:mysql://localhost:3306/clinic_system` |

Admin access (for creating/dropping tables or users) is through the `root` MySQL account, which uses socket authentication — connect with `sudo mysql` rather than a password.

| Admin setting | Value |
| ------------- | ----- |
| Admin user    | `root` |
| Admin access  | `sudo mysql` (no password; uses OS sudo) |

The app user `clinic_user` has `SELECT`, `INSERT`, and `UPDATE` privileges on `clinic_system.*`. It cannot run DDL (`CREATE`, `DROP`, `ALTER`) or `DELETE`; use the admin account for those.

---

## 1. Connect from the MySQL CLI

As the application user:

```bash
mysql -h localhost -P 3306 -u clinic_user -pclinic_pass clinic_system
```

or, to enter the password at the prompt:

```bash
mysql -h localhost -P 3306 -u clinic_user -p clinic_system
# when prompted for password, type: clinic_pass
```

Useful first queries:

```sql
SHOW TABLES;
SELECT * FROM doctors;
SELECT * FROM insurance_plans;
```

As the admin (for schema changes, user management, resets):

```bash
sudo mysql clinic_system
```

---

## 2. Connect with DBeaver

1. Open DBeaver (from this repo: `./manage-medibook.sh` → **3) Database & tools** → **10) Launch DBeaver**, or run `dbeaver` directly).
2. **Database → New Database Connection** (or the plug icon) → choose **MySQL** → **Next**.
3. Fill in:
   - **Host**: `localhost`
   - **Port**: `3306`
   - **Database**: `clinic_system`
   - **Username**: `clinic_user`
   - **Password**: `clinic_pass` (tick *Save password* if you like)
   - **URL**: `jdbc:mysql://localhost:3306/clinic_system`
4. If DBeaver asks to download the MySQL driver, accept.
5. Click **Test Connection** → **Finish**.
6. Expand `clinic_system` → **Tables** to browse `doctors`, `slots`, `patients`, `appointments`, `insurance_plans`, `invoices`, `notification_log`.

---

## 3. Connect from the Flask services

The Flask services read these defaults from each `services/<service>/config.py`:

| Environment variable | Default        |
| -------------------- | -------------- |
| `DB_HOST`            | `localhost`    |
| `DB_PORT`            | `3306`         |
| `DB_USER`            | `clinic_user`  |
| `DB_PASSWORD`        | `clinic_pass`  |
| `DB_NAME`            | `clinic_system` |

Override them by exporting variables before starting a service, for example:

```bash
export DB_HOST=localhost
export DB_PORT=3306
export DB_USER=clinic_user
export DB_PASSWORD=clinic_pass
export DB_NAME=clinic_system
```

Quick Python connection test using a service venv:

```bash
services/patient-service/.venv/bin/python - <<'PY'
import mysql.connector

conn = mysql.connector.connect(
    host="localhost",
    port=3306,
    user="clinic_user",
    password="clinic_pass",
    database="clinic_system",
)
cur = conn.cursor()
cur.execute("SELECT COUNT(*) FROM doctors")
print("doctors:", cur.fetchone()[0])
conn.close()
PY
```

---

## 4. Initialize, reset, and test from the manager

```bash
./manage-medibook.sh
```

Then go to **3) Database & tools**:

- **1) Show database status** — checks MySQL service, port, and app credentials.
- **2–4) Start / Stop / Restart MySQL**
- **5) Initialize database** — applies `schema.sql`, `sample_data.sql`, `clinic_user.sql`.
- **6) Reset database** — drops and recreates `clinic_system`.
- **7) Test app database connection**
- **8) Open MySQL shell** — choose the app user or admin.
- **9) Run a SQL file** from this `database/` folder.
- **10–11) Launch / Close DBeaver**

Quick status check from the command line:

```bash
./manage-medibook.sh status
```

Expected healthy output:

```text
[OK] App database connection OK (clinic_user@clinic_system)
```

---

## 5. Manual initialization (if needed)

From the project root:

```bash
sudo mysql < database/schema.sql
sudo mysql < database/sample_data.sql
sudo mysql < database/clinic_user.sql
```

> `schema.sql` only runs cleanly on an empty database. If the tables already exist, drop the database first (`./manage-medibook.sh` → **3 → 6 Reset database**) or run:

```bash
sudo mysql -e "DROP DATABASE IF EXISTS clinic_system;"
```

Then run the three files above.
