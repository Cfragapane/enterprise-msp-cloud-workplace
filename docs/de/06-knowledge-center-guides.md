# Anwender-Guides & Knowledge Center (End-User Enablement)

**Zielgruppe:** Mitarbeitende von *Customer-A* (ohne tiefes IT-Vorwissen)  
**Zweck:** Verständliche Schritt-für-Schritt-Anleitungen zur Reduzierung wiederkehrender Helpdesk-Tickets und zur sicheren Nutzung im Homeoffice.

---

## 1. Sicher im Homeoffice arbeiten (WireGuard VPN & MFA)

1. Öffnen Sie auf Ihrem Firmen-Laptop das Programm **WireGuard** über das Taskleisten-Symbol unten rechts.
2. Wählen Sie das Profil **`Customer-A-Homeoffice`** und klicken Sie auf **Aktivieren**.
3. Sobald der Status auf **Aktiv** (grün) wechselt, stehen Ihnen Ihre gewohnten Netzlaufwerke (`P:\ Verwaltung`, `L:\ Lager`) und internen Anwendungen wie im Büro zur Verfügung.
4. *Hinweis zu Microsoft 365:* Beim Zugriff von außerhalb bestätigt die **Microsoft Authenticator App** auf Ihrem Smartphone Ihre Anmeldung per Zahlencode.

---

## 2. Netzwerkdrucker richtig auswählen (`VLAN 60`)

Alle Abteilungsdrucker werden beim Anmelden automatisch eingerichtet – Sie müssen keine IP-Adressen manuell eingeben:
* **`PRN-VERW-HP01`:** Standarddrucker für Dokumente in der Verwaltung (Duplex / Schwarz-Weiß voreingestellt).
* **`PRN-LAGER-ZEBRA01`:** Versand- und Paketlabels im Lager (bitte Etikettenformat `100x150 mm` nicht verändern).
* **`PRN-EG1-RICOH01`:** Großformat- und Farbdrucke sowie Scan-to-Mail im Erdgeschoss.

---

## 3. Verhalten bei verdächtigen E-Mails (Phishing-Schutz)

* Öffnen Sie **keine** unerwarteten Anhänge (`.zip`, `.exe`, `.html`) und geben Sie Ihr Passwort niemals auf verlinkten Webseiten ein.
* Leiten Sie verdächtige E-Mails direkt über den Button **„Phishing melden“** an den IT-ServiceDesk weiter – wir prüfen die Nachricht umgehend.
