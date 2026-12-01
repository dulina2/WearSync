import request from 'supertest';

const mockUserFindFirst = jest.fn();
const mockDeviceFindMany = jest.fn();
const mockDeviceFindFirst = jest.fn();
const mockDeviceCreate = jest.fn();
const mockDeviceUpdate = jest.fn();
const mockConnectionCreate = jest.fn();
const mockSyncLogCreate = jest.fn();

jest.mock('../src/config/database', () => ({
  prisma: {
    user: {
      findFirst: (...args: unknown[]) => mockUserFindFirst(...args),
    },
    device: {
      findMany: (...args: unknown[]) => mockDeviceFindMany(...args),
      findFirst: (...args: unknown[]) => mockDeviceFindFirst(...args),
      create: (...args: unknown[]) => mockDeviceCreate(...args),
      update: (...args: unknown[]) => mockDeviceUpdate(...args),
    },
    deviceConnection: {
      create: (...args: unknown[]) => mockConnectionCreate(...args),
    },
    deviceSyncLog: {
      create: (...args: unknown[]) => mockSyncLogCreate(...args),
    },
  },
  disconnectDatabase: jest.fn(),
}));

import { createApp } from '../src/app';
import { signAccessToken } from '../src/utils/jwt';

describe('Phase 11 Device Management Endpoints', () => {
  const app = createApp();
  const token = signAccessToken({
    sub: 'user-1',
    email: 'alex@example.com',
    role: 'USER',
  });

  beforeEach(() => {
    jest.clearAllMocks();
    mockUserFindFirst.mockResolvedValue({
      id: 'user-1',
      email: 'alex@example.com',
      role: 'USER',
    });
  });

  it('POST /api/devices registers a compatible wearable and logs PAIRED event', async () => {
    mockDeviceFindFirst.mockResolvedValue(null);
    mockDeviceCreate.mockResolvedValue({
      id: 'dev-1',
      userId: 'user-1',
      name: 'PulseBand BLE',
      manufacturer: 'OpenWear',
      model: 'PB-4',
      hardwareIdentifier: 'AA:BB:CC:11:22:33',
      protocol: 'BLE',
      status: 'CONNECTED',
      batteryLevel: 88,
      firmwareVersion: '1.2.0',
      lastSyncedAt: null,
    });
    mockConnectionCreate.mockResolvedValue({ id: 'conn-1' });

    const res = await request(app)
      .post('/api/devices')
      .set('Authorization', `Bearer ${token}`)
      .send({
        name: 'PulseBand BLE',
        manufacturer: 'OpenWear',
        model: 'PB-4',
        hardwareIdentifier: 'AA:BB:CC:11:22:33',
        protocol: 'BLE',
        batteryLevel: 88,
      });

    expect(res.status).toBe(201);
    expect(res.body.device.name).toBe('PulseBand BLE');
    expect(mockConnectionCreate).toHaveBeenCalledTimes(1);
  });

  it('POST /api/devices/:id/sync rejects UNSUPPORTED devices with 400', async () => {
    mockDeviceFindFirst.mockResolvedValue({
      id: 'dev-unsupported',
      userId: 'user-1',
      protocol: 'SDK',
      status: 'UNSUPPORTED',
      deletedAt: null,
    });

    const res = await request(app)
      .post('/api/devices/dev-unsupported/sync')
      .set('Authorization', `Bearer ${token}`)
      .send({});

    expect(res.status).toBe(400);
    expect(res.body.error.code).toBe('BAD_REQUEST');
  });

  it('GET /api/devices returns devices belonging to the authenticated user', async () => {
    mockDeviceFindMany.mockResolvedValue([
      {
        id: 'dev-1',
        userId: 'user-1',
        name: 'PulseBand BLE',
        manufacturer: 'OpenWear',
        model: 'PB-4',
        hardwareIdentifier: 'AA:BB:CC:11:22:33',
        protocol: 'BLE',
        status: 'CONNECTED',
        batteryLevel: 88,
        firmwareVersion: '1.2.0',
        lastSyncedAt: null,
      },
    ]);

    const res = await request(app)
      .get('/api/devices')
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.devices).toHaveLength(1);
    expect(mockDeviceFindMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: 'user-1', deletedAt: null },
      }),
    );
  });

  it('GET /api/devices/:id returns 404 when device does not exist for user', async () => {
    mockDeviceFindFirst.mockResolvedValue(null);

    const res = await request(app)
      .get('/api/devices/nonexistent-id')
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(404);
  });

  it('POST /api/devices/:id/sync records syncLog and updates lastSyncedAt for compatible device', async () => {
    mockDeviceFindFirst.mockResolvedValue({
      id: 'dev-1',
      userId: 'user-1',
      protocol: 'HEALTH_CONNECT',
      status: 'DISCONNECTED',
      deletedAt: null,
    });
    mockSyncLogCreate.mockResolvedValue({
      id: 'sync-1',
      deviceId: 'dev-1',
      dataSource: 'HEALTH_CONNECT',
      status: 'SUCCESS',
      recordsSynced: 42,
    });
    mockDeviceUpdate.mockResolvedValue({
      id: 'dev-1',
      status: 'CONNECTED',
      lastSyncedAt: '2026-12-01T00:00:00.000Z',
    });

    const res = await request(app)
      .post('/api/devices/dev-1/sync')
      .set('Authorization', `Bearer ${token}`)
      .send({ recordsSynced: 42, status: 'SUCCESS' });

    expect(res.status).toBe(200);
    expect(res.body.device.status).toBe('CONNECTED');
    expect(res.body.syncLog.recordsSynced).toBe(42);
  });

  it('POST /api/devices/:id/disconnect updates status to DISCONNECTED', async () => {
    mockDeviceFindFirst.mockResolvedValue({
      id: 'dev-1',
      userId: 'user-1',
      status: 'CONNECTED',
      deletedAt: null,
    });
    mockDeviceUpdate.mockResolvedValue({
      id: 'dev-1',
      status: 'DISCONNECTED',
    });
    mockConnectionCreate.mockResolvedValue({ id: 'conn-2' });

    const res = await request(app)
      .post('/api/devices/dev-1/disconnect')
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.device.status).toBe('DISCONNECTED');
  });

  it('DELETE /api/devices/:id soft-deletes owned device', async () => {
    mockDeviceFindFirst.mockResolvedValue({
      id: 'dev-1',
      userId: 'user-1',
      deletedAt: null,
    });
    mockDeviceUpdate.mockResolvedValue({ id: 'dev-1' });

    const res = await request(app)
      .delete('/api/devices/dev-1')
      .set('Authorization', `Bearer ${token}`);

    expect(res.status).toBe(200);
    expect(res.body.message).toBe('Device removed');
    expect(mockDeviceUpdate).toHaveBeenCalledTimes(1);
  });
});
