(() => {
  'use strict';

  const CAST_NAMESPACE = 'urn:x-cast:com.bearmoose.mxloteria';
  const MAX_RECENT_CARDS = 12;

  const elements = {
    deckLabel: document.getElementById('deck-label'),
    remainingLabel: document.getElementById('remaining-label'),
    connectionStatus: document.getElementById('connection-status'),
    activeCard: document.getElementById('active-card'),
    cardImage: document.getElementById('card-image'),
    cardPlaceholder: document.getElementById('card-placeholder'),
    cardNumber: document.getElementById('card-number'),
    cardPlaceholderTitle: document.getElementById('card-placeholder-title'),
    cardMeta: document.getElementById('card-meta'),
    cardName: document.getElementById('card-name'),
    cardDicho: document.getElementById('card-dicho'),
    recentCards: document.getElementById('recent-cards'),
    winnerDialog: document.getElementById('winner-dialog'),
    winnerLabel: document.getElementById('winner-label'),
  };

  function setConnectionStatus(state, label) {
    elements.connectionStatus.dataset.state = state;
    elements.connectionStatus.textContent = label;
  }

  function showPlaceholderVisual(id, name) {
    elements.cardImage.hidden = true;
    elements.cardPlaceholder.hidden = false;
    elements.activeCard.dataset.placeholder = 'true';
    elements.cardNumber.textContent = id != null ? `#${String(id).padStart(2, '0')}` : '—';
    elements.cardPlaceholderTitle.textContent = name || 'Listo para jugar';
  }

  function renderCard(card, { deckId, remainingCount, history } = {}) {
    if (!card) {
      return;
    }

    if (deckId) {
      elements.deckLabel.textContent = `Baraja: ${deckId}`;
    }
    if (typeof remainingCount === 'number') {
      elements.remainingLabel.textContent = `${remainingCount} / 54`;
    }

    const paddedId = String(card.id ?? '').padStart(2, '0');
    elements.cardMeta.textContent = `Carta #${paddedId}`;
    elements.cardName.textContent = card.name ?? 'Carta';
    elements.cardDicho.textContent = card.dicho ?? '';

    if (card.imageUrl || card.imagePath) {
      const src = card.imageUrl || card.imagePath;
      elements.cardImage.onload = () => {
        elements.cardImage.hidden = false;
        elements.cardPlaceholder.hidden = true;
        elements.activeCard.dataset.placeholder = 'false';
      };
      elements.cardImage.onerror = () => {
        showPlaceholderVisual(card.id, card.name);
      };
      elements.cardImage.alt = card.name ?? `Carta ${paddedId}`;
      elements.cardImage.src = src;
    } else {
      showPlaceholderVisual(card.id, card.name);
    }

    if (Array.isArray(history)) {
      renderHistory(history);
    }
  }

  function renderHistory(history) {
    elements.recentCards.replaceChildren();

    const recent = history.slice(-MAX_RECENT_CARDS).reverse();
    if (recent.length === 0) {
      const emptyItem = document.createElement('li');
      emptyItem.className = 'recent-empty';
      emptyItem.textContent = 'Aún no se han cantado cartas.';
      elements.recentCards.appendChild(emptyItem);
      return;
    }

    for (const card of recent) {
      const item = document.createElement('li');
      item.className = 'recent-item';

      const idSpan = document.createElement('span');
      idSpan.className = 'recent-item-id';
      idSpan.textContent = `#${String(card.id ?? '').padStart(2, '0')}`;

      const nameSpan = document.createElement('span');
      nameSpan.textContent = card.name ?? '';

      item.append(idSpan, nameSpan);
      elements.recentCards.appendChild(item);
    }
  }

  function resetBoard({ deckId } = {}) {
    if (elements.winnerDialog.open) {
      elements.winnerDialog.close();
    }
    if (deckId) {
      elements.deckLabel.textContent = `Baraja: ${deckId}`;
    }
    elements.remainingLabel.textContent = '54 / 54';
    elements.cardMeta.textContent = 'Carta actual';
    elements.cardName.textContent = 'Esperando al gritón…';
    elements.cardDicho.textContent = 'Nueva partida lista. ¡Corre y se va corriendo!';
    showPlaceholderVisual(null, 'Listo para jugar');
    renderHistory([]);
  }

  function showWinner({ winnerLabel } = {}) {
    elements.winnerLabel.textContent = winnerLabel || '¡Tenemos ganador!';
    if (!elements.winnerDialog.open && typeof elements.winnerDialog.showModal === 'function') {
      elements.winnerDialog.showModal();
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
        });
        break;
      case 'reset':
        resetBoard({ deckId: payload.deckId });
        break;
      case 'winner':
        showWinner({ winnerLabel: payload.winnerLabel });
        break;
      default:
        console.warn('[Lotería Receiver] Unknown message type:', payload.type);
    }
  }

  function initCastReceiver() {
    if (!window.cast?.framework?.CastReceiverContext) {
      return false;
    }

    try {
      const context = window.cast.framework.CastReceiverContext.getInstance();
      context.addCustomMessageListener(CAST_NAMESPACE, (event) => {
        handleMessage(event.data);
      });
      context.start({ disableIdleTimeout: true });
      setConnectionStatus('connected', 'Chromecast conectado');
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
      setConnectionStatus('waiting', 'Modo vista previa local');
      return;
    }

    setConnectionStatus('waiting', 'Conectando por Wi-Fi…');
    const socket = new WebSocket(url);

    socket.addEventListener('open', () => {
      setConnectionStatus('connected', 'Wi-Fi conectado');
    });

    socket.addEventListener('message', (event) => {
      handleMessage(event.data);
    });

    socket.addEventListener('close', () => {
      const retryDelayMs = Math.min(1000 * 2 ** attempt, 10000);
      setConnectionStatus('waiting', 'Reconectando…');
      window.setTimeout(() => initWebSocketReceiver(url, attempt + 1), retryDelayMs);
    });

    socket.addEventListener('error', () => {
      setConnectionStatus('error', 'Error de conexión');
      socket.close();
    });
  }

  // Expose receiver hooks for local browser testing without a Cast sender.
  window.loteriaReceiver = {
    handleMessage,
    resetBoard,
  };

  window.addEventListener('DOMContentLoaded', () => {
    const castStarted = initCastReceiver();
    if (!castStarted) {
      initWebSocketReceiver(resolveWebSocketUrl());
    }
  });
})();
