# TrustTrap — Setup & Usage Guide

TrustTrap is a deliberately vulnerable **Windows Server 2022 Core** virtual machine for
ethical-hacking practice. It is built on an Ubuntu host with Packer + QEMU/KVM, and each
student gets a VM with a random set of at least five vulnerabilities, each with a unique
flag. It can run standalone on your laptop or be deployed into the SUASecLab lab.

This guide takes you from a clean Ubuntu install to attacking the VM yourself.

---

## 1. Host requirements

- Ubuntu 22.04+ — native, or **WSL2** on Windows 11 (`systemd=true`, `/dev/kvm` present)
- CPU with hardware virtualization (Intel VT-x / AMD-V)
- ~60 GB free disk, 8 GB+ RAM
- The build runs the VM with KVM, so nested virt / `/dev/kvm` must be available

Check KVM is usable:
```bash
ls -l /dev/kvm && egrep -c '(vmx|svm)' /proc/cpuinfo
```

---

## 2. Install the toolchain

```bash
sudo apt update
sudo apt install -y qemu-kvm qemu-utils libvirt-daemon-system libvirt-clients \
                    xorriso wget git python3-venv ruby

# Packer (HashiCorp apt repo)
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install -y packer
packer plugins install github.com/hashicorp/qemu

# evil-winrm (the attacker's WinRM client)
sudo gem install evil-winrm

# Python WinRM env (used by the generator to inject flags)
python3 -m venv ~/winrm-env
~/winrm-env/bin/pip install pywinrm

# Let your user run kvm/libvirt
sudo usermod -aG kvm,libvirt $USER   # log out/in afterwards
```

---

## 3. Get the project

```bash
git clone https://github.com/sanjaydharsans/Trusttrap_demo.git
cd Trusttrap_demo
```

---

## 4. Add the large files (kept out of git)

These are too big to commit and must be supplied once:

1. **Windows Server 2022 Evaluation ISO** → save as `iso/windows.iso`
   (Microsoft Evaluation Center — pick Server 2022, ISO, English.)
