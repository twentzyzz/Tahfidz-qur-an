/* M10 content validation - deliberately dependency-free for offline browser use. */
(function (root) {
  'use strict';
  const categories = Object.freeze(['Makan', 'Tidur', 'Kebersihan', 'Aktivitas', 'Al-Qur’an', 'Keluarga']);
  const baseIds = new Set([
    'sebelum-makan', 'lupa-bismillah-makan', 'sebelum-tidur', 'bangun-tidur',
    'masuk-kamar-mandi', 'keluar-kamar-mandi', 'keluar-rumah',
    'menambah-ilmu', 'untuk-orang-tua', 'kebaikan-dunia-akhirat',
    'memohon-ampun', 'keluarga'
  ]);
  const fields = Object.freeze([
    'id', 'title', 'titleEn', 'category', 'arabic', 'latin',
    'meaning', 'meaningEn', 'source', 'sourceUrl'
  ]);
  const MAX_BYTES = 128 * 1024;
  const MAX_ITEMS = 100;

  function fail(message) { throw new Error(message); }
  function readString(obj, name) {
    const value = obj[name];
    if (typeof value !== 'string' || !value.trim() || value.length > 2500 ||
        /[\u0000-\u0008\u000B\u000C\u000E-\u001F]/.test(value)) {
      fail('Kolom ' + name + ' wajib diisi dengan teks yang valid (maksimal 2.500 karakter).');
    }
    return value.trim();
  }

  function normalizeEntry(source) {
    if (!source || typeof source !== 'object' || Array.isArray(source)) {
      fail('Setiap doa harus berupa objek.');
    }
    const item = {};
    for (const field of fields) item[field] = readString(source, field);
    if (!/^[a-z0-9][a-z0-9-]{2,63}$/.test(item.id)) {
      fail('ID harus 3–64 karakter: huruf kecil, angka atau tanda minus.');
    }
    if (baseIds.has(item.id)) {
      fail('ID "' + item.id + '" sudah digunakan oleh doa bawaan dan tidak dapat diubah.');
    }
    if (!categories.includes(item.category)) {
      fail('Kategori tidak dikenal: ' + item.category);
    }
    if (!/[\u0621-\u064A]/.test(item.arabic)) {
      fail('Kolom Arab harus berisi tulisan Arab.');
    }
    let url;
    try { url = new URL(item.sourceUrl); } catch (_) { fail('Alamat rujukan tidak valid.'); }
    if (url.protocol !== 'https:' || url.username || url.password ||
        !['quran.com', 'sunnah.com'].includes(url.hostname) ||
        (url.port && url.port !== '443')) {
      fail('Rujukan hanya boleh menggunakan HTTPS dari quran.com atau sunnah.com.');
    }
    return item;
  }

  function parseDocument(text, allowDraft) {
    if (typeof text !== 'string' || new TextEncoder().encode(text).length > MAX_BYTES) {
      fail('Berkas lebih besar dari 128 KiB atau bukan teks JSON.');
    }
    let value;
    try { value = JSON.parse(text); } catch (_) { fail('Berkas bukan JSON yang valid.'); }
    if (!value || typeof value !== 'object' || Array.isArray(value) ||
        value.schema !== 1 || typeof value.reviewed !== 'boolean' ||
        (!allowDraft && !value.reviewed) || !Array.isArray(value.items) ||
        value.items.length > MAX_ITEMS) {
      fail('Format tidak cocok: schema 1, status tinjauan, dan maksimum 100 doa wajib benar.');
    }
    const revision = readString(value, 'revision');
    if (revision.length > 80) fail('Nomor revisi terlalu panjang.');
    const seen = new Set();
    const entries = value.items.map(function (entry) {
      const result = normalizeEntry(entry);
      if (seen.has(result.id)) fail('ID duplikat: ' + result.id);
      seen.add(result.id);
      return result;
    });
    return { schema: 1, reviewed: value.reviewed, revision: revision, items: entries };
  }

  function toPublishedDocument(items, revision) {
    const doc = parseDocument(JSON.stringify({
      schema: 1, reviewed: true, revision: revision, items: items
    }), false);
    const output = JSON.stringify(doc, null, 2) + '\n';
    if (new TextEncoder().encode(output).length > MAX_BYTES) {
      fail('Ukuran file JSON hasil ekspor melebihi 128 KiB.');
    }
    return output;
  }

  root.MushafDua = Object.freeze({
    categories, fields, MAX_BYTES, MAX_ITEMS,
    normalizeEntry, parseDocument, toPublishedDocument
  });
})(globalThis);
