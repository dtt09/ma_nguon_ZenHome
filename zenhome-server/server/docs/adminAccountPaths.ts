import { teamRoles } from '../core/adminAccounts';

const tag = ['Quản lý admin'];
const responses = {
  '400': { description: 'Dữ liệu không hợp lệ' },
  '401': { description: 'Thông tin đăng nhập sai, phiên đã hết hạn hoặc bị thu hồi' },
  '403': { description: 'Không đủ quyền' },
  '409': { description: 'Tài khoản hoặc phản hồi vừa thay đổi, cần tải lại danh sách' },
  '429': { description: 'Quá nhiều yêu cầu' },
  '503': { description: 'Dịch vụ chưa sẵn sàng' },
};
const username = { type: 'string', minLength: 3, maxLength: 23 };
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
      tags: tag, summary: 'Chủ hệ thống xem danh sách admin và phiên còn hiệu lực',
      responses: { ...responses, '200': { description: 'Danh sách tài khoản, phiên bản và các máy đang đăng nhập' } },
    },
    post: {
      tags: tag, summary: 'Chủ hệ thống tạo tài khoản admin riêng',
      requestBody: body({ username, displayName, role }),
      responses: { ...responses, '201': { description: 'Tài khoản mới và mã kích hoạt chỉ trả một lần, hiệu lực 24 giờ' } },
    },
  },
  '/api/v1/admin-accounts/{id}': {
    patch: {
      tags: tag, summary: 'Chủ hệ thống sửa quyền, khóa, cấp lại mã hoặc thu hồi phiên',
      description: 'Dùng version nhận khi tải danh sách. edit cần displayName và role. revokeSession cần sessionId của đúng tài khoản. Các thao tác khác thu hồi mọi phiên.',
      parameters: [{ in: 'path', name: 'id', required: true, schema: { type: 'string', format: 'uuid' } }],
      requestBody: body({
        operation: { type: 'string', enum: ['edit', 'lock', 'unlock', 'reset', 'revokeSession', 'revokeAll'] },
        version: { type: 'integer', minimum: 1 }, displayName, role, sessionId: { type: 'string', format: 'uuid' },
      }, ['operation', 'version']),
      responses: { ...responses, '200': { description: 'Đã cập nhật. Chỉ reset trả mã kích hoạt mới.' } },
    },
  },
  '/api/v1/admin-accounts/reports': {
    get: {
      tags: tag, summary: 'Đọc tối đa 50 phản hồi gần nhất cho Hỗ trợ và Vận hành',
      responses: { ...responses, '200': { description: 'Các trường cần thiết để hỗ trợ người dùng' } },
    },
  },
  '/api/v1/admin-accounts/reports/{id}': {
    patch: {
      tags: tag, summary: 'Cập nhật trạng thái phản hồi nếu trạng thái hiện tại vẫn khớp',
      parameters: [{ in: 'path', name: 'id', required: true, schema: { type: 'string' } }],
      requestBody: body({ expected: reportState, status: reportState }),
      responses: { ...responses, '200': { description: 'Đã cập nhật trạng thái' } },
    },
  },
  '/api/v1/auth/logout': {
    post: {
      tags: tag, summary: 'Thu hồi phiên đã dùng để xác thực yêu cầu',
      responses: { ...responses, '200': { description: 'Đã đăng xuất' } },
    },
  },
};
