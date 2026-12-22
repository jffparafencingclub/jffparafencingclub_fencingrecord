-- =====================================================================
-- Fencing Record - Future Server DB Migration Schema
-- Compatible with SQLite / Cloudflare D1 / PostgreSQL / Supabase
-- =====================================================================

-- 1. 記録本体 (IndexedDB: entries)
CREATE TABLE IF NOT EXISTS entries (
  id         TEXT PRIMARY KEY,
  title      TEXT NOT NULL,
  entry_date TEXT NOT NULL, -- YYYY-MM-DD
  weapon     TEXT NOT NULL CHECK (weapon IN ('エペ', 'フルーレ', 'サーブル')),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_entries_date ON entries (entry_date DESC);
CREATE INDEX IF NOT EXISTS idx_entries_weapon ON entries (weapon);

-- 2. 日記の小項目 (entry.items[])
CREATE TABLE IF NOT EXISTS sub_items (
  id         TEXT PRIMARY KEY,
  entry_id   TEXT NOT NULL REFERENCES entries(id) ON DELETE CASCADE,
  sort_order INTEGER NOT NULL DEFAULT 0,
  heading    TEXT NOT NULL DEFAULT '',
  font_size  TEXT NOT NULL DEFAULT 'md' CHECK (font_size IN ('sm', 'md', 'lg', 'xl')),
  comment    TEXT NOT NULL DEFAULT ''
);

-- 3. 対戦スコア (subItem.scores[])
CREATE TABLE IF NOT EXISTS scores (
  id          TEXT PRIMARY KEY,
  sub_item_id TEXT NOT NULL REFERENCES sub_items(id) ON DELETE CASCADE,
  sort_order  INTEGER NOT NULL DEFAULT 0,
  player_a    TEXT NOT NULL DEFAULT '',
  player_b    TEXT NOT NULL DEFAULT '',
  score_a     INTEGER NOT NULL DEFAULT 0 CHECK (score_a BETWEEN 0 AND 50),
  score_b     INTEGER NOT NULL DEFAULT 0 CHECK (score_b BETWEEN 0 AND 50)
);

-- 4. メディアメタデータ (IndexedDB: media)
CREATE TABLE IF NOT EXISTS media (
  id          TEXT PRIMARY KEY,
  sub_item_id TEXT REFERENCES sub_items(id) ON DELETE SET NULL,
  kind        TEXT NOT NULL CHECK (kind IN ('image', 'video')),
  mime_type   TEXT NOT NULL,
  file_name   TEXT NOT NULL,
  storage_key TEXT, -- S3 / R2 / Cloud Storage object key
  thumbnail   TEXT,
  duration    REAL NOT NULL DEFAULT 0,
  created_at  INTEGER NOT NULL
);

-- 5. 入力履歴 (localStorage + settings.history_players)
CREATE TABLE IF NOT EXISTS input_histories (
  category   TEXT NOT NULL CHECK (category IN ('events', 'players', 'matchups')),
  value      TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (category, value)
);

-- 6. アプリ設定 (localStorage: autoResize)
CREATE TABLE IF NOT EXISTS app_settings (
  setting_key   TEXT PRIMARY KEY,
  setting_value TEXT NOT NULL -- JSON文字列
);

-- =====================================================================
-- Initial Seed Data
-- =====================================================================
INSERT INTO entries (id, title, entry_date, weapon, created_at, updated_at) VALUES
  ('entry_seed_epee_01',   '週末エペ練習試合',               '2026-12-22', 'エペ',     1797746883164, 1797746883164),
  ('entry_seed_foil_02',   'フルーレ基礎・実戦練習',         '2026-12-22', 'フルーレ', 1797833283164,  1797833283164),
  ('entry_seed_sabre_03',  'サーブル強化試合（初期サンプル）','2026-12-22', 'サーブル', 1797919683164,             1797919683164)
ON CONFLICT (id) DO NOTHING;

INSERT INTO sub_items (id, entry_id, sort_order, heading, font_size, comment) VALUES
  ('sub_seed_epee_01',  'entry_seed_epee_01',  0, '第1プール',           'md', 'フレッシュのタイミングが良くなってきた。次は距離を詰めすぎない意識を持つ。'),
  ('sub_seed_foil_01',  'entry_seed_foil_02',  0, 'ファイティング練習',   'md', 'マルシェからの優先権争いが安定。相手の引き込みに対するセカンドインテンションを強化したい。'),
  ('sub_seed_sabre_01', 'entry_seed_sabre_03', 0, '15本勝負',             'md', 'スタートの1本目で主導権を取れたのが大きかった。後半のディフェンス時の足幅を意識する。')
ON CONFLICT (id) DO NOTHING;

INSERT INTO scores (id, sub_item_id, sort_order, player_a, player_b, score_a, score_b) VALUES
  ('sc_seed_01', 'sub_seed_epee_01',  0, '自分', '佐藤',  5,  3),
  ('sc_seed_02', 'sub_seed_epee_01',  1, '自分', '鈴木',  4,  5),
  ('sc_seed_03', 'sub_seed_foil_01',  0, '自分', '高橋', 10,  7),
  ('sc_seed_04', 'sub_seed_sabre_01', 0, '自分', '田中', 15, 12)
ON CONFLICT (id) DO NOTHING;

INSERT INTO input_histories (category, value, sort_order) VALUES
  ('events',   '週末エペ練習試合',               0),
  ('events',   'フルーレ基礎・実戦練習',         1),
  ('events',   'サーブル強化試合（初期サンプル）',2),
  ('players',  '自分', 0),
  ('players',  '佐藤', 1),
  ('players',  '鈴木', 2),
  ('players',  '高橋', 3),
  ('players',  '田中', 4),
  ('matchups', '自分 vs 佐藤', 0),
  ('matchups', '自分 vs 鈴木', 1),
  ('matchups', '自分 vs 高橋', 2),
  ('matchups', '自分 vs 田中', 3)
ON CONFLICT (category, value) DO NOTHING;

INSERT INTO app_settings (setting_key, setting_value) VALUES
  ('autoResizeEnabled', 'true')
ON CONFLICT (setting_key) DO NOTHING;
