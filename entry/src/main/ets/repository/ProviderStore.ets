import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { SavedProvider } from '../model/Provider';

// The endpoint and key form one encrypted record. A saved key can never be
// silently reused with a changed endpoint. No fallback to Preferences.
export class ProviderStore {
  private query(): asset.AssetMap {
    const query: asset.AssetMap = new Map<asset.Tag, asset.Value>();
    query.set(asset.Tag.ALIAS, new util.TextEncoder().encodeInto('skyjournal.provider.v1'));
    return query;
  }

  async save(config: SavedProvider): Promise<void> {
    const record = this.query();
    record.set(asset.Tag.SECRET, new util.TextEncoder().encodeInto(config.encode()));
    record.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_UNLOCKED);
    record.set(asset.Tag.SYNC_TYPE, asset.SyncType.NEVER);
    record.set(asset.Tag.CONFLICT_RESOLUTION, asset.ConflictResolution.OVERWRITE);
    try {
      await asset.add(record);
    } catch {
      throw new Error('安全存储写入失败');
    }
  }

  async read(): Promise<SavedProvider | undefined> {
    const query = this.query();
    query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
    try {
      const records = await asset.query(query);
      if (!records.length) return undefined;
      const bytes = records[0].get(asset.Tag.SECRET) as Uint8Array;
      return SavedProvider.decode(util.TextDecoder.create('utf-8').decodeToString(bytes));
    } catch (err) {
      if (err.code === asset.ErrorCode.NOT_FOUND) return undefined;
      throw new Error('无法读取本机安全凭据');
    }
  }

  async forget(): Promise<void> {
    try {
      await asset.remove(this.query());
    } catch (err) {
      if (err.code !== asset.ErrorCode.NOT_FOUND) throw new Error('安全存储移除失败');
    }
  }
}
