import { observeActivity, membershipAction } from '../../middlewares/adminActivity';
import { Router, Request, Response } from 'express';
import { db, findUser } from '../../utils/firestoreHelper';
import { addLog } from '../../zenhomeState';
import { requireAdminAuth, requireAuth, checkOwnerOrAdminPermission, checkUserPermission } from '../../middlewares/auth';
import { HomeError, changeMembership, deleteSubHome, sharedHomeConfig, validHomeDocumentId } from '../../core/homeMembership';

export const usersRouter = Router();

function homeFailure(res: Response, error: unknown) {
  if (error instanceof HomeError) return res.status(error.status).json({ success: false, error: error.message });
  console.error('[HOME]', error);
  return res.status(503).json({ success: false, error: 'Chưa thể đồng bộ với máy chủ. Vui lòng thử lại.' });
}

usersRouter.get('/:homeId/membership', requireAuth, async (req, res) => {
  try {
    const actor = req.user!;
    const homeId = String(req.params.homeId);
    if (!validHomeDocumentId(homeId)) throw new HomeError(400, 'Mã nhà không hợp lệ.');
    if (!actor.accountId) throw new HomeError(403, 'Không xác định được tài khoản chính.');
    const users = db.collection('users');
    const profileRead = users.doc(actor.accountId).get();
    const [profile, home] = await Promise.all([profileRead,
      actor.accountId === homeId ? profileRead : users.doc(homeId).get()]);
    const p = profile.data();
    const h = home.data();
    if (!p || p.uid !== actor.uid || p.isSubHome === true) throw new HomeError(403, 'Tài khoản đã thay đổi.');
    if (!h) throw new HomeError(404, 'Không tìm thấy ngôi nhà.');
    const owner = h.uid === actor.uid;
    if (!owner && !checkUserPermission({ user: { ...actor, role: 'user' } }, { id: home.id, data: h })) {
      throw new HomeError(403, 'Không có quyền truy cập nhà.');
    }
    const roster: Record<string, unknown> = {};
    if (owner) {
      for (const key of ['sentInvitations', 'sharedWith', 'disabledMembers', 'memberRoles', 'automationEditors', 'memberDevicePermissions']) {
        if (h[key] !== undefined) roster[key] = h[key];
      }
    }
    res.json({ username: profile.id, owner, pendingInvitations: p.pendingInvitations ?? [], roster });
  } catch (error) { homeFailure(res, error); }
});

usersRouter.post('/:homeId/membership', observeActivity(membershipAction), requireAuth, async (req, res) => {
  try {
    await changeMembership(db, String(req.params.homeId), req.user!.uid, req.body?.action, req.body?.username, req.user!.accountId);
    res.json({ success: true });
  } catch (error) { homeFailure(res, error); }
});

usersRouter.post('/:homeId/delete-subhome', observeActivity('home.delete'), requireAuth, async (req, res) => {
  try {
    await deleteSubHome(db, String(req.params.homeId), req.user!.uid);
    res.json({ success: true });
  } catch (error) { homeFailure(res, error); }
});

usersRouter.get('/:homeId/shared-config', requireAuth, async (req, res) => {
  try {
    const id = String(req.params.homeId);
    if (!validHomeDocumentId(id)) throw new HomeError(400, 'Mã nhà không hợp lệ.');
    const snapshot = await db.collection('users').doc(id).get();
    if (!snapshot.exists) throw new HomeError(404, 'Không tìm thấy nhà.');
    res.set('Cache-Control', 'no-store').json({ success: true,
      data: sharedHomeConfig(req.user!, { id, ref: snapshot.ref, data: snapshot.data() }) });
  } catch (error) { homeFailure(res, error); }
});

/**
 * @route   GET /api/v1/users
 * @desc    Lấy danh sách tất cả tài khoản người dùng thực tế trong hệ thống Firestore (Yêu cầu Admin Auth)
 */
