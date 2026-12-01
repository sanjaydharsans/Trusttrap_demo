packer {
  required_plugins {
    qemu = {
      source  = "github.com/hashicorp/qemu"
      version = ">= 1.1.0"
    }
  }
}

variable "cpus" {
  type    = number
  default = 1
}

variable "memory" {
  type    = number
  default = 4096
}

variable "disk_size" {
  type    = number
  default = 40960
}

variable "winrm_password" {
  type      = string
  default   = "Packer1234!"
  sensitive = true
}

source "qemu" "trusttrap" {
  vm_name          = "trusttrap_base.qcow2"
  output_directory = "/home/sanjay/trusttrap/output"
  format           = "qcow2"
  headless         = true

  cpus      = var.cpus
  memory    = var.memory
  disk_size = var.disk_size

  accelerator  = "kvm"
  machine_type = "pc"

  disk_interface = "ide"
  net_device     = "e1000"

  iso_url      = "/home/sanjay/trusttrap/iso/windows.iso"
  iso_checksum = "sha256:3e4fa6d8507b554856fc9ca6079cc402df11a8b79344871669f0251535255325"

  floppy_files = ["http/Autounattend.xml"]
  cd_files     = ["http/Autounattend.xml"]
  cd_label     = "cidata"

  disable_vnc  = true
  boot_command = []
  boot_wait    = "5s"

  communicator   = "winrm"
  winrm_username = "Administrator"
  winrm_password = var.winrm_password
  winrm_timeout  = "3h"
  winrm_use_ssl  = false
  winrm_insecure = true
  winrm_port     = 5985
}

build {
  sources = ["source.qemu.trusttrap"]

  provisioner "powershell" {
    scripts = [
      "scripts/01_base_setup.ps1",
      "scripts/02_disable_updates.ps1",
      "scripts/03_install_wsus.ps1",
      "scripts/04_install_iis.ps1",
      "scripts/05_users.ps1"
    ]
  }

  provisioner "file" {
    source      = "vulns/"
    destination = "C:/TrustTrap/vulns/"
  }
}
