# WearSync Backend (Express.js + TypeScript)

## 1. Setup & Environment Variables

```bash
cp .env.example .env
npm install
```

## 2. Development, Build & Test Commands

```bash
# Type-check without emitting build artifacts
npm run lint

# Run Jest + Supertest integration tests
npm test

# Compile TypeScript to dist/
npm run build

# Start development server with live reload
npm run dev
```

## 3. Initial Endpoints (Phase 6)
- `GET /api/health` — Service health readiness check.
- `GET /api/docs` — Interactive Swagger/OpenAPI UI.
- `GET /api/docs.json` — Raw OpenAPI 3.0 JSON specification.
