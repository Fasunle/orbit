import type { AppSetting } from '../../database/models';
import { SETTINGS } from './settings.registry';
import { SettingsService } from './settings.service';

function serviceWith(rows: Array<{ key: string; value: unknown }>) {
  const model = {
    findAll: jest.fn(() => Promise.resolve(rows)),
    upsert: jest.fn(() => Promise.resolve([{}, true])),
  };
  return { service: new SettingsService(model as unknown as typeof AppSetting), model };
}

describe('SettingsService', () => {
  it('returns registry defaults for missing keys', async () => {
    const { service } = serviceWith([]);
    await expect(service.get('photos.max')).resolves.toBe(SETTINGS['photos.max'].default);
  });

  it('returns stored values that match the schema', async () => {
    const { service } = serviceWith([{ key: 'photos.max', value: 4 }]);
    await expect(service.get('photos.max')).resolves.toBe(4);
  });

  it('falls back to the default for invalid stored values', async () => {
    const { service } = serviceWith([{ key: 'photos.max', value: 'lots' }]);
    await expect(service.get('photos.max')).resolves.toBe(SETTINGS['photos.max'].default);
  });

  it('caches reads until invalidated or written', async () => {
    const { service, model } = serviceWith([]);
    await service.get('photos.max');
    await service.get('photos.min_live');
    expect(model.findAll).toHaveBeenCalledTimes(1);

    service.invalidate();
    await service.get('photos.max');
    expect(model.findAll).toHaveBeenCalledTimes(2);

    await service.set('photos.max', 5, { adminId: 'admin-1' });
    await service.get('photos.max');
    expect(model.findAll).toHaveBeenCalledTimes(3);
  });

  it('validates values before writing them', async () => {
    const { service, model } = serviceWith([]);
    await service.set('photos.max', 5);
    expect(model.upsert).toHaveBeenCalledWith(
      expect.objectContaining({ key: 'photos.max', value: 5, updatedBy: null }),
      expect.anything(),
    );
    await expect(service.set('photos.max', -1 as never)).rejects.toThrow();
  });

  it('lists every registered setting', async () => {
    const { service } = serviceWith([]);
    expect(Object.keys(await service.all()).sort()).toEqual(Object.keys(SETTINGS).sort());
  });
});
