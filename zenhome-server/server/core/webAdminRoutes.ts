import express, { type Express } from 'express';

export function mountWebAdmin(app: Express, webDistPath: string): void {
  app.use(express.static(webDistPath));
  app.get(/^(?!\/api|\/public|\/render-heartbeat).*$/, (_req, res) => {
    // Keep hidden ancestors such as .zenhome-dev outside Express's file lookup.
    res.sendFile('index.html', { root: webDistPath });
  });
}
