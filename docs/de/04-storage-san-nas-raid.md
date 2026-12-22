# Enterprise Storage-Architektur: SAN, NAS & RAID (`VLAN 50`)

**Plattform:** TrueNAS SCALE (virtualisiert auf Proxmox VE)  
**Netzwerk-Isolation:** Dediziertes `VLAN 50` (`10.10.50.0/24`, ohne Default Gateway / ohne Internetzugang)  
**Ziel:** Trennung von Storage- und Client-Traffic sowie Ausfallsicherheit bei Festplattendefekten.

---

## 1. RAID-Konfiguration & ZFS-Storage-Pool

Zur Absicherung gegen physische Datenträgerausfälle wird ein **ZFS RAID-Z1** Verbund (vergleichbar mit RAID 5, jedoch inklusive End-to-End-Checksummen gegen *Silent Data Corruption*) eingesetzt:

* **Physische/Virtuelle Bestückung:** 4× Datenträger (je 50 GB im Lab-Aufbau) -> **150 GB nutzbare Kapazität + 50 GB Parität** (Ausfall eines beliebigen Datenträgers wird ohne Datenverlust toleriert).
* **ZFS-Features:** Aktivierte **LZ4-Komprimierung** für höheren Durchsatz sowie automatische **wöchentliche ZFS Scrubs** zur Überprüfung der Datenintegrität.
* **Getestetes Ausfallszenario (Resilvering):** Simulierter Festplattenausfall durch Trennen eines virtuellen Laufwerks in Proxmox, Einbinden eines Ersatzlaufwerks und dokumentierter **RAID-Rebuild (Resilvering)** im laufenden Betrieb.

---

## 2. Bereitstellung auf Block- und Dateiebene (SAN vs. NAS)

| Technologie | Protokoll | Zielsysteme | Anwendungsfall & Sicherheit |
| :--- | :--- | :--- | :--- |
| **SAN (Block-Level)** | **iSCSI** (`Port 3260/TCP`) | Veeam Backup Server (`VLAN 20`), SQL-Server (`VLAN 30`) | Bereitstellung dedizierter **LUNs** als lokale Volumes für hochperformante SQL-Datenbanken und Veeam-Repositories (abgesichert via **CHAP-Authentifizierung**). |
| **NAS (File-Level)** | **SMB3** (`Port 445/TCP`) | Windows 11 Clients & Print-/SQL-Server (`VLAN 30`) | Zentrale Abteilungs-Netzlaufwerke (`Verwaltung`, `Lager`, `IT`) mit **Active-Directory-Integration** und NTFS-ACLs nach dem Least-Privilege-Prinzip. |
| **NAS (File-Level)** | **NFSv4** (`Port 2049/TCP`) | Proxmox VE Host & Linux-Server (`VLAN 40`) | Zentrales ISO-Repository und Zielspeicher für Linux-Konfigurationssicherungen (IP-basierte Zugriffskontrolle). |
