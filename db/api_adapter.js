/**
 * Fencing Record - Storage / REST API Adapter (Reference ES Module)
 * 将来、Cloudflare Workers + D1 や Supabase などサーバーDBへ移行する際に差し替える雛形です。
 */
import { openFencingDB } from './idb_bootstrap.js';

function txPromise(db, storeName, mode, run) {
  return new Promise((resolve, reject) => {
    const tx = db.transaction(storeName, mode);
    let result;
    const req = run(tx.objectStore(storeName));
    req.onsuccess = () => { result = req.result; };
    req.onerror = () => reject(req.error);
    tx.onerror = () => reject(tx.error);
    tx.onabort = () => reject(tx.error || new Error('Transaction aborted'));
    tx.oncomplete = () => resolve(result);
  });
}

export function createLocalAdapter() {
  return {
    async listEntries() {
      const db = await openFencingDB();
      return txPromise(db, 'entries', 'readonly', (s) => s.getAll());
    },
    async saveEntry(entry) {
      const db = await openFencingDB();
      await txPromise(db, 'entries', 'readwrite', (s) => s.put(entry));
      return entry;
    },
    async deleteEntry(id) {
      const db = await openFencingDB();
      await txPromise(db, 'entries', 'readwrite', (s) => s.delete(id));
    }
  };
}

export function createRemoteAdapter(baseUrl, authToken = '') {
  const headers = () => ({
    'Content-Type': 'application/json',
    ...(authToken ? { Authorization: `Bearer ${authToken}` } : {})
  });
  return {
    async listEntries() {
      const res = await fetch(`${baseUrl}/entries`, { headers: headers() });
      if (!res.ok) throw new Error(`GET /entries failed: ${res.status}`);
      return res.json();
    },
    async saveEntry(entry) {
      const res = await fetch(`${baseUrl}/entries/${encodeURIComponent(entry.id)}`, {
        method: 'PUT',
        headers: headers(),
        body: JSON.stringify(entry)
      });
      if (!res.ok) throw new Error(`PUT /entries failed: ${res.status}`);
      return res.json();
    },
    async deleteEntry(id) {
      const res = await fetch(`${baseUrl}/entries/${encodeURIComponent(id)}`, {
        method: 'DELETE',
        headers: headers()
      });
      if (!res.ok) throw new Error(`DELETE /entries failed: ${res.status}`);
    }
  };
}
