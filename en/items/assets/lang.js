/* 언어 선택 — 한국 밖(브라우저 시간대·언어 기준)에서 들어오면 영어판으로. 한 번 고른 언어는 이 브라우저에 기억한다.
   Language choice: visitors outside Korea (by browser time zone and language) get the English edition; a manual choice is remembered. */
(function () {
  try {
    var alt = document.querySelector('link[rel="alternate"][hreflang]');
    if (!alt) return;
    var here = alt.getAttribute('hreflang') === 'en' ? 'ko' : 'en';
    var store = null;
    try { store = window.localStorage; } catch (e) {}
    var m = /[?&]lang=(ko|en)(&|$)/.exec(location.search);
    if (m) {
      try { if (store) store.setItem('acb-lang', m[1]); } catch (e) {}
      try { history.replaceState(null, '', location.pathname + location.hash); } catch (e) {}
      return;
    }
    if (here !== 'ko') return;
    var want = null;
    try { want = store ? store.getItem('acb-lang') : null; } catch (e) {}
    if (want !== 'ko' && want !== 'en') {
      var tz = '';
      try { tz = Intl.DateTimeFormat().resolvedOptions().timeZone || ''; } catch (e) {}
      var langs = (navigator.languages && navigator.languages.length ? navigator.languages : [navigator.language || '']).join(',').toLowerCase();
      want = (tz === 'Asia/Seoul' || /(^|,)ko(-|,|$)/.test(langs)) ? 'ko' : 'en';
    }
    if (want === 'en') location.replace(alt.href + location.hash);
  } catch (e) {}
})();
