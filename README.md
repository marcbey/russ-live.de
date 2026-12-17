# Russ Live

Rails-Anwendung für den Relaunch von `russ-live.de`. Die Anwendung verwendet Ruby
`4.0.10` über `mise` und Rails `8.1.4.1`.

## Wichtig

- Dieses Projekt ist getrennt von `stuttgart-live`.
- Es verändert keine Dateien, Routen oder Assets der bestehenden Stuttgart-Live-App.
- In Production liest es Stuttgarts Primärdatenbank nur read-only und nutzt dasselbe Active-Storage-Volume.
- Russ-eigene Domain-Daten, Queue, Cache und Cable sind eigene Russ-Live-Datenbanken und werden nicht mit Stuttgart geteilt.
- Benutzer und Passwörter bleiben in Stuttgart Live; Russ Live speichert nur eigene Sessions und Login-Audit-Daten.
- Die öffentlichen Rails-Seiten liefern die vormals statischen Russ-Live-Seiten aus.
- Der bisherige statische Prototyp wurde entfernt. Neue Arbeiten passieren ausschließlich in der Rails-App-Struktur.

## Voraussetzungen

- `mise`
- PostgreSQL 19
- Bun und Yarn für die generierten JavaScript- und CSS-Build-Schritte

Ruby-Befehle müssen über `mise` laufen, damit die in `mise.toml` festgelegte
Version verwendet wird.

## Setup

Beide Projekte verwenden lokal PostgreSQL 19 auf Port 5432. Auf einem neuen
Mac genügen `brew install postgresql@19` und `brew services start postgresql@19`.
Bei einer älteren Installation zuerst den gemeinsamen Cluster sichern und
migrieren. Der Wechsel betrifft auch die Stuttgart-Datenbank. Mit
`psql -d postgres -c 'SHOW server_version'` lässt sich der laufende Server prüfen.

```bash
mise exec -- bin/setup
```

Falls die Datenbank separat vorbereitet werden soll:

```bash
mise exec -- bin/rails db:prepare
```

Für lokale Entwicklung liest `russ-live` standardmäßig die lokale
Stuttgart-Live-Datenbank `stuttgart_live_de_development`. Diese Datenbank wird
nicht aus diesem Repository migriert; sie muss im benachbarten
`stuttgart-live.de`-Repository vorbereitet werden:

```bash
cd ../stuttgart-live.de
mise exec -- bin/rails db:prepare
```

Falls PostgreSQL lokal nicht über den Standard-Socket erreichbar ist, können die
Verbindungsdaten beim Start von `russ-live` überschrieben werden. Den
Produktions-Read-Only-Benutzer `russ_live_de_reader` solltest du lokal nur
setzen, wenn diese Rolle in deiner lokalen PostgreSQL-Instanz auch wirklich
existiert:

```bash
STUTTGART_LIVE_DB_HOST=127.0.0.1 \
STUTTGART_LIVE_DB_PORT=5432 \
STUTTGART_LIVE_DB_USER=dein_lokaler_postgres_user \
STUTTGART_LIVE_DB_PASSWORD=... \
mise exec -- bin/dev
```

Active Storage liest lokal standardmäßig aus `../stuttgart-live.de/storage`,
damit Bilder aus der gemeinsam genutzten Stuttgart-Datenbank gefunden werden.
Bei anderer Ordnerstruktur kann der Pfad überschrieben werden:

```bash
ACTIVE_STORAGE_ROOT=/pfad/zu/stuttgart-live.de/storage mise exec -- bin/dev
```

Russ Live hat zusätzlich eine eigene writable Datenbank für Russ-Domain-Modelle.
Lokal heißt sie standardmäßig `russ_live_development`; ihre Migrationen liegen
unter `db/russ_migrate` und werden über `db:prepare` aus diesem Repository
verwaltet. Falls PostgreSQL nicht mit dem aktuellen Systembenutzer laufen soll,
können `RUSS_DB_NAME`, `OPERATIONAL_DB_USER`, `RUSS_LIVE_OPERATIONAL_DB_PASSWORD`,
`DB_HOST` und `DB_PORT` gesetzt werden.

Die Authentifizierung nutzt die Stuttgart-Live-Benutzer (`admin` und `editor`),
legt Sessions aber in der Russ-Datenbank ab. Passwort-Reset und
Benutzerverwaltung bleiben in Stuttgart Live.

## Referenzenpflege

Referenzen werden als Russ-eigene Domain-Daten in der `russ`-Datenbank
verwaltet. Das Backend unter `/backend/references` bietet eine
stuttgart-live-inspirierte Inbox mit Liste, Suche, Statusfilter und
Editor-Panel. Pro Referenz gibt es einen eigenen Eventbild-ähnlichen Bildeditor
mit Ausschnitt und Zoom; auf `/referenzen` werden normale Referenzen als
quadratische Kacheln gezeigt. Referenzen werden automatisch nach Datum sortiert,
die aktuellsten stehen oben; das gilt auch für Slider-Referenzen. Im Slider-Tab
kann eine Referenz als
`Hauptprojekt / im Slider anzeigen` markiert werden. Diese Hauptprojekte
erscheinen im Referenzslider auf der Startseite und zusätzlich oben auf
`/referenzen`, aber nicht noch einmal im darunterliegenden Kachelgrid. Für den
Slider kann ein breites separates Slider-Bild gepflegt werden; fehlt es, fällt
die Ausgabe auf das normale Referenzbild zurück.

Gespeicherte Entwürfe können im Editor über `Veröffentlichen` direkt sichtbar
geschaltet werden. Danach erscheinen sie im Filter `Veröffentlicht` und auf der
öffentlichen Referenzseite.

Die Beschreibung wird getrennt für Deutsch und Englisch gepflegt; fehlt die
englische Beschreibung, zeigt die englische Seite die deutsche Beschreibung als
Fallback.

Auf `/services` wird kein Referenzslider mehr ausgegeben.

Bestehende Referenzen werden beim Einspielen der Russ-Migration als
veröffentlichte Startdaten übernommen. Neue Uploads werden im Rails-Storage
unter `storage/reference_images` abgelegt und über Russ Live ausgeliefert; die
readonly Stuttgart-Live-Datenbank bleibt davon unberührt. JPEG-, PNG- und
WebP-Uploads werden beim Speichern automatisch auf Webgröße komprimiert und als
WebP ausgeliefert.

Bereits gespeicherte Russ-Live-Uploads können nachträglich auf dieselbe
Webgröße gebracht werden:

```bash
mise exec -- bin/rails images:optimize_uploads
```

Der Task verarbeitet Referenz-, Slider-, Job-, Ansprechpartner- und Teambilder
im Russ-Live-Storage.

## Jobs, Ansprechpartner und Team

