import jwt from "jsonwebtoken";
import { v4 as uuidv4 } from "uuid";

const TEST_JWT_SECRET = process.env.JWT_SECRET ?? "change-me-in-production";

export function signTestToken(sub: string, secret = TEST_JWT_SECRET, role = "USER"): string {
  return jwt.sign({ sub, role, jti: uuidv4() }, secret, { expiresIn: "1h" });
}

export function makeAuthHeader(sub: string, secret = TEST_JWT_SECRET, role = "USER"): string {
  return `Bearer ${signTestToken(sub, secret, role)}`;
}

export { TEST_JWT_SECRET };
