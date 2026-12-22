# Netzwerkarchitektur, Firewall-Regelwerk & Drucker-Isolation

**Komponenten:** Proxmox VE (Linux Bridges / VLAN-Aware), OPNsense Firewall, WireGuard VPN, Windows Print-Server, CUPS Print-Simulator  
**Ziel:** Strikte Mandantentrennung (Multi-Tenancy) sowie Absicherung typischer Schwachstellen im Bereich Storage und Netzwerkdrucker.

---

## 1. IP- und VLAN-Adressplan (6-VLAN-Segmentierung)

Auf dem Proxmox-Host kommt eine VLAN-fähige virtuelle Bridge (`vmbr0`, *VLAN-aware*) zum Einsatz. Das Inter-VLAN-Routing wird zentral über **OPNsense** gesteuert:

| VLAN ID | Name | Subnetz | Gateway (OPNsense) | DHCP | Sicherheitsstufe & Beschreibung |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **VLAN 10** | `Management` | `10.10.10.0/24` | `10.10.10.1` | Nein | **Höchste Schutzstufe:** Proxmox Web-UI, Grafana, Prometheus, ITSM. Zugriff nur via WireGuard-VPN. |
| **VLAN 20** | `Shared-MSP` | `10.10.20.0/24` | `10.10.20.1` | Nein | Zentrale MSP-Dienste: Veeam Backup Server, Linux Hardened Repo, MinIO S3 Storage. |
| **VLAN 30** | `Customer-A` | `10.10.30.0/24` | `10.10.30.1` | Ja (AD) | Produktivnetz Kunde A: Active Directory DC, Print-Server, SQL-DB, Windows 11 Clients. |
| **VLAN 40** | `Customer-B` | `10.10.40.0/24` | `10.10.40.1` | Nein | Isoliertes Kundennetz B: Linux-Webserver & Docker-Apps (0 % Traffic zu VLAN 30). |
| **VLAN 50** | `Storage-SAN` | `10.10.50.0/24` | *Kein Gateway* | Nein | Reines Storage-Backbone (TrueNAS SCALE): iSCSI-SAN & SMB/NFS. Komplett ohne Internetzugang. |
| **VLAN 60** | `Printers-IoT` | `10.10.60.0/24` | `10.10.60.1` | Statisch | Isoliertes Drucker-Netzwerk (LaserJet, Zebra-Etiketten, Ricoh MFP). Kein WAN-Zugriff. |

---

## 2. OPNsense Firewall-Matrix (Zero-Trust-Prinzip)

Standardmäßig gilt auf allen Interfaces **`Deny All`** (alles, was nicht explizit erlaubt ist, wird verworfen und protokolliert):

| Quelle (Source) | Ziel (Destination) | Ports / Protokolle | Aktion | Begründung |
| :--- | :--- | :--- | :--- | :--- |
| `WireGuard VPN` | `VLAN 10 (Management)` | `443/TCP, 22/TCP, 8006/TCP` | **ALLOW** | Verschlüsselte Fernwartung durch Administratoren. |
| `VLAN 30 (Print-Server)` | `VLAN 60 (Printers)` | `9100/TCP (RAW), 631/TCP (IPP), 161/UDP (SNMP)` | **ALLOW** | Nur der zentrale Print-Server darf Druckjobs senden und Toner-/Statusdaten abfragen. |
| `VLAN 30 (Clients)` | `VLAN 60 (Printers)` | `ANY` | **BLOCK** | Verhindert direkte Zugriffe auf unsichere Drucker-Webinterfaces durch Endanwender. |
| `VLAN 60 (Printers)` | `WAN / Alle anderen VLANs` | `ANY` | **BLOCK** | Verhindert unkontrollierte Cloud-Verbindungen und *Lateral Movement* bei kompromittierten Druckern. |
| `VLAN 20 (Veeam)` | `VLAN 30 / VLAN 40` | `22/TCP, 445/TCP, 6160-6162/TCP` | **ALLOW** | Agentenbasierte und agentenlose Datensicherung der Kunden-VMs. |
| `VLAN 30 (Customer-A)` | `VLAN 40 (Customer-B)` | `ANY` | **BLOCK** | Strikte Mandantentrennung (Multi-Tenancy). |

---

## 3. Umsetzung der Drucker-Simulation & Print-Server-Architektur (`VLAN 60`)

Um verschiedene Gerätetypen im Systemhaus-Alltag realistisch abzubilden, werden im `VLAN 60` drei typische Unternehmensdrucker über einen gehärteten Linux-CUPS-Container simuliert und über den Windows Print-Server (`10.10.30.12`) eingebunden:

1. **`PRN-VERW-HP01` (`10.10.60.11`):** Abteilungs-Laserdrucker Verwaltung (Protokoll: Standard TCP/IP Port `9100`, Duplex-Standard).
2. **`PRN-LAGER-ZEBRA01` (`10.10.60.12`):** Industrieller Etiketten- & Versanddrucker im Lager (Protokoll: RAW / ZPL-Emulation auf Port `9100`).
3. **`PRN-EG1-RICOH01` (`10.10.60.13`):** Multifunktionssystem (MFP) mit IPP-Unterstützung (Port `631`) und SNMPv3-Statusüberwachung.

* **Verteilung an Clients:** Die Zuweisung an die Windows-11-Arbeitsplätze erfolgt vollautomatisch über **Gruppenrichtlinien (GPOs)** auf Basis der AD-Sicherheitsgruppen (`GS_Printer_*`), die bereits beim User-Onboarding (`New-ADOnboardingUser.ps1`) vergeben werden.
