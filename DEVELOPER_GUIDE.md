# RevisorAI — Guida per lo Sviluppatore

Questa guida risponde alle domande pratiche di chi prende in mano il progetto.

---

## Dove trovo cosa

```
index.html          Tutta l'applicazione (8300+ righe)
├── Righe 1–10      Dipendenze CDN
├── Righe 11–2790   CSS completo
├── Righe 2791–5075 HTML (layout, modal, sezioni vista)
└── Righe 5076–8323 JavaScript (tutta la logica)

_redirects          Config Netlify SPA routing
revisorai_schema.sql   Schema DB iniziale
patch_*.sql            Patch SQL successive

README.md           Panoramica progetto
ARCHITECTURE.md     Architettura tecnica dettagliata
DATABASE.md         Schema tabelle Supabase
CHANGELOG.md        Storia delle versioni
DEVELOPER_GUIDE.md  Questo file
```

---

## Come fare una modifica e deployare

### 1. Modifica locale
Apri `index.html` con un editor di testo (VS Code consigliato).

### 2. Testa in locale
```bash
# Avvia un server locale (Python)
python3 -m http.server 8080
# Apri http://localhost:8080
```
Oppure usa l'estensione VS Code "Live Server".

### 3. Deploy su Netlify
1. Vai su [app.netlify.com](https://app.netlify.com)
2. Accedi con l'account di Marco
3. Clicca sul sito `resplendent-klepon-ad8b26`
4. Tab "Deploys" → trascina la cartella con `index.html` + `_redirects` nell'area "drag and drop"
5. Attendi 20-30 secondi

> **Attenzione:** Netlify richiede di trascinare una **cartella**, non il singolo file.
> Crea una cartella (es. `deploy/`) con `index.html` e `_redirects` dentro.

---

## Come fare modifiche al database

1. Vai su [app.supabase.com](https://app.supabase.com)
2. Seleziona il progetto `tdbenkcspmvaiqelfpdb`
3. Menu laterale → **SQL Editor**
4. Scrivi ed esegui la query
5. Aggiungi la query come nuovo file `patch_YYYYMMDD_descrizione.sql` nel repo

> **Mai** modificare la struttura delle tabelle senza aggiungere il patch SQL nel repo.

---

## Come aggiungere una nuova vista

1. Aggiungi la sezione HTML nella parte `<body>`:
```html
<section data-view="nuova-vista" class="view-section" style="display:none">
  <!-- contenuto -->
</section>
```

2. Aggiungi il link nella sidebar:
```html
<div class="nav-item" onclick="navigate('nuova-vista', this)">
  <i class="ti ti-icona"></i> Nome Vista
</div>
```

3. Aggiungi la funzione di inizializzazione se necessaria:
```js
function renderNuovaVista() {
  // logica di caricamento dati
}
```

4. Aggiungi la chiamata in `navigate()` se serve inizializzazione:
```js
// In function navigate(viewId, navEl) — cerca il blocco switch
case 'nuova-vista':
  renderNuovaVista();
  break;
```

---

## Come aggiungere un campo alla checklist trimestrale

La checklist è definita nella funzione `vtRenderVoce` e nei dati statici.
Cerca `// CHECKLIST VOCI` nel codice per trovare la struttura dati.

Ogni voce ha:
```js
{
  id: 'identificatore_univoco',
  area: 'C',  // A | B | C | D
  titolo: 'Testo del controllo',
  descrizione: 'Quando si applica e cosa verificare'
}
```

---

## Come cambiare il modello AI

Cerca e sostituisci nel file:
```
claude-sonnet-4-5  →  claude-sonnet-4-6  (o altro modello)
```

Il modello è usato in ~6 punti del codice, tutti chiamano lo stesso endpoint proxy.

---

## Regole critiche per non rompere nulla

### ❌ NON fare
```js
// SBAGLIATO — apostrofo nella stringa single-quoted
let s = 'Lettera d'incarico';

// SBAGLIATO — HTML con interpolazione in stringa single-quoted  
let html = '<div>' + var1 + '</div>';  // ok se usi +
let html = `<div>${var1}</div>`;       // ok con backtick
let html = '<div>${var1}</div>';       // SBAGLIATO — non interpola

// SBAGLIATO — newline letterale in stringa
let s = 'prima riga
seconda riga';
```

### ✅ FARE
```js
// GIUSTO — apostrofo in testo italiano
let s = 'Lettera d’incarico';

// GIUSTO — HTML dinamico
let html = '<div>' + variabile + '</div>';
let html = `<div>${variabile}</div>`;

// GIUSTO — newline in stringa
let s = 'prima riga\nseconda riga';
```

---

## Variabili di configurazione da non perdere

Se si migra il progetto su un nuovo account/progetto Supabase:

```js
// Riga ~5076 di index.html
const SUPA_URL = 'https://NUOVO-PROGETTO.supabase.co';
const SUPA_KEY = 'nuova-chiave-anon';
```

```js
// In ogni chiamata fetch (cerca 'revisorai-proxy')
const resp = await fetch('https://NUOVO-WORKER.workers.dev', {
```

```js
// Google Drive OAuth (se si usa)
// Funzione driveClientId() — riga ~5709
```

---

## Debug comuni

### "Non vedo i miei clienti"
1. Controlla che sei loggato (il revisore ha una sessione attiva)
2. Apri DevTools → Console → cerca errori Supabase
3. Vai su Supabase → Table Editor → `clienti` → verifica che `revisore_id` corrisponda all'utente loggato

### "Le finestre trimestrali sono Q1-Q4 fissi"
Il cliente ha `data_nomina_revisore = NULL`.
Fix: Supabase → Table Editor → `clienti` → trova il cliente → imposta `data_nomina_revisore` con la data corretta.

### "L'AI non risponde"
1. Apri DevTools → Network → cerca la chiamata al Worker
2. Se risponde 401/403: la chiave Anthropic nel Worker è scaduta
3. Vai su [dash.cloudflare.com](https://dash.cloudflare.com) → Workers → `revisorai-proxy` → Settings → Variables → aggiorna `ANTHROPIC_API_KEY`

### "Upload file non funziona"
1. Verifica che il bucket `documenti` esiste in Supabase Storage
2. Verifica che le policy di accesso permettono INSERT per utenti autenticati
3. Controlla la quota Storage del piano Supabase

---

## Accessi necessari per la manutenzione

| Servizio | URL | Usato per |
|---|---|---|
| Netlify | app.netlify.com | Deploy frontend |
| Supabase | app.supabase.com | DB, Auth, Storage, SQL |
| Cloudflare | dash.cloudflare.com | Worker proxy AI, aggiornamento chiave API |
| Anthropic | console.anthropic.com | Gestione chiave API, monitoraggio costi |
| GitHub | github.com/marco-sergio/RevisoreAI | Versioning codice |

---

## Stima effort modifiche tipiche

| Tipo modifica | Effort stimato |
|---|---|
| Correzione testo/label UI | 15 min |
| Aggiunta campo a form esistente | 1-2 ore |
| Nuova voce checklist trimestrale | 30 min |
| Nuovo documento in fascicolo permanente | 1 ora |
| Nuova sezione/vista | 4-8 ore |
| Migrazione verifiche trimestrali da localStorage a Supabase | 1-2 giorni |
| Implementazione cifratura file lato client | 2-3 giorni |
| Splitting in moduli separati + bundler | 3-5 giorni |