Jobs und Ansprechpartner werden ebenfalls als Russ-eigene Domain-Daten in der
`russ`-Datenbank gepflegt. Das Backend bietet dafür `/backend/jobs` und
`/backend/contacts`; beide Ansichten folgen der Referenzen-Inbox mit Liste,
Suche und Editor-Panel. Im Status-Dropdown oben neben „Speichern“ lässt sich der
Job auf `Aktiv`, `Inaktiv` oder `Unveröffentlicht` setzen. „Speichern“ übernimmt
die Auswahl zusammen mit den Änderungen, auch im Bild-Tab. Aktive Jobs sind mit
Detailseite und Bewerbung sichtbar. Inaktive Jobs bleiben ausgegraut auf der
öffentlichen Übersicht, ohne Link zur Detailseite. Ein optionaler Hinweis auf
Deutsch und Englisch (jeweils neben dem Titel, maximal 180 Zeichen), etwa
„Ab März wieder verfügbar“,
ersetzt dort „Aktuell nicht verfügbar“. Ohne englischen Hinweis wird der deutsche
verwendet. Unveröffentlichte Jobs erscheinen nur im Backend. Bei beiden Zuständen
ist die öffentliche Detailadresse nicht erreichbar; alle Inhalte bleiben erhalten.
Zum Reaktivieren `Aktiv` wählen und speichern. Neue Jobs sind zunächst
unveröffentlicht; intern bleibt dafür der bestehende Status `draft` erhalten.
Jobs haben außerdem mehrere Bereichs-Kategorien, eine optionale JOIN-Recruiting-URL
und verweisen auf einen Ansprechpartner.

Auf `/jobs` erscheinen aktive und inaktive Jobs. Die Bereichs-Kategorien werden
dort als Filter angeboten; Job-Detailseiten zeigen dagegen nur das ausgewählte
Profil, den hinterlegten Ansprechpartner und das Bewerbungsformular. Das Formular
bereitet eine E-Mail mit den persönlichen Angaben und den angekreuzten Angaben
zu Schule, Studium oder Erwerbsstatus vor. Mehrere Angaben sind möglich;
Bewerbungsunterlagen werden anschließend im eigenen E-Mail-Programm angehängt.
Die gesonderte Datenschutzinformation für Bewerberinnen und Bewerber steht unter
`/datenschutz/bewerber`. Sie ist bei jeder Stelle einmal unten im Bewerbungsformular direkt
vor `E-Mail vorbereiten` verlinkt. Der obere Bewerbungsbutton führt zu diesem Formular.
Die Links öffnen einen neuen Tab, damit bereits eingegebene Angaben erhalten
bleiben. Eine zusätzliche Einwilligungs-Checkbox gibt es nicht.
Job- und Ansprechpartnerbilder werden unter
`storage/job_images` beziehungsweise `storage/contact_images` abgelegt und beim
Upload ebenfalls als komprimierte WebP-Dateien gespeichert.

Job-Inhalte sind zweisprachig pflegbar. Neben den deutschen Hauptfeldern gibt
es im Job-Editor optionale englische Felder für Titel, Badge, Intro,
optionalen Text, Tätigkeitsfeld und Anforderungen. Wenn ein englisches Feld leer
bleibt, nutzt die englische öffentliche Seite automatisch den deutschen Inhalt
als Fallback.

Das Team wird unter `/backend/team_members` gepflegt. Dort können Name,
deutsche und englische Rolle sowie das Porträt bearbeitet werden. In der
ungefilterten Liste lässt sich die Reihenfolge per Drag-and-drop ändern; sie
wird direkt für die öffentliche Teamseite übernommen. Teamfotos liegen unter
`storage/team_member_images`.

## Seitenpflege

Über `Seite anschauen` neben `Zur Website` öffnet sich die zum Backend-Bereich
gehörende öffentliche Seite in einem neuen Tab. Bei veröffentlichten Jobs führt
der Button direkt zur ausgewählten Jobseite, bei Ansprechpartnern zur Jobübersicht.
Bei redaktionellen Seiten wird die ausgewählte Sprachversion geöffnet.
Änderungen müssen vorher gespeichert und gegebenenfalls veröffentlicht werden;
ungespeicherte Änderungen und Entwürfe erscheinen dort nicht.

Die redaktionellen Seiten `Kontakt`, `Impressum`, `Datenschutz`, `Bewerber-Datenschutz`, `AGB` und
`Jugendschutz` werden im Backend unter `/backend/pages` gepflegt. Jede Seite
gibt es getrennt für Deutsch und Englisch. `Speichern` legt Änderungen als
Entwurf ab; erst `Veröffentlichen` übernimmt sie auf die öffentliche Seite.
Über `Vorschau anzeigen` kann der aktuelle Entwurf vor dem Veröffentlichen
kontrolliert werden.

Die Rechtstexte für Impressum und Datenschutz entsprechen den gelieferten
Fassungen vom 9. November 2026, die Bewerberinformation der Fassung vom
6. November 2026. Die deutschen Texte wurden übernommen und für Englisch
übersetzt. Die englischen Übersetzungen wurden nicht gesondert vom
Datenschutzbeauftragten geliefert und sollten bei der inhaltlichen Abnahme
mitgeprüft werden.

Die zugehörige Datenmigration übernimmt die Texte einmalig in die gespeicherten
Seiten beider Sprachen. Auch schon vorhandene veröffentlichte Texte werden
aktualisiert; spätere Bearbeitungen im Backend bleiben maßgeblich. Bestehende
unveröffentlichte Entwürfe werden erhalten und als `Änderungen gespeichert`
angezeigt. Vor einer späteren Veröffentlichung solcher Entwürfe die neuen
Rechtstexte berücksichtigen, damit keine alte Fassung zurückkehrt. Bei lokalen
oder neuen Installationen ohne gespeicherte Seiten liefern die Vorlagen dieselben
Texte. Die Migration enthält dafür einen festen Stand unter `db/data`; dieser
wird bei späteren Textänderungen nicht nachträglich bearbeitet.

Die Textübernahme ändert weder Cookie-Laufzeiten noch die Aufbewahrung von
Server-Logs oder Bewerbungs-E-Mails. Die tatsächliche Log-Aufbewahrung und die
Löschung in Microsoft 365 müssen getrennt betrieblich geprüft werden.

Die Kontaktseite verwaltet Titel und Kontakttext als ein HTML-Feld.
Direkte Aktionen für Telefon, E-Mail und die VVS-Fahrplanauskunft stehen
vor dem längeren Text und dem Standortfoto.
Die Textkorrektur vom 26. November 2026 wird einmalig auch in gespeicherte
Kontaktseiten beider Sprachen übernommen. Dabei werden nur die bisherigen
Standortbeschreibungen und der zusätzliche Fahrplanhinweis ersetzt; andere
Inhalte und der Veröffentlichungsstatus bleiben erhalten.

## Mehrsprachigkeit

Die öffentlichen Frontend-Seiten werden über Rails I18n auf Deutsch und
Englisch ausgeliefert. Ohne gespeicherte Auswahl nutzt die App die im Browser
bevorzugte Sprache, sofern sie `de` oder `en` ist; andernfalls fällt sie auf
Deutsch zurück.

