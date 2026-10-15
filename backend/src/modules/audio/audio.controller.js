const fs = require('fs');
const audioService = require('./audio.service');

async function uploadAudio(req, res, next) {
  try {
    const asset = await audioService.saveAudio(req.file, req.user._id);
    res.status(201).json({
      success: true,
      data: {
        audioAsset: asset,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function streamAudio(req, res, next) {
  try {
    const { id } = req.params;
    const { asset, filePath } = await audioService.getAudioForStream(id);

    const stat = fs.statSync(filePath);
    const fileSize = stat.size;
    const range = req.headers.range;

    // Support HTTP Range requests for audio seeking in players
    if (range) {
      const parts = range.replace(/bytes=/, '').split('-');
      const start = parseInt(parts[0], 10);
      const end = parts[1] ? parseInt(parts[1], 10) : fileSize - 1;
      const chunksize = end - start + 1;
      const file = fs.createReadStream(filePath, { start, end });

      const head = {
        'Content-Range': `bytes ${start}-${end}/${fileSize}`,
        'Accept-Ranges': 'bytes',
        'Content-Length': chunksize,
        'Content-Type': asset.mimeType,
      };

      res.writeHead(206, head);
      file.pipe(res);
    } else {
      const head = {
        'Content-Length': fileSize,
        'Content-Type': asset.mimeType,
        'Accept-Ranges': 'bytes',
      };
      res.writeHead(200, head);
      fs.createReadStream(filePath).pipe(res);
    }
  } catch (error) {
    next(error);
  }
}

module.exports = {
  uploadAudio,
  streamAudio,
};
