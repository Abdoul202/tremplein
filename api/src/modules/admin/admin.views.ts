function esc(value: unknown): string {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

const FONTS_LINK = `
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Fira+Code:wght@500;600&family=Fira+Sans:wght@400;500;600;700&display=swap" rel="stylesheet">`;

const STYLES = `
  :root {
    --bg: #0F172A;
    --card: #1B2336;
    --muted: #272F42;
    --border: #475569;
    --text: #F8FAFC;
    --text-muted: #94A3B8;
    --brand: #7DD3FC;
    --danger: #EF4444;
    --ring: #E0F2FE;
  }
  * { box-sizing: border-box; }
  body { font-family: 'Fira Sans', system-ui, sans-serif; margin: 0; background: var(--bg); color: var(--text); }
  main { max-width: 1180px; margin: 24px auto; padding: 0 20px; }
  h1 { font-size: 22px; margin: 18px 0 14px; } h2 { font-size: 16px; margin: 22px 0 10px; }
  a { color: var(--brand); }
  header {
    background: rgba(27, 35, 54, 0.85); border-bottom: 1px solid var(--border);
    padding: 14px 24px; display: flex; align-items: center; gap: 22px; flex-wrap: wrap;
  }
  header strong { font-size: 17px; letter-spacing: 0.02em; }
  header a { color: var(--text-muted); text-decoration: none; font-weight: 500; padding: 6px 4px; border-bottom: 2px solid transparent; transition: color 150ms ease, border-color 150ms ease; }
  header a:hover { color: var(--text); }
  header a[aria-current="page"] { color: var(--brand); border-color: var(--brand); }
  header .spacer { flex: 1; }
  header .who { color: var(--text-muted); font-size: 13px; }
  table { width: 100%; border-collapse: collapse; background: var(--card); border: 1px solid var(--border); border-radius: 10px; overflow: hidden; }
  th, td { text-align: left; padding: 10px 14px; border-bottom: 1px solid var(--border); font-size: 14px; }
  th { background: var(--muted); font-size: 11px; text-transform: uppercase; letter-spacing: 0.06em; color: var(--text-muted); }
  tbody tr { transition: background 150ms ease; }
  tbody tr:hover { background: rgba(148, 163, 184, 0.08); }
  tbody tr:last-child td { border-bottom: 0; }
  td.num, .num { font-family: 'Fira Code', monospace; font-variant-numeric: tabular-nums; }
  .table-wrap { overflow-x: auto; border-radius: 10px; }
  .empty { text-align: center; color: var(--text-muted); padding: 28px 14px; }
  form.inline { display: inline; }
  button, .btn {
    font-family: inherit; background: var(--brand); color: #0B1220; border: 0; border-radius: 8px;
    padding: 8px 14px; font-size: 13px; font-weight: 600; cursor: pointer; text-decoration: none; display: inline-block;
    transition: filter 150ms ease;
  }
  button:hover, .btn:hover { filter: brightness(1.12); }
  button.danger { background: var(--danger); color: #160B0B; }
  button.ghost { background: var(--muted); color: var(--text); border: 1px solid var(--border); }
  button:focus-visible, .btn:focus-visible, a:focus-visible, input:focus-visible {
    outline: 2px solid var(--ring); outline-offset: 2px; border-radius: 6px;
  }
  .card { background: var(--card); border: 1px solid var(--border); border-radius: 12px; padding: 18px 20px; margin-bottom: 18px; }
  .grid { display: flex; gap: 16px; flex-wrap: wrap; margin-bottom: 20px; }
  .stat { background: var(--card); border: 1px solid var(--border); border-radius: 12px; padding: 16px 22px; min-width: 150px; flex: 1; }
  .stat .label { color: var(--text-muted); font-size: 12px; text-transform: uppercase; letter-spacing: 0.06em; }
  .stat b { display: block; font-size: 28px; margin-top: 6px; font-family: 'Fira Code', monospace; font-variant-numeric: tabular-nums; }
  .chip { display: inline-block; border-radius: 999px; padding: 2px 10px; font-size: 12px; font-weight: 600; font-family: 'Fira Code', monospace; white-space: nowrap; }
  .chip-gray  { background: var(--muted); color: #CBD5E1; }
  .chip-blue  { background: rgba(56, 189, 248, 0.16); color: #7DD3FC; }
  .chip-green { background: rgba(34, 197, 94, 0.16); color: #86EFAC; }
  .chip-red   { background: rgba(239, 68, 68, 0.16); color: #FCA5A5; }
  .chip-amber { background: rgba(245, 158, 11, 0.16); color: #FCD34D; }
  .chip-violet{ background: rgba(139, 92, 246, 0.18); color: #C4B5FD; }
  .flash-ok { background: rgba(34, 197, 94, 0.12); color: #86EFAC; border: 1px solid rgba(34, 197, 94, 0.4); border-radius: 8px; padding: 10px 14px; margin-bottom: 14px; }
  .flash-error { background: rgba(239, 68, 68, 0.12); color: #FCA5A5; border: 1px solid rgba(239, 68, 68, 0.4); border-radius: 8px; padding: 10px 14px; margin-bottom: 14px; }
  label { display: block; font-size: 13px; color: var(--text-muted); margin: 12px 0 4px; }
  input { font-family: inherit; background: var(--muted); color: var(--text); padding: 9px 12px; border: 1px solid var(--border); border-radius: 8px; font-size: 14px; min-width: 240px; }
  input::placeholder { color: #64748B; }
  .login-box { max-width: 400px; margin: 72px auto; }
  .login-box h1 { margin-top: 0; }
  .muted { color: var(--text-muted); font-size: 13px; }
  @media (prefers-reduced-motion: reduce) {
    * { transition: none !important; }
  }
`;

function nav(userName: string, active: string, csrf: string): string {
  const links: Array<[string, string]> = [
    ['/admin', 'Tableau de bord'],
    ['/admin/offers', 'Offres'],
    ['/admin/companies', 'Entreprises'],
    ['/admin/applications', 'Candidatures'],
  ];

  return `
    <header>
      <strong>Tremplin Admin</strong>
      ${links
        .map(
          ([href, label]) =>
            `<a href="${href}"${active === href ? ' aria-current="page"' : ''}>${label}</a>`,
        )
        .join('')}
      <span class="spacer"></span>
      <span class="who">${esc(userName)}</span>
      <form class="inline" method="post" action="/admin/logout">
        <input type="hidden" name="_csrf" value="${esc(csrf)}">
        <button class="ghost" type="submit">Déconnexion</button>
      </form>
    </header>`;
}

export interface PageOptions {
  title: string;
  active: string;
  userName: string;
  csrf: string;
  flash?: { kind: 'ok' | 'error'; text: string };
  body: string;
}

export function page(options: PageOptions): string {
  const flash = options.flash
    ? `<div class="${options.flash.kind === 'ok' ? 'flash-ok' : 'flash-error'}">${esc(options.flash.text)}</div>`
    : '';

  return `<!doctype html>
<html lang="fr">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${esc(options.title)} — Tremplin Admin</title>
  ${FONTS_LINK}
  <style>${STYLES}</style>
</head>
<body>
  ${nav(options.userName, options.active, options.csrf)}
  <main>
    ${flash}
    ${options.body}
  </main>
</body>
</html>`;
}

export function loginPage(csrf: string, error?: string): string {
  return `<!doctype html>
<html lang="fr">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Connexion — Tremplin Admin</title>
  ${FONTS_LINK}
  <style>${STYLES}</style>
</head>
<body>
  <main>
    <div class="card login-box">
      <h1>Console coordinateur</h1>
      ${error ? `<div class="flash-error">${esc(error)}</div>` : ''}
      <form method="post" action="/admin/login">
        <input type="hidden" name="_csrf" value="${esc(csrf)}">
        <label for="email">Adresse e-mail</label>
        <input id="email" name="email" type="email" required autocomplete="username">
        <label for="password">Mot de passe</label>
        <input id="password" name="password" type="password" required autocomplete="current-password">
        <p><button type="submit">Se connecter</button></p>
      </form>
      <p class="muted">Réservé aux comptes coordinateur.</p>
    </div>
  </main>
</body>
</html>`;
}

export interface OfferRow {
  id: string;
  title: string;
  companyName: string;
  field: string;
  city: string;
  durationMonths: number;
  status: string;
}

const CHIP_TONES: Record<string, string> = {
  draft: 'gray',
  published: 'blue',
  validated: 'green',
  closed: 'red',
  applied: 'gray',
  reviewing: 'amber',
  interview: 'violet',
  offer: 'blue',
  accepted: 'green',
  rejected: 'red',
};

export function chip(status: string): string {
  const tone = CHIP_TONES[status] ?? 'gray';
  return `<span class="chip chip-${tone}">${esc(status)}</span>`;
}

export function offersPage(rows: OfferRow[], csrf: string, options: Omit<PageOptions, 'title' | 'active' | 'body'>): string {
  const body = `
    <h1>Offres</h1>
    <div class="table-wrap">
    <table>
      <tr><th>Titre</th><th>Entreprise</th><th>Domaine</th><th>Ville</th><th class="num">Durée</th><th>Statut</th><th>Actions</th></tr>
      ${
        rows.length === 0
          ? '<tr><td colspan="7" class="empty">Aucune offre pour le moment.</td></tr>'
          : rows
              .map((row) => {
                const actions: string[] = [];
                if (row.status === 'draft' || row.status === 'published') {
                  actions.push(`
                    <form class="inline" method="post" action="/admin/offers/${esc(row.id)}/validate">
                      <input type="hidden" name="_csrf" value="${esc(csrf)}">
                      <button type="submit">Valider</button>
                    </form>`);
                }
                if (row.status === 'published' || row.status === 'validated') {
                  actions.push(`
                    <form class="inline" method="post" action="/admin/offers/${esc(row.id)}/close">
                      <input type="hidden" name="_csrf" value="${esc(csrf)}">
                      <button type="submit">Clôturer</button>
                    </form>`);
                }
                actions.push(`
                  <form class="inline" method="post" action="/admin/offers/${esc(row.id)}/delete">
                    <input type="hidden" name="_csrf" value="${esc(csrf)}">
                    <button class="danger" type="submit">Supprimer</button>
                  </form>`);
                return `
          <tr>
            <td>${esc(row.title)}</td>
            <td>${esc(row.companyName)}</td>
            <td>${esc(row.field)}</td>
            <td>${esc(row.city)}</td>
            <td class="num">${esc(row.durationMonths)} mois</td>
            <td>${chip(row.status)}</td>
            <td>${actions.join(' ')}</td>
          </tr>`;
              })
              .join('')
      }
    </table>
    </div>`;

  return page({ ...options, title: 'Offres', active: '/admin/offers', body });
}

export interface CompanyRow {
  id: string;
  name: string;
  city?: string;
  recruiters: number;
}

export function companiesPage(
  rows: CompanyRow[],
  csrf: string,
  options: Omit<PageOptions, 'title' | 'active' | 'body'>,
): string {
  const body = `
    <h1>Entreprises</h1>
    <div class="card">
      <h2 style="margin-top:0">Créer une entreprise</h2>
      <form method="post" action="/admin/companies/create">
        <input type="hidden" name="_csrf" value="${esc(csrf)}">
        <label for="name">Nom</label>
        <input id="name" name="name" required minlength="2" maxlength="120">
        <label for="city">Ville</label>
        <input id="city" name="city" maxlength="100">
        <label for="description">Description</label>
        <input id="description" name="description" maxlength="1000">
        <p><button type="submit">Créer</button></p>
      </form>
    </div>
    <div class="table-wrap">
    <table>
      <tr><th>Nom</th><th>Ville</th><th class="num">Recruteurs</th><th>Renommer</th><th>Rattacher un recruteur</th></tr>
      ${
        rows.length === 0
          ? '<tr><td colspan="5" class="empty">Aucune entreprise — créez la première ci-dessus.</td></tr>'
          : rows
              .map(
                (row) => `
      <tr>
        <td>${esc(row.name)}</td>
        <td>${esc(row.city ?? '—')}</td>
        <td class="num">${esc(row.recruiters)}</td>
        <td>
          <form class="inline" method="post" action="/admin/companies/${esc(row.id)}/rename">
            <input type="hidden" name="_csrf" value="${esc(csrf)}">
            <input name="name" required minlength="2" maxlength="120" placeholder="Nouveau nom">
            <button type="submit">Renommer</button>
          </form>
        </td>
        <td>
          <form class="inline" method="post" action="/admin/companies/${esc(row.id)}/attach">
            <input type="hidden" name="_csrf" value="${esc(csrf)}">
            <input name="email" type="email" required placeholder="email@recruteur">
            <button type="submit">Rattacher</button>
          </form>
        </td>
      </tr>`,
              )
              .join('')
      }
    </table>
    </div>`;

  return page({ ...options, title: 'Entreprises', active: '/admin/companies', body });
}

export interface ApplicationRow {
  id: string;
  offerTitle: string;
  companyName: string;
  studentFullName: string;
  status: string;
  createdAt: string;
}

export function applicationsPage(
  rows: ApplicationRow[],
  page_: number,
  total: number,
  csrf: string,
  options: Omit<PageOptions, 'title' | 'active' | 'body'>,
): string {
  const limit = 30;
  const prev = page_ > 1 ? `<a class="btn" href="/admin/applications?page=${page_ - 1}">Précédent</a>` : '';
  const next = page_ * limit < total ? `<a class="btn" href="/admin/applications?page=${page_ + 1}">Suivant</a>` : '';

  const body = `
    <h1>Candidatures <span class="muted">(${total})</span></h1>
    <div class="table-wrap">
    <table>
      <tr><th>Étudiant</th><th>Offre</th><th>Entreprise</th><th>Statut</th><th>Déposée le</th></tr>
      ${
        rows.length === 0
          ? '<tr><td colspan="5" class="empty">Aucune candidature.</td></tr>'
          : rows
              .map(
                (row) => `
      <tr>
        <td>${esc(row.studentFullName)}</td>
        <td>${esc(row.offerTitle)}</td>
        <td>${esc(row.companyName)}</td>
        <td>${chip(row.status)}</td>
        <td class="num">${esc(row.createdAt)}</td>
      </tr>`,
              )
              .join('')
      }
    </table>
    </div>
    <p>${prev} ${next}</p>`;

  return page({ ...options, title: 'Candidatures', active: '/admin/applications', body });
}

export interface StatBucket {
  label: string;
  count: number;
}

export function dashboardPage(
  stats: { offers: StatBucket[]; applications: StatBucket[]; students: number; recruiters: number; companies: number },
  csrf: string,
  options: Omit<PageOptions, 'title' | 'active' | 'body'>,
): string {
  const body = `
    <h1>Tableau de bord</h1>
    <div class="grid">
      <div class="stat"><span class="label">Étudiants</span><b>${esc(stats.students)}</b></div>
      <div class="stat"><span class="label">Recruteurs</span><b>${esc(stats.recruiters)}</b></div>
      <div class="stat"><span class="label">Entreprises</span><b>${esc(stats.companies)}</b></div>
    </div>
    <div class="card">
      <h2 style="margin-top:0">Offres par statut</h2>
      ${
        stats.offers.length === 0
          ? '<p class="muted">Aucune offre.</p>'
          : `<div class="grid">${stats.offers
              .map((s) => `<div class="stat"><span class="label">${chip(s.label)}</span><b>${esc(s.count)}</b></div>`)
              .join('')}</div>`
      }
    </div>
    <div class="card">
      <h2 style="margin-top:0">Candidatures par statut</h2>
      ${
        stats.applications.length === 0
          ? '<p class="muted">Aucune candidature.</p>'
          : `<div class="grid">${stats.applications
              .map((s) => `<div class="stat"><span class="label">${chip(s.label)}</span><b>${esc(s.count)}</b></div>`)
              .join('')}</div>`
      }
    </div>`;

  return page({ ...options, title: 'Tableau de bord', active: '/admin', body });
}

export function errorPage(message: string): string {
  return `<!doctype html>
<html lang="fr">
<head><meta charset="utf-8"><title>Erreur — Tremplin Admin</title>${FONTS_LINK}<style>${STYLES}</style></head>
<body><main><div class="card"><h1>Action refusée</h1><p>${esc(message)}</p>
<p><a class="btn" href="/admin">Retour au tableau de bord</a></p></div></main></body>
</html>`;
}
