export const cacheGet = jest.fn().mockResolvedValue(null);
export const cacheSet = jest.fn().mockResolvedValue(undefined);
export const cacheDelPattern = jest.fn().mockResolvedValue(undefined);
export const rateLimitIncr = jest.fn().mockResolvedValue(1);
export const isTokenBlocked = jest.fn().mockResolvedValue(false);
export const blockToken = jest.fn().mockResolvedValue(undefined);
export const revokeAllUserTokens = jest.fn().mockResolvedValue(undefined);
export const storeRefreshToken = jest.fn().mockResolvedValue(undefined);
export const verifyRefreshToken = jest.fn().mockResolvedValue(true);
export const revokeRefreshToken = jest.fn().mockResolvedValue(undefined);
export const getRedis = jest.fn().mockReturnValue({
  get: jest.fn().mockResolvedValue(null),
  set: jest.fn().mockResolvedValue("OK"),
  del: jest.fn().mockResolvedValue(1),
  exists: jest.fn().mockResolvedValue(0),
  sadd: jest.fn().mockResolvedValue(1),
  srem: jest.fn().mockResolvedValue(1),
  smembers: jest.fn().mockResolvedValue([]),
  expire: jest.fn().mockResolvedValue(1),
});
export const redis = {
  get: jest.fn().mockResolvedValue(null),
  set: jest.fn().mockResolvedValue("OK"),
  del: jest.fn().mockResolvedValue(1),
  exists: jest.fn().mockResolvedValue(0),
  sadd: jest.fn().mockResolvedValue(1),
  srem: jest.fn().mockResolvedValue(1),
  smembers: jest.fn().mockResolvedValue([]),
  expire: jest.fn().mockResolvedValue(1),
};
