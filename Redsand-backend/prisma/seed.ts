import { PrismaClient, Role, ListingPurpose, PropertyType, ListingStatus } from "@prisma/client";
import bcrypt from "bcryptjs";

const prisma = new PrismaClient();

async function main() {
  // Admin user
  const adminPassword = await bcrypt.hash("Admin@1234", 10);
  const admin = await prisma.user.upsert({
    where: { email: "admin@redsand.com" },
    update: {},
    create: {
      name: "Admin",
      email: "admin@redsand.com",
      phone: "9000000001",
      passwordHash: adminPassword,
      role: Role.ADMIN,
      plan: "ENTERPRISE",
      isVerified: true,
      isActive: true,
    },
  });

  // Regular test user
  const userPassword = await bcrypt.hash("User@1234", 10);
  const user = await prisma.user.upsert({
    where: { email: "user@redsand.com" },
    update: {},
    create: {
      name: "Test User",
      email: "user@redsand.com",
      phone: "9000000002",
      passwordHash: userPassword,
      role: Role.USER,
      plan: "FREE",
      isVerified: true,
      isActive: true,
    },
  });

  // Seller account for seller dashboard access
  const sellerPassword = await bcrypt.hash("123456", 10);
  const seller = await prisma.user.upsert({
    where: { email: "seller@gmail.com" },
    update: {},
    create: {
      name: "Seller",
      email: "seller@gmail.com",
      phone: "9000000104",
      passwordHash: sellerPassword,
      role: Role.SELLER,
      plan: "PRO",
      isVerified: true,
      isActive: true,
    },
  });

  // Owner account for dashboard access
  const ownerPassword = await bcrypt.hash("123456", 10);
  const owner = await prisma.user.upsert({
    where: { email: "owner@gmail.com" },
    update: {},
    create: {
      name: "Owner",
      email: "owner@gmail.com",
      phone: "9000000103",
      passwordHash: ownerPassword,
      role: Role.OWNER,
      plan: "PRO",
      isVerified: true,
      isActive: true,
    },
  });

  // Test listing owned by admin
  const listing = await prisma.listing.upsert({
    where: { id: "00000000-0000-0000-0000-000000000001" },
    update: {},
    create: {
      id: "00000000-0000-0000-0000-000000000001",
      ownerId: admin.id,
      purpose: ListingPurpose.RENT,
      type: PropertyType.APARTMENT,
      bhk: 2,
      area: 1200,
      rent: 25000,
      description: "Test listing for development",
      amenities: ["Parking", "Gym"],
      address: "123 Test Street",
      city: "Chennai",
      locality: "Adyar",
      lat: 13.0067,
      lng: 80.2206,
      status: ListingStatus.ACTIVE,
    },
  });

  console.log("Seeded:", {
    admin: admin.email,
    user: user.email,
    seller: seller.email,
    owner: owner.email,
    listing: listing.id,
  });
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
