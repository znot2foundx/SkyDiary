import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { util } from '@kit.ArkTS';

// Never persist the picker's temporary URI. Re-encode pixels without the source metadata.
export async function pickPhoto(): Promise<string> {
  try {
    const options = new photoAccessHelper.PhotoSelectOptions();
    options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
    options.maxSelectNumber = 1;
    const result = await new photoAccessHelper.PhotoViewPicker().select(options);
    if (!result.photoUris.length) return '';
    const file = await fileIo.open(result.photoUris[0], fileIo.OpenMode.READ_ONLY);
    try {
      const source = image.createImageSource(file.fd);
      try {
        const info = await source.getImageInfo();
        const scale = Math.min(1, 1280 / Math.max(info.size.width, info.size.height));
        const pixels = await source.createPixelMap({ desiredSize: {
          width: Math.max(1, Math.round(info.size.width * scale)),
          height: Math.max(1, Math.round(info.size.height * scale))
        } });
        try {
          const packer = image.createImagePacker();
          try {
            const data = await packer.packToData(pixels, { format: 'image/jpeg', quality: 78 });
            if (!data.byteLength || data.byteLength > 900000) throw new Error('图片过大');
            return 'data:image/jpeg;base64,' + await new util.Base64Helper().encodeToString(new Uint8Array(data));
          } finally {
            await packer.release();
          }
        } finally {
          await pixels.release();
        }
      } finally {
        await source.release();
      }
    } finally {
      await fileIo.close(file);
    }
  } catch {
    throw new Error('导入照片失败');
  }
}
