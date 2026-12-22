# Backup-Strategie (3-2-1-1-0), S3 Object Lock & DRaaS-Runbook

**Komponenten:** Veeam Backup & Replication, Linux Hardened Repository (XFS), MinIO / AWS S3 Object Storage, Proxmox ZFS Replication  
**Service Level Objectives:** **RPO (max. Datenverlust) ≤ 15 Minuten** | **RTO (Wiederanlaufzeit) ≤ 15 Minuten**

---

## 1. Umsetzung der 3-2-1-1-0 Backup-Regel

Um sowohl Hardwaredefekte als auch gezielte Ransomware-Angriffe abzuwehren, folgt das Backup-Konzept strikt dem Enterprise-Standard **3-2-1-1-0**:

* **3 Datenkopien:** Produktiv-VM + lokales Backup + Offsite-S3-Kopie.
* **2 verschiedene Speichermedien:** Produktiv-NVMe/ZFS-Pool + dediziertes Backup-Repository.
* **1 externe Offsite-Kopie:** Automatisierter **Capacity-Tier-Offload** in S3-kompatiblen Object Storage (MinIO / AWS S3).
* **1 unveränderbare Kopie (Immutable / WORM):** Aktiviertes **S3 Object Lock** (30 Tage) sowie **Linux Hardened Repository (XFS Reflink)** – selbst mit kompromittierten Admin-Zugangsdaten können Backups vor Ablauf der Aufbewahrungsfrist nicht gelöscht oder verschlüsselt werden.
* **0 Fehler durch automatisierte Prüfung:** Regelmäßige Wiederherstellungstests (**SureBackup-Prinzip**) sowie tägliche Überprüfung der Immutability-Flags mittels `s3_immutability_audit.py`.

---

## 2. DRaaS-Notfall-Runbook (Failover & Failback)

**Szenario:** Totalausfall der Produktivumgebung von `Customer-A` (z. B. Host-Hardwaredefekt oder kritische Systemstörung).

### Phase A: Notfall-Failover (Zielzeit: < 15 Minuten)
1. **Störungsbewertung & Ticket-Eröffnung:** Vorfall im ITSM-System (`Zammad/GLPI`) als *Priority 1 (Critical)* erfassen und Kunden informieren.
2. **Netzwerk-Umschaltung (OPNsense):** Virtuelle Routing- und VPN-Zielrouten für `VLAN 30` auf die DR-Instanzen umschalten.
3. **Reihenfolge beim Hochfahren der Replikate (Boot-Order):**
   * *Schritt 1 (Minute 0–4):* **Active Directory Domain Controller & DNS** (`10.10.30.10`) starten und `dcdiag` prüfen.
   * *Schritt 2 (Minute 5–9):* **TrueNAS Storage / SQL-Datenbank** verbinden und Datenbank-Konsistenz verifizieren.
   * *Schritt 3 (Minute 10–14):* **Print-Server & Applikationsserver** hochfahren; Erreichbarkeit über `Get-MSPInfrastructureAudit.ps1` bestätigen.
4. **Funktionsprüfung:** Anmeldung eines Test-Clients prüfen und Betriebsbereitschaft an den Kunden melden.

### Phase B: Geplanter Failback (Nach Wiederherstellung der Primärhardware)
1. **Delta-Synchronisation:** Geänderte Daten aus der DR-Umgebung zurück auf den wiederhergestellten Produktiv-Host replizieren.
2. **Wartungsfenster:** Kurzer geplanter Switchover außerhalb der Geschäftszeiten (ca. 5 Minuten), Abschalten der DR-Instanzen und Rückkehr in den Regelbetrieb.
