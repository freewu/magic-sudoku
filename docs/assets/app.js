(function () {
  'use strict';

  var I18N = window.MAGIC_SUDOKU_I18N || {};
  var LANGS = ['zh-Hans', 'zh-Hant', 'en', 'ja', 'es'];
  var LANG_LABEL = {
    'zh-Hans': '简体中文',
    'zh-Hant': '繁體中文',
    'en': 'English',
    'ja': '日本語',
    'es': 'Español'
  };
  var SCREEN_KEYS = ['learn', 'game', 'advanced', 'ranking', 'settings'];
  var ACCENTS = ['#4F9CFF', '#22D3EE', '#34D399', '#FBBF24', '#C084FC', '#FF7A59'];

  var FEATURE_ICONS = [
    '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7" rx="1.5"></rect><rect x="14" y="3" width="7" height="7" rx="1.5"></rect><rect x="3" y="14" width="7" height="7" rx="1.5"></rect><path d="M14 17.5h3.5M17.5 17.5V14M20.5 20.5l-2-2"></path></svg>',
    '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M4 19V5M4 19h16"></path><rect x="7" y="12" width="3" height="4" rx="0.8"></rect><rect x="12" y="8" width="3" height="8" rx="0.8"></rect><rect x="17" y="4" width="3" height="12" rx="0.8"></rect></svg>',
    '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M4 20h4l10.5-10.5a2.1 2.1 0 0 0-3-3L5 17v3Z"></path><path d="m13.5 6.5 4 4"></path><path d="M4 20h16"></path></svg>',
    '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M6 3h9l4 4v14H6a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2Z"></path><path d="M14 3v5h5"></path><path d="m9 14 2 2 4-4"></path></svg>',
    '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"></circle><path d="M3 12h18"></path><path d="M12 3c2.5 2.7 3.8 5.7 3.8 9s-1.3 6.3-3.8 9c-2.5-2.7-3.8-5.7-3.8-9S9.5 5.7 12 3Z"></path></svg>',
    '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3 5 6v6c0 4.2 2.9 7.4 7 9 4.1-1.6 7-4.8 7-9V6l-7-3Z"></path><path d="m9 12 2 2 4-4"></path></svg>'
  ];

  var ICON_MONITOR = '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="2.5" y="4" width="19" height="13" rx="2.5"></rect><path d="M8 21h8M12 17v4"></path></svg>';
  var ICON_PHONE = '<svg viewBox="0 0 24 24" width="22" height="22" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><rect x="6.5" y="2.5" width="11" height="19" rx="2.6"></rect><path d="M10.5 18.5h3"></path></svg>';

  var langSelect = document.getElementById('langSelect');
  var themeToggle = document.getElementById('themeToggle');
  var statsGrid = document.getElementById('statsGrid');
  var featureGrid = document.getElementById('featureGrid');
  var variantGrid = document.getElementById('variantGrid');
  var platformGrid = document.getElementById('platformGrid');
  var faqList = document.getElementById('faqList');
  var screenTabs = document.getElementById('screenTabs');
  var galleryImage = document.getElementById('galleryImage');
  var screenCounter = document.getElementById('screenCounter');
  var screenTitle = document.getElementById('screenTitle');
  var screenDesc = document.getElementById('screenDesc');
  var previewChip = document.getElementById('previewChip');

  var state = {
    lang: detectLanguage(),
    theme: document.documentElement.dataset.theme === 'dark' ? 'dark' : 'light',
    screen: 'learn'
  };

  function detectLanguage() {
    try {
      var saved = localStorage.getItem('magic-sudoku-site-lang');
      if (saved && LANGS.indexOf(saved) !== -1) return saved;
    } catch (e) {}
    var candidates = [];
    if (navigator.languages && navigator.languages.length) {
      candidates = Array.prototype.slice.call(navigator.languages);
    } else if (navigator.language) {
      candidates = [navigator.language];
    }
    for (var i = 0; i < candidates.length; i++) {
      var code = String(candidates[i] || '').toLowerCase();
      var mapped = mapLanguage(code);
      if (mapped) return mapped;
    }
    return 'zh-Hans';
  }

  function mapLanguage(lowerCode) {
    if (lowerCode.indexOf('zh') === 0) {
      if (lowerCode.indexOf('hant') !== -1 || lowerCode.indexOf('tw') !== -1 || lowerCode.indexOf('hk') !== -1 || lowerCode.indexOf('mo') !== -1) {
        return 'zh-Hant';
      }
      if (lowerCode.indexOf('hans') !== -1 || lowerCode.indexOf('cn') !== -1 || lowerCode.indexOf('sg') !== -1) {
        return 'zh-Hans';
      }
      return 'zh-Hans';
    }
    if (lowerCode.indexOf('ja') === 0) return 'ja';
    if (lowerCode.indexOf('es') === 0) return 'es';
    if (lowerCode.indexOf('en') === 0) return 'en';
    return null;
  }

  function dict() {
    return I18N[state.lang] || I18N['zh-Hans'];
  }

  function t(key) {
    var d = dict();
    if (d && typeof d[key] === 'string') return d[key];
    var fallback = I18N['zh-Hans'];
    return fallback && typeof fallback[key] === 'string' ? fallback[key] : key;
  }

  function shotPath(screenKey) {
    return 'assets/screens/' + state.lang + '_' + state.theme + '_' + screenKey + '.webp';
  }

  function screenInfo(key) {
    var screens = dict().screens || [];
    for (var i = 0; i < screens.length; i++) {
      if (screens[i].key === key) return screens[i];
    }
    return { key: key, title: 'Magic Sudoku', desc: '' };
  }

  function el(tag, className, text) {
    var node = document.createElement(tag);
    if (className) node.className = className;
    if (typeof text === 'string') node.textContent = text;
    return node;
  }

  function setMeta(name, content) {
    var tag = document.querySelector('meta[name="' + name + '"]');
    if (tag) tag.setAttribute('content', content);
  }

  function applyTranslations() {
    var d = dict();
    document.documentElement.lang = state.lang;
    document.title = d.metaTitle || 'Magic Sudoku';
    setMeta('description', d.metaDesc || '');
    var ogDesc = document.querySelector('meta[property="og:description"]');
    if (ogDesc) ogDesc.setAttribute('content', d.metaDesc || '');

    var nodes = document.querySelectorAll('[data-i18n]');
    for (var i = 0; i < nodes.length; i++) {
      var key = nodes[i].getAttribute('data-i18n');
      if (typeof d[key] === 'string') nodes[i].textContent = d[key];
    }
    langSelect.setAttribute('aria-label', d.a11yLang || '');
    langSelect.value = state.lang;
    updateThemeToggleLabel();
    updatePreviewChip();
  }

  function updateThemeToggleLabel() {
    var next = state.theme === 'dark' ? 'light' : 'dark';
    var label = next === 'dark' ? t('a11yThemeToDark') : t('a11yThemeToLight');
    themeToggle.setAttribute('aria-label', label);
    themeToggle.setAttribute('title', label);
  }

  function updatePreviewChip() {
    var themeLabel = state.theme === 'dark' ? t('themeDark') : t('themeLight');
    previewChip.textContent = LANG_LABEL[state.lang] + ' · ' + themeLabel;
  }

  function renderStats() {
    var stats = dict().stats || [];
    statsGrid.innerHTML = '';
    stats.forEach(function (item) {
      var card = el('div', 'stat-card');
      card.appendChild(el('strong', 'stat-value', item.value));
      card.appendChild(el('span', 'stat-label', item.label));
      statsGrid.appendChild(card);
    });
  }

  function renderFeatures() {
    var features = dict().features || [];
    featureGrid.innerHTML = '';
    features.forEach(function (item, index) {
      var card = el('article', 'feature-card');
      var icon = el('span', 'icon-tile');
      icon.innerHTML = FEATURE_ICONS[index % FEATURE_ICONS.length];
      card.appendChild(icon);
      card.appendChild(el('h3', '', item.title));
      card.appendChild(el('p', '', item.desc));
      featureGrid.appendChild(card);
    });
  }

  function renderVariants() {
    var variants = dict().variants || [];
    variantGrid.innerHTML = '';
    variants.forEach(function (item, index) {
      var card = el('article', 'variant-card');
      card.style.setProperty('--accent', ACCENTS[index % ACCENTS.length]);
      var top = el('div', 'variant-top');
      var num = String(index + 1);
      if (num.length < 2) num = '0' + num;
      top.appendChild(el('span', 'variant-index', num));
      top.appendChild(el('span', 'variant-size', '9×9'));
      card.appendChild(top);
      card.appendChild(el('h3', '', item.name));
      card.appendChild(el('p', '', item.desc));
      variantGrid.appendChild(card);
    });
  }

  function renderPlatforms() {
    var platforms = dict().platforms || [];
    platformGrid.innerHTML = '';
    platforms.forEach(function (item, index) {
      var card = el('article', 'platform-card');
      var isMobile = item.name === 'Android' || item.name === 'iOS';
      var icon = el('span', 'icon-tile platform-icon');
      icon.innerHTML = isMobile ? ICON_PHONE : ICON_MONITOR;
      card.appendChild(icon);
      var num = index + 1;
      card.appendChild(el('span', 'platform-number', '0' + num));
      card.appendChild(el('h3', '', item.name));
      card.appendChild(el('p', '', item.desc));
      platformGrid.appendChild(card);
    });
  }

  function renderFaq() {
    var items = dict().faq || [];
    faqList.innerHTML = '';
    items.forEach(function (item) {
      var details = document.createElement('details');
      details.className = 'faq-item';
      var summary = document.createElement('summary');
      summary.appendChild(el('span', 'faq-question', item.q));
      var marker = el('span', 'faq-marker');
      marker.setAttribute('aria-hidden', 'true');
      summary.appendChild(marker);
      details.appendChild(summary);
      details.appendChild(el('p', 'faq-answer', item.a));
      faqList.appendChild(details);
    });
  }

  function renderScreenTabs() {
    var screens = dict().screens || [];
    screenTabs.innerHTML = '';
    screens.forEach(function (screen, index) {
      var selected = screen.key === state.screen;
      var button = document.createElement('button');
      button.type = 'button';
      button.className = 'screen-tab' + (selected ? ' is-active' : '');
      button.setAttribute('role', 'tab');
      button.setAttribute('aria-selected', selected ? 'true' : 'false');
      button.setAttribute('aria-controls', 'galleryImage');
      button.setAttribute('tabindex', selected ? '0' : '-1');
      button.id = 'screen-tab-' + screen.key;
      button.dataset.screen = screen.key;

      var thumbWrap = el('span', 'tab-thumb');
      var thumb = document.createElement('img');
      thumb.alt = '';
      thumb.width = 390;
      thumb.height = 844;
      thumb.loading = 'lazy';
      thumb.setAttribute('data-shot-thumb', screen.key);
      thumb.src = shotPath(screen.key);
      thumbWrap.appendChild(thumb);

      var copy = el('span', 'tab-copy');
      var num = String(index + 1);
      if (num.length < 2) num = '0' + num;
      copy.appendChild(el('span', 'tab-index', num));
      copy.appendChild(el('span', 'tab-title', screen.title));

      button.appendChild(thumbWrap);
      button.appendChild(copy);
      button.addEventListener('click', function () {
        selectScreen(screen.key, true);
      });
      screenTabs.appendChild(button);
    });
  }

  function selectScreen(screenKey, focusTab) {
    if (SCREEN_KEYS.indexOf(screenKey) === -1) return;
    state.screen = screenKey;
    var index = SCREEN_KEYS.indexOf(screenKey);
    var info = screenInfo(screenKey);
    var num = String(index + 1);
    if (num.length < 2) num = '0' + num;
    screenCounter.textContent = num + ' / 05';
    screenTitle.textContent = info.title || '';
    screenDesc.textContent = info.desc || '';
    galleryImage.src = shotPath(screenKey);
    galleryImage.alt = (info.title || 'Magic Sudoku') + ' — Magic Sudoku';
    var tabs = screenTabs.querySelectorAll('.screen-tab');
    for (var i = 0; i < tabs.length; i++) {
      var active = tabs[i].dataset.screen === screenKey;
      tabs[i].classList.toggle('is-active', active);
      tabs[i].setAttribute('aria-selected', active ? 'true' : 'false');
      tabs[i].setAttribute('tabindex', active ? '0' : '-1');
      if (active && focusTab) {
        try { tabs[i].focus(); } catch (e) {}
      }
    }
  }

  function updateImages() {
    var heroImages = document.querySelectorAll('img[data-shot]');
    for (var i = 0; i < heroImages.length; i++) {
      var key = heroImages[i].getAttribute('data-shot');
      heroImages[i].src = shotPath(key);
      heroImages[i].alt = (screenInfo(key).title || 'Magic Sudoku') + ' — Magic Sudoku';
    }
    var thumbs = document.querySelectorAll('img[data-shot-thumb]');
    for (var j = 0; j < thumbs.length; j++) {
      var thumbKey = thumbs[j].getAttribute('data-shot-thumb');
      thumbs[j].src = shotPath(thumbKey);
    }
    selectScreen(state.screen, false);
  }

  function renderDynamic() {
    renderStats();
    renderFeatures();
    renderVariants();
    renderPlatforms();
    renderFaq();
    renderScreenTabs();
  }

  function applyLanguage(lang) {
    if (LANGS.indexOf(lang) === -1) lang = 'zh-Hans';
    state.lang = lang;
    try { localStorage.setItem('magic-sudoku-site-lang', lang); } catch (e) {}
    applyTranslations();
    renderDynamic();
    updateImages();
    updatePreviewChip();
    if (window.IntersectionObserver) {
      // Newly built lists can be observed if needed; containers animate as blocks.
    }
  }

  function applyTheme(theme) {
    state.theme = theme === 'dark' ? 'dark' : 'light';
    document.documentElement.dataset.theme = state.theme;
    try { localStorage.setItem('magic-sudoku-site-theme', state.theme); } catch (e) {}
    var meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.setAttribute('content', state.theme === 'dark' ? '#0A0E14' : '#F4F6FA');
    updateThemeToggleLabel();
    updatePreviewChip();
    updateImages();
  }

  function initReveal() {
    var items = document.querySelectorAll('.reveal');
    if (!('IntersectionObserver' in window)) {
      for (var i = 0; i < items.length; i++) items[i].classList.add('is-visible');
      return;
    }
    var observer = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (entry.isIntersecting) {
          entry.target.classList.add('is-visible');
          observer.unobserve(entry.target);
        }
      });
    }, { threshold: 0.12, rootMargin: '0px 0px -36px 0px' });
    for (var j = 0; j < items.length; j++) {
      var rect = items[j].getBoundingClientRect();
      if (rect.top < window.innerHeight * 0.92) {
        items[j].classList.add('is-visible');
      } else {
        observer.observe(items[j]);
      }
    }
  }

  function setupHeader() {
    var header = document.querySelector('.site-header');
    function onScroll() {
      if (!header) return;
      header.classList.toggle('is-scrolled', window.scrollY > 10);
    }
    window.addEventListener('scroll', onScroll, { passive: true });
    onScroll();
  }

  function setupTabsKeyboard() {
    screenTabs.addEventListener('keydown', function (event) {
      var key = event.key;
      var dir = 0;
      if (key === 'ArrowRight' || key === 'ArrowDown') dir = 1;
      if (key === 'ArrowLeft' || key === 'ArrowUp') dir = -1;
      if (!dir) return;
      event.preventDefault();
      var index = SCREEN_KEYS.indexOf(state.screen);
      var next = (index + dir + SCREEN_KEYS.length) % SCREEN_KEYS.length;
      selectScreen(SCREEN_KEYS[next], true);
    });
  }

  langSelect.addEventListener('change', function () {
    applyLanguage(langSelect.value);
  });

  themeToggle.addEventListener('click', function () {
    applyTheme(state.theme === 'dark' ? 'light' : 'dark');
  });

  if (window.matchMedia) {
    var media = window.matchMedia('(prefers-color-scheme: dark)');
    var onSchemeChange = function (event) {
      var saved = null;
      try { saved = localStorage.getItem('magic-sudoku-site-theme'); } catch (e) {}
      if (!saved) applyTheme(event.matches ? 'dark' : 'light');
    };
    if (media.addEventListener) media.addEventListener('change', onSchemeChange);
    else if (media.addListener) media.addListener(onSchemeChange);
  }

  setupHeader();
  setupTabsKeyboard();
  applyLanguage(state.lang);
  applyTheme(state.theme);
  initReveal();
})();
