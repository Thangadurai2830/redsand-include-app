export const COMPANY_USER_ID = "company-user-123";
export const COMPANY_ID = "company-123";
export const PROJECT_ID = "project-123";
export const UNIT_ID = "unit-123";
export const AGENT_ID = "agent-123";

export const mockCompanyUser = {
  id: COMPANY_USER_ID,
  name: "Shree",
  email: "shree@gmail.com",
  phone: "7338871447",
  avatar: null,
  isActive: true,
};

export const mockCompanyRow = {
  id: COMPANY_ID,
  userId: COMPANY_USER_ID,
  name: "Shree Builders",
  reraId: "RERA12345",
  isVerified: false,
  plan: "FREE",
  logo: null,
  createdAt: new Date("2024-01-01T00:00:00.000Z"),
  updatedAt: new Date("2024-01-01T00:00:00.000Z"),
  user: {
    id: COMPANY_USER_ID,
    name: "Shree",
    email: "shree@gmail.com",
    phone: "7338871447",
    avatar: null,
  },
  _count: { projects: 2, agents: 1 },
};

export const mockProject = {
  id: PROJECT_ID,
  companyId: COMPANY_ID,
  name: "Shree Residency",
  description: "Luxury apartments",
  launchDate: new Date("2026-06-01T00:00:00.000Z"),
  phase: "Foundation",
  status: "UPCOMING",
  createdAt: new Date("2024-01-01T00:00:00.000Z"),
  updatedAt: new Date("2024-01-01T00:00:00.000Z"),
  _count: { units: 3 },
};

export const mockUnit = {
  id: UNIT_ID,
  projectId: PROJECT_ID,
  name: "Unit A-101",
  bhk: 2,
  area: 1200,
  price: 5000000,
  floor: 1,
  status: "PENDING",
  createdAt: new Date("2024-01-01T00:00:00.000Z"),
};

export const mockAgent = {
  id: AGENT_ID,
  companyId: COMPANY_ID,
  name: "Ravi Kumar",
  email: "ravi@shreebuilders.com",
  phone: "9876543210",
  isActive: true,
  createdAt: new Date("2024-01-01T00:00:00.000Z"),
};

export const mockLead = {
  id: "lead-123",
  status: "NEW",
  score: "COLD",
  assignedTo: null,
  createdAt: new Date("2024-01-01T00:00:00.000Z"),
  updatedAt: new Date("2024-01-01T00:00:00.000Z"),
  listing: { id: "listing-123", address: "123 Main St", city: "Chennai", purpose: "SALE", type: "APARTMENT" },
  buyer: { id: "buyer-123", name: "John", email: "john@example.com", phone: "9000000000" },
  assignee: null,
};
