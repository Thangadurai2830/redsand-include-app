export const mockOwner = {
  id: "owner-123",
  name: "Test Owner",
  email: "owner@example.com",
  phone: "+919876543210",
  role: "OWNER",
  plan: "PREMIUM",
  isVerified: true,
  isActive: true,
  company: "Real Estate Inc",
  avatar: null,
  preferences: {
    notifications: true,
    language: "en",
  },
  createdAt: new Date("2024-01-01T00:00:00.000Z"),
  updatedAt: new Date("2024-01-01T00:00:00.000Z"),
};

export const mockListings = [
  {
    id: "listing-1",
    title: "Beach House",
    description: "Beautiful beachfront property with ocean view",
    price: 500,
    location: "Miami Beach",
    bedrooms: 3,
    bathrooms: 2,
    area: 1500,
    status: "ACTIVE",
    views: 150,
    likes: 25,
    ownerId: "owner-123",
    createdAt: new Date("2024-01-15T00:00:00.000Z"),
    updatedAt: new Date("2024-01-15T00:00:00.000Z"),
  },
  {
    id: "listing-2",
    title: "Mountain Cabin",
    description: "Cozy cabin nestled in the mountains",
    price: 300,
    location: "Aspen",
    bedrooms: 2,
    bathrooms: 1,
    area: 1000,
    status: "ACTIVE",
    views: 80,
    likes: 15,
    ownerId: "owner-123",
    createdAt: new Date("2024-01-20T00:00:00.000Z"),
    updatedAt: new Date("2024-01-20T00:00:00.000Z"),
  },
  {
    id: "listing-3",
    title: "Luxury Villa",
    description: "Luxury villa with pool and garden",
    price: 1000,
    location: "Beverly Hills",
    bedrooms: 5,
    bathrooms: 4,
    area: 3500,
    status: "DRAFT",
    views: 0,
    likes: 0,
    ownerId: "owner-123",
    createdAt: new Date("2024-01-25T00:00:00.000Z"),
    updatedAt: new Date("2024-01-25T00:00:00.000Z"),
  },
];

export const mockNewListing = {
  title: "Modern Apartment",
  description: "Modern apartment in downtown",
  price: 750,
  location: "New York",
  bedrooms: 2,
  bathrooms: 2,
  area: 1200,
  amenities: ["parking", "gym", "pool"],
};

export const mockUpdatedListing = {
  title: "Updated Beach House",
  price: 600,
  status: "ACTIVE",
};

export const mockOwnerProfile = {
  id: "owner-123",
  name: "Test Owner",
  email: "owner@example.com",
  phone: "+919876543210",
  role: "OWNER",
  company: "Real Estate Inc",
  isVerified: true,
  isActive: true,
  totalListings: 3,
  activeListings: 2,
  totalViews: 230,
  totalInquiries: 15,
};

export const mockInterests = [
  {
    id: "interest-1",
    buyerId: "buyer-456",
    buyer: {
      name: "John Buyer",
      email: "john@example.com",
      phone: "+911234567890",
    },
    listingId: "listing-1",
    listing: {
      title: "Beach House",
      price: 500,
    },
    message: "Very interested in this property",
    status: "PENDING",
    createdAt: new Date("2024-02-01T00:00:00.000Z"),
  },
  {
    id: "interest-2",
    buyerId: "buyer-789",
    buyer: {
      name: "Sarah Buyer",
      email: "sarah@example.com",
      phone: "+919876543210",
    },
    listingId: "listing-2",
    listing: {
      title: "Mountain Cabin",
      price: 300,
    },
    message: "When can I schedule a viewing?",
    status: "CONTACTED",
    createdAt: new Date("2024-02-05T00:00:00.000Z"),
  },
];

export const mockAnalytics = {
  totalListings: 3,
  activeListings: 2,
  draftListings: 1,
  totalViews: 230,
  totalInquiries: 15,
  conversionRate: 6.5,
  viewsByDay: [
    { date: "2024-02-01", count: 25 },
    { date: "2024-02-02", count: 30 },
    { date: "2024-02-03", count: 28 },
  ],
  topListings: [
    { id: "listing-1", title: "Beach House", views: 150, inquiries: 10 },
    { id: "listing-2", title: "Mountain Cabin", views: 80, inquiries: 5 },
  ],
};

export const mockMedia = {
  id: "media-1",
  url: "https://example.com/images/listing-1.jpg",
  type: "IMAGE",
  size: 1024000,
  listingId: "listing-1",
  createdAt: new Date("2024-02-01T00:00:00.000Z"),
};