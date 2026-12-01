import { DataSource, DeviceConnectionEventType, DeviceProtocol, DeviceStatus, SyncStatus } from '@prisma/client';

import { prisma } from '../config/database';
import { ApiError } from '../utils/apiError';

export interface CreateDeviceInput {
  name: string;
  manufacturer: string;
  model: string;
  hardwareIdentifier: string;
  protocol: DeviceProtocol;
  status?: DeviceStatus;
  batteryLevel?: number | null;
  firmwareVersion?: string | null;
}

export interface UpdateDeviceInput {
  name?: string;
  status?: DeviceStatus;
  batteryLevel?: number | null;
  firmwareVersion?: string | null;
}

export interface SyncDeviceInput {
  dataSource?: DataSource;
  recordsSynced?: number;
  status?: 'SUCCESS' | 'PARTIAL' | 'FAILED';
  errorDetail?: string;
}

function defaultSourceForProtocol(protocol: DeviceProtocol): DataSource {
  switch (protocol) {
    case DeviceProtocol.BLE:
      return DataSource.BLE_GATT;
    case DeviceProtocol.HEALTH_CONNECT:
      return DataSource.HEALTH_CONNECT;
    case DeviceProtocol.HEALTHKIT:
      return DataSource.HEALTHKIT;
    case DeviceProtocol.SDK:
      return DataSource.MANUFACTURER_SDK;
    case DeviceProtocol.DEMO:
      return DataSource.DEMO;
  }
}

export const deviceService = {
  async listDevices(userId: string) {
    return prisma.device.findMany({
      where: { userId, deletedAt: null },
      orderBy: [{ status: 'asc' }, { updatedAt: 'desc' }],
    });
  },

  async createDevice(userId: string, input: CreateDeviceInput) {
    const existing = await prisma.device.findFirst({
      where: {
        userId,
        hardwareIdentifier: input.hardwareIdentifier,
      },
    });

    if (existing && existing.deletedAt === null) {
      throw ApiError.conflict('This wearable device is already registered to your account');
    }

    const initialStatus = input.status ?? DeviceStatus.CONNECTED;

    if (existing && existing.deletedAt !== null) {
      const restored = await prisma.device.update({
        where: { id: existing.id },
        data: {
          name: input.name,
          manufacturer: input.manufacturer,
          model: input.model,
          protocol: input.protocol,
          status: initialStatus,
          batteryLevel: input.batteryLevel ?? null,
          firmwareVersion: input.firmwareVersion ?? null,
          deletedAt: null,
        },
      });
      await prisma.deviceConnection.create({
        data: {
          deviceId: restored.id,
          userId,
          eventType: DeviceConnectionEventType.RECONNECTED,
        },
      });
      return restored;
    }

    const created = await prisma.device.create({
      data: {
        userId,
        name: input.name,
        manufacturer: input.manufacturer,
        model: input.model,
        hardwareIdentifier: input.hardwareIdentifier,
        protocol: input.protocol,
        status: initialStatus,
        batteryLevel: input.batteryLevel ?? null,
        firmwareVersion: input.firmwareVersion ?? null,
      },
    });

    await prisma.deviceConnection.create({
      data: {
        deviceId: created.id,
        userId,
        eventType: DeviceConnectionEventType.PAIRED,
      },
    });

    return created;
  },

  async getDeviceById(userId: string, deviceId: string) {
    const device = await prisma.device.findFirst({
      where: { id: deviceId, userId, deletedAt: null },
      include: {
        connections: {
          orderBy: { occurredAt: 'desc' },
          take: 15,
        },
        syncLogs: {
          orderBy: { startedAt: 'desc' },
          take: 15,
        },
      },
    });

    if (!device) {
      throw ApiError.notFound('Wearable device not found');
    }
    return device;
  },

  async updateDevice(userId: string, deviceId: string, input: UpdateDeviceInput) {
    const device = await prisma.device.findFirst({
      where: { id: deviceId, userId, deletedAt: null },
    });
    if (!device) {
      throw ApiError.notFound('Wearable device not found');
    }

    const updated = await prisma.device.update({
      where: { id: device.id },
      data: {
        ...(input.name !== undefined ? { name: input.name } : {}),
        ...(input.status !== undefined ? { status: input.status } : {}),
        ...(input.batteryLevel !== undefined ? { batteryLevel: input.batteryLevel } : {}),
        ...(input.firmwareVersion !== undefined
          ? { firmwareVersion: input.firmwareVersion }
          : {}),
      },
    });

    if (input.status === DeviceStatus.CONNECTED && device.status !== DeviceStatus.CONNECTED) {
      await prisma.deviceConnection.create({
        data: {
          deviceId: device.id,
          userId,
          eventType: DeviceConnectionEventType.CONNECTED,
        },
      });
    }

    return updated;
  },

  async deleteDevice(userId: string, deviceId: string) {
    const device = await prisma.device.findFirst({
      where: { id: deviceId, userId, deletedAt: null },
    });
    if (!device) {
      throw ApiError.notFound('Wearable device not found');
    }

    await prisma.device.update({
      where: { id: device.id },
      data: {
        status: DeviceStatus.DISCONNECTED,
        deletedAt: new Date(),
      },
    });
  },

  async disconnectDevice(userId: string, deviceId: string) {
    const device = await prisma.device.findFirst({
      where: { id: deviceId, userId, deletedAt: null },
    });
    if (!device) {
      throw ApiError.notFound('Wearable device not found');
    }

    const updated = await prisma.device.update({
      where: { id: device.id },
      data: { status: DeviceStatus.DISCONNECTED },
    });

    await prisma.deviceConnection.create({
      data: {
        deviceId: device.id,
        userId,
        eventType: DeviceConnectionEventType.DISCONNECTED,
      },
    });

    return updated;
  },

  async syncDevice(userId: string, deviceId: string, input: SyncDeviceInput) {
    const device = await prisma.device.findFirst({
      where: { id: deviceId, userId, deletedAt: null },
    });
    if (!device) {
      throw ApiError.notFound('Wearable device not found');
    }

    if (device.status === DeviceStatus.UNSUPPORTED) {
      throw ApiError.badRequest(
        'This device uses an unsupported protocol and cannot be synchronized directly.',
      );
    }

    const now = new Date();
    const syncStatus: SyncStatus =
      input.status === 'FAILED'
        ? SyncStatus.FAILED
        : input.status === 'PARTIAL'
          ? SyncStatus.PARTIAL
          : SyncStatus.SUCCESS;

    const dataSource = input.dataSource ?? defaultSourceForProtocol(device.protocol);

    const syncLog = await prisma.deviceSyncLog.create({
      data: {
        deviceId: device.id,
        userId,
        dataSource,
        status: syncStatus,
        recordsSynced: input.recordsSynced ?? 0,
        errorDetail: input.errorDetail ?? null,
        startedAt: now,
        completedAt: now,
      },
    });

    const updatedDevice = await prisma.device.update({
      where: { id: device.id },
      data: {
        status: syncStatus === SyncStatus.FAILED ? DeviceStatus.FAILED : DeviceStatus.CONNECTED,
        ...(syncStatus !== SyncStatus.FAILED ? { lastSyncedAt: now } : {}),
      },
    });

    return { device: updatedDevice, syncLog };
  },
};