2. **VirtIO drivers** → `virtio-drivers/viostor/` and `virtio-drivers/NetKVM/`
   (from the `virtio-win.iso`; copy the `2k22/amd64` `viostor` and `NetKVM` files flat
   into those folders — you need `*.inf`, `*.sys`, `*.cat`, and NetKVM's `*.exe`.)
3. **Dependencies** — fetch the VC++ runtime:
   ```bash
   ./download-dependencies.sh      # downloads dependencies/vc_redist.x64.exe
   ```

---

## 5. Build the base image (one time, ~60-90 min)

```bash
packer build trusttrap.pkr.hcl
```

What happens: Windows installs unattended on a VirtIO disk (driver injected from a floppy),
WinRM comes up, the scripts install WSUS/IIS, create accounts, stage the escalation
prerequisites, remove Windows Defender (a training target runs no AV), and the vuln scripts
are uploaded. Result:
```
output/trusttrap_base.qcow2      <- the master image (read-only backing store)
```

---

## 6. Instructor perspective — generate and manage students

Each student VM is a thin **overlay** on the base, so it is created and reset instantly.

**Generate a student** (random >=5 vulns + unique flags):
```bash
./generate_student.sh 1
```
Produces:
- `student01_overlay.qcow2` — the student's disk (delta on the base)
- `config_student01.json` — the **hidden answer key** (which vulns, which flags)
- `flags_student01.txt`  — the flag list (for loading into the CTF / MongoDB)

**Inspect the answer key:**
```bash
cat config_student01.json
```

**Hand the VM to a student / start it for the exercise:**
```bash
./deploy.sh 1
```

**Reset between students** (fresh, untouched VM):
```bash
./reset.sh 1
```

Port scheme per student N: WinRM on host port `15985 + N`, VNC on `127.0.0.1:590N`.
Admin account (instructor only): `Administrator` / `Packer1234!`.

---

## 7. Hacker perspective — the intended attack path

Start the target, then work it the way a student would. (All of this is against your own
lab VM.)

**0. Deploy the target**
```bash
./deploy.sh 1          # WinRM reachable on 127.0.0.1:15986
```

**1. Recon** — find the open services. In the lab the VM is on an isolated network and you
scan for it from Kali; locally it is on `127.0.0.1`. Expect:
- `5985` WinRM, `445` SMB, `8530` WSUS, `80` IIS

**2. Foothold (V08 — weak WinRM credential)**
The `svc_monitor` account has a weak, guessable password (common word + year + symbol).
Guess/spray it, then log in:
```bash
evil-winrm -i 127.0.0.1 -u svc_monitor -p '<guessed-password>' -P 15986
```

**3. Enumerate and collect the low-privilege flags**
Each flag comes with a HINT pointing at the next step:
- **V06 — plaintext credentials:** `reg query "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon" /v DefaultPassword` and `type C:\inetpub\wwwroot\app\web.config`
- **V02 — unquoted service path:** look for services whose `ImagePath` has spaces and no quotes; read `C:\Program Files\Trusted\flag.txt`
- **V03 — PATH hijack:** `C:\Utils` is writable and first in `PATH`; read `C:\Utils\flag.txt`
- **V04 — LOLBin certutil:** `certutil -decode C:\TrustTrap\certs\update.cer out.txt`

**4. Privilege escalation to SYSTEM** (either path)
- **V05 — SeImpersonate:** confirm with `whoami /priv` (the account holds
  `SeImpersonatePrivilege`). Use a SeImpersonate escalation tool from your own toolkit
  (a "potato"-class tool such as PrintSpoofer or GodPotato) to obtain a SYSTEM shell.
  The Print Spooler service and the VC++ runtime the tool needs are already present.
- **V01 — WSUS (CVE-2025-59287):** the WSUS role is installed, unpatched, and reachable
  on `8530`. Research the CVE and use the appropriate public tooling to gain SYSTEM.

**5. Collect the SYSTEM-only flags**
Once you are `NT AUTHORITY\SYSTEM`:
- **V01:** `type C:\TrustTrap\flags\v01_flag.txt`
- **V05:** `type C:\TrustTrap\flags\v05_system_flag.txt`
- **V07 — WMI persistence:** enumerate `root\subscription` for a `CommandLineEventConsumer`;
  the flag is embedded in its command line.

**6. Submit** each flag to the CTF to score the vuln.

---

## 8. Vulnerability reference

| ID | Vulnerability | MITRE | Flag location | Needs |
|----|---------------|-------|---------------|-------|
| V01 | WSUS RCE (CVE-2025-59287) | - | `C:\TrustTrap\flags\v01_flag.txt` | SYSTEM |
| V02 | Unquoted service path | T1574.009 | `C:\Program Files\Trusted\flag.txt` | foothold |
| V03 | PATH binary planting | T1574.007 | `C:\Utils\flag.txt` | foothold |
| V04 | LOLBin (certutil) | T1218 | `C:\TrustTrap\certs\update.cer` | foothold |
| V05 | SeImpersonate -> SYSTEM | T1134.001 | `C:\TrustTrap\flags\v05_system_flag.txt` | SYSTEM |
| V06 | Plaintext credentials | T1552 | Winlogon reg + `web.config` | foothold |
| V07 | WMI persistence | T1546.003 | WMI `CommandLineEventConsumer` | SYSTEM |
| V08 | Weak WinRM credential | T1078 | the password itself | entry point |

Each student VM gets a random subset of at least five of these.

---

## 9. Deploy into SUASecLab (optional)

On the lab server (Packer + QEMU + libvirt), the base is deployed on an isolated
`hacking<NR>` network:
```bash
./deploy-trusttrap-libvirt.sh <running_number> <vnc_port> <vnc_password>
```
Then load the flags into the CTF database with the lab's `generate_queries.py`
(point it at `flags_studentNN.txt`).

---

## 10. Troubleshooting

- **Packer can't connect to WinRM:** the build uses NTLM (`winrm_use_ntlm = true`); make sure
  you didn't revert that. On WSL, a flaky VNC handshake on boot sometimes aborts the first
  attempt — just re-run `packer build`.
- **"No bootable device" / disk not found at install:** the VirtIO disk driver (`viostor`)
  must be on the floppy; check `virtio-drivers/viostor/` has `.inf/.sys/.cat`.
- **VM won't boot after build:** it is a **virtio** disk — always run it with
  `if=virtio` (never `if=ide`).
- **libvirt "permission denied" on the qcow2:** the image is under your home dir; grant
  `o+x` on the path and `o+r`/`o+rw` on the images, or move them under
  `/var/lib/libvirt/images/`.
- **Build on a mounted Windows drive fails (qcow2 lock):** build on the native Linux
  filesystem, not `/mnt/c` or `/mnt/d`.
- **Port already in use between runs:** `pkill -9 -f qemu-system-x86_64` before re-running.

---

*TrustTrap — Windows vulnerable VM for the SUASecLab ethical-hacking laboratory.*
