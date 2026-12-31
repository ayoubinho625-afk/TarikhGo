(() => {
  const slides = Array.from(document.querySelectorAll('.slide'));
  const total = slides.length;
  const dotsContainer = document.getElementById('dotsContainer');
  const prevBtn = document.getElementById('prevBtn');
  const nextBtn = document.getElementById('nextBtn');
  const counterEl = document.getElementById('slideCounter');
  const progressFill = document.getElementById('topProgressFill');
  const autoPlayBtn = document.getElementById('autoPlayBtn');
  const autoPlayIcon = document.getElementById('autoPlayIcon');
  const fullscreenBtn = document.getElementById('fullscreenBtn');
  const startDeckBtn = document.getElementById('startDeckBtn');
  const introNextBtn = document.getElementById('introNextBtn');
  const restartBtn = document.getElementById('restartBtn');

  let current = 0;
  let autoTimer = null;

  // Build clickable bottom dots
  const dots = slides.map((_, idx) => {
    const dot = document.createElement('button');
    dot.className = 'dot' + (idx === 0 ? ' active' : '');
    dot.setAttribute('aria-label', `الانتقال إلى الشريحة ${idx + 1}`);
    dot.addEventListener('click', () => goTo(idx));
    dotsContainer.appendChild(dot);
    return dot;
  });

  function animateCounters(slide) {
    const counters = slide.querySelectorAll('[data-count]');
    counters.forEach((el) => {
      const target = Number(el.dataset.count) || 0;
      const suffix = el.dataset.suffix || '';
      const duration = 900;
      const start = performance.now();
      el.textContent = `0${suffix}`;

      function tick(now) {
        const progress = Math.min((now - start) / duration, 1);
        const eased = 1 - Math.pow(1 - progress, 3);
        const value = Math.round(target * eased);
        el.textContent = `${value}${suffix}`;
        if (progress < 1) requestAnimationFrame(tick);
      }
      requestAnimationFrame(tick);
    });
  }

  function goTo(index) {
    const clamped = Math.max(0, Math.min(total - 1, index));
    if (clamped === current && slides[clamped].classList.contains('active')) return;
    slides[current].classList.remove('active');
    dots[current].classList.remove('active');
    current = clamped;
    slides[current].classList.add('active');
    dots[current].classList.add('active');

    const num = String(current + 1).padStart(2, '0');
    counterEl.textContent = `${num} / ${String(total).padStart(2, '0')}`;
    progressFill.style.width = `${((current + 1) / total) * 100}%`;
    prevBtn.disabled = current === 0;
    nextBtn.disabled = current === total - 1;

    animateCounters(slides[current]);
  }

  prevBtn.addEventListener('click', () => goTo(current - 1));
  nextBtn.addEventListener('click', () => goTo(current + 1));
  if (introNextBtn) introNextBtn.addEventListener('click', () => goTo(1));
  if (startDeckBtn) startDeckBtn.addEventListener('click', () => goTo(2));
  if (restartBtn) restartBtn.addEventListener('click', () => goTo(0));

  const wheelCard = document.getElementById('openWheelLightbox');
  const wheelLightbox = document.getElementById('wheelLightbox');
  const closeWheelBtn = document.getElementById('closeWheelLightbox');

  function openLightbox() {
    if (!wheelLightbox) return;
    wheelLightbox.classList.add('open');
    wheelLightbox.setAttribute('aria-hidden', 'false');
  }
  function closeLightbox() {
    if (!wheelLightbox) return;
    wheelLightbox.classList.remove('open');
    wheelLightbox.setAttribute('aria-hidden', 'true');
  }
  if (wheelCard) {
    wheelCard.addEventListener('click', openLightbox);
    wheelCard.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        openLightbox();
      }
    });
  }
  if (closeWheelBtn) closeWheelBtn.addEventListener('click', closeLightbox);
  if (wheelLightbox) {
    wheelLightbox.addEventListener('click', (e) => {
      if (e.target === wheelLightbox) closeLightbox();
    });
  }

  // Keyboard navigation (RTL friendly: ArrowLeft = next, ArrowRight = prev)
  window.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && wheelLightbox?.classList.contains('open')) {
      closeLightbox();
      return;
    }
    if (wheelLightbox?.classList.contains('open')) return;
    if (e.key === 'ArrowLeft' || e.key === ' ') {
      e.preventDefault();
      goTo(current + 1);
    } else if (e.key === 'ArrowRight') {
      e.preventDefault();
      goTo(current - 1);
    } else if (e.key === 'Home') {
      goTo(0);
    } else if (e.key === 'End') {
      goTo(total - 1);
    } else if (e.key.toLowerCase() === 'f') {
      toggleFullscreen();
    }
  });

  // Touch swipe support
  let touchStartX = 0;
  window.addEventListener('touchstart', (e) => {
    touchStartX = e.changedTouches[0].screenX;
  }, { passive: true });
  window.addEventListener('touchend', (e) => {
    const dx = e.changedTouches[0].screenX - touchStartX;
    if (Math.abs(dx) < 50) return;
    if (dx > 0) goTo(current + 1); // RTL swipe right -> next
    else goTo(current - 1);
  }, { passive: true });

  // Auto-play toggle
  autoPlayBtn.addEventListener('click', () => {
    if (autoTimer) {
      clearInterval(autoTimer);
      autoTimer = null;
      autoPlayIcon.textContent = '▶';
      autoPlayBtn.classList.remove('active');
    } else {
      autoPlayIcon.textContent = '❚❚';
      autoPlayBtn.classList.add('active');
      autoTimer = setInterval(() => {
        goTo(current + 1 >= total ? 0 : current + 1);
      }, 5500);
    }
  });

  // Fullscreen
  function toggleFullscreen() {
    if (!document.fullscreenElement) {
      document.documentElement.requestFullscreen?.();
    } else {
      document.exitFullscreen?.();
    }
  }
  fullscreenBtn.addEventListener('click', toggleFullscreen);

  // Subtle 3D tilt hover effect on glass hero & phones
  document.querySelectorAll('.tilt-card').forEach((card) => {
    card.addEventListener('mousemove', (e) => {
      const rect = card.getBoundingClientRect();
      const x = (e.clientX - rect.left) / rect.width - 0.5;
      const y = (e.clientY - rect.top) / rect.height - 0.5;
      card.style.transform = `perspective(900px) rotateY(${x * 9}deg) rotateX(${-y * 9}deg) scale(1.015)`;
    });
    card.addEventListener('mouseleave', () => {
      card.style.transform = '';
    });
  });

  // ==================== SLIDE 5: 1BAC / 2BAC HOME SWITCHER ====================
  const homeImg = document.getElementById('homeMockupImg');
  const homeLabel = document.getElementById('homeSwitchLabel');
  document.querySelectorAll('.seg-btn').forEach((btn) => {
    btn.addEventListener('click', () => {
      document.querySelectorAll('.seg-btn').forEach((b) => b.classList.remove('active'));
      btn.classList.add('active');
      homeImg.style.opacity = '0';
      setTimeout(() => {
        homeImg.src = btn.dataset.home;
        homeLabel.textContent = `المعاينة الحالية: ${btn.dataset.label}`;
        homeImg.style.opacity = '1';
      }, 180);
    });
  });

  // ==================== SLIDE 6: 8 BOOKS SHELF ====================
  const booksData = [
    { id: '1bac-h1', level: '1BAC', title: 'التحولات الاقتصادية والمالية في القرن 19م', unit: 'الدورة 1 • 15 د', cover: 'assets/books/1bac-h1.jpg' },
    { id: '1bac-h2', level: '1BAC', title: 'التنافس الإمبريالي واندلاع الحرب العالمية 1', unit: 'الدورة 1 • 18 د', cover: 'assets/books/1bac-h2.jpg' },
    { id: '1bac-h3', level: '1BAC', title: 'الضغوط الاستعمارية على المغرب ومحاولات الإصلاح', unit: 'الدورة 1 • 20 د', cover: 'assets/books/1bac-h3.jpg' },
    { id: '1bac-h4', level: '1BAC', title: 'نضال المغرب من أجل الاستقلال والوحدة الترابية', unit: 'الدورة 2 • 20 د', cover: 'assets/books/1bac-h4.jpg' },
    { id: '2bac-h1', level: '2BAC', title: 'العالم غداة الحرب العالمية الأولى', unit: 'الدورة 1 • 18 د', cover: 'assets/books/2bac-h1.jpg' },
    { id: '2bac-h2', level: '2BAC', title: 'أزمة العالم الرأسمالي الكبرى لسنة 1929', unit: 'الدورة 1 • 18 د', cover: 'assets/books/2bac-h2.jpg' },
    { id: '2bac-h3', level: '2BAC', title: 'المغرب تحت نظام الحماية', unit: 'الدورة 1 • 20 د', cover: 'assets/books/2bac-h3.jpg' },
    { id: '2bac-h4', level: '2BAC', title: 'نظام القطبية الثنائية والحرب الباردة', unit: 'الدورة 2 • 20 د', cover: 'assets/books/2bac-h4.jpg' },
  ];

  const booksGrid = document.getElementById('booksGrid');
  const bookPreviewText = document.getElementById('bookPreviewText');
  booksData.forEach((book) => {
    const card = document.createElement('div');
    card.className = 'book-card';
    card.dataset.level = book.level;
    card.innerHTML = `
      <img src="${book.cover}" alt="${book.title}" />
      <div class="book-meta">
        <span class="b-tag ${book.level === '1BAC' ? 'b-1bac' : 'b-2bac'}">${book.level}</span>
        <h4>${book.title}</h4>
        <small>${book.unit}</small>
      </div>
    `;
    const showInfo = () => {
      bookPreviewText.innerHTML = `<strong>[${book.level}]</strong> ${book.title} — <span style="color:#0f766e">${book.unit} • 4 مصطلحات • 3 أسئلة</span>`;
    };
    card.addEventListener('mouseenter', showInfo);
    card.addEventListener('click', showInfo);
    booksGrid.appendChild(card);
  });

  document.querySelectorAll('.fp-btn').forEach((btn) => {
    btn.addEventListener('click', () => {
      document.querySelectorAll('.fp-btn').forEach((b) => b.classList.remove('active'));
      btn.classList.add('active');
      const filter = btn.dataset.bookFilter;
      document.querySelectorAll('.book-card').forEach((card) => {
        card.classList.toggle('hidden', filter !== 'ALL' && card.dataset.level !== filter);
      });
    });
  });

  // ==================== SLIDE 8: MINI LIVE AI QUIZ DEMO ====================
  const demoQuestions = [
    {
      q: 'أي معاهدة فرضت على ألمانيا سنة 1919؟',
      opts: ['سان جيرمان', 'معاهدة فرساي', 'معاهدة سيفر', 'تريانون'],
      correct: 1,
      exp: 'فرضت معاهدة فرساي (28 يونيو 1919) شروطاً قاسية على ألمانيا.',
    },
    {
      q: 'في أي سنة قدمت وثيقة المطالبة بالاستقلال بالمغرب؟',
      opts: ['1930', '1934', '1944', '1953'],
      correct: 2,
      exp: 'قدمت وثيقة المطالبة بالاستقلال يوم 11 يناير 1944.',
    },
    {
      q: 'أي أزمة سنة 1962 كادت تشعل حرباً نووية؟',
      opts: ['برلين الأولى', 'صواريخ كوبا', 'الحرب الكورية', 'السويس'],
      correct: 1,
      exp: 'أزمة الصواريخ في كوبا وضعت القطبين على حافة مواجهة نووية.',
    },
  ];
  let demoIdx = 0;
  const demoQText = document.getElementById('demoQText');
  const demoQOptions = document.getElementById('demoQOptions');
  const demoQFeedback = document.getElementById('demoQFeedback');
  const nextDemoQBtn = document.getElementById('nextDemoQBtn');

  function renderDemoQuiz() {
    const item = demoQuestions[demoIdx];
    demoQText.textContent = item.q;
    demoQFeedback.textContent = '';
    demoQOptions.innerHTML = '';
    item.opts.forEach((opt, i) => {
      const btn = document.createElement('button');
      btn.className = 'lq-opt';
      btn.textContent = opt;
      btn.addEventListener('click', () => {
        Array.from(demoQOptions.children).forEach((b, idx) => {
          b.disabled = true;
          if (idx === item.correct) b.classList.add('correct');
          else if (idx === i) b.classList.add('wrong');
        });
        demoQFeedback.style.color = i === item.correct ? '#0f766e' : '#be123c';
        demoQFeedback.textContent = `${i === item.correct ? '✓ إجابة صحيحة: ' : '✕ الإجابة الصحيحة: '}${item.exp}`;
      });
      demoQOptions.appendChild(btn);
    });
  }
  nextDemoQBtn.addEventListener('click', () => {
    demoIdx = (demoIdx + 1) % demoQuestions.length;
    renderDemoQuiz();
  });
  renderDemoQuiz();

  // Initialize first slide counters
  prevBtn.disabled = true;
  animateCounters(slides[0]);
})();
