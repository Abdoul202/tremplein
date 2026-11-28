function esc(value: unknown): string {
  return String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

const STYLES = `
  body { font-family: system-ui, sans-serif; margin: 0; background: #f4f6fb; color: #1c2333; }
  header { background: #2b4c7e; color: #fff; padding: 14px 24px; display: flex; align-items: center; gap: 24px; }
  header a { color: #dce6f7; text-decoration: none; font-weight: 500; }
  header a:hover { color: #fff; }
  header .spacer { flex: 1; }
  main { max-width: 1080px; margin: 24px auto; padding: 0 16px; }
  h1 { font-size: 22px; } h2 { font-size: 17px; margin-top: 28px; }
  table { width: 100%; border-collapse: collapse; background: #fff; border-radius: 8px; overflow: hidden; box-shadow: 0 1px 3px rgba(16,24,40,.12); }
  th, td { text-align: left; padding: 10px 14px; border-bottom: 1px solid #e7eaf3; font-size: 14px; }
  th { background: #eef1f8; font-size: 12px; text-transform: uppercase; letter-spacing: .04em; }
  form.inline { display: inline; }
  button, .btn { background: #2b4c7e; color: #fff; border: 0; border-radius: 6px; padding: 7px 14px; font-size: 13px; cursor: pointer; text-decoration: none; display: inline-block; }
  button.danger { background: #b3261e; }
  button.ghost { background: #eef1f8; color: #2b4c7e; }
  .card { background: #fff; border-radius: 8px; padding: 18px 20px; box-shadow: 0 1px 3px rgba(16,24,40,.12); margin-bottom: 18px; }
  .grid { display: flex; gap: 16px; flex-wrap: wrap; margin-bottom: 20px; }
  .stat { background: #fff; border-radius: 8px; padding: 16px 22px; min-width: 150px; box-shadow: 0 1px 3px rgba(16,24,40,.12); }
  .stat b { display: block; font-size: 26px; margin-top: 4px; }
  .chip { display: inline-block; background: #eef1f8; color: #2b4c7e; border-radius: 999px; padding: 2px 10px; font-size: 12px; font-weight: 600; }
  .flash-ok { background: #e5f3e8; color: #1d5c31; border-radius: 6px; padding: 10px 14px; margin-bottom: 14px; }
  .flash-error { background: #fbe7e5; color: #8f2620; border-radius: 6px; padding: 10px 14px; margin-bottom: 14px; }
  label { display: block; font-size: 13px; margin: 10px 0 4px; }
  input { padding: 8px 10px; border: 1px solid #c6cede; border-radius: 6px; font-size: 14px; min-width: 240px; }
  .login-box { max-width: 380px; margin: 80px auto; }
  .muted { color: #5b6474; font-size: 13px; }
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
      <strong>InternTrack Admin</strong>
      ${links
        .map(
          ([href, label]) =>
            `<a href="${href}"${active === href ? ' style="color:#fff;text-decoration:underline"' : ''}>${label}</a>`,
        )
        .join('')}
      <span class="spacer"></span>
      <span class="muted" style="color:#dce6f7">${esc(userName)}</span>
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
  <title>${esc(options.title)} — InternTrack Admin</title>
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
  <title>Connexion — InternTrack Admin</title>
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

export function offersPage(rows: OfferRow[], csrf: string, options: Omit<PageOptions, 'title' | 'active' | 'body'>): string {
  const body = `
    <h1>Offres</h1>
    <table>
      <tr><th>Titre</th><th>Entreprise</th><th>Domaine</th><th>Ville</th><th>Durée</th><th>Statut</th><th>Actions</th></tr>
      ${rows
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
        <td>${esc(row.durationMonths)} mois</td>
        <td><span class="chip">${esc(row.status)}</span></td>
        <td>${actions.join(' ')}</td>
      </tr>`;
        })
        .join('')}
    </table>`;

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
    <table>
      <tr><th>Nom</th><th>Ville</th><th>Recruteurs</th><th>Renommer</th><th>Rattacher un recruteur</th></tr>
      ${rows
        .map(
          (row) => `
      <tr>
        <td>${esc(row.name)}</td>
        <td>${esc(row.city ?? '—')}</td>
        <td>${esc(row.recruiters)}</td>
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
        .join('')}
    </table>`;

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
    <table>
      <tr><th>Étudiant</th><th>Offre</th><th>Entreprise</th><th>Statut</th><th>Déposée le</th></tr>
      ${rows
        .map(
          (row) => `
      <tr>
        <td>${esc(row.studentFullName)}</td>
        <td>${esc(row.offerTitle)}</td>
        <td>${esc(row.companyName)}</td>
        <td><span class="chip">${esc(row.status)}</span></td>
        <td>${esc(row.createdAt)}</td>
      </tr>`,
        )
        .join('')}
    </table>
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
      <div class="stat">Étudiants<b>${esc(stats.students)}</b></div>
      <div class="stat">Recruteurs<b>${esc(stats.recruiters)}</b></div>
      <div class="stat">Entreprises<b>${esc(stats.companies)}</b></div>
    </div>
    <div class="card">
      <h2 style="margin-top:0">Offres par statut</h2>
      ${
        stats.offers.length === 0
          ? '<p class="muted">Aucune offre.</p>'
          : `<div class="grid">${stats.offers
              .map((s) => `<div class="stat">${esc(s.label)}<b>${esc(s.count)}</b></div>`)
              .join('')}</div>`
      }
    </div>
    <div class="card">
      <h2 style="margin-top:0">Candidatures par statut</h2>
      ${
        stats.applications.length === 0
          ? '<p class="muted">Aucune candidature.</p>'
          : `<div class="grid">${stats.applications
              .map((s) => `<div class="stat">${esc(s.label)}<b>${esc(s.count)}</b></div>`)
              .join('')}</div>`
      }
    </div>`;

  return page({ ...options, title: 'Tableau de bord', active: '/admin', body });
}

export function errorPage(message: string): string {
  return `<!doctype html>
<html lang="fr">
<head><meta charset="utf-8"><title>Erreur — InternTrack Admin</title><style>${STYLES}</style></head>
<body><main><div class="card"><h1>Action refusée</h1><p>${esc(message)}</p>
<p><a class="btn" href="/admin">Retour au tableau de bord</a></p></div></main></body>
</html>`;
}
