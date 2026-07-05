() => {
  const ng = window.ng;
  if (!ng || !ng.getComponent) return { error: 'Angular debug API unavailable (production build?)' };

  // Pull only serializable primitives off a component instance.
  // Component instances have circular refs / DOM nodes / functions, so never JSON.stringify raw.
  const sanitize = (cmp) => {
    const state = {};
    for (const key of Object.keys(cmp)) {
      if (key.startsWith('__ng') || key.startsWith('ɵ')) continue; // skip Angular internals
      let v = cmp[key];
      if (typeof v === 'function' && v.length === 0) {
        try { v = v(); } catch (e) { continue; } // unwrap zero-arg signals
      }
      const t = typeof v;
      if (v === null || t === 'string' || t === 'number' || t === 'boolean') state[key] = v;
    }
    return state;
  };

  const out = [];
  const walk = (el, parent) => {
    const cmp = ng.getComponent(el);
    const name = cmp && cmp.constructor ? cmp.constructor.name.replace(/^_+/, '') : null;
    if (cmp) out.push({ component: name, tag: el.tagName.toLowerCase(), state: sanitize(cmp), parent });
    for (const child of Array.from(el.children)) walk(child, cmp ? name : parent);
  };
  walk(document.body, null);
  return out;
}
