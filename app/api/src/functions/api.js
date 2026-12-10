const { app } = require("@azure/functions");
const { randomUUID } = require("node:crypto");
const { PutObjectCommand, GetObjectCommand } = require("@aws-sdk/client-s3");
const { getSignedUrl } = require("@aws-sdk/s3-request-presigner");
const {
  PutCommand, QueryCommand, DeleteCommand,
} = require("@aws-sdk/lib-dynamodb");
const { userFromRequest } = require("../auth");
const { s3, db } = require("../aws");

const TABLE = () => process.env.TABLE_NAME;
const BUCKET = () => process.env.UPLOAD_BUCKET;

const unauthorized = { status: 401, jsonBody: { error: "unauthorized" } };

function route(name, methods, path, handler) {
  app.http(name, {
    methods,
    route: path,
    authLevel: "anonymous",
    handler: async (request, context) => {
      const user = await userFromRequest(request);
      if (!user) return unauthorized;
      return handler(request, user, context);
    },
  });
}

route("listTasks", ["GET"], "tasks", async (_req, user) => {
  const out = await db.send(new QueryCommand({
    TableName: TABLE(),
    KeyConditionExpression: "pk = :u AND begins_with(sk, :p)",
    ExpressionAttributeValues: { ":u": user, ":p": "TASK#" },
  }));
  return { jsonBody: out.Items };
});

route("addTask", ["POST"], "tasks", async (req, user) => {
  const { title } = await req.json();
  if (!title || title.length > 200) {
    return { status: 400, jsonBody: { error: "invalid title" } };
  }
  const id = randomUUID();
  const item = {
    pk: user, sk: `TASK#${id}`, id, title, done: false,
    created_at: new Date().toISOString(),
  };
  await db.send(new PutCommand({ TableName: TABLE(), Item: item }));
  return { status: 201, jsonBody: item };
});

route("deleteTask", ["DELETE"], "tasks/{id}", async (req, user) => {
  await db.send(new DeleteCommand({
    TableName: TABLE(),
    Key: { pk: user, sk: `TASK#${req.params.id}` },
  }));
  return { status: 204 };
});

route("uploadUrl", ["POST"], "upload-url", async (req, user) => {
  const { filename, contentType } = await req.json();
  const safe = String(filename || "").replace(/[^\w.\- ]/g, "_").slice(0, 100);
  if (!safe) return { status: 400, jsonBody: { error: "invalid filename" } };
  const key = `uploads/${user}/${Date.now()}-${safe}`;
  const url = await getSignedUrl(s3, new PutObjectCommand({
    Bucket: BUCKET(), Key: key, ContentType: contentType,
  }), { expiresIn: 300 });
  return { jsonBody: { url, key } };
});

route("listFiles", ["GET"], "files", async (_req, user) => {
  const out = await db.send(new QueryCommand({
    TableName: TABLE(),
    KeyConditionExpression: "pk = :u AND begins_with(sk, :p)",
    ExpressionAttributeValues: { ":u": user, ":p": "FILE#" },
  }));
  const files = await Promise.all(out.Items.map(async (f) => ({
    ...f,
    download_url: await getSignedUrl(
      s3, new GetObjectCommand({ Bucket: BUCKET(), Key: f.key }),
      { expiresIn: 300 },
    ),
  })));
  return { jsonBody: files };
});
