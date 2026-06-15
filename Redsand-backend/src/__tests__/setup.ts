/// <reference types="jest" />
/// <reference types="node" />

// Set environment variables before any modules are imported.
// This ensures route handlers pick up the test secret at module-load time.
process.env.JWT_SECRET = "test-secret";
process.env.JWT_REFRESH_SECRET = "test-refresh-secret";
process.env.CRON_SECRET = "test-cron-secret";

// Suppress console.error and console.log noise from route handlers during tests.
// Error-path tests deliberately trigger these; they are expected and not failures.
beforeEach(() => {
  jest.spyOn(console, "error").mockImplementation(() => {});
  jest.spyOn(console, "log").mockImplementation(() => {});
});

afterEach(() => {
  jest.restoreAllMocks();
});
