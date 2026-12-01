(() => {
  'use strict';
  const form = document.querySelector('[data-papers-filters]');
  if (!form) return;
  const search = form.querySelector('input');
  const category = form.querySelector('select');
  const cards = [...document.querySelectorAll('[data-paper-card]')];
  const count = document.querySelector('[data-papers-count]');
  const empty = document.querySelector('[data-papers-empty]');
  const params = new URLSearchParams(location.search);
  search.value = params.get('q') || '';
  if ([...category.options].some(o => o.value === params.get('topic'))) category.value = params.get('topic');
  function filter() {
    const terms = search.value.toLocaleLowerCase().trim().split(/\s+/).filter(Boolean);
    let visible = 0;
    for (const card of cards) {
      const match = (!category.value || card.dataset.category === category.value) && terms.every(t => card.dataset.search.includes(t));
      card.hidden = !match;
      visible += Number(match);
    }
    count.textContent = `${visible} ${visible === 1 ? 'paper' : 'papers'}${visible === cards.length ? '' : ` of ${cards.length}`}`;
    empty.hidden = visible !== 0;
    const query = new URLSearchParams();
    if (search.value.trim()) query.set('q', search.value.trim());
    if (category.value) query.set('topic', category.value);
    history.replaceState(null, '', `${location.pathname}${query.size ? '?' + query : ''}`);
  }
  form.hidden = false;
  form.addEventListener('submit', e => {e.preventDefault(); filter();});
  search.addEventListener('input', filter);
  category.addEventListener('change', filter);
  filter();
})();
