import express, { type Express } from 'express';

export function mountWebAdmin(app: Express, webDistPath: string): void {
  // frame-ancestors is only honored in an HTTP header, not in an HTML meta element.
  app.use((_req, res, next) => {
    res.append('Content-Security-Policy', "frame-ancestors 'none'");
    res.set('X-Frame-Options', 'DENY');
    res.set('X-Content-Type-Options', 'nosniff');
    next();
  });
  app.use(express.static(webDistPath));
  app.get(/^(?!\/api|\/public|\/render-heartbeat).*$/, (_req, res) => {
    // Keep hidden ancestors such as .zenhome-dev outside Express's file lookup.
    res.sendFile('index.html', { root: webDistPath });
  });
}
