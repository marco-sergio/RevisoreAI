# RevisorAI — Architettura Tecnica

## Visione d'insieme

```
BROWSER (utente)
│
├── index.html  ← tutta la logica frontend (HTML + CSS + JS)
│   ├── Supabase JS SDK  → Supabase Cloud (Frankfurt)
│   │   ├── Auth (email/password)
│   │   ├── Database (PostgreSQL)
│   │   └── Storage (file PDF, visure)
│   │
│   └── fetch() → Cloudflare Worker (proxy AI)
│                 └── Anthropic API → claude-sonnet-4-5
│
└── PDF generation  ← window.print() su sezioni HTML dedicate
```

---

## Moduli e loro responsabilità

### M1 — Autenticazione

**File:** righe 6214–6372 di `index.html`

Due percorsi di accesso completamente separati:

**Revisore** (`loginRevisore`, `registraRevisore`)
- Supabase Auth email/password
- Al login: `onRevisoreLoggedIn()` carica profilo da tabella `revisori`
- Sessione persistente via Supabase `localStorage`

**Cliente** (`loginCliente`, `logoutCliente`)
- Autenticazione custom locale: credenziali in `localStorage`
- Le credenziali vengono generate dal revisore (`generateClientCreds`)
- Vista separata: `#client-login-screen` → `#client-portal`

---

### M2 — Gestione clienti

**Funzioni chiave:**
```
loadClientiFromSupabase()   → carica lista da tabella `clienti`
renderClientList()          → renderizza lista con filtri
selectClient(idOrName)      → imposta currentCliente, aggiorna UI
showNuovoClienteModal()     → apre wizard creazione
salvaCliente()              → INSERT in `clienti` + upload file visura
archiviaCliente()           → soft-delete (campo `archiviato`)
eseguiEliminazione()        → hard-delete con conferma in 3 step
```

**Variabile globale chiave:** `currentCliente` — oggetto cliente attivo, usato da quasi tutte le funzioni

**Wizard di creazione cliente (NC = Nuovo Cliente):**
- Step 1: scelta modalità (auto = upload visura / manuale = form)
- Step 2: upload visura → AI estrae dati → `ncPopulateExtractedFields()`
- Step 3: form anagrafica (pre-popolata o manuale)
- Step 4: scelta ruolo (`selectRuoloCard`)
- Step 5: conferma → `salvaCliente()`

---

### M3 — Fascicolo Permanente

**Tabelle:** `fascicolo_permanente`, `fascicolo_file`

**Funzioni chiave:**
```
loadFascicoloUI()           → carica dati da Supabase, renderizza form
saveFascicolo()             → UPSERT in fascicolo_permanente
fascicoloUploadDoc(key)     → upload file in Supabase Storage + record in fascicolo_file
fascicoloUploadVisura()     → upload visura + AI estrazione + salvataggio campi
renderFascicoloDocs(data)   → renderizza lista documenti con stato
```

**Protezione:** il fascicolo mostra un avviso prima di ogni modifica.
Campo `fascicolo_permanente.cliente_id` è FK verso `clienti.id`.

---

### M4 — Pre-incarico

**Vista:** `view="preincarico"` con 4 sotto-tab:
1. **Preventivo** — `calcPreventivo()`, `generaPreventivoPDF()`
2. **Lettera d'incarico** — `generaLetteraIncaricoPDF()`
3. **Dichiarazioni** — `renderDichiarazioni()`, `generaDichiarazioneIneleggibilitaPDF()`, `generaDichiarazioneAccettazionePDF()`, `generaIndipendenzaPDF()`
4. **Libro sindaco** — `renderLibroSindaco()`, `generaLibroSindacoPDF()`

**Generazione PDF:** tutti i PDF usano `window.print()` su sezioni HTML con
`@media print` CSS dedicato. La funzione `_apriFinestra(html)` apre una finestra
temporanea con l'HTML da stampare.

---

### M5 — Verifiche Trimestrali

**Vista:** `view="verifica-trimestrale"`

**Dati:** salvati in **localStorage** (non ancora su Supabase).
Chiave localStorage: `vt_${clienteId}_Q${numero}` o `vt_${clienteId}_Q${numero}_${anno}`

**Funzione critica — calcolo finestre:**
```js
calcolaFinestreTrimestrali(cliente)
// Riga 6789
// Due rami:
// 1. cliente_storico=true OR data_nomina_revisore=null
//    → calendario fisso Q1(gen-mar) Q2(apr-giu) Q3(lug-set) Q4(ott-dic)
// 2. data_nomina_revisore valorizzata
//    → finestre di 90 giorni dalla data di nomina fino al 31/12
```

**Checklist aree:**
- A: Analisi del rischio (violazioni, parti correlate, continuità aziendale)
- B: Libri sociali (verbali CDA, verbali assemblea, libro sindaco)
- C: Contabilità (giornale, IVA/LIPE, F24, cassa, banca, cespiti)
- D: Compliance normativa

**Alert automatici** — `computeVtAlerts(data)`:
- Cassa = 0 → warning
- Cassa < 0 → CRITICO
- LIPE in bozza → alert
- LIPE senza ricevuta ADE → alert
- Verbali senza vidimazione → alert

