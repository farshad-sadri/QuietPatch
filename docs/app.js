/* ==========================================================================
   QuietPatch Landing Page — Interactive Behavior (Zero Dependencies)
   ========================================================================== */

(function () {
  'use strict';

  /* ------------------------------------------------------------------------
     HERO VIDEO CONFIGURATION
     When your intro video is ready, update ONE of the options below:
       - Local MP4/WebM file (autoplays muted & looped with controls):
           type: 'mp4', mp4Src: './assets/demo.mp4', posterSrc: './assets/cover-dark.svg'
       - YouTube video (privacy-enhanced click-to-load, no cookies until click):
           type: 'youtube', youtubeId: 'YOUR_YOUTUBE_ID'
     Leave type as 'placeholder' for the autoplay interactive terminal preview.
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
  const THEME_MODES = ['system', 'light', 'dark'];

  let currentLang = 'en';
  let currentThemeMode = 'system';
  let latestTag = 'v1.2.0';
  let latestZipName = 'QuietPatch-Windows-Universal-' + latestTag + '.zip';

  let previewTimers = [];
  let previewVisible = true;
  let previewRunning = false;
  let previewStartedOnce = false;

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
     Safe SVG Helper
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
     Language Switcher (shows ONLY non-current language + smooth transition)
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
        switchLanguageWithTransition(target.code);
      });
      container.appendChild(btn);
      return;
    }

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
        switchLanguageWithTransition(target.code);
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

  function applyVerificationCommands() {
    const shaCmd = document.getElementById('cmd-sha');
    if (shaCmd) {
      shaCmd.textContent =
        'Get-FileHash .\\' + latestZipName + ' -Algorithm SHA256\n' +
        'Get-FileHash .\\*.ps1, .\\*.cmd -Algorithm SHA256\n' +
        'Get-Content .\\SHA256SUMS.txt';
    }
    const slsaCmd = document.getElementById('cmd-slsa');
    if (slsaCmd) {
      slsaCmd.textContent = 'gh attestation verify ' + latestZipName + ' --repo ' + REPO;
    }
  }

  function updateThemeButtonLabels() {
    const btn = document.getElementById('theme-toggle');
    if (!btn) return;
    const labelKey =
      currentThemeMode === 'dark'
        ? 'theme_mode_dark'
        : currentThemeMode === 'light'
          ? 'theme_mode_light'
          : 'theme_mode_system';
    const label = t(labelKey);
    btn.setAttribute('aria-label', label);
    btn.setAttribute('title', label);
  }

  function applyLanguage(langCode, persist) {
    const exists = LANGUAGES.find(function (l) {
      return l.code === langCode;
    });
    const next = exists || LANGUAGES[0];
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
    updateThemeButtonLabels();
    applyVerificationCommands();
    updateScrollProgress();
    requestAnimationFrame(positionOsIndicator);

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

  function switchLanguageWithTransition(targetCode) {
    if (targetCode === currentLang) return;

    if (REDUCED_MOTION) {
      applyLanguage(targetCode, true);
      return;
    }

    // Modern View Transition API for smooth crossfade + blur
    if (typeof document.startViewTransition === 'function') {
      document.startViewTransition(function () {
        applyLanguage(targetCode, true);
      });
      return;
    }

    // Graceful CSS blur/fade fallback
    const root = document.documentElement;
    root.classList.add('is-lang-transitioning');
    setTimeout(function () {
      applyLanguage(targetCode, true);
      requestAnimationFrame(function () {
        root.classList.remove('is-lang-transitioning');
      });
    }, 170);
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
     3-State Theme Toggle: System (default) -> Light -> Dark -> System
     ------------------------------------------------------------------------ */
  function setupThemeToggle() {
    const btn = document.getElementById('theme-toggle');
    const media = window.matchMedia ? window.matchMedia('(prefers-color-scheme: dark)') : null;

    function resolveTheme(mode) {
      if (mode === 'system') {
        return media && media.matches ? 'dark' : 'light';
      }
      return mode;
    }

    function applyThemeMode(mode, persist) {
      currentThemeMode = THEME_MODES.indexOf(mode) !== -1 ? mode : 'system';
      const resolved = resolveTheme(currentThemeMode);

      document.documentElement.setAttribute('data-theme-mode', currentThemeMode);
      document.documentElement.setAttribute('data-theme', resolved);

      const themeMeta = document.querySelector('meta[name="theme-color"]');
      if (themeMeta) {
        themeMeta.setAttribute('content', resolved === 'dark' ? '#1e1e1d' : '#f8f5ee');
      }

      updateThemeButtonLabels();

      if (persist) {
        try {
          localStorage.setItem('qp-theme', currentThemeMode);
        } catch (e) {
          // Ignore storage errors
        }
      }
    }

    let initial = 'system';
    try {
      const saved = localStorage.getItem('qp-theme');
      if (saved === 'light' || saved === 'dark' || saved === 'system') {
        initial = saved;
      }
    } catch (e) {
      // Ignore storage errors
    }
    applyThemeMode(initial, false);

    if (media) {
      const onSystemChange = function () {
        if (currentThemeMode === 'system') {
          applyThemeMode('system', false);
        }
      };
      if (typeof media.addEventListener === 'function') {
        media.addEventListener('change', onSystemChange);
      } else if (typeof media.addListener === 'function') {
        media.addListener(onSystemChange);
      }
    }

    if (!btn) return;
    btn.addEventListener('click', function () {
      const idx = THEME_MODES.indexOf(currentThemeMode);
      const next = THEME_MODES[(idx + 1) % THEME_MODES.length];
      applyThemeMode(next, true);
      announce(t(next === 'dark' ? 'theme_mode_dark' : next === 'light' ? 'theme_mode_light' : 'theme_mode_system'));
    });
  }

  /* ------------------------------------------------------------------------
     Hero Video Slot (Autoplay Looping Preview / MP4 / Click-to-Load YouTube)
     ------------------------------------------------------------------------ */
  function clearPreviewTimers() {
    previewTimers.forEach(function (id) {
      clearTimeout(id);
    });
    previewTimers = [];
    previewRunning = false;
  }

  function setCompletedPreviewState() {
    const typed = document.getElementById('preview-typed-cmd');
    const meter = document.getElementById('preview-meter-fill');
    const summary = document.getElementById('preview-summary');
    const rows = Array.prototype.slice.call(document.querySelectorAll('[data-preview-row]'));
    const doneKeys = [
      'video_row_1_done',
      'video_row_2_done',
      'video_row_3_done',
      'video_row_4_done',
      'video_row_5_done'
    ];

    if (typed) typed.textContent = 'qpatch';
    if (meter) meter.style.transform = 'scaleX(1)';
    if (summary) summary.classList.remove('is-pending');

    rows.forEach(function (row, idx) {
      row.classList.remove('is-running');
      row.classList.add('is-done');
      const icon = row.querySelector('.preview-row__icon');
      const status = row.querySelector('.preview-row__status');
      if (icon) icon.textContent = '✓';
      if (status) status.textContent = t(doneKeys[idx]);
    });
  }

  function runPreviewCycle() {
    const typed = document.getElementById('preview-typed-cmd');
    const meter = document.getElementById('preview-meter-fill');
    const summary = document.getElementById('preview-summary');
    const rows = Array.prototype.slice.call(document.querySelectorAll('[data-preview-row]'));
    if (!rows.length) return;

    clearPreviewTimers();

    if (REDUCED_MOTION) {
      setCompletedPreviewState();
      return;
    }

    previewRunning = true;
    const cmdText = 'qpatch';
    const doneKeys = [
      'video_row_1_done',
      'video_row_2_done',
      'video_row_3_done',
      'video_row_4_done',
      'video_row_5_done'
    ];

    // Reset stage
    if (typed) typed.textContent = '';
    if (meter) meter.style.transform = 'scaleX(0)';
    if (summary) summary.classList.add('is-pending');

    rows.forEach(function (row) {
      row.classList.remove('is-running', 'is-done');
      const icon = row.querySelector('.preview-row__icon');
      const status = row.querySelector('.preview-row__status');
      if (icon) icon.textContent = '•';
      if (status) status.textContent = t('video_status_ready');
    });

    // Type "qpatch"
    for (let i = 1; i <= cmdText.length; i += 1) {
      (function (len) {
        previewTimers.push(
          setTimeout(function () {
            if (typed) typed.textContent = cmdText.slice(0, len);
          }, 120 + len * 95)
        );
      })(i);
    }

    // Step through each update row
    const baseDelay = 120 + cmdText.length * 95 + 280;
    rows.forEach(function (row, idx) {
      const startDelay = baseDelay + idx * 760;
      const doneDelay = startDelay + 500;

      previewTimers.push(
        setTimeout(function () {
          row.classList.add('is-running');
          const icon = row.querySelector('.preview-row__icon');
          const status = row.querySelector('.preview-row__status');
          if (icon) icon.textContent = '›';
          if (status) status.textContent = t('video_status_running');
          if (meter) {
            meter.style.transform = 'scaleX(' + ((idx + 0.5) / rows.length).toFixed(3) + ')';
          }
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
          if (meter) {
            meter.style.transform = 'scaleX(' + ((idx + 1) / rows.length).toFixed(3) + ')';
          }
          if (idx === rows.length - 1 && summary) {
            summary.classList.remove('is-pending');
          }
        }, doneDelay)
      );
    });

    // Schedule gentle loop after holding the completed state
    const totalDuration = baseDelay + rows.length * 760 + 3600;
    previewTimers.push(
      setTimeout(function () {
        previewRunning = false;
        if (!document.hidden && previewVisible) {
          runPreviewCycle();
        }
      }, totalDuration)
    );
  }

  function setupVideoSlot() {
    const slot = document.getElementById('hero-video-slot');
    if (!slot) return;

    // 1. Local MP4 / WebM mode (autoplay muted loop)
    if (VIDEO_CONFIG.type === 'mp4' && VIDEO_CONFIG.mp4Src) {
      slot.textContent = '';
      slot.classList.add('video-slot--media');
      const video = document.createElement('video');
      video.src = VIDEO_CONFIG.mp4Src;
      video.controls = true;
      video.autoplay = true;
      video.muted = true;
      video.loop = true;
      video.playsInline = true;
      video.preload = 'metadata';
      if (VIDEO_CONFIG.posterSrc) video.poster = VIDEO_CONFIG.posterSrc;
      slot.appendChild(video);
      return;
    }

    // 2. YouTube privacy-enhanced autoplay/embed mode when configured
    if (VIDEO_CONFIG.type === 'youtube' && VIDEO_CONFIG.youtubeId) {
      slot.textContent = '';
      slot.classList.add('video-slot--media');
      const iframe = document.createElement('iframe');
      iframe.src = 'https://www.youtube-nocookie.com/embed/' + encodeURIComponent(VIDEO_CONFIG.youtubeId) + '?rel=0';
      iframe.title = 'QuietPatch introduction video';
      iframe.allow = 'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture';
      iframe.allowFullscreen = true;
      slot.appendChild(iframe);
      return;
    }

    // 3. Default clean autoplay looping interactive terminal preview
    if ('IntersectionObserver' in window) {
      const observer = new IntersectionObserver(
        function (entries) {
          entries.forEach(function (entry) {
            previewVisible = entry.isIntersecting;
            if (previewVisible && !document.hidden) {
              if (!previewStartedOnce || !previewRunning) {
                previewStartedOnce = true;
                runPreviewCycle();
              }
            } else if (!previewVisible) {
              clearPreviewTimers();
            }
          });
        },
        { threshold: 0.25 }
      );
      observer.observe(slot);
    } else {
      previewStartedOnce = true;
      runPreviewCycle();
    }

    document.addEventListener('visibilitychange', function () {
      if (document.hidden) {
        clearPreviewTimers();
      } else if (previewVisible && !previewRunning) {
        runPreviewCycle();
      }
    });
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
          btn.classList.add('is-copied');
          if (span) span.textContent = t('copy_done');
          announce(t('copy_done'));
          setTimeout(function () {
            btn.classList.remove('is-copied');
            if (span) span.textContent = t('copy_label');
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
     Accessible Tablists + Animated OS Tab Sliding Indicator
     ------------------------------------------------------------------------ */
  function positionOsIndicator() {
    const tablist = document.getElementById('os-tabs');
    const indicator = document.getElementById('os-tabs-indicator');
    if (!tablist || !indicator) return;
    const active = tablist.querySelector('[role="tab"][aria-selected="true"]');
    if (!active) return;

    const listRect = tablist.getBoundingClientRect();
    const tabRect = active.getBoundingClientRect();
    if (!listRect.width || !tabRect.width) return;

    const offsetLeft = tabRect.left - listRect.left - tablist.clientLeft;
    indicator.style.width = tabRect.width.toFixed(1) + 'px';
    indicator.style.transform = 'translateX(' + offsetLeft.toFixed(1) + 'px)';
  }

  function setupTablists() {
    document.querySelectorAll('[data-tablist]').forEach(function (tablist) {
      const tabs = Array.prototype.slice.call(tablist.querySelectorAll('[role="tab"]'));
      if (!tabs.length) return;
      const isOs = tablist.getAttribute('data-tablist') === 'os';

      const panels = tabs
        .map(function (tab) {
          return document.getElementById(tab.getAttribute('aria-controls'));
        })
        .filter(Boolean);

      function activate(tab, moveFocus) {
        tabs.forEach(function (item) {
          const selected = item === tab;
          item.setAttribute('aria-selected', selected ? 'true' : 'false');
          item.setAttribute('tabindex', selected ? '0' : '-1');
        });
        const panelId = tab.getAttribute('aria-controls');
        panels.forEach(function (panel) {
          const isMatch = panel.id === panelId;
          panel.hidden = !isMatch;
          if (isOs && isMatch && !REDUCED_MOTION) {
            panel.classList.remove('is-entering');
            void panel.offsetWidth;
            panel.classList.add('is-entering');
          }
        });
        if (isOs) {
          positionOsIndicator();
        }
        if (moveFocus) tab.focus();
      }

      tabs.forEach(function (tab, index) {
        tab.addEventListener('click', function () {
          activate(tab, false);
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
            activate(tabs[wrapped], true);
          }
        });
      });
    });

    positionOsIndicator();
    window.addEventListener('resize', positionOsIndicator, { passive: true });
    if (document.fonts && document.fonts.ready) {
      document.fonts.ready.then(positionOsIndicator).catch(function () {
        // Ignore font promise rejection
      });
    }
  }

  /* ------------------------------------------------------------------------
     Full-Screen Mobile Navigation Overlay
     ------------------------------------------------------------------------ */
  function setupMobileNav() {
    const toggle = document.getElementById('mobile-menu-btn');
    const closeBtn = document.getElementById('mobile-close-btn');
    const drawer = document.getElementById('mobile-nav');
    if (!toggle || !drawer) return;

    function setOpen(open, returnFocus) {
      drawer.hidden = !open;
      toggle.setAttribute('aria-expanded', open ? 'true' : 'false');
      document.body.classList.toggle('is-menu-open', open);
      if (open && closeBtn) {
        closeBtn.focus();
      } else if (!open && returnFocus) {
        toggle.focus();
      }
    }

    toggle.addEventListener('click', function () {
      setOpen(drawer.hidden, false);
    });

    if (closeBtn) {
      closeBtn.addEventListener('click', function () {
        setOpen(false, true);
      });
    }

    drawer.querySelectorAll('a').forEach(function (link) {
      link.addEventListener('click', function () {
        setOpen(false, false);
      });
    });

    document.addEventListener('keydown', function (e) {
      if (e.key === 'Escape' && !drawer.hidden) {
        setOpen(false, true);
      }
    });

    window.addEventListener('resize', function () {
      if (window.innerWidth >= 1024 && !drawer.hidden) {
        setOpen(false, false);
      }
    });
  }

  /* ------------------------------------------------------------------------
     Magic UI Interactions: Scroll Progress, Spotlight & BlurFade
     ------------------------------------------------------------------------ */
  let scrollTicking = false;

  function updateNavbarState() {
    const navbar = document.querySelector('.navbar');
    if (!navbar) return;
    navbar.classList.toggle('is-scrolled', window.scrollY > 12);
  }

  function updateScrollProgress() {
    updateNavbarState();
    const bar = document.getElementById('scroll-progress');
    if (!bar) return;
    const max = Math.max(1, document.documentElement.scrollHeight - window.innerHeight);
    const ratio = Math.min(1, Math.max(0, window.scrollY / max));
    bar.style.setProperty('--scroll-progress', ratio.toFixed(4));
  }

  function setupScrollProgress() {
    updateScrollProgress();
    window.addEventListener(
      'scroll',
      function () {
        if (!scrollTicking) {
          scrollTicking = true;
          requestAnimationFrame(function () {
            updateScrollProgress();
            scrollTicking = false;
          });
        }
      },
      { passive: true }
    );
    window.addEventListener('resize', updateScrollProgress, { passive: true });
  }

  function setupMagicSpotlight() {
    if (REDUCED_MOTION) return;
    document.querySelectorAll('.magic-spotlight').forEach(function (el) {
      el.addEventListener('pointermove', function (e) {
        const rect = el.getBoundingClientRect();
        el.style.setProperty('--mx', (e.clientX - rect.left).toFixed(1) + 'px');
        el.style.setProperty('--my', (e.clientY - rect.top).toFixed(1) + 'px');
      });
    });
  }

  function setupScrollEffects() {
    const revealEls = Array.prototype.slice.call(document.querySelectorAll('.blur-fade'));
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
        { threshold: 0.1, rootMargin: '0px 0px -24px 0px' }
      );
      revealEls.forEach(function (el) {
        revealObserver.observe(el);
      });
    } else {
      revealEls.forEach(function (el) {
        el.classList.add('is-visible');
      });
    }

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
              const isActive = link.getAttribute('href') === id;
              link.classList.toggle('is-active', isActive);
              if (isActive) {
                link.setAttribute('aria-current', 'location');
              } else {
                link.removeAttribute('aria-current');
              }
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

        const assets = Array.isArray(data.assets) ? data.assets : [];
        const zipAsset = assets.find(function (a) {
          return a && typeof a.name === 'string' && a.name.toLowerCase().endsWith('.zip');
        });
        const sumsAsset = assets.find(function (a) {
          return a && typeof a.name === 'string' && a.name.toUpperCase() === 'SHA256SUMS.TXT';
        });

        latestZipName = (zipAsset && zipAsset.name) ? zipAsset.name : ('QuietPatch-Windows-Universal-' + latestTag + '.zip');
        applyVerificationCommands();

        const versionPill = document.getElementById('dl-version-pill');
        if (versionPill) {
          versionPill.textContent = latestTag;
        }

        const releaseBtn = document.getElementById('dl-release-btn');
        if (releaseBtn && zipAsset && typeof zipAsset.browser_download_url === 'string') {
          releaseBtn.href = zipAsset.browser_download_url;
        }
        const sumsLink = document.getElementById('dl-sums-link');
        if (sumsLink && sumsAsset && typeof sumsAsset.browser_download_url === 'string') {
          sumsLink.href = sumsAsset.browser_download_url;
        }
      })
      .catch(function () {
        // Offline or rate-limited: keep static /releases/latest links
      });
  }

  /* ------------------------------------------------------------------------
     Init
     ------------------------------------------------------------------------ */
  function init() {
    currentLang = detectInitialLanguage();
    setupThemeToggle();
    applyLanguage(currentLang, false);
    setupVideoSlot();
    setupCopyButtons();
    setupTablists();
    setupMobileNav();
    setupScrollProgress();
    setupMagicSpotlight();
    setupScrollEffects();
    enhanceLatestRelease();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
