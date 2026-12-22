# Kundenanalyse & IT-Modernisierungskonzept (Ist-/Soll-Analyse)

**Projekt:** Aufbau einer mandantenfähigen MSP- & Modern-Workplace-Infrastruktur  
**Kundenszenario:** Mittelständisches Unternehmen (*Customer-A*, ca. 45 Mitarbeitende in Verwaltung, Lager und IT)  
**Zielsetzung:** Ablösung einer historisch gewachsenen Einzelserver-Struktur durch eine hochverfügbare, segmentierte Hybrid-Cloud- und Storage-Architektur nach Enterprise-Standards.

---

## 1. Ausgangslage & Ist-Analyse (Identifizierte Schwachstellen)

Bei der Bestandsaufnahme der bestehenden Kundenumgebung wurden folgende kritische Risiken festgestellt:

| Bereich | Festgestellter Ist-Zustand | Technisches & wirtschaftliches Risiko |
| :--- | :--- | :--- |
| **Netzwerk & Security** | Flaches Single-Subnet-Netzwerk ohne VLAN-Trennung; Client-PCs, Server und Netzwerkdrucker kommunizieren ungefiltert miteinander. | Hohes Risiko für *Lateral Movement* bei Malware-Befall; veraltete Drucker-Firmware stellt ein direktes Einfallstor dar. |
| **Identity & Workplace** | Rein lokales Active Directory ohne MFA; Mitarbeitende arbeiten teilweise mit lokalen Administratorrechten; kein zentrales Mobile Device Management (MDM). | Anfälligkeit für Phishing und unkontrollierte Software-Installationen; fehlende Verwaltung von Homeoffice-Laptops. |
| **Storage & Datenhaltung** | Einzelne lokale Festplatten ohne zentrale Redundanz; Netzlaufwerke liegen direkt auf dem Domain Controller. | Single Point of Failure bei Festplattenausfall; Sicherheitsrisiko durch Vermischung von AD- und Dateidiensten. |
| **Backup & Desaster-Fall** | Unverschlüsselte Sicherung auf eine lokal angeschlossene USB-Festplatte; keine Offsite-Kopie und kein dokumentierter Notfallplan. | Totalverlust aller Unternehmensdaten bei Ransomware-Verschlüsselung, Brand oder Diebstahl; lange Ausfallzeiten (RTO > 48 Std.). |
| **Betrieb & Monitoring** | Rein reaktiver Support („Störung wird erst bemerkt, wenn der Kunde anruft“); keine zentrale Dokumentation oder CMDB. | Ungeplante Betriebsunterbrechungen und hohe Fehleranfälligkeit bei Wartungsarbeiten. |

---

## 2. Soll-Konzept & Zielarchitektur

Zur Behebung aller identifizierten Schwachstellen wird eine voll virtualisierte, mandantenfähige Infrastruktur auf Basis von **Proxmox VE** und **OPNsense** umgesetzt:

### A. Strikte Netzwerksegmentierung (6-VLAN-Design)
* **Trennung nach Schutzbedarf:** Aufteilung in *Management (`VLAN 10`)*, *Shared MSP Services (`VLAN 20`)*, *Customer-A (`VLAN 30`)*, *Customer-B (`VLAN 40`)*, *Storage/SAN (`VLAN 50`)* und *Printers/IoT (`VLAN 60`)*.
* **Zero-Trust-Firewalling:** Netzwerkdrucker (`VLAN 60`) erhalten keinen Internetzugang und sind ausschließlich für den zentralen Windows Print-Server über definierte Ports (`9100/TCP`, `631/TCP`) erreichbar.
* **Admin-Zugriff:** Administration erfolgt ausschließlich verschlüsselt über **WireGuard-VPN** und eine dedizierte Jump-Host-Umgebung.

### B. Hybrid Modern Workplace (Active Directory, Entra ID & Intune)
* **Least-Privilege & Tiering:** Trennung von täglichen Benutzerkonten und administrativen Konten (`Tier 0 / Tier 1 / Tier 2`); Härtung der Clients via Gruppenrichtlinien (GPOs).
* **Cloud-Integration:** Anbindung an **Microsoft Entra ID** via Entra Connect inklusive **Multi-Faktor-Authentifizierung (MFA)** und **Microsoft Intune** für automatisiertes Device-Compliance- und App-Management.

### C. Enterprise Storage: SAN, NAS & RAID (`VLAN 50`)
* **TrueNAS SCALE als dedizierte Storage-Plattform:** Einsatz eines **ZFS RAID-Z1** Verbunds zum Schutz vor Festplattenausfällen.
* **Protokolltrennung:** Bereitstellung von blockbasiertem **iSCSI-Storage (SAN)** für hochperformante Server-/Backup-Volumes sowie AD-integrierten **SMB-Shares (NAS)** für Abteilungsdaten.

### D. Unveränderbare Backups (3-2-1-1-0) & DRaaS
* **Veeam Backup & Replication:** Tägliche inkrementelle Sicherung aller VMs auf ein **Linux Hardened Repository** (XFS Immutability).
* **Offsite S3 Object Lock:** Automatische Auslagerung kritischer Backups in **S3-kompatiblen Object Storage (MinIO / AWS S3)** mit aktiviertem **Object Lock (WORM)** als Schutz gegen Ransomware.
* **Disaster Recovery (DRaaS):** Replizierung geschäftskritischer Server (AD DC, ERP/SQL) mit dokumentiertem Failover-Runbook (**RTO < 15 Minuten**).

### E. Automatisierung, Monitoring & ITSM
* **Proaktives Monitoring:** Echtzeit-Überwachung aller Hosts, Dienste und RAID-Pools via **Prometheus & Grafana**.
* **PowerShell & IaC:** Automatisierung wiederkehrender Prozesse (User-Onboarding, SQL-Backups, monatliche Audit-Reports) sowie reproduzierbare Bereitstellung mittels **Terraform & Ansible**.

---

## 3. Umsetzungsfahrplan (Projektphasen)

1. **Phase 1 – Netzwerk & Sicherheit:** Aufbau der Proxmox-Virtualisierung und Konfiguration der OPNsense-Firewall inklusive 6-VLAN-Routing und WireGuard-VPN.
2. **Phase 2 – Storage & Identität:** Bereitstellung von TrueNAS SCALE (RAID-Z1, iSCSI, SMB) sowie Aufbau des Active Directory Domain Controllers, Print-Servers und der Hybrid-Anbindung an Entra ID.
3. **Phase 3 – Backup, S3 & DRaaS:** Einrichtung von Veeam, MinIO S3 Object Lock und Durchführung eines dokumentierten Disaster-Recovery-Failover-Tests.
4. **Phase 4 – Automatisierung & Übergabe:** Aktivierung der PowerShell-/Python-Skripte, Grafana-Dashboards, ITSM-Ticketing und Übergabe der Betriebs- und Anwenderdokumentation.