Nur die aktive Sprachwahl über DE/EN im Header speichert das Sprachcookie
`russ_live_locale` für drei Monate. Am Desktop erscheint der Hinweis bei Hover oder Tastaturfokus
an der Sprachauswahl. Mobil erscheint nach der aktiven Auswahl ein schließbarer
Hinweis, der beim nächsten Seitenwechsel wieder verschwindet.
Normale Seitenbesuche verlängern diese Frist nicht; die Browsersprache allein
setzt kein Sprachcookie. Das Cookie enthält nur die Sprachwahl, technisch
signiert und mit Ablaufdatum, und dient keinem weiteren Zweck.
Alte unsignierte Sprachcookies mit der bisherigen langen Laufzeit werden beim
nächsten Besuch gelöscht. Danach gilt die Browsersprache, bis erneut aktiv eine
Sprache gewählt wird. Ohne erneuten Besuch kann die Website ein bereits im
Browser gespeichertes Cookie nicht nachträglich entfernen.
Bestehende Links mit gültigem `locale`-Parameter (auch aus dem Backend) zeigen
die angegebene Sprache nur für diesen Aufruf, ohne sie zu speichern.
Dadurch bleiben die öffentlichen URLs sauber; es gibt keine lokalisierten Pfade
und keinen sichtbaren `locale`-Query-Parameter in den generierten Links.
Statische UI-, Marketing-, Presse-, Job- und Rechtstexte liegen in
`config/locales/de.yml` und `config/locales/en.yml`. Russ-eigene Domain-Inhalte
aus Referenzen, Ansprechpartnern und Jobs sowie angebundene Event-/Pressetexte
bleiben vorerst einsprachig aus den jeweiligen Datenquellen.

## Pressebilder aus Stuttgart Live

Der Pressebereich zeigt nur veröffentlichte Stuttgart-Live-Events, die über den
Haken „Auf Russ Live veröffentlichen“ freigegeben sind. Gehört ein freigegebenes
Presse-Event zu einer Veranstaltungsreihe, ergänzt Russ Live deren weitere auf
Stuttgart Live veröffentlichte Termine für Datum, Uhrzeit und Orte. Dafür müssen
nicht alle Vorstellungen einzeln für Russ Live angehakt werden. Entwürfe,
zukünftig freigeschaltete Events und andere Reihen werden nicht ergänzt.

Vergangene Termine bleiben
bis einschließlich des dritten Kalendertags nach dem Veranstaltungstag sichtbar
(Zeitzone Europe/Berlin). Ab dem vierten Tag entfallen sie automatisch aus der
Presseübersicht und den weiteren Terminen. Ohne verbleibenden Termin sind auch
die Künstlerseite und ihre Downloads nicht mehr erreichbar. Eine Reihe bleibt
bis drei Tage nach ihrer letzten Vorstellung verfügbar, auch wenn der für die
Presse freigegebene Einzeltermin bereits älter ist. Links und Status beziehen
sich auf die nächste beziehungsweise letzte noch sichtbare Vorstellung. Die Eventdaten
werden nicht gelöscht. Die Veranstaltungsslider auf Start- und Serviceseite
zeigen weiterhin nur bevorstehende Termine.

Bei mehreren sichtbaren Vorstellungen zeigt die Künstlerseite unter „Datum“
den Zeitraum vom ersten bis zum letzten Termin und unter „Uhrzeit“ den Hinweis
„Mehrere Vorstellungen“. Innerhalb desselben Monats wird der Zeitraum kompakt
geschrieben, zum Beispiel „10.-13. November 2026“. Bei einem Monats- oder
Jahreswechsel bleiben beide Daten vollständig. Liegen alle Vorstellungen am selben Tag, wird das
Datum nur einmal angezeigt. Einzeltermine behalten ihre konkrete Uhrzeit.
Bei Terminen in mehreren Städten steht unter „Location“ der Hinweis
„Verschiedene Städte“, bei unterschiedlichen Spielstätten in derselben Stadt
oder ohne Stadtangaben „Verschiedene Locations“. Unter „Termine und Locations“
werden alle sichtbaren Termine mit ihrer Spielstätte und der am Event hinterlegten
Stadt aufgeführt, einschließlich des Haupttermins. Jeder Eintrag unter diesem
Hinweis oder „Weitere Termine“ verlinkt auf die jeweilige Veranstaltungsseite
bei Stuttgart Live und öffnet sie in einem neuen Tab.

Pressebild-Galerie und ZIP enthalten ausschließlich Bilder des für die Presse
freigegebenen Events, zu dem auch der Pressetext gehört. Die ergänzten
Reihentermine liefern keine Bilder oder Pressetexte. Bilder anderer Shows desselben
Künstlers werden nicht beigemischt. Zuerst werden die im Stuttgart-Live-Tab
„Presse“ gepflegten Sliderbilder verwendet. Wenn für ein freigegebenes Event
keine Sliderbilder vorhanden sind, verwendet Russ Live stattdessen das Eventbild
aus dem Tab „Eventbild“ zusätzlich zum Header als Pressebild und nimmt es in das
ZIP auf. Ohne angehängte Slider- oder Eventbilder wird kein Bilder-Download
angeboten.

## Entwicklung starten

```bash
mise exec -- bin/dev
```

Die Anwendung läuft danach standardmäßig unter `http://127.0.0.1:3001`.
Beim Rails-Start werden zuerst die in `Gemfile.lock` festgelegten Bibliotheken
aktiviert. So lädt auch die anschließende Staging-Prüfung die passende
`json`-Version, wenn lokal mehrere Versionen installiert sind.

Öffentliche Seiten laden die `frontend`-Bundles, Login und Backoffice die
`backend`-Bundles. Die Einstiegspunkte liegen unter `app/javascript` und
`app/assets/stylesheets`; nur Tokens, Grundelemente, Formularfelder und
Meldungen werden über `shared.css` gemeinsam verwendet. Neue
Stimulus-Controller werden im passenden Manifest unter
`app/javascript/controllers/frontend.js` oder `backend.js` registriert.
`bin/dev` überwacht beide JavaScript-Einstiege und beide CSS-Builds.
Die lokalen Schriftdateien werden auf beiden Oberflächen ausgeliefert.

## Checks

```bash
mise exec -- bin/ci
```

`bin/ci` bündelt die relevanten Tests, Security-Checks und Linter.
Die Gem-Sicherheitsprüfung aktualisiert vorher ihre Meldungsdatenbank, damit
lokale Prüfungen dieselben aktuellen Hinweise wie GitHub berücksichtigen.

