// tools/eenheid.js — units to CSS pixels.
//
// The game reports every rectangle in UNITS.  One unit is one CSS pixel, except
// on an upright tablet: there the game is laid out as a large upright phone and
// says so with `[probe] zoom=1.6000` (`UiThema.zoom`, 2026-12-28).  This makes
// the page's finger and mouse take units, so every tool keeps tapping what the
// game reported:   const zoom = require('./eenheid.js')(page, logs);
// `zoom()` is the factor now (for a CDP touch a tool sends itself).
module.exports = function metEenheid(page, logs) {
  let tot = 0, nu = 1;
  const zoom = () => {
    for (; tot < logs.length; tot++) {
      const m = /\[probe\] zoom=([\d.]+)/.exec(String(logs[tot]));
      if (m) nu = parseFloat(m[1]) || 1;
    }
    return nu;
  };
  const tap = page.touchscreen.tap.bind(page.touchscreen);
  page.touchscreen.tap = (x, y) => { const z = zoom(); return tap(x * z, y * z); };
  for (const naam of ['move', 'click']) {
    const oud = page.mouse[naam].bind(page.mouse);
    page.mouse[naam] = (x, y, o) => { const z = zoom(); return oud(x * z, y * z, o); };
  }
  return zoom;
};
