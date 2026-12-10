const { S3Client } = require("@aws-sdk/client-s3");
const { DynamoDBClient } = require("@aws-sdk/client-dynamodb");
const { DynamoDBDocumentClient } = require("@aws-sdk/lib-dynamodb");

// Credentials come from Key Vault references, never from code.
const config = {
  region: process.env.AWS_REGION_NAME,
  credentials: {
    accessKeyId: process.env.AWS_KEY_ID,
    secretAccessKey: process.env.AWS_SECRET_KEY,
  },
};

const s3 = new S3Client(config);
const db = DynamoDBDocumentClient.from(new DynamoDBClient(config));

module.exports = { s3, db };
