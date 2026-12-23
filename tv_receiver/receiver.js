(() => {
  'use strict';

  const CAST_NAMESPACE = 'urn:x-cast:com.bearmoose.mxloteria';
  const MAX_RECENT_CARDS = 14;

  const elements = {
    playersPill: document.getElementById('players-pill'),
    deckLabel: document.getElementById('deck-label'),
    remainingLabel: document.getElementById('remaining-label'),
    connectionStatus: document.getElementById('connection-status'),
    soundToggle: document.getElementById('sound-toggle'),
    soundIcon: document.querySelector('#sound-toggle .sound-icon'),
    soundLabel: document.getElementById('sound-label'),
    stage: document.getElementById('stage'),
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
    cardFallback: document.getElementById('card-fallback'),
    cardFallbackNumber: document.getElementById('card-fallback-number'),
    cardFallbackTitle: document.getElementById('card-fallback-title'),
    cardMeta: document.getElementById('card-meta'),
    cardName: document.getElementById('card-name'),
    cardDicho: document.getElementById('card-dicho'),
    recentCards: document.getElementById('recent-cards'),
    miniQrBadge: document.getElementById('mini-qr-badge'),
    miniQrImg: document.getElementById('mini-qr-img'),
    miniQrCode: document.getElementById('mini-qr-code'),
    winnerDialog: document.getElementById('winner-dialog'),
    winnerLabel: document.getElementById('winner-label'),
    winnerCards: document.getElementById('winner-cards'),
  };

  let activeSocket = null;
  let tvSoundEnabled = false;
  let audioEpoch = 0;
  let currentAudioEl = null;

  function sendSocketJson(payload) {
    if (activeSocket && activeSocket.readyState === WebSocket.OPEN) {
      activeSocket.send(JSON.stringify(payload));
    }
  }

  function setConnectionStatus(state, label) {
    elements.connectionStatus.dataset.state = state;
    elements.connectionStatus.textContent = label;
  }

  function updateSoundButton() {
    elements.soundToggle.dataset.enabled = tvSoundEnabled ? 'true' : 'false';
    elements.soundToggle.setAttribute('aria-pressed', tvSoundEnabled ? 'true' : 'false');
    elements.soundIcon.textContent = tvSoundEnabled ? '🔊' : '🔇';
    elements.soundLabel.textContent = tvSoundEnabled ? 'Screen Sound On' : 'Enable Screen Sound';
  }

  function stopAudio() {
    audioEpoch += 1;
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

    for (const url of urls) {
      if (myEpoch !== audioEpoch || !tvSoundEnabled) {
        return;
      }
      await playSingleUrl(url, myEpoch);
    }

    if (myEpoch === audioEpoch && typeof seq === 'number') {
      sendSocketJson({ type: 'audio_ended', seq });
    }
  }

  function toggleTvSound() {
    tvSoundEnabled = !tvSoundEnabled;
    if (tvSoundEnabled) {
      // Unlock HTML5 Audio inside this direct click gesture so subsequent
      // WebSocket-triggered clips play cleanly without autoplay blocking.
      const audio = ensureAudioElement();
      try {
        const AudioCtx = window.AudioContext || window.webkitAudioContext;
        if (AudioCtx) {
          const ctx = new AudioCtx();
          if (ctx.state === 'suspended') {
            ctx.resume().catch(() => {});
          }
        }
      } catch (_) {
        // Ignore AudioContext fallback errors.
      }
      audio.muted = false;
    } else {
      stopAudio();
    }
    updateSoundButton();
    sendSocketJson({ type: 'tv_audio_state', enabled: tvSoundEnabled });
  }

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

  function renderCard(card, { deckId, remainingCount, history, audioUrls, audioSeq } = {}) {
    if (!card) {
      return;
    }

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

    const recent = history.slice(-MAX_RECENT_CARDS).reverse();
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

      const thumbSrc = card.imageUrl || card.imagePath;
      if (thumbSrc) {
        const thumb = document.createElement('img');
        thumb.className = 'recent-thumb';
        thumb.src = thumbSrc;
        thumb.alt = '';
        thumb.loading = 'lazy';
        thumb.decoding = 'async';
        item.appendChild(thumb);
      }

      const textWrap = document.createElement('div');
      textWrap.className = 'recent-text';

      const idSpan = document.createElement('span');
      idSpan.className = 'recent-item-id';
      idSpan.textContent = `#${String(card.id ?? '').padStart(2, '0')}`;

      const nameSpan = document.createElement('span');
      nameSpan.className = 'recent-item-name';
      nameSpan.textContent = card.name ?? '';

      textWrap.append(idSpan, nameSpan);
      item.appendChild(textWrap);
      elements.recentCards.appendChild(item);
    }
  }

  function resetBoard({ deckId } = {}) {
    stopAudio();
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
    elements.idleSubline.textContent = 'Tap Play or Next on your phone to draw the first card.';
    renderHistory([]);
  }

  function showCallout({ text, audioUrls, audioSeq } = {}) {
    if (elements.stage.dataset.stage === 'idle' && text) {
      elements.idleHeadline.textContent = text;
      elements.idleSubline.textContent = 'Starting the round…';
    }
    if (Array.isArray(audioUrls) && audioUrls.length > 0) {
      void playAudioSequence(audioUrls, audioSeq);
    }
  }

  function renderRoomInfo({ roomCode, joinUrl, qrUrl, players } = {}) {
    if (!roomCode) {
      return;
    }
    const src = qrUrl || `/qr.svg?r=${encodeURIComponent(roomCode)}`;
    if (elements.idleQrImg) {
      elements.idleQrImg.src = src;
    }
    if (elements.idleRoomCode) {
      elements.idleRoomCode.textContent = roomCode;
    }
    if (elements.idleJoinUrl && joinUrl) {
      elements.idleJoinUrl.textContent = joinUrl.replace(/^https?:\/\//i, '');
    }
    if (elements.idleQrPanel) {
      elements.idleQrPanel.hidden = false;
    }
    if (elements.miniQrImg) {
      elements.miniQrImg.src = src;
    }
    if (elements.miniQrCode) {
      elements.miniQrCode.textContent = roomCode;
    }
    if (elements.miniQrBadge) {
      elements.miniQrBadge.hidden = false;
    }
    renderPlayers(Array.isArray(players) ? players : []);
  }

  function renderPlayers(players) {
    const count = Array.isArray(players) ? players.length : 0;
    if (elements.playersPill) {
      elements.playersPill.textContent = `👥 ${count} ${count === 1 ? 'Player' : 'Players'}`;
      elements.playersPill.hidden = false;
    }
    if (elements.idlePlayerChips) {
      elements.idlePlayerChips.replaceChildren();
      for (const player of players || []) {
        const li = document.createElement('li');
        li.className = 'qr-player-chip';
        li.textContent = player.name || 'Player';
        elements.idlePlayerChips.appendChild(li);
      }
    }
  }

  function showWinner({ winnerLabel, winningCardNames, audioUrls, audioSeq } = {}) {
    elements.winnerLabel.textContent = winnerLabel || '¡Tenemos ganador!';
    if (elements.winnerCards) {
      if (Array.isArray(winningCardNames) && winningCardNames.length > 0) {
        elements.winnerCards.textContent = winningCardNames.join(' • ');
        elements.winnerCards.hidden = false;
      } else {
        elements.winnerCards.hidden = true;
      }
    }
    if (!elements.winnerDialog.open && typeof elements.winnerDialog.showModal === 'function') {
      elements.winnerDialog.showModal();
    }
    if (Array.isArray(audioUrls) && audioUrls.length > 0) {
      void playAudioSequence(audioUrls, audioSeq);
    }
  }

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
          remainingCount: payload.remainingCount,
          history: payload.history,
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
        resetBoard({ deckId: payload.deckId });
        break;
      case 'winner':
        showWinner({
          winnerLabel: payload.winnerLabel,
          winningCardNames: payload.winningCardNames,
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
        });
        break;
      case 'players_updated':
        renderPlayers(payload.players);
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
      // Re-sync browser sound preference immediately on (re)connect.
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

  window.loteriaReceiver = {
    handleMessage,
    resetBoard,
  };

  window.addEventListener('DOMContentLoaded', () => {
    updateSoundButton();
    elements.soundToggle?.addEventListener('click', toggleTvSound);
    const castStarted = initCastReceiver();
    if (!castStarted) {
      initWebSocketReceiver(resolveWebSocketUrl());
    }
  });
})();
