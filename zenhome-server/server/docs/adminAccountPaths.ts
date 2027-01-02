import { permissionNames, teamRoles } from '../core/adminAccounts';

const tag = ['Quản lý admin'];
const responses = {
  '400': { description: 'Dữ liệu không hợp lệ' },
  '401': { description: 'Thông tin đăng nhập sai, phiên đã hết hạn hoặc bị thu hồi' },
  '403': { description: 'Không đủ quyền' },
  '409': { description: 'Tài khoản hoặc phản hồi vừa thay đổi, cần tải lại danh sách' },
  '429': { description: 'Quá nhiều yêu cầu' },
  '503': { description: 'Dịch vụ chưa sẵn sàng' },
};
const username = { type: 'string', minLength: 3, maxLength: 23, description: 'Tên đăng nhập duy nhất, cố định từ khi tạo.' };
const permissions = {
  type: 'array', uniqueItems: true, items: { type: 'string', enum: permissionNames },
  description: 'Chỉ trong phạm vi vai trò. Quyền thay đổi phản hồi và tạo sao lưu cần quyền đọc tương ứng. Mảng rỗng chỉ giữ quyền cơ bản.',
};
const canManageAdmins = {
  type: 'boolean', description: 'Chỉ chủ hệ thống được chỉ định hoặc hạ cấp admin cấp cao. Tài khoản mới mặc định không có quyền này.',
};
const approval = {
  in: 'header', name: 'X-ZenHome-Approval', required: false, schema: { type: 'string', minLength: 43, maxLength: 43 },
  description: 'Chỉ khi gửi lại đúng thao tác sau xác thực. Mã có hiệu lực một lần trong 45 giây.',
};
const gated = {
  ...responses,
  '428': { description: 'Cần xác thực lại. Dùng challenge với POST /api/v1/auth/confirm trong vòng 120 giây.' },
};
const displayName = { type: 'string', maxLength: 64 };
const role = { type: 'string', enum: teamRoles };
const password = { type: 'string', format: 'password', maxLength: 128, writeOnly: true };
const newPassword = { ...password, minLength: 12 };
const reportState = { type: 'string', enum: ['open', 'investigating', 'resolved'] };
const body = (properties: Record<string, unknown>, required = Object.keys(properties)) => ({
  required: true,
  content: { 'application/json': { schema: { type: 'object', required, properties } } },
});