usersRouter.get('/', requireAdminAuth, async (req: Request, res: Response) => {
  try {
    const snap = await db.collection('users').get();
    const users = snap.docs.map(doc => {
      const data = doc.data();
      const devices = Array.isArray(data.devices) ? data.devices : [];
      return {
        id: doc.id,
        homeKind: data.isSubHome === true ? 'secondary' : 'primary',
        uid: data.uid || null,
        displayName: data.displayName || doc.id,
        email: data.email || null,
        phoneNumber: data.phoneNumber || null,
        macAddress: data.macAddress || null,
        deviceCount: devices.length,
        devices: devices.map((d: any) => ({ id: d.id, name: d.name, room: d.room })),
        birthday: data.birthday || null,
        createdAt: data.createdAt || null,
      };
    });

    res.json({
      success: true,
      totalUsers: users.length,
      totalAccounts: new Set(users.map(home => home.uid).filter(Boolean)).size,
      totalHomes: users.length,
      users,
      timestamp: new Date().toISOString(),
    });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

/**
 * @route   GET /api/v1/users/:userId
 * @desc    Lấy hồ sơ chi tiết người dùng và danh sách phiên đăng nhập (sessions) từ Firestore (Yêu cầu xác thực tài khoản)
 */
usersRouter.get('/:userId', requireAuth, async (req: Request, res: Response) => {
  try {
    const userId = String(req.params.userId);
    const user = await findUser(userId);

    if (!user) {
      return res.status(404).json({
        success: false,
        error: `Không tìm thấy tài khoản người dùng '${userId}' trong cơ sở dữ liệu.`,
      });
    }

    // Kiểm tra quyền sở hữu (Chống lỗ hổng IDOR/BOLA)
    if (!checkOwnerOrAdminPermission(req, user)) {
      return res.status(403).json({
        success: false,
        error: 'Forbidden: Bạn không có quyền truy cập thông tin của tài khoản người dùng khác.',
      });
    }

    const userData = user.data;
    const devices = Array.isArray(userData.devices) ? userData.devices : [];

    // Lấy các phiên đăng nhập di động thực tế từ subcollection 'sessions'
    let sessions: any[] = [];
    try {
      const sessSnap = await user.ref.collection('sessions').get();
      sessions = sessSnap.docs.map((s: any) => ({
        sessionId: s.id,
        ...s.data(),
      }));
    } catch (err) {
      // Bỏ qua nếu chưa có subcollection
    }

    res.json({
      success: true,
      data: {
        id: user.id,
        homeKind: userData.isSubHome === true ? 'secondary' : 'primary',
        uid: userData.uid || null,
        displayName: userData.displayName || user.id,
        email: userData.email || null,
        phoneNumber: userData.phoneNumber || null,
        macAddress: userData.macAddress || null,
        birthday: userData.birthday || null,
        totalDevices: devices.length,
        devices: devices.map((d: any) => ({ id: d.id, name: d.name, room: d.room })),
        totalSessions: sessions.length,
        sessions,
        createdAt: userData.createdAt || null,
      },
      timestamp: new Date().toISOString(),
    });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});

/**
 * @route   PUT /api/v1/users/:userId
 * @desc    Cập nhật thông tin hồ sơ người dùng trong Firestore (Yêu cầu xác thực tài khoản)
 */
usersRouter.put('/:userId', observeActivity('home.update'), requireAuth, async (req: Request, res: Response) => {
  try {
    const userId = String(req.params.userId);
    const { displayName, phoneNumber, birthday, language } = req.body;
    if ('macAddress' in req.body || 'hubBindingId' in req.body) {
      return res.status(400).json({ success: false, error: 'Sử dụng chức năng ghép nối Hub để thay đổi liên kết phần cứng.' });
    }

    const user = await findUser(userId);

    if (!user) {
      return res.status(404).json({
        success: false,
        error: `Không tìm thấy tài khoản người dùng '${userId}' trong cơ sở dữ liệu.`,
      });
    }

    // Kiểm tra quyền sở hữu (Chống lỗ hổng IDOR/BOLA)
    if (!checkOwnerOrAdminPermission(req, user)) {
      return res.status(403).json({
        success: false,
        error: 'Forbidden: Bạn không có quyền chỉnh sửa hồ sơ của người dùng khác.',
      });
    }

    const updates: any = { updatedAt: new Date().toISOString() };
    if (displayName !== undefined) updates.displayName = displayName.trim();
    if (phoneNumber !== undefined) updates.phoneNumber = phoneNumber.trim();
    if (birthday !== undefined) updates.birthday = birthday.trim();
    if (language !== undefined) {
      const normalizedLang = String(language).trim().toLowerCase();
      if (normalizedLang === 'vi' || normalizedLang === 'en') {
        updates.language = normalizedLang;
      }
    }

    await user.ref.update(updates);

    addLog('[BACKEND]', `Cập nhật hồ sơ người dùng [${user.id}] trong Firestore.`, 'info');

    res.json({
      success: true,
      message: `Đã cập nhật hồ sơ người dùng '${user.id}' thành công!`,
      data: {
        id: user.id,
        ...user.data,
        ...updates,
      },
      timestamp: new Date().toISOString(),
    });
  } catch (error: any) {
    res.status(500).json({ success: false, error: error.message });
  }
});
