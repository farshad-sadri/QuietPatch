/* ==========================================================================
   QuietPatch Landing Page — Interactive Behavior (Zero Dependencies)
   ========================================================================== */

(function () {
  'use strict';

  /* ------------------------------------------------------------------------
     HERO VIDEO CONFIGURATION
     When your intro video is ready, update ONE of the options below:
       - Local MP4/WebM file:
           type: 'mp4', mp4Src: './assets/demo.mp4', posterSrc: './assets/cover-dark.svg'
       - YouTube video (privacy-enhanced click-to-load, no cookies until click):
           type: 'youtube', youtubeId: 'YOUR_YOUTUBE_ID'
     Leave type as 'placeholder' to keep the interactive terminal preview.
     ------------------------------------------------------------------------ */
  const VIDEO_CONFIG = {
    type: 'placeholder',
    mp4Src: '',
    posterSrc: './assets/cover-dark.svg',
    youtubeId: ''
  };

  const I18N = window.QUIETPATCH_I18N || { LANGUAGES: [], TRANSLATIONS: {} };
  const LANGUAGES = I18N.LANGUAGES;
  const TRANSLATIONS = I18N.TRANSLATIONS;
  const REDUCED_MOTION = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const REPO = 'farshad-sadri/QuietPatch';

  let currentLang = 'en';
  let previewTimers = [];
  let latestTag = 'v1.1.0';

  function t(key) {
    const dict = TRANSLATIONS[currentLang] || TRANSLATIONS.en || {};
    return dict[key] || (TRANSLATIONS.en && TRANSLATIONS.en[key]) || key;
  }

  function announce(message) {
    const region = document.getElementById('sr-announcer');
    if (!region) return;
    region.textContent = '';
    setTimeout(function () {
      region.textContent = message;
    }, 30);
  }

  /* ------------------------------------------------------------------------
     SVG Helper (safe DOM creation, no innerHTML with dynamic data)
     ------------------------------------------------------------------------ */
  function createGlobeIcon() {
    const ns = 'http://www.w3.org/2000/svg';
    const svg = document.createElementNS(ns, 'svg');
    svg.setAttribute('viewBox', '0 0 24 24');
    svg.setAttribute('fill', 'none');
    svg.setAttribute('stroke', 'currentColor');
    svg.setAttribute('stroke-width', '2');
    svg.setAttribute('stroke-linecap', 'round');
    svg.setAttribute('stroke-linejoin', 'round');
    svg.setAttribute('aria-hidden', 'true');

    const circle = document.createElementNS(ns, 'circle');
    circle.setAttribute('cx', '12');
    circle.setAttribute('cy', '12');
    circle.setAttribute('r', '10');
    svg.appendChild(circle);

    const line = document.createElementNS(ns, 'path');
    line.setAttribute('d', 'M2 12h20');
    svg.appendChild(line);

    const meridian = document.createElementNS(ns, 'path');
    meridian.setAttribute('d', 'M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z');
    svg.appendChild(meridian);

    return svg;
  }

  /* ------------------------------------------------------------------------
     Language Switcher (shows ONLY non-current language(s), never current)
     ------------------------------------------------------------------------ */
  function renderLangSwitcher(containerId) {
    const container = document.getElementById(containerId);
    if (!container) return;
    container.textContent = '';

    const others = LANGUAGES.filter(function (lang) {
      return lang.code !== currentLang;
    });
    if (others.length === 0) return;

    if (others.length === 1) {
      const target = others[0];
      const btn = document.createElement('button');
      btn.type = 'button';
      btn.className = 'lang-btn';
      btn.setAttribute('data-lang-target', target.code);
      btn.setAttribute('lang', target.code);
      btn.setAttribute('aria-label', t('nav_lang_aria') + ': ' + target.label);
      btn.appendChild(createGlobeIcon());

      const label = document.createElement('span');
      label.textContent = target.label;
      btn.appendChild(label);

      btn.addEventListener('click', function () {
        setLanguage(target.code, true);
      });
      container.appendChild(btn);
      return;
    }

    // Automatically turns into an accessible dropdown when 3+ languages are registered
    const trigger = document.createElement('button');
    trigger.type = 'button';
    trigger.className = 'lang-btn';
    trigger.setAttribute('aria-haspopup', 'menu');
    trigger.setAttribute('aria-expanded', 'false');
    trigger.setAttribute('aria-label', t('nav_lang_aria'));
    trigger.appendChild(createGlobeIcon());

    const menu = document.createElement('div');
    menu.className = 'lang-menu';
    menu.setAttribute('role', 'menu');
    menu.hidden = true;

    others.forEach(function (target) {
      const item = document.createElement('button');
      item.type = 'button';
      item.setAttribute('role', 'menuitem');
      item.setAttribute('lang', target.code);
      item.textContent = target.label;
      item.addEventListener('click', function () {
        menu.hidden = true;
        trigger.setAttribute('aria-expanded', 'false');
        setLanguage(target.code, true);
      });
      menu.appendChild(item);
    });

    trigger.addEventListener('click', function (e) {
      e.stopPropagation();
      const willOpen = menu.hidden;
      menu.hidden = !willOpen;
      trigger.setAttribute('aria-expanded', willOpen ? 'true' : 'false');
    });

    document.addEventListener('click', function () {
      if (!menu.hidden) {
        menu.hidden = true;
        trigger.setAttribute('aria-expanded', 'false');
      }
    });

    container.appendChild(trigger);
    container.appendChild(menu);
  }

  function applyVersionText() {
    const eyebrow = document.getElementById('hero-eyebrow-text');
    if (eyebrow) {
      eyebrow.textContent = t('hero_eyebrow').replace('v1.1.0', latestTag);
    }
    const status = document.getElementById('dl-win-status');
    if (status) {
      status.textContent = t('dl_win_status').replace('v1.1.0', latestTag);
    }
    const shaCmd = document.getElementById('cmd-sha');
    if (shaCmd) {
      shaCmd.textContent =
        'Get-FileHash .\\QuietPatch-' + latestTag + '.zip -Algorithm SHA256\n' +
        'Get-FileHash .\\*.ps1, .\\*.cmd -Algorithm SHA256\n' +
        'Get-Content .\\SHA256SUMS.txt';
    }
    const slsaCmd = document.getElementById('cmd-slsa');
    if (slsaCmd) {
      slsaCmd.textContent = 'gh attestation verify QuietPatch-' + latestTag + '.zip --repo ' + REPO;
    }
  }

  function setLanguage(langCode, persist) {
    const exists = LANGUAGES.find(function (l) {
      return l.code === langCode;
    });
    const next = exists ? exists : LANGUAGES[0];
    if (!next) return;

    currentLang = next.code;
    document.documentElement.lang = next.code;
    document.documentElement.dir = next.dir;

    document.title = t('meta_title');
    const metaDesc = document.querySelector('meta[name="description"]');
    if (metaDesc) metaDesc.setAttribute('content', t('meta_desc'));

    document.querySelectorAll('[data-i18n]').forEach(function (el) {
      const key = el.getAttribute('data-i18n');
      if (key) el.textContent = t(key);
    });

    document.querySelectorAll('[data-i18n-aria]').forEach(function (el) {
      const key = el.getAttribute('data-i18n-aria');
      if (key) el.setAttribute('aria-label', t(key));
    });

    renderLangSwitcher('lang-switcher');
    renderLangSwitcher('mobile-lang-switcher');
    applyVersionText();

    if (persist) {
      try {
        localStorage.setItem('qp-lang', next.code);
      } catch (e) {
        // Ignore storage errors
      }
      try {
        const url = new URL(window.location.href);
        if (next.code === 'en') {
          url.searchParams.delete('lang');
        } else {
          url.searchParams.set('lang', next.code);
        }
        window.history.replaceState({}, '', url.toString());
      } catch (e) {
        // Ignore history errors on file://
      }
    }
  }

  function detectInitialLanguage() {
    try {
      const params = new URLSearchParams(window.location.search);
      const urlLang = params.get('lang');
      if (urlLang && TRANSLATIONS[urlLang]) return urlLang;
      const saved = localStorage.getItem('qp-lang');
      if (saved && TRANSLATIONS[saved]) return saved;
    } catch (e) {
      // Ignore storage errors
    }
    return 'en';
  }

  /* ------------------------------------------------------------------------
     Theme Toggle (defaults to signature warm cream light theme)
     ------------------------------------------------------------------------ */
  function setupThemeToggle() {
    const btn = document.getElementById('theme-toggle');
    if (!btn) return;

    function syncThemeMeta(theme) {
      document.documentElement.setAttribute('data-theme', theme);
      btn.setAttribute('aria-pressed', theme === 'dark' ? 'true' : 'false');
      const themeMeta = document.querySelector('meta[name="theme-color"]');
      if (themeMeta) {
        themeMeta.setAttribute('content', theme === 'dark' ? '#1e1e1d' : '#f8f5ee');
      }
    }

    let initial = 'light';
    try {
      const saved = localStorage.getItem('qp-theme');
      if (saved === 'dark' || saved === 'light') {
        initial = saved;
      }
    } catch (e) {
      // Ignore storage errors
    }
    syncThemeMeta(initial);

    btn.addEventListener('click', function () {
      const current = document.documentElement.getAttribute('data-theme') || 'light';
      const next = current === 'dark' ? 'light' : 'dark';
      syncThemeMeta(next);
      try {
        localStorage.setItem('qp-theme', next);
      } catch (e) {
        // Ignore storage errors
      }
    });
  }

  /* ------------------------------------------------------------------------
     Hero Video Slot (MP4 / Privacy-Enhanced YouTube / Interactive Preview)
     ------------------------------------------------------------------------ */
  function clearPreviewTimers() {
    previewTimers.forEach(function (id) {
      clearTimeout(id);
    });
    previewTimers = [];
  }

  function runPreviewAnimation() {
    const overlay = document.getElementById('video-overlay');
    const rows = Array.prototype.slice.call(document.querySelectorAll('[data-preview-row]'));
    if (!rows.length) return;

    clearPreviewTimers();
    if (overlay) overlay.classList.add('is-hidden');

    const doneKeys = [
      'video_row_1_done',
      'video_row_2_done',
      'video_row_3_done',
      'video_row_4_done',
      'video_row_5_done'
    ];

    if (REDUCED_MOTION) {
      rows.forEach(function (row, idx) {
        row.classList.remove('is-running');
        row.classList.add('is-done');
        const icon = row.querySelector('.preview-row__icon');
        const status = row.querySelector('.preview-row__status');
        if (icon) icon.textContent = '✓';
        if (status) status.textContent = t(doneKeys[idx]);
      });
      return;
    }

    rows.forEach(function (row) {
      row.classList.remove('is-running', 'is-done');
      const icon = row.querySelector('.preview-row__icon');
      const status = row.querySelector('.preview-row__status');
      if (icon) icon.textContent = '•';
      if (status) status.textContent = t('video_status_ready');
    });

    rows.forEach(function (row, idx) {
      const startDelay = 250 + idx * 780;
      const doneDelay = startDelay + 520;

      previewTimers.push(
        setTimeout(function () {
          row.classList.add('is-running');
          const icon = row.querySelector('.preview-row__icon');
          const status = row.querySelector('.preview-row__status');
          if (icon) icon.textContent = '›';
          if (status) status.textContent = t('video_status_running');
        }, startDelay)
      );

      previewTimers.push(
        setTimeout(function () {
          row.classList.remove('is-running');
          row.classList.add('is-done');
          const icon = row.querySelector('.preview-row__icon');
          const status = row.querySelector('.preview-row__status');
          if (icon) icon.textContent = '✓';
          if (status) status.textContent = t(doneKeys[idx]);
        }, doneDelay)
      );
    });
  }

  function setupVideoSlot() {
    const slot = document.getElementById('hero-video-slot');
    const footer = document.getElementById('video-card-footer');
    if (!slot) return;

    // 1. Local MP4 / WebM video mode
    if (VIDEO_CONFIG.type === 'mp4' && VIDEO_CONFIG.mp4Src) {
      slot.textContent = '';
      const video = document.createElement('video');
      video.src = VIDEO_CONFIG.mp4Src;
      video.controls = true;
      video.playsInline = true;
      video.preload = 'metadata';
      if (VIDEO_CONFIG.posterSrc) video.poster = VIDEO_CONFIG.posterSrc;
      slot.appendChild(video);
      if (footer) {
        const replay = document.getElementById('preview-replay-btn');
        if (replay) replay.hidden = true;
      }
      return;
    }

    // 2. YouTube click-to-load privacy-enhanced mode
    if (VIDEO_CONFIG.type === 'youtube' && VIDEO_CONFIG.youtubeId) {
      const playBtn = document.getElementById('preview-play-btn');
      const replay = document.getElementById('preview-replay-btn');
      if (replay) replay.hidden = true;
      if (playBtn) {
        playBtn.addEventListener('click', function () {
          slot.textContent = '';
          const iframe = document.createElement('iframe');
          iframe.src = 'https://www.youtube-nocookie.com/embed/' + encodeURIComponent(VIDEO_CONFIG.youtubeId) + '?autoplay=1&rel=0';
          iframe.title = 'QuietPatch introduction video';
          iframe.allow = 'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture';
          iframe.allowFullscreen = true;
          slot.appendChild(iframe);
        });
      }
      return;
    }

    // 3. Default interactive terminal walkthrough preview
    const playBtn = document.getElementById('preview-play-btn');
    const replayBtn = document.getElementById('preview-replay-btn');
    if (playBtn) playBtn.addEventListener('click', runPreviewAnimation);
    if (replayBtn) replayBtn.addEventListener('click', runPreviewAnimation);
  }

  /* ------------------------------------------------------------------------
     Copy-to-Clipboard Buttons
     ------------------------------------------------------------------------ */
  function fallbackCopy(text) {
    const area = document.createElement('textarea');
    area.value = text;
    area.setAttribute('readonly', '');
    area.style.position = 'fixed';
    area.style.opacity = '0';
    document.body.appendChild(area);
    area.select();
    let ok = false;
    try {
      ok = document.execCommand('copy');
    } catch (e) {
      ok = false;
    }
    document.body.removeChild(area);
    return ok;
  }

  function setupCopyButtons() {
    document.querySelectorAll('.copy-btn').forEach(function (btn) {
      btn.addEventListener('click', function () {
        let text = btn.getAttribute('data-copy') || '';
        const targetId = btn.getAttribute('data-copy-target');
        if (!text && targetId) {
          const target = document.getElementById(targetId);
          if (target) text = target.textContent.trim();
        }
        if (!text) return;

        function markCopied() {
          const span = btn.querySelector('span');
          const orig = t('copy_label');
          btn.classList.add('is-copied');
          if (span) span.textContent = t('copy_done');
          announce(t('copy_done'));
          setTimeout(function () {
            btn.classList.remove('is-copied');
            if (span) span.textContent = orig;
          }, 1800);
        }

        if (navigator.clipboard && navigator.clipboard.writeText) {
          navigator.clipboard.writeText(text).then(markCopied).catch(function () {
            if (fallbackCopy(text)) markCopied();
          });
        } else if (fallbackCopy(text)) {
          markCopied();
        }
      });
    });
  }

  /* ------------------------------------------------------------------------
     Security Verification Tabs (Keyboard + RTL-aware)
     ------------------------------------------------------------------------ */
  function setupVerifyTabs() {
    const tabs = Array.prototype.slice.call(document.querySelectorAll('.verify-tab'));
    const panels = Array.prototype.slice.call(document.querySelectorAll('.verify-panel'));
    if (!tabs.length) return;

    function activateTab(tab, moveFocus) {
      tabs.forEach(function (item) {
        const selected = item === tab;
        item.setAttribute('aria-selected', selected ? 'true' : 'false');
        item.setAttribute('tabindex', selected ? '0' : '-1');
      });
      const panelId = tab.getAttribute('aria-controls');
      panels.forEach(function (panel) {
        panel.hidden = panel.id !== panelId;
      });
      if (moveFocus) tab.focus();
    }

    tabs.forEach(function (tab, index) {
      tab.addEventListener('click', function () {
        activateTab(tab, false);
      });
      tab.addEventListener('keydown', function (e) {
        const isRtl = document.documentElement.dir === 'rtl';
        let nextIndex = -1;
        if (e.key === 'ArrowRight') nextIndex = isRtl ? index - 1 : index + 1;
        if (e.key === 'ArrowLeft') nextIndex = isRtl ? index + 1 : index - 1;
        if (e.key === 'Home') nextIndex = 0;
        if (e.key === 'End') nextIndex = tabs.length - 1;

        if (nextIndex !== -1) {
          e.preventDefault();
          const wrapped = (nextIndex + tabs.length) % tabs.length;
          activateTab(tabs[wrapped], true);
        }
      });
    });
  }

  /* ------------------------------------------------------------------------
     Mobile Navigation Drawer
     ------------------------------------------------------------------------ */
  function setupMobileNav() {
    const toggle = document.getElementById('mobile-menu-btn');
    const drawer = document.getElementById('mobile-nav');
    if (!toggle || !drawer) return;

    function setOpen(open) {
      drawer.hidden = !open;
      toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
    }

    toggle.addEventListener('click', function () {
      setOpen(drawer.hidden);
    });

    drawer.querySelectorAll('a').forEach(function (link) {
      link.addEventListener('click', function () {
        setOpen(false);
      });
    });

    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && !drawer.hidden) {
        setOpen(false);
        toggle.focus();
      }
    });

    window.addEventListener('resize', function () {
      if (window.innerWidth >= 1024 && !drawer.hidden) {
        setOpen(false);
      }
    });
  }

  /* ------------------------------------------------------------------------
     Active Navigation Highlight & Subtle Scroll Reveal
     ------------------------------------------------------------------------ */
  function setupScrollEffects() {
    const revealEls = Array.prototype.slice.call(document.querySelectorAll('.reveal'));
    if (!REDUCED_MOTION && 'IntersectionObserver' in window) {
      document.documentElement.classList.add('js-reveal');
      const revealObserver = new IntersectionObserver(
        function (entries, observer) {
          entries.forEach(function (entry) {
            if (entry.isIntersecting) {
              entry.target.classList.add('is-visible');
              observer.unobserve(entry.target);
            }
          });
        },
        { threshold: 0.12, rootMargin: '0px 0px -30px 0px' }
      );
      revealEls.forEach(function (el) {
        revealObserver.observe(el);
      });
    } else {
      revealEls.forEach(function (el) {
        el.classList.add('is-visible');
      });
    }

    // Active section highlight in desktop navbar
    const navLinks = Array.prototype.slice.call(document.querySelectorAll('.nav-links a[href^="#"]'));
    const sections = navLinks
      .map(function (link) {
        return document.querySelector(link.getAttribute('href'));
      })
      .filter(Boolean);

    if ('IntersectionObserver' in window && sections.length) {
      const sectionObserver = new IntersectionObserver(
        function (entries) {
          entries.forEach(function (entry) {
            if (!entry.isIntersecting) return;
            const id = '#' + entry.target.id;
            navLinks.forEach(function (link) {
              link.classList.toggle('is-active', link.getAttribute('href') === id);
            });
          });
        },
        { rootMargin: '-32% 0px -58% 0px' }
      );
      sections.forEach(function (sec) {
        sectionObserver.observe(sec);
      });
    }
  }

  /* ------------------------------------------------------------------------
     Graceful Latest Release Enhancer (non-blocking GitHub API lookup)
     ------------------------------------------------------------------------ */
  function enhanceLatestRelease() {
    if (!window.fetch || window.location.protocol === 'file:') return;

    fetch('https://api.github.com/repos/' + REPO + '/releases/latest', {
      headers: { Accept: 'application/vnd.github+json' }
    })
      .then(function (res) {
        if (!res.ok) return null;
        return res.json();
      })
      .then(function (data) {
        if (!data || !data.tag_name) return;
        latestTag = data.tag_name;
        applyVersionText();

        const assets = Array.isArray(data.assets) ? data.assets : [];
        const zipAsset = assets.find(function (a) {
          return a && typeof a.name === 'string' && a.name.toLowerCase().endsWith('.zip');
        });
        const sumsAsset = assets.find(function (a) {
          return a && typeof a.name === 'string' && a.name.toUpperCase() === 'SHA256SUMS.TXT';
        });

        const releaseBtn = document.getElementById('dl-release-btn');
        if (releaseBtn && zipAsset && typeof zipAsset.browser_download_url === 'string') {
          releaseBtn.href = zipAsset.browser_download_url;
        }
        const sumsBtn = document.getElementById('dl-sums-btn');
        if (sumsBtn && sumsAsset && typeof sumsAsset.browser_download_url === 'string') {
          sumsBtn.href = sumsAsset.browser_download_url;
        }
      })
      .catch(function () {
        // Offline or rate-limited: keep static v1.1.0 & /releases/latest links
      });
  }

  /* ------------------------------------------------------------------------
     Init
     ------------------------------------------------------------------------ */
  function init() {
    currentLang = detectInitialLanguage();
    setLanguage(currentLang, false);
    setupThemeToggle();
    setupVideoSlot();
    setupCopyButtons();
    setupVerifyTabs();
    setupMobileNav();
    setupScrollEffects();
    enhanceLatestRelease();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
