(() => {
  // Topo com fundo ao rolar
  const topo = document.getElementById('topo');
  const aoRolar = () => topo.classList.toggle('rolado', window.scrollY > 24);
  aoRolar();
  window.addEventListener('scroll', aoRolar, { passive: true });

  // Menu mobile
  const menuBtn = document.querySelector('.menu-btn');
  const menu = document.getElementById('menu');
  const fecharMenu = () => { menu.classList.remove('aberto'); menuBtn.setAttribute('aria-expanded', 'false'); };
  menuBtn.addEventListener('click', () => {
    const abrir = !menu.classList.contains('aberto');
    menu.classList.toggle('aberto', abrir);
    menuBtn.setAttribute('aria-expanded', String(abrir));
  });
  menu.querySelectorAll('a').forEach(a => a.addEventListener('click', fecharMenu));

  // Animações de entrada
  const alvos = document.querySelectorAll('.revelar');
  if ('IntersectionObserver' in window) {
    const io = new IntersectionObserver((itens) => {
      itens.forEach(i => { if (i.isIntersecting) { i.target.classList.add('visivel'); io.unobserve(i.target); } });
    }, { threshold: 0.15, rootMargin: '0px 0px -40px 0px' });
    alvos.forEach(el => io.observe(el));
  } else {
    alvos.forEach(el => el.classList.add('visivel'));
  }

  // Galeria com abas
  const abas = document.querySelectorAll('.abas [role="tab"]');
  const img = document.getElementById('vitrine-img');
  const txt = document.getElementById('vitrine-txt');
  abas.forEach((aba, i) => {
    aba.addEventListener('click', () => selecionar(i));
    aba.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') {
        const n = (i + (e.key === 'ArrowRight' ? 1 : -1) + abas.length) % abas.length;
        selecionar(n); abas[n].focus();
      }
    });
  });
  function selecionar(i) {
    const aba = abas[i];
    if (aba.getAttribute('aria-selected') === 'true') return;
    abas.forEach(a => a.setAttribute('aria-selected', String(a === aba)));
    img.classList.add('trocando');
    const nova = new Image();
    nova.onload = () => {
      img.src = aba.dataset.img;
      img.alt = aba.dataset.txt;
      txt.textContent = aba.dataset.txt;
      requestAnimationFrame(() => img.classList.remove('trocando'));
    };
    nova.src = aba.dataset.img;
  }
  // Pré-carrega as outras telas quando a galeria se aproxima
  const galeria = document.querySelector('.galeria');
  if (galeria && 'IntersectionObserver' in window) {
    const pre = new IntersectionObserver((e) => {
      if (e[0].isIntersecting) { abas.forEach(a => { new Image().src = a.dataset.img; }); pre.disconnect(); }
    }, { rootMargin: '400px' });
    pre.observe(galeria);
  }

  // Lightbox
  const lb = document.getElementById('lightbox');
  const lbImg = lb.querySelector('img');
  const abrir = (src, alt) => { lbImg.src = src; lbImg.alt = alt || ''; lb.hidden = false; document.body.style.overflow = 'hidden'; lb.querySelector('.fechar').focus(); };
  const fechar = () => { lb.hidden = true; document.body.style.overflow = ''; };
  document.querySelectorAll('.vitrine .janela, .documento, .hero-tela .janela').forEach(el => {
    el.style.cursor = 'zoom-in';
    el.addEventListener('click', () => { const i = el.querySelector('img'); abrir(i.currentSrc || i.src, i.alt); });
  });
  lb.addEventListener('click', fechar);
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && !lb.hidden) fechar(); });
})();
