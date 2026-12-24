(() => {
  'use strict';

  const CAST_NAMESPACE = 'urn:x-cast:com.bearmoose.mxloteria';
  const MAX_RECENT_CARDS = 14;

  const elements = {
    rapidFirePill: document.getElementById('rapid-fire-pill'),
    patternsPill: document.getElementById('patterns-pill'),
    playersPill: document.getElementById('players-pill'),
    deckLabel: document.getElementById('deck-label'),
    remainingLabel: document.getElementById('remaining-label'),
    connectionStatus: document.getElementById('connection-status'),
    soundToggle: document.getElementById('sound-toggle'),
    soundIcon: document.querySelector('#sound-toggle .sound-icon'),
    soundLabel: document.getElementById('sound-label'),
    fullscreenToggle: document.getElementById('fullscreen-toggle'),
    fullscreenIcon: document.getElementById('fullscreen-icon'),
    fullscreenLabel: document.getElementById('fullscreen-label'),
    stage: document.getElementById('stage'),
    calloutBanner: document.getElementById('callout-banner'),
    calloutBannerText: document.getElementById('callout-banner-text'),
    idleView: document.getElementById('idle-view'),
    idleQrPanel: document.getElementById('idle-qr-panel'),
    idleQrImg: document.getElementById('idle-qr-img'),
    idleRoomCode: document.getElementById('idle-room-code'),
    idleJoinUrl: document.getElementById('idle-join-url'),
    idlePlayerChips: document.getElementById('idle-player-chips'),
    idleHeadline: document.getElementById('idle-headline'),
    idleSubline: document.getElementById('idle-subline'),
    activeCard: document.getElementById('active-card'),
    cardFrame: document.querySelector('.card-frame'),
    cardImage: document.getElementById('card-image'),
    cardBadgeNum: document.getElementById('card-badge-num'),
    cardBannerTitle: document.getElementById('card-banner-title'),
    cardFallback: document.getElementById('card-fallback'),
    cardFallbackNumber: document.getElementById('card-fallback-number'),
    cardFallbackTitle: document.getElementById('card-fallback-title'),
    cardMeta: document.getElementById('card-meta'),
    cardName: document.getElementById('card-name'),
    cardDicho: document.getElementById('card-dicho'),
    historyCount: document.getElementById('history-count'),
    recentCards: document.getElementById('recent-cards'),
    miniQrBadge: document.getElementById('mini-qr-badge'),
    miniQrImg: document.getElementById('mini-qr-img'),
    miniQrCode: document.getElementById('mini-qr-code'),
    qrDialog: document.getElementById('qr-dialog'),
    qrDialogImg: document.getElementById('qr-dialog-img'),
    qrDialogCode: document.getElementById('qr-dialog-code'),
    qrDialogUrl: document.getElementById('qr-dialog-url'),
    qrDialogPlayers: document.getElementById('qr-dialog-players'),
    winnerDialog: document.getElementById('winner-dialog'),
    winnerLabel: document.getElementById('winner-label'),
    winnerCardsGrid: document.getElementById('winner-cards-grid'),
    winnerCards: document.getElementById('winner-cards'),
  };

  let activeSocket = null;
  let tvSoundEnabled = false;
  let audioEpoch = 0;
  let currentAudioEl = null;
  let calloutTimer = null;

  function sendSocketJson(payload) {
    if (activeSocket && activeSocket.readyState === WebSocket.OPEN) {
      activeSocket.send(JSON.stringify(payload));
    }
  }

  function setConnectionStatus(state, label) {
    elements.connectionStatus.dataset.state = state;
    elements.connectionStatus.textContent = label;
  }

  function setSpeakingState(speaking) {
    const val = speaking ? 'true' : 'false';
    if (elements.soundToggle) {
      elements.soundToggle.dataset.speaking = val;
    }
    if (elements.cardFrame) {
      elements.cardFrame.dataset.speaking = val;
    }
  }

  function updateSoundButton() {
    elements.soundToggle.dataset.enabled = tvSoundEnabled ? 'true' : 'false';
    elements.soundToggle.setAttribute('aria-pressed', tvSoundEnabled ? 'true' : 'false');
    elements.soundIcon.textContent = tvSoundEnabled ? '🔊' : '🔇';
    elements.soundLabel.textContent = tvSoundEnabled ? 'Screen Sound On' : 'Enable Screen Sound';
    if (!tvSoundEnabled) {
      setSpeakingState(false);
    }
  }

  function stopAudio() {
    audioEpoch += 1;
    setSpeakingState(false);
    if (currentAudioEl) {
      currentAudioEl.onended = null;
      currentAudioEl.onerror = null;
      currentAudioEl.pause();
      currentAudioEl.removeAttribute('src');
      currentAudioEl.load();
    }
  }

  function ensureAudioElement() {
    if (!currentAudioEl) {
      currentAudioEl = new Audio();
      currentAudioEl.preload = 'auto';
    }
    return currentAudioEl;
  }

  function playSingleUrl(url, myEpoch) {
    return new Promise((resolve) => {
      if (myEpoch !== audioEpoch || !tvSoundEnabled) {
        resolve();
        return;
      }
      const audio = ensureAudioElement();
      const finish = () => {
        audio.onended = null;
        audio.onerror = null;
        resolve();
      };
      audio.onended = finish;
      audio.onerror = finish;
      audio.src = url;
      const playPromise = audio.play();
      if (playPromise && typeof playPromise.catch === 'function') {
        playPromise.catch((error) => {
          console.warn('[Lotería Receiver] Audio playback blocked or failed:', error);
          finish();
        });
      }
    });
  }

  async function playAudioSequence(urls, seq) {
    if (!Array.isArray(urls) || urls.length === 0) {
      return;
    }
    if (!tvSoundEnabled) {
      if (typeof seq === 'number') {
        sendSocketJson({ type: 'audio_ended', seq });
      }
      return;
    }

    stopAudio();
    const myEpoch = audioEpoch;
    setSpeakingState(true);

    for (const url of urls) {
      if (myEpoch !== audioEpoch || !tvSoundEnabled) {
        return;
      }
      await playSingleUrl(url, myEpoch);
    }

    if (myEpoch === audioEpoch) {
      setSpeakingState(false);
      if (typeof seq === 'number') {
        sendSocketJson({ type: 'audio_ended', seq });
      }
    }
  }

  function toggleTvSound() {
    tvSoundEnabled = !tvSoundEnabled;
    if (tvSoundEnabled) {
      const audio = ensureAudioElement();
      try {
        const AudioCtx = window.AudioContext || window.webkitAudioContext;
        if (AudioCtx) {
          const ctx = new AudioCtx();
          if (ctx.state === 'suspended') {
            ctx.resume().catch(() => {});
          }
        }
      } catch (_) {}
      audio.muted = false;
    } else {
      stopAudio();
    }
    updateSoundButton();
    sendSocketJson({ type: 'tv_audio_state', enabled: tvSoundEnabled });
  }

  // ── Fullscreen Mode (#2) ───────────────────────────────────────────────────

  function isFullscreenActive() {
    return Boolean(
      document.fullscreenElement || document.webkitFullscreenElement
    );
  }

  function canUseFullscreen() {
    const el = document.documentElement;
    return Boolean(
      (document.fullscreenEnabled && typeof el.requestFullscreen === 'function') ||
      typeof el.webkitRequestFullscreen === 'function'
    );
  }

  function updateFullscreenButton() {
    if (!elements.fullscreenToggle) {
      return;
    }
    const active = isFullscreenActive();
    elements.fullscreenToggle.setAttribute('aria-pressed', active ? 'true' : 'false');
    if (elements.fullscreenIcon) {
      elements.fullscreenIcon.textContent = active ? '✕' : '⛶';
    }
    if (elements.fullscreenLabel) {
      elements.fullscreenLabel.textContent = active ? 'Exit Fullscreen' : 'Fullscreen';
    }
  }

  function toggleFullscreen() {
    if (!canUseFullscreen()) {
      return;
    }
    if (isFullscreenActive()) {
      if (typeof document.exitFullscreen === 'function') {
        document.exitFullscreen().catch(() => {});
      } else if (typeof document.webkitExitFullscreen === 'function') {
        document.webkitExitFullscreen();
      }
    } else {
      const el = document.documentElement;
      if (typeof el.requestFullscreen === 'function') {
        el.requestFullscreen().catch(() => {});
      } else if (typeof el.webkitRequestFullscreen === 'function') {
        el.webkitRequestFullscreen();
      }
    }
  }

  // ── Deck Atmosphere & Active Win Patterns (#1 & #4) ───────────────────────

  function applyDeckTheme(deckKey, themeStyle) {
    if (typeof deckKey === 'string' && deckKey.trim()) {
      document.documentElement.dataset.deck = deckKey.trim();
    }
    if (!themeStyle || typeof themeStyle !== 'object') {
      return;
    }
    const root = document.documentElement.style;
    const map = {
      backgroundColor: '--card-bg',
      outerBorderColor: '--card-outer',
      innerBorderColor: '--card-inner',
      cornerAccentColor: '--card-corner',
      badgeBackgroundColor: '--card-badge-bg',
      badgeTextColor: '--card-badge-text',
      bannerBackgroundColor: '--card-banner-bg',
      bannerTextColor: '--card-banner-text',
    };
    for (const [key, cssVar] of Object.entries(map)) {
      if (typeof themeStyle[key] === 'string') {
        root.setProperty(cssVar, themeStyle[key]);
      }
    }
  }

  function renderWinPatterns(enabledPatterns) {
    if (!elements.patternsPill) {
      return;
    }
    if (!Array.isArray(enabledPatterns) || enabledPatterns.length === 0) {
      elements.patternsPill.hidden = true;
      return;
    }
    elements.patternsPill.textContent = `🏆 ${enabledPatterns.join(' • ')}`;
    elements.patternsPill.hidden = false;
  }

  function applyRapidFire(enabled) {
    if (typeof enabled !== 'boolean') {
      return;
    }
    document.documentElement.dataset.rapidFire = enabled ? 'true' : 'false';
    if (elements.rapidFirePill) {
      elements.rapidFirePill.hidden = !enabled;
    }
    if (enabled) {
      renderHistory([]);
    }
  }

  // ── Opening Callout Banner (#6) ────────────────────────────────────────────

  function hideCalloutBanner() {
    if (calloutTimer) {
      clearTimeout(calloutTimer);
      calloutTimer = null;
    }
    if (elements.calloutBanner) {
      elements.calloutBanner.hidden = true;
    }
  }

  function showCalloutBanner(text) {
    if (!text || !elements.calloutBanner || !elements.calloutBannerText) {
      return;
    }
    if (calloutTimer) {
      clearTimeout(calloutTimer);
    }
    elements.calloutBannerText.textContent = text;
    elements.calloutBanner.hidden = false;
    calloutTimer = setTimeout(() => {
      elements.calloutBanner.hidden = true;
      calloutTimer = null;
    }, 6000);
  }

  // ── Spotlight Card & History ───────────────────────────────────────────────

  function showCardFallback(id, name) {
    elements.cardImage.hidden = true;
    elements.cardFallback.hidden = false;
    elements.cardFallbackNumber.textContent = id != null ? `#${String(id).padStart(2, '0')}` : '—';
    elements.cardFallbackTitle.textContent = name || '';
  }

  function triggerCardEntrance() {
    if (!elements.cardFrame) {
      return;
    }
    elements.cardFrame.classList.remove('is-entering');
    void elements.cardFrame.offsetWidth;
    elements.cardFrame.classList.add('is-entering');
  }

  function renderCard(
    card,
    { deckId, deckKey, themeStyle, enabledPatterns, remainingCount, history, rapidFire, audioUrls, audioSeq } = {}
  ) {
    if (!card) {
      return;
    }

    applyDeckTheme(deckKey, themeStyle);
    if (typeof rapidFire === 'boolean') {
      applyRapidFire(rapidFire);
    }
    if (Array.isArray(enabledPatterns)) {
      renderWinPatterns(enabledPatterns);
    }
    hideCalloutBanner();

    if (elements.winnerDialog.open) {
      elements.winnerDialog.close();
    }

    elements.stage.dataset.stage = 'active';
    elements.idleView.hidden = true;
    elements.activeCard.hidden = false;

    if (deckId) {
      elements.deckLabel.textContent = deckId;
    }
    if (typeof remainingCount === 'number') {
      elements.remainingLabel.textContent = `${remainingCount} / 54`;
    }

    const paddedId = String(card.id ?? '').padStart(2, '0');
    elements.cardMeta.textContent = `Carta #${paddedId}`;
    elements.cardName.textContent = card.name ?? '';
    elements.cardDicho.textContent = card.dicho ?? '';
    if (elements.cardBadgeNum) {
      elements.cardBadgeNum.textContent = String(card.id ?? '');
    }
    if (elements.cardBannerTitle) {
      elements.cardBannerTitle.textContent = card.name ?? '';
    }

    const src = card.imageUrl || card.imagePath;
    if (src) {
      elements.cardImage.onload = () => {
        elements.cardImage.hidden = false;
        elements.cardFallback.hidden = true;
      };
      elements.cardImage.onerror = () => {
        showCardFallback(card.id, card.name);
      };
      elements.cardImage.alt = card.name ?? `Carta ${paddedId}`;
      elements.cardImage.src = src;
      if (elements.cardImage.complete && elements.cardImage.naturalWidth > 0) {
        elements.cardImage.hidden = false;
        elements.cardFallback.hidden = true;
      }
    } else {
      showCardFallback(card.id, card.name);
    }

    triggerCardEntrance();

    if (Array.isArray(history)) {
      renderHistory(history);
    }

    if (Array.isArray(audioUrls) && audioUrls.length > 0) {
      void playAudioSequence(audioUrls, audioSeq);
    }
  }

  function renderHistory(history) {
    elements.recentCards.replaceChildren();

    const allCalled = Array.isArray(history) ? history : [];
    if (elements.historyCount) {
      elements.historyCount.textContent = `${allCalled.length} called`;
    }

    const recent = allCalled.slice(-MAX_RECENT_CARDS).reverse();
    if (recent.length === 0) {
      const emptyItem = document.createElement('li');
      emptyItem.className = 'recent-empty';
      emptyItem.textContent = 'No cards called yet.';
      elements.recentCards.appendChild(emptyItem);
      return;
    }

    for (const card of recent) {
      const item = document.createElement('li');
      item.className = 'recent-item';

      const cardWrap = document.createElement('div');
      cardWrap.className = 'recent-card-wrap';

      const thumbSrc = card.imageUrl || card.imagePath;
      if (thumbSrc) {
        const thumb = document.createElement('img');
        thumb.className = 'recent-thumb';
        thumb.src = thumbSrc;
        thumb.alt = card.name ?? '';
        thumb.loading = 'lazy';
        thumb.decoding = 'async';
        cardWrap.appendChild(thumb);
      }

      const idSpan = document.createElement('span');
      idSpan.className = 'recent-item-id';
      idSpan.textContent = `#${String(card.id ?? '').padStart(2, '0')}`;
      cardWrap.appendChild(idSpan);

      const nameSpan = document.createElement('span');
      nameSpan.className = 'recent-item-name';
      nameSpan.textContent = card.name ?? '';

      item.append(cardWrap, nameSpan);
      elements.recentCards.appendChild(item);
    }
  }

  function resetBoard({ deckId, deckKey, themeStyle, enabledPatterns, rapidFire } = {}) {
    stopAudio();
    hideCalloutBanner();
    applyDeckTheme(deckKey, themeStyle);
    if (typeof rapidFire === 'boolean') {
      applyRapidFire(rapidFire);
    }
    if (Array.isArray(enabledPatterns)) {
      renderWinPatterns(enabledPatterns);
    }
    if (elements.winnerDialog.open) {
      elements.winnerDialog.close();
    }
    if (deckId) {
      elements.deckLabel.textContent = deckId;
    }
    elements.remainingLabel.textContent = '54 / 54';
    elements.stage.dataset.stage = 'idle';
    elements.idleView.hidden = false;
    elements.activeCard.hidden = true;
    elements.idleHeadline.textContent = 'Ready for the Gritón';
    elements.idleSubline.textContent = 'Scan the QR code to get your Tabla, or tap Play on the host phone to start.';
    renderHistory([]);
  }

  function showCallout({ text, audioUrls, audioSeq } = {}) {
    if (text) {
      showCalloutBanner(text);
    }
    if (elements.stage.dataset.stage === 'idle' && text) {
      elements.idleHeadline.textContent = text;
      elements.idleSubline.textContent = 'Starting the round…';
    }
    if (Array.isArray(audioUrls) && audioUrls.length > 0) {
      void playAudioSequence(audioUrls, audioSeq);
    }
  }

  // ── Room Info, Players & Enlarged QR Modal (#3) ────────────────────────────

  function fillPlayerChipList(listEl, players, hostPlaying) {
    if (!listEl) {
      return;
    }
    listEl.replaceChildren();
    if (hostPlaying) {
      const hostLi = document.createElement('li');
      hostLi.className = 'qr-player-chip is-host';
      hostLi.textContent = 'Host';
      listEl.appendChild(hostLi);
    }
    for (const player of players || []) {
      const li = document.createElement('li');
      li.className = 'qr-player-chip';
      li.textContent = player.name || 'Player';
      listEl.appendChild(li);
    }
  }

  function renderRoomInfo({ roomCode, joinUrl, qrUrl, players, hostPlaying, playerCount } = {}) {
    if (!roomCode) {
      return;
    }
    const src = qrUrl || `/qr.svg?r=${encodeURIComponent(roomCode)}`;
    const cleanUrl = joinUrl ? joinUrl.replace(/^https?:\/\//i, '') : '';

    if (elements.idleQrImg) elements.idleQrImg.src = src;
    if (elements.idleRoomCode) elements.idleRoomCode.textContent = roomCode;
    if (elements.idleJoinUrl && cleanUrl) elements.idleJoinUrl.textContent = cleanUrl;
    if (elements.idleQrPanel) elements.idleQrPanel.hidden = false;

    if (elements.miniQrImg) elements.miniQrImg.src = src;
    if (elements.miniQrCode) elements.miniQrCode.textContent = roomCode;
    if (elements.miniQrBadge) elements.miniQrBadge.hidden = false;

    if (elements.qrDialogImg) elements.qrDialogImg.src = src;
    if (elements.qrDialogCode) elements.qrDialogCode.textContent = roomCode;
    if (elements.qrDialogUrl && cleanUrl) elements.qrDialogUrl.textContent = cleanUrl;

    renderPlayers(Array.isArray(players) ? players : [], {
      hostPlaying: hostPlaying !== false,
      playerCount,
    });
  }

  function renderPlayers(players, { hostPlaying = true, playerCount } = {}) {
    const guestCount = Array.isArray(players) ? players.length : 0;
    const total =
      typeof playerCount === 'number'
        ? playerCount
        : guestCount + (hostPlaying ? 1 : 0);
    if (elements.playersPill) {
      elements.playersPill.textContent = `👥 ${total} ${total === 1 ? 'Player' : 'Players'}`;
      elements.playersPill.hidden = false;
    }
    fillPlayerChipList(elements.idlePlayerChips, players, hostPlaying);
    fillPlayerChipList(elements.qrDialogPlayers, players, hostPlaying);
  }

  // ── Visual Winner Verification & Celebration (#5) ──────────────────────────

  function showWinner({ winnerLabel, winningCardNames, winningCards, audioUrls, audioSeq } = {}) {
    hideCalloutBanner();
    elements.winnerLabel.textContent = winnerLabel || '¡Tenemos ganador!';

    const hasThumbs = Array.isArray(winningCards) && winningCards.length > 0;
    if (elements.winnerCardsGrid) {
      elements.winnerCardsGrid.replaceChildren();
      if (hasThumbs) {
        for (const card of winningCards) {
          const li = document.createElement('li');
          li.className = 'winner-card-item';

          if (card.imageUrl) {
            const img = document.createElement('img');
            img.className = 'winner-card-thumb';
            img.src = card.imageUrl;
            img.alt = card.name || '';
            li.appendChild(img);
          }

          const cap = document.createElement('span');
          cap.className = 'winner-card-caption';
          cap.textContent = `#${String(card.id ?? '').padStart(2, '0')} ${card.name ?? ''}`;
          li.appendChild(cap);
          elements.winnerCardsGrid.appendChild(li);
        }
        elements.winnerCardsGrid.hidden = false;
      } else {
        elements.winnerCardsGrid.hidden = true;
      }
    }

    if (elements.winnerCards) {
      if (!hasThumbs && Array.isArray(winningCardNames) && winningCardNames.length > 0) {
        elements.winnerCards.textContent = winningCardNames.join(' • ');
        elements.winnerCards.hidden = false;
      } else {
        elements.winnerCards.hidden = true;
      }
    }

    if (elements.qrDialog?.open) {
      elements.qrDialog.close();
    }
    if (!elements.winnerDialog.open && typeof elements.winnerDialog.showModal === 'function') {
      elements.winnerDialog.showModal();
    }
    if (Array.isArray(audioUrls) && audioUrls.length > 0) {
      void playAudioSequence(audioUrls, audioSeq);
    }
  }

  // ── Message Dispatcher & Connectivity ──────────────────────────────────────

  function handleMessage(raw) {
    let payload = raw;
    if (typeof raw === 'string') {
      try {
        payload = JSON.parse(raw);
      } catch (error) {
        console.warn('[Lotería Receiver] Invalid JSON message:', error);
        return;
      }
    }

    if (!payload || typeof payload !== 'object') {
      return;
    }

    switch (payload.type) {
      case 'card_drawn':
        renderCard(payload.card, {
          deckId: payload.deckId,
          deckKey: payload.deckKey,
          themeStyle: payload.themeStyle,
          enabledPatterns: payload.enabledPatterns,
          remainingCount: payload.remainingCount,
          history: payload.history,
          rapidFire: payload.rapidFire,
          audioUrls: payload.audioUrls,
          audioSeq: payload.audioSeq,
        });
        break;
      case 'callout':
        showCallout({
          text: payload.text,
          audioUrls: payload.audioUrls,
          audioSeq: payload.audioSeq,
        });
        break;
      case 'play_audio':
        void playAudioSequence(payload.audioUrls, payload.audioSeq);
        break;
      case 'audio_stop':
        stopAudio();
        break;
      case 'reset':
        resetBoard({
          deckId: payload.deckId,
          deckKey: payload.deckKey,
          themeStyle: payload.themeStyle,
          enabledPatterns: payload.enabledPatterns,
          rapidFire: payload.rapidFire,
        });
        break;
      case 'patterns_updated':
        renderWinPatterns(payload.enabledPatterns);
        break;
      case 'rapid_fire_updated':
        applyRapidFire(Boolean(payload.rapidFire));
        break;
      case 'winner':
        showWinner({
          winnerLabel: payload.winnerLabel,
          winningCardNames: payload.winningCardNames,
          winningCards: payload.winningCards,
          audioUrls: payload.audioUrls,
          audioSeq: payload.audioSeq,
        });
        break;
      case 'room_info':
        renderRoomInfo({
          roomCode: payload.roomCode,
          joinUrl: payload.joinUrl,
          qrUrl: payload.qrUrl,
          players: payload.players,
          hostPlaying: payload.hostPlaying,
          playerCount: payload.playerCount,
        });
        break;
      case 'players_updated':
        renderPlayers(payload.players, {
          hostPlaying: payload.hostPlaying !== false,
          playerCount: payload.playerCount,
        });
        break;
      default:
        console.warn('[Lotería Receiver] Unknown message type:', payload.type);
    }
  }

  function isChromecastRuntime() {
    return /CrKey/i.test(navigator.userAgent || '');
  }

  function initCastReceiver() {
    if (!isChromecastRuntime() || !window.cast?.framework?.CastReceiverContext) {
      return false;
    }

    try {
      const context = window.cast.framework.CastReceiverContext.getInstance();
      context.addCustomMessageListener(CAST_NAMESPACE, (event) => {
        handleMessage(event.data);
      });
      context.start({ disableIdleTimeout: true });
      setConnectionStatus('connected', 'Chromecast');
      return true;
    } catch (error) {
      console.warn('[Lotería Receiver] Cast SDK unavailable, falling back to WebSocket:', error);
      return false;
    }
  }

  function resolveWebSocketUrl() {
    const params = new URLSearchParams(window.location.search);
    const explicitUrl = params.get('ws');
    if (explicitUrl) {
      return explicitUrl;
    }
    if (window.location.protocol === 'http:' || window.location.protocol === 'https:') {
      const wsProtocol = window.location.protocol === 'https:' ? 'wss:' : 'ws:';
      return `${wsProtocol}//${window.location.host}/ws`;
    }
    return null;
  }

  function initWebSocketReceiver(url, attempt = 0) {
    if (!url) {
      setConnectionStatus('waiting', 'Local Preview');
      return;
    }

    setConnectionStatus('waiting', 'Connecting…');
    const socket = new WebSocket(url);

    socket.addEventListener('open', () => {
      activeSocket = socket;
      setConnectionStatus('connected', 'Wi-Fi Connected');
      sendSocketJson({ type: 'tv_audio_state', enabled: tvSoundEnabled });
    });

    socket.addEventListener('message', (event) => {
      handleMessage(event.data);
    });

    socket.addEventListener('close', () => {
      if (activeSocket === socket) {
        activeSocket = null;
      }
      const retryDelayMs = Math.min(1000 * 2 ** attempt, 10000);
      setConnectionStatus('waiting', 'Reconnecting…');
      window.setTimeout(() => initWebSocketReceiver(url, attempt + 1), retryDelayMs);
    });

    socket.addEventListener('error', () => {
      setConnectionStatus('error', 'Connection Error');
      socket.close();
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

  window.loteriaReceiver = {
    handleMessage,
    resetBoard,
  };

  window.addEventListener('DOMContentLoaded', () => {
    updateSoundButton();
    elements.soundToggle?.addEventListener('click', toggleTvSound);

    if (!canUseFullscreen() && elements.fullscreenToggle) {
      elements.fullscreenToggle.hidden = true;
    } else {
      updateFullscreenButton();
      elements.fullscreenToggle?.addEventListener('click', toggleFullscreen);
      document.addEventListener('fullscreenchange', updateFullscreenButton);
      document.addEventListener('webkitfullscreenchange', updateFullscreenButton);
      document.addEventListener('keydown', (e) => {
        if (
          e.key.toLowerCase() === 'f' &&
          !e.metaKey &&
          !e.ctrlKey &&
          !e.altKey &&
          !elements.qrDialog?.open &&
          !elements.winnerDialog?.open
        ) {
          toggleFullscreen();
        }
      });
    }

    elements.miniQrBadge?.addEventListener('click', () => {
      if (elements.qrDialog && !elements.qrDialog.open && typeof elements.qrDialog.showModal === 'function') {
        elements.qrDialog.showModal();
      }
    });

    for (const dialog of [elements.qrDialog, elements.winnerDialog]) {
      dialog?.addEventListener('close', () => {
        dialog.returnValue = '';
      });
    }
    installDialogLightDismissFallback();

    const castStarted = initCastReceiver();
    if (!castStarted) {
      initWebSocketReceiver(resolveWebSocketUrl());
    }
  });
})();
