-- ══════════════════════════════════════════════════════════════
--  RevisorAI — Schema DB v1.0
--  Supabase / PostgreSQL
--  Progetto: RevisoreAI-prod (eu-central-1)
-- ══════════════════════════════════════════════════════════════

-- ── Estensioni ────────────────────────────────────────────────
create extension if not exists "uuid-ossp";

-- ══════════════════════════════════════════════════════════════
--  TABELLA: revisori
--  Un record per ogni utente/revisore (collegato a Supabase Auth)
-- ══════════════════════════════════════════════════════════════
create table public.revisori (
  id                  uuid primary key default uuid_generate_v4(),
  auth_user_id        uuid unique references auth.users(id) on delete cascade,

  -- Dati anagrafici
  nome                text,
  cognome             text,
  citta               text,
  indirizzo           text,

  -- Iscrizione ODCEC
  odcec_num           text,
  odcec_data          date,
  odcec_ordine        text,
  odcec_verificato    boolean not null default false,

  -- Registro Revisori Legali
  rl_num              text,
  rl_gu               text,
  rl_verificato       boolean not null default false,

  -- Polizza assicurativa
  polizza_num         text,
  polizza_compagnia   text,

  -- Piano
  piano               text not null default 'trial' check (piano in ('trial','pro')),
  trial_scade_il      timestamptz,

  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

-- ══════════════════════════════════════════════════════════════
--  TABELLA: clienti
--  Ogni revisore gestisce i propri clienti
-- ══════════════════════════════════════════════════════════════
create table public.clienti (
  id                  uuid primary key default uuid_generate_v4(),
  revisore_id         uuid not null references public.revisori(id) on delete cascade,

  -- Anagrafica
  ragione_sociale     text not null,
  forma_giuridica     text,
  piva                text,
  cf                  text,
  sede_legale         text,
  pec                 text,

  -- Dati camerali
  rea_num             text,
  rea_cciaa           text,
  capitale_sociale    numeric(15,2),

  -- Mandato
  ruolo_mandato       text check (ruolo_mandato in (
                        'revisore_legale',
                        'sindaco_unico',
                        'collegio_sindacale',
                        'sindaco_unico_revisione',
                        'collegio_sindacale_revisione'
                      )),

  -- Accesso area cliente
  client_password     text,

  -- Stato
  attivo              boolean not null default true,

  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

-- ══════════════════════════════════════════════════════════════
--  TABELLA: fascicolo_permanente
--  Dati estratti da visura + info stabili del cliente
-- ══════════════════════════════════════════════════════════════
create table public.fascicolo_permanente (
  id                        uuid primary key default uuid_generate_v4(),
  cliente_id                uuid not null unique references public.clienti(id) on delete cascade,

  -- Dati da visura
  amministratore_nome       text,
  amministratore_nomina     date,
  data_scadenza_mandato     date,
  esercizio_inizio_mese     int check (esercizio_inizio_mese between 1 and 12),
  revisore_precedente       text,

  -- Flag documenti permanenti
  -- Per ogni documento: null = non valutato, true = presente+caricato, false = assente (alert)
  doc_atto_costitutivo      boolean,
  doc_visura_storica        boolean,
  doc_organigramma          boolean,
  doc_deleghe               boolean,
  doc_modello_231           boolean,
  doc_codice_etico          boolean,
  doc_piano_industriale     boolean,
  doc_controllo_interno     boolean,
  doc_bilancio_precedente   boolean,
  doc_libro_cespiti_prec    boolean,
  doc_libro_inventari_prec  boolean,
  doc_libro_iva_prec        boolean,
  doc_dichiarazioni_prec    boolean,

  updated_at                timestamptz not null default now()
);

-- ══════════════════════════════════════════════════════════════
--  TABELLA: fascicolo_file
--  File caricati nel fascicolo permanente (Supabase Storage)
-- ══════════════════════════════════════════════════════════════
create table public.fascicolo_file (
  id              uuid primary key default uuid_generate_v4(),
  cliente_id      uuid not null references public.clienti(id) on delete cascade,
  tipo_documento  text not null,   -- es. 'atto_costitutivo', 'visura_storica'
  file_name       text not null,
  file_path       text not null,   -- path in Supabase Storage
  file_size       bigint,
  uploaded_at     timestamptz not null default now()
);

-- ══════════════════════════════════════════════════════════════
--  TABELLA: esercizi
--  Anno fiscale per cliente — ogni anno è un esercizio separato
-- ══════════════════════════════════════════════════════════════
create table public.esercizi (
  id              uuid primary key default uuid_generate_v4(),
  cliente_id      uuid not null references public.clienti(id) on delete cascade,
  anno            int not null,
  data_inizio     date not null,
  data_fine       date not null,
  stato           text not null default 'in_corso' check (stato in ('in_corso','chiuso')),
  created_at      timestamptz not null default now(),

  unique (cliente_id, anno)
);

-- ══════════════════════════════════════════════════════════════
--  TABELLA: documenti_esercizio
--  Checklist documenti per area, per esercizio
-- ══════════════════════════════════════════════════════════════
create table public.documenti_esercizio (
  id              uuid primary key default uuid_generate_v4(),
  esercizio_id    uuid not null references public.esercizi(id) on delete cascade,
  area            text not null,   -- es. 'bilancio', 'banche', 'personale'
  nome_documento  text not null,
  priorita        text default 'normale' check (priorita in ('urgente','media','normale')),
  ricevuto        boolean not null default false,
  file_name       text,
  file_path       text,
  note            text,
  updated_at      timestamptz not null default now()
);

-- ══════════════════════════════════════════════════════════════
--  TABELLA: verifiche_trimestrali
--  Q1-Q4 per ruoli sindaco/collegio
-- ══════════════════════════════════════════════════════════════
create table public.verifiche_trimestrali (
  id                    uuid primary key default uuid_generate_v4(),
  esercizio_id          uuid not null references public.esercizi(id) on delete cascade,
  trimestre             int not null check (trimestre between 1 and 4),
  data_inizio           date,
  data_fine             date,
  num_verbale           int,
  tipo_assemblea        text default 'ordinaria' check (tipo_assemblea in ('ordinaria','straordinaria')),
  notaio_nome           text,
  notaio_data           date,
  verbale_testo         text,   -- testo generato/modificato dal revisore
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),

  unique (esercizio_id, trimestre)
);

-- ══════════════════════════════════════════════════════════════
--  TABELLA: checklist_voci
--  Singole voci di controllo per verifica trimestrale
-- ══════════════════════════════════════════════════════════════
create table public.checklist_voci (
  id                uuid primary key default uuid_generate_v4(),
  verifica_id       uuid not null references public.verifiche_trimestrali(id) on delete cascade,
  area              text not null,   -- 'A','B','C','D'
  titolo            text not null,
  descrizione       text,
  esito             text check (esito in ('si','no','na')),
  documento_fonte   text,
  riferimento       text,
  note              text,
  updated_at        timestamptz not null default now()
);

-- ══════════════════════════════════════════════════════════════
--  TABELLA: alert_anomalie
--  Alert e anomalie per esercizio
-- ══════════════════════════════════════════════════════════════
create table public.alert_anomalie (
  id              uuid primary key default uuid_generate_v4(),
  esercizio_id    uuid not null references public.esercizi(id) on delete cascade,
  priorita        text not null check (priorita in ('critica','da_verificare','informativa')),
  area            text,
  testo           text not null,
  risolto         boolean not null default false,
  created_at      timestamptz not null default now()
);

-- ══════════════════════════════════════════════════════════════
--  INDICI
-- ══════════════════════════════════════════════════════════════
create index idx_clienti_revisore      on public.clienti(revisore_id);
create index idx_esercizi_cliente      on public.esercizi(cliente_id);
create index idx_doc_esercizio         on public.documenti_esercizio(esercizio_id);
create index idx_verifiche_esercizio   on public.verifiche_trimestrali(esercizio_id);
create index idx_checklist_verifica    on public.checklist_voci(verifica_id);
create index idx_alert_esercizio       on public.alert_anomalie(esercizio_id);
create index idx_fascicolo_file_client on public.fascicolo_file(cliente_id);

-- ══════════════════════════════════════════════════════════════
--  TRIGGER: updated_at automatico
-- ══════════════════════════════════════════════════════════════
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger trg_revisori_updated
  before update on public.revisori
  for each row execute function public.set_updated_at();

create trigger trg_clienti_updated
  before update on public.clienti
  for each row execute function public.set_updated_at();

create trigger trg_fascicolo_updated
  before update on public.fascicolo_permanente
  for each row execute function public.set_updated_at();

create trigger trg_doc_esercizio_updated
  before update on public.documenti_esercizio
  for each row execute function public.set_updated_at();

create trigger trg_verifiche_updated
  before update on public.verifiche_trimestrali
  for each row execute function public.set_updated_at();

create trigger trg_checklist_updated
  before update on public.checklist_voci
  for each row execute function public.set_updated_at();

-- ══════════════════════════════════════════════════════════════
--  ROW LEVEL SECURITY
--  Ogni revisore vede SOLO i propri dati.
--  Multi-tenant garantito a livello DB senza logica applicativa.
-- ══════════════════════════════════════════════════════════════

-- Abilita RLS su tutte le tabelle
alter table public.revisori              enable row level security;
alter table public.clienti               enable row level security;
alter table public.fascicolo_permanente  enable row level security;
alter table public.fascicolo_file        enable row level security;
alter table public.esercizi              enable row level security;
alter table public.documenti_esercizio   enable row level security;
alter table public.verifiche_trimestrali enable row level security;
alter table public.checklist_voci        enable row level security;
alter table public.alert_anomalie        enable row level security;

-- ── revisori: ogni utente vede solo il proprio record ─────────
create policy "revisori: select own"
  on public.revisori for select
  using (auth_user_id = auth.uid());

create policy "revisori: insert own"
  on public.revisori for insert
  with check (auth_user_id = auth.uid());

create policy "revisori: update own"
  on public.revisori for update
  using (auth_user_id = auth.uid());

-- ── clienti: accesso tramite revisore_id ─────────────────────
create policy "clienti: select own"
  on public.clienti for select
  using (revisore_id = (select id from public.revisori where auth_user_id = auth.uid()));

create policy "clienti: insert own"
  on public.clienti for insert
  with check (revisore_id = (select id from public.revisori where auth_user_id = auth.uid()));

create policy "clienti: update own"
  on public.clienti for update
  using (revisore_id = (select id from public.revisori where auth_user_id = auth.uid()));

create policy "clienti: delete own"
  on public.clienti for delete
  using (revisore_id = (select id from public.revisori where auth_user_id = auth.uid()));

-- ── fascicolo_permanente: accesso tramite cliente ─────────────
create policy "fascicolo: all own"
  on public.fascicolo_permanente for all
  using (
    cliente_id in (
      select id from public.clienti
      where revisore_id = (select id from public.revisori where auth_user_id = auth.uid())
    )
  );

-- ── fascicolo_file ────────────────────────────────────────────
create policy "fascicolo_file: all own"
  on public.fascicolo_file for all
  using (
    cliente_id in (
      select id from public.clienti
      where revisore_id = (select id from public.revisori where auth_user_id = auth.uid())
    )
  );

-- ── esercizi ──────────────────────────────────────────────────
create policy "esercizi: all own"
  on public.esercizi for all
  using (
    cliente_id in (
      select id from public.clienti
      where revisore_id = (select id from public.revisori where auth_user_id = auth.uid())
    )
  );

-- ── documenti_esercizio ───────────────────────────────────────
create policy "documenti_esercizio: all own"
  on public.documenti_esercizio for all
  using (
    esercizio_id in (
      select e.id from public.esercizi e
      join public.clienti c on c.id = e.cliente_id
      where c.revisore_id = (select id from public.revisori where auth_user_id = auth.uid())
    )
  );

-- ── verifiche_trimestrali ─────────────────────────────────────
create policy "verifiche: all own"
  on public.verifiche_trimestrali for all
  using (
    esercizio_id in (
      select e.id from public.esercizi e
      join public.clienti c on c.id = e.cliente_id
      where c.revisore_id = (select id from public.revisori where auth_user_id = auth.uid())
    )
  );

-- ── checklist_voci ────────────────────────────────────────────
create policy "checklist_voci: all own"
  on public.checklist_voci for all
  using (
    verifica_id in (
      select v.id from public.verifiche_trimestrali v
      join public.esercizi e on e.id = v.esercizio_id
      join public.clienti c on c.id = e.cliente_id
      where c.revisore_id = (select id from public.revisori where auth_user_id = auth.uid())
    )
  );

-- ── alert_anomalie ────────────────────────────────────────────
create policy "alert: all own"
  on public.alert_anomalie for all
  using (
    esercizio_id in (
      select e.id from public.esercizi e
      join public.clienti c on c.id = e.cliente_id
      where c.revisore_id = (select id from public.revisori where auth_user_id = auth.uid())
    )
  );

-- ══════════════════════════════════════════════════════════════
--  STORAGE BUCKET: documenti
--  Path convention: /{revisore_id}/{cliente_id}/{tipo}/filename
-- ══════════════════════════════════════════════════════════════
insert into storage.buckets (id, name, public)
values ('documenti', 'documenti', false)
on conflict do nothing;

create policy "storage: upload own"
  on storage.objects for insert
  with check (
    bucket_id = 'documenti'
    and (storage.foldername(name))[1] = (
      select id::text from public.revisori where auth_user_id = auth.uid()
    )
  );

create policy "storage: read own"
  on storage.objects for select
  using (
    bucket_id = 'documenti'
    and (storage.foldername(name))[1] = (
      select id::text from public.revisori where auth_user_id = auth.uid()
    )
  );

create policy "storage: delete own"
  on storage.objects for delete
  using (
    bucket_id = 'documenti'
    and (storage.foldername(name))[1] = (
      select id::text from public.revisori where auth_user_id = auth.uid()
    )
  );

-- ══════════════════════════════════════════════════════════════
--  FUNZIONE: crea_revisore_da_auth
--  Chiamata automaticamente al signup tramite trigger Auth
--  Crea il record in public.revisori appena l'utente si registra
-- ══════════════════════════════════════════════════════════════
create or replace function public.crea_revisore_da_auth()
returns trigger language plpgsql security definer as $$
begin
  insert into public.revisori (auth_user_id)
  values (new.id)
  on conflict (auth_user_id) do nothing;
  return new;
end;
$$;

create trigger trg_crea_revisore
  after insert on auth.users
  for each row execute function public.crea_revisore_da_auth();
