ALTER TABLE public.estabelecimentos
  ADD COLUMN IF NOT EXISTS imagem_url TEXT,
  ADD COLUMN IF NOT EXISTS imagekit_file_id TEXT;