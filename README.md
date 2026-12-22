# Enterprise MSP & Modern Workplace Infrastructure (Home-Lab / Hybrid-Cloud)

## Executive Summary

This repository documents the end-to-end architecture, implementation, Infrastructure-as-Code (IaC), automation scripts, and operational runbooks of a **multi-tenant Managed Service Provider (MSP) & Modern Workplace infrastructure**.

Engineered to reflect real-world system house and enterprise IT operations, the lab simulates a complete customer modernization project—moving a mid-sized business (*Customer-A*) from a flat, single-server setup to a zero-trust, segmented hybrid-cloud architecture featuring redundant SAN/NAS storage, ransomware-resilient backups (3-2-1-1-0), and tested Disaster Recovery (DRaaS).

---

## Architecture Diagrams (Draw.io)

### 1. Zero-Trust Network & 6-VLAN Segmentation
> *Editable Draw.io source file: [`diagrams/01-network-topology.drawio`](diagrams/01-network-topology.drawio)*

![6-VLAN MSP Network Topology](diagrams/01-network-topology.png)

| VLAN ID | Network Name | Subnet | Gateway | Purpose & Hosted Workloads |
| :--- | :--- | :--- | :--- | :--- |
| **VLAN 10** | `Management` | `10.10.10.0/24` | `10.10.10.1` | Proxmox VE Web-UI, Prometheus, Grafana, ITSM/CMDB (accessible via WireGuard VPN only) |
| **VLAN 20** | `Shared-MSP` | `10.10.20.0/24` | `10.10.20.1` | Central MSP services: Veeam Backup & Replication, Linux Hardened Repo (XFS), MinIO/S3 |
| **VLAN 30** | `Customer-A` | `10.10.30.0/24` | `10.10.30.1` | Customer-A Production: Windows Server AD DC, DNS, Print Server, SQL DB, Win11 Clients |
| **VLAN 40** | `Customer-B` | `10.10.40.0/24` | `10.10.40.1` | Isolated Customer-B workloads: Hardened Linux app servers & Docker (zero traffic to VLAN 30) |
| **VLAN 50** | `Storage-SAN` | `10.10.50.0/24` | *None (Air-Gapped)* | TrueNAS SCALE (ZFS RAID-Z1), iSCSI SAN LUNs, SMB3 & NFSv4 shares (no WAN routing) |
| **VLAN 60** | `Printers-IoT` | `10.10.60.0/24` | `10.10.60.1` | Isolated network printers (HP LaserJet, Zebra Label, Ricoh MFP), WAN blocked |

---

### 2. Immutable Backup (3-2-1-1-0) & DRaaS Data Flow
> *Editable Draw.io source file: [`diagrams/02-backup-draas-flow.drawio`](diagrams/02-backup-draas-flow.drawio)*

![3-2-1-1-0 Backup & DRaaS Data Flow](diagrams/02-backup-draas-flow.png)

---

## Core Technical Pillars

1. **Zero-Trust Network Security & IoT Isolation**
   * **OPNsense Firewall:** Default-deny policy across all interfaces with granular inter-VLAN firewall rules and encrypted remote administration via **WireGuard VPN**.
   * **Printer Segmentation (`VLAN 60`):** Outbound internet traffic is completely blocked; end-user clients cannot communicate directly with printers and must print through the central Windows Print Server (`VLAN 30`) on ports `9100/TCP` and `631/TCP`.
2. **Hybrid Modern Workplace (`Active Directory`, `Entra ID` & `Intune`)**
   * **Identity Governance:** Structured Active Directory Organizational Units (OUs) enforcing the **Tiering Model (`Tier 0 / Tier 1 / Tier 2`)**, Least-Privilege access, LAPS, and hardened Group Policy Objects (GPOs).
   * **Cloud Integration:** Synchronized with **Microsoft Entra ID** via Entra Connect, enforcing **Conditional Access + MFA** for external logins and automated endpoint compliance/app deployment via **Microsoft Intune**.
3. **Enterprise Storage: SAN, NAS & RAID (`VLAN 50`)**
   * **TrueNAS SCALE:** Configured with **ZFS RAID-Z1** parity redundancy, providing CHAP-authenticated **iSCSI LUNs (SAN)** for Veeam/SQL workloads and AD-integrated **SMB3 shares (NAS)** with NTFS ACLs.
4. **Ransomware-Resilient Backup & DRaaS (`RTO < 15 min` | `RPO < 15 min`)**
   * **3-2-1-1-0 Strategy:** Incremental backups stored on an immutable **Linux Hardened Repository (XFS Reflink)** with automated capacity-tier offloading to **S3 Object Storage** protected by **30-day Compliance Object Lock (WORM)**.
   * **Tested Failover Runbook:** Documented recovery order prioritizing AD DS/DNS (`0–4 min`), Storage/SQL (`5–9 min`), and Print/App servers (`10–14 min`).
5. **Infrastructure as Code (IaC), Automation & Monitoring**
   * **Terraform & Ansible:** Automated provisioning of S3 Object Lock buckets (`s3_immutable_backup.tf`) and Linux server hardening (`harden_linux.yml`).
   * **PowerShell, Python & Bash:** Automated user/printer onboarding, infrastructure health audits, SQL backup retention, S3 immutability compliance checks, and CSV/DB reconciliation.
   * **Observability:** Containerized monitoring stack (`Prometheus`, `Grafana`, `Uptime Kuma`) deployed via Docker Compose.

