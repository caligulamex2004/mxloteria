(() => {
  'use strict';

  const STORAGE_PLAYER_ID = 'loteria_party_player_id';
  const STORAGE_PLAYER_NAME = 'loteria_party_player_name';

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

    winnerDialog: document.getElementById('winner-dialog'),
    winnerSummary: document.getElementById('winner-summary'),
    winnerCards: document.getElementById('winner-cards'),
  };

  let socket = null;
  let roomCode = '';
  let playerName = '';
  let playerId = getOrCreatePlayerId();
  let tablaCards = [];
  let markedIds = new Set();
  let canShuffle = true;
  let guestSoundEnabled = false;
  let audioEl = null;
  let audioEpoch = 0;
  let feedbackTimer = null;
  let invalidTimer = null;
  let tokenGlyph = '🫘';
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
    } catch (_) {
      // Ignore storage quota errors in private browsing.
    }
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

  // ── Theme & Board Rendering ────────────────────────────────────────────────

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
    if (style.tokenKind === 'marigold') {
      tokenGlyph = '✿';
    } else if (style.tokenKind === 'star') {
      tokenGlyph = '★';
    } else {
      tokenGlyph = '●';
    }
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
      disc.textContent = tokenGlyph;
      tokenOverlay.appendChild(disc);

      btn.append(img, frame, num, banner, tokenOverlay);
      btn.addEventListener('click', () => toggleCellMark(card.id, btn));
      btn.addEventListener('contextmenu', (e) => e.preventDefault());
      els.tablaGrid.appendChild(btn);
    }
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
    sendJson({ type: 'player_mark', markedCardIds: [] });
  }

  function updateShuffleButton() {
    els.shuffleBtn.disabled = !canShuffle;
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
    tablaCards = Array.isArray(msg.tabla) ? msg.tabla : [];
    markedIds = new Set(
      Array.isArray(msg.markedCardIds) ? msg.markedCardIds : []
    );
    canShuffle = msg.canShuffle === true;

    els.playerBadge.textContent = msg.name || playerName;
    els.deckBadge.textContent = msg.deckName || 'Clásica';
    if (Array.isArray(msg.enabledPatterns) && msg.enabledPatterns.length > 0) {
      els.patternsBadge.textContent = msg.enabledPatterns.join(' • ');
      els.patternsBadge.hidden = false;
    } else {
      els.patternsBadge.hidden = true;
    }

    renderCurrentCard(msg.currentCard || null, msg.remainingCount);
    renderTabla();
    updateShuffleButton();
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
        updateShuffleButton();
        if (els.winnerDialog.open) {
          els.winnerDialog.close();
        }
        renderCurrentCard(msg.card, msg.remainingCount);
        if (Array.isArray(msg.guestAudioUrls)) {
          void playGuestAudio(msg.guestAudioUrls);
        }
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
        if (els.winnerDialog.open) {
          els.winnerDialog.close();
        }
        renderCurrentCard(null, 54);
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
      // Do not auto-retry if server rejected an invalid room code.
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

    els.winnerDialog.addEventListener('close', () => {
      els.winnerDialog.returnValue = '';
    });

    // Block long-press context menu on board artwork.
    els.tablaGrid.addEventListener('contextmenu', (e) => e.preventDefault());
  });
})();
