/* Browser-only editor: no API keys, account passwords or privileged write calls. */
(function () {
  'use strict';
  const validator = globalThis.MushafDua;
  const feedUrl = 'https://raw.githubusercontent.com/twentzyzz/Tahfidz-qur-an/main/content/daily_duas.json';
  const storageKey = 'mushaf-m10-admin-draft-v1';
  const $ = id => document.getElementById(id);
  const state = { items: [], selected: -1, source: 'Draf kosong', dirty: false };
  const form = $('form');

  for (const name of validator.categories) {
    const option = document.createElement('option');
    option.value = name;
    option.textContent = name;
    $('category').append(option);
  }

  function notice(message, isError) {
    $('status').textContent = message;
    $('status').classList.toggle('error', Boolean(isError));
  }

  function forgetReview() {
    $('reviewConfirm').checked = false;
    $('download').disabled = true;
    $('copy').disabled = true;
  }

  function saveDraft() {
    try {
      localStorage.setItem(storageKey, JSON.stringify({
        schema: 1, reviewed: false,
        revision: 'draft-browser',
        items: state.items
      }));
    } catch (_) {
      notice('Penyimpanan draf browser tidak tersedia. Unduh hasil sebelum menutup halaman.', true);
    }
  }

  function onEdited() {
    state.dirty = true;
    forgetReview();
  }

  function showPreview(entry) {
    $('previewTitle').textContent = entry ? entry.title : 'Pilih doa untuk melihat pratinjau.';
    $('previewArabic').textContent = entry ? entry.arabic : '';
    $('previewMeaning').textContent = entry ? entry.meaning : '';
    $('previewSource').replaceChildren();
    if (entry) {
      const text = document.createTextNode(entry.source + ' · ');
      const anchor = document.createElement('a');
      anchor.textContent = 'Lihat rujukan';
      anchor.href = entry.sourceUrl;
      anchor.target = '_blank';
      anchor.rel = 'noopener noreferrer';
      $('previewSource').append(text, anchor);
    }
  }

  function render() {
    $('count').textContent = '(' + state.items.length + ')';
    $('sourceLabel').textContent = state.source;
    const needle = $('filter').value.toLowerCase().trim();
    $('items').replaceChildren();
    let visible = 0;
    state.items.forEach(function (item, index) {
      if (!(item.title.toLowerCase().includes(needle) || item.id.includes(needle))) return;
      visible++;
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'item';
      btn.setAttribute('aria-current', String(state.selected === index));
      const title = document.createElement('strong');
      title.textContent = item.title;
      const meta = document.createElement('small');
      meta.textContent = item.category + ' · ' + item.id;
      btn.append(title, meta);
      btn.addEventListener('click', function () { select(index); });
      $('items').append(btn);
    });
    if (!visible) {
      const p = document.createElement('p');
      p.className = 'empty';
      p.textContent = state.items.length ? 'Tidak ada hasil pencarian.' : 'Belum ada doa tambahan.';
      $('items').append(p);
    }
    $('deleteEntry').disabled = state.selected < 0;
  }

  function select(index) {
    state.selected = index;
    state.dirty = false;
    form.reset();
    const selected = state.items[index];
    if (selected) {
      for (const key of validator.fields) $(key).value = selected[key];
      $('id').readOnly = true; // Stable ID preserves favorites already stored by users.
      $('editorTitle').textContent = 'Sunting doa: ' + selected.title;
    } else {
      $('id').readOnly = false;
      $('category').value = validator.categories[0];
      $('editorTitle').textContent = 'Tambah doa baru';
    }
    showPreview(selected);
    render();
  }

  function loadDocument(text, source) {
    const doc = validator.parseDocument(text, true);
    state.items = doc.items;
    state.source = source;
    select(-1);
    saveDraft();
    forgetReview();
    notice(doc.items.length + ' doa tambahan berhasil dimuat. Periksa sebelum diterbitkan.', false);
  }

  async function remoteLoad() {
    if (state.items.length && !confirm('Muat data terbaru dari GitHub? Draf di panel yang belum diekspor akan diganti.')) return;
    const button = $('loadRemote');
    button.disabled = true;
    notice('Mengambil konten terbaru dari GitHub…', false);
    try {
      const controller = new AbortController();
      const timeout = setTimeout(() => controller.abort(), 10000);
      let response;
      try {
        response = await fetch(feedUrl, { cache: 'no-store', signal: controller.signal });
      } finally {
        clearTimeout(timeout);
      }
      if (!response.ok) throw new Error('GitHub mengembalikan HTTP ' + response.status);
      const text = await response.text();
      loadDocument(text, 'GitHub / main');
    } catch (error) {
      notice('Tidak bisa memuat GitHub: ' + error.message + '. Gunakan "Buka berkas JSON".', true);
    } finally {
      button.disabled = false;
    }
  }

  $('loadRemote').addEventListener('click', remoteLoad);
  $('openFile').addEventListener('change', async function (event) {
    const file = event.target.files[0];
    if (!file) return;
    if (file.size > validator.MAX_BYTES) {
      notice('File melebihi 128 KiB.', true);
      event.target.value = '';
      return;
    }
    try {
      const text = await file.text();
      loadDocument(text, file.name);
    } catch (error) {
      notice('Gagal membuka file: ' + error.message, true);
    } finally {
      event.target.value = '';
    }
  });

  $('newCatalog').addEventListener('click', function () {
    if (!confirm('Mulai katalog kosong? Draf saat ini akan diganti.')) return;
    state.items = [];
    state.source = 'Draf baru';
    select(-1);
    forgetReview();
    saveDraft();
    notice('Katalog kosong siap diedit. Doa bawaan Mushaf tidak terpengaruh.', false);
  });
  $('addNew').addEventListener('click', function () { select(-1); $('id').focus(); });
  $('filter').addEventListener('input', render);
  form.addEventListener('input', onEdited);
  form.addEventListener('change', onEdited);

  form.addEventListener('submit', function (event) {
    event.preventDefault();
    try {
      const raw = {};
      for (const name of validator.fields) raw[name] = $(name).value;
      const entry = validator.normalizeEntry(raw);
      const duplicate = state.items.some((v, i) =>
        v.id === entry.id && i !== state.selected);
      if (duplicate) throw new Error('ID ' + entry.id + ' sudah dipakai doa lain.');
      if (state.selected < 0) {
        if (state.items.length >= validator.MAX_ITEMS) {
          throw new Error('Maksimal 100 doa tambahan.');
        }
        state.items.push(entry);
        state.selected = state.items.length - 1;
      } else {
        state.items[state.selected] = entry;
      }
      state.source = 'Draf lokal (belum terbit)';
      state.dirty = false;
      forgetReview();
      saveDraft();
      select(state.selected);
      notice('Doa disimpan dalam draf browser, belum diterbitkan ke pengguna.', false);
    } catch (error) {
      notice(error.message, true);
    }
  });

  $('deleteEntry').addEventListener('click', function () {
    const index = state.selected;
    if (index < 0) return;
    if (!confirm('Hapus "' + state.items[index].title + '" dari draf?')) return;
    state.items.splice(index, 1);
    state.source = 'Draf lokal (belum terbit)';
    select(-1);
    forgetReview();
    saveDraft();
    notice('Doa dihapus dari draf saja; pengguna aplikasi belum terpengaruh.', false);
  });

  function exportText() {
    if (state.dirty) throw new Error('Simpan perubahan formulir terlebih dahulu.');
    if (!$('reviewConfirm').checked) {
      throw new Error('Beri tanda centang setelah memeriksa semua sumber.');
    }
    const revision = new Date().toISOString().replace('T', '-').replace(/[:.]/g, '-');
    return validator.toPublishedDocument(state.items, revision);
  }

  $('reviewConfirm').addEventListener('change', function () {
    if (state.dirty && this.checked) {
      this.checked = false;
      notice('Masih ada perubahan pada formulir. Tekan Simpan doa ke draf dahulu.', true);
    }
    $('download').disabled = !$('reviewConfirm').checked;
    $('copy').disabled = !$('reviewConfirm').checked;
  });
  $('download').addEventListener('click', function () {
    try {
      const text = exportText();
      const blob = new Blob([text], { type: 'application/json;charset=utf-8' });
      const objectUrl = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = objectUrl;
      link.download = 'daily_duas.json';
      document.body.append(link);
      link.click();
      link.remove();
      setTimeout(() => URL.revokeObjectURL(objectUrl), 1000);
      notice('JSON diunduh. Buka penyunting GitHub, buat branch dan PR; jangan langsung commit ke main.', false);
    } catch (error) {
      notice(error.message, true);
    }
  });

  $('copy').addEventListener('click', async function () {
    try {
      const text = exportText();
      if (navigator.clipboard && navigator.clipboard.writeText) {
        await navigator.clipboard.writeText(text);
      } else {
        const temp = document.createElement('textarea');
        temp.value = text;
        temp.style.position = 'fixed';
        temp.style.left = '-9999px';
        document.body.append(temp);
        temp.select();
        const success = document.execCommand('copy');
        temp.remove();
        if (!success) throw new Error('Browser tidak mengizinkan penyalinan; gunakan tombol Unduh.');
      }
      notice('JSON disalin. Tempel ke content/daily_duas.json lewat GitHub, lalu buat PR.', false);
    } catch (error) {
      notice(error.message, true);
    }
  });

  // Restore an unfinished local draft, but never turn it into published content.
  try {
    const cached = localStorage.getItem(storageKey);
    if (cached) {
      const document = validator.parseDocument(cached, true);
      state.items = document.items;
      state.source = 'Draf tersimpan di browser';
      notice('Draf lokal dipulihkan. Klik "Muat konten dari GitHub" bila ingin mengambil versi terbaru.', false);
    }
  } catch (_) {
    notice('Penyimpanan browser belum tersedia. Impor JSON atau muat dari GitHub.', false);
  }
  select(-1);
})();
