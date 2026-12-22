# Modern Workplace & Hybrid Identity (Active Directory, Entra ID & Intune)

**Komponenten:** Windows Server 2022/2025 (AD DS, DNS, DHCP, Print Services), Microsoft Entra Connect, Microsoft Entra ID, Microsoft Intune, Windows 11 Enterprise  
**Ziel:** Bereitstellung einer sicheren, zentral verwalteten Arbeitsplatzumgebung für Büro- und Homeoffice-Mitarbeitende nach dem Least-Privilege-Prinzip.

---

## 1. Active Directory Design & Tiering-Modell

Um zu verhindern, dass kompromittierte Arbeitsplatzrechner zur Übernahme der gesamten Domäne führen, wird eine strikte **OU-Struktur** nach dem Microsoft-Tiering-Modell umgesetzt:

```text
DC=customer-a,DC=local
├── OU=Admin-Tiering
│   ├── OU=Tier0-DomainAdmins      # Ausschließlich Anmeldung an Domain Controllern
│   ├── OU=Tier1-ServerAdmins      # Verwaltung von Member-Servern (SQL, Print, Veeam)
│   └── OU=Tier2-HelpdeskAdmins    # Client-Support & Passwort-Resets (kein Server-Login!)
├── OU=Customer-A
│   ├── OU=Users
│   │   ├── OU=Verwaltung
│   │   ├── OU=Lager
│   │   └── OU=IT
│   ├── OU=Workstations            # Windows 11 Hybrid-Joined Clients
│   └── OU=Groups
│       ├── OU=Security-Groups     # Berechtigungen für TrueNAS SMB & VLAN 60 Drucker
│       └── OU=M365-Licensing      # Gruppenbasierte Lizenzierung für Entra ID
└── OU=Servers
    ├── OU=DomainControllers
    └── OU=ApplicationServers
```

---

## 2. Gehärtete Gruppenrichtlinien (GPO-Baseline)

Für alle Arbeitsplätze und Server gelten folgende verbindliche Sicherheitsrichtlinien:
* **Keine lokalen Adminrechte:** Endanwender arbeiten standardmäßig ohne lokale Administratorrechte; administrative Aufgaben erfolgen über dedizierte Tier-2-Konten (LAPS – *Local Administrator Password Solution* aktiv).
* **SMB-Signing & NTLMv1-Deaktivierung:** Erzwingen von SMB-Signierung zum Schutz vor Man-in-the-Middle-Angriffen im Netzwerk.
* **Netzlaufwerke & Drucker-Mapping:** Automatische Bereitstellung der TrueNAS-Abteilungslaufwerke (`\\10.10.50.10\...`) und der zugewiesenen Netzwerkdrucker (`\\PRINTSRV-01\...`) beim Login.
* **Windows Defender & BitLocker:** Erzwingen der Festplattenverschlüsselung für mobile Laptops und automatische Speicherung der Wiederherstellungsschlüssel im Active Directory / Entra ID.

---

## 3. Hybrid-Cloud-Anbindung (Entra ID & Microsoft Intune)

Für modernes Arbeiten im Homeoffice wird das lokale Active Directory mit der Microsoft Cloud verknüpft:

1. **Microsoft Entra Connect (Password Hash Sync):** Synchronisation der Benutzerkonten aus `OU=Customer-A` in den Microsoft-365-Tenant (`@customer-a.de`).
2. **Conditional Access & MFA:**
   * Verpflichtende **Multi-Faktor-Authentifizierung (MFA)** bei Anmeldungen außerhalb des Firmennetzwerks (`VLAN 30`).
   * Blockierung veralteter Authentifizierungsprotokolle (*Legacy Authentication*).
3. **Modern Endpoint Management (Microsoft Intune):**
   * **Hybrid Entra ID Join** für Windows-11-Clients.
   * **Compliance-Richtlinien:** Zugriff auf Unternehmensdaten (Exchange Online, SharePoint, Teams) nur von Geräten mit aktiviertem BitLocker, aktuellem Windows-Patchstand und aktivem Virenschutz.
   * **App-Deployment:** Automatisierte Verteilung von Standard-Software (Microsoft 365 Apps, WireGuard VPN Client, Unternehmensbrowser-Konfiguration) ohne manuellen Eingriff vor Ort.
