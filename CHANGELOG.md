# RevisorAI — Changelog

Formato: `[DATA] Versione — Descrizione`
Sviluppo iterativo con Claude AI (Anthropic) tramite sessioni di chat.

---

## [2026-12] v0.9 — Preparazione handover + documentazione

- Creato repository GitHub `marco-sergio/RevisoreAI`
- Aggiunto pacchetto documentazione completo (README, ARCHITECTURE, DATABASE, CHANGELOG)
- Discussione architettura analytics anonimizzate (roadmap)
- Discussione architettura cifratura file lato client (roadmap)
- Discussione architettura server locale / Mac Mini (escluso per MVP)

---

## [2026-11] v0.8 — Intervista revisore reale + correzioni dominio

- Intervista con revisore legale praticante → gap analysis funzionale
- Identificato: mancanza circolarizzazione (conferme dirette a terzi)
- Identificato: distinzione documenti interni vs esterni
- Aggiunta gestione multi-file per singolo item checklist con drawer dettaglio
- AI bulk upload: confidence scoring + rilevamento duplicati
- Naming dinamico documenti con estrazione anno da contenuto

---

## [2026-09] v0.7 — Modulo chiusura esercizio (P6)

- Implementata chiusura esercizio (P6)
- Aggregazione automatica 4 verifiche trimestrali
- 4 tipi di giudizio: positivo, con rilievi, negativo, impossibilità a procedere
- Generazione relazione annuale sindaco via AI
- Generazione relazione al bilancio (per ruoli con delega revisione)
- Stampa PDF relazioni

---

## [2026-08] v0.6 — Verifiche trimestrali (P5)

- Implementate verifiche trimestrali (P5)
- Checklist 17 voci in 4 aree (Rischio, Libri sociali, Contabilità, Compliance)
- Alert automatici: cassa negativa, LIPE mancanti, verbali non vidimati
- Generazione verbale trimestrale via AI
- **Bug noto:** finestre calcolate su calendario fisso Q1-Q4
- **Fix parziale:** aggiunta colonna `data_nomina_revisore` su DB (patch SQL)
- Funzione `calcolaFinestreTrimestrali` con ramo dinamico da data nomina

---

## [2026-07] v0.5 — Pre-incarico (P4)

- Implementato modulo pre-incarico (P4)
- Preventivo con calcolo compenso (tariffa × ore)
- Lettera d'incarico con dati cliente/revisore
- Dichiarazione assenza cause di ineleggibilità
- Dichiarazione di accettazione della nomina
- Dichiarazione di indipendenza (spunta manuale)
- Generazione libro sindaco (numerazione pagine configurabile)
- Tutti i documenti generati via `window.print()` su HTML dedicato

---

## [2026-07] v0.4 — Fascicolo permanente (P3)

- Implementato fascicolo permanente (P3)
- Upload visura camerale + estrazione AI dati societari
- Lista documenti permanenti con stato Sì/No/upload
- UPSERT su Supabase (`fascicolo_permanente`, `fascicolo_file`)
- Protezione modifica con avviso "stai modificando il fascicolo permanente"

---

## [2026-07] v0.3 — Gestione clienti + Supabase reale

- Rimossi tutti i mock data (AREAS, CLIENTS hardcoded)
- Integrazione Supabase: tabelle `clienti`, `revisori`, `esercizi`
- Wizard creazione cliente: modalità auto (upload visura) e manuale
- Scelta ruolo alla creazione cliente (5 tipi)
- Soft-delete clienti (archiviazione)
- Hard-delete con conferma in 3 step
- Dashboard KPI da dati reali Supabase

---

## [2026-06] v0.2 — Auth + struttura base

- Login revisore via Supabase Auth (email/password)
- Login cliente separato (credenziali custom in localStorage)
- Profilo revisore (P1): campi albo ODCEC, Registro Revisori, polizza
- Integrazione Cloudflare Worker come proxy AI (chiave Anthropic server-side)
- Struttura sidebar + navigazione SPA custom

---

## [2026-05] v0.1 — Prototipo con mock data

- Prima versione funzionante come SPA
- Mock data hardcoded: clienti Alpha Srl, Beta Holding, Gamma Srl
- Checklist documenti per area (Bilancio, Banche, Clienti, ecc.)
- Generatore email sollecito
- Pricing modal Trial/Pro
- Deploy su Netlify (`resplendent-klepon-ad8b26.netlify.app`)

---

## Decisioni architetturali registrate

| Data | Decisione | Motivazione |
|---|---|---|
| 2026-05 | Single HTML file | Zero build step, deploy drag-and-drop Netlify |
| 2026-06 | Supabase Frankfurt | GDPR compliance, dati in EU |
| 2026-06 | Cloudflare Worker come proxy | Non esporre chiave Anthropic nel frontend |
| 2026-07 | localStorage per verifiche trimestrali | Rapidità implementazione MVP, da migrare su DB |
| 2026-07 | window.print() per PDF | Zero dipendenze, funziona ovunque |
| 2026-11 | No React/Vue | Mantenere semplicità stack, no build step |
| 2026-12 | No server locale/Mac Mini | Complessità eccessiva per MVP, costo alto |
| 2026-12 | Cifratura lato client pianificata | Privacy dati cliente: file criptati prima dell'upload |
