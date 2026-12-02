-- ══════════════════════════════════════════════════════════════
--  RevisorAI — Patch: vincoli unicità P.IVA e CF per revisore
--  Incolla nell'SQL Editor di Supabase ed esegui
-- ══════════════════════════════════════════════════════════════

-- Unique index: stessa P.IVA non può apparire due volte per lo stesso revisore
CREATE UNIQUE INDEX IF NOT EXISTS idx_clienti_unique_piva
  ON public.clienti (revisore_id, piva)
  WHERE piva IS NOT NULL AND piva != '';

-- Unique index: stesso CF non può apparire due volte per lo stesso revisore  
CREATE UNIQUE INDEX IF NOT EXISTS idx_clienti_unique_cf
  ON public.clienti (revisore_id, cf)
  WHERE cf IS NOT NULL AND cf != '';
