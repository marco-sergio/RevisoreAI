# RevisorAI — Schema Database Supabase

**Progetto Supabase:** `tdbenkcspmvaiqelfpdb`
**Regione:** `eu-central-1` (Frankfurt)
**URL:** `https://tdbenkcspmvaiqelfpdb.supabase.co`

---

## Tabella: `revisori`

Profilo del revisore legale. Una riga per utente autenticato.

| Colonna | Tipo | Note |
|---|---|---|
| `id` | `uuid` | PK, FK → `auth.users.id` |
| `email` | `text` | Email dell'utente |
| `nome` | `text` | Nome e cognome |
| `studio` | `text` | Nome dello studio |
| `citta` | `text` | Città sede operativa |
| `indirizzo` | `text` | Indirizzo ufficio |
| `telefono` | `text` | |
| `albo_odcec_numero` | `text` | N. iscrizione ODCEC |
| `albo_odcec_data` | `date` | Data iscrizione ODCEC |
| `albo_odcec_ordine` | `text` | Es. "ODCEC di Torino" |
| `albo_odcec_verificato` | `boolean` | Flag manuale verifica |
| `registro_revisori_numero` | `text` | N. Registro Revisori MEF |
| `registro_revisori_gu` | `text` | Riferimento Gazzetta Ufficiale |
| `registro_revisori_verificato` | `boolean` | Flag manuale verifica |
| `polizza_numero` | `text` | N. polizza assicurativa |
| `polizza_compagnia` | `text` | Compagnia emittente |
| `piano` | `text` | `'trial'` \| `'pro'` |
| `trial_scadenza` | `timestamptz` | Data scadenza trial |
| `created_at` | `timestamptz` | Auto |

---

## Tabella: `clienti`

Un cliente per ogni mandato gestito dal revisore.

| Colonna | Tipo | Note |
|---|---|---|
| `id` | `uuid` | PK |
| `revisore_id` | `uuid` | FK → `revisori.id` |
| `ragione_sociale` | `text` | |
| `piva` | `text` | Partita IVA |
| `cf` | `text` | Codice fiscale |
| `forma_giuridica` | `text` | Es. "S.R.L.", "S.P.A." |
| `sede_legale` | `text` | |
| `pec` | `text` | |
| `rea_numero` | `text` | Numero REA |
| `rea_cciaa` | `text` | CCIAA di iscrizione |
| `amministratore` | `text` | Nome amministratore/presidente CDA |
| `data_nomina_amm` | `date` | Data nomina amministratore |
| `capitale_sociale` | `numeric` | |
| `esercizio_contabile` | `text` | Es. "01/01-31/12" |
| `revisore_precedente` | `text` | Nome revisore precedente se presente |
| `ruolo` | `text` | Ruolo del revisore: `'revisore_legale'` \| `'sindaco_unico'` \| `'collegio_sindacale'` \| `'sindaco_unico_revisione'` \| `'collegio_sindacale_revisione'` |
| `data_nomina_revisore` | `date` | **Data di nomina del revisore** (usata per calcolo finestre trimestrali) |
| `cliente_storico` | `boolean` | Se `true`: usa calendario fisso Q1-Q4 indipendentemente dalla data nomina |
| `anno_esercizio` | `integer` | Anno corrente di revisione |
| `archiviato` | `boolean` | Soft-delete |
| `visura_path` | `text` | Path file visura in Supabase Storage |
| `created_at` | `timestamptz` | Auto |

> **Nota:** `data_nomina_revisore` e `cliente_storico` sono stati aggiunti con la patch `patch_data_nomina_revisore.sql`. Clienti creati prima di questa patch hanno questi campi a NULL/false.

---

## Tabella: `esercizi`

Esercizi contabili per cliente. Struttura predisposta per multi-esercizio
(non ancora completamente implementata nel frontend).

| Colonna | Tipo | Note |
|---|---|---|
| `id` | `uuid` | PK |
| `cliente_id` | `uuid` | FK → `clienti.id` |
| `anno` | `integer` | Anno dell'esercizio |
| `stato` | `text` | `'in_corso'` \| `'chiuso'` |
| `created_at` | `timestamptz` | Auto |

---

## Tabella: `fascicolo_permanente`

Dati societari permanenti per cliente. Una riga per cliente (UPSERT).

