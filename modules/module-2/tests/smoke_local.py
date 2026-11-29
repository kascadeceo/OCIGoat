#!/usr/bin/env python3
"""Exercise an isolated synthetic PHP/MySQL pair. No cloud credentials or calls.

Build the local app image first. This creates and removes ONLY unique containers
and a dedicated Docker network belonging to this invocation. Existing containers
are never selected or modified. HTTP smoke checks do not replace browser checks.
"""
import argparse
import http.cookiejar
import json
import subprocess
import time
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import HTTPCookieProcessor, build_opener, Request, urlopen
import uuid


def docker(*args):
    return subprocess.check_output(["docker", *args], text=True).strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--image", default="ocigoat-restoration-m2:local")
    parser.add_argument("--database-image", default="mysql:8.0")
    args = parser.parse_args()
    prefix = "ocigoat-m2-test-" + uuid.uuid4().hex[:12]
    network, db, app = prefix + "-net", prefix + "-db", prefix + "-app"
    owned = []
    checks = []
    network_created = False
    try:
        docker("network", "create", network)
        network_created = True
        docker("run", "-d", "--name", db, "--network", network,
               "--tmpfs", "/var/lib/mysql:rw,size=1073741824",
               "-e", "MYSQL_ALLOW_EMPTY_PASSWORD=yes", "-e", "MYSQL_ROOT_HOST=%",
               "-e", "MYSQL_DATABASE=hr_payroll", args.database_image)
        owned.append(db)
        docker("run", "-d", "--name", app, "--network", network,
               "-p", "127.0.0.1::80", "-e", "DB_HOST=" + db,
               "-e", "DB_USER=root", "-e", "DB_PASSWORD=", args.image)
        owned.append(app)
        port = json.loads(docker("inspect", app))[0]["NetworkSettings"]["Ports"]["80/tcp"][0]["HostPort"]
        base = "http://127.0.0.1:" + port
        for attempt in range(120):
            try:
                with urlopen(base + "/login.php", timeout=2) as response:
                    if response.status == 200:
                        break
            except (OSError, URLError):
                pass
            time.sleep(1)
        else:
            raise AssertionError("Application startup timed out")
        checks.append("fresh_database_seed_and_login_page")

        def sql(query):
            return docker("exec", db, "mysql", "--user=root", "--batch", "--skip-column-names", "--execute=" + query)

        count = sql("SELECT COUNT(*) FROM hr_payroll.users")
        assert count == "12", count
        assert sql("SELECT version FROM hr_payroll.ocigoat_seed") == "1"

        def login(user, password):
            client = build_opener(HTTPCookieProcessor(http.cookiejar.CookieJar()))
            data = urlencode({"username": user, "password": password, "submit": "Login"}).encode()
            with client.open(base + "/login.php", data=data, timeout=10) as response:
                assert response.status == 200
                assert "/login.php" not in response.url, "Login was rejected"
                return client, response.url

        pages = {
            "admin": ("admin123", "admin", ["admin-index.php", "complaints.php", "payslips.php", "leave-application.php", "reimbursement.php"]),
            "hr_user": ("hr123456", "superadmin", ["superadmin-index.php", "user-settings.php", "payslips.php", "leave-application.php"]),
            "jsmith": ("password1", "user", ["index.php", "complaints.php", "payslips.php", "leave-application.php", "reimbursement.php"]),
        }
        for username, (password, section, routes) in pages.items():
            client, location = login(username, password)
            assert "/" + section + "/" in location, location
            for route in routes:
                with client.open(base + "/" + section + "/" + route, timeout=10) as response:
                    assert response.status == 200
                    assert b"Fatal error" not in response.read()
            checks.append("normal_login_pages_" + username)
        client, location = login("admin' -- ", "not-the-password")
        assert "/admin/" in location
        checks.append("intentional_sql_injection_retained")
        client, _ = login("jsmith", "password1")
        data = urlencode({"subject": "Synthetic local smoke", "complaint": "Synthetic local complaint"}).encode()
        with client.open(base + "/user/complaint-apply.php", data=data, timeout=10) as response:
            assert response.status == 200
        assert sql("SELECT COUNT(*) FROM hr_payroll.complaints WHERE subject='Synthetic local smoke' AND complaint=description") == "1"
        checks.append("normal_employee_complaint_submission")
        boundary = "ocigoat-" + uuid.uuid4().hex
        body = b""
        for field, value in {"category": "travel", "amount": "10", "description": "Synthetic smoke"}.items():
            body += ("--" + boundary + '\r\nContent-Disposition: form-data; name="' + field + '"\r\n\r\n' + value + "\r\n").encode()
        body += ("--" + boundary + '\r\nContent-Disposition: form-data; name="receipt"; filename="synthetic-smoke.php"\r\nContent-Type: application/octet-stream\r\n\r\n').encode()
        body += b'<?php echo "OCIGOAT_SYNTHETIC_UPLOAD_SMOKE"; ?>\r\n'
        body += ("--" + boundary + "--\r\n").encode()
        request = Request(base + "/user/reimbursement.php", data=body,
                          headers={"Content-Type": "multipart/form-data; boundary=" + boundary})
        with client.open(request, timeout=10) as response:
            assert response.status == 200
        with client.open(base + "/admin/uploads/synthetic-smoke.php", timeout=10) as response:
            assert response.read() == b"OCIGOAT_SYNTHETIC_UPLOAD_SMOKE"
        checks.append("intentional_php_upload_retained")
        docker("restart", app)
        port = json.loads(docker("inspect", app))[0]["NetworkSettings"]["Ports"]["80/tcp"][0]["HostPort"]
        base = "http://127.0.0.1:" + port
        for attempt in range(40):
            try:
                with urlopen(base + "/login.php", timeout=2) as response:
                    if response.status == 200:
                        break
            except (OSError, URLError):
                pass
            time.sleep(1)
        else:
            raise AssertionError("Restart timed out")
        assert sql("SELECT COUNT(*) FROM hr_payroll.users") == count
        assert sql("SELECT COUNT(*) FROM hr_payroll.complaints WHERE subject='Synthetic local smoke'") == "1"
        checks.append("restart_preserves_seed_and_user_changes")
        print(json.dumps({"passed": checks, "cloud_calls": False, "browser_verified": False}, indent=2))
    except BaseException:
        for container in owned:
            print("Local diagnostic for " + container)
            print(docker("logs", "--tail", "35", container))
        raise
    finally:
        for container in reversed(owned):
            docker("rm", "-f", container)
        if network_created:
            docker("network", "rm", network)


if __name__ == "__main__":
    main()