export const adminAccountPaths = {
  '/api/v1/auth/confirm': {
    post: {
      tags: tag, summary: 'Xác thực lại đúng phiên và thao tác',
      description: 'Gửi challenge từ phản hồi 428 cùng mật khẩu theo mode hoặc response WebAuthn. Với scope read, gửi lại truy vấn trong 5 phút. Với scope once, gửi lại nguyên phương thức, URL và nội dung với X-ZenHome-Approval được cấp. Không tự gửi lại yêu cầu ghi khi mất kết nối.',
      requestBody: body({
        challenge: { type: 'string', minLength: 43, maxLength: 43 },
        password: { ...password, maxLength: 1024 }, response: { type: 'object', writeOnly: true },
      }, ['challenge']),
      responses: {
        ...responses,
        '200': { description: 'Trả scope, expiresAt và approval nếu cần xác nhận một lần.' },
        '409': { description: 'Yêu cầu hết hạn, sai phiên hoặc đã được dùng.' },
      },
    },
  },
  '/api/v1/admin-accounts/login': {
    post: {
      tags: tag, security: [], summary: 'Đăng nhập hoặc kích hoạt tài khoản admin riêng',
      description: 'Gửi mã kích hoạt vào password. Khi changeRequired là true, gửi lại cùng newPassword. Đăng nhập xong dùng token trong Authorization Bearer. Thời hạn 15 phút.',
      requestBody: body({ username, password, newPassword, machineName: { type: 'string', maxLength: 28 } }, ['username', 'password']),
      responses: { ...responses, '200': { description: 'Yêu cầu đặt mật khẩu mới hoặc trả token, tài khoản, mã tham chiếu và thời điểm hết hạn' } },
    },
  },
  '/api/v1/admin-accounts/me': {
    get: {
      tags: tag, summary: 'Kiểm tra phiên chủ hệ thống hoặc tài khoản riêng',
      responses: { ...responses, '200': { description: 'Quyền, mã tham chiếu máy và thời điểm hết hạn của phiên hiện tại' } },
    },
  },
  '/api/v1/admin-accounts/password': {
    post: {
      tags: tag, summary: 'Đổi mật khẩu tài khoản đang đăng nhập và thu hồi mọi phiên',
      requestBody: body({ password, newPassword }),
      responses: { ...responses, '200': { description: 'Đã đổi mật khẩu, cần đăng nhập lại' } },
    },
  },
  '/api/v1/admin-accounts': {
    get: {
      tags: tag, summary: 'Xem admin và các phiên còn hiệu lực trong phạm vi quản lý',
      description: 'Chủ hệ thống thấy mọi admin riêng. Admin cấp cao chỉ thấy admin thường có vai trò và quyền thuộc phạm vi được giao. canAppoint chỉ đúng với chủ hệ thống.',
      responses: { ...gated, '200': { description: 'Danh sách tài khoản, phiên bản và các máy đang đăng nhập' } },
    },
    post: {
      tags: tag, summary: 'Chủ hệ thống hoặc admin cấp cao đặt tên và tạo tài khoản admin',
      parameters: [approval],
      requestBody: body({ username, displayName, role, permissions, canManageAdmins }, ['username', 'displayName', 'role']),
      responses: { ...gated, '201': { description: 'Tài khoản mới và mã kích hoạt chỉ trả một lần, hiệu lực 24 giờ' } },
    },
  },
  '/api/v1/admin-accounts/{id}': {
    patch: {
      tags: tag, summary: 'Sửa quyền, khóa, cấp lại mã hoặc thu hồi phiên trong phạm vi quản lý',
      description: 'Dùng version khi tải danh sách và expectedUsername để đối chiếu. Không gửi username. edit cần displayName và role. revokeSession cần sessionId. Thay đổi quyền kết thúc mọi phiên. Bổ nhiệm cấp cao vô hiệu hóa mật khẩu và mã cũ.',
      parameters: [approval, { in: 'path', name: 'id', required: true, schema: { type: 'string', format: 'uuid' } }],
      requestBody: body({
        operation: { type: 'string', enum: ['edit', 'lock', 'unlock', 'reset', 'revokeSession', 'revokeAll'] },
        version: { type: 'integer', minimum: 1 }, expectedUsername: username, displayName, role, permissions, canManageAdmins, sessionId: { type: 'string', format: 'uuid' },
      }, ['operation', 'version']),
      responses: { ...gated, '200': { description: 'Đã cập nhật. Cấp lại mã và bổ nhiệm cấp cao trả mã kích hoạt mới một lần.' } },
    },
  },
  '/api/v1/admin-accounts/reports': {
    get: {
      tags: tag, summary: 'Đọc tối đa 50 phản hồi gần nhất cho Hỗ trợ và Vận hành',
      responses: { ...gated, '200': { description: 'Các trường cần thiết để hỗ trợ người dùng' } },
    },
  },
  '/api/v1/admin-accounts/reports/{id}': {
    patch: {
      tags: tag, summary: 'Cập nhật trạng thái phản hồi nếu trạng thái hiện tại vẫn khớp',
      parameters: [approval, { in: 'path', name: 'id', required: true, schema: { type: 'string' } }],
      requestBody: body({ expected: reportState, status: reportState }),
      responses: { ...gated, '200': { description: 'Đã cập nhật trạng thái' } },
    },
  },
  '/api/v1/auth/logout': {
    post: {
      tags: tag, summary: 'Thu hồi phiên đã dùng để xác thực yêu cầu',
      responses: { ...responses, '200': { description: 'Đã đăng xuất' } },
    },
  },
};
