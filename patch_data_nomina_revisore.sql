-- ══════════════════════════════════════════════════════════════
--  RevisorAI — Patch: data nomina revisore per trimestri dinamici
--  Incolla nell'SQL Editor di Supabase ed esegui
-- ══════════════════════════════════════════════════════════════

ALTER TABLE public.clienti
  ADD COLUMN IF NOT EXISTS data_nomina_revisore DATE,
  ADD COLUMN IF NOT EXISTS cliente_storico BOOLEAN DEFAULT false;

COMMENT ON COLUMN public.clienti.data_nomina_revisore IS 'Data di nomina del revisore/sindaco — usata per calcolare le finestre di verifica trimestrale dinamiche';
COMMENT ON COLUMN public.clienti.cliente_storico IS 'Se true, il mandato è già in corso da anni precedenti e i trimestri sono già normalizzati sul calendario standard';
