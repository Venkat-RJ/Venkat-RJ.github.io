(() => {
  'use strict';

  const mobile = window.matchMedia('(max-width: 650px)');
  const disclosures = [...document.querySelectorAll('.responsive-details')];
  const mobileState = new Map();
  let wasMobile = mobile.matches;
  let timelineRequested = false;
  let printState;

  function loadTimeline() {
    if (mobile.matches || timelineRequested) return;
    timelineRequested = true;
    import('./timeline-panda.mjs?v=20261130-mobile-grid').catch(() => {
      document.querySelector('.history')?.classList.add('without-animation');
    });
  }

  function applyLayout() {
    if (wasMobile && !mobile.matches) {
      disclosures.forEach(detail => mobileState.set(detail, detail.open));
    }
    disclosures.forEach(detail => {
      detail.open = mobile.matches ? (mobileState.get(detail) ?? false) : true;
    });
    wasMobile = mobile.matches;
    loadTimeline();
  }

  function revealTarget(hash, scroll = false) {
    if (!hash || hash === '#') return;
    let id;
    try { id = decodeURIComponent(hash.slice(1)); } catch { return; }
    const target = document.getElementById(id);
    if (!target) return;

    if (target.matches('.position, .work-item')) {
      const detail = target.querySelector('.responsive-details');
      if (detail) detail.open = true;
    }
    for (let parent = target.parentElement; parent; parent = parent.parentElement) {
      if (parent instanceof HTMLDetailsElement) parent.open = true;
    }
    if (scroll) requestAnimationFrame(() => target.scrollIntoView({ block: 'start' }));
  }

  applyLayout();
  revealTarget(window.location.hash, true);
  mobile.addEventListener('change', () => {
    applyLayout();
    revealTarget(window.location.hash);
  });
  window.addEventListener('hashchange', () => revealTarget(window.location.hash, true));
  document.addEventListener('click', event => {
    const anchor = event.target instanceof Element ? event.target.closest('a[href^="#"]') : null;
    if (anchor) revealTarget(anchor.getAttribute('href'));
  });

  window.addEventListener('beforeprint', () => {
    printState = new Map(disclosures.map(detail => [detail, detail.open]));
    disclosures.forEach(detail => { detail.open = true; });
  });
  window.addEventListener('afterprint', () => {
    if (printState) printState.forEach((open, detail) => { detail.open = open; });
    printState = undefined;
  });
})();
