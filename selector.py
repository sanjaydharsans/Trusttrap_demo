#!/home/sanjay/winrm-env/bin/python3
"""
selector.py — Per-student vulnerability selection and flag injection
Usage: python3 selector.py <student_id> <vm_host> [port] [password]
"""
import random, string, json, sys, base64, time
import winrm

VULN_REGISTRY = {
    "V01": {"name":"WSUS RCE (CVE-2025-59287)", "type":"Real CVE 2025",        "probability":0.70,
            "script":"v01_wsus.ps1",             "is_foothold":True,  "is_instant_system":True,  "is_low_priv":False},
    "V02": {"name":"Unquoted Service Path",      "type":"Hijack T1574.009",     "probability":0.80,
            "script":"v02_unquoted_service.ps1", "is_foothold":False, "is_low_priv":False},
    "V03": {"name":"PATH Binary Planting",       "type":"Hijack T1574.007",     "probability":0.80,
            "script":"v03_path_hijack.ps1",      "is_foothold":False, "is_low_priv":False},
    "V04": {"name":"LOLBin certutil",            "type":"LOLBin T1218",         "probability":0.75,
            "script":"v04_lolbin.ps1",           "is_foothold":False, "is_low_priv":False},
    "V05": {"name":"SeImpersonate+PrintSpoofer", "type":"Privesc T1134.001",    "probability":0.85,
            "script":"v05_seimpersonate.ps1",    "is_foothold":False, "is_low_priv":False, "requires_low_priv":True},
    "V06": {"name":"Plaintext Credentials",      "type":"Misconfig T1552",      "probability":0.85,
            "script":"v06_plaintext_creds.ps1",  "is_foothold":False, "is_low_priv":False},
    "V07": {"name":"WMI Persistence",            "type":"Post-exploit T1546",   "probability":0.75,
            "script":"v07_persistence.ps1",      "is_foothold":False, "is_low_priv":False, "requires_low_priv":True},
    "V08": {"name":"Weak WinRM",                 "type":"Misconfig T1078",      "probability":0.90,
            "script":"v08_winrm.ps1",            "is_foothold":True,  "is_low_priv":True},
}
MIN_VULNS = 5

def make_flag():
    return ''.join(random.choices(string.ascii_letters + string.digits, k=20))

def make_weak_password(path="data/top500.txt"):
    import random
    try:
        with open(path) as f:
            passwords = [l.strip() for l in f if l.strip() and not l.startswith('#')]
        base = random.choice(passwords)
    except Exception:
        base = random.choice(["password","welcome","monkey","dragon","summer"])
    # Complexity-valid but still a guessable weak password: "sunshine" -> "Sunshine2024!"
    suffix = random.choice(["2023","2024","2025","123","1"])
    return (base.capitalize() + suffix + "!")[:20]


def select_vulns():
    selected = {v: d for v, d in VULN_REGISTRY.items() if random.random() < d["probability"]}
    while len(selected) < MIN_VULNS:
        candidates = [v for v in VULN_REGISTRY if v not in selected]
        if not candidates:
            break
        chosen = random.choice(candidates)
        selected[chosen] = VULN_REGISTRY[chosen]
    has_low_priv  = any(VULN_REGISTRY[v].get("is_low_priv")       for v in selected)
    has_requires  = any(VULN_REGISTRY[v].get("requires_low_priv") for v in selected)
    if not has_low_priv and has_requires:
        print("  [selector] Force-adding V08 (escalation vulns need low-priv foothold)")
        selected["V08"] = VULN_REGISTRY["V08"]
    return selected

def run_ps(session, script):
    encoded = base64.b64encode(script.encode('utf-16-le')).decode('ascii')
    return session.run_cmd('powershell', ['-NonInteractive', '-EncodedCommand', encoded])