**Generazione verbale AI** — `generaVerbaleAI(q)`:
- Costruisce prompt con dati checklist
- Chiama proxy Cloudflare
- Renderizza testo in `#vt-verbale-text-Q${q}`

---

### M6 — Chiusura Esercizio

**Vista:** `view="chiusura"`

**Funzioni chiave:**
```
renderChiusura()            → renderizza UI con 4 card trimestrali
aggregaTrimestrali()        → legge dati Q1-Q4 da localStorage, calcola statistiche
selectGiudizio(val)         → imposta tipo relazione (positivo/rilievi/negativo/impossibilità)
generaRelazioneAnnualeAI()  → chiama AI per relazione finale sindaco
generaRelazioneBilancioPDF()→ genera relazione al bilancio (solo ruoli con revisione)
```

---

### MX — Estrazione AI bulk

**Vista:** `view="estrazione"`

**Flusso:**
1. Upload multiplo file (`estrHandleFiles`)
2. Per ogni file: chiamata AI per estrarre dati strutturati
3. Risultati mostrati con confidence score
4. Export JSON/CSV

**Funzioni chiave:**
```
avviaAnalisiAIBulk()        → processa lista file in sequenza
mapTipoToChecklistKey()     → mappa tipo documento → chiave checklist
checkDuplicate()            → rileva duplicati per nome/tipo
confermaAIBulk()            → salva documenti confermati
```

---

## Variabili globali principali

```js
// Utente e sessione
let currentUser = null;          // oggetto utente Supabase Auth
let currentCliente = null;       // oggetto cliente selezionato
let currentEsercizio = null;     // anno esercizio corrente

// Stato UI
let currentView = 'dashboard';   // vista attiva
let fascicoloState = {};         // cache dati fascicolo permanente
let fascicoloEdited = false;     // flag modifiche non salvate

// Wizard nuovo cliente
let ncMode = 'auto';             // 'auto' | 'manual'
let ncCurrentStep = '';          // step corrente wizard
let ncExtractedData = {};        // dati estratti da AI da visura
let ncFiles = [];                // file caricati nel wizard

// Verifiche trimestrali
let vtOpenArea = {};             // aree espanse per trimestre
```

---

## Routing / Navigazione

L'app usa una navigazione SPA custom:

```js
function navigate(viewId, navEl)
// Nasconde tutte le sezioni [data-view]
// Mostra solo la sezione con data-view="${viewId}"
// Aggiorna classe .active sulla nav
```

Non c'è routing URL — le URL non cambiano con la navigazione.

---

## Gestione Storage file

File caricati tramite:
```js
async function uploadToStorage(file, tipoDocumento)
// Path: `${revisoreId}/${clienteId}/${tipoDocumento}/${fileName}`
// Bucket Supabase: 'documenti'
```

Download file:
```js
async function downloadFile(filePath, fileName)
// Usa supabase.storage.from('documenti').download(filePath)
```

---

## Ruoli supportati

```
Revisore Legale                  → solo flusso revisione (P4 + P6-revisione)
Sindaco Unico                    → solo flusso sindaco (P4 + P5 + P6-sindaco)
Collegio Sindacale               → solo flusso sindaco (P4 + P5 + P6-sindaco)
Sindaco Unico + revisione        → entrambi i flussi
Collegio Sindacale + revisione   → entrambi i flussi
```

La scelta del ruolo avviene al momento della creazione del cliente e determina
quali sezioni della UI sono visibili/accessibili.

---

## Dipendenze CDN

```html
<!-- Google Fonts -->
<link href="https://fonts.googleapis.com/css2?family=DM+Sans:wght@300;400;500;600&family=DM+Mono:wght@400;500&display=swap">

<!-- Tabler Icons -->
<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/@tabler/icons-webfont@3.19.0/dist/tabler-icons.min.css">

<!-- Supabase JS SDK -->
<script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/dist/umd/supabase.min.js"></script>
```

Nessun altro framework o libreria esterna. Tutto il resto è vanilla JS/CSS.

---

## Considerazioni per evolutioni future

### Migrazione dati verifiche trimestrali
Attualmente in localStorage → perdita dati se si cambia browser/dispositivo.
**Roadmap:** creare tabella `verifiche_trimestrali` su Supabase con colonne:
`id, cliente_id, esercizio, trimestre, dati_json, created_at, updated_at`

### Cifratura file lato client
Per massima privacy: cifrare file con `crypto.subtle` prima dell'upload.
Solo il testo estratto viaggia verso AI, mai il PDF originale.

### Separazione in moduli
Per manutenibilità a lungo termine, valutare splitting in:
- `auth.js`, `clienti.js`, `fascicolo.js`, `verifica.js`, `chiusura.js`, `ai.js`
Con un bundler (Vite o Parcel) mantenendo il deploy Netlify.

### Analytics anonimizzate
Tabella `analytics_eventi` per tracciare pattern aggregati (senza dati personali).
Richiede clausola consenso nella lettera d'incarico.
