import { Router, type RequestHandler, type Response } from 'express';
import { basename, dirname } from 'node:path';
import { observeActivity } from '../middlewares/adminActivity';
import { BackupFileError, type BackupPreview } from '../core/backupSnapshot';

interface BackupTransfers {
  authorize: RequestHandler;
  limitRestore: RequestHandler;
  fileFor: (id: string) => string | null;
  preview: (id: string) => Promise<BackupPreview>;
  restore: (id: string, revision?: string) => Promise<{ success: boolean }>;
  observe?: typeof observeActivity;
}

function fileError(res: Response, error: unknown, fallback: string) {
  if (error instanceof BackupFileError) {
    res.status(error.status).json({ success: false, error: error.message });
    return;
  }
  res.status(500).json({ success: false, error: fallback });
}

// Both API versions expose the same handlers as soon as the router is mounted.
export function createBackupTransfers({
  authorize, limitRestore, fileFor, preview, restore, observe = observeActivity,
}: BackupTransfers) {
  const router = Router();
  let restoring = false;
  router.get('/download/:backupId', authorize, observe('backup.download'), (req, res) => {
    const file = fileFor(String(req.params.backupId));
    if (!file) {
      res.status(404).json({ success: false, error: 'Không tìm thấy tệp sao lưu trên đĩa.' });
      return;
    }
    // Resolve only the already selected filename under its directory. A dev
    // worktree may itself be under .zenhome-dev, outside the download root.
    res.download(basename(file), basename(file), { root: dirname(file), dotfiles: 'deny' }, error => {
      if (!error) return;
      if (res.headersSent) { res.destroy(); return; }
      const missing = ('code' in error && error.code === 'ENOENT') || ('status' in error && error.status === 404);
      res.status(missing ? 404 : 500).json({ success: false, error: 'Không thể tải tệp sao lưu.' });
    });
  });
  router.get('/preview/:backupId', authorize, limitRestore, observe('backup.preview'), async (req, res) => {
    try {
      res.json({ success: true, preview: await preview(String(req.params.backupId)) });
    } catch (error) {
      fileError(res, error, 'Không thể đọc tệp sao lưu.');
    }
  });
  router.post('/restore/:backupId', authorize, limitRestore, observe('backup.restore'), async (req, res) => {
    // Keep older clients working. WebAdmin submits the revision shown in the confirmation dialog.
    const revision = req.body?.revision;
    if (revision !== undefined && (typeof revision !== 'string' || !/^[0-9a-f]{64}$/.test(revision))) {
      res.status(400).json({ success: false, error: 'Mã phiên bản tệp không hợp lệ.' });
      return;
    }
    if (restoring) {
      res.status(423).json({ success: false, error: 'Máy chủ đang khôi phục dữ liệu.' });
      return;
    }
    restoring = true;
    try {
      const result = await restore(String(req.params.backupId), revision);
      res.status(result.success ? 200 : 500).json(result);
    } catch (error) {
      fileError(res, error, 'Không thể xác nhận đã khôi phục hoàn tất. Hãy kiểm tra dữ liệu trước khi thử lại.');
    } finally {
      restoring = false;
    }
  });
  return router;
}
