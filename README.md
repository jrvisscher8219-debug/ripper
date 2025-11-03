
# Combined Downloader (Publitas + Noordhoff)

Deze SvelteKit-app bundelt **beide** functies in één interface.

## Functies
- **Publitas**: voer een Publitas URL in → app genereert ZIP (met PDF en assets).
- **Noordhoff**: plak JSON of geef een JSON-URL → app genereert ZIP.

## Vereisten op de server
De back-end start shell-scripts die **wget, jq, img2pdf, zip** nodig hebben.
Op shared hosting zoals **Strato** kun je deze tools en Node.js meestal niet draaien.
Gebruik daarom een platform zoals **Render**, **Railway**, **Fly.io** of **VPS/Docker**.

## Lokale ontwikkeling
```bash
npm i
npm run dev
```

## Productie (Docker)
```bash
docker build -t combined-downloader .
docker run -p 3000:3000 -e PORT=3000 combined-downloader
```

## API
- `POST /api/publitas/download`  body: `{ "url": "https://..." }`
- `GET  /api/publitas/download/:uuid`  → ZIP
- `POST /api/noordhoff/download`  body: multipart met `json` en/of `url`
- `GET  /api/noordhoff/download/:uuid` → ZIP
```

