# RevisorAI

Piattaforma SaaS per revisori legali e sindaci italiani.
Automatizza il flusso di lavoro della revisione contabile: raccolta documenti,
checklist, generazione working papers, verbali trimestrali, relazione finale.

---

## Stack tecnologico

| Componente | Tecnologia | Note |
|---|---|---|
| Frontend | HTML + CSS + JS vanilla | Single-page app, file unico `index.html` |
| Stili | Tailwind-like CSS custom + Tabler Icons CDN | Nessun framework CSS esterno |
| Hosting | Netlify | Deploy drag-and-drop, nessuna CLI |
| Database + Auth + Storage | Supabase (Frankfurt `eu-central-1`) | |
| AI proxy | Cloudflare Worker | Tiene la chiave Anthropic server-side |
| Modello AI | `claude-sonnet-4-5` (Anthropic) | Via proxy, non chiamato direttamente |

---

## Configurazione - variabili da modificare

Tutte le variabili di configurazione si trovano attorno alla riga **5076** di `index.html`:

```js
const SUPA_URL = 'https://tdbenkcspmvaiqelfpdb.supabase.co';
const SUPA_KEY = 'eyJ...';
const supa = supabase.createClient(SUPA_URL, SUPA_KEY);
```

L’URL del proxy AI e’ hardcoded in ogni chiamata fetch (cerca `revisorai-proxy.marco-sergio-traversi.workers.dev`).

> **Attenzione:** `SUPA_KEY` e’ la chiave `anon` pubblica - e’ normale che sia nel codice frontend.
> La sicurezza e’ garantita dalle Row Level Security (RLS) policies su Supabase.

---

## Deploy su Netlify

1. Modifica `index.html`
2. Vai su app.netlify.com
3. Trascina la cartella con `index.html` e `_redirects` nell’area deploy del sito `resplendent-klepon-ad8b26`
4. Deploy completato in ~30 secondi

---

## Database Supabase - tabelle principali

- `revisori` - profilo revisore (1 per utente)
- `clienti` - clienti del revisore
- `esercizi` - esercizi contabili per cliente
- `fascicolo_permanente` - dati permanenti per cliente
- `fascicolo_file` - file allegati al fascicolo permanente

Vedi DATABASE.md per schema completo.

---

## Regole di codice critiche

1. Apostrofi in testo italiano: usare \u2019, mai apostrofo ASCII dentro stringhe single-quoted JS
2. HTML dinamico: sempre concatenazione + o template literals
3. Regex: scrivere \n, \t esplicitamente

---

## Known issues

- Finestre trimestrali mostrano Q1-Q4 fissi se `data_nomina_revisore` e’ NULL
- Verifiche trimestrali salvate in localStorage (roadmap: migrazione a DB)

---

Proprietario: Marco Sergio Traversi
Sviluppo: Claude AI (Anthropic)
