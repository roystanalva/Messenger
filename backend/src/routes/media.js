const express = require('express');
const multer = require('multer');
const crypto = require('crypto');
const path = require('path');
const { authenticate, apiLimiter } = require('../middleware/auth');

const router = express.Router();
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 100 * 1024 * 1024 },
});

router.use(authenticate);
router.use(apiLimiter);

router.post('/upload', upload.single('file'), async (req, res, next) => {
  try {
    if (!req.file) {
      return res.status(400).json({ error: { code: 'INVALID_INPUT', message: 'File is required', status: 400 } });
    }

    const mediaId = crypto.randomUUID();
    const ext = path.extname(req.file.originalname) || '.bin';
    const key = `media/${mediaId}${ext}`;

    const { S3_ENDPOINT, S3_BUCKET, S3_ACCESS_KEY, S3_SECRET_KEY } = process.env;

    if (S3_ENDPOINT && S3_BUCKET && S3_ACCESS_KEY && S3_SECRET_KEY) {
      const { PutObjectCommand, S3Client } = require('@aws-sdk/client-s3');
      const s3 = new S3Client({
        endpoint: S3_ENDPOINT,
        region: 'us-east-1',
        credentials: { accessKeyId: S3_ACCESS_KEY, secretAccessKey: S3_SECRET_KEY },
      });

      await s3.send(new PutObjectCommand({
        Bucket: S3_BUCKET,
        Key: key,
        Body: req.file.buffer,
        ContentType: 'application/octet-stream',
      }));
    }

    res.status(201).json({
      media_id: mediaId,
      url: key,
      size: req.file.size,
      mime_type: req.file.mimetype,
    });
  } catch (err) {
    next(err);
  }
});

router.get('/:id', async (req, res, next) => {
  try {
    const { id } = req.params;

    res.setHeader('Content-Type', 'application/octet-stream');
    res.setHeader('Content-Disposition', 'attachment');

    const { S3_ENDPOINT, S3_BUCKET, S3_ACCESS_KEY, S3_SECRET_KEY } = process.env;

    if (S3_ENDPOINT && S3_BUCKET && S3_ACCESS_KEY && S3_SECRET_KEY) {
      const { GetObjectCommand, S3Client } = require('@aws-sdk/client-s3');
      const s3 = new S3Client({
        endpoint: S3_ENDPOINT,
        region: 'us-east-1',
        credentials: { accessKeyId: S3_ACCESS_KEY, secretAccessKey: S3_SECRET_KEY },
      });

      const result = await s3.send(new GetObjectCommand({
        Bucket: S3_BUCKET,
        Key: `media/${id}`,
      }));

      result.Body.pipe(res);
    } else {
      res.status(404).json({ error: { code: 'NOT_FOUND', message: 'Media not found', status: 404 } });
    }
  } catch (err) {
    next(err);
  }
});

module.exports = router;