| Colonna | Tipo | Note |
|---|---|---|
| `id` | `uuid` | PK |
| `cliente_id` | `uuid` | FK → `clienti.id`, UNIQUE |
| `revisore_id` | `uuid` | FK → `revisori.id` |
| `dati` | `jsonb` | Tutti i campi del fascicolo (flessibile) |
| `documenti` | `jsonb` | Stato presenza documenti (Sì/No + path) |
| `updated_at` | `timestamptz` | Aggiornato ad ogni save |
| `created_at` | `timestamptz` | Auto |

Il campo `dati` contiene un oggetto JSON con tutti i campi del fascicolo:
ragione sociale, forma giuridica, P.IVA, CF, sede, PEC, REA, amministratore,
data scadenza mandato, esercizio contabile, revisore precedente, capitale sociale.

Il campo `documenti` contiene un oggetto JSON con chiavi per ogni documento
permanente (es. `atto_costitutivo`, `visura_storica`, `organigramma`, ecc.)
e valore `{ presente: boolean, path: string|null }`.

---

## Tabella: `fascicolo_file`

File allegati al fascicolo permanente.

| Colonna | Tipo | Note |
|---|---|---|
| `id` | `uuid` | PK |
| `cliente_id` | `uuid` | FK → `clienti.id` |
| `revisore_id` | `uuid` | FK → `revisori.id` |
| `doc_key` | `text` | Chiave documento (es. `'atto_costitutivo'`) |
| `file_name` | `text` | Nome originale file |
| `file_path` | `text` | Path in Supabase Storage |
| `file_size` | `integer` | Dimensione in bytes |
| `created_at` | `timestamptz` | Auto |

---

## Storage Supabase

**Bucket:** `documenti`

Struttura path:
```
documenti/
└── {revisore_id}/
    └── {cliente_id}/
        ├── visura/
        │   └── visura_camerale.pdf
        ├── atto_costitutivo/
        │   └── atto.pdf
        └── {doc_key}/
            └── {file_name}
```

---

## Row Level Security (RLS)

Tutte le tabelle hanno RLS abilitato. Policy standard:

```sql
-- Il revisore vede solo i propri dati
CREATE POLICY "revisore_own_data" ON clienti
  USING (revisore_id = auth.uid());

CREATE POLICY "revisore_own_data" ON fascicolo_permanente
  USING (revisore_id = auth.uid());

CREATE POLICY "revisore_own_data" ON fascicolo_file
  USING (revisore_id = auth.uid());
```

---

## Patches SQL applicate (in ordine cronologico)

### 1. `revisorai_schema.sql`
Schema iniziale — tutte le tabelle di base.

### 2. `patch_data_nomina_revisore.sql`
```sql
ALTER TABLE public.clienti
  ADD COLUMN IF NOT EXISTS data_nomina_revisore DATE,
  ADD COLUMN IF NOT EXISTS cliente_storico BOOLEAN DEFAULT false;
```

### 3. `patch_unique_piva_cf.sql`
Aggiunge vincolo UNIQUE su P.IVA/CF per prevenire duplicati.

---

## Come ricreate il DB da zero

1. Vai su [app.supabase.com](https://app.supabase.com) → progetto → SQL Editor
2. Esegui `revisorai_schema.sql`
3. Esegui `patch_data_nomina_revisore.sql`
4. Esegui `patch_unique_piva_cf.sql`
5. Verifica che RLS sia abilitato su tutte le tabelle
6. Crea il bucket Storage `documenti` con policy pubblica di lettura per utenti autenticati

---

## Tabelle future (roadmap)

```sql
-- Verifiche trimestrali (attualmente in localStorage)
CREATE TABLE verifiche_trimestrali (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  cliente_id      uuid REFERENCES clienti(id),
  esercizio       integer,
  trimestre       integer CHECK (trimestre BETWEEN 1 AND 4),
  dati_json       jsonb,
  verbale_text    text,
  created_at      timestamptz DEFAULT now(),
  updated_at      timestamptz DEFAULT now()
);

-- Analytics anonimizzate
CREATE TABLE analytics_eventi (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tipo_evento     text,  -- 'anomalia_critica', 'relazione_rilievi', 'chiusura_esercizio'
  area            text,
  fascia_fatturato text, -- '<1M', '1-5M', '>5M'
  forma_giuridica text,
  anno_esercizio  integer,
  created_at      timestamptz DEFAULT now()
  -- MAI ragione_sociale, MAI piva, MAI cf
);
```
