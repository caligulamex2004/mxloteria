(() => {
  'use strict';

  const STORAGE_PLAYER_ID = 'loteria_party_player_id';
  const STORAGE_PLAYER_NAME = 'loteria_party_player_name';
  const SVG_NS = 'http://www.w3.org/2000/svg';

  const els = {
    joinScreen: document.getElementById('join-screen'),
    joinForm: document.getElementById('join-form'),
    playerNameInput: document.getElementById('player-name'),
    roomCodeGroup: document.getElementById('room-code-group'),
    roomCodeInput: document.getElementById('room-code'),
    joinError: document.getElementById('join-error'),
    joinSubmit: document.getElementById('join-submit'),

    gameScreen: document.getElementById('game-screen'),
    calledThumb: document.getElementById('called-thumb'),
    calledThumbIdle: document.getElementById('called-thumb-idle'),
    calledMeta: document.getElementById('called-meta'),
    calledName: document.getElementById('called-name'),
    rapidFireBadge: document.getElementById('rapid-fire-badge'),
    historyBtn: document.getElementById('history-btn'),
    historyCountBadge: document.getElementById('history-count-badge'),
    soundToggle: document.getElementById('guest-sound-toggle'),
    soundIcon: document.getElementById('guest-sound-icon'),
    connDot: document.getElementById('conn-dot'),
    playerBadge: document.getElementById('player-badge'),
    deckBadge: document.getElementById('deck-badge'),
    patternsBadge: document.getElementById('patterns-badge'),
    feedbackBanner: document.getElementById('feedback-banner'),
    tablaGrid: document.getElementById('tabla-grid'),
    clearBtn: document.getElementById('clear-btn'),
    shuffleBtn: document.getElementById('shuffle-btn'),
    loteriaBtn: document.getElementById('loteria-btn'),

    historyDialog: document.getElementById('history-dialog'),
    historyGrid: document.getElementById('history-grid'),

    winnerDialog: document.getElementById('winner-dialog'),
    winnerSummary: document.getElementById('winner-summary'),
    winnerCards: document.getElementById('winner-cards'),
  };

  let socket = null;
  let roomCode = '';
  let playerName = '';
  let playerId = getOrCreatePlayerId();
  let tablaCards = [];
  let calledHistory = [];
  let markedIds = new Set();
  let canShuffle = true;
  let guestSoundEnabled = false;
  let audioEl = null;
  let audioEpoch = 0;
  let feedbackTimer = null;
  let invalidTimer = null;
  let tokenKind = 'bean';
  let rapidFireMode = false;
  let joined = false;

  function getOrCreatePlayerId() {
    try {
      let existing = localStorage.getItem(STORAGE_PLAYER_ID);
      if (existing && existing.trim()) {
        return existing.trim();
      }
      const generated =
        typeof crypto !== 'undefined' && typeof crypto.randomUUID === 'function'
          ? crypto.randomUUID()
          : `p-${Date.now()}-${Math.random().toString(36).slice(2, 10)}`;
      localStorage.setItem(STORAGE_PLAYER_ID, generated);
      return generated;
    } catch (_) {
      return `p-${Date.now()}-${Math.random().toString(36).slice(2, 10)}`;
    }
  }

  function loadSavedName() {
    try {
      return localStorage.getItem(STORAGE_PLAYER_NAME) || '';
    } catch (_) {
      return '';
    }
  }

  function saveName(name) {
    try {
      localStorage.setItem(STORAGE_PLAYER_NAME, name);
    } catch (_) {}
  }

  function sendJson(payload) {
    if (socket && socket.readyState === WebSocket.OPEN) {
      socket.send(JSON.stringify(payload));
    }
  }

  function setJoinError(msg) {
    if (!msg) {
      els.joinError.hidden = true;
      els.joinError.textContent = '';
      return;
    }
    els.joinError.textContent = msg;
    els.joinError.hidden = false;
  }

  function showFeedback(message, durationMs = 4000) {
    if (feedbackTimer) {
      clearTimeout(feedbackTimer);
      feedbackTimer = null;
    }
    els.feedbackBanner.textContent = message;
    els.feedbackBanner.hidden = false;
    feedbackTimer = setTimeout(() => {
      els.feedbackBanner.hidden = true;
    }, durationMs);
  }

  function setConnState(state) {
    els.connDot.dataset.state = state;
    els.connDot.title =
      state === 'connected'
        ? 'Connected to Gritón'
        : state === 'error'
          ? 'Connection issue'
          : 'Reconnecting…';
  }

  // ── Unified 24x24 Token SVG Builder (Matches Flutter LoteriaCardWidget 1:1) ─

  function svgEl(tag, attrs = {}) {
    const node = document.createElementNS(SVG_NS, tag);
    for (const [k, v] of Object.entries(attrs)) {
      node.setAttribute(k, String(v));
    }
    return node;
  }

  function createTokenSvg(kind) {
    const svg = svgEl('svg', {
      viewBox: '0 0 24 24',
      class: 'token-svg',
      'aria-hidden': 'true',
    });

    if (kind === 'marigold') {
      for (let i = 0; i < 5; i += 1) {
        const angle = -Math.PI / 2 + i * ((2 * Math.PI) / 5);
        const cx = (12 + Math.cos(angle) * 5.2).toFixed(2);
        const cy = (12 + Math.sin(angle) * 5.2).toFixed(2);
        svg.appendChild(svgEl('circle', { cx, cy, r: '4.1', fill: 'var(--token-icon)' }));
      }
      svg.appendChild(svgEl('circle', { cx: '12', cy: '12', r: '4.2', fill: 'var(--token-icon)' }));
      svg.appendChild(svgEl('circle', { cx: '12', cy: '12', r: '2.55', fill: 'var(--token-bg)' }));
      return svg;
    }

    if (kind === 'coin') {
      // Stepped 8-bit arcade gold coin matching Flutter _DeckTokenPainter.
      const rim = [
        [8, 2, 8, 2],
        [6, 4, 2, 2],
        [16, 4, 2, 2],
        [4, 6, 2, 12],
        [18, 6, 2, 12],
        [6, 18, 2, 2],
        [16, 18, 2, 2],
        [8, 20, 8, 2],
        [11, 7, 2, 10],
      ];
      for (const [x, y, width, height] of rim) {
        svg.appendChild(
          svgEl('rect', { x, y, width, height, fill: 'var(--token-icon)', 'shape-rendering': 'crispEdges' })
        );
      }
      svg.appendChild(
        svgEl('rect', { x: 8, y: 6, width: 2, height: 4, fill: '#fff5d6', 'shape-rendering': 'crispEdges' })
      );
      svg.appendChild(
        svgEl('rect', { x: 10, y: 6, width: 2, height: 2, fill: '#fff5d6', 'shape-rendering': 'crispEdges' })
      );
      return svg;
    }

    if (kind === 'mask') {
      // Stylized Mexican Lucha Libre mask silhouette matching Flutter _DeckTokenPainter.
      svg.appendChild(
        svgEl('path', {
          d: 'M12.0 2.5 C16.6 2.5 19.6 6.0 19.4 11.2 C19.2 15.8 16.5 21.0 12.0 21.2 C7.5 21.0 4.8 15.8 4.6 11.2 C4.4 6.0 7.4 2.5 12.0 2.5 Z',
          fill: 'var(--token-icon)',
        })
      );
      svg.appendChild(
        svgEl('path', {
          d: 'M12.0 4.6 L13.8 6.8 L12.0 8.8 L10.2 6.8 Z',
          fill: 'var(--token-bg)',
        })
      );
      svg.appendChild(
        svgEl('path', {
          d: 'M6.6 10.6 Q8.6 9.3 10.6 11.0 Q8.8 12.6 6.6 10.6 Z',
          fill: 'var(--token-bg)',
        })
      );
      svg.appendChild(
        svgEl('path', {
          d: 'M17.4 10.6 Q15.4 9.3 13.4 11.0 Q15.2 12.6 17.4 10.6 Z',
          fill: 'var(--token-bg)',
        })
      );
      svg.appendChild(
        svgEl('ellipse', {
          cx: '12.0',
          cy: '16.5',
          rx: '2.6',
          ry: '1.5',
          fill: 'var(--token-bg)',
        })
      );
      return svg;
    }

    if (kind === 'star') {
      const pts = [];
      for (let i = 0; i < 10; i += 1) {
        const angle = -Math.PI / 2 + i * (Math.PI / 5);
        const r = i % 2 === 0 ? 9.4 : 4.1;
        const x = (12 + Math.cos(angle) * r).toFixed(2);
        const y = (12 + Math.sin(angle) * r).toFixed(2);
        pts.push(`${x},${y}`);
      }
      svg.appendChild(svgEl('polygon', { points: pts.join(' '), fill: 'var(--token-icon)' }));
      return svg;
    }

    if (kind === 'jade_sun') {
      // Carved Mesoamerican Jade Sun Medallion matching Flutter _DeckTokenPainter.
      for (let i = 0; i < 8; i += 1) {
        const a = -Math.PI / 2 + i * (Math.PI / 4);
        const tipX = (12 + Math.cos(a) * 10.1).toFixed(2);
        const tipY = (12 + Math.sin(a) * 10.1).toFixed(2);
        const leftX = (12 + Math.cos(a - 0.24) * 6.4).toFixed(2);
        const leftY = (12 + Math.sin(a - 0.24) * 6.4).toFixed(2);
        const rightX = (12 + Math.cos(a + 0.24) * 6.4).toFixed(2);
        const rightY = (12 + Math.sin(a + 0.24) * 6.4).toFixed(2);
        svg.appendChild(
          svgEl('polygon', {
            points: `${tipX},${tipY} ${leftX},${leftY} ${rightX},${rightY}`,
            fill: 'var(--token-icon)',
          })
        );
      }
      svg.appendChild(svgEl('circle', { cx: '12', cy: '12', r: '6.2', fill: 'var(--token-icon)' }));
      svg.appendChild(svgEl('circle', { cx: '12', cy: '12', r: '4.0', fill: 'var(--token-bg)' }));
      svg.appendChild(svgEl('circle', { cx: '12', cy: '12', r: '2.3', fill: 'var(--token-icon)' }));
      return svg;
    }

    if (kind === 'compass_stamp') {
      // Vintage Travel Passport Compass Rose matching Flutter _DeckTokenPainter.
      svg.appendChild(
        svgEl('circle', {
          cx: '12',
          cy: '12',
          r: '9.2',
          fill: 'none',
          stroke: 'var(--token-icon)',
          'stroke-width': '1.4',
        })
      );
      const pts = [];
      for (let i = 0; i < 16; i += 1) {
        const a = -Math.PI / 2 + i * (Math.PI / 8);
        const r = i % 4 === 0 ? 8.4 : i % 2 === 0 ? 5.4 : 2.6;
        const x = (12 + Math.cos(a) * r).toFixed(2);
        const y = (12 + Math.sin(a) * r).toFixed(2);
        pts.push(`${x},${y}`);
      }
      svg.appendChild(svgEl('polygon', { points: pts.join(' '), fill: 'var(--token-icon)' }));
      svg.appendChild(svgEl('circle', { cx: '12', cy: '12', r: '1.9', fill: 'var(--token-bg)' }));
      return svg;
    }

    if (kind === 'chile_pepper') {
      // Stylized Mexican Chile Pepper matching Flutter _DeckTokenPainter.
      svg.appendChild(
        svgEl('path', {
          d: 'M15.2 6.2 C17.9 6.9 18.8 10.2 17.0 14.1 C15.1 18.0 10.6 20.4 5.4 19.6 C4.6 19.5 4.5 18.4 5.3 18.0 C8.5 16.5 10.6 14.3 11.4 11.4 C12.0 9.2 12.6 5.6 15.2 6.2 Z',
          fill: 'var(--token-icon)',
        })
      );
      svg.appendChild(
        svgEl('path', {
          d: 'M15.2 6.2 Q16.4 3.8 18.6 3.4',
          fill: 'none',
          stroke: 'var(--token-icon)',
          'stroke-width': '1.65',
          'stroke-linecap': 'round',
        })
      );
      svg.appendChild(
        svgEl('path', {
          d: 'M14.5 9.2 Q14.0 13.0 10.6 15.8',
          fill: 'none',
          stroke: 'var(--token-bg)',
          'stroke-width': '1.25',
          'stroke-linecap': 'round',
          opacity: '0.72',
        })
      );
      return svg;
    }

    // Default: stylized pinto bean (frijolito) matching Flutter _DeckTokenPainter.
    svg.appendChild(
      svgEl('path', {
        d: 'M15.8 4.2 C19.6 5.2 21.0 9.5 19.0 14.3 C17.0 18.9 12.1 21.2 8.1 19.7 C4.9 18.5 3.8 15.0 5.3 11.7 C6.2 9.7 8.2 8.7 9.6 7.3 C10.9 5.9 12.4 3.3 15.8 4.2 Z',
        fill: 'var(--token-icon)',
      })
    );
    svg.appendChild(
      svgEl('path', {
        d: 'M10.6 8.5 Q9.2 10.6 10.4 12.8',
        fill: 'none',
        stroke: 'var(--token-bg)',
        'stroke-width': '1.5',
        'stroke-linecap': 'round',
        'stroke-opacity': '0.72',
      })
    );
    svg.appendChild(svgEl('circle', { cx: '15.2', cy: '9.3', r: '1.15', fill: 'var(--token-bg)' }));
    svg.appendChild(svgEl('circle', { cx: '13.8', cy: '14.8', r: '1.35', fill: 'var(--token-bg)' }));
    svg.appendChild(svgEl('circle', { cx: '9.4', cy: '15.6', r: '0.95', fill: 'var(--token-bg)' }));
    return svg;
  }

  // ── Optional Guest Audio (Muted by default to avoid room echo) ─────────────

  function stopAudio() {
    audioEpoch += 1;
    if (audioEl) {
      audioEl.onended = null;
      audioEl.onerror = null;
      audioEl.pause();
      audioEl.removeAttribute('src');
      audioEl.load();
    }
  }

  function ensureAudioEl() {
    if (!audioEl) {
      audioEl = new Audio();
      audioEl.preload = 'auto';
    }
    return audioEl;
  }

  function playOneUrl(url, myEpoch) {
    return new Promise((resolve) => {
      if (!guestSoundEnabled || myEpoch !== audioEpoch) {
        resolve();
        return;
      }
      const el = ensureAudioEl();
      const done = () => {
        el.onended = null;
        el.onerror = null;
        resolve();
      };
      el.onended = done;
      el.onerror = done;
      el.src = url;
      const p = el.play();
      if (p && typeof p.catch === 'function') {
        p.catch(done);
      }
    });
  }

  async function playGuestAudio(urls) {
    if (!guestSoundEnabled || !Array.isArray(urls) || urls.length === 0) {
      return;
    }
    stopAudio();
    const myEpoch = audioEpoch;
    for (const url of urls) {
      if (!guestSoundEnabled || myEpoch !== audioEpoch) {
        return;
      }
      await playOneUrl(url, myEpoch);
    }
  }

  function toggleGuestSound() {
    guestSoundEnabled = !guestSoundEnabled;
    if (guestSoundEnabled) {
      const el = ensureAudioEl();
      try {
        const AudioCtx = window.AudioContext || window.webkitAudioContext;
        if (AudioCtx) {
          const ctx = new AudioCtx();
          if (ctx.state === 'suspended') {
            ctx.resume().catch(() => {});
          }
        }
      } catch (_) {}
      el.muted = false;
    } else {
      stopAudio();
    }
    els.soundToggle.dataset.enabled = guestSoundEnabled ? 'true' : 'false';
    els.soundToggle.setAttribute(
      'aria-pressed',
      guestSoundEnabled ? 'true' : 'false'
    );
    els.soundIcon.textContent = guestSoundEnabled ? '🔊' : '🔇';
  }

  // ── Theme, History Sheet & Board Rendering ─────────────────────────────────

  function applyThemeStyle(style) {
    if (!style || typeof style !== 'object') {
      return;
    }
    const root = document.documentElement.style;
    const map = {
      backgroundColor: '--card-bg',
      outerBorderColor: '--card-outer-border',
      innerBorderColor: '--card-inner-border',
      cornerAccentColor: '--card-corner-accent',
      badgeBackgroundColor: '--card-badge-bg',
      badgeTextColor: '--card-badge-text',
      bannerBackgroundColor: '--card-banner-bg',
      bannerTextColor: '--card-banner-text',
      tokenColor: '--token-bg',
      tokenBorderColor: '--token-border',
      tokenIconColor: '--token-icon',
    };
    for (const [key, cssVar] of Object.entries(map)) {
      if (typeof style[key] === 'string') {
        root.setProperty(cssVar, style[key]);
      }
    }
    if (
      style.tokenKind === 'marigold' ||
      style.tokenKind === 'star' ||
      style.tokenKind === 'mask' ||
      style.tokenKind === 'coin' ||
      style.tokenKind === 'jade_sun' ||
      style.tokenKind === 'compass_stamp' ||
      style.tokenKind === 'chile_pepper'
    ) {
      tokenKind = style.tokenKind;
    } else {
      tokenKind = 'bean';
    }
    document.documentElement.dataset.frame =
      style.frameStyle === 'lucha_ring' ||
      style.frameStyle === 'mesoamerican_greca' ||
      style.frameStyle === 'vintage_postcard' ||
      style.frameStyle === 'talavera_kitchen'
        ? style.frameStyle
        : 'classic';
  }

  function renderCurrentCard(card, remainingCount) {
    if (!card) {
      els.calledThumb.hidden = true;
      els.calledThumbIdle.hidden = false;
      els.calledMeta.textContent =
        typeof remainingCount === 'number'
          ? `${remainingCount} / 54 left`
          : 'Waiting for Gritón…';
      els.calledName.textContent = 'Ready to Play';
      return;
    }
    const padded = String(card.id ?? '').padStart(2, '0');
    els.calledMeta.textContent =
      typeof remainingCount === 'number'
        ? `Carta #${padded} • ${remainingCount} left`
        : `Carta #${padded}`;
    els.calledName.textContent = card.name ?? '';
    if (card.imageUrl) {
      els.calledThumb.src = card.imageUrl;
      els.calledThumb.alt = card.name ?? '';
      els.calledThumb.hidden = false;
      els.calledThumbIdle.hidden = true;
    }
  }

  function updateHistory(historyList) {
    calledHistory = Array.isArray(historyList) ? historyList : [];
    if (els.historyCountBadge) {
      els.historyCountBadge.textContent = String(calledHistory.length);
    }
    renderHistorySheet();
  }

  function renderHistorySheet() {
    if (!els.historyGrid) {
      return;
    }
    els.historyGrid.replaceChildren();
    if (calledHistory.length === 0) {
      const li = document.createElement('li');
      li.className = 'history-empty';
      li.textContent = 'No cards have been called yet.';
      els.historyGrid.appendChild(li);
      return;
    }

    const newestFirst = calledHistory.slice().reverse();
    for (const card of newestFirst) {
      const li = document.createElement('li');
      li.className = 'history-item';

      const wrap = document.createElement('div');
      wrap.className = 'history-thumb-wrap';

      if (card.imageUrl) {
        const img = document.createElement('img');
        img.className = 'history-thumb';
        img.src = card.imageUrl;
        img.alt = card.name || '';
        img.loading = 'lazy';
        img.decoding = 'async';
        img.draggable = false;
        wrap.appendChild(img);
      }

      const idBadge = document.createElement('span');
      idBadge.className = 'history-thumb-id';
      idBadge.textContent = `#${String(card.id ?? '').padStart(2, '0')}`;
      wrap.appendChild(idBadge);

      const label = document.createElement('span');
      label.className = 'history-thumb-name';
      label.textContent = card.name || '';

      li.append(wrap, label);
      els.historyGrid.appendChild(li);
    }
  }

  function updateActionBar() {
    // Auto-hide Shuffle once Card #1 is called so ¡Lotería! gets extra breathing room.
    els.shuffleBtn.hidden = !canShuffle;
    els.shuffleBtn.disabled = !canShuffle;
    els.clearBtn.disabled = markedIds.size === 0;
  }

  function renderTabla() {
    els.tablaGrid.replaceChildren();
    for (const card of tablaCards) {
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'tabla-cell';
      btn.dataset.cardId = String(card.id);
      const isMarked = markedIds.has(card.id);
      btn.setAttribute('aria-pressed', isMarked ? 'true' : 'false');
      btn.setAttribute('aria-label', `${card.name}, card ${card.id}`);

      const img = document.createElement('img');
      img.className = 'cell-img';
      img.src = card.imageUrl;
      img.alt = '';
      img.draggable = false;
      img.decoding = 'async';

      const frame = document.createElement('span');
      frame.className = 'cell-frame';
      frame.setAttribute('aria-hidden', 'true');
      for (const pos of ['tl', 'tr', 'bl', 'br']) {
        const post = document.createElement('span');
        post.className = `cell-post cell-post-${pos}`;
        frame.appendChild(post);
      }

      const num = document.createElement('span');
      num.className = 'cell-num';
      num.textContent = String(card.id);

      const banner = document.createElement('span');
      banner.className = 'cell-banner';
      banner.textContent = card.name;

      const tokenOverlay = document.createElement('span');
      tokenOverlay.className = 'cell-token';
      tokenOverlay.setAttribute('aria-hidden', 'true');

      const disc = document.createElement('span');
      disc.className = 'token-disc';
      disc.appendChild(createTokenSvg(tokenKind));
      tokenOverlay.appendChild(disc);

      btn.append(img, frame, num, banner, tokenOverlay);
      btn.addEventListener('click', () => toggleCellMark(card.id, btn));
      btn.addEventListener('contextmenu', (e) => e.preventDefault());
      els.tablaGrid.appendChild(btn);
    }
    updateActionBar();
  }

  function toggleCellMark(cardId, btn) {
    if (markedIds.has(cardId)) {
      markedIds.delete(cardId);
      btn.setAttribute('aria-pressed', 'false');
    } else {
      markedIds.add(cardId);
      btn.setAttribute('aria-pressed', 'true');
    }
    btn.classList.remove('is-invalid');
    updateActionBar();
    sendJson({
      type: 'player_mark',
      markedCardIds: Array.from(markedIds),
    });
  }

  function clearMarks() {
    if (markedIds.size === 0) {
      return;
    }
    markedIds.clear();
    for (const btn of els.tablaGrid.querySelectorAll('.tabla-cell')) {
      btn.setAttribute('aria-pressed', 'false');
      btn.classList.remove('is-invalid');
    }
    updateActionBar();
    sendJson({ type: 'player_mark', markedCardIds: [] });
  }

  function applyRapidFire(enabled) {
    rapidFireMode = Boolean(enabled);
    if (els.historyBtn) {
      els.historyBtn.hidden = rapidFireMode;
    }
    if (els.rapidFireBadge) {
      els.rapidFireBadge.hidden = !rapidFireMode;
    }
    if (rapidFireMode) {
      calledHistory = [];
      if (els.historyCountBadge) {
        els.historyCountBadge.textContent = '0';
      }
      if (els.historyDialog?.open) {
        els.historyDialog.close();
      }
    }
  }

  function applyPlayerState(msg) {
    joined = true;
    setJoinError('');
    els.joinScreen.hidden = true;
    els.gameScreen.hidden = false;

    if (els.winnerDialog.open) {
      els.winnerDialog.close();
    }

    applyThemeStyle(msg.themeStyle);
    applyRapidFire(msg.rapidFire === true);
    tablaCards = Array.isArray(msg.tabla) ? msg.tabla : [];
    markedIds = new Set(
      Array.isArray(msg.markedCardIds) ? msg.markedCardIds : []
    );
    canShuffle = msg.canShuffle === true;

    els.playerBadge.textContent = msg.name || playerName;
    els.deckBadge.textContent = msg.deckName || 'Clásica';
    if (Array.isArray(msg.enabledPatterns) && msg.enabledPatterns.length > 0) {
      els.patternsBadge.textContent = `🏆 ${msg.enabledPatterns.join(' • ')}`;
      els.patternsBadge.hidden = false;
    } else {
      els.patternsBadge.hidden = true;
    }

    renderCurrentCard(msg.currentCard || null, msg.remainingCount);
    updateHistory(rapidFireMode ? [] : (msg.history || []));
    renderTabla();
  }

  function handleClaimRejected(msg) {
    showFeedback(msg.message || 'Not a valid ¡Lotería! yet.', 4200);
    const invalidSet = new Set(
      Array.isArray(msg.invalidCardIds) ? msg.invalidCardIds : []
    );
    if (invalidTimer) {
      clearTimeout(invalidTimer);
    }
    for (const btn of els.tablaGrid.querySelectorAll('.tabla-cell')) {
      const id = Number(btn.dataset.cardId);
      btn.classList.remove('is-invalid');
      if (invalidSet.has(id)) {
        void btn.offsetWidth;
        btn.classList.add('is-invalid');
      }
    }
    invalidTimer = setTimeout(() => {
      for (const btn of els.tablaGrid.querySelectorAll('.tabla-cell.is-invalid')) {
        btn.classList.remove('is-invalid');
      }
    }, 3500);
  }

  function handleWinner(msg) {
    const summary = msg.winnerLabel || '¡Tenemos ganador!';
    els.winnerSummary.textContent = summary;
    if (Array.isArray(msg.winningCardNames) && msg.winningCardNames.length > 0) {
      els.winnerCards.textContent = msg.winningCardNames.join(' • ');
      els.winnerCards.hidden = false;
    } else {
      els.winnerCards.hidden = true;
    }
    if (els.historyDialog?.open) {
      els.historyDialog.close();
    }
    if (!els.winnerDialog.open && typeof els.winnerDialog.showModal === 'function') {
      els.winnerDialog.showModal();
    }
    if (Array.isArray(msg.guestAudioUrls) && msg.guestAudioUrls.length > 0) {
      void playGuestAudio(msg.guestAudioUrls);
    }
  }

  // ── WebSocket Connection ───────────────────────────────────────────────────

  function handleMessage(raw) {
    let msg;
    try {
      msg = typeof raw === 'string' ? JSON.parse(raw) : raw;
    } catch (_) {
      return;
    }
    if (!msg || typeof msg !== 'object') {
      return;
    }

    switch (msg.type) {
      case 'player_state':
        applyPlayerState(msg);
        break;
      case 'card_drawn':
        canShuffle = false;
        updateActionBar();
        if (typeof msg.rapidFire === 'boolean') {
          applyRapidFire(msg.rapidFire);
        }
        if (els.winnerDialog.open) {
          els.winnerDialog.close();
        }
        renderCurrentCard(msg.card, msg.remainingCount);
        if (!rapidFireMode && Array.isArray(msg.history)) {
          updateHistory(msg.history);
        }
        if (Array.isArray(msg.guestAudioUrls)) {
          void playGuestAudio(msg.guestAudioUrls);
        }
        break;
      case 'rapid_fire_updated':
        applyRapidFire(Boolean(msg.rapidFire));
        break;
      case 'callout':
        if (msg.text) {
          els.calledMeta.textContent = 'Starting round…';
          els.calledName.textContent = msg.text;
        }
        if (Array.isArray(msg.guestAudioUrls)) {
          void playGuestAudio(msg.guestAudioUrls);
        }
        break;
      case 'audio_stop':
        stopAudio();
        break;
      case 'reset':
        stopAudio();
        if (typeof msg.rapidFire === 'boolean') {
          applyRapidFire(msg.rapidFire);
        }
        if (els.winnerDialog.open) {
          els.winnerDialog.close();
        }
        renderCurrentCard(null, 54);
        updateHistory([]);
        break;
      case 'claim_rejected':
        handleClaimRejected(msg);
        break;
      case 'winner':
        handleWinner(msg);
        break;
      case 'room_error':
        if (!joined) {
          els.joinSubmit.disabled = false;
          setJoinError(msg.message || 'Could not join room.');
        } else {
          showFeedback(msg.message || 'Room disconnected.', 5000);
        }
        break;
      default:
        break;
    }
  }

  function connectWebSocket(attempt = 0) {
    if (socket && (socket.readyState === WebSocket.OPEN || socket.readyState === WebSocket.CONNECTING)) {
      socket.close();
    }
    const wsProtocol = window.location.protocol === 'https:' ? 'wss:' : 'ws:';
    const wsUrl = `${wsProtocol}//${window.location.host}/ws?role=player&r=${encodeURIComponent(roomCode)}`;
    setConnState('waiting');

    const ws = new WebSocket(wsUrl);
    socket = ws;

    ws.addEventListener('open', () => {
      setConnState('connected');
      sendJson({
        type: 'player_join',
        playerId,
        name: playerName,
        roomCode,
      });
    });

    ws.addEventListener('message', (event) => {
      handleMessage(event.data);
    });

    ws.addEventListener('close', (event) => {
      if (socket !== ws) {
        return;
      }
      socket = null;
      if (event.code === 1008) {
        setConnState('error');
        els.joinSubmit.disabled = false;
        return;
      }
      if (joined) {
        setConnState('waiting');
        const delay = Math.min(1000 * 2 ** attempt, 8000);
        setTimeout(() => connectWebSocket(attempt + 1), delay);
      } else {
        setConnState('error');
        els.joinSubmit.disabled = false;
      }
    });

    ws.addEventListener('error', () => {
      setConnState('error');
    });
  }

  // Safari fallback for <dialog closedby="any"> light-dismiss
  function installDialogLightDismissFallback() {
    if ('closedBy' in HTMLDialogElement.prototype) {
      return;
    }
    const isOutside = (e, dialog) => {
      const r = dialog.getBoundingClientRect();
      return e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom;
    };
    for (const dialog of document.querySelectorAll('dialog[closedby="any"]')) {
      let pressedOutside = false;
      dialog.addEventListener('pointerdown', (e) => {
        pressedOutside = isOutside(e, dialog);
      });
      dialog.addEventListener('pointerup', (e) => {
        if (pressedOutside && isOutside(e, dialog)) {
          dialog.close();
        }
      });
    }
  }

  // ── Init & Event Wiring ────────────────────────────────────────────────────

  window.addEventListener('DOMContentLoaded', () => {
    const params = new URLSearchParams(window.location.search);
    const urlCode = (params.get('r') || '').trim().toUpperCase();
    if (urlCode) {
      roomCode = urlCode;
      els.roomCodeInput.value = urlCode;
      els.roomCodeGroup.hidden = true;
    }

    const savedName = loadSavedName();
    if (savedName) {
      els.playerNameInput.value = savedName;
    }

    els.joinForm.addEventListener('submit', (e) => {
      e.preventDefault();
      const enteredName = els.playerNameInput.value.trim();
      const enteredCode = (els.roomCodeInput.value || roomCode)
        .trim()
        .toUpperCase();
      if (!enteredName) {
        setJoinError('Please enter your name to join.');
        els.playerNameInput.focus();
        return;
      }
      if (!enteredCode) {
        setJoinError('Please enter the 4-letter room code.');
        els.roomCodeGroup.hidden = false;
        els.roomCodeInput.focus();
        return;
      }
      setJoinError('');
      playerName = enteredName;
      roomCode = enteredCode;
      saveName(playerName);
      els.joinSubmit.disabled = true;
      connectWebSocket(0);
    });

    els.historyBtn?.addEventListener('click', () => {
      if (rapidFireMode) {
        return;
      }
      if (els.historyDialog && !els.historyDialog.open && typeof els.historyDialog.showModal === 'function') {
        renderHistorySheet();
        els.historyDialog.showModal();
      }
    });

    els.soundToggle.addEventListener('click', toggleGuestSound);
    els.clearBtn.addEventListener('click', clearMarks);
    els.shuffleBtn.addEventListener('click', () => {
      if (!canShuffle) {
        return;
      }
      sendJson({ type: 'player_shuffle_tabla' });
    });
    els.loteriaBtn.addEventListener('click', () => {
      sendJson({
        type: 'player_claim_loteria',
        markedCardIds: Array.from(markedIds),
      });
    });

    for (const dialog of [els.historyDialog, els.winnerDialog]) {
      dialog?.addEventListener('close', () => {
        dialog.returnValue = '';
      });
    }
    installDialogLightDismissFallback();

    els.tablaGrid.addEventListener('contextmenu', (e) => e.preventDefault());
  });
})();
