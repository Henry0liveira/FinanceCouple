-- ============================================================
-- ADICIONAR COLUNA casal_id EM TODAS AS TABELAS
-- ============================================================

ALTER TABLE transacoes ADD COLUMN casal_id UUID NULL;
ALTER TABLE metas ADD COLUMN casal_id UUID NULL;
ALTER TABLE contas ADD COLUMN casal_id UUID NULL;
ALTER TABLE orcamentos ADD COLUMN casal_id UUID NULL;
ALTER TABLE lembretes ADD COLUMN casal_id UUID NULL;

-- ============================================================
-- ATUALIZAR REGISTROS EXISTENTES COM O CASAL_ID
-- ============================================================

-- Para transacoes
UPDATE transacoes t
SET casal_id = c.id
FROM casais c
WHERE t.user_id = c.user1_id OR t.user_id = c.user2_id;

-- Para metas
UPDATE metas m
SET casal_id = c.id
FROM casais c
WHERE m.user_id = c.user1_id OR m.user_id = c.user2_id;

-- Para contas
UPDATE contas ct
SET casal_id = c.id
FROM casais c
WHERE ct.user_id = c.user1_id OR ct.user_id = c.user2_id;

-- Para orcamentos
UPDATE orcamentos o
SET casal_id = c.id
FROM casais c
WHERE o.user_id = c.user1_id OR o.user_id = c.user2_id;

-- Para lembretes
UPDATE lembretes l
SET casal_id = c.id
FROM casais c
WHERE l.user_id = c.user1_id OR l.user_id = c.user2_id;

-- ============================================================
-- CRIAR ÍNDICES PARA MELHOR PERFORMANCE
-- ============================================================

CREATE INDEX idx_transacoes_casal_id ON transacoes(casal_id);
CREATE INDEX idx_metas_casal_id ON metas(casal_id);
CREATE INDEX idx_contas_casal_id ON contas(casal_id);
CREATE INDEX idx_orcamentos_casal_id ON orcamentos(casal_id);
CREATE INDEX idx_lembretes_casal_id ON lembretes(casal_id);

-- ============================================================
-- ATUALIZAR POLÍTICAS RLS
-- ============================================================

-- Disabilitar RLS antigas se existirem
DROP POLICY IF EXISTS "Usuário vê seus próprios dados" ON transacoes;
DROP POLICY IF EXISTS "Usuário vê dados compartilhados do parceiro" ON transacoes;

DROP POLICY IF EXISTS "Usuário vê seus próprios dados" ON metas;
DROP POLICY IF EXISTS "Usuário vê dados compartilhados do parceiro" ON metas;

DROP POLICY IF EXISTS "Usuário vê seus próprios dados" ON contas;
DROP POLICY IF EXISTS "Usuário vê dados compartilhados do parceiro" ON contas;

DROP POLICY IF EXISTS "Usuário vê seus próprios dados" ON orcamentos;
DROP POLICY IF EXISTS "Usuário vê dados compartilhados do parceiro" ON orcamentos;

DROP POLICY IF EXISTS "Usuário vê seus próprios dados" ON lembretes;
DROP POLICY IF EXISTS "Usuário vê dados compartilhados do parceiro" ON lembretes;

DROP POLICY IF EXISTS "Membro vê seu casal" ON casais;
DROP POLICY IF EXISTS "Membro atualiza seu casal" ON casais;
DROP POLICY IF EXISTS "Membro cria casal" ON casais;

-- ============================================================
-- CRIAR NOVAS POLÍTICAS RLS COM CASAL_ID
-- ============================================================

-- CASAIS
CREATE POLICY "Membro vê seu casal"
ON casais
FOR SELECT
USING (user1_id = auth.uid() OR user2_id = auth.uid());

CREATE POLICY "Membro atualiza seu casal"
ON casais
FOR UPDATE
USING (user1_id = auth.uid() OR user2_id = auth.uid())
WITH CHECK (user1_id = auth.uid() OR user2_id = auth.uid());

CREATE POLICY "Membro cria casal"
ON casais
FOR INSERT
WITH CHECK (user1_id = auth.uid() OR user2_id = auth.uid());

-- TRANSACOES
DROP POLICY IF EXISTS "Usuário vê transações do seu casal" ON transacoes;

