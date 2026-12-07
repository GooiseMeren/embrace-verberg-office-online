/*
 * Embrace: verberg Office Online-opties
 *
 * Embrace bouwt menu's pas op als je erop klikt. Dit script let daarom op elke
 * wijziging in de pagina en verbergt een menu-item zodra een tekst als
 * "Open met Word Online", "Open met Excel Online" of "Open met PowerPoint Online"
 * verschijnt. De opties voor de desktop-apps ("Open met Word" enz.) blijven staan.
 *
 * Wil je een app weer tonen? Haal die dan uit APPS, bijvoorbeeld:
 * const APPS = ['word'];
 */
(() => {
  'use strict';

  const APPS = ['word', 'excel', 'powerpoint'];

  // Vangt ook varianten als "Openen met Word Online" en de Engelse menutekst.
  const PATROON = new RegExp(
    '^(open|openen)\\s+(met|in|with)\\s+(' + APPS.join('|') + ')\\s+(online|voor het web|for the web)$',
    'i'
  );
  const MAX_LABEL_LENGTE = 60;
  const MARKERING = 'data-gm-word-online-verborgen';
  const MENU_ITEM = '[role="menuitem"],[role="menuitemradio"],[role="option"],li,button,a';
  const MENU_GRENS = '[role="menu"],[role="listbox"],[role="dialog"],ul,ol,body';

  const normaliseer = (tekst) => (tekst || '').replace(/\s+/g, ' ').trim();
  const isDoeltekst = (tekst) => {
    const t = normaliseer(tekst);
    return t.length > 0 && t.length <= MAX_LABEL_LENGTE && PATROON.test(t);
  };

  // Kiest het element dat verborgen moet worden: het hele menu-item (met icoon),
  // niet alleen het tekstlabel.
  function kiesContainer(label) {
    const item = label.closest(MENU_ITEM);
    if (item && isDoeltekst(item.textContent || item.getAttribute('aria-label') || item.title)) {
      return item;
    }
    // Geen herkenbaar menu-item: klim omhoog zolang de ouder alleen deze tekst bevat.
    let el = label;
    while (el.parentElement && !el.parentElement.matches(MENU_GRENS)) {
      if (!isDoeltekst(el.parentElement.textContent)) break;
      el = el.parentElement;
    }
    return el;
  }

  function verberg(label) {
    const el = kiesContainer(label);
    if (el.hasAttribute(MARKERING)) return;
    el.setAttribute(MARKERING, '');
    el.setAttribute('aria-hidden', 'true');
    el.style.setProperty('display', 'none', 'important');
  }

  // Tekst kan over meerdere tekstknopen verdeeld zijn; zoek het kleinste element
  // dat de volledige menutekst bevat.
  function controleerTekstknoop(knoop) {
    if (!/online|web/i.test(knoop.nodeValue || '')) return;
    let el = knoop.parentElement;
    for (let i = 0; el && i < 4; i++, el = el.parentElement) {
      const t = normaliseer(el.textContent);
      if (isDoeltekst(t)) return verberg(el);
      if (t.length > MAX_LABEL_LENGTE) return;
    }
  }

  function controleerAttributen(el) {
    if (isDoeltekst(el.getAttribute('aria-label')) || isDoeltekst(el.getAttribute('title'))) {
      verberg(el);
    }
  }

  function scan(wortel) {
    if (!wortel) return;
    if (wortel.nodeType === Node.TEXT_NODE) return controleerTekstknoop(wortel);
    if (wortel.nodeType !== Node.ELEMENT_NODE) return;

    controleerAttributen(wortel);
    wortel.querySelectorAll('[aria-label],[title]').forEach(controleerAttributen);

    const walker = document.createTreeWalker(wortel, NodeFilter.SHOW_TEXT);
    for (let k = walker.nextNode(); k; k = walker.nextNode()) controleerTekstknoop(k);
  }

  const observer = new MutationObserver((mutaties) => {
    for (const m of mutaties) {
      if (m.type === 'childList') m.addedNodes.forEach(scan);
      else if (m.type === 'characterData') controleerTekstknoop(m.target);
      else if (m.type === 'attributes') controleerAttributen(m.target);
    }
  });

  scan(document.body);
  observer.observe(document.documentElement, {
    childList: true,
    subtree: true,
    characterData: true,
    attributes: true,
    attributeFilter: ['aria-label', 'title'],
  });
})();
