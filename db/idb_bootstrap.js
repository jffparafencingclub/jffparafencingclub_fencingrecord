/**
 * Fencing Record - IndexedDB Bootstrap & Seed Utility (Reference ES Module)
 */
export const DB_NAME = 'FencingRecordDB';
export const DB_VERSION = 1;
export const LS_KEYS = {
  events: 'fencing_record_history_events',
  players: 'fencing_record_history_players',
  matchups: 'fencing_record_history_matchups',
  autoResize: 'fencing_record_auto_resize'
};

export function openFencingDB() {
  return new Promise((resolve, reject) => {
    const req = indexedDB.open(DB_NAME, DB_VERSION);
    req.onupgradeneeded = (e) => {
      const d = e.target.result;
      if (!d.objectStoreNames.contains('entries')) d.createObjectStore('entries', { keyPath: 'id' });
      if (!d.objectStoreNames.contains('media')) d.createObjectStore('media', { keyPath: 'id' });
      if (!d.objectStoreNames.contains('settings')) d.createObjectStore('settings', { keyPath: 'key' });
    };
    req.onsuccess = () => resolve(req.result);
    req.onerror = () => reject(req.error);
  });
}

function dataUrlToBlob(dataUrl) {
  const comma = dataUrl.indexOf(',');
  const mime = dataUrl.slice(5, comma).split(';')[0] || 'application/octet-stream';
  const bin = atob(dataUrl.slice(comma + 1).replace(/\s+/g, ''));
  const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
  return new Blob([bytes], { type: mime });
}

export async function seedFromJsonUrl(seedUrl = './db/seed_backup.json') {
  const res = await fetch(seedUrl, { cache: 'no-cache' });
  if (!res.ok) throw new Error(`Failed to fetch seed: ${res.status}`);
  const data = await res.json();
  if (!Array.isArray(data.entries) || data.entries.length === 0) return 0;

  const mediaRecords = (Array.isArray(data.media) ? data.media : []).map((m) => ({
    id: m.id,
    kind: m.kind === 'video' ? 'video' : 'image',
    mimeType: m.mimeType || (m.kind === 'video' ? 'video/mp4' : 'image/jpeg'),
    name: m.name || 'media',
    thumbnail: m.thumbnail || null,
    duration: Number(m.duration) || 0,
    createdAt: Number(m.createdAt) || Date.now(),
    blob: typeof m.dataUrl === 'string' && m.dataUrl.startsWith('data:') ? dataUrlToBlob(m.dataUrl) : null
  }));

  const db = await openFencingDB();
  await new Promise((resolve, reject) => {
    const tx = db.transaction(['entries', 'media'], 'readwrite');
    tx.oncomplete = () => resolve();
    tx.onerror = () => reject(tx.error);
    tx.onabort = () => reject(tx.error || new Error('Transaction aborted'));
    const eStore = tx.objectStore('entries');
    const mStore = tx.objectStore('media');
    for (const entry of data.entries) eStore.put(entry);
    for (const media of mediaRecords) mStore.put(media);
  });

  if (data.histories) {
    if (Array.isArray(data.histories.events)) localStorage.setItem(LS_KEYS.events, JSON.stringify(data.histories.events));
    if (Array.isArray(data.histories.players)) localStorage.setItem(LS_KEYS.players, JSON.stringify(data.histories.players));
    if (Array.isArray(data.histories.matchups)) localStorage.setItem(LS_KEYS.matchups, JSON.stringify(data.histories.matchups));
  }
  if (typeof data.autoResizeEnabled === 'boolean') {
    localStorage.setItem(LS_KEYS.autoResize, String(data.autoResizeEnabled));
  }
  return data.entries.length;
}
