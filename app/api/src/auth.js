const { createRemoteJWKSet, jwtVerify } = require("jose");

const tenant = process.env.TENANT_ID;
const jwks = createRemoteJWKSet(
  new URL(`https://login.microsoftonline.com/${tenant}/discovery/v2.0/keys`)
);

/** Returns the Entra user object id from a valid bearer token, else null. */
async function userFromRequest(request) {
  const header = request.headers.get("authorization") || "";
  if (!header.startsWith("Bearer ")) return null;
  try {
    const { payload } = await jwtVerify(header.slice(7), jwks, {
      issuer: `https://login.microsoftonline.com/${tenant}/v2.0`,
      audience: process.env.API_AUDIENCE,
    });
    return payload.oid || null;
  } catch {
    return null;
  }
}

module.exports = { userFromRequest };
