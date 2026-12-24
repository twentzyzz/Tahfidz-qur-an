/* Run with node --test admin/validation.test.cjs (no third-party packages). */
'use strict';
const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { TextEncoder } = require('node:util');

const context = { TextEncoder, URL };
vm.createContext(context);
vm.runInContext(fs.readFileSync(path.join(__dirname, 'validation.js'), 'utf8'), context);
const api = context.MushafDua;

const prayer = {
  id: 'doa-perjalanan',
  title: 'Doa Perjalanan',
  titleEn: 'Travel prayer',
  category: 'Aktivitas',
  arabic: 'رَبِّ زِدْنِي عِلْمًا',
  latin: 'Rabbi zidni ilma',
  meaning: 'Tambahkanlah ilmu.',
  meaningEn: 'Increase my knowledge.',
  source: 'QS. Taha 20:114',
  sourceUrl: 'https://quran.com/20/114'
};
const document = items => JSON.stringify({
  schema: 1, reviewed: true, revision: '2026-12-24-01', items
});

test('Published content stays compatible with the M9 mobile parser', () => {
  const existing = fs.readFileSync(
    path.join(__dirname, '..', 'content', 'daily_duas.json'), 'utf8');
  const result = api.parseDocument(existing, false);
  assert.equal(result.schema, 1);
  assert.equal(result.reviewed, true);
  assert.ok(result.items.length >= 1);
  assert.equal(result.items[0].id, 'kelapangan-hati');
});

test('Editor exports reviewed JSON using schema 1, all required fields', () => {
  const json = api.toPublishedDocument([prayer], '2026-12-24-01');
  const result = api.parseDocument(json, false);
  assert.deepEqual(JSON.parse(json).items[0], prayer);
  assert.equal(result.items.length, 1);
});

test('Rejects tampering, unreviewed feeds, duplicates and built-in overrides', () => {
  const cases = [
    document([prayer, prayer]),
    document([{ ...prayer, id: 'sebelum-tidur' }]),
    document([{ ...prayer, sourceUrl: 'https://quran.com.evil.com/20/114' }]),
    document([{ ...prayer, sourceUrl: 'javascript:alert(1)' }]),
    document([{ ...prayer, category: 'Semua' }]),
    document([{ ...prayer, arabic: 'English only' }]),
    document([{ ...prayer, meaning: '' }]),
    document([{ ...prayer, id: '../foo' }]),
    document(Array.from({ length: 101 }, (_, i) => ({ ...prayer, id: 'doa-' + i }))),
    JSON.stringify({ schema: 1, reviewed: false, revision: 'x', items: [prayer] })
  ];
  for (const invalid of cases) {
    assert.throws(() => api.parseDocument(invalid, false));
  }
});

test('Drafts can be opened but not accidentally published', () => {
  const draft = JSON.stringify({ schema: 1, reviewed: false, revision: 'draft', items: [prayer] });
  assert.equal(api.parseDocument(draft, true).reviewed, false);
  assert.throws(() => api.parseDocument(draft, false));
});

test('Reject oversized UTF-8 outputs before they reach the app', () => {
  const hugePrayer = { ...prayer, arabic: 'ر'.repeat(2500) };
  const many = Array.from({ length: 55 }, (_, index) => ({
    ...hugePrayer, id: 'doa-' + index
  }));
  assert.throws(() => api.toPublishedDocument(many, '2026-12-24-01'), /128 KiB/);
});
