# Hosting Loadhold on Hostinger

The Next.js site exports to plain HTML, so Hostinger shared hosting is enough.
There is no Node process, database, PM2 or reverse proxy to maintain.

## 1. Build the static site

From the repo root:

```bash
cd Loadhold/web
npm install
npm run build:static
```

This writes `Loadhold/web/out/`. The canonical URL is
`https://loadhold.arwaalabs.com` by default. If you are testing on a
Hostinger temporary domain first, build with:

```bash
NEXT_PUBLIC_SITE_URL=https://your-temporary-domain.hostinger.site npm run build:static
```

Then rebuild with the real URL before launch.

## 2. Create the subdomain in Hostinger

1. hPanel → **Websites** → **Add Website**.
2. Choose **Subdomain**, enter `loadhold`, and select `arwaalabs.com`.
3. Pick the empty/public directory Hostinger offers (usually
   `public_html/loadhold` or `domains/loadhold.arwaalabs.com/public_html`).
4. Open **File Manager** for that website and note the document root.

Because `arwaalabs.com` uses Hostinger's DNS (`ns1/ns2.dns-parking.com`),
creating the subdomain normally creates the DNS record automatically.

If it does not, go to **Domains → arwaalabs.com → DNS Zone Editor** and add:

| Type | Name | Value | TTL |
|---|---|---|---|
| A | `loadhold` | the Hostinger shared IP shown in hPanel | 300 |

## 3. Upload the site

### Option A — zip (fastest)

The ready-to-upload archive is:

```
Loadhold/web/deploy/loadhold-hostinger.zip
```

1. hPanel → **File Manager** → open the subdomain document root.
2. Delete Hostinger's default `index.html` / `default.php` if present.
3. Upload `loadhold-hostinger.zip`.
4. Right-click → **Extract**.
5. Make sure `index.html`, `_next/`, `download/`, `img/` and `.htaccess`
   are directly in the document root — not inside an `out/` folder.
6. Enable **Show hidden files** in File Manager and confirm `.htaccess`
   is there.

### Option B — FTP / SFTP

Upload the **contents** of `Loadhold/web/out/` (including `.htaccess`) to the
document root. FileZilla or Hostinger's File Manager both work.

## 4. SSL and HTTPS

1. hPanel → **Security → SSL**.
2. Install the free Let's Encrypt certificate for `loadhold.arwaalabs.com`.
3. Turn on **Force HTTPS**.
4. If you prefer `.htaccess`, uncomment the HTTPS rewrite block in
   `.htaccess` only after the certificate is active.

## 5. Verify

Open:

- `https://loadhold.arwaalabs.com/`
- `https://loadhold.arwaalabs.com/download/`
- `https://loadhold.arwaalabs.com/vs/vitals/`
- `https://loadhold.arwaalabs.com/sitemap.xml`
- `https://loadhold.arwaalabs.com/download/Loadhold-1.0.dmg`

Check that:

- the padlock is valid;
- the DMG downloads and its SHA-256 matches the download page;
- a bad URL shows the styled 404 page;
- `http://` redirects to `https://`.

## 6. Redeploying

```bash
cd Loadhold/web
npm run build:static
cd out
zip -r ../deploy/loadhold-hostinger.zip . -x '*.DS_Store'
```

Upload and extract over the existing files. Keep `.htaccess`.

## Optional: Hostinger VPS

If you are on a VPS instead of shared hosting, install Nginx and point the
site root at `web/out/`:

```nginx
server {
    listen 80;
    server_name loadhold.arwaalabs.com;
    root /var/www/loadhold/web/out;
    index index.html;

    location / {
        try_files $uri $uri/ $uri/index.html =404;
    }

    error_page 404 /404.html;
}
```

Then run `certbot --nginx -d loadhold.arwaalabs.com`.
