# Technical Architecture & Operational Runbooks (English Summary)

**Environment:** Multi-Tenant MSP & Modern Workplace Infrastructure (Proxmox VE, OPNsense, Windows Server, TrueNAS SCALE, Veeam, S3)  
**Objective:** Enterprise-grade network segmentation, hybrid identity management, redundant SAN/NAS storage, and ransomware-resilient Disaster Recovery (DRaaS).

---

## 1. Zero-Trust Network & 6-VLAN Design

To prevent lateral movement and isolate multi-tenant workloads, all traffic is routed and inspected through an **OPNsense firewall** with a strict *Default-Deny* policy:

* **VLAN 10 (`Management` – `10.10.10.0/24`):** Restricted to Proxmox VE management, Grafana/Prometheus monitoring, and ITSM ticketing. Accessible exclusively via encrypted **WireGuard VPN**.
* **VLAN 20 (`Shared-MSP` – `10.10.20.0/24`):** Central backup and storage services including Veeam Backup & Replication, Linux Hardened Repository, and MinIO S3 Object Storage.
* **VLAN 30 (`Customer-A` – `10.10.30.0/24`):** Production Windows environment (Active Directory Domain Controller, Print Server, SQL Database, and Hybrid-Joined Windows 11 endpoints).
* **VLAN 40 (`Customer-B` – `10.10.40.0/24`):** Isolated Linux and Docker application workloads with zero cross-tenant routing to Customer-A.
* **VLAN 50 (`Storage-SAN` – `10.10.50.0/24`):** Air-gapped storage backbone (no WAN gateway) dedicated to iSCSI SAN targets and SMB/NFS shares.
* **VLAN 60 (`Printers-IoT` – `10.10.60.0/24`):** Isolated network printers (LaserJet, Zebra label printers, Ricoh MFPs) with outbound WAN blocked; reachable solely from the Customer-A Print Server on ports `9100/TCP` and `631/TCP`.

---

## 2. Hybrid Modern Workplace & Identity Governance

* **Active Directory Tiering:** Administrative privileges are strictly separated into **Tier 0** (Domain Controllers), **Tier 1** (Member Servers), and **Tier 2** (Workstation Support) alongside hardened GPO baselines and LAPS.
* **Cloud Integration:** Synchronized with **Microsoft Entra ID** via Entra Connect, enforcing **Conditional Access + MFA** for remote logins and automated endpoint compliance/app deployment through **Microsoft Intune**.

---

## 3. Enterprise Storage & Ransomware-Resilient DRaaS

* **TrueNAS SCALE (`VLAN 50`):** Configured with **ZFS RAID-Z1** parity protection, providing CHAP-authenticated **iSCSI LUNs (SAN)** for Veeam/SQL workloads and AD-integrated **SMB3 shares (NAS)**.
* **3-2-1-1-0 Backup & S3 Object Lock:** Daily incremental backups stored on an immutable **Linux Hardened Repository (XFS)** with automated capacity-tier offloading to **S3 Object Storage** using **30-day WORM Object Lock**.
* **Disaster Recovery Runbook (`RTO < 15 min` | `RPO < 15 min`):** Tested failover procedure prioritizing DNS/AD Domain Controller recovery (`0–4 min`), followed by Storage/SQL verification (`5–9 min`), and Print/Application services (`10–14 min`).
# Technical Architecture & Operational Runbooks (English Summary)

**Environment:** Multi-Tenant MSP & Modern Workplace Infrastructure (Proxmox VE, OPNsense, Windows Server, TrueNAS SCALE, Veeam, S3)  
**Objective:** Enterprise-grade network segmentation, hybrid identity management, redundant SAN/NAS storage, and ransomware-resilient Disaster Recovery (DRaaS).

---

## 1. Zero-Trust Network & 6-VLAN Design

To prevent lateral movement and isolate multi-tenant workloads, all traffic is routed and inspected through an **OPNsense firewall** with a strict *Default-Deny* policy:

* **VLAN 10 (`Management` – `10.10.10.0/24`):** Restricted to Proxmox VE management, Grafana/Prometheus monitoring, and ITSM ticketing. Accessible exclusively via encrypted **WireGuard VPN**.
* **VLAN 20 (`Shared-MSP` – `10.10.20.0/24`):** Central backup and storage services including Veeam Backup & Replication, Linux Hardened Repository, and MinIO S3 Object Storage.
* **VLAN 30 (`Customer-A` – `10.10.30.0/24`):** Production Windows environment (Active Directory Domain Controller, Print Server, SQL Database, and Hybrid-Joined Windows 11 endpoints).
* **VLAN 40 (`Customer-B` – `10.10.40.0/24`):** Isolated Linux and Docker application workloads with zero cross-tenant routing to Customer-A.
* **VLAN 50 (`Storage-SAN` – `10.10.50.0/24`):** Air-gapped storage backbone (no WAN gateway) dedicated to iSCSI SAN targets and SMB/NFS shares.
* **VLAN 60 (`Printers-IoT` – `10.10.60.0/24`):** Isolated network printers (LaserJet, Zebra label printers, Ricoh MFPs) with outbound WAN blocked; reachable solely from the Customer-A Print Server on ports `9100/TCP` and `631/TCP`.

---

## 2. Hybrid Modern Workplace & Identity Governance

* **Active Directory Tiering:** Administrative privileges are strictly separated into **Tier 0** (Domain Controllers), **Tier 1** (Member Servers), and **Tier 2** (Workstation Support) alongside hardened GPO baselines and LAPS.
* **Cloud Integration:** Synchronized with **Microsoft Entra ID** via Entra Connect, enforcing **Conditional Access + MFA** for remote logins and automated endpoint compliance/app deployment through **Microsoft Intune**.

---

## 3. Enterprise Storage & Ransomware-Resilient DRaaS

* **TrueNAS SCALE (`VLAN 50`):** Configured with **ZFS RAID-Z1** parity protection, providing CHAP-authenticated **iSCSI LUNs (SAN)** for Veeam/SQL workloads and AD-integrated **SMB3 shares (NAS)**.
* **3-2-1-1-0 Backup & S3 Object Lock:** Daily incremental backups stored on an immutable **Linux Hardened Repository (XFS)** with automated capacity-tier offloading to **S3 Object Storage** using **30-day WORM Object Lock**.
* **Disaster Recovery Runbook (`RTO < 15 min` | `RPO < 15 min`):** Tested failover procedure prioritizing DNS/AD Domain Controller recovery (`0–4 min`), followed by Storage/SQL verification (`5–9 min`), and Print/Application services (`10–14 min`).