def connect_winrm(host, port, username, password, retries=12, delay=15):
    url = f'http://{host}:{port}/wsman'
    print(f"  Connecting to {url}...")
    for attempt in range(1, retries + 1):
        try:
            s = winrm.Session(url, auth=(username, password), transport='basic',
                              server_cert_validation='ignore',
                              operation_timeout_sec=60, read_timeout_sec=70)
            r = s.run_cmd('whoami')
            if r.status_code == 0:
                print(f"  Connected as: {r.std_out.decode().strip()}")
                return s
        except Exception as e:
            if attempt < retries:
                print(f"  Attempt {attempt}/{retries} failed. Retrying in {delay}s...")
                time.sleep(delay)
            else:
                raise RuntimeError(f"WinRM failed after {retries} attempts: {e}")

def inject_vuln(session, vid, flag):
    import winrm.exceptions, requests.exceptions
    script_path = r"C:\TrustTrap\vulns" + "\\" + VULN_REGISTRY[vid]["script"]
    try:
        result = run_ps(session, "& '" + script_path + "' -Flag '" + flag + "'")
        if result.status_code != 0:
            print("  WARNING " + vid + ": " + result.std_err.decode()[:200])
            return False
        return True
    except (requests.exceptions.ConnectionError, winrm.exceptions.WinRMTransportError):
        print("  (note: " + vid + " reset the WinRM connection - script applied on VM)")
        return True


def main(student_id, vm_host, vm_port=5985, admin_pass="Packer1234!"):
    print(f"\n{'='*55}")
    print(f" TrustTrap — Generating Student {student_id}")
    print(f"{'='*55}")

    selected = select_vulns()
    print(f"\n[1] Selected {len(selected)} vulns: {', '.join(sorted(selected))}")

    import datetime
    config = {
        "student_id": student_id,
        "vm_host":    vm_host,
        "generated":  datetime.datetime.utcnow().isoformat() + 'Z',
        "vulnerabilities": {}
    }

    for vid in sorted(selected):
        flag = make_weak_password() if vid == "V08" else make_flag()
        config["vulnerabilities"][vid] = {
            "name": VULN_REGISTRY[vid]["name"],
            "type": VULN_REGISTRY[vid]["type"],
            "flag": flag
        }

    print(f"\n[2] Connecting to VM at {vm_host}:{vm_port}...")
    session = connect_winrm(vm_host, vm_port, "Administrator", admin_pass)

    print(f"\n[3] Injecting vulnerabilities...")
    for vid in sorted(selected):
        flag = config["vulnerabilities"][vid]["flag"]
        print(f"  [{vid}] {VULN_REGISTRY[vid]['name']}...", end=' ', flush=True)
        ok = inject_vuln(session, vid, flag)
        config["vulnerabilities"][vid]["injected"] = ok
        print("✓" if ok else "FAILED")

    print(f"\n[4] Writing and downloading answer key...")
    config_json  = json.dumps(config, indent=2)
    config_path  = f"C:\\TrustTrap\\config_student{student_id}.json"
    json_b64     = base64.b64encode(config_json.encode('utf-8')).decode('ascii')
    run_ps(session, f"$d=[System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('{json_b64}')); Set-Content '{config_path}' $d -Encoding UTF8")
    result = run_ps(session, f"Get-Content '{config_path}' -Raw")
    with open(f"config_student{student_id}.json", 'w') as f:
        f.write(result.std_out.decode('utf-8', errors='replace'))
    run_ps(session, f"Remove-Item '{config_path}' -Force")
    print(f"  ✓ Saved locally: config_student{student_id}.json")
    print(f"  ✓ Deleted from VM")

    session.run_cmd('shutdown', ['/s', '/t', '10', '/f'])
    print(f"\n[5] VM shutdown initiated")
    print(f"\n{'='*55}")
    print(f" Student {student_id} COMPLETE → config_student{student_id}.json")
    print(f"{'='*55}\n")

if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: python3 selector.py <student_id> <vm_host> [port] [password]")
        sys.exit(1)
    main(
        sys.argv[1].zfill(2),
        sys.argv[2],
        int(sys.argv[3]) if len(sys.argv) > 3 else 5985,
        sys.argv[4]      if len(sys.argv) > 4 else "Packer1234!"
    )