---

## Real-World Troubleshooting & Engineering Lessons Learned

Complex enterprise environments frequently encounter edge cases during implementation and failover scenarios. Below are key operational challenges addressed in this architecture:

### 1. Storage Latency & Asymmetric Routing (`VLAN 50` SAN)
* **Issue:** Routing iSCSI block storage traffic through a layer-3 firewall introduces latency, CPU bottlenecks, and potential TCP session resets due to asymmetric routing paths.
* **Resolution:** Designed `VLAN 50` as a non-routed, air-gapped storage network with no default gateway. Backup (`Veeam`) and database (`SQL`) servers connect via a dedicated secondary virtual NIC directly inside `VLAN 50` with Jumbo Frames (`MTU 9000`) enabled.

### 2. Network Printers Failing in Segmented VLANs (`VLAN 60`)
* **Issue:** Isolating printers into a separate VLAN breaks broadcast-based discovery protocols (WSD/mDNS), and blocking outbound internet access can cause certain MFPs to stall during startup or status polling.
* **Resolution:** Disabled WSD discovery, configured static DHCP reservations (`10.10.60.11–13`), and bound all printers to the central Windows Print Server (`VLAN 30`) via standard TCP/IP ports (`9100/RAW`, `631/IPP`). Printers are mapped automatically to users via AD security groups and GPOs.

### 3. S3 Object Lock Configuration & Retention Conflicts (`Veeam` & `S3`)
* **Issue:** S3 Object Lock cannot be enabled retroactively on existing buckets, and setting bucket-level default retention periods higher than Veeam GFS policies causes capacity-tier offload jobs to fail.
* **Resolution:** Enforced `object_lock_enabled = true` at creation time using **Terraform**, delegated retention lifecycle management to Veeam, and scheduled daily compliance verification via `scripts/python/s3_immutability_audit.py`.

### 4. Hybrid Identity GPO vs. Intune Policy Precedence
* **Issue:** Migrating domain-joined endpoints to Hybrid Entra ID Join + Intune often triggers policy conflicts between legacy on-premises GPOs and Intune Configuration Profiles (e.g., BitLocker or Windows Update settings).
* **Resolution:** Audited and cleaned up legacy GPO baselines prior to cloud synchronization, separated workstation OUs cleanly, and documented clear policy ownership between on-premises AD and Intune.

### 5. Post-Failover DNS & Active Directory Dependencies (`DRaaS`)
* **Issue:** Booting dependent application or SQL servers simultaneously with the Domain Controller during a disaster recovery event results in authentication timeouts and cached stale DNS records.
* **Resolution:** Enforced a strict three-phase boot sequence in the DRaaS runbook—validating AD DS and DNS health (`dcdiag`) before mounting iSCSI storage volumes and starting application services.

---

## Repository Structure

```text
enterprise-msp-cloud-workplace/
├── README.md                                      # Project overview, Draw.io diagrams & troubleshooting
├── diagrams/
│   ├── 01-network-topology.drawio                 # Editable 6-VLAN network diagram
│   ├── 01-network-topology.png                    # Rendered network diagram
│   ├── 02-backup-draas-flow.drawio                # Editable 3-2-1-1-0 backup & DRaaS diagram
│   └── 02-backup-draas-flow.png                   # Rendered backup & DRaaS diagram
├── docs/
│   ├── en/
│   │   └── architecture-and-runbooks.md           # English technical summary & runbooks
│   └── de/                                        # Detailed German consulting & operations docs
│       ├── 01-kundenanalyse-sollkonzept.md
│       ├── 02-netzwerk-vlan-printer.md
│       ├── 03-modern-workplace-hybrid.md
│       ├── 04-storage-san-nas-raid.md
│       ├── 05-backup-draas-runbook.md
│       └── 06-knowledge-center-guides.md
├── infrastructure-as-code/
│   ├── terraform/
│   │   └── s3_immutable_backup.tf                 # AWS S3 Object Lock & Zero-Trust bucket IaC
│   └── ansible/
│       └── harden_linux.yml                       # Automated Linux hardening playbook (SSH/UFW)
├── scripts/
│   ├── powershell/
│   │   ├── New-ADOnboardingUser.ps1               # Automated AD user, group & printer onboarding
│   │   ├── onboarding_template.csv                # HR CSV input template
│   │   ├── Get-MSPInfrastructureAudit.ps1         # Cross-VLAN health & service audit report
│   │   └── Backup-SQLDatabaseRetention.ps1        # Compressed SQL backup with retention cleanup
│   ├── python/
│   │   ├── s3_immutability_audit.py               # Verifies S3 Versioning & Object Lock status
│   │   └── csv_db_reconciliation.py               # HR vs. AD/DB data reconciliation & audit log
│   └── bash/
│       └── linux_health_and_s3_sync.sh            # Linux resource check & encrypted S3 config sync
└── monitoring-itsm/
    └── docker-compose.yml                         # Prometheus, Grafana & Uptime Kuma stack
    └── docker-compose.yml                         # Prometheus, Grafana & Uptime Kuma stack
