/* ============================================================
   SparkMessenger — premium landing interactions
   Vanilla JS: hero word-reveal, scroll entrances, parallax,
   magnetic buttons, cursor glow, skeleton loaders, counters,
   Jarvis chat demo sequence, mobile menu.
   ============================================================ */
(() => {
  'use strict';

  const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  /* ---------- helper: wrap nothing, just query ---------- */
  const $ = (sel, ctx = document) => ctx.querySelector(sel);
  const $$ = (sel, ctx = document) => Array.from(ctx.querySelectorAll(sel));

  /* ==========================================================
     HERO — word-by-word reveal
     ========================================================== */
  const heroTitle = $('#heroTitle');
  if (heroTitle) {
    if (reduced) {
      heroTitle.classList.add('active');
    } else {
      requestAnimationFrame(() => requestAnimationFrame(() => heroTitle.classList.add('active')));
    }
  }

  /* ==========================================================
     SCROLL REVEAL — IntersectionObserver (fade + translateY)
     ========================================================== */
  const revealEls = $$('.reveal');
  if (reduced || !('IntersectionObserver' in window)) {
    revealEls.forEach((el) => el.classList.add('visible'));
  } else {
    const io = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('visible');
            io.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.14, rootMargin: '0px 0px -40px 0px' }
    );
    revealEls.forEach((el) => io.observe(el));
  }

  /* ==========================================================
     HEADER — glass on scroll
     ========================================================== */
  const header = $('#siteHeader');
  const onScrollHeader = () => header && header.classList.toggle('scrolled', window.scrollY > 24);
  onScrollHeader();
  window.addEventListener('scroll', onScrollHeader, { passive: true });

  /* ==========================================================
     PARALLAX — orbs + hero grid (scroll) & phone tilt (mouse)
     ========================================================== */
  const orbs = $$('[data-parallax]');
  let ticking = false;
  const onScrollParallax = () => {
    if (ticking || reduced) return;
    ticking = true;
    requestAnimationFrame(() => {
      const y = window.scrollY;
      orbs.forEach((orb) => {
        const f = parseFloat(orb.dataset.parallax || '0.1');
        orb.style.transform = `translate3d(0, ${y * f}px, 0)`;
      });
      ticking = false;
    });
  };
  window.addEventListener('scroll', onScrollParallax, { passive: true });
  onScrollParallax();

  const phone = $('#phone');
  if (phone && !reduced && window.matchMedia('(hover: hover) and (pointer: fine)').matches) {
    const hero = $('.hero');
    hero.addEventListener('mousemove', (e) => {
      const r = hero.getBoundingClientRect();
      const x = (e.clientX - r.left) / r.width - 0.5;
      const y = (e.clientY - r.top) / r.height - 0.5;
      phone.style.transition = 'transform 0.2s var(--ease-out)';
      phone.style.transform = `rotateY(${x * 7}deg) rotateX(${-y * 7}deg)`;
    });
    hero.addEventListener('mouseleave', () => {
      phone.style.transition = 'transform 0.9s var(--ease-out)';
      phone.style.transform = 'rotateY(0) rotateX(0)';
    });
  }

  /* ==========================================================
     MAGNETIC BUTTONS
     ========================================================== */
  if (!reduced && window.matchMedia('(hover: hover) and (pointer: fine)').matches) {
    $$('[data-magnetic]').forEach((btn) => {
      const strength = 10;
      btn.addEventListener('mousemove', (e) => {
        const r = btn.getBoundingClientRect();
        const dx = e.clientX - (r.left + r.width / 2);
        const dy = e.clientY - (r.top + r.height / 2);
        btn.style.transform = `translate(${(dx / r.width) * strength}px, ${(dy / r.height) * strength}px)`;
      });
      btn.addEventListener('mouseleave', () => {
        btn.style.transition = 'transform 0.6s var(--ease-out)';
        btn.style.transform = '';
        setTimeout(() => { btn.style.transition = ''; }, 650);
      });
    });
  }

  /* ==========================================================
     CURSOR GLOW
     ========================================================== */
  const glow = $('#cursorGlow');
  if (glow && window.matchMedia('(hover: hover) and (pointer: fine)').matches) {
    let gx = 0, gy = 0, cx = 0, cy = 0;
    window.addEventListener('mousemove', (e) => { gx = e.clientX; gy = e.clientY; glow.classList.add('is-on'); });
    document.addEventListener('mouseleave', () => glow.classList.remove('is-on'));
    const loop = () => {
      cx += (gx - cx) * 0.12;
      cy += (gy - cy) * 0.12;
      glow.style.transform = `translate3d(${cx}px, ${cy}px, 0) translate(-50%, -50%)`;
      requestAnimationFrame(loop);
    };
    loop();
  }

  /* ==========================================================
     MOBILE MENU
     ========================================================== */
  const burger = $('#burger');
  if (burger) {
    burger.addEventListener('click', () => {
      const open = document.body.classList.toggle('nav-open');
      burger.setAttribute('aria-expanded', String(open));
      burger.setAttribute('aria-label', open ? 'Закрыть меню' : 'Открыть меню');
    });
    $$('.nav a').forEach((a) => a.addEventListener('click', () => {
      document.body.classList.remove('nav-open');
      burger.setAttribute('aria-expanded', 'false');
    }));
  }

  /* ==========================================================
     SKELETON LOADERS
     ========================================================== */

  /* --- Jarvis chat demo: skeleton → typing → messages --- */
  const chatBody = $('#cmBody');
  if (chatBody) {
    const messages = [
      { who: 'user', text: 'запомни: мою маму зовут Таня', pause: 2200 },
      { who: 'ai', text: '✅ Запомнил. Таня — мама. Скажу, когда понадобится.', pause: 900 },
      { who: 'user', text: 'напомни завтра в 10:00 позвонить маме', pause: 2600 },
      { who: 'ai', text: '⏰ Готово: завтра 10:00 — «Позвонить маме». Отменить — напиши «отмена».', pause: 0 },
    ];

    const bubble = (who, text) => {
      const div = document.createElement('div');
      div.className = `cm-msg cm-msg--${who}`;
      div.textContent = text;
      return div;
    };
    const typing = () => {
      const div = document.createElement('div');
      div.className = 'cm-typing';
      div.innerHTML = '<span></span><span></span><span></span>';
      return div;
    };

    const showMessage = (m, cb) => {
      if (m.who === 'ai') {
        const t = typing();
        chatBody.appendChild(t);
        setTimeout(() => {
          t.remove();
          chatBody.appendChild(bubble('ai', m.text));
          cb();
        }, reduced ? 250 : 1500);
      } else {
        chatBody.appendChild(bubble(m.who, m.text));
        cb();
      }
    };

    const play = (i) => {
      if (i >= messages.length) return;
      const m = messages[i];
      showMessage(m, () => setTimeout(() => play(i + 1), reduced ? 80 : m.pause));
    };

    if (reduced) {
      chatBody.innerHTML = '';
      messages.forEach((m) => chatBody.appendChild(bubble(m.who, m.text)));
    } else {
      /* skeleton phase → real sequence */
      setTimeout(() => {
        chatBody.querySelectorAll('.skel').forEach((s) => {
          s.style.opacity = '0';
          s.style.transform = 'scale(.92)';
          s.style.transition = 'all .5s var(--ease-out)';
        });
        setTimeout(() => { chatBody.innerHTML = ''; play(0); }, 520);
      }, 1300);
    }
  }

  /* --- Stats: skeleton → count-up --- */
  const statsGrid = $('#statsGrid');
  if (statsGrid) {
    const nums = $$('.stat-num', statsGrid);

    const formatNum = (n) => n.toLocaleString('ru-RU').replace(/,/g, ' ');

    const countUp = (el) => {
      const target = parseInt(el.dataset.count || '0', 10);
      const suffix = el.dataset.suffix || '';
      const dur = 1500;
      const start = performance.now();
      const step = (now) => {
        const p = Math.min((now - start) / dur, 1);
        const eased = 1 - Math.pow(1 - p, 4); /* ease-out quart */
        el.textContent = formatNum(Math.round(target * eased)) + suffix;
        if (p < 1) requestAnimationFrame(step);
        else el.textContent = formatNum(target) + suffix;
      };
      requestAnimationFrame(step);
    };

    if (reduced || !('IntersectionObserver' in window)) {
      nums.forEach((el) => { el.textContent = formatNum(parseInt(el.dataset.count || '0', 10)) + (el.dataset.suffix || ''); });
    } else {
      const ioStats = new IntersectionObserver((entries) => {
        entries.forEach((entry) => {
          if (!entry.isIntersecting) return;
          ioStats.unobserve(entry.target);
          /* skeleton phase, then real numbers */
          const skels = $$('.skel--num', entry.target);
          setTimeout(() => {
            skels.forEach((s) => {
              s.classList.remove('skel');
              s.classList.add('stat-num');
              countUp(s);
            });
          }, reduced ? 50 : 800);
        });
      }, { threshold: 0.4 });
      ioStats.observe(statsGrid);
    }
  }
})();