Die vollständige Prüfung benötigt eine laufende Docker-Engine, weil die
Staging-Tests darin vorübergehende PostgreSQL-Datenbanken starten. Unter macOS
kann dafür zum Beispiel [Colima](https://colima.run/docs/installation/) verwendet
werden:

```bash
brew install colima docker
colima start --profile russ-ci --cpus 2 --memory 2 --disk 6 --root-disk 8 \
  --mount none --ssh-config=false --activate=false

DOCKER_CONTEXT=colima-russ-ci mise exec -- bin/ci
```

Die Deployment-Prüftests reichen die laufende Ruby-Version und das
mise-Installationsverzeichnis automatisch an ihre Unterprozesse weiter. So
funktionieren sie auch in temporären Ordnern mit eigenem Benutzerverzeichnis;
zusätzliche `MISE_*`-Angaben beim Testaufruf sind nicht erforderlich.
Das Colima-Profil teilt keine lokalen Ordner mit den Testcontainern und lässt
sich nach den Tests mit `colima stop --profile russ-ci` stoppen.

Für die Tastatur-, Dialog- und mobilen Layoutregressionen zusätzlich mit
installiertem Chrome ausführen:

```bash
yarn build && yarn build:css
mise exec -- bin/rails test:system
```

Die Systemtests verwenden pro Test eine frische Browser-Sitzung. Dadurch bleiben
Cookies und Browserspeicher getrennt, auch mit Chrome 158, dessen Schnittstelle
den bisherigen pauschalen Speicher-Reset von Capybara 3.40 nicht mehr akzeptiert.

Der GitHub-Systemtest baut diese Assets ebenfalls vor dem Browserlauf.

Textlinks im öffentlichen Seiteninhalt und im Footer verwenden beim Hover und
Tastaturfokus den gemeinsamen Goldton. Header-Menü, Buttons und Bildlinks
behalten ihre eigenen Interaktionszustände.

### Frontend mit Impeccable prüfen

`PRODUCT.md` hält Zielgruppen und Markenbedingungen fest. Der native
Impeccable-Detektor lässt sich mit Node.js/npm direkt ausführen; die
Projektkonfiguration erkennt Rails-Templates mit `.html.erb` als HTML.

```bash
npx --yes impeccable@4.6.0 detect app/views/pages app/views/shared app/assets/stylesheets/frontend.tailwind.css app/assets/stylesheets/shared.css
npx --yes impeccable@4.6.0 detect http://127.0.0.1:3001/ --viewport 1440x1000
npx --yes impeccable@4.6.0 detect http://127.0.0.1:3001/services --viewport 320x900
```

Quelltext- und Browserprüfung ergänzen sich. Browserläufe benötigen die
gestartete App; über die Sprachumschaltung beide Sprachen prüfen.
Exit-Code `0` bedeutet keine primären Befunde, `2` gemeldete Befunde und
`1` einen unvollständigen oder fehlgeschlagenen Scan. Interaktive Zustände
wie Referenzdetails zusätzlich per Tastatur und Touch kontrollieren.
Der [Prüfbericht](docs/frontend-audit.md) dokumentiert die Korrekturen und die
verbleibende Detektorheuristik bei geschlossenen Referenzkarten.

## Deployment und Betrieb

Die gemeinsame Architektur und die verbleibenden Betriebsnachweise stehen in
[INFRA.md im Stuttgart-Repository](https://github.com/marcbey/stuttgart-live.de/blob/main/INFRA.md).
Dort liegen auch das
[Betriebsrunbook für Domainwechsel und Host-Eingriffe](https://github.com/marcbey/stuttgart-live.de/blob/main/docs/operations/domainumzug-und-staging.md)
und die zentrale Terraform-/Ansible-Konfiguration.

Produktion läuft auf demselben Hetzner-Host wie `stuttgart-live.de` und wird
ebenfalls mit Kamal ausgerollt. Die öffentliche Domain
`https://russ-live.de` zeigt auf `46.225.224.194`; `kamal-proxy` routet anhand
des Hostnamens zum Kamal-Service `russ_live_de`. `www.russ-live.de` leitet mit
HTTP 308 und erhaltenem Pfad und Querystring zum Apex weiter. Das GitHub-Environment
`production` verwendet `PRODUCTION_DOMAIN_MODE=live` mit automatischem HTTPS.
Die tatsächlich ausgelieferten Zertifikate liegen im persistenten Volume
`kamal-proxy-config`. Das gilt auch für die beiden Michael-Russ-Webweiterleitungen.
Der [aktuelle Betriebsstand mit DNS-Werten und Abschlussaufgaben](https://github.com/marcbey/stuttgart-live.de/blob/main/docs/operations/domainumzug-und-staging.md#betriebsstand-nach-dem-domainumzug)
führt die gemeinsame Nachkontrolle; Staging-Daten werden weiterhin nur durch den
bewusst manuell gestarteten Refresh aus dem Stuttgart-Projekt erneuert.

Die Runtime entspricht Stuttgart: Der Container startet `nginx` auf Port `80`
und Puma intern auf Port `3000`. `nginx` liefert Assets und signierte
`/media/...`-Dateien direkt aus `/rails/public` beziehungsweise
`/rails/storage` aus.

Die getrennte Staging-Umgebung `https://staging.russ-live.de/` erzwingt
Basic Auth und `STAGING_NOINDEX=true`. nginx setzt dort global den Header
`X-Robots-Tag: noindex, nofollow`, auch für Assets, Media-Dateien und den
Healthcheck `/up`. Produktion unter der neuen Hauptdomain wird indexiert.

Für manuelle Produktions-Kommandos brauchst du lokal:

- `config/master.key`
- die versionierte Datei `config/deploy.hetzner.shared.yml`
- eine lokale `.kamal/secrets.hetzner`
- den SSH-Key `~/.ssh/stgt-live-hetzner-github` für den Benutzer `deploy`
- eine `.env` mit `KAMAL_REGISTRY_PUSH_TOKEN`, `KAMAL_REGISTRY_PULL_PASSWORD`,
  `RUSS_LIVE_PRIMARY_DB_PASSWORD`, `RUSS_LIVE_OPERATIONAL_DB_PASSWORD` und
  `MEDIA_PROXY_SECRET`

Vor manuellen Kamal-Eingriffen sollte immer dieser Check laufen:

```bash
mise exec -- bin/hetzner-check
```

Für die reguläre Freigabe den nach Staging automatisch gestarteten
[`Deploy Production`](https://github.com/marcbey/russ-live.de/actions/workflows/deploy-production.yml)-Lauf
öffnen, die Versionszusammenfassung prüfen und `production` freigeben. Ein
manueller Rollback wird auf `main` mit der Run-ID des gewünschten erfolgreichen
[`Deploy Staging`](https://github.com/marcbey/russ-live.de/actions/workflows/deploy-staging.yml)-Laufs gestartet:

```bash
gh workflow run deploy-production.yml --ref main -f staging_run_id=RUN_ID -f mode=rollback
```

Alternativ in GitHub Actions **Run workflow** öffnen, Branch `main`,
`staging_run_id` und Modus `rollback` wählen. Auch dieser Lauf zeigt zuerst die
Versionen und wartet danach auf dieselbe Produktionsfreigabe. Für eine bewusst
manuell gestartete reguläre Freigabe `mode=promote` verwenden; dafür gelten die
Aktualitätsprüfungen des automatischen Ablaufs.

Direkte lokale Deploys ersetzen den Freigabenachweis nicht. Das initiale
Staging-Bootstrap wird gesondert mit festem Image-Digest und gemeinsamer
Serversperre durchgeführt.

Status und Logs:

```bash
mise exec -- bin/kamal details -d hetzner
mise exec -- bin/kamal app containers -d hetzner
```

Rails protokolliert Fehler in Web- und Job-Containern mit Schweregrad und
zugelassener Fehlerklasse. Anfrageinhalte, freie Fehlermeldungen und
Benutzerangaben werden vor der Ausgabe verworfen. Neue Login-Ereignisse
enthalten nur das Ergebnis. Stündliche Jobs entfernen alte Einträge aus
`login_attempts` und alte Fehlerdetails aus Solid Queue ab sechs Tagen.
Fehlgeschlagene Jobs können weiterhin erneut gestartet werden.

nginx protokolliert Routenmuster, HTTP-Status und Laufzeit. Der gemeinsame
Kamal-Proxy wird im abgestimmten Wartungsfenster auf das
[Websitejournal](https://github.com/marcbey/stuttgart-live.de/blob/main/infra/ansible/README.md#logaufbewahrung-f%C3%BCr-beide-websites)
umgestellt. Das Journal bleibt auf der Systemplatte über Neustarts hinweg
abrufbar. Seine Einträge werden stündlich ab sechs Tagen gelöscht.

Als Host-Administrator liest du die letzten Einträge mit
`sudo journalctl --namespace=live-web --since '15 min ago'`.

### Frühere Website michaelrussgmbh.de

Nach der Web-DNS-Umschaltung leiten `http://michaelrussgmbh.de`,
`https://michaelrussgmbh.de` und die jeweiligen `www`-Adressen dauerhaft auf
`https://russ-live.de/` weiter. Alte Unterseiten und Querystrings werden dabei
verworfen. Die abschließende Weiterleitung verwendet HTTP 301; die bestehende
`www.russ-live.de`-Weiterleitung behält HTTP 308 und den ursprünglichen Pfad.

Die beiden früheren Website-Hosts gehören ausschließlich zum produktiven
Routing. Staging bleibt auf seiner eigenen Domain passwortgeschützt und von
Suchmaschinen ausgeschlossen. Der Container prüft die Regeln einschließlich
alter `/up`-, Asset- und Medienpfade vor jedem Staging-Deploy mit echten
nginx-Anfragen.

Beide zusätzlichen Hosts wurden vor dem DNS-Wechsel mit gültigem HTTPS geprüft.
Der gemeinsame Proxy verwaltet deren Verlängerung automatisch in
seinem persistenten Zertifikatsspeicher; bestehende Russ-Zertifikate bleiben
bestehen. Die genaue Erstbereitstellung und ihre Nachweise gehören ins private
Betriebsprotokoll. Bei Host Europe wurden nur die beiden Web-A-Werte auf
`46.225.224.194` geändert und die alten Web-AAAA-Werte entfernt; ihre TTL von
600 Sekunden blieb erhalten. Vor und nach jedem Eingriff wird die vollständige
Zone gesichert und abgeglichen. MX, Microsoft 365, Autodiscover und alle anderen
Nicht-Web-Einträge bleiben einschließlich Werten, Prioritäten und TTLs erhalten.
Die zwei eigenen temporären ACME-TXT-Werte sind noch zur gezielten Bereinigung
mit frischen Provider- und DNS-Nachweisen vorgemerkt. Die Mailprüfung belegt den
DNS-Bestand; ein erfolgreicher Postfachversand oder -empfang wurde nicht getestet.

## CI, Staging und Produktionsfreigabe über GitHub

### Rein lesende Log-Diagnose

`Read-only Log Retention Audit` lässt sich unter GitHub Actions manuell auf
`main` starten. Der Lauf verwendet den bestehenden SSH-Zugang des Environments
`staging`, liest aber ausschließlich Metadaten der Russ-Produktionscontainer
und des gemeinsamen Proxys. Er startet keine Container und ändert keine
Serverkonfiguration. Besucherdaten, Logmeldungen und Secret-Werte werden nicht
ausgegeben; der Bericht enthält Logoptionen und Zeitstempel einer begrenzten
Stichprobe. Das Ergebnis ist drei Tage als GitHub-Artefakt verfügbar.

Die Stichprobe belegt keine feste Löschfrist. Externe Sicherungen und eigene
Aufräumjobs sind damit nicht vollständig geprüft. Fehlende Leserechte werden
als Einschränkung berichtet. Vor Änderungen an der gemeinsamen Logaufbewahrung
ist weiterhin das Betriebsrunbook maßgeblich.

Für ausdrücklich beauftragte Diagnoseänderungen ohne Servereingriff kann der
Merge-Commit die Markierung `[no deploy]` tragen. PR- und Main-CI laufen normal,
aber `Deploy Staging` wird für diesen Commit übersprungen; dadurch entsteht
auch keine automatische Produktionsfreigabe. Die Markierung ersetzt keine
Prüfung oder Freigabe und veröffentlicht auch keine App-Änderungen. Der nächste
reguläre Deploy enthält wieder alle bis dahin gemergten Änderungen.

Den Datenschutzfilter lokal prüfen:
`python3 -m unittest discover -s test/ops -p log_retention_audit_test.py`.

### Regulärer Veröffentlichungsablauf

Für die Zusammenarbeit mit Agenten bedeutet **„Commit und Push“** den gesamten
Weg bis Staging: lokale Prüfungen, Commit und Push, PR mit erfolgreicher CI,
Merge nach `main` sowie erfolgreiche Main-CI und `Deploy Staging`. Der Agent
begleitet den Ablauf ohne weitere Rückfrage zum PR oder Merge und meldet danach
den Staging-Link zum Testen. Schlägt ein notwendiger Schritt fehl, nennt er den
konkreten Blocker.

Erst **„Push auf Production“** beauftragt die Veröffentlichung des auf Staging
geprüften Stands. Dafür gilt der unten beschriebene GitHub-Freigabeprozess mit
dem bereits geprüften Image. Die erforderliche Freigabe durch Marc oder
Katharina bleibt bestehen; falls der Agent sie nicht über ein berechtigtes Konto
erteilen kann, nennt er den nötigen manuellen Schritt.

Pull Requests und `main` durchlaufen die vollständige CI mit `mise exec -- bin/ci`.
Bei einem Main-Push baut ein zweiter Job parallel das Image mit dem SHA-Tag des
Commits und hält dessen Digest im Artefakt `main-image` fest. Erst nach grünen
Prüfungen und erfolgreichem Build startet `Deploy Staging`. Der Workflow übernimmt
das Image aus demselben geprüften CI-Lauf, prüft den Nachweis gegen Repository,
Commit und Run-ID und führt die realen HTTP-Tests vor Bereitstellung der
Staging-Secrets aus. Pull Requests veröffentlichen kein Image. Ein fehlendes
oder ungültiges Artefakt führt zum Abbruch; es gibt keinen Ersatz-Build in Staging.

Installierte Gems werden in CI, Staging und beim Produktionsdeploy anhand von
Betriebssystem, Architektur, Ruby-Version und `Gemfile.lock` wiederverwendet.
Ruby `4.0.10` enthält die [Sicherheitskorrekturen vom 18. November 2026](https://www.ruby-lang.org/en/news/2026/11/18/multiple-vulnerabilities-in-regexp-and-string/)
für reguläre Ausdrücke und Zeichenumwandlungen. Lokal, in CI und im App-Image
gilt dieselbe Ruby-Version; nach dem Aktualisieren zuerst `mise install` ausführen.
Rails ist mindestens auf `8.1.4.1` festgelegt. Die Sicherheitsupdates für Rails,
Rack, Nokogiri, Addressable, Loofah und den Rails-HTML-Sanitizer sind in
`Gemfile.lock` enthalten. Nach dem Aktualisieren des Repositorys die geprüften
Versionen mit `mise exec -- bundle install` installieren und laufende Rails-Prozesse
neu starten. Das Gemfile setzt für die Bildverarbeitung `image_processing` ab
`2.3` und für den OpenAI-Client `openai` ab `1.11` voraus.
Für die CSS-Bereinigung ist `crass` mindestens in Version `1.0.8` erforderlich;
das Sicherheitsupdate schließt eine Umgehung der CSS-Filterung.
Die für Deployments verwendete SSH-Bibliothek `net-ssh` ist auf `7.3.10`
aktualisiert; damit sind auch die im November 2026 gemeldeten Lücken bei
widerrufenen Host-Schlüsseln und der TLS-Prüfung des HTTPS-Proxys geschlossen.
Die statische Sicherheitsprüfung verwendet Brakeman `8.1.1`.
Puma `8.2.0` und MessagePack (`msgpack`) `1.8.7` enthalten die im November 2026
gemeldeten Sicherheitskorrekturen für diese Bibliotheken.
Produktion liest den Cache passend zum festgelegten Kontrollcode und führt
weiterhin `bundle install` aus. Docker speichert zusätzlich die Build-Layer im
eigenen Russ-Cache. Ein fehlender Cache führt zur regulären Installation oder
zum vollständigen Build. Der erste Lauf füllt die Caches; Zeitvergleiche sind
erst bei Folgeläufen mit unveränderten Abhängigkeiten aussagekräftig.

Ältere CI-Läufe enthalten noch kein `main-image`. Ein daraus gestarteter
Staging-Deploy bricht ab; ein neuer Main-Push muss zuerst einen erfolgreichen
CI-Lauf mit Image-Artefakt erzeugen.

Jeder neue Web- und Job-Container hält den freigegebenen Digest im Label
`live.release_digest` fest. Das ermöglicht eindeutige Nachweise auch bei
wiederholten Builds desselben Commits mit identischen Image-Bytes und mehreren
Registry-Digests. Das Label muss weiterhin zur laufenden Image-ID und den lokalen
Image-Digests passen. Ältere Container ohne Label werden nur bei genau einem
Digest akzeptiert; mehrdeutige Altcontainer benötigen einen regulären neuen Deploy.

Ein erfolgreicher `Deploy Staging` auf `main` startet automatisch
`Deploy Production`. Die Vorbereitung prüft den Staging-Nachweis und zeigt in
der Laufzusammenfassung die aktuelle Produktionsversion, den Kandidaten, den
Versionsvergleich und die zugehörigen Pull Requests. Danach wartet der
Produktionsjob auf **Review deployments** für das Environment `production`.
Marc (`marcbey`) oder Katharina (`kasch0`) kann die Freigabe erteilen; eine der
beiden Freigaben reicht aus. Beide dürfen auch einen selbst gestarteten Rollback
freigeben. Für diesen Ablauf brauchen sie Repository-Schreibzugriff und müssen
als erforderliche Reviewer im Environment eingetragen sein. Administratoren
dürfen den Schutz nicht umgehen. Das Environment beschränkt Deployments auf
`main`.

Ändert sich während der Wartezeit der Produktionsstand, muss die Freigabe mit
aktuellem Versionsvergleich neu vorbereitet werden.

Neuere erfolgreiche Staging-Versionen ersetzen ältere noch wartende automatische
Produktionsfreigaben. Laufende Deployments werden dabei nicht abgebrochen.
Wartende Freigaben blockieren weder Staging noch Stuttgart. Vor dem eigentlichen
Deploy prüft der Ablauf erneut, ob der freigegebene Stand weiterhin aktuell ist;
ein inzwischen überholter normaler Freigabelauf wird abgewiesen.

Vorbereitung und Deployment prüfen Repository, Main-CI, Artefakt, Konfiguration,
Registry-Digest und den tatsächlich produktiven Stuttgart-Peer. Das geprüfte
Image wird ohne Neubau mit dem bei der Vorbereitung festgelegten Kontrollcode
übernommen. Nach dem Kamal-Pull und nach dem Start müssen Image-Digest und
laufende Container zum Nachweis passen. Bei Fehlern gibt es keinen
`latest`-Fallback und keinen automatischen Neustart des gemeinsamen Proxys.

Die Produktionsjobs verwenden die vorhandene Buildx-CLI für Registry-Prüfungen,
ohne einen zusätzlichen BuildKit-Container zu starten. Die abschließende Prüfung
aller App-Rollen bündelt die Docker-Abfragen in einer SSH-Verbindung und prüft
weiterhin Image-ID, Digest-Label sowie fehlende oder doppelte Rollen. Auch die
Prüfungen nach der Freigabe bleiben erhalten.

Im isolierten Kompatibilitätstest werden beide App-Images und PostgreSQL in
einem gemeinsamen Archiv übertragen. Dadurch werden gemeinsame Image-Layer nur
einmal kopiert. Jedes geladene Image wird weiterhin gegen seine ursprüngliche
Laufzeitidentität geprüft; der Prüfserver bleibt vom externen Netzwerk getrennt.

Im GitHub-Environment `production` bleiben diese Secrets erforderlich:

- `KAMAL_REGISTRY_PULL_PASSWORD`
- `KAMAL_SSH_PRIVATE_KEY`
- `MEDIA_PROXY_SECRET`
- `RAILS_MASTER_KEY`
- `RUSS_LIVE_OPERATIONAL_DB_PASSWORD`
- `RUSS_LIVE_PRIMARY_DB_PASSWORD`

### Datenbankgrenzen

`primary` zeigt in Production auf `stuttgart_live_de_production` und nutzt den
read-only Benutzer `russ_live_de_reader`. Diese Datenbank wird ausschließlich
aus dem `stuttgart-live.de`-Repository migriert.

Russ Live nutzt eigene writable Operational-Datenbanken:

- `russ_live_de_production`
- `russ_live_de_production_cache`
- `russ_live_de_production_queue`
- `russ_live_de_production_cable`

Die `russ_live_de_production`-Datenbank ist die allgemeine Russ-Domain-DB. Sie
enthält aktuell Auth-Sessions und Login-Audit-Daten und ist für spätere
Russ-eigene Domain-Modelle vorgesehen. Der Name kann im Deployment über
`RUSS_DB_NAME` überschrieben werden.

Das Docker-Volume für Active Storage ist bewusst gemeinsam:
`stuttgart_live_de_storage:/rails/storage`. Deshalb muss
`MEDIA_PROXY_SECRET` denselben Wert wie bei Stuttgart haben.

## Asset-Struktur

- `app/assets/images/russ_live`: in Rails übernommene Logos, Keyvisuals, Team-, Job- und Referenzbilder
- `app/assets/fonts/russ_live`: lokal ausgelieferte Neue-Rational-Webfonts

## Getrennte Umgebungen betreiben

Das Kamal-Ziel `staging` verwendet weiterhin `RAILS_ENV=production`, aber
`APP_ENVIRONMENT=staging`. Datenbanken, PostgreSQL-Rollen, Credentials und das
Medienvolume sind von Produktion getrennt. Beide Staging-Apps teilen sich nur
`stuttgart_live_de_staging_storage`; Russ liest ausschließlich die
Stuttgart-Staging-Datenbank. Produktionswerte in geerbten Datenbank-URLs werden
beim Start abgelehnt.

Das Produktionsziel bleibt `hetzner`; sein Hostprofil wird über
`PRODUCTION_DOMAIN_MODE` gewählt. Das Staging-Ziel schaltet selbst keine
Produktionsdomain um.
Für Staging müssen eigene `config/credentials/staging.yml.enc` sowie ein eigener
Schlüssel bereitgestellt werden; der Produktionsschlüssel ist kein Ersatz.
Das Beispiel `.kamal/secrets.staging.example` liest ausschließlich ausdrücklich
bereitgestellte Staging-Werte. `bin/hetzner-check --destination staging` lädt
keine Produktions-`.env` und lehnt `.kamal/secrets-common` für Staging ab. Der bisherige Check verwendet `--destination hetzner`.

Die Staging-Umgebungen sind eingerichtet. Bei einem Neuaufbau müssen zuerst
Datenbanken, bereinigte Daten, Zugriffsschutz und Deployment-Prüfungen vollständig
vorliegen; der Bereitstellungsablauf steht im gemeinsamen Betriebsrunbook.

Staging versendet E-Mails ausschließlich an das gemeinsame interne Mailpit-Postfach.
Die Oberfläche ist auf Hetzner nur über `127.0.0.1:8025` erreichbar. Für den lokalen
Zugriff: `ssh -N -L 8025:127.0.0.1:8025 deploy@46.225.224.194`, danach
`http://localhost:8025` öffnen. Mailpit hält höchstens 1.000 Nachrichten und hat
keinen externen SMTP-Relay. Das Image ist auf einen Digest festgelegt (siehe
[offizielle Docker-Dokumentation](https://mailpit.axllent.org/docs/install/docker/)).
Automatische wiederkehrende Jobs sind in Staging ausgeschaltet; lokale manuelle
Jobs bleiben möglich. Mailjet-, Meta-, externe Import- und kostenpflichtige
KI-Aufrufe werden an den echten Client-Grenzen blockiert, auch bei versehentlich
vorhandenen API-Zugangsdaten. Öffentliche Tracking-Pixel bleiben in Staging aus.

Das Staging-Ziel benötigt zusätzlich `STAGING_BASIC_AUTH_HTPASSWD` als vollständige
htpasswd-Zeile (`Benutzer:Hash`). Für das kryptografisch zufällige Staging-Passwort
(mindestens 32 Zeichen) SHA-512-crypt verwenden. Den Hash auf dem Linux-Host mit
`openssl passwd -6 -stdin` erzeugen; das System-OpenSSL von macOS unterstützt
diese Option nicht.
Den Benutzernamen vor den erzeugten Hash setzen. nginx prüft diesen Hash bei jedem
Bild, Skript und Stylesheet erneut; ein teurer Bcrypt-Hash bremst deshalb die gesamte
Seite. `STAGING_HTTP_AUTH` muss weiterhin denselben Benutzer und dasselbe Passwort
enthalten. Der Hash wird als Secret behandelt; das Startskript schreibt ihn mit
Dateirechten `0600`.
Fehlt er, startet nginx nicht. In Staging gelten Basic Auth und `noindex, nofollow`
auch für Assets, Medien und Fehlerantworten. Antworten werden dort nicht öffentlich
zwischengespeichert. Ausschließlich der exakte Healthcheck `/up` bleibt öffentlich
und enthält keine Anwendungsdaten. nginx prüft dabei den Rails-Healthcheck von
Puma, damit ein noch nicht gestarteter oder defekter App-Prozess nicht als bereit gilt.

`APP_ALLOWED_HOSTS` enthält die erlaubten Hostnamen als kommagetrennte Liste.
`CANONICAL_REDIRECT_ENABLED=false` hält die Weiterleitung bis zum Umschaltfenster
ausgeschaltet. Bei aktivierter Weiterleitung führen erlaubte Alias-Hosts mit
HTTP 308 auf den festen HTTPS-Host aus `APP_HOST`; Pfad und Suchparameter bleiben
erhalten. Die ausdrücklich in `HOMEPAGE_REDIRECT_HOSTS` benannten früheren
Website-Hosts erhalten stattdessen HTTP 301 zur Startseite ohne Pfad/Querystring,
auch für `/up`. Diese Liste ist nur bei aktivierter Produktionsweiterleitung
zulässig und muss aus erlaubten, nicht kanonischen Hosts bestehen.
Fremde Hosts werden abgewiesen. Die bisherige Produktionsdomain und ihre
Medien-Signierschlüssel bleiben bis zur geplanten Umschaltung erhalten.

Nach jedem Image-Build muss die Laufzeitprüfung mit
`APP_IMAGE=<gebautes-image> mise exec -- ruby test/ops/nginx_runtime_check.rb`
bestehen. Sie startet isolierte Testcontainer mit synthetischen Daten und
prüft Weiterleitungen, Zugriffsschutz sowie beide Medien-Signaturverfahren.
Sie prüft außerdem das von Kamal benötigte `service`-Label und ruft
`bin/jobs --help` auf, um Fehler beim Laden der Gems vor dem Deployment zu erkennen.

Alle Deployments beider Projekte und Umgebungen müssen dieselbe Sperre auf dem
Hetzner-Host halten. Der Wrapper `mise exec -- script/ops/deploy_with_lock --host
46.225.224.194 --key ~/.ssh/stgt-live-hetzner-github -- BEFEHL` hält sie während
des gesamten Befehls. Geht die SSH-Verbindung verloren, wird der verwaltete
Prozess samt Unterprozessen beendet. Gemeinsame Proxy-Neustarts gehören in einen
separat koordinierten Host-Eingriff und nicht in einen automatischen Deploy-Retry.

Die tatsächlichen Staging-Rechte werden nach Einrichtung und Datenübernahme mit
`bin/rails runner script/ops/check_staging_acl.rb` im jeweiligen Staging-Container
geprüft. Schreibprüfungen verwenden ausschließlich `WHERE FALSE` und Rollback;
Produktionsdatenbanken werden nur auf die erwartete Verbindungsverweigerung geprüft.

### Staging-Daten erneuern

Den gemeinsamen manuellen Refresh aus dem Stuttgart-Projekt ausführen
(`mise exec -- bin/staging-refresh --snapshot MANIFEST`, zunächst ohne `--execute`).
Der dort dokumentierte Ablauf hält beide Staging-Apps bis zur vollständigen
Bereinigung und Medien-/Rechteprüfung gesperrt. Russ bereinigt ausschließlich seine
eigene `russ_live_de_staging`; die gemeinsame Nutzerquelle wird in Stuttgart
bereinigt und bleibt für Russ schreibgeschützt. Die IDs und Medienzuordnungen
bleiben erhalten, Kontakt- und Teamangaben werden synthetisch. Alte Sessions und
Login-Versuche verschwinden. Der neue eigene Staging-Admin aus Stuttgart kann sich
anschließend auch hier anmelden.

Web und Worker prüfen die gemeinsame Readiness-Datei bereits vor dem Rails-Start.
Offline-Runner und Migrationen benötigen diese Datei nicht. Bei fehlgeschlagenem
Refresh erfolgt kein automatischer Neustart alter Worker. Die Sanitizer-Tests
verwenden vollständige Schemata in isolierten PostgreSQL-19.0-Containern; `bin/ci`
benötigt deshalb eine laufende Docker-Engine.


### Nachweis und gekoppelte Freigabe

Das GitHub-Environment `staging` verwendet eigene Anwendungsschlüssel und
Datenbankpasswörter. Die Produktionsvorbereitung nutzt daraus nur den SSH-Key zum
Lesen der laufenden Versionen und zum geordneten Ersetzen wartender Freigaben;
sie erzeugt kein Staging-Deployment und erhält keine Produktions-Secrets.
Staging-Deployments verwenden ausschließlich diese präfixierten Secrets:

- `STAGING_RAILS_MASTER_KEY` und `STAGING_PEER_RAILS_MASTER_KEY`
- `STAGING_RUSS_LIVE_PRIMARY_DB_PASSWORD` und `STAGING_RUSS_LIVE_OPERATIONAL_DB_PASSWORD`
- `STAGING_MEDIA_PROXY_SECRET`, gemeinsam mit Stuttgart-Staging
- `STAGING_BASIC_AUTH_HTPASSWD` und `STAGING_HTTP_AUTH` (`benutzer:passwort`)
- `STAGING_SSH_PRIVATE_KEY` und `STAGING_KAMAL_REGISTRY_PULL_PASSWORD`
- optional `STAGING_SENTRY_AUTH_TOKEN`

Sentry-Meldungen sind optional und verwenden bei Konfiguration `SENTRY_ORG` und
`SENTRY_PROJECT` sowie das tatsächlich ausgerollte Ziel. Alle regulären Deploys
halten dieselbe Sperre wie Stuttgart. Nach dem Kamal-Pull wird das Image vor dem
Start geprüft, anschließend werden alle laufenden Rollen und HTTP-Antworten geprüft.

Für die zusätzliche Kompatibilitätsprobe werden ausschließlich Schemadaten des
produktiven Peers schreibgeschützt gelesen. Testdaten stammen aus Staging und
werden erneut maskiert. Die konkreten Images laufen in einer kurzlebigen
Docker-Umgebung ohne externes Netzwerk mit passenden PostgreSQL-19-Schemata.
Die gemeinsame Anmeldung wird dabei tatsächlich ausgeführt. Produktionsdaten und
Produktionsschlüssel werden nicht in die Probe übertragen; Staging-Rollen
erhalten keinen Produktionszugriff. Medien und HTTPS werden auf der vollständigen
Staging-Umgebung geprüft. Der Image-Vergleich berücksichtigt die leeren
Standardfelder, die ältere Docker-Versionen ergänzen; geänderte Laufzeitwerte,
unbekannte Zusatzfelder und Dateischichten führen weiterhin zum Abbruch. Der Lauf nennt
die jeweilige Prüfphase, ohne Daten oder Schlüssel auszugeben.

Der HTTPS-Smoke-Test prüft per `HEAD` die erste Medien-URL, deren aufgelöster Pfad
mit `/media/` beginnt. Im Staging muss diese URL auf eine der beiden
Staging-Domains zeigen.

Die HTTPS-Prüfung erlaubt Staging pro Leseversuch bis zu 60 Sekunden, damit auch
eine kalte Seite auf den bewusst kleinen Ressourcen fertig rendern kann.
Produktion behält 15 Sekunden. Ein hängender Staging-Aufruf führt weiterhin zum
Abbruch; der Prüfclient protokolliert die Phase und die Fehlerklasse ohne Nutzdaten.

Der 14 Tage aufbewahrte Nachweis `staging-release` nennt den gemeinsam getesteten
Staging-Peer und die kompatiblen Produktions-Commits. Diese müssen nicht identisch
sein; so bleiben aufeinanderfolgende Freigaben beider Projekte möglich. Fehlende,
abgelaufene oder nachträglich ersetzte Artefakte werden abgewiesen. Eine reguläre
Freigabe (`promote`) verlangt zusätzlich den neuesten erfolgreichen Staging-Lauf
und dessen weiterhin laufendes Staging-Image. Ein ausdrücklich gewählter
`rollback` darf einen älteren gültigen Nachweis verwenden und überspringt nur
diese beiden Aktualitätsprüfungen. Image-Digest, Konfiguration und der aktuelle
Produktions-Peer bleiben auch beim Rollback geprüft. Der gewählte Code muss mit
dem aktuellen Datenbankschema kompatibel sein; Migrationen werden nicht
rückgängig gemacht. Bei einem anderen produktiven Peer ist ein neuer
Staging-Nachweis erforderlich.
Schemamigrationen benötigen weiterhin eine Prüfung auf Verträglichkeit mit
laufenden Prozessen.

Für die Rückkehr zu einem älteren Code-Stand in `Deploy Production` auf `main`
den Modus `rollback` und einen weiterhin gültigen Staging-Lauf für die gewünschte
Version auswählen; das Kommando steht oben unter „Deployment und Betrieb“.
Vorher prüfen, dass dessen Code mit dem inzwischen vorhandenen Datenbankschema
arbeitet und der aktuelle Produktions-Peer im Nachweis enthalten ist. Die
Freigabe durch Marc oder Katharina bleibt erforderlich. Bei abweichendem Schema,
geändertem Produktions-Peer oder abgelaufenem Artefakt zuerst einen neuen
konkreten Staging-Nachweis erstellen. Ein Code-Rollback setzt weder Datenbank
noch Uploads zurück.

Interne Stuttgart-Verweise, darunter Passwort-Reset, Veranstaltungsdetails und
Highlights, bleiben aus Russ-Staging innerhalb des Staging-Paars. Produktive
Ticketanbieter-Links bleiben als öffentliche Veranstaltungsdaten erhalten.


Der Domainwechsel verwendet ausschließlich die Production-Environment-Variable
`PRODUCTION_DOMAIN_MODE`: `legacy` (Standard) erhält den bisherigen schopp3r-Host;
`prepared` bedient Hauptdomain und `www` mit vorab ausgestelltem Zertifikat,
ohne kanonische Weiterleitung und mit noindex; `live_preissued` aktiviert
Weiterleitungen und Indexierung mit einem Vorabzertifikat für sämtliche dann
aktiven Hosts einschließlich der Homepage-Aliasse; `live` wechselt
nach bestätigter DNS-Propagation zur automatischen Zertifikatsverwaltung.
Für die beiden Zwischenmodi müssen `SSL_CERTIFICATE_PEM` (vollständige Kette) und
`SSL_PRIVATE_KEY_PEM` als Production-Environment-Secrets vorhanden sein; sie
werden ausschließlich dem Proxy übergeben. Schlüssel, Laufzeit und alle
produktiven Hostnamen des gewählten Modus werden vor dem Deploy geprüft. Jeder Lauf protokolliert Modus, Hosts,
Weiterleitung, Indexierung und TLS-Art. Derselbe geprüfte Commit/Digest kann
zur Änderung dieser Laufzeitwerte erneut freigegeben werden; Kamal ersetzt dabei
auch Container derselben Version. Die beiden Modi mit Vorabzertifikat prüfen HTTPS direkt gegen die feste
Hetzner-IP mit unverändertem TLS-Hostnamen. Die öffentliche DNS-Prüfung folgt
separat beim Livegang. Ab `prepared` sind die schopp3r-Adressen nicht mehr Teil
des Proxy-Ziels. Staging behält unabhängig davon sein festes, geschütztes Profil.

Der gemeinsame [Betriebsablauf für Domainwechsel, DNS-Abgleich und Staging](https://github.com/marcbey/stuttgart-live.de/blob/main/docs/operations/domainumzug-und-staging.md)
beschreibt die Bereitstellung, Microsoft-365-Abnahme und den gezielten Rückweg.


Freigabemanifeste verwenden Schema-Version 2: `paired_app` und
`compatible_peers` enthalten jeweils Image-Name, Commit und Digest. Ein neu
gebautes Peer-Image mit unverändertem Commit benötigt einen neuen Nachweis.
Nach einem Deploy-/Refresh-Abbruch bleibt die Operationsmarkierung
`/var/lock/live-deploy/active-operation` bestehen und sperrt weitere Eingriffe.
Erst nach bestätigtem Ende aller bisherigen Host-Mutationen administrativ gemäß
gemeinsamem Runbook freigeben; es gibt keine automatische Ablaufzeit.