CREATE POLICY "Usuário vê transações do seu casal"
ON transacoes
FOR SELECT
USING (
  user_id = auth.uid()
  OR (
    casal_id IS NOT NULL
    AND casal_id IN (
      SELECT DISTINCT t2.casal_id
      FROM transacoes t2
      WHERE t2.user_id = auth.uid()
        AND t2.casal_id IS NOT NULL
    )
  )
);

CREATE POLICY "Usuário insere transações"
ON transacoes
FOR INSERT
WITH CHECK (user_id = auth.uid());

CREATE POLICY "Usuário atualiza suas transações"
ON transacoes
FOR UPDATE
USING (user_id = auth.uid());

CREATE POLICY "Usuário deleta suas transações"
ON transacoes
FOR DELETE
USING (user_id = auth.uid());

-- METAS
CREATE POLICY "Usuário vê metas do seu casal"
ON metas
FOR SELECT
USING (
  casal_id IS NOT NULL 
  AND casal_id IN (
    SELECT id FROM casais 
    WHERE user1_id = auth.uid() OR user2_id = auth.uid()
  )
  OR user_id = auth.uid()
);

CREATE POLICY "Usuário insere metas"
ON metas
FOR INSERT
WITH CHECK (user_id = auth.uid());

CREATE POLICY "Usuário atualiza suas metas"
ON metas
FOR UPDATE
USING (user_id = auth.uid());

CREATE POLICY "Usuário deleta suas metas"
ON metas
FOR DELETE
USING (user_id = auth.uid());

-- CONTAS
CREATE POLICY "Usuário vê contas do seu casal"
ON contas
FOR SELECT
USING (
  casal_id IS NOT NULL 
  AND casal_id IN (
    SELECT id FROM casais 
    WHERE user1_id = auth.uid() OR user2_id = auth.uid()
  )
  OR user_id = auth.uid()
);

CREATE POLICY "Usuário insere contas"
ON contas
FOR INSERT
WITH CHECK (user_id = auth.uid());

CREATE POLICY "Usuário atualiza suas contas"
ON contas
FOR UPDATE
USING (user_id = auth.uid());

CREATE POLICY "Usuário deleta suas contas"
ON contas
FOR DELETE
USING (user_id = auth.uid());

-- ORCAMENTOS
CREATE POLICY "Usuário vê orçamentos do seu casal"
ON orcamentos
FOR SELECT
USING (
  casal_id IS NOT NULL 
  AND casal_id IN (
    SELECT id FROM casais 
    WHERE user1_id = auth.uid() OR user2_id = auth.uid()
  )
  OR user_id = auth.uid()
);

CREATE POLICY "Usuário insere orçamentos"
ON orcamentos
FOR INSERT
WITH CHECK (user_id = auth.uid());

CREATE POLICY "Usuário atualiza seus orçamentos"
ON orcamentos
FOR UPDATE
USING (user_id = auth.uid());

CREATE POLICY "Usuário deleta seus orçamentos"
ON orcamentos
FOR DELETE
USING (user_id = auth.uid());

-- LEMBRETES
CREATE POLICY "Usuário vê lembretes do seu casal"
ON lembretes
FOR SELECT
USING (
  casal_id IS NOT NULL 
  AND casal_id IN (
    SELECT id FROM casais 
    WHERE user1_id = auth.uid() OR user2_id = auth.uid()
  )
  OR user_id = auth.uid()
);

CREATE POLICY "Usuário insere lembretes"
ON lembretes
FOR INSERT
WITH CHECK (user_id = auth.uid());

CREATE POLICY "Usuário atualiza seus lembretes"
ON lembretes
FOR UPDATE
USING (user_id = auth.uid());

CREATE POLICY "Usuário deleta seus lembretes"
ON lembretes
FOR DELETE
USING (user_id = auth.uid());

-- ============================================================
-- LIMPEZA GLOBAL DE METADATA LEGADO (USUARIOS SEM CASAL REAL)
-- ============================================================
-- Este bloco limpa casal_codigo, casal_role e partner_name no auth.users
-- apenas de usuarios que NAO tenham casal completo na tabela casais.
-- Execute como owner/admin no SQL Editor do Supabase.

UPDATE auth.users u
SET raw_user_meta_data =
  COALESCE(u.raw_user_meta_data, '{}'::jsonb)
    - 'casal_codigo'
    - 'casal_role'
    - 'partner_name'
WHERE NOT EXISTS (
  SELECT 1
  FROM casais c
  WHERE (c.user1_id = u.id OR c.user2_id = u.id)
    AND c.user1_id IS NOT NULL
    AND c.user2_id IS NOT NULL
);
